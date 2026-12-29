extends RefCounted
# The defence of a stronghold. A rampart crosses the board; behind it lies the keep the enemy wants to reach.
# Between waves the garrison is moved, enlarged and repaired from one purse: supply.
const RULES = preload("res://rules.gd")
const SHEET = preload("res://walls.png") # last-band/pack-scenery.cjs
const WORKS = preload("res://works.png")
const FORTS = preload("res://forts.gd").LIST
const FIRST = 200 # trial numbers from here on are standing defences
const LINE = 6 # column of the rampart
const RISE = 24
const CELL = Vector2(96,120)
const FOOT = Vector2(48,92)
# Every other row at the edge, then the gaps one step ahead, then whatever is left.
const DOORS = [[16,5],[16,1],[16,9],[16,3],[16,7],[15,4],[15,6],[15,2],[15,8],[15,0],[15,10],[16,4],[16,6],[16,2],[16,8],[16,0],[16,10],[15,5],[15,1],[15,9],[15,3],[15,7]]
const MOST = 10 # enemies on the field at once
const HOLD = 12 # and defenders
# name, supply, durability or uses, where, effect
const KINDS = {
	"barricade":["방책",3,4,"floor","길 차단  ·  내구 4"],
	"spike":["말뚝",3,3,"floor","진입 시 정지  ·  힘 4 타격 2회  ·  3회"],
	"snare":["덫",2,1,"floor","진입 시 정지  ·  마비  ·  1회"],
	"oil":["기름",4,1,"floor","진입 시 주변 1칸 힘 5 타격  ·  불길  ·  1회"],
	"firepot":["화로",3,1,"wall","주변 2칸 아군 사격 힘 +1"],
	"ballista":["발리스타",8,3,"home","라운드마다 힘 8 타격  ·  피해 2  ·  옆 칸 아군 필요"],
	"scorpion":["연노",7,3,"home","라운드마다 적 3명 힘 4 타격  ·  옆 칸 아군 필요"]
}
const ORDER = ["barricade","spike","snare","oil","firepot","ballista","scorpion"]
const STONE = {"erebor":1,"erebor_hall":1,"dale":1,"isengard":2,"orthanc":2,"minas_morgul":2,"barad_dur":2,"black_gate":2,"dol_guldur":2,"angband":2,"gorgoroth":2,"pelennor":3,"gondolin":3,"lothlorien":3}
var r
var g
var on = false
var walls = {} # cell -> wall, gate, open (broken gate), rubble
var works = {} # cell -> {kind,left,fresh}
var stock = {} # works already paid for in the shop
var gate = 0
var gate_max = 12
var keep = 0
var keep_max = 10
var supply = 0
var gain = 0
var wave = 0
var waves = [] # every wave is a list of warbands, captain first
var queue = []
var total = 0
var ramp = 0
var fort = null
var burns = {}
var shots = []
var maps = {} # walking distances to the keep, by the way a fighter moves
var tab = 0
var placing = ""
var leaked = 0
var since = 0.0 # when preparations began
var lost_gate = false

# ---- raising the stronghold
func raise(map,gates=[5]):
	on = true
	walls = {}
	works = {}
	burns = {}
	shots = []
	queue = []
	maps = {}
	wave = 0
	leaked = 0
	lost_gate = false
	placing = ""
	tab = 0
	ramp = STONE.get(map,0)
	var land = g.land
	for y in g.BOARD.y:
		for x in [0,LINE-1,LINE,LINE+1]:
			var c = Vector2i(x,y)
			for set in [land.blocks,land.pits,land.hills,land.woods,land.fires]:
				set.erase(c)
		walls[Vector2i(LINE,y)] = "gate" if y in gates else "wall"
	keep = keep_max
	gate = gate_max

func ground_of(gates=[5]):
	var out = []
	for y in g.BOARD.y:
		for x in [0,1,LINE-1,LINE,LINE+1,15,16]:
			out.append(Vector2i(x,y))
	return out

func high(c): return on and walls.get(c)=="wall"
func solid(c): return works.has(c) and KINDS[works[c].kind][2]>0 and works[c].kind in ["barricade","ballista","scorpion","firepot"]
func inside(c): return c.x<=LINE and (c.x<LINE or walls.get(c)!="rubble")

# Whether someone pushed back on one tile can step onto another.
func yields(cell,c):
	if solid(c) or works.has(c):
		return false
	if walls.get(c,"") in ["wall","gate"]:
		return high(cell) or walls[c]=="gate" and cell.x<LINE
	if high(cell) and c.x>LINE:
		var u = g.occupant(cell)
		return u!=null and u.evil
	return true

func climber(u): return u.get("hooks",{}).has("climb") or u.kit in ["spider","wolf"] and u.mm<50 or "spider" in u.id or "goblin" in u.id

# What a rampart tile costs to enter.
func toll(c,u):
	var kind = walls[c]
	if kind=="rubble":
		return 2
	if kind=="open" or "flying" in u.traits:
		return 1
	if kind=="gate":
		return 99 if u.evil else 1
	if "mounted" in u.traits or u.mm>=50:
		return 99
	return (3 if climber(u) else 5) if u.evil else 2

# ---- the enemy's road to the keep
func manner(u):
	if "flying" in u.traits: return "fly"
	if "sapper" in u.id: return "sap"
	if "mounted" in u.traits or u.mm>=50: return "big"
	return "climb" if climber(u) else "foot"

func flow(u):
	var how = manner(u)
	if maps.has(how):
		return maps[how]
	var far = {}
	var held = {}
	for v in g.units:
		if v.hp>0 and v.evil!=u.evil:
			held[v.cell] = true
	var ring = []
	for y in g.BOARD.y:
		var c = Vector2i(0,y)
		if c not in g.land.blocks:
			far[c] = 0
			ring.append(c)
	while ring:
		var next = []
		for c in ring:
			var price = step(c,u,how,held)
			if price>=99:
				continue
			for n in RULES.neighbours(c):
				if g.land.inside(n) and n not in g.land.blocks and far[c]+price<far.get(n,999):
					far[n] = far[c]+price
					next.append(n)
		ring = next
	maps[how] = far
	return far

func step(c,u,how,held):
	if solid(c):
		return 3+int(works[c].left) if how!="fly" else 1
	var price = 3 if c in held else 0
	if c in walls:
		if walls[c]=="gate" and how!="fly":
			return price+3+ceili(gate*(.35 if how=="big" else .6))
		if walls[c]=="wall" and how=="sap":
			return 1
		return price+toll(c,u)
	return price+g.land.cost(c,u)

# Best stand on the way in, and what bars the next step.
func advance(u):
	var far = flow(u)
	var best = u.cell
	for c in g.paths:
		if c in g.land.fires and c!=u.cell:
			continue
		if far.get(c,999)<far.get(best,999) or far.get(c,999)==far.get(best,999) and g.spent[c]<g.spent[best]:
			best = c
	var bar = g.ZERO
	var low = far.get(best,999)
	for n in RULES.neighbours(best):
		if (solid(n) or walls.get(n)=="gate" or manner(u)=="sap" and walls.get(n)=="wall") and far.get(n,999)<low and not g.occupant(n):
			low = far[n]
			bar = n
	return [g.paths[best] if best!=u.cell else [],bar]

func dash(u):
	var best = []
	for c in g.paths:
		if c.x==0 and (not best or g.spent[c]<g.spent[best.back()]):
			best = g.paths[c]
	return best

func plunder(u):
	var n = 3 if u.mm>=60 else (2 if u.hero or "mounted" in u.traits else 1)
	keep = maxi(0,keep-n)
	leaked += 1
	u.hp = 0
	u.fled = true
	u.leaked = true
	u.died = g.clock
	g.valor.undo(u)
	g.say(u,"성채 -%d"%n,g.RED)
	g.glow.at_cell(g.glow.BLAST,u.cell,1.2)
	g.sound(preload("res://push.wav"),3)
	jolt(8)

func jolt(n):
	if r.state.get("shake",true):
		g.shake = n
		g.kick = Vector2.LEFT

# A blow against timber or stone, or a sapper's charge under the wall.
func batter(u,c):
	g.phase = "art"
	g.elapsed = 0
	g.ap = 0
	g.arts.over = true
	g.arts.at = g.pos(c)
	g.clear_picks()
	u.facing = 1 if g.pos(c).x>g.pos(u.cell).x else -1
	u.lunge_at = g.clock
	maps = {}
	if "sapper" in u.id:
		g.say(u,"폭파",g.RED)
		g.glow.at_cell(g.glow.BLAST,c,2.2)
		g.glow.flash(Color("ffd9a0"),.3)
		g.sound(preload("res://axe_hit.wav"),4)
		jolt(12)
		if walls.get(c)=="gate":
			hurt_gate(c,8)
		elif c in walls:
			walls[c] = "rubble"
		works.erase(c)
		for v in g.units.filter(func(v):return v.hp>0 and v!=u and RULES.distance(v.cell,c)<=1):
			g.supplies.strike(v,u,6)
		u.hp = 0
		u.fled = true
		u.died = g.clock
		return
	var need = 3 if u.s>=6 else (4 if u.s==5 else (5 if u.s==4 else 6))
	var n = 0
	for i in int(u.a):
		n += int(randi_range(1,6)>=need)
	n *= 2 if u.mm>=60 else 1
	g.glow.at_cell(g.glow.QUAKE,c,1.1 if n else .7)
	g.sound(preload("res://monster_hit.wav") if u.mm>=60 else preload("res://axe_hit.wav"))
	jolt(3+2*n)
	if walls.get(c)=="gate":
		hurt_gate(c,n)
		g.say(u,"성문 -%d"%n if n else "성문 방어",g.RED if n else g.PALE)
	elif works.has(c):
		works[c].left -= n
		g.say(u,"%s -%d"%[KINDS[works[c].kind][0],n] if n else "막음",g.RED if n else g.PALE)
		if works[c].left<=0:
			works.erase(c)

func hurt_gate(c,n):
	gate = maxi(0,gate-n)
	if gate==0:
		lost_gate = true
		for k in walls:
			if walls[k]=="gate":
				walls[k] = "open"
				g.glow.at_cell(g.glow.BLAST,k,1.6)
		g.note("성문 파괴")

# ---- works that wait for a foot
func trip(u,steps):
	if not on or not u.evil or "flying" in u.traits:
		return -1
	for i in steps.size():
		if works.has(steps[i]) and works[steps[i]].kind in ["spike","snare","oil"]:
			return i
	return -1

func hand(c): # whoever is nearest takes the credit
	var mine = g.units.filter(func(u):return u.hp>0 and not u.evil)
	mine.sort_custom(func(a,b):return RULES.distance(a.cell,c)<RULES.distance(b.cell,c))
	return mine[0] if mine else null

func spring(u):
	var c = u.cell
	var w = works[c]
	var by = hand(c)
	g.phase = "art"
	g.elapsed = 0
	g.arts.over = true
	g.arts.at = g.pos(c)
	g.target = null
	u.charge = false
	g.say(u,KINDS[w.kind][0],g.GOLD)
	w.left -= 1
	match w.kind:
		"spike":
			g.sound(preload("res://spear_thrust.wav"),2)
			for i in 2:
				if u.hp>0:
					g.supplies.strike(u,by if by else u,4)
		"snare":
			g.sound(preload("res://sword_armor.wav"),2)
			g.glow.at_unit(g.glow.SNARE,u,1.1)
			u.bound = 1
		"oil":
			g.sound(preload("res://axe_hit.wav"),2)
			g.glow.at_unit(g.glow.BLAST,u,2.0)
			g.glow.flash(Color("ffb060"),.22)
			jolt(7)
			for v in g.units.filter(func(v):return v.hp>0 and v.evil and RULES.distance(v.cell,c)<=1):
				g.supplies.strike(v,by if by else v,5)
			for n in [c]+RULES.neighbours(c):
				if g.land.inside(n) and n not in g.land.blocks and n not in walls and n not in g.land.fires and not solid(n):
					g.land.fires[n] = true
					burns[n] = g.cycle+2
	if w.left<=0:
		works.erase(c)
		maps = {}

func crew(c):
	return g.units.any(func(u):return u.hp>0 and not u.evil and not u.bound and not u.shaken and RULES.distance(u.cell,c)<=1)

func lit(c): return on and works.keys().any(func(w):return works[w].kind=="firepot" and RULES.distance(w,c)<=2)

# Engines speak at the start of every round while somebody serves them.
func volley():
	var before = shots.size()
	for c in works:
		var kind = works[c].kind
		if kind not in ["ballista","scorpion"] or not crew(c):
			continue
		var foes = g.units.filter(func(u):return u.hp>0 and u.evil and RULES.distance(u.cell,c)<=(11 if kind=="ballista" else 8))
		if kind=="ballista":
			foes.sort_custom(func(a,b):return a.hp*3+a.points/40.0>b.hp*3+b.points/40.0)
		else:
			foes.sort_custom(func(a,b):return RULES.distance(a.cell,c)<RULES.distance(b.cell,c))
		var by = hand(c)
		for u in foes.slice(0,1 if kind=="ballista" else 3):
			shots.append({from=g.pos(c)-Vector2(0,34),to=g.pos(u.cell)-Vector2(0,g.height(u)*.5),at=g.clock+shots.size()*.05})
			if randi_range(1,6)<3:
				g.say(u,"빗나감",g.PALE)
			elif RULES.pierces(clampi(RULES.wound(8 if kind=="ballista" else 4,u.d)+u.tough,2,RULES.WORST)):
				g.hurt(u,by,mini(int(u.hp),2 if kind=="ballista" else 1))
			else:
				g.say(u,"막음",g.PALE)
	if shots.size()>before:
		g.sound(preload("res://arrow_release.wav"),0)
		if shots.size()-before>1:
			g.foley.play("bow",-4)

# ---- waves
func alive(evil): return g.units.filter(func(u):return u.hp>0 and u.evil==evil)

func open_doors():
	var out = []
	for d in DOORS:
		var c = Vector2i(d[0],d[1])
		if c not in g.land.blocks and not g.occupant(c):
			out.append(c)
	return out

# Tiles the rest of the wave will enter from at the next round.
func doors(): return open_doors().slice(0,clampi(MOST-alive(true).size(),0,queue.size())) if on else []

func refill():
	for c in doors():
		var e = queue.pop_front()
		var u
		if r.active:
			r.pending.push_front(e.id)
			u = r.muster(c)
		else:
			u = g.make_unit(e.id,c)
			u.evil = true
			u.facing = -1
			r.company.shape_any(u)
			harden(u)
		if e.lord:
			u.leader = bool(e.chief)
			e.band.lord = u.serial
			if e.chief:
				u.w = maxi(int(u.w),4)
				u.hp = int(u.w)
				u.stout = 2
		else:
			u.captain = e.band.get("lord",-1)
		if e.rule:
			g.legion.bless(u,e.rule)

# Later waves and later rounds of an endless defence send older soldiers.
func harden(u):
	var n = maxi(0,wave-1)/5 # integer steps at waves 6, 11, 16
	if u.hero:
		u.w += maxi(0,n-1)
	else:
		u.f += int(n>=2)+int(n>=4)
		u.d += int(n>=3)
		u.w += int(n>=5)
	u.hp = int(u.w)

# A returning rival stands in the list under his own word.
func who(id): return r.job.rival.id if id=="rival" else id

func enlist():
	queue = []
	var count = {}
	for ids in waves[wave-1]:
		var band = {}
		for i in ids.size():
			var id = ids[i]
			var hero = g.roster[who(id)].hero
			queue.append({id=id,band=band,lord=i==0 and (hero or fort and wave%5==0 and ids==waves[wave-1][0]),chief=fort and i==0 and ids==waves[wave-1][0] and wave%5==0,rule=""})
			count[g.roster[who(id)].faction] = count.get(g.roster[who(id)].faction,0)+1
	for e in queue:
		if count[g.roster[who(e.id)].faction]>=4:
			e.rule = g.roster[who(e.id)].faction
	total = queue.size()

# From preparations to battle.
func march():
	placing = ""
	for w in works.values():
		w.fresh = false
	enlist()
	refill()
	g.legion.form(false)
	maps = {}
	r.strength = [alive(false).size(),total]
	r.screen = ""
	g.hud.round_at = g.clock+1.6
	g.line_up()
	g.index = 0
	g.begin()
	r.curtain = g.clock
	g.foley.muster()
	volley()

func round_end():
	for c in burns.keys():
		if g.cycle>=burns[c]:
			burns.erase(c)
			g.land.fires.erase(c)
	refill()

func broken(evil):
	var left = alive(evil).size()+(queue.size() if evil else 0)
	return left*2<=r.strength[int(evil)]

func check():
	if g.outcome or r.screen=="deploy":
		return
	if keep<=0 or not alive(false):
		over(false)
	elif not queue and not alive(true):
		if wave>=waves.size() and not fort:
			over(true)
		else:
			prepare()

func over(win):
	if r.active:
		r.finish(win)
	else:
		g.outcome = "승리" if win or wave>10 else "패배"
		r.record_trial()

func income(): return 5+int(wave/2.0)

# The field falls quiet: count the spoils, mend, and look at what comes next.
func prepare():
	gain = 0
	if wave:
		for u in g.units:
			if u.evil and not u.get("leaked",false):
				gain += 3 if u.hero or u.mm>=60 else 1
		gain += income()
		g.sound(preload("res://victory.wav"),-10)
	supply += gain
	wave += 1
	for u in g.units:
		g.valor.undo(u)
	# Our dead of an expedition stay on the field: they are counted, and mourned, when it is over.
	g.units = alive(false)+(g.units.filter(func(u):return u.hp<=0 and not u.evil and not u.get("guest",false)) if r.active else [])
	for c in burns:
		g.land.fires.erase(c)
	burns = {}
	queue = []
	maps = {}
	placing = ""
	for u in g.units:
		u.shaken = false
		u.stun = false
		u.down = false
		u.bound = 0
		u.foe = -1
		u.waited = false
		u.guard = false
		u.brace = false
		if u.hero and wave>1:
			u.m = mini(int(u.m0),u.m+1)
			u.will = mini(int(u.will0),u.will+1)
	if fort:
		while waves.size()<wave+1:
			waves.append(compose(waves.size()+1))
		for id in fort.get("gift",{}).get(wave,[]):
			var c = free_cell()
			if c!=g.ZERO:
				join(id,c)
		r.state.legacy.forts = r.state.legacy.get("forts",{})
		r.state.legacy.forts[fort.name] = maxi(best(fort.name),wave-1)
		if wave==11:
			r.notes = [["방어 완수",true]]
		r.save()
	g.legion.form(false)
	g.phase = "ready"
	g.clear_selection()
	g.current = g.units[0]
	r.screen = "deploy"
	g.expect(ahead())
	since = g.clock

func ahead():
	var ids = []
	for band in waves[wave-1]:
		ids.append_array(band.map(who))
	return ids

func best(name): return int(r.state.legacy.get("forts",{}).get(name,0))

# A standing defence draws up its own waves. Every fifth brings a lord.
func compose(n):
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(fort.name+str(n))
	var foe = fort.foe
	var size = mini(roundi((4+n+int(n/4.0))*fort.get("swell",1.0)),20)
	var bands = []
	var chiefs = foe.lords
	var lead = foe.boss[mini(foe.boss.size(),int(n/5.0))-1] if n%5==0 else ""
	var many = 1+int(n>=4)+int(n>=8)+int(n>=13)
	for k in many:
		var ids = []
		if k==0 and lead:
			ids.append(lead)
		elif n>1 or k:
			ids.append(chiefs[mini(chiefs.size()-1,rng.randi_range(0,int(n/3.0)))])
		bands.append(ids)
	var reach = mini(foe.men.size(),3+int(n/2.0))
	for i in size-many:
		bands[i%many].append(foe.men[rng.randi_range(0,reach-1)])
	for i in int((n-1)/3.0):
		if i<4 and foe.beasts:
			bands[i%many].append(foe.beasts[mini(foe.beasts.size()-1,rng.randi_range(0,int(n/3.0)))])
	return bands

# The expedition's enemy list becomes three waves led by its heroes.
func split(ids,parts=3):
	# Walls are worth more than half as many attackers again.
	var men_only = ids.filter(func(id):return not g.roster[who(id)].hero)
	ids = ids+men_only.slice(0,roundi(men_only.size()*.6))
	var lords = ids.filter(func(id):return g.roster[who(id)].hero)
	var men = ids.filter(func(id):return not g.roster[who(id)].hero)
	var out = []
	for k in parts:
		out.append([])
		var n = men.size()
		var from = roundi(n*[0,.25,.58,1][k])
		var to = roundi(n*[0,.25,.58,1][k+1])
		var line = men.slice(from,to)
		var heads = lords.filter(func(id):return lords.find(id)%parts==parts-1-k)
		if not heads:
			out[k].append(line)
		for j in heads.size():
			out[k].append([heads[j]]+line.slice(int(line.size()*j/float(heads.size())),int(line.size()*(j+1)/float(heads.size()))))
	return out.filter(func(w):return w.any(func(b):return not b.is_empty()))

# ---- the garrison
func free_cell(bow=false):
	# Beside the gate first, every other row, and the next line in the gaps: nobody hides his neighbour.
	var spots = []
	var near = [4,6,2,8,0,10]
	var gaps = [5,3,7,1,9]
	if bow:
		for y in near+[3,7,1,9,5]:
			spots.append(Vector2i(LINE,y))
	for x in [LINE-1,LINE-3,1]:
		for y in near:
			spots.append(Vector2i(x,y))
		for y in gaps:
			spots.append(Vector2i(maxi(1,x-1),y))
	for x in [LINE-1,LINE-2,LINE-3,LINE-4,1]:
		for y in 11:
			spots.append(Vector2i(x,y))
	for c in spots:
		if room_at(c):
			return c
	return g.ZERO

func room_at(c): return g.land.inside(c) and c.x<=LINE and c not in g.land.blocks and not solid(c) and not g.occupant(c) and not works.has(c)

func arrange(list):
	for u in list:
		u.cell = g.ZERO
	for u in list:
		u.cell = free_cell(u.bow and u.mm<50)

func join(id,c):
	var u = g.make_unit(id,c)
	u.evil = false
	u.facing = 1
	r.company.shape_any(u)
	var f = g.legion.rule(false)
	if f:
		g.legion.bless(u,f)
	return u

func men_price(id): return maxi(2,ceili(g.roster[id].points/3.5))
func lord_price(id): return maxi(6,roundi(g.roster[id].points/8.0))

# Who can still be called: [id or member, price, reason]
func recruits():
	var out = []
	var full = alive(false).size()>=HOLD
	if r.active:
		for m in r.state.army:
			if m not in r.allies and not m.get("hurt",false):
				out.append([m.id,maxi(2,ceili(r.depot.points(m)/(8.0 if g.roster[m.id].hero else 4.0))),"인원 초과" if full else "",m])
		return out
	for id in fort.men:
		out.append([id,men_price(id),"인원 초과" if full else ("전투단 만원" if g.legion.room(false)<1 else "")])
	for id in fort.heroes:
		if not g.units.any(func(u):return u.id==id):
			out.append([id,lord_price(id),"인원 초과" if full else ""])
	return out

func call_up(e):
	if e[2] or supply<e[1]:
		r.alert = e[2] if e[2] else "보급 부족"
		return
	var c = free_cell(g.roster[e[0]].shootRange>0)
	if c==g.ZERO:
		r.alert = "빈 칸 없음"
		return
	supply -= e[1]
	var u
	if r.active:
		r.allies.append(e[3])
		u = r.field_member(e[3],c)
	else:
		u = join(e[0],c)
	g.legion.form(false)
	g.current = u
	g.expect([u.id])
	g.sound(preload("res://base_contact.wav"),-4)

# ---- works
func fits(kind,c):
	if not g.land.inside(c) or c in g.land.blocks or works.has(c) or g.occupant(c) or c in g.land.fires or c.x<1 or c.x>13:
		return false
	match KINDS[kind][3]:
		"wall": return walls.get(c)=="wall"
		"home": return c.x<LINE and c.x>0
	return c not in walls

func price(kind): return 0 if stock.get(kind,0)>0 else KINDS[kind][1]

func build(kind,c):
	if not fits(kind,c):
		return false
	if supply<price(kind):
		r.alert = "보급 부족"
		return false
	var free = stock.get(kind,0)>0
	if free:
		stock[kind] -= 1
	else:
		supply -= KINDS[kind][1]
	works[c] = {kind=kind,left=KINDS[kind][2],fresh=true,free=free}
	maps = {}
	g.sound(preload("res://base_contact.wav"),-2)
	return true

func remove(c):
	var w = works[c]
	if w.fresh:
		if w.free:
			stock[w.kind] = stock.get(w.kind,0)+1
		else:
			supply += KINDS[w.kind][1]
	works.erase(c)
	maps = {}

const MENDS = {"gate":["성문 수리","+4",3],"wall":["성벽 복구","1칸",4],"heal":["치료","상처 +1",2],"might":["위력","+1",4],"will":["의지","+2",3],"fate":["운명","+1",3]}

func can_mend(k):
	var u = g.current
	match k:
		"gate": return gate<gate_max
		"wall": return walls.values().has("rubble")
		"heal": return u.hp<u.w
		"might": return u.hero and u.m<u.m0
		"will": return u.hero and u.will<u.will0
		"fate": return u.hero and u.t<u.t0
	return false

func mend(k):
	if not can_mend(k):
		return
	if supply<MENDS[k][2]:
		r.alert = "보급 부족"
		return
	supply -= MENDS[k][2]
	var u = g.current
	match k:
		"gate":
			gate = mini(gate_max,gate+4)
			for c in walls:
				if walls[c]=="open":
					walls[c] = "gate"
		"wall":
			for c in walls:
				if walls[c]=="rubble":
					walls[c] = "wall"
					break
		"heal": u.hp += 1
		"might": u.m += 1
		"will": u.will = mini(int(u.will0),u.will+2)
		"fate": u.t += 1
	maps = {}
	g.sound(preload("res://heal.wav") if k not in ["gate","wall"] else preload("res://base_contact.wav"),-3)

# Preparations when nobody is at the table (automatic play).
func steward():
	if gate<gate_max/2.0 and can_mend("gate"):
		mend("gate")
	for u in alive(false):
		g.current = u
		while u.hp<u.w and supply>=2 and u.hero:
			mend("heal")
	for tries in 12:
		var list = recruits().filter(func(e):return not e[2] and e[1]<=supply)
		if not list or alive(false).size()>=HOLD:
			break
		var here = alive(false)
		var bows = here.filter(func(u):return u.bow).size()
		var pick = list.filter(func(e):return (g.roster[e[0]].shootRange>0)==(bows*2<here.size()))
		var lords = list.filter(func(e):return g.roster[e[0]].hero)
		call_up((lords if lords and wave%2==0 else (pick if pick else list)).pick_random())
	for kind in ["ballista","scorpion","firepot","spike","oil","barricade"]:
		if works.values().filter(func(w):return w.kind==kind).size()<(1 if kind!="spike" else 2) and supply>=price(kind)+2:
			for c in {"ballista":[Vector2i(4,3),Vector2i(4,7)],"scorpion":[Vector2i(4,7),Vector2i(4,3)],"firepot":[Vector2i(6,3),Vector2i(6,7)],"spike":[Vector2i(8,5),Vector2i(8,4),Vector2i(8,6)],"oil":[Vector2i(9,5),Vector2i(9,6)],"barricade":[Vector2i(9,4)]}[kind]:
				if fits(kind,c) and build(kind,c):
					break
	r.alert = ""
	arrange(alive(false))
	g.current = g.units[0]

# How far automatic defenders dare to go. 0 hold the wall, 1 strike in front of it, 2 hunt down what is left.
func nerve():
	var foes = alive(true)
	if foes.any(func(v):return v.cell.x<LINE):
		return 0 # those inside come first
	var ours = strength(alive(false))
	var theirs = strength(foes)
	if not queue and ours>=theirs*1.25:
		return 2
	return int(ours>=theirs)

func strength(list): return list.reduce(func(sum,u):return sum+(6.0+g.roster[u.id].points)*(.4+.6*u.hp/maxf(1,u.w)),0.0)

func marksman(u): return u.bow and u.mm<50 and not "mounted" in u.traits

# What it costs to stand outside: nothing for the hunt, a little more with every step in a sally, too much otherwise.
func risk(c,u,mood):
	if c.x<=LINE or mood==2:
		return 0
	if mood==1 and not marksman(u):
		return maxi(0,c.x-LINE-2)*(2 if "mounted" in u.traits else 4)
	return 22 if "mounted" in u.traits else 60

# Walking distance to a tile for a defender. Comrades fill the rampart, so a free way over the next stretch is worth a detour.
func road(goal,u):
	var full = {}
	for v in g.units:
		if v.hp>0 and not is_same(v,u) and v.cell!=goal:
			full[v.cell] = 5
	var far = {goal:0}
	var ring = [goal]
	while ring:
		var next = []
		for c in ring:
			var d = far[c]+g.land.cost(c,u)+int(full.get(c,0))
			for n in RULES.neighbours(c):
				if g.land.inside(n) and n not in g.land.blocks and d<far.get(n,999):
					far[n] = d
					next.append(n)
		ring = next
	return far

# Automatic defenders go where the line is thin. When the odds are fair they come out to meet the enemy:
# foot over the wall, riders and giants by the gate, archers only for the hunt.
func post(u):
	var mood = nerve()
	var out = 0 if mood==0 else (99 if mood==2 else (0 if marksman(u) else 4))
	var foes = alive(true)
	if out and foes and foes.all(func(v):return v.cell.x>LINE):
		foes.sort_custom(func(a,b):return RULES.distance(a.cell,u.cell)<RULES.distance(b.cell,u.cell))
		var goal = foes[0].cell
		if mood==2 or goal.x<=LINE+out+3 or u.mm>=50 or "mounted" in u.traits:
			var way = road(goal,u)
			var near = way.get(u.cell,999)
			var best = []
			for c in g.paths:
				if c.x<=LINE+out and c not in g.land.fires and way.get(c,999)<near:
					near = way[c]
					best = g.paths[c]
			return best
	var best = []
	var top = -INF
	for c in g.paths:
		if c.x>LINE or c in g.land.fires:
			continue
		var near = 99
		for v in foes:
			near = mini(near,RULES.distance(v.cell,c)-int(v.cell.x<=LINE)*3)
		var worth = -near*2.0-g.spent[c]*.2+(6 if c in walls else 0)+(3 if u.bow and high(c) else 0)
		if worth>top:
			top = worth
			best = g.paths[c]
	return best

# ---- drawing
func piece(col,c,shift=0.0):
	g.draw_texture_rect_region(SHEET,Rect2((g.ground_at(c)-FOOT+Vector2(0,shift)).round(),CELL),Rect2(Vector2(col,ramp)*CELL,CELL))

func draw_row(y,front):
	if not front: # the keep itself stands just off the board
		piece(3 if y==5 and keep<=0 else (2 if y==5 else 0),Vector2i(-1,y))
	else:
		if y!=5:
			piece(1,Vector2i(-1,y))
	for x in [LINE]:
		var c = Vector2i(x,y)
		var kind = walls.get(c,"")
		if front:
			if kind=="wall":
				piece(1,c)
			continue
		match kind:
			"wall": piece(0,c)
			"gate": piece(3 if g.occupant(c) else 2,c)
			"open": piece(3,c)
			"rubble": piece(4,c)
	if front:
		return
	for c in works:
		if c.y==y:
			var w = works[c]
			var at = g.pos(c)
			if w.kind in ["barricade","ballista","scorpion"]:
				g.ellipse(at+Vector2(0,8),27,.34)
			var idle = w.kind in ["ballista","scorpion"] and not crew(c)
			g.draw_texture_rect_region(WORKS,Rect2((at-Vector2(36,54)).round(),Vector2(72,72)),Rect2(ORDER.find(w.kind)*72,0,72,72),Color(.55,.55,.62) if idle else Color.WHITE)

func draw_marks():
	for c in walls:
		if walls[c]=="gate":
			var at = g.pos(c)-Vector2(26,74)
			g.hud_bar(Rect2(at,Vector2(52,7)),gate,gate_max,g.GOLD)
	for c in works:
		var w = works[c]
		var most = KINDS[w.kind][2]
		if most>1 and w.left<most:
			for k in most:
				g.draw_rect(Rect2(g.pos(c)+Vector2(-most*4.0+k*8,16),Vector2(6,4)),g.GOLD if k<w.left else Color(.1,.08,.06,.8))
	shots = shots.filter(func(s):return g.clock-s.at<.9)
	for s in shots:
		if g.clock>=s.at:
			g.shot(s.from,s.to,g.clock-s.at,false)

func paint():
	for y in g.BOARD.y:
		var c = Vector2i(0,y)
		if c not in g.land.blocks:
			g.hex(c,g.GOLD,.16,.62,2)
	if placing and r.screen=="deploy":
		for c in g.cells:
			if fits(placing,c):
				g.hex(c,g.GREEN,.14,.5,1.5)
	if r.screen=="":
		for c in doors():
			g.hex(c,g.RED,.10+.06*sin(g.clock*4),.55,2)

func goal(): return "웨이브 %d"%wave+("" if fort else "/%d"%waves.size())
