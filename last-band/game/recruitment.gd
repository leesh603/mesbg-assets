extends RefCounted

# A saved six-card market, renewed after a victory or a paid reroll.
const WEIGHT = {"normal":1.0,"elite":.7,"rare":.5,"epic":.35,"legendary":.3}
const EVOLVED = ["aragorn_blackgate","aragorn_blackgate_mounted","gandalf_white","gandalf_white_mounted","pippin_citadel"]
const FAMILY = {"gwaihir":"eagle","thorondor":"eagle","landroval":"eagle","meneldor":"eagle","beorn":"bear","beorn_bear":"bear","beorning":"bear","grimbeorn":"bear"}
var r
var s
var roster

func setup(run):
	r = run
	s = r.state
	roster = r.g.roster

func eligible(id):
	var u = roster[id]
	if id in EVOLVED or r.owns(id) or (not u.hero and not u.recruitable):return false
	if u.side!="good" and "darkpact" not in s.relics:return false
	if r.depot.gate(id):return false
	if u.elder and "silmaril" not in s.relics:return false
	if great(u) and (s.cleared<10 or s.army.filter(func(m):return great(roster[m.id])).size()>s.cleared/25):return false
	return not s.get("draft",false) or (u.price<=s.gold and u.points<=r.limit_points())

# Ents and their like come late, and never as a whole wood.
func great(u): return not u.hero and u.points>=85 and u.a>1

func role(u):
	if "mounted" in u.traits:return "horse"
	if u.shootRange:return "bow"
	return "pole" if u.weapon in ["spear","pike"] else "foot"

func pick(pool,weights):
	var roll = randf()*weights.reduce(func(a,b):return a+b,0.0)
	for i in pool.size():
		roll -= weights[i]
		if roll<=0:return pool[i]
	return pool.back()

func draw(pool,roles):
	if s.get("draft",false):return pool.pick_random()
	var armies = {}
	for id in pool:
		var f = roster[id].faction
		if not armies.has(f):armies[f]=[]
		armies[f].append(id)
	var heroes = {}
	var troops = {}
	var total = 0
	for m in s.army:
		var u = roster[m.id]
		if u.faction not in armies:continue
		if u.hero:
			heroes[u.faction]=heroes.get(u.faction,0)+1
			total+=1
		else:troops[u.faction]=troops.get(u.faction,0)+1
	var weights = {}
	var rest = 0.0
	for f in armies:
		if f not in heroes:
			weights[f]=1+.35*minf(2,sqrt(troops.get(f,0)))+(.15 if f in r.data.local.get(r.job.map,[]) else 0.0)
			rest+=weights[f]
	for f in armies:
		if f in heroes:weights[f]=(.7 if rest else 1.0)*heroes[f]/total
		elif total:weights[f]*=.3/rest
	var group = armies[pick(armies.keys(),armies.keys().map(func(f):return weights[f]))]
	var fresh = group.filter(func(id):return roster[id].hero or role(roster[id]) not in roles)
	if fresh:group=fresh
	return pick(group,group.map(func(id):return WEIGHT.get(roster[id].rarity,1.0)*(.15 if id in s.get("history",[]) else 1.0)))

func roll():
	var offers = []
	var families = []
	var roles = []
	var pool = roster.keys().filter(eligible)
	for i in 6:
		var choices = pool.filter(func(id):return roster[id].hero==(i<2) and id not in offers and family(id) not in families)
		if not choices:continue
		if i==1 and not s.get("draft",false) and s.get("dry",0)>=2 and roster[offers[0]].rarity!="legendary":
			var rare = choices.filter(func(id):return roster[id].rarity=="legendary")
			if rare:choices=rare
		var id = draw(choices,roles)
		offers.append(id)
		families.append(family(id))
		if not roster[id].hero:roles.append(role(roster[id]))
	if not s.get("draft",false):
		s.dry=0 if offers.any(func(id):return roster[id].hero and roster[id].rarity=="legendary") else s.get("dry",0)+1
	s.history=(offers+s.get("history",[])).slice(0,18)
	s.market_units={at=s.cleared,ids=offers,qty={},rerolls=s.market_units.rerolls if s.has("market_units") and s.market_units.at==s.cleared else 0}
	r.save()

func family(id):
	return FAMILY.get(id,roster[id].unique if roster[id].unique else id)

func open():
	if not s.has("market_units") or s.market_units.at!=s.cleared:roll()
	r.screen="hire"

func cost():
	var free = int("pony_sign" in s.relics) # the first round is on the house
	return 0 if int(s.market_units.rerolls)<free else 10+5*(int(s.market_units.rerolls)-free)

func reroll():
	var fee=cost()
	if s.gold<fee or (s.get("draft",false) and s.gold-fee<30):
		r.alert="금화 부족"
		return
	s.gold-=fee
	s.market_units.rerolls+=1
	roll()

func total(q,key):
	var value=0
	for id in q:value+=int(q[id])*int(roster[id][key])
	return value

func adjust(id,delta):
	var shop=s.market_units
	if id not in shop.ids or not eligible(id):return
	var q=shop.qty.duplicate()
	var n=int(q.get(id,0))+delta
	if n<=0:q.erase(id)
	else:
		if roster[id].unique and n>1:return
		if roster[id].hero and s.get("draft",false):
			for other in q.keys():
				if roster[other].hero:q.erase(other)
		q[id]=n
	if total(q,"price")>s.gold:
		r.alert="금화 부족"
		return
	shop.qty=q
	r.save()

func confirm():
	var shop=s.market_units
	var q=shop.qty
	var bill=total(q,"price")
	if not q or bill>s.gold:return
	var heroes=0
	for id in q:
		if id not in shop.ids or not eligible(id) or q[id]<1 or (roster[id].unique and q[id]>1):return
		if roster[id].hero:heroes+=1
	if s.get("draft",false) and heroes>1:return
	s.gold-=bill
	for id in shop.ids.duplicate():
		if id not in q:continue
		for i in int(q[id]):r.enlist(id)
		shop.ids.erase(id)
	shop.qty={}
	s.draft=false
	r.camp()
