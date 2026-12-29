extends RefCounted
# Only the host rolls dice. All positions, including those on the wire, are
# row-major odd-r hexes in the same orientation on both screens.
const R = preload("res://rules.gd")
const GOLD = 600
const MIN_GOLD = 200
const MAX_GOLD = 2000
const STEP = 100
const LIMIT = 8
const COMPANY = preload("res://company.gd")
const ITEMS = {
	"whetstone":"결투 +1", "pike":"근접 힘 +1", "plate":"방어 +1",
	"ranger_boots":"이동 +1", "guardian_feather":"운명 +1", "arrowhead":"사격 힘 +1"
}
var budget = GOLD
var costs = JSON.parse_string(FileAccess.get_file_as_string("res://lore.json")).costs
const SIDES = ["good","evil"]
const COLS = 11
const ROWS = 7
const SIZE = COLS*ROWS
const LAST = 20
var roster

static func valid_budget(value):
	return integer(value,MAX_GOLD+1) and value>=MIN_GOLD and int(value)%STEP==0

func price(item):
	return int(costs[item][1]) if item else 0

func cost(ids,gear=[]):
	var total = 0
	for id in ids:
		total += int(roster[id].price)
	for item in gear:total += price(item)
	return total

# The wire format contains item identifiers only. Compute every modifier here.
func profile(a):
	var u = roster[a.id]
	var item = a.get("gear","")
	if not item:return u
	var equipped = u.duplicate()
	var mods = COMPANY.BASE[item][0]
	for key in mods:equipped[key] = u.get(key,0)+mods[key]
	return equipped

func fits(id,item):
	return item is String and (item=="" or (ITEMS.has(item) and (item!="arrowhead" or reach(roster[id])>1)))

func valid(ids,side,gear=[]):
	if not ids is Array or ids.is_empty() or ids.size()>LIMIT:
		return false
	if not gear is Array or (gear.size()!=0 and gear.size()!=ids.size()):return false
	var seen = []
	for i in ids.size():
		var id = ids[i]
		if not id is String or not roster.has(id):
			return false
		if gear and not fits(id,gear[i]):return false
		var u = roster[id]
		if u.side!=SIDES[side] or (u.unique and u.unique in seen):
			return false
		seen.append(u.unique)
	return cost(ids,gear)<=budget

func start(good,evil,good_gear=[],evil_gear=[]):
	if not valid(good,0,good_gear) or not valid(evil,1,evil_gear):
		return {}
	var st = {"units":[],"round":1,"rev":1,"turn":randi_range(0,1),"locked":-1,"winner":-1,"event":{}}
	for side in 2:
		var ids = [good,evil][side]
		var gear = [good_gear,evil_gear][side]
		for i in ids.size():
			var id = ids[i]
			# Leave room above the centre for wings to open without obscuring a fighter.
			var row = [3,1,5,0,4,0,6,6][i]
			var col = 1 if i in [0,5,6] else 0
			var cell = row*COLS+(col if not side else COLS-1-col)
			var item = gear[i] if gear else ""
			st.units.append({"id":id,"gear":item,"side":side,"cell":cell,"hp":int(roster[id].w),"fate":int(roster[id].t)+int(item=="guardian_feather"),"used":false,"guard":false})
	return st

static func integer(x,limit):
	return (x is int or x is float) and x>=0 and x<limit and int(x)==x

# Guest receives plain JSON, never objects or resource paths.
func snapshot(s):
	if not s is Dictionary or not s.get("units") is Array or not integer(s.get("turn"),2):
		return false
	if not integer(s.get("rev"),10000) or not integer(s.get("round"),LAST+1) or (s.get("winner")!=-1 and not integer(s.get("winner"),3)):
		return false
	var ids = [[],[]]
	var gear = [[],[]]
	var occupied = []
	for a in s.units:
		if not a is Dictionary or not integer(a.get("side"),2) or not integer(a.get("cell"),SIZE) or not roster.has(a.get("id")):
			return false
		if not fits(a.id,a.get("gear","")):return false
		gear[int(a.side)].append(a.get("gear",""))
		if not integer(a.get("hp"),roster[a.id].w+1) or not integer(a.get("fate"),profile(a).t+1) or not a.get("guard") is bool or not a.get("used") is bool:
			return false
		if a.hp:
			if a.cell in occupied:return false
			occupied.append(a.cell)
		ids[int(a.side)].append(a.id)
	if not valid(ids[0],0,gear[0]) or not valid(ids[1],1,gear[1]):return false
	if s.get("locked")!=-1 and not integer(s.get("locked"),s.units.size()):return false
	var e = s.get("event")
	if not e is Dictionary:return false
	if e.is_empty():return true
	if not e.get("path",[]) is Array or e.get("path",[]).size()>7:return false
	for cell in e.get("path",[]):
		if not integer(cell,SIZE):return false
	for flag in ["missed","saved","charge"]:
		if not e.get(flag,false) is bool:return false
	if e.get("kind")=="hit" and not integer(e.get("target",e.get("victim")),s.units.size()):return false
	return e.get("kind") in ["giveup","move","hit","guard"] and integer(e.get("actor"),s.units.size()) and integer(e.get("from"),SIZE) and integer(e.get("to"),SIZE) and integer(e.get("victim"),s.units.size()) and integer(e.get("loss"),100) and e.get("shot") is bool

static func xy(c):
	return Vector2i(int(c)%COLS,int(c)/COLS)

static func at(s,cell):
	for i in s.units.size():
		if s.units[i].hp and s.units[i].cell==cell:return i
	return -1

static func ready(s,i):
	if not integer(i,s.units.size()) or s.winner!=-1:return false
	var a = s.units[int(i)]
	return a.hp>0 and not a.used and a.side==s.turn and (s.locked==-1 or s.locked==i)

static func speed(u):
	return (5 if "flying" in u.traits else clampi(roundi(u.move/100.0),2,5))+int(u.get("budget",0))

static func reach(u):
	return clampi(roundi(u.shootRange/120.0),2,7) if u.shootRange>0 and u.shootValue>0 else 1

static func route(parents,dest):
	var path = [dest]
	while parents.has(path[0]):path.push_front(parents[path[0]])
	return path

func options(s,i,parents=null):
	var actions = {}
	if not ready(s,i):return actions
	var a = s.units[int(i)]
	var u = profile(a)
	var adjacent = false
	for b in s.units:
		if b.hp and b.side!=a.side and R.distance(xy(a.cell),xy(b.cell))==1:adjacent = true
	for b in s.units:
		if b.hp and b.side!=a.side and R.distance(xy(a.cell),xy(b.cell))<=(1 if adjacent else reach(u)):
			actions[int(b.cell)] = "hit"
	if s.locked!=-1:return actions
	var queue = [int(a.cell)]
	var distance = {int(a.cell):0}
	# A ground fighter must finish a move when entering enemy contact.
	for cell in queue:
		if distance[cell]>=speed(u):continue
		if cell!=a.cell and "flying" not in u.traits:
			var engaged = false
			for b in s.units:
				if b.hp and b.side!=a.side and R.distance(xy(cell),xy(b.cell))==1:engaged = true
			if engaged:continue
		for p in R.neighbours(xy(cell)):
			if p.x<0 or p.x>=COLS or p.y<0 or p.y>=ROWS:continue
			var dest = p.x+p.y*COLS
			if distance.has(dest):continue
			if at(s,dest)<0:actions[dest] = "move"
			elif "flying" not in u.traits:continue
			if parents!=null:parents[dest] = cell
			distance[dest] = distance[cell]+1
			queue.append(dest)
	return actions

# The active fighter drops guard at the start of the order. Share every
# modifier with the roll so the preview also works after moving or swapping gear.
func matchup(s,i,j):
	var a = s.units[i]
	var b = s.units[j]
	var u = profile(a)
	var v = profile(b)
	var shot = R.distance(xy(a.cell),xy(b.cell))>1
	var charge = not shot and s.locked==i and "mounted" in u.traits and "mounted" not in v.traits
	var strength = 3+u.get("pull",0) if shot else u.s
	return {"shot":shot,"charge":charge,"aim":int(u.shootValue),"fight":signi(int(u.f-v.f)),
		"attacks":1 if shot else int(u.a)+int(charge),"replies":int(v.a),
		"need":R.wound(strength,v.d+int(b.guard)),"back":R.wound(v.s,u.d)}

# Chance of losing at least one wound. For each successful penetration a
# remaining Fate point cancels it on 4+, even if another blow already landed.
static func wound_chance(n,need,fate):
	var p = R.share(need)
	var safe = pow(1-p,n)
	var term = safe
	for k in range(1,mini(n,int(fate))+1):
		term *= (n-k+1)*p*.5/(k*(1-p))
		safe += term
	return 1-safe

func forecast(s,i,j):
	var d = matchup(s,i,j)
	var win = 0.0
	if d.shot:
		win = clampf((7.0-d.aim)/6,0,1)
	else:
		var tie = .5+.5*d.fight
		for k in range(1,7):
			var lower = pow((k-1)/6.0,d.replies)
			win += R.odds_of(d.attacks,k)*(lower+tie*R.odds_of(d.replies,k))
	d.damage = win*wound_chance(d.attacks,d.need,s.units[j].fate)
	d.risk = 0.0 if d.shot else (1-win)*wound_chance(d.replies,d.back,s.units[i].fate)
	return d

func strike(s,i,j,e):
	var d = matchup(s,i,j)
	e.victim = j
	e.target = j
	e.shot = d.shot
	if d.shot:
		if randi_range(1,6)<d.aim:
			e.missed = true
			return
	else:
		e.charge = d.charge
		var diff = R.best_roll(d.attacks)-R.best_roll(d.replies)
		if diff<0 or (diff==0 and (d.fight<0 or (d.fight==0 and randf()<.5))):
			e.victim = i
	var target = s.units[e.victim]
	var need = d.need if e.victim==j else d.back
	var hits = d.attacks if e.victim==j else d.replies
	for k in hits:
		if target.hp and R.pierces(need):
			if target.fate:
				target.fate -= 1
				if randi_range(1,6)>=4:
					e.saved = true
					continue
			target.hp -= 1
			e.loss += 1

func advance(s):
	var alive = [0,0]
	var available = [false,false]
	for a in s.units:
		if a.hp:
			alive[int(a.side)] += int(a.hp)
			if not a.used:available[int(a.side)] = true
	if 0 in alive:
		s.winner = 0 if alive[0] else 1
	elif not true in available:
		if s.round>=LAST:
			s.winner = 2 if alive[0]==alive[1] else int(alive[1]>alive[0])
			return
		for a in s.units:a.used = false
		s.round += 1
		s.turn = 1-s.turn
	elif available[int(1-s.turn)]:s.turn = 1-s.turn

# Ignore stale/replayed orders even when a player gets successive activations.
func order(s,side,c):
	if not c is Dictionary or s.winner!=-1 or c.get("rev")!=s.rev:return false
	var kind = c.get("kind")
	if kind not in ["giveup","move","guard","hit"]:return false
	if kind=="giveup":
		s.winner = 1-side
		s.event = {"kind":kind,"actor":0,"victim":0,"loss":0,"from":0,"to":0,"shot":false}
		s.rev += 1
		return true
	if s.turn!=side or not ready(s,c.get("actor")) or not integer(c.get("to"),SIZE):return false
	var i = int(c.actor)
	var dest = int(c.to)
	var parents = {}
	if kind!="guard" and options(s,i,parents).get(dest)!=kind:return false
	var a = s.units[i]
	s.event = {"kind":kind,"actor":i,"victim":i,"from":a.cell,"to":dest,"shot":false,"loss":0}
	s.rev += 1
	a.guard = kind=="guard"
	if kind=="move":
		s.event.path = route(parents,dest)
		a.cell = dest
		s.locked = i
	else:
		if kind=="hit":strike(s,i,at(s,dest),s.event)
		a.used = true
		s.locked = -1
		advance(s)
	return true
