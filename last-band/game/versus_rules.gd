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
const JAVELIN = preload("res://javelins.gd")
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

const Terrain = preload("res://terrain.gd")
const Powers = preload("res://versus_powers.gd")
# Only the preset index travels over the wire. Old rooms keep the open field.
const MAPS = [
	{"name":"평원","walls":{},"trees":{}},
	{"name":"숲길","walls":{15:0,17:0,48:4,50:4},"trees":{3:8,7:8,24:9,30:9,58:9,62:9,71:8}},
	{"name":"옛 성터","walls":{4:5,6:5,25:4,29:4,47:5,51:5,70:4,72:4},"trees":{13:8,19:8,37:9,39:9,59:9,61:9}},
	{"name":"잿빛 고개","walls":{3:2,7:2,16:6,26:2,28:2,46:2,52:2,60:6},"trees":{14:11,18:11,49:11,69:11,73:11}}
]
var arena = 1
# Warband-3 retains its old one-use powers on reconnect.
var powers = Powers.new()
const Campaign = preload("res://versus_campaign.gd")
var campaign = Campaign.new()
var full = true

# Room versions before warband-4 have no action point pool.
static func campaign_mode(s):
	return s.has("ap")

func _init():
	costs.javelin = ["로한 투창",JAVELIN.PRICE]
	campaign.attach(campaign)

func _notification(what):
	if what==NOTIFICATION_PREDELETE:campaign.attach(null)

var landscapes = {}

static func field(s):
	return MAPS[int(s.get("arena",0))]

func sight(s,a,b):
	var index = int(s.get("arena",0))
	if not index:return true
	if not landscapes.has(index):
		var land = Terrain.new()
		for c in MAPS[index].walls:land.blocks[xy(c)] = MAPS[index].walls[c]
		landscapes[index] = land
	return landscapes[index].sight(xy(a),xy(b))

func book(a):
	return campaign.book(a.id,roster[a.id]) if a.has("mods") else powers.book(a.id,roster[a.id])

func targets(s,i,slot):
	var options_ = {}
	if not ready(s,i) or not s.get("arena",0):return options_
	var a = s.units[i]
	if a.has("mods"):
		if not book(a).has(slot):return {}
		campaign.prepare(self,s,i)
		return campaign.options(slot)
	if a.get(slot,true) or not book(a).has(slot):return options_
	var power = book(a)[slot]
	var ranged = power.aim in ["shot","bolt"]
	var friend = power.aim in ["ally","heal"]
	var radius = reach(profile(a)) if power.aim=="shot" else power.reach
	for b in s.units:
		if not b.hp:continue
		var d = R.distance(xy(a.cell),xy(b.cell))
		if ranged and b.side!=a.side and d==1:return {}
		if d>radius or friend!=(b.side==a.side) or not sight(s,a.cell,b.cell):continue
		if power.aim=="heal" and b.hp>=roster[b.id].w:continue
		if power.effect=="aim" and reach(profile(b))==1:continue
		if power.effect==b.get("status",""):continue
		options_[int(b.cell)] = slot
	return options_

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
func profile(a,expiring=null,index=-1):
	var u = roster[a.id]
	var item = a.get("gear","")
	if not item and not a.get("status","") and not a.has("mods"):return u
	var equipped = u.duplicate()
	var mods = COMPANY.BASE[item][0] if item and item!="javelin" else {}
	if item=="javelin":JAVELIN.arm(equipped,a.id)
	for key in mods:equipped[key] = u.get(key,0)+mods[key]
	if a.has("mods"):
		Campaign.apply(a,equipped)
		if expiring:
			for loan in expiring.loans:
				if loan[0]==index:equipped[loan[1]] = equipped.get(loan[1],0)-loan[2]
		equipped.t = campaign.base(a.id,u).t+int(item=="guardian_feather")
	else:Powers.modify(equipped,a.get("status",""))
	return equipped

func fits(id,item):
	if not item is String:return false
	if item=="javelin":return id in JAVELIN.MEN
	return item=="" or (ITEMS.has(item) and (item!="arrowhead" or reach(roster[id])>1))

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
	if arena:st.arena = arena
	campaign.roster = roster
	if arena and full:st.merge({"fires":[],"ap":0})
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
			if arena:
				# Damage, eliminations, healing and successful Fate saves.
				st.units.back().merge({"record":[0,0,0,0],"status":"","act":false,"cast":false})
				if full:campaign.seed_unit(st.units.back(),roster[id])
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
	if not integer(s.get("arena",0),MAPS.size()):return false
	if campaign_mode(s)!=(full and s.get("arena",0)>0):return false
	if s.has("fires")!=campaign_mode(s):return false
	if campaign_mode(s):
		if not s.fires is Array or not integer(s.get("ap"),100):return false
		for c in s.fires:
			if not integer(c,SIZE):return false
	var occupied = []
	for a in s.units:
		if not a is Dictionary or a.has("mods")!=campaign_mode(s) or not integer(a.get("side"),2) or not integer(a.get("cell"),SIZE) or not roster.has(a.get("id")):
			return false
		if s.get("arena",0):
			if not a.get("record") is Array or a.record.size()!=4:return false
			for count in a.record:
				if not integer(count,1000):return false
			if not Powers.STATUS.has(a.get("status")) or not a.get("act") is bool or not a.get("cast") is bool:return false
			if int(a.cell) in field(s).walls:return false
			if campaign_mode(s):
				if not Campaign.valid_unit(self,s,a):return false

		if not fits(a.id,a.get("gear","")) or (campaign_mode(s) and not a.has("gear")):return false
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
	if not e.get("path",[]) is Array or e.get("path",[]).size()>SIZE:return false
	for cell in e.get("path",[]):
		if not integer(cell,SIZE):return false
	for flag in ["missed","saved","charge"]:
		if not e.get(flag,false) is bool:return false
	if campaign_mode(s) and (e.has("power") or e.get("kind")=="power"):
		if e.get("kind")!="power" or not e.get("power") is String or not integer(e.get("actor"),s.units.size()) or not integer(e.get("target"),s.units.size()):return false
		if not Campaign.valid_power(self,s,e,s.units[int(e.actor)]):return false
	elif e.has("power") or e.get("kind")=="power":
		var slot = e.get("power")
		if not s.get("arena",0) or slot not in Powers.SLOTS or not integer(e.get("actor"),s.units.size()):return false
		var user = s.units[int(e.actor)]
		if not book(user).has(slot) or not user[slot] or not integer(e.get("target"),s.units.size()):return false
		var action = "power" if book(user)[slot].aim in ["ally","foe","heal"] else "hit"
		if e.get("kind")!=action:return false
	if e.get("kind")=="hit" and not integer(e.get("target",e.get("victim")),s.units.size()):return false
	return e.get("kind") in ["giveup","move","hit","guard","power"] and integer(e.get("actor"),s.units.size()) and integer(e.get("from"),SIZE) and integer(e.get("to"),SIZE) and integer(e.get("victim"),s.units.size()) and integer(e.get("loss"),100) and e.get("shot") is bool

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
	var steps = speed(u)
	var may_hit = true
	if campaign_mode(s):
		var actor = campaign.prepare(self,s,int(i))
		may_hit = not actor.bound and campaign.ap>=3
		steps = mini(speed(profile(a,a if s.locked==-1 else null,i)),campaign.ap)
	var adjacent = false
	for b in s.units:
		if b.hp and b.side!=a.side and R.distance(xy(a.cell),xy(b.cell))==1:adjacent = true
	for b in s.units:
		if may_hit and b.hp and b.side!=a.side and R.distance(xy(a.cell),xy(b.cell))<=(1 if adjacent else reach(u)) and sight(s,a.cell,b.cell):
			actions[int(b.cell)] = "hit"
	if s.locked!=-1 and (not campaign_mode(s) or a.moved):return actions
	var board = field(s)
	var flight = "flying" in u.traits
	var queue = [int(a.cell)]
	var distance = {int(a.cell):0}
	# A ground fighter must finish a move when entering enemy contact.
	for cell in queue:
		if distance[cell]>=steps:continue
		if cell!=a.cell and "flying" not in u.traits:
			var engaged = false
			for b in s.units:
				if b.hp and b.side!=a.side and R.distance(xy(cell),xy(b.cell))==1:engaged = true
			if engaged:continue
		for p in R.neighbours(xy(cell)):
			if p.x<0 or p.x>=COLS or p.y<0 or p.y>=ROWS:continue
			var dest = p.x+p.y*COLS
			var cost = 2 if dest in board.trees and not flight and "ranger" not in u.traits else 1
			var path_cost = distance[cell]+cost
			if path_cost>steps or path_cost>=distance.get(dest,999):continue
			if dest not in board.walls and dest not in s.get("fires",[]) and at(s,dest)<0:actions[dest] = "move"
			elif not flight:continue
			if parents!=null:parents[dest] = cell
			distance[dest] = path_cost
			queue.append(dest)
	return actions

# The active fighter drops guard at the start of the order. Share every
# modifier with the roll so the preview also works after moving or swapping gear.
func matchup(s,i,j,slot=""):
	var a = s.units[i]
	var b = s.units[j]
	# The actor's previous loans also end on the first order in the preview.
	if campaign_mode(s) and s.locked==-1 and (a.loans or a.mark or a.shaken or a.down):
		var prepared = s.duplicate(true)
		Campaign.cleanup(prepared,i)
		a = prepared.units[i]
		b = prepared.units[j]
		a.shaken = false
		a.down = false
	var u = profile(a)
	var v = profile(b)
	var power = book(a)[slot] if slot else {}
	var effect = power.get("effect","")
	var magic = power.get("aim")=="bolt"
	var shot = R.distance(xy(a.cell),xy(b.cell))>1
	var charge = not shot and s.locked==i and (not campaign_mode(s) or a.moved or s.ap==0) and "mounted" in u.traits and "mounted" not in v.traits
	var strength = 3+u.get("pull",0) if shot else u.s
	var attacks = 1 if shot else int(u.a)+int(charge)
	var replies = int(v.a)
	var cover = shot and not magic and field(s).trees.has(int(b.cell))
	var aim = int(u.shootValue)+int(cover)+2*int(b.get("status")=="veil")-int(a.get("status")=="aim")
	match effect:
		"axe":attacks += 2
		"duel":attacks += 1
		"horn","slayer":
			attacks += 1
			replies = 1 if effect=="slayer" else maxi(1,replies-1)
		"triple","volley","pierce":
			aim -= 1
			if effect=="pierce":strength += 2
			else:attacks = 3 if effect=="triple" else 2
	if magic:
		aim = power.difficulty
		strength = {"dart":9,"flame":5,"blast":6,"flood":4,"chill":9}[effect]
		attacks = {"flame":2,"flood":3}.get(effect,1)
	var need = R.wound(strength,v.d+int(b.guard and effect!="blast"))
	match effect:
		"crown","sunder":need = maxi(2,need-1)
		"hammer":need = mini(3,need)
		"breaker":need = mini(4,need)
		"chill":need = 1
	# A temporary defensive bonus on the actor also applies to a counter.
	var d = {"shot":shot,"charge":charge,"aim":clampi(aim,1,6),"fight":signi(int(u.f-v.f)),
		"attacks":attacks,"replies":replies,"need":need,"back":R.wound(v.s,u.d),
		"cover":cover,"ignore_fate":effect=="crown"}
	if campaign_mode(s):Campaign.modify_matchup(d,a,b,u,v,i,j)
	return d

# Chance of losing at least one wound. For each successful penetration a
# remaining Fate point cancels it on 4+, even if another blow already landed.
static func wound_chance(n,need,fate,again=false):
	if need==1:return 1.0 if n>fate else 1.0-pow(.5,n)
	var p = R.share(need)
	if again:p = 1-pow(1-p,2)
	var safe = pow(1-p,n)
	var term = safe
	for k in range(1,mini(n,int(fate))+1):
		term *= (n-k+1)*p*.5/(k*(1-p))
		safe += term
	return 1-safe

func forecast(s,i,j,slot=""):
	var d = matchup(s,i,j,slot)
	var win = 0.0
	if d.shot:
		win = clampf((7.0-d.aim)/6,0,1)
		if d.get("aim_again"):win = 1-pow(1-win,2)
	else:
		var tie = .5+.5*d.fight
		for k in range(1,7):
			var lower = pow((k-1)/6.0,d.get("parry",d.replies))
			win += R.odds_of(d.get("dice",d.attacks),k)*(lower+tie*R.odds_of(d.get("parry",d.replies),k))
	d.damage = win*wound_chance(d.attacks,d.need,0 if d.ignore_fate else s.units[j].fate,d.get("repeat",false))
	d.risk = 0.0 if d.shot else (1-win)*wound_chance(d.replies,d.back,s.units[i].fate,d.get("reply_repeat",false))
	return d

func strike(s,i,j,e):
	var d = matchup(s,i,j,e.get("power",""))
	e.victim = j
	e.target = j
	e.shot = d.shot
	if d.shot:
		if randi_range(1,6)<d.aim and (not d.get("aim_again") or randi_range(1,6)<d.aim):
			e.missed = true
			return
	else:
		e.charge = d.charge
		var diff = R.best_roll(d.get("dice",d.attacks))-R.best_roll(d.get("parry",d.replies))
		if diff<0 or (diff==0 and (d.fight<0 or (d.fight==0 and randf()<.5))):
			e.victim = i
	var target = s.units[e.victim]
	var need = d.need if e.victim==j else d.back
	var hits = d.attacks if e.victim==j else d.replies
	for k in hits:
		if target.hp and (R.pierces(need) or d.get("repeat" if e.victim==j else "reply_repeat",false) and R.pierces(need)):
			if target.fate and not (d.ignore_fate and e.victim==j):
				target.fate -= 1
				if randi_range(1,6)>=4:
					e.saved = true
					if target.has("record"):target.record[3] += 1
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
		for a in s.units:
			a.used = false
			if campaign_mode(s):
				a.act = false
				a.cast = false
				a.spree = false
				a.moved = false
				a.again = 0
		s.round += 1
		s.turn = 1-s.turn
	elif available[int(1-s.turn)]:s.turn = 1-s.turn

# Ignore stale/replayed orders even when a player gets successive activations.
func order(s,side,c):
	if not c is Dictionary or s.winner!=-1 or c.get("rev")!=s.rev:return false
	var kind = c.get("kind")
	if kind not in ["giveup","move","guard","hit","act","cast"]:return false
	if kind=="giveup":
		s.winner = 1-side
		s.event = {"kind":kind,"actor":0,"victim":0,"loss":0,"from":0,"to":0,"shot":false}
		s.rev += 1
		return true
	if s.turn!=side or not ready(s,c.get("actor")) or not integer(c.get("to"),SIZE):return false
	var i = int(c.actor)
	var dest = int(c.to)
	var parents = {}
	var special = kind in Powers.SLOTS
	var slot = c.get("spell","") if kind=="cast" and campaign_mode(s) else kind
	if special:
		if not (slot is String or slot is StringName) or (kind=="cast" and slot=="act") or not targets(s,i,slot).has(dest):return false
		if kind=="cast" and campaign_mode(s) and (not integer(c.get("dice"),mini(4,int(campaign.current.will))+1) or not c.dice):return false
	elif kind!="guard" and options(s,i,parents).get(dest)!=kind:return false
	var a = s.units[i]
	var e = {"kind":kind,"actor":i,"victim":i,"from":a.cell,"to":dest,"shot":false,"loss":0}
	s.event = e
	s.rev += 1
	if campaign_mode(s):
		campaign.prepare(self,s,i)
		if special:
			campaign.perform(slot,xy(dest),int(c.dice) if kind=="cast" else 1,e)
			a[kind] = true
			a.uses += 1
		campaign.commit(s,e)
		s.locked = i
		if special:
			if not a.hp or not s.units.any(func(b):return b.hp and b.side!=a.side):
				a.used = true
				s.locked = -1
				advance(s)
			return true
		if kind=="move":
			e.path = route(parents,dest)
			a.cell = dest
			a.moved = true
			var u = profile(a)
			for step in e.path.slice(1):
				s.ap -= 2 if step in field(s).trees and "flying" not in u.traits and "ranger" not in u.traits else 1
			return true
		if kind=="guard":a.guard = not a.bound
		if kind=="hit":
			strike(s,i,at(s,dest),e)
			var hitter = s.units[e.target if e.victim==i else i]
			hitter.record[0] += e.loss
			if not s.units[e.victim].hp:hitter.record[1] += 1
			if campaign.after_hit(self,s,e) and s.units.any(func(b):return b.hp and b.side!=a.side):return true
		a.bound = false
		a.used = true
		s.locked = -1
		s.ap = 0
		advance(s)
		return true
	a.guard = kind=="guard"
	if kind=="move":
		e.path = route(parents,dest)
		a.cell = dest
		s.locked = i
		return true
	if special:
		e.power = kind
		a[kind] = true
		var power = book(a)[kind]
		if power.aim in ["ally","foe","heal"]:
			e.kind = "power"
			e.target = at(s,dest)
			var b = s.units[e.target]
			if power.aim=="heal":
				b.hp += 1
				a.record[2] += 1
			else:b.status = power.effect
		else:e.kind = "hit"
	if e.kind=="hit":
		strike(s,i,at(s,dest),e)
		if s.get("arena",0):
			var hitter = s.units[e.target if e.victim==i else i]
			hitter.record[0] += e.loss
			if not s.units[e.victim].hp:hitter.record[1] += 1
	if a.has("status") and not (e.kind=="power" and e.target==i and book(a)[kind].aim!="heal"):
		a.status = ""
	a.used = true
	s.locked = -1
	advance(s)
	return true
