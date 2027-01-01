extends RefCounted
# Hero acts, courage and what fighters do to each other's nerve.
# Acts come from lore.json in the original game's language: "who.verb.key.amount".
const RULES = preload("res://rules.gd")
const PLAIN = {name="영웅의 전투",select="contact:any",actions=["self.combat"],limit=1,resource="might",when="",sort="",cost=1}
const NEAR = 4 # eight inches
const BUFFS = {fight="f",strength="s",defence="d",attacks="a",courage="courage",move="budget"}
const FLAGS = {reroll="reroll",hold="hold",aim="aimed",protect="calm",combat="chain",veil="veil"}
var lore = JSON.parse_string(FileAccess.get_file_as_string("res://lore.json"))
var g

func _init():
	lore.bonds.append_array(preload("res://bonds.gd").EXTRA)

func ready(u):
	u.calm = 0 # immune to fear
	u.reroll = 0 # extra duel die
	u.hold = 0 # cannot be driven back
	u.aimed = 0
	u.chain = 0 # fights again after a kill
	u.veil = 0
	u.tie = 0 # companion close by
	u.pals = []
	u.mark = {}
	u.riposte = 0
	u.given = []
	u.shaken = false
	u.fled = false
	u.edge = 0
	u.bane = {}
	u.tough = 0
	u.won = 0
	u.lost = 0
	u.act = lore.acts[lore.heroes[u.id]] if u.id in lore.heroes else PLAIN

func caps(u):
	u.m0 = u.m
	u.will0 = u.will
	u.t0 = u.t

# ---- companions
func pair_up():
	for u in g.units:
		u.pals = []
	for b in lore.bonds:
		for u in g.units:
			if u.hero and kin(u,b[0]):
				for v in g.units:
					if not is_same(u,v) and v.hero and v.evil==u.evil and kin(v,b[1]):
						u.pals.append([v,b[2],b[3]])
						v.pals.append([u,b[2],b[3]])
	_fellows()

func _fellows():
	if g.run.fellows.r:
		g.run.fellows.pair_up()

func kin(u,name):
	return u.id==name or u.unique==name or u.id.begins_with(name+"_")

func close_ties():
	for u in g.units:
		u.tie = int(u.pals.any(func(p):return p[0].hp>0 and RULES.distance(p[0].cell,u.cell)<=3))

# ---- hero acts
func foes(u,far):
	return g.units.filter(func(v):return v.hp>0 and v.evil!=u.evil and RULES.distance(u.cell,v.cell)<=far)

func engaged(u):
	return not foes(u,1).is_empty()

func matches(u,v,filter):
	for part in filter.split("|"):
		if Array(part.split("&")).all(func(key):return test(u,v,key)):
			return true
	return false

func test(u,v,key):
	if key.begins_with("f="):
		return v.faction==key.substr(2)
	if key.begins_with("r="):
		return v.kin==key.substr(2)
	if key.begins_with("id="):
		return kin(v,key.substr(3))
	if key.begins_with("tag="):
		return key.substr(4) in v.traits or key.substr(4)==v.faction
	match key:
		"any","": return true
		"other": return v!=u
		"hero": return v.hero
		"troop": return not v.hero
		"monster": return "monster" in v.traits or v.mm>=60
		"mounted": return "mounted" in v.traits
		"foot": return not "mounted" in v.traits and not "flying" in v.traits
		"terror": return "terror" in v.traits
		"prey": return g.run.active and g.run.hosts.hunted(v)
		"wraith": return ["evilwill","blades","eternal"].any(func(id):return id in v.rules) # shades and the dead
		"shoot": return v.bow
		"spear": return "spear" in v.traits or "pike" in v.traits
		"shield": return "shield" in v.weapon
		"wounded": return v.hp<v.w
		"hurt": return v.hp<=ceili(v.w/2.0) and v.hp<v.w
		"engaged": return engaged(v)
		"free": return not engaged(v)
		"ready": return v==u or v.get("available",g.units.find(v)>g.units.find(u))
		"moved": return v.moved
		"still": return not v.moved
		"charged": return v.charge
		"fear": return v.shaken
		"prone": return v.down
		"missingWill": return v.will<v.will0
		"missingMight": return v.m<v.m0
		"missingFate": return v.t<v.t0
		"hasWill": return v.will>0
		"hasMight": return v.m>0
		"alone": return g.circle(v,2).size()<2
		"crowded": return foes(v,1).size()>1
		"stronger": return v.s>u.s
		"elite": return v.f>=5
		"armoured": return v.d>=6
		"light": return v.d<=5
	return false

func subjects(u):
	var act = u.act
	for need in act.when.split(";",false):
		if need=="threat":
			if not foes(u,5):
				return []
		elif need.begins_with("near:"):
			if not g.circle(u,NEAR).any(func(v):return v!=u and matches(u,v,need.substr(5))):
				return []
		elif not matches(u,u,need):
			return []
	var bits = act.select.split(":")
	var filter = bits[1] if bits.size()>1 else "any"
	var list = []
	match bits[0]:
		"self": list = [u]
		"ally": list = g.circle(u,NEAR)
		"foe": list = foes(u,NEAR+1).filter(func(v):return g.land.sight(u.cell,v.cell))
		_:
			# The chosen target counts as reached: the walk and the blow are one order.
			list = foes(u,1) if bits[0]=="contact" else foes(u,u.reach).filter(func(v):return g.land.sight(u.cell,v.cell))
			if u==g.current and g.target and g.target.evil!=u.evil and g.cost_to(g.target)<=g.ap-3:
				list.erase(g.target)
				list.push_front(g.target)
	list = list.filter(func(v):return matches(u,v,filter))
	match act.sort:
		"wounds": list.sort_custom(func(a,b):return a.w-a.hp>b.w-b.hp)
		"strength": list.sort_custom(func(a,b):return a.s>b.s)
		"attacks": list.sort_custom(func(a,b):return a.a>b.a)
	return list.slice(0,int(act.limit))

func fuel(u):
	return u.m if u.act.resource=="might" else u.will

func can_act(u):
	return u.hero and u.feat and (fuel(u)>=u.act.cost or g.cycle==1 and "horn" in u.relics)

func perform(u):
	var list = subjects(u)
	if not list:
		return false
	u.feat = false
	if "feats" in g: g.feats.add(u,"deed")
	if not (g.cycle==1 and "horn" in u.relics):
		if u.act.resource=="might":
			g.profile.pay(u,int(u.act.cost))
		else:
			g.profile.pay_will(u,int(u.act.cost))
	for step in u.act.actions:
		var v = Array(step.split("."))
		for who in ([u] if v[0]=="self" else list):
			affect(u,who,v[1],v[2] if v.size()>2 else "",int(v[3]) if v.size()>3 else 1,list)
	return true

func affect(u,v,verb,key,n,list):
	if verb in FLAGS:
		lend(u,v,FLAGS[verb],1)
		if verb!="combat":
			g.say(v,{reroll="재굴림",hold="버팀",aim="조준",protect="침착",veil="은폐"}[verb],g.GREEN)
		return
	match verb:
		"guard":
			v.guard = true
			g.say(v,"방어",g.BLUE)
		"buff":
			if key=="move":
				if v.budget+n/45.0<3:
					return
				n = int(n/45.0)
			lend(u,v,BUFFS[key],n if key!="attacks" or v.a+n>0 else 0)
			g.say(v,"%s %+d"%[{fight="결투",strength="힘",defence="방어",attacks="공격",courage="용기",move="이동"}[key],n],g.GREEN if n>0 else g.RED)
		"slow":
			lend(u,v,"budget",-mini(2,v.budget-3))
			g.say(v,"이동 -2",g.RED)
		"rally":
			v.shaken = false
			lend(u,v,"calm",1)
			g.say(v,"집결",g.GREEN)
		"heal":
			v.hp = mini(int(v.w),v.hp+maxi(1,int(key)))
			g.say(v,"+%s"%key,g.GREEN)
		"restore":
			var field = {might="m",will="will",fate="t"}[key]
			v[field] = mini(int(v[field+"0"]),v[field]+n)
			g.say(v,"%s +%d"%[{might="권능",will="의지",fate="운명"}[key],n],g.GOLD)
		"drain":
			var field = {might="m",will="will",fate="t"}[key]
			v[field] = maxi(0,v[field]-n)
			g.say(v,"%s -%d"%[{might="권능",will="의지",fate="운명"}[key],n],g.RED)
		"fear":
			if not v.calm and not g.profile.dauntless(v) and not g.dice.courage(v,g.profile.nerve(v)):
				v.shaken = true
				g.say(v,"공포",g.RED)
		"push": g.shove(v,u,1+int(int(key)>90))
		"hit":
			if RULES.pierces(RULES.wound(int(key),v.d)):
				g.hurt(v,u,1)
			else:
				g.say(v,"막음",g.PALE)
		"volley": u.again = int(key)-1
		"riposte": lend(u,v,"riposte",maxi(int(v.s),int(key)))
		"mark":
			u.mark.foes = list.map(func(w):return w.serial)
			u.mark[key] = n

# Effects last until the hero who gave them acts again.
func lend(u,v,field,n):
	v[field] += n
	u.given.append([v,field,n])

func undo(u):
	for e in u.given:
		e[0][e[1]] -= e[2]
	u.given = []
	u.mark = {}

# ---- courage
func commanded(u):
	return g.circle(u,6).any(func(v):return v!=u and v.hero and RULES.distance(u.cell,v.cell)<=maxi(3,g.profile.top("voice",v)))

func steady(u):
	return u.hero or u.calm>0 or commanded(u) or g.profile.dauntless(u) or g.dice.courage(u,g.profile.nerve(u))

# Past half losses every ordinary fighter tests before acting. Enemies run, ours hesitate.
func falter(u):
	if g.run.faction<0 and not g.run.active or not g.run.broken(u.evil) or u.leader or steady(u):
		return ""
	return "도주" if u.evil else "동요"

# ---- short text for the HUD, built from the same words the engine runs
func describe(act):
	var who = {"self":"","ally":"아군","foe":"적","contact":"적","shot":"적"}[act.select.split(":")[0]]
	var parts = []
	for step in act.actions:
		var v = Array(step.split("."))
		var key = v[2] if v.size()>2 else ""
		var n = int(v[3]) if v.size()>3 else 1
		var text = ""
		match v[1]:
			"guard": text = "방어 태세"
			"reroll": text = "결투 주사위 +1"
			"hold": text = "밀림 면역"
			"aim": text = "명중 재굴림"
			"protect": text = "공포 면역"
			"combat": text = "처치 시 추가 공격"
			"veil": text = "피사격 명중 -1"
			"buff": text = "%s %+d"%[{fight="결투",strength="힘",defence="방어",attacks="공격",courage="용기",move="이동"}[key],n/45 if key=="move" else n]
			"slow": text = "이동 -2"
			"rally": text = "공포 해제"
			"heal": text = "상처 회복 %s"%key
			"restore": text = "%s +%d"%[{might="권능",will="의지",fate="운명"}[key],n]
			"drain": text = "%s -%d"%[{might="권능",will="의지",fate="운명"}[key],n]
			"fear": text = "공포 판정"
			"push": text = "밀침"
			"hit": text = "힘 %s 타격"%key
			"volley": text = "%s연사"%key
			"riposte": text = "패배 시 반격"
			"mark": text = {"reroll":"부상 재굴림","woundBonus":"부상 +1","cap":"부상 %d+ 고정"%n,"killMight":"처치 시 권능 +1","shotBonus":"사격 부상 +1",
				"shotReroll":"사격 부상 재굴림","push":"추가 밀침","leech":"상처 흡수","leechWill":"의지 흡수","spectral":"방어 대신 용기로 부상","shotCap":"사격 부상 %d+ 고정"%n}.get(key,"")
		if text:
			var front = "" if v[0]=="self" or v[1]=="mark" else who+(" %d명"%act.limit if act.limit>1 else "")+" "
			if parts and front and parts[-1].begins_with(front):
				front = ""
			parts.append(front+text)
	return "  ·  ".join(parts)
