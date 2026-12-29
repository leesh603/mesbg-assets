extends RefCounted

const STOCK = {"horse":["군마",40],"warg":["와르그",50],"goat":["산양",55],"camel":["낙타",50],"chariot":["전차",90]}
const BONUS = {"shadowfax":{budget=3,courage=2,calm=99},"asfaloth":{budget=2,courage=1},"brego":{budget=2,courage=1},"firefoot":{budget=2,f=1},"hasufel":{budget=2}}
const EFFECT = {"shadowfax":"이동 +3 · 용기 +2 · 공포 면역","asfaloth":"이동 +2 · 용기 +1","brego":"이동 +2 · 용기 +1","firefoot":"이동 +2 · 결투 +1","hasufel":"이동 +2"}
var db = JSON.parse_string(FileAccess.get_file_as_string("res://progression.json"))
var coats = JSON.parse_string(FileAccess.get_file_as_string("res://coats.json")) # horses.py bake
var g
var s
var traps = []

func setup(run):
	g=run.g
	s=run.state
	if not s.has("stable"):s.stable={}
	if not s.has("devices"):s.devices=[]
	if not s.has("support"):s.support=[]
	for m in s.army:
		if m.id=="witchking_fellbeast":m.beast=true
		evolve(m)

func evolution(m):
	for e in db.evolution.values():
		if m.id in e.from:
			return {target=e.mounted if "mounted" in g.roster[m.id].traits else e.foot,required=e.kills}
	return {}

func evolve(m):
	var e=evolution(m)
	if not e or m.get("kills",0)<e.required:return
	m.id=e.target
	m.x=-1
	g.run.notes.push_front(["영웅 진화 · "+g.roster[m.id].name,true])

func points(m):
	return int(m.get("entry_points",g.roster[m.id].points))

func gate(id):
	var rule=db.gates.get(id,{})
	if g.roster[id].side=="evil" and "darkpact" not in s.relics:return "위력의 반지 필요"
	if rule.has("relic") and rule.relic not in s.relics:return rule.label
	if rule.has("wave") and s.cleared+1<rule.wave:return rule.label
	if rule.has("hero") and not s.army.any(func(m):return g.roster[m.id].unique.begins_with(rule.hero)):return rule.label
	return ""

func promotion(m):
	if m.has("lost_mount"):
		return {targets=[m.lost_mount],tier=0,xp=0,battles=0}
	var e=g.run.data.promotions.get(m.id)
	if not e:return {}
	var tier=maxi(e.tier,m.get("promoted",0)+1)
	if tier>3:return {}
	return {targets=e.targets,tier=tier,xp=db.thresholds[tier-1],battles=db.minimumBattles[tier-1]}

func quote(m,id):
	var e=promotion(m)
	if not e or id not in e.targets:return {}
	var riding="mounted" in g.roster[id].traits and "mounted" not in g.roster[m.id].traits
	var kind=db.mounts.get(id,{}).get("kind","horse") if riding else ""
	var fee=30 if e.tier==0 else 25+20*int(e.tier)+35*int(riding)
	var reason=gate(id) if e.tier else ""
	if not reason and (m.xp<e.xp or m.battles<e.battles):reason="경험 부족"
	if not reason and s.gold<fee:reason="금화 부족"
	if not reason and kind in STOCK and not s.stable.get(kind,0):reason=STOCK[kind][0]+" 필요"
	return {fee=fee,kind=kind,reason=reason}

func promote(m,id):
	var q=quote(m,id)
	if not q:return
	if q.reason:
		g.run.alert=q.reason
		return
	if g.run.owns(id,s.army.find(m)):return
	s.gold-=q.fee
	if q.kind in STOCK:s.stable[q.kind]-=1
	m.entry_points=points(m)
	if not m.has("lost_mount"):m.promoted=m.get("promoted",0)+1
	m.erase("lost_mount")
	m.id=id
	g.run.company.refit(m)
	m.x=-1
	g.run.screen="camp"
	g.run.save()

func buy(kind):
	if kind not in STOCK or s.gold<STOCK[kind][1]:return
	if kind=="warg" and "darkpact" not in s.relics:
		g.run.alert="위력의 반지 필요"
		return
	s.gold-=STOCK[kind][1]
	s.stable[kind]=s.stable.get(kind,0)+1
	g.run.save()

func alternate(m):
	if m.id in db.rides:return db.rides[m.id]
	return db.rides.find_key(m.id)

func switch_mount(m,id):
	if not id:return
	var king=m.id in g.run.RIDES and id in g.run.RIDES
	if id==m.id or (not king and alternate(m)!=id):return
	if g.run.owns(id,s.army.find(m)):return
	var probe=m.duplicate()
	probe.id=id
	for item in m.gear:
		if not g.run.company.fits(item,probe):
			g.run.alert="전용 장비 장착 중"
			return
	var riding="mounted" in g.roster[id].traits
	var was="mounted" in g.roster[m.id].traits
	if not riding and m.has("tack"):
		g.run.alert="안장 장착 중"
		return
	if id=="witchking_fellbeast" and not m.get("beast",false):
		var fee=maxi(60,roundi((g.roster[id].points-points(m))*.1)*5)
		if s.gold<fee:
			g.run.alert="금화 부족"
			return
		s.gold-=fee
		m.beast=true
	if riding and not was and not m.get("steed",""):
		if not s.stable.get("horse",0):
			g.run.alert="군마 없음"
			return
		s.stable.horse-=1
	if was and not riding and not m.get("steed",""):
		s.stable.horse=s.stable.get("horse",0)+1
	m.id=id
	m.x=-1
	g.run.save()

func named(m,key):
	return db.steeds[key].owners.any(func(prefix):return m.id.begins_with(prefix)) and (m.id in db.rides or "mounted" in g.roster[m.id].traits)

# The strip that shows a rider on the horse he has, or nothing when the painting itself does.
func coat(m,id=""):
	if not id: id=m.id
	var book=coats.get(id,{})
	# An ordinary rider gets one of three horses, the one fewest of his comrades have, and keeps it.
	if book.has("1") and not m.has("horse"):
		var used=[0,0,0]
		for v in s.army:
			if v.id==id and v.has("horse"):used[int(v.horse)]+=1
		m.horse=used.find(used.min())
	var worn=book.get(str(int(m.horse)) if book.has("1") else m.get("steed",""),"")
	return "coat_%s_%s"%[id,worn] if worn else ""

func rider(key):
	for m in s.army:
		if m.get("steed","")==key:return m
	return null

# Off the named horse: it goes to the stable, and a plain one is taken instead, or he walks.
func unsaddle(m):
	if not m.has("steed"):return
	s.steeds=s.get("steeds",[])+[m.steed]
	m.erase("steed")
	if s.stable.get("horse",0):s.stable.horse-=1
	elif m.id not in db.rides and db.rides.find_key(m.id):
		m.id=db.rides.find_key(m.id)
	m.x=-1

func saddle(m,key):
	if m.has("steed"):s.steeds=s.get("steeds",[])+[m.steed]
	elif m.id not in db.rides:s.stable.horse=s.stable.get("horse",0)+1
	if m.id in db.rides:m.id=db.rides[m.id]
	m.steed=key
	if s.has("steeds"):s.steeds.erase(key)
	m.x=-1

# Horses change riders without a price once the band owns them.
func change_steed(m,key):
	if not named(m,key) or not g.run.company.owned(key):return
	if m.get("steed","")==key:unsaddle(m)
	else:
		var other=rider(key)
		if other:unsaddle(other)
		saddle(m,key)
	g.run.save()

func purchase_steed(m,key):
	var item=db.steeds[key]
	if not named(m,key) or s.gold<item.cost or g.run.company.owned(key):return
	saddle(m,key)
	s.gold-=item.cost
	g.run.save()

func purchase(kind,i):
	var item=db[kind][i]
	if item.cost>s.gold:return
	if kind=="allies":
		if s.support:return
		s.support=item.ids.duplicate()
	elif kind=="devices":
		s.devices.append(item.type)
	else:return
	s.gold-=item.cost
	g.run.save()

func deploy():
	traps=[]
	for id in s.support:
		for c in g.run.ALLY+g.cells:
			if c.x>g.run.edge() or g.run.siege.on and c in g.run.siege.walls or c in g.land.blocks or g.occupant(c) or c==g.run.cart:continue
			var u=g.make_unit(id,c)
			u.evil=false
			u.guest=true
			u.member={tactic="free"}
			g.run.strength[0]+=1
			break

func begin():
	s.support=[]
	traps=s.devices.duplicate()
	s.devices=[]

func trigger(u):
	if not u.evil or not traps or u.cell.x>8:return
	var kind=traps.pop_front()
	var span={"ballista":4,"scorpion":5,"oil":3}.get(kind,2)
	var targets=g.units.filter(func(v):return v.hp>0 and (v.evil or kind=="barrel") and g.RULES.distance(u.cell,v.cell)<=span)
	targets.sort_custom(func(a,b):return g.RULES.distance(a.cell,u.cell)<g.RULES.distance(b.cell,u.cell))
	var party=g.run.alive(false)
	if not party:return
	for v in targets.slice(0,{"ballista":3,"scorpion":5,"spike":2,"snare":1}.get(kind,targets.size())):
		if kind in ["spike","snare"]:v.rally-=2
		g.hurt(v,party[0],2 if kind=="oil" else 1)
	g.say(u,db.devices.filter(func(d):return d.type==kind)[0].label,g.GOLD)

# The chronicle settles kills only once, at the end of battle. Apply the
# profile delta now without refilling wounds, fate, might or will.
func on_kill(u):
	if u.evil or not u.hero or not u.has("member") or u.get("guest",false):return
	var m=u.member
	var e=evolution(m)
	if not e or m.get("kills",0)+u.kills<e.required:return
	var before=g.roster[m.id]
	var after=g.roster[e.target]
	for key in ["f","s","d","a","w","courage"]:
		u[key]+=after[key]-before[key]
	for key in ["m","will","t"]:
		u[key+"0"]+=after[key]-before[key]
		u[key]=mini(u[key],u[key+"0"])
	u.hp=mini(u.hp,u.w)
	u.budget+=clampi(roundi(after.move/45.0),5,9)-clampi(roundi(before.move/45.0),5,9)
	for key in ["name","traits","move","weapon","mm","points","unique"]:
		u[key]=after[key]
	m.id=e.target
	u.id=m.id
	u.art=g.SHOWCASE.find(m.id)
	u.kit=g.companies.kit(u.art)
	u.coat=coat(m)
	u.act=g.valor.lore.acts[g.valor.lore.heroes[u.id]] if u.id in g.valor.lore.heroes else g.valor.PLAIN
	g.valor.pair_up()
	g.say(u,"진화 · "+u.name,g.GOLD)
	g.run.notes.push_front(["영웅 진화 · "+u.name,true])
