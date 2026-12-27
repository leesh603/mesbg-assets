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

func clear():
	arena_id = ""
	if siege:
		siege.on = false
	blocks.clear()
	pits.clear()
	hills.clear()
	fires.clear()
	woods.clear()
	sky = "clear"

func build(key,map,keep,modifier="clear"):
	clear()
	sky = modifier
	arena_id = map
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(key)
	var look = LOOKS.get(map,LOOKS.amon_sul)
	for kind in 3:
		for i in look[4+kind]:
			var c = Vector2i(rng.randi_range(2,14),rng.randi_range(0,size.y-1))
			for step in rng.randi_range(1,3 if kind==2 else 2):
				if inside(c) and c not in keep and c not in blocks and c not in woods:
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
	for i in set[1]:
		var c = Vector2i(rng.randi_range(3,13),rng.randi_range(1,size.y-2))
		for step in rng.randi_range(1,2):
			if inside(c) and c not in keep and c not in blocks and c not in woods:
				blocks[c] = -1
				if connected(keep):
					pits[c] = true
				else:
					blocks.erase(c)
			c = RULES.neighbours(c)[rng.randi_range(0,5)]
	var left = set[2]
	for tries in 40:
		if left<=0:
			break
		var c = Vector2i(rng.randi_range(3,13),rng.randi_range(0,size.y-1))
		for step in rng.randi_range(2,4):
			if inside(c) and c not in keep and c not in blocks and c not in woods and c not in hills:
				hills[c] = true
				left -= 1
			c = RULES.neighbours(c)[rng.randi_range(0,5)]
	for i in set[3]:
		var c = Vector2i(rng.randi_range(4,12),rng.randi_range(0,size.y-1))
		if c not in keep and c not in blocks and c not in woods and c not in hills:
			fires[c] = true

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
	var at = (g.pos(c)-FOOT).round()
	if not front_only(art):
		g.ellipse(g.pos(c)+Vector2(0,8),34,.34)
	# Keep each base planted on the same cell, independent of combat RNG.
	var variant = (c.x*7+c.y*11)%5
	var size_px = (CELL * (.83+variant*.042)).round()
	at += Vector2((CELL.x-size_px.x)*.5,(CELL.y-size_px.y)*.86).round()
	if (c.x+c.y)%2:
		size_px.x *= -1
	g.draw_texture_rect_region(SHEET,Rect2(at,size_px),Rect2(Vector2(art%4,art>>2)*CELL,CELL),Color(.86,.86,.90))

func front_only(art):
	return art>=8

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
