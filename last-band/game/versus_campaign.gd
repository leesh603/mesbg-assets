extends RefCounted
# The campaign modules take a battle as their context. Project the small,
# JSON-safe room into campaign fighters for one query or authoritative order.
# Only commit() writes the results back. Never serialize references to fighters.
const R = preload("res://rules.gd")
const RULES = R
const GIANT = preload("res://colossus.gd")
const Magic = preload("res://magic.gd")
const Valor = preload("res://valor.gd")
const BOARD = Vector2i(11,7)
const RED = Color.RED
const PALE = Color.WHITE
const BLUE = Color.SKY_BLUE
const GREEN = Color.GREEN
const GOLD = Color.GOLD
const FIELDS = ["f","s","d","a","budget","courage","reroll","hold","aimed","calm","chain","veil","tough","riposte"]
const MARKS = ["reroll","woundBonus","cap","killMight","shotBonus","shotReroll","push","leech","leechWill","spectral","shotCap"]
const COUNTS = ["m","will","gift","boon","again","uses","weakness","dread"]
const FLAGS = ["down","bound","shaken","moved","spree","act","cast"]
var dice = preload("res://dice.gd").new()
var valor = Valor.new()
var magic = Magic.new()
var arts = preload("res://arts.gd").new()
var profile = preload("res://profile.gd").new()
var supplies = preload("res://supplies.gd").new()
var glow = preload("res://glow.gd").new()
var legion = preload("res://legion.gd").new()
var land = preload("res://terrain.gd").new()
var run = {"siege":preload("res://siege.gd").new(),"plays":{"r":false},"state":{"shake":false}}
var cache = {}
var roster = {}
const companies = preload("res://companies.gd")
var templates = {}
var current
var units = []
var cycle = 1
var ap = 0
var target = null
var clock = 0.0
var spirit = [0,0]
var history = []
var phase = ""
var memo = []
var elapsed = 0
var route = []
var words = {}
class Audio:
	var cue = ""
	func skill(key,_volume=0): cue = key
var foley = Audio.new()

func attach(context):
	for part in [valor,magic,arts,profile,supplies,glow,legion]:part.g = context

func base(id,data):
	if templates.has(id):return templates[id]
	var u = data.duplicate()
	u.id = id
	u.evil = u.side=="evil"
	u.bow = u.shootRange>0
	u.reach = clampi(roundi(u.shootRange/160.0),3,8) if u.bow else 1
	u.budget = clampi(roundi(u.move/45.0),5,9)
	u.relics = []
	u.shielded = false
	u.captain = -1
	u.caught = false
	u.leader = false
	u.fell = false
	u.brace = false
	profile.ready(u)
	valor.ready(u)
	valor.caps(u)
	magic.ready(u)
	templates[id] = u
	return u

func book(id,data):
	if cache.has(id):return cache[id]
	var u = base(id,data)
	var result = {}
	if u.hero:
		var act = u.act
		var aim = act.select.get_slice(":",0)
		result["act"] = {"key":valor.lore.heroes.get(id,""),"title":act.name,"effect":"act","aim":aim,
			"text":valor.describe(act),"cost":int(act.cost),"resource":act.resource,"limit":int(act.limit),
			"reach":{"self":0,"ally":Valor.NEAR,"foe":Valor.NEAR+1,"contact":1,"shot":u.reach}[aim]}
	for id_ in u.spells:
		var row = Magic.LIST[id_]
		result[id_] = {"key":id_,"title":row[0],"effect":id_,"difficulty":row[1],"reach":row[2],"aim":row[3],"text":row[4]}
	cache[id] = result
	return result

func seed_unit(a,data):
	var u = base(a.id,data)
	for k in COUNTS:a[k] = 0
	for k in FLAGS:a[k] = false
	a.m = int(u.m)
	a.will = int(u.will)
	a.fate = int(u.t)+int(a.gear=="guardian_feather")
	a.mark = {}
	a.mods = {}
	a.loans = []

func circle(u,far):
	return units.filter(func(v):return v.hp>0 and v.evil==u.evil and R.distance(u.cell,v.cell)<=far)

func occupant(c):
	for v in units:
		if v.hp>0 and v.cell==c:return v
	return null

func pos(c):return Vector2(c.x+.5*(c.y%2),c.y*.8660254)
func index(c):return c.x+BOARD.x*c.y
func say(u,text,_color):words[u.serial] = text
func hands_off(_u):return false
func clear_picks():target = null
func sound(_clip,_volume):pass

func hurt(v,_by,n):
	v.hp = maxi(0,v.hp-n)
	if not v.hp:expire(v.serial)

func topple(v,sure=false):
	if v.hp<=0 or v.down or v.mm>=60 or "mounted" in v.traits or "flying" in v.traits or arts.firm(v) or not sure and profile.stands(v):return false
	v.down = true
	v.guard = false
	say(v,"넘어짐",RED)
	return true

func shove(v,by,steps=1):
	if v.hold:return
	for _step in steps:
		var way = pos(by.cell).direction_to(pos(v.cell))
		var open = R.neighbours(v.cell).filter(func(c):return c.x>=0 and c.y>=0 and c.x<BOARD.x and c.y<BOARD.y and R.distance(c,by.cell)>=2 and c not in land.blocks and c not in land.fires and not occupant(c))
		if not open:break
		open.sort_custom(func(a,b):return pos(v.cell).direction_to(pos(a)).dot(way)>pos(v.cell).direction_to(pos(b)).dot(way))
		v.cell = open[0]

# Sources own their loans. Stacked effects from two heroes expire independently.
func expire(i):
	var u = units[i]
	for item in u.loans:
		var v = units[int(item[0])]
		v[item[1]] -= item[2]
		v.mods[item[1]] = v.mods.get(item[1],0)-item[2]
		if not v.mods[item[1]]:v.mods.erase(item[1])
	u.loans = []
	u.mark = {}

func prepare(r,s,i):
	units = []
	words.clear()
	history = []
	glow.clear()
	foley.cue = ""
	profile.stale = true
	cycle = int(s.round)
	land.size = BOARD
	land.blocks.clear()
	land.woods.clear()
	land.fires.clear()
	for c in r.field(s).walls:land.blocks[r.xy(c)] = 1
	for c in r.field(s).trees:land.woods[r.xy(c)] = true
	for c in s.fires:land.fires[r.xy(c)] = true
	for j in s.units.size():
		var a = s.units[j]
		var u = base(a.id,r.roster[a.id]).duplicate()
		u.serial = j
		u.cell = r.xy(a.cell)
		u.hp = int(a.hp)
		u.t = int(a.fate)
		u.t0 += int(a.gear=="guardian_feather")
		u.kills = int(a.record[1])
		u.available = not a.used
		u.feat = not a.act
		u.casts = int(a.cast)
		u.moved = a.moved
		u.charge = a.moved and "mounted" in u.traits
		u.loans = a.loans.duplicate(true)
		u.given = []
		u.mods = a.mods.duplicate()
		u.mark = a.mark.duplicate(true)
		for field in ["guard","shaken","down","bound","m","will","gift","boon","again"]:u[field] = a[field]
		u.s -= a.weakness
		u.courage -= a.dread
		if a.gear=="javelin":r.JAVELIN.arm(u,a.id)
		elif a.gear:
			for key in r.COMPANY.BASE[a.gear][0]:
				if key!="t":u[key] = u.get(key,0)+r.COMPANY.BASE[a.gear][0][key]
		for field in a.mods:u[field] += a.mods[field]
		units.append(u)
	current = units[i]
	ap = int(s.ap)
	if s.locked==-1:
		expire(i)
		var u = current
		u.guard = false
		u.m = maxi(0,u.m-u.gift)
		u.will = maxi(0,u.will-u.boon)
		u.gift = profile.top("mighty",u)
		u.boon = profile.top("wise",u)
		u.m += u.gift
		u.will += u.boon
		ap = maxi(2,int(u.budget)-3*int(u.shaken)-2*int(u.down))
		if u.bound:ap = 2
		u.down = false
		u.shaken = false
	return current

func reason(slot):
	var u = current
	if u.bound:return "마비 상태"
	if slot=="act":
		if not u.feat:return "이번 차례 사용 완료"
		if not valor.can_act(u):return "권능 부족" if u.act.resource=="might" else "의지 부족"
	elif not magic.can(u):return magic.why(u)
	return ""

func options(slot):
	var out = {}
	if reason(slot):return out
	if slot=="act":
		for v in valor.subjects(current):out[index(v.cell)] = slot
	else:
		for c in magic.cells(current,slot):out[index(c)] = slot
	return out

func odds(id,c,n):
	var u = occupant(c)
	return magic.odds(id,n,u if u and u.evil!=current.evil else null)

func perform(slot,c,n,e):
	var u = current
	var v = occupant(c)
	e.kind = "power"
	e.target = v.serial
	e.power = slot
	e.rows = []
	e.changes = []
	if slot=="act":
		var list = valor.subjects(u)
		valor.perform(u)
		glow.act(u,list)
	else:
		e.dice = n
		e.success = magic.cast(u,slot,c,n)
		e.resisted = foley.cue=="spell_resist"
		e.note = history[0]
	for fx in glow.live:
		if fx.has("unit"):e.rows.append([fx.unit.serial,fx.row])
	for item in u.given:
		var w = item[0]
		u.loans.append([w.serial,item[1],item[2]])
		w.mods[item[1]] = w.mods.get(item[1],0)+item[2]
	u.given.clear()
	for w in units:
		if w.hp<=0:expire(w.serial)

func commit(s,e):
	var actor = s.units[current.serial]
	s.ap = ap
	s.fires = land.fires.keys().map(index)
	for v in units:
		var a = s.units[v.serial]
		var delta = int(v.hp-a.hp)
		if delta:
			if delta>0:actor.record[2] += delta
			else:
				# A forced collision can also wound the caster’s side.
				var hitter = s.units[e.target] if a.side==actor.side else actor
				hitter.record[0] -= delta
				if not v.hp:hitter.record[1] += 1
		if e.has("changes") and (delta or a.cell!=index(v.cell) or words.has(v.serial)):
			e.changes.append([v.serial,a.cell,delta,words.get(v.serial,"")])
		a.cell = index(v.cell)
		a.hp = v.hp
		a.fate = v.t
		a.mods = v.mods
		a.loans = v.loans
		a.mark = v.mark
		a.weakness = maxi(0,base_strength(a)-v.s+v.mods.get("s",0))
		a.dread = maxi(0,templates[a.id].courage-v.courage+v.mods.get("courage",0))
		for field in ["guard","shaken","down","m","will","gift","boon","again"]:a[field] = v[field]
		a.bound = bool(v.bound)

func base_strength(a):
	return templates[a.id].s+int(a.gear=="pike")

# Boosts work on the same stats as equipment. The room keeps permanent loss
# separate so undoing a temporary Strength or Courage loan cannot undo a spell.
static func apply(a,u):
	u.s -= a.weakness
	u.courage -= a.dread
	for field in a.mods:u[field] = u.get(field,0)+a.mods[field]
	u.a = maxi(1,u.a)

static func valid_unit(r,s,a):
	for k in COUNTS:
		if not r.integer(a.get(k),1000):return false
	for k in FLAGS:
		if not a.get(k) is bool:return false
	if not a.get("mods") is Dictionary or not a.get("loans") is Array or a.loans.size()>100:return false
	for k in a.mods:
		if k not in FIELDS or not signed_count(a.mods[k]):return false
	for item in a.loans:
		if not item is Array or item.size()!=3 or not r.integer(item[0],s.units.size()) or item[1] not in FIELDS or not signed_count(item[2]):return false
	if not a.get("mark") is Dictionary:return false
	if a.mark:
		if not a.mark.get("foes") is Array:return false
		for j in a.mark.foes:
			if not r.integer(j,s.units.size()):return false
		for k in a.mark:
			if k!="foes" and (k not in MARKS or not r.integer(a.mark[k],150)):return false
	return true

static func signed_count(x):
	return (x is float or x is int) and x>=-100 and x<=100 and int(x)==x

static func valid_power(r,s,e,user):
	if e.kind!="power" or not r.book(user).has(e.power):return false
	if not e.get("rows") is Array or not e.get("changes") is Array:return false
	if e.power!="act":
		if not r.integer(e.get("dice"),1000) or not e.dice or not e.get("success") is bool or not e.get("resisted") is bool or not e.get("note") is String:return false
	for row in e.rows:
		if not row is Array or row.size()!=2 or not r.integer(row[0],s.units.size()) or not r.integer(row[1],14):return false
	for line in e.changes:
		if not line is Array or line.size()!=4 or not r.integer(line[0],s.units.size()) or not r.integer(line[1],r.SIZE) or not signed_count(line[2]) or not line[3] is String:return false
	return true

# Resolve profile marks and flags in the skirmish duel and its odds preview.
static func marked(a,j,key):
	return int(a.mark.get(key,0)) if a.mark.get("foes",[]).any(func(n):return int(n)==j) else 0

static func threshold(a,b,u,v,j,need,shot):
	if not shot and marked(a,j,"spectral"):need = R.wound(u.s,v.courage)
	need -= marked(a,j,"shotBonus" if shot else "woundBonus")
	var cap = marked(a,j,"shotCap" if shot else "cap")
	if cap:need = mini(cap,need)
	return clampi(need+b.mods.get("tough",0),2,R.WORST)

static func duel(a,u,v):
	if a.bound:return 1
	return maxi(1,u.a+int(a.mods.get("reroll",0)>0))

static func fight(a,u,v):
	return u.f-int("terror" in v.traits and "terror" not in u.traits and not a.mods.get("calm",0) and u.courage<5)-int(a.shaken)

static func modify_matchup(d,a,b,u,v,i,j):
	d.need = threshold(a,b,u,v,j,d.need,d.shot)
	d.back = threshold(b,a,v,u,i,d.back,false)
	d.repeat = marked(a,j,"shotReroll" if d.shot else "reroll")>0
	d.reply_repeat = marked(b,i,"reroll")>0
	d.aim_again = d.shot and a.mods.get("aimed",0)>0
	d.aim = clampi(d.aim+int(b.mods.get("veil",0)>0),1,6)
	d.fight = signi(fight(a,u,v)-fight(b,v,u))
	d.dice = duel(a,u,v)+int(d.charge)
	d.parry = duel(b,v,u)
	if b.down and not d.shot:d.attacks *= 2
	if b.bound or b.down:d.replies = 0

static func cleanup(s,i):
	var a = s.units[i]
	for row in a.loans:
		var b = s.units[int(row[0])]
		b.mods[row[1]] = b.mods.get(row[1],0)-row[2]
		if not b.mods[row[1]]:b.mods.erase(row[1])
	a.loans = []
	a.mark = {}

func after_hit(r,s,e):
	var i = int(e.actor)
	var j = int(e.victim)
	var k = int(e.target) if j==i else i
	var a = s.units[k]
	var b = s.units[j]
	var acting = s.units[i]
	var killed = not b.hp
	if killed:
		if marked(a,j,"killMight"):a.m = mini(a.m+1,int(templates[a.id].m))
		cleanup(s,j)
	if not e.shot:
		if e.loss:
			if marked(a,j,"leech") and a.hp<r.roster[a.id].w:
				a.hp += 1
				a.record[2] += 1
			if marked(a,j,"leechWill"):a.will += 1
		if b.hp and not b.guard and not b.down and marked(a,j,"push") and not b.mods.get("hold",0):
			shove(units[j],units[k],2)
			b.cell = index(units[j].cell)
		if b.hp and b.mods.get("riposte",0)>0 and R.pierces(R.wound(b.mods.riposte,r.profile(a).d)):
			a.hp -= 1
			b.record[0] += 1
			e.riposte = true
			if not a.hp:
				b.record[1] += 1
				cleanup(s,k)
	if acting.hp and (acting.again>0 or killed and acting.mods.get("chain",0) and not acting.spree):
		if acting.again>0:acting.again -= 1
		else:acting.spree = true
		s.ap = maxi(s.ap-3,5 if killed else 3)
		acting.moved = false
		return true
	return false

const TERMS = {"other":"본인 제외","engaged":"교전 중","alone":"고립","shield":"방패","threat":"5칸 내 적","hero":"영웅","wounded":"부상","shoot":"사격","ready":"행동 전","foot":"보병","armoured":"방어 6 이상","mounted":"기마","monster":"괴수","spear":"창","free":"비교전","fear":"공포 상태","hurt":"체력 절반 이하","elite":"결투 5 이상","moved":"이동 후","charged":"돌격","crowded":"적 2명 이상 인접","troop":"병사","light":"방어 5 이하","missingWill":"의지 소모","hasMight":"권능 보유","missingMight":"권능 소모","prone":"넘어짐","hasWill":"의지 보유","stronger":"힘 우위","still":"이동 전","terror":"공포 유발","tag=flying":"비행","tag=dwarf":"드워프","tag=ranger":"레인저"}
func condition(id):
	var act = templates[id].act
	var text = []
	for part in [act.when,act.select]:
		if not part:continue
		var group = []
		var bits = part.split(":")
		for choice in bits[-1].split("|"):
			var terms = []
			for key in choice.replace(";","&").split("&"):
				if key=="any":continue
				var word = TERMS.get(key,key)
				if key.begins_with("id="):
					var name_ = key.substr(3)
					word = roster.get(name_,roster.get(name_+"_foot",{"name":name_})).name
				if key.begins_with("f="):word = companies.FACTIONS.get(key.substr(2),key.substr(2))
				terms.append(word)
			if terms:group.append(" · ".join(terms))
		var who = {"near":"주변 아군","self":"자신","ally":"아군","foe":"적","shot":"사격 대상","contact":"인접 적"}.get(bits[0],"시전자")
		text.append(who+"  "+(" 또는 ".join(group) if group else "제한 없음"))
	return "     /     ".join(text)
