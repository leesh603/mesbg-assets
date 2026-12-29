extends RefCounted
# Soldiers who live through battles side by side become comrades, two and two.
# Near each other they fight better, later one may take the blow meant for the other.
# When one dies the other fights on in a rage, grieves, and has a score to settle with the people that did it.
# On the member: no (his number), near {number: battles}, fellow (number), shared, lost, grief, avenge, blood.
const WITHIN = 2 # tiles at the end of a round
const ROUNDS = 1 # this often in one battle counts as fighting side by side
const BOUND = 2 # battles until they are comrades
const SWORN = 4 # battles until they die for each other
const GRIEF = 3
const BLOOD = 3 # of the slayer's people
var r
var s

func setup(run):
	r = run
	s = run.state
	for m in s.army+s.get("graves",[]):
		number(m)
	for m in s.army:
		if m.get("lost","") and mate(m): # brought back from the dead
			for key in ["lost","grief","avenge","blood"]:
				m.erase(key)

func number(m):
	if not m.has("no"):
		s.roll = int(s.get("roll",0))+1
		m.no = s.roll

func soldier(m): return not r.g.roster[m.id].hero

func find(no,list):
	for m in list:
		if int(m.get("no",-1))==no:
			return m
	return null

func mate(m): return find(int(m.fellow),s.army) if m.has("fellow") else null
func sworn(m): return int(m.get("shared",0))>=SWORN
func title(m): return "생사의 전우" if sworn(m) else "전우"

# One line about him, and whether it is a good one.
func word(m):
	if m.get("lost",""):
		if int(m.get("grief",0))>0:
			return ["비탄   %s   %d전"%[m.lost,int(m.grief)],false]
		return ["복수   %s   %d / %d"%[r.g.companies.FACTIONS.get(m.avenge,""),int(m.get("blood",0)),BLOOD],false] if m.get("avenge","") else []
	var other = mate(m)
	return [title(m)+"   "+r.company.called(other),true] if other else []

# ---- on the field
func partner(u):
	if u.evil or not u.get("member") is Dictionary or not u.member.has("fellow"):
		return null
	for v in r.g.units:
		if v!=u and not v.evil and v.get("member") is Dictionary and int(v.member.get("no",-1))==int(u.member.fellow):
			return v
	return null

func friend(u,m):
	if int(m.get("grief",0))>0:
		r.company.add(u,{courage=-1})
	if m.get("avenge","") and u.has("hooks"):
		r.g.profile.grant(u,"avenge:"+m.avenge)

# Pals of the heroes come from lore, theirs from the road.
func pair_up():
	if not r or not r.active:
		return
	for u in r.g.units:
		var v = partner(u)
		if v and not u.pals.any(func(p):return is_same(p[0],v)):
			u.pals.append([v,"전우"])

func round_end():
	if not r.active:
		return
	var men = r.g.units.filter(func(u):return not u.evil and u.hp>0 and not u.hero and not u.get("guest",false) and u.get("member") is Dictionary and u.member.has("no"))
	for u in men:
		for v in men:
			if int(u.member.no)<int(v.member.no) and r.g.RULES.distance(u.cell,v.cell)<=WITHIN:
				for e in [[u,v],[v,u]]:
					if not e[0].has("beside"):
						e[0].beside = {}
					var key = str(int(e[1].member.no))
					e[0].beside[key] = int(e[0].beside.get(key,0))+1

# Would his comrade beside him take this blow?
func ward(u):
	if not r or not r.active or u.evil or u.get("clung",false):
		return null
	var v = partner(u)
	if not v or not sworn(u.member) or v.hp<=0 or v.down or r.g.RULES.distance(u.cell,v.cell)>1:
		return null
	return v

func fell(u):
	if not r.active:
		return
	var v = partner(u)
	if v and v.hp>0:
		v.a += 1
		v.calm = 1
		v.rally += 2
		r.g.say(v,"분노",r.g.RED)

func felled(killer,victim):
	if killer.evil:
		victim.slain_by = killer.faction
		return
	if not killer.get("member") is Dictionary or not killer.member.get("avenge","") or killer.member.avenge!=victim.faction:
		return
	var m = killer.member
	m.blood = int(m.get("blood",0))+1
	if m.blood>=BLOOD:
		r.annals.add("%s, 복수를 마치다"%r.company.called(m),"%s의 몫이었다."%m.lost,"duel",[m.id])
		r.notes.append(["%s  복수 완수  ·  맹렬"%r.company.called(m),true])
		r.g.say(killer,"복수 완수",r.g.GOLD)
		m.mark = "fierce"
		m.left = 0
		forget(m)

func forget(m):
	for key in ["fellow","shared","lost","grief","avenge","blood"]:
		m.erase(key)

# ---- after a battle, when the dead have been counted
func settle():
	round_end()
	var men = r.g.units.filter(func(u):return not u.evil and u.get("member") is Dictionary and u.member.has("no") and r.among(u.member,s.army))
	for m in s.army:
		if int(m.get("grief",0))>0 and m.field:
			m.grief = int(m.grief)-1
			if m.grief==0 and not m.get("avenge",""):
				forget(m)
	for u in men:
		if u.hp<=0:
			continue
		for key in u.get("beside",{}):
			if int(u.beside[key])>=ROUNDS and find(int(key),s.army):
				if not u.member.has("near"):
					u.member.near = {}
				u.member.near[key] = int(u.member.near.get(key,0))+1
		# Once comrades, every battle both live through counts.
		var v = partner(u)
		if v and v.hp>0:
			u.member.shared = int(u.member.get("shared",0))+1
			if u.member.shared==SWORN and int(u.member.no)<int(v.member.no):
				tell(u.member,v.member,"생사의 전우")
	mourn()
	# The longest side by side first.
	var pairs = []
	for m in s.army:
		if soldier(m) and not m.has("fellow"):
			for key in m.get("near",{}):
				var other = find(int(key),s.army)
				if other and int(m.no)<int(key) and not other.has("fellow") and int(m.near[key])>=BOUND:
					pairs.append([m,other,int(m.near[key])])
	pairs.sort_custom(func(a,b):return a[2]>b[2] if a[2]!=b[2] else int(a[0].no)<int(b[0].no))
	for e in pairs:
		if e[0].has("fellow") or e[1].has("fellow"):
			continue
		for i in 2:
			e[i].fellow = int(e[1-i].no)
			e[i].shared = e[2]
		tell(e[0],e[1],"전우")

# ---- by the fire of a camp
func bind(a,b):
	for e in [[a,b],[b,a]]:
		e[0].fellow = int(e[1].no)
		e[0].shared = maxi(1,int(e[0].get("near",{}).get(str(int(e[1].no)),1)))
	tell(a,b,"전우")

# What a night together can do: ease the grief, or bring together two who have none.
func night():
	if s.army.any(func(m):return int(m.get("grief",0))>0):
		return {kind="wake"}
	var free = s.army.filter(func(m):return m.field and soldier(m) and not m.has("fellow"))
	var best = []
	for i in free.size():
		for j in range(i+1,free.size()):
			var n = int(free[i].get("near",{}).get(str(int(free[j].no)),0))
			if not best or n>best[2]:
				best = [free[i],free[j],n]
	return {kind="fire",a=int(best[0].no),b=int(best[1].no)} if best else {}

func console():
	for m in s.army:
		if int(m.get("grief",0))>0:
			m.grief = 0
			m.xp += 4
			if not m.get("avenge",""):
				forget(m)

func tell(a,b,name):
	var both = "%s  ·  %s"%[r.company.called(a),r.company.called(b)]
	r.notes.append(["%s   %s"%[name,both],true])
	r.annals.add(both,"함께 살아남아 전우가 되다." if name=="전우" else "서로의 목숨을 맡기다.","hero",[a.id,b.id])

func mourn():
	for m in s.army:
		if not m.has("fellow") or m.get("lost","") or mate(m):
			continue
		var gone = find(int(m.fellow),s.get("graves",[]))
		if not gone:
			forget(m)
			continue
		m.lost = r.company.called(gone).split("(")[0]
		m.grief = GRIEF
		m.blood = 0
		m.avenge = ""
		for u in r.g.units:
			if is_same(u.get("member"),gone):
				m.avenge = str(u.get("slain_by",""))
		r.notes.append(["%s  비탄  ·  %s"%[r.company.called(m),m.lost],false])
		r.annals.add("%s, 전우를 잃다"%r.company.called(m),"%s의 자리가 비다."%m.lost,"dead",[m.id])
