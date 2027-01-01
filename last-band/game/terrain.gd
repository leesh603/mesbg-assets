extends RefCounted
# Obstacles, cover, line of sight and weather of one battlefield.
# terrain.png (painted atlas): rocks, ruins, groves and the undergrowth in front of them.
const SHEET = preload("res://terrain.png")
const RULES = preload("res://rules.gd")
const CELL = Vector2(96,112)
const FOOT = Vector2(48,86) # tile centre, so the drawn base covers the whole hex
# [rocks, ruins, grove, brush], and how much of each a map gets
const LOOKS = {
	"amon_sul":[0,4,9,12,2,4,3],"isengard":[1,6,11,15,5,1,3],"hornburg":[1,4,8,13,4,4,2],"orthanc":[2,6,11,15,3,4,3],
	"helms_deep":[1,4,8,13,5,3,2],"pelennor":[3,7,9,12,3,2,4],"minas_morgul":[2,6,11,15,4,3,3],"barad_dur":[2,6,11,15,6,1,2],
	"black_gate":[2,6,11,15,6,1,2],"mirkwood":[0,4,9,12,1,1,9],"erebor":[1,7,8,13,5,2,4],"erebor_hall":[1,4,8,13,1,7,0],
	"dale":[3,7,8,13,2,5,4],"dol_guldur":[2,6,11,15,2,4,6],"angband":[2,6,11,15,7,1,1],"lothlorien":[0,5,10,14,1,1,9],
	"gorgoroth":[2,6,11,15,7,0,2],"gondolin":[1,5,10,14,2,6,3]
}
# title, effect, shooting penalty, range penalty, movement penalty
const WEATHER = {
	"rain":["비","사격 -1",1,0,0],"gale":["강풍","사격 -1",1,0,0],"fog":["안개","사거리 -2",0,2,0],
	"dark":["어둠","사거리 -2",0,2,0],"eclipse":["일식","사거리 -1",0,1,0],
	"snow":["눈","이동 -1",0,0,1],"frost":["혹한","이동 -1",0,0,1],"mud":["진창","이동 -1",0,0,1]
}
const HORDES = {"warg":"와르그 습격","cavalry":"기병대","swarm":"대군","reinforce":"증원","ambush":"매복"}
# tile set, pits, high ground, fires
const FLOOR = {
	"amon_sul":[1,2,7,1],"isengard":[1,4,4,2],"hornburg":[1,2,6,0],"orthanc":[2,4,3,1],"helms_deep":[1,3,7,0],"pelennor":[0,3,5,2],
	"minas_morgul":[2,5,3,0],"barad_dur":[2,4,3,4],"black_gate":[2,3,4,3],"mirkwood":[0,3,3,0],"erebor":[1,2,7,1],"erebor_hall":[1,5,3,2],
	"dale":[0,2,5,2],"dol_guldur":[2,4,3,1],"angband":[2,4,3,4],"lothlorien":[0,1,5,0],"gorgoroth":[2,3,4,4],"gondolin":[3,3,6,0]
}
# The shape of a battle: what the ground makes of it. Open ground stays the most common.
const PLANS = {
	"river":["강","다리로 건넘"], "rift":["균열","다리로 건넘"], "pass":["협곡","가운데로 좁아짐"], "crown":["언덕","고지 선점"],
	"town":["폐허 마을","시야 차단"], "marsh":["늪지","물웅덩이"]
}
const SHAPES = {
	"amon_sul":["crown","town"],"isengard":["river","pass"],"hornburg":["pass","town"],"orthanc":["town","rift"],"helms_deep":["pass","crown"],
	"pelennor":["river","town"],"minas_morgul":["rift","town"],"barad_dur":["rift","pass"],"black_gate":["pass","crown"],"mirkwood":["river","marsh"],
	"erebor":["pass","river"],"erebor_hall":["rift","town"],"dale":["river","town"],"dol_guldur":["rift","town"],"angband":["rift","crown"],
	"lothlorien":["river","marsh"],"gorgoroth":["rift","pass"],"gondolin":["crown","town"]
}
var plan = ""
var river = {} # water, lava or depth: stops walking but not sight, and swallows whoever is thrown in
var spans = {} # the ways across
var stuff = 0 # which of stream_*.png fills it
const RISE = 12 # height of a raised tile on screen
var blocks = {} # -1 marks a pit: it stops walking but not sight
var pits = {}
var hills = {}
var fires = {}
var theme = 0
var arena_id = ""
var chasm = 0
var woods = {}
var size = Vector2i(17,11)
var sky = "clear"
var siege # the rampart across the board, when there is one

# Two battles in three have a shape, the first of an expedition never.
func shape(map,key):
	var n = absi(hash("plan/%s"%key))
	return SHAPES[map][n/7%2] if SHAPES.has(map) and n%3>0 else ""

func drops(c): return c in pits or c in river

func clear():
	plan = ""
	river.clear()
	spans.clear()
	arena_id = ""
	if siege:
		siege.on = false
	blocks.clear()
	pits.clear()
	hills.clear()
	fires.clear()
	woods.clear()
	sky = "clear"

func build(key,map,keep,modifier="clear",form=""):
	clear()
	plan = form
	sky = modifier
	arena_id = map
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(key)
	var look = LOOKS.get(map,LOOKS.amon_sul)
	if plan:
		lay(rng,look,map,keep)
	for kind in 3:
		for i in look[4+kind] if not plan else ceili(look[4+kind]*.4):
			var c = Vector2i(rng.randi_range(2,14),rng.randi_range(0,size.y-1))
			for step in rng.randi_range(1,3 if kind==2 else 2):
				if inside(c) and c not in keep and c not in blocks and c not in woods and spare(c):
					if kind==2:
						woods[c] = look[2]
					else:
						blocks[c] = look[kind]
						if not connected(keep):
							blocks.erase(c)
				c = RULES.neighbours(c)[rng.randi_range(0,5)]
	var set = FLOOR.get(map,FLOOR.amon_sul)
	theme = set[0]
	chasm = 2 if map in ["angband","gorgoroth","barad_dur"] else (3 if sky in ["frost","snow"] else mini(theme,1))
	for i in set[1] if not plan else 1:
		var c = Vector2i(rng.randi_range(3,13),rng.randi_range(1,size.y-2))
		for step in rng.randi_range(1,2):
			if inside(c) and c not in keep and c not in blocks and c not in woods and c not in hills and spare(c):
				blocks[c] = -1
				if connected(keep):
					pits[c] = true
				else:
					blocks.erase(c)
			c = RULES.neighbours(c)[rng.randi_range(0,5)]
	var left = set[2] if not plan else (0 if plan=="crown" else 2)
	for tries in 40:
		if left<=0:
			break
		var c = Vector2i(rng.randi_range(3,13),rng.randi_range(0,size.y-1))
		for step in rng.randi_range(2,4):
			if inside(c) and c not in keep and c not in blocks and c not in woods and c not in hills and spare(c):
				hills[c] = true
				left -= 1
			c = RULES.neighbours(c)[rng.randi_range(0,5)]
	for i in set[3]:
		var c = Vector2i(rng.randi_range(4,12),rng.randi_range(0,size.y-1))
		if c not in keep and c not in blocks and c not in woods and c not in hills and spare(c):
			fires[c] = true
	widen()

# No battle hangs on one gap: LANES ways lead across that share no tile.
# Each takes the open ground first and clears a rock, wall or pool only where it must.
const LANES = 5
func widen():
	var taken = {}
	for lane in LANES:
		var far = {}
		var from = {}
		var open = []
		for y in size.y:
			var c = Vector2i(2,y)
			if c not in taken and c not in blocks:
				far[c] = 0
				open.append(c)
		var last = null
		while open:
			var best = 0
			for i in open.size():
				if far[open[i]]<far[open[best]]:best = i
			var c = open.pop_at(best)
			if c.x>=14:
				last = c
				break
			for n in RULES.neighbours(c):
				if not inside(n) or n.x<2 or n in taken or n in river and plan in ["river","rift"]:continue
				var d = far[c]+(40 if n in blocks else 1)
				if d<far.get(n,99999):
					far[n] = d
					from[n] = c
					if n not in open:open.append(n)
		if last==null:return
		while last!=null:
			taken[last] = true
			for what in [blocks,pits,river]:what.erase(last)
			last = from.get(last)

# Bridges and the ground right before them stay clear.
func spare(c): return c not in spans and not RULES.neighbours(c).any(func(n):return n in spans)

func put(c,what,keep):
	if inside(c) and c not in keep and c not in blocks:
		blocks[c] = what
		if connected(keep):
			return true
		blocks.erase(c)
	return false

func lay(rng,look,map,keep):
	match plan:
		"river","rift":
			stuff = (1 if map in ["angband","gorgoroth","barad_dur"] else 2) if plan=="rift" else (3 if sky in ["frost","snow"] else 0)
			var x = 8
			var bed = []
			# Two abreast at every crossing.
			var top = rng.randi_range(0,1)
			var low = rng.randi_range(8,9)
			var ways = [top,top+1,4,5,low,low+1]
			for y in size.y:
				var d = rng.randi_range(-1,1) if y not in ways and y-1 not in ways and y>0 else 0
				if x+d not in range(7,10):
					d = 0
				bed.append(Vector2i(x,y))
				if d:
					x += d
					bed.append(Vector2i(x,y))
			for c in bed:
				if c.y in ways or c in keep:
					spans[c] = true
				else:
					blocks[c] = -1
					river[c] = true
			if not connected(keep): # never cut the field in two
				for c in river:
					blocks.erase(c)
				river.clear()
				spans.clear()
				plan = ""
		"pass":
			for c in cells():
				var deep = 3 if c.x in [8] else (2 if c.x in [7,9] else (1 if c.x in [6,10] else 0))
				if c.y<deep or c.y>=size.y-deep:
					put(c,look[0] if rng.randf()<.75 else look[1],keep)
		"crown":
			for c in cells():
				if RULES.distance(c,Vector2i(8,5))<=2 and c not in blocks:
					hills[c] = true
		"town":
			for x in [6,8,10]:
				var gaps = [2,7] if x!=8 else [0,5,10]
				for y in size.y:
					if not gaps.any(func(n):return absi(n-y)<=(1 if x!=8 else 0)) and rng.randf()<(.8 if x!=8 else .45):
						put(Vector2i(x,y),look[1],keep)
		"marsh":
			stuff = 3 if sky in ["frost","snow"] else 0
			for i in 5:
				var c = Vector2i(rng.randi_range(6,11),[1,3,5,7,9][i])
				for step in 4:
					if put(c,-1,keep):
						river[c] = true
					c = RULES.neighbours(c)[rng.randi_range(0,5)]

func cells():
	var out = []
	for y in size.y:
		for x in size.x:
			out.append(Vector2i(x,y))
	return out

func inside(c):
	return c.x>=0 and c.y>=0 and c.x<size.x and c.y<size.y

# Every open tile must stay reachable from every other.
func connected(keep):
	var start = keep[0]
	var seen = {start:true}
	var open = [start]
	while open:
		for n in RULES.neighbours(open.pop_back()):
			if inside(n) and n not in seen and n not in blocks:
				seen[n] = true
				open.append(n)
	return seen.size()+blocks.size()==size.x*size.y

func cost(c,u):
	if siege.on:
		if siege.solid(c):
			return 99
		if c in siege.walls:
			return siege.toll(c,u)
	if "flying" in u.traits:
		return 1
	var own = u.get("hooks",{})
	return 2 if c in woods and not "ranger" in u.traits and not own.has("wood") or c in fires or c in hills and not "hill" in u.perks and not own.has("hill") else 1

# Hexes between two fighters. Rocks and walls block; the ends never do.
func sight(a,b):
	var n = RULES.distance(a,b)
	if n<2 or blocks.is_empty():
		return true
	var p = Vector2(RULES.axial(a))+Vector2(.001,.002)
	var q = Vector2(RULES.axial(b))+Vector2(.001,.002)
	for i in range(1,n):
		var v = p.lerp(q,float(i)/n)
		var x = roundf(v.x)
		var y = roundf(v.y)
		var z = roundf(-v.x-v.y)
		var dx = absf(x-v.x)
		var dy = absf(y-v.y)
		var dz = absf(z+v.x+v.y)
		if dx>dy and dx>dz:
			x = -y-z
		elif dy>dz:
			y = -x-z
		if Vector2i(int(x)+(int(y)>>1),int(y)) in blocks and blocks[Vector2i(int(x)+(int(y)>>1),int(y))]>=0:
			return false
	return true

# Walking distance to one tile over open ground, ignoring other fighters.
func field(goal,u):
	var far = {goal:0}
	var ring = [goal]
	while ring:
		var next = []
		for c in ring:
			for n in RULES.neighbours(c):
				if inside(n) and n not in blocks:
					var d = far[c]+cost(c,u)
					if d<far.get(n,999):
						far[n] = d
						next.append(n)
		ring = next
	return far

func weather():
	return WEATHER.get(sky,[HORDES.get(sky,"맑음"),"",0,0,0])

func apply(u):
	var w = weather()
	u.foul = w[2]
	if u.bow:
		u.reach = maxi(3,u.reach-(0 if sky in ["dark","eclipse"] and u.hooks.has("dark") else w[3]))
	if not "flying" in u.traits:
		u.budget = maxi(4,u.budget-w[4])

func tall(c): return c in hills or siege.high(c)

func draw(g,row,front):
	if siege.on:
		siege.draw_row(row,front)
	for c in woods if front else blocks:
		if c.y==row and (front or blocks[c]>=0):
			cell(g,c,(woods[c]+4) if front else blocks[c])
	if not front:
		for c in woods:
			if c.y==row:
				cell(g,c,woods[c])

func cell(g,c,art):
	paint(g,g.pos(c),c,art)

# Logical art IDs stay stable for saves, the rulebook and both duel clients.
# The lower three rows are alternate silhouettes. Foreground brush (12–15)
# must stay on the same foot as its canopy even on smaller campaign hexes.
static func paint(layer,point,c,art,duel=false):
	var alternate = (c.x%5<3) != (c.y%3==1) if duel else (c.x+3*c.y+int(c.x/3))%4<2
	var index = art+16 if art<12 and alternate else art
	var scale_factor = 1.0 if duel else .84+.04*((c.x*7+c.y*11)%5)
	var size = (CELL*scale_factor).round()
	var at = (point-FOOT*size/CELL).round()
	if (c.x+c.y)%2:
		size.x = -size.x
	var src = Rect2(Vector2(index%4,index>>2)*CELL,CELL)
	var tint = Color(.88,.91,.91) if art<8 else Color(.89,.94,.90)
	if art in [2,6,11]:
		tint = Color(1.18,1.18,1.20)
	layer.draw_texture_rect_region(SHEET,Rect2(at,size),src,tint)

# Weather sits above the fighters and below the HUD.
func draw_sky(g,view):
	var t = g.clock
	var w = view.size.x
	var h = view.size.y
	match sky:
		"rain","gale":
			var drops = PackedVector2Array()
			for i in 90:
				var speed = 620+(i*37)%260
				var y = fmod(i*83.7+t*speed,h+40)-20
				var x = fposmod(i*157.3-t*speed*(.75 if sky=="gale" else .24),w)
				var p = view.position+Vector2(x,y)
				drops.append(p)
				drops.append(p+(Vector2(-22,14) if sky=="gale" else Vector2(-5,20)))
			g.draw_multiline(drops,Color(.72,.82,.95,.34),1)
			g.draw_rect(view,Color(.10,.16,.26,.13))
		"snow","frost":
			for i in 80:
				var y = fmod(i*61.7+t*(46+(i*13)%44),h)
				var x = fposmod(i*127.9+sin(t*.9+i)*24-t*18,w)
				g.draw_rect(Rect2((view.position+Vector2(x,y)).round(),Vector2.ONE*(2+i%3)),Color(.94,.97,1,.62))
			g.draw_rect(view,Color(.60,.74,.92,.09))
		"fog":
			for i in 6:
				var x = sin(t*.11+i*1.7)*90
				for k in 3:
					g.draw_rect(Rect2(view.position.x-120+x,view.position.y+h*(i+.2)/6-k*9,w+240,34+k*18),Color(.76,.80,.82,.045))
		"dark","eclipse":
			var tone = Color(.03,.02,.09,.24) if sky=="dark" else Color(.24,.05,.03,.17)
			g.draw_rect(view,tone)
		"mud":
			g.draw_rect(view,Color(.20,.13,.05,.12))
