extends RefCounted

# A saved six-card market, renewed after a victory or a paid reroll.
const WEIGHT = {"normal":1.0,"elite":.7,"rare":.5,"epic":.35,"legendary":.3}
# How readily a hero answers the call. Those the tales turn on come often, the wizards of the far lands hardly ever.
const MAIN = ["aragorn","legolas","gimli","gandalf","boromir","frodo","samwise","merry","pippin","bilbo","theoden","eomer","eowyn","faramir","elrond","arwen","galadriel","glorfindel","thorin","fili","kili","bard","thranduil"]
const KNOWN = ["celeborn","haldir","gil_galad","elendil","isildur","halbarad","imrahil","denethor","beregond","theodred","gamling","dain","dwalin","balin","beorn","tauriel","gwaihir","helm_hammerhand","king_of_the_dead","treebeard"]
const WIZARDS = ["radagast","pallando","alatar","saruman"]
const EVOLVED = ["aragorn_blackgate","aragorn_blackgate_mounted","gandalf_white","gandalf_white_mounted","pippin_citadel"]
const FAMILY = {"gwaihir":"eagle","thorondor":"eagle","landroval":"eagle","meneldor":"eagle","beorn":"bear","beorn_bear":"bear","beorning":"bear","grimbeorn":"bear"}
const MASTERS = ["sauron","sauron_wolf","annatar","necromancer","morgoth","melkor"] # they want the Ring, not its bearer
var r
var s
var roster

func setup(run):
	r = run
	s = r.state
	roster = r.g.roster

func eligible(id):
	var u = roster[id]
	if id in EVOLVED or r.owns(id) or r.slain(id) or (not u.hero and not u.recruitable and not thrall(id)):return false
	if u.side!="good" and not r.dark():return false
	if "darkpact" not in s.relics and family(id) in MASTERS:return false
	if r.depot.gate(id):return false
	if u.elder and "silmaril" not in s.relics:return false
	if great(u) and (s.cleared<10 or s.army.filter(func(m):return great(roster[m.id])).size()>s.cleared/25):return false
	return not s.get("draft",false) or (u.price<=s.gold and u.points<=r.limit_points())

# Common servants of the dark, never the terrors of the deep. They march only for whoever bears a ring.
func thrall(id):
	var u = roster[id]
	return u.side!="good" and not u.hero and not u.unique and u.role!="civil" and u.points<=100 and u.price>0 and id not in r.journey.ODD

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

var roots = {}
func root(id):
	if not roots.has(id):
		roots[id] = str(r.family(id)) if r.family(id) else id
	return roots[id]
func fame(id):
	var k = root(id)
	return 8.0 if k in MAIN else (2.5 if k in KNOWN else (.15 if k in WIZARDS else 1.0))

func draw(pool,roles):
	# Whoever stood in the last markets stays away while there is anybody else.
	var old = s.get("history",[])
	var late = old.slice(0,12) # two markets are enough for those everybody waits for
	var unseen = pool.filter(func(id):return id not in (late if fame(id)>=5 else old))
	if unseen:pool = unseen
	if roster[pool[0]].hero:
		var own = s.army.map(func(m):return roster[m.id].faction)
		var forms = {} # on foot and mounted he is still one man
		for id in pool:
			forms[root(id)] = forms.get(root(id),0)+1
		var here = r.data.local.get(r.job.map,[])
		return pick(pool,pool.map(func(id):return fame(id)/forms[root(id)]*(1+.3*minf(3,sqrt(own.count(roster[id].faction))))*(1.15 if roster[id].faction in here else 1.0)))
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
		if f in heroes:weights[f]=(.35 if rest else 1.0)*heroes[f]/total
		elif total:weights[f]*=.65/rest
	var group = armies[pick(armies.keys(),armies.keys().map(func(f):return weights[f]))]
	var fresh = group.filter(func(id):return roster[id].hero or role(roster[id]) not in roles)
	if fresh:group=fresh
	return pick(group,group.map(func(id):return WEIGHT.get(roster[id].rarity,1.0)))

# Company origins affect the first six offers, never eligibility or the
# faction of a unit. A wizard, eagle or wanderer can call on local allies.
const FRIENDS = {
	"men":["dale"], "maiar":["shire","gondor","arnor"], "eagle":["elf","dale"],
	"beorning":["dale","mirkwood"], "rivendell":["elf","lothlorien"],
	"dwarf":["iron_hills","dale"], "gondor":["dol_amroth"], "elf":["mirkwood"]
}

func kinsmen(captain,choices):
	var home = roster[captain].faction
	var native = choices.filter(func(id):return roster[id].faction==home)
	if native:return native
	return choices.filter(func(id):return roster[id].faction in FRIENDS.get(home,[]))

# Keep at least one cheap line fighter in an ordinary draft. The two
# standard slots have priority over the preferences of either leader.
func opening_pool(choices,offers,roles,i,like):
	if i==0:
		var fit = choices.filter(func(id):return roster[id].points<=r.limit_points()*.5 and roster[id].price<=s.gold*.48)
		return fit if fit else choices
	if i==1 and offers:
		# Leave enough space for an escort even under the reduced cap.
		var fit = choices.filter(func(id):return roster[id].points<=r.limit_points()-20 and roster[id].price<=s.gold-20)
		if fit:choices=fit
		var other = choices.filter(func(id):return roster[id].faction!=roster[offers[0]].faction)
		return other if other else choices
	var soldiers = choices.filter(func(id):return roster[id].role in ["infantry","cavalry"])
	if soldiers:choices=soldiers
	if i==4 and not offers.any(func(id):return not roster[id].hero and role(roster[id]) in ["foot","pole"] and roster[id].points<=15):
		var line = choices.filter(func(id):return role(roster[id]) in ["foot","pole"] and roster[id].points<=15)
		if line:choices=line
	if i==5 and not roles.has("bow"):
		var archers = choices.filter(func(id):return role(roster[id])=="bow")
		if archers:choices=archers
	if i in [2,3] and offers.size()>i-2 and roster[offers[i-2]].hero:
		var kin = kinsmen(offers[i-2],choices)
		if kin:choices=kin
	if not like:
		var new_role = choices.filter(func(id):return role(roster[id]) not in roles)
		if new_role:choices=new_role
	return choices

func roll():
	var offers = []
	var families = []
	var roles = []
	var pool = roster.keys().filter(eligible)
	for i in 6:
		var choices = pool.filter(func(id):return roster[id].hero==(i<2) and id not in offers and family(id) not in families)
		if not choices:continue
		if r.dark(): # half of the market is theirs, half stays with us
			var half = choices.filter(func(id):return (roster[id].side=="good")==(i in [0,2,3]))
			if half:choices=half
		if i==1 and not s.get("draft",false) and s.get("dry",0)>=2 and roster[offers[0]].rarity!="legendary":
			var rare = choices.filter(func(id):return roster[id].rarity=="legendary")
			if rare:choices=rare
		# Two of the soldiers follow the standard.
		var like = r.oaths.want() if i in [2,3] else ""
		if like:
			var fit = choices.filter(func(id):return role(roster[id])==like or like=="foot" and role(roster[id])=="pole")
			if fit:choices=fit
		if s.get("draft",false):choices = opening_pool(choices,offers,roles,i,like)
		if i==1: # the second place belongs to those who have never led
			var new = choices.filter(func(id):return r.g.feats.fresh(id))
			if new and (s.get("draft",false) or randf()<.5):choices = new
		var id = draw(choices,[] if like else roles)
		offers.append(id)
		families.append(family(id))
		if not roster[id].hero:roles.append(role(roster[id]))
	if not s.get("draft",false):
		s.dry=0 if offers.any(func(id):return roster[id].hero and roster[id].rarity=="legendary") else s.get("dry",0)+1
	s.history=(offers+s.get("history",[])).slice(0,48) # eight markets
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

# A sound choice from what is on offer: one captain, then a mixed line, with some gold kept back.
func selected_captain():
	var q = s.market_units.qty
	if s.get("draft",false) and q.size()==1:
		var id = q.keys()[0]
		if roster[id].hero:return id
	return ""

func advise():
	var shop = s.market_units
	var captain = selected_captain()
	if shop.qty and not captain:
		shop.qty = {}
		r.save()
		return
	var opening = s.get("draft",false)
	var purse = int(s.gold*(.8 if opening else .75))
	var room = r.limit_points()-r.points()
	var seats = mini(r.MAX_ARMY-r.field_count(),maxi(3,12-r.field_count())) # a sound dozen first, more is for the player to say
	var q = {}
	var offers = shop.ids.filter(eligible)
	var lords = offers.filter(func(id):return roster[id].hero and roster[id].points<=room*(.5 if opening else 1.0) and roster[id].price<=purse*.6)
	lords.sort_custom(func(a,b):return roster[a].points>roster[b].points)
	if captain:
		if roster[captain].points>room or seats<2:
			r.alert = "출전 한도 도달"
			return
		q[captain] = 1
		purse = maxi(purse,int(s.gold)-20)
	elif lords and seats>0:
		captain = lords[0]
		q[captain] = 1
	var kin = kinsmen(captain,offers.filter(func(id):return not roster[id].hero)) if captain else []
	while true:
		var filled = q.values().reduce(func(a,b):return a+b,0)
		if filled>=seats:
			break
		# Nobody takes the places of three others while the line is still short.
		var share = maxf(20,2.0*(room-total(q,"points"))/maxf(1,mini(seats,9)-filled))
		var best = ""
		var most = 0.0
		for id in offers:
			var u = roster[id]
			if u.hero or u.role=="civil" or (u.unique or "banner" in u.traits or u.role=="support") and q.has(id) or total(q,"price")+u.price>purse or total(q,"points")+u.points>room or u.points>share:
				continue
			var worth = pow(u.points,.4)*pow(.78,q.get(id,0))
			if id in kin:worth *= 1.32
			if role(u)==r.oaths.want():worth *= 1.18
			if u.role=="support":worth *= .6
			if worth>most:
				most = worth
				best = id
		if not best:
			break
		q[best] = int(q.get(best,0))+1
	if not q:
		r.alert = "금화 부족" if room>0 and seats>0 else "출전 한도 도달"
		return
	shop.qty = q
	r.save()

# What the band could do with before the next fight.
func needs():
	var out = []
	var room = r.limit_points()-r.points()
	if not r.journey.injured().is_empty() and s.gold>=r.heal_cost():
		out.append("치료")
	if r.field_count()<r.MAX_ARMY and room>=10 and s.gold>=40:
		out.append("영입")
	if s.gold>=45+25*s.bought and (room<15 and r.field_count()<r.MAX_ARMY or s.army.size()>r.field_count()):
		out.append("한도")
	return out

# Resolve in the same offer order as confirm, including a smaller recruit
# who can fit after an expensive one has gone to the reserve.
func preview():
	var joiners = []
	var used = r.points()
	var seats = r.MAX_ARMY-r.field_count()
	var active = 0
	var reserve = 0
	for id in s.market_units.ids:
		for i in int(s.market_units.qty.get(id,0)):
			if active<seats and used+roster[id].points<=r.limit_points():
				used += roster[id].points
				active += 1
				joiners.append({id=id})
			else:reserve += 1
	return {field=active,reserve=reserve,points=used,joiners=joiners}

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
	r.shade.hired(q.keys())
	for id in shop.ids.duplicate():
		if id not in q:continue
		for i in int(q[id]):r.enlist(id)
		shop.ids.erase(id)
	shop.qty={}
	s.draft=false
	r.camp()
