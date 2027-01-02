extends RefCounted
# Whose host this is. One people fills the ranks of a battle, lords come with their own, and each people fights in a way of its own.
# r.job.host = {k, left, at, cells, prey} so that a resumed battle knows it.
const PACKS = {
	"goblins":["moria_goblin","goblin_spear","goblin_shield","goblin_bow","goblin_prowler","goblin_mercenary","goblin_shaman","goblin_drummer","durburz","zagdush","golfimbul","cave_troll"],
	"wolves":["wild_warg","wild_warg_alpha","warg","warg_alpha","werewolf","warg_rider","warg_rider_spear","warg_rider_bow","gundabad_warg_rider","warg_chieftain","targsh","sharku"],
	"scouts":["uruk_scout","uruk_scout_archer","uruk_captain","ugluk","mauhur","vrasku"],
	"trackers":["orc_tracker","orc_archer","orc_sword","snaga","grishnakh"],
	"spiders":["mirkwood_spider","spider_queen","ashrak"],
	"trolls":["hill_troll","stone_troll","cave_troll","mountain_troll","war_troll","olog_hai","half_troll","troll_shaman"]
}
# lord: [his own people, who else follows him]
const LORDS = {
	"war_troll":[["goblins"],["mordor"]],"cave_troll":[["goblins"],["mordor"]],"saruman":[["isengard"],["dunland"]],"witchking_fellbeast":[["mordor"],["harad"]],"mouth_of_sauron":[["mordor"],["easterling"]],
	"goblin_king":[["goblins"],["goblins"]],"azog":[["gundabad"],["wolves"]],"smaug":[["gundabad"],["goblins"]],"sauron":[["mordor"],["dol_guldur"]],"glaurung":[["gundabad"],["trolls"]],
	"carcharoth":[["wolves"],["gundabad"]],"ungoliant":[["spiders"],["dol_guldur","trolls"]],"gothmog_balrog":[["mordor"],["trolls"]],"ancalagon":[["gundabad"],["trolls"]],"morgoth":[["mordor"],["trolls"]]
}
# chapter by chapter, who may be met on its roads
const ROADS = [
	[[["mordor"],["wolves"]],[["goblins"],["mordor"]],[["mordor"],["goblins"]]],
	[[["isengard"],["dunland"]],[["dunland"],["isengard"]],[["wolves"],["isengard"]]],
	[[["isengard"],["wolves"]],[["dunland"],["isengard"]],[["harad"],["umbar"]]],
	[[["mordor"],["trolls"]],[["easterling"],["rhun"]],[["harad"],["umbar"]]],
	[[["goblins"],["goblins"]],[["spiders"],["dol_guldur","mordor"]],[["gundabad"],["wolves"]]],
	[[["gundabad"],["wolves"]],[["goblins"],["trolls"]],[["wolves"],["gundabad"]]],
	[[["gundabad"],["trolls"]],[["easterling"],["rhun"]],[["goblins"],["trolls"]]],
	[[["mordor"],["dol_guldur"]],[["spiders"],["dol_guldur","mordor"]],[["mordor"],["trolls"]]],
	[[["gundabad"],["trolls"]],[["wolves"],["gundabad"]],[["mordor"],["trolls"]],[["goblins"],["trolls"]]]
]
# people: [name, text, does it mark tiles]
const KINDS = {
	"moria":["끝없는 무리","라운드마다 고블린 +2  ·  적 영웅 전멸 시 중단",false],
	"mordor":["채찍 아래","적 영웅 3칸 내 병사 이동 +2  ·  용기 판정 통과",false],
	"isengard":["흰 손의 화약","표시 칸 힘 8 폭발",true],
	"gundabad":["사냥감 지목","사냥감 상대 부상 재굴림  ·  곁에 아군 2명이면 무효",false],
	"harad":["뱀의 화살비","표시 칸 힘 3 타격  ·  피해 시 행동점 -3",true],
	"easterling":["황금 방진","동료 2명 인접 시 방어 +1 · 밀림 4+ 무시",false],
	"dunland":["횃불","표시 칸 불길",true],
	"wolves":["외톨이 사냥","2칸 내 동료 없는 적 상대 결투 +1 · 부상 +1",false],
	"scouts":["흩어진 원정대","2칸 내 동료 없는 적 상대 결투 +1 · 부상 +1",false],
	"spiders":["천장의 거미","표시 칸 거미 강하  ·  점유 시 차단",true]
}
# A picked host carries something in its blood.
const BLIGHTS = {
	"bloodoath":["피의 맹세","적 전사 시 인접 동료 행동점 +2"],"rot":["썩은 피","적 전사 시 4+ 주변 1칸 힘 4 폭발"],"regrow":["재생","라운드마다 다친 적 상처 1 회복"],
	"thirst":["피의 갈증","피해를 준 적 상처 1 회복"],"gloom":["어둠의 장막","적 피사격 명중 -1"],"thorns":["가시 갑주","근접 피격 적 4+ 힘 3 반격"],"twins":["두 대장","적 영웅 상처 +2  ·  전사 시 나머지 공격 +1"]
}
# What each fighter of that people brings on his own, whoever leads the host.
const OWN = {"moria":"skitter","mordor":"","easterling":"goldwall","rhun":"goldwall"}
var r
var g
var rung = -9.0

func setup(run):
	r = run
	g = run.g

# ---- filling the ranks
func theme(job,stage,dice):
	if job.has("people"):return job.people
	if job.boss:
		if LORDS.has(job.boss):
			return LORDS[job.boss]
	var road = ROADS[mini(stage/5,ROADS.size()-1)]
	return road[dice.randi()%road.size()]

func among(id,keys):
	return keys.any(func(k):return id in PACKS[k] if PACKS.has(k) else r.g.roster[id].faction==k)

func folk(keys):
	var all = r.g.roster
	return all.keys().filter(func(id):return all[id].side=="evil" and among(id,keys))

# Werewolves belong to the First Age, the last stretch of every road, and the riders of Gundabad to the years of the Mountain. Shelob leaves her lair for nobody.
func due_in(id,stage): return stage>={"werewolf":40,"gundabad_warg_rider":20,"shelob":999}.get(id,0)

# Strangers in the line change places with somebody of like worth from the people whose host it is.
func sort(ids,who,dice,finest,stage=99):
	var J = r.journey
	var men = folk(who[0]).filter(func(id):return not r.g.roster[id].hero and id not in J.ODD and J.cost(id)>0 and J.cost(id)<=finest and due_in(id,stage))
	if not men:
		return ids
	var out = []
	for id in ids:
		if among(id,who[0]+who[1]) and r.g.roster[id].hero or among(id,who[0]):
			out.append(id)
		elif not r.g.roster[id].hero:
			var near_ = men.filter(func(o):return J.cost(o)<=maxi(J.cost(id),12))
			if not near_:
				near_ = men
			out.append(near_[dice.randi()%near_.size()])
	return out

func swarm(who): return 8 if "goblins" in who[0] else 0

# ---- the battle
func kind(): return r.job.get("host",{}).get("k","") if r.active and not r.siege.on else ""
func horde(): return r.active and not r.siege.on and r.job.get("folk","")=="goblins"
func on(): return KINDS.has(kind())
func page(): return r.job.host
func title(): return KINDS[kind()][0]
func text(): return KINDS[kind()][1].replace("+2","+3") if kind()=="moria" and r.job.boss=="goblin_king" else KINDS[kind()][1]
func cells(): return page().get("cells",[]).map(func(c):return Vector2i(int(c[0]),int(c[1]))) if on() else []
func due(): return on() and KINDS[kind()][2] and not page().cells.is_empty()
func hot(c): return due() and kind()!="spiders" and [c.x,c.y] in page().cells
func men(evil): return g.units.filter(func(u):return u.hp>0 and u.evil==evil)

func lay():
	r.job.host = {k="",left=0,at=2 if int(r.state.cleared)>=5 else 3,cells=[],prey=-1}
	if r.siege.on:
		return
	page().k = {"goblins":"moria","rhun":"easterling","umbar":"harad"}.get(r.job.get("folk",""),r.job.get("folk",""))
	page().left = 4+mini(8,int(r.state.cleared)/4)+6*int(r.job.boss=="goblin_king") if kind()=="moria" else 2
	if kind() in ["moria","spiders"]:
		g.sheets.ask(g.companies.names(["moria_goblin","goblin_spear","goblin_bow"] if kind()=="moria" else ["mirkwood_spider"],g,false),true)
	dress(men(true))

func blight(): return r.job.get("blight","") if r.active else ""

# Rules of the people, for those on the field and for those who come later.
func dress(list):
	for u in list:
		if OWN.get(u.faction,""):
			g.profile.grant(u,OWN[u.faction])
		if g.profile.RULES.has(blight()) and u.mm<60:
			g.profile.grant(u,blight())
		elif blight()=="twins" and u.hero:
			u.w += 2
			u.hp = int(u.w)
		if kind() in ["wolves","scouts"] and u.id in PACKS[kind()]:
			g.profile.grant(u,"pack")
		if kind()=="mordor" and u.hero and u.faction=="mordor":
			g.profile.grant(u,"lashed")
		if kind()=="gundabad" and u.faction=="gundabad":
			g.profile.grant(u,"hounded")

func prey():
	if kind()!="gundabad":
		return null
	for u in g.units:
		if u.serial==int(page().prey) and u.hp>0:
			return u
	return null
func guarded(u): return g.units.filter(func(v):return v!=u and v.hp>0 and v.evil==u.evil and g.RULES.distance(v.cell,u.cell)==1).size()>=2
func hunted(u): return int(r.job.get("host",{}).get("prey",-1))==u.serial and not guarded(u)

# At the start of a round, after omens and the land have spoken.
func turn():
	if blight()=="regrow":
		for u in men(true):
			if u.hp<u.w and not u.has("floor"):
				u.hp += 1
				g.say(u,"+1",g.RED)
	if not on():
		return
	match kind():
		"moria": tide()
		"mordor":
			for u in men(true):
				if not u.hero and u.mm<50 and men(true).any(func(v):return v.hero and g.RULES.distance(v.cell,u.cell)<=3):
					u.rally += 2
		"gundabad":
			var good = men(false)
			if good and (not prey() or g.cycle%2==0):
				var lone = good.filter(func(u):return not guarded(u))
				var v = (lone if lone else good).pick_random()
				page().prey = v.serial
				g.say(v,"사냥감",g.RED)
				rung = g.clock
		_:
			if not KINDS[kind()][2]:
				return
			if due():
				strike()
			elif g.cycle>=int(page().at) and not r.scenes.due() and not g.omens.due() and not r.realms.due() and not r.warning and not (r.boss and r.lords.kind()):
				tell()

func tide():
	if g.cycle<2 or int(page().left)<1 or not men(true).any(func(u):return u.hero):
		return
	var spots = r.DOORS.map(func(y):return Vector2i(16,y)).filter(func(c):return c in g.cells and c not in g.land.blocks and not g.occupant(c))
	for i in mini(mini(2+int(r.job.boss=="goblin_king"),int(page().left)),spots.size()):
		r.pending.push_front(["moria_goblin","goblin_spear","moria_goblin","goblin_bow"].pick_random())
		var u = r.muster(spots[i])
		r.strength[1] += 1
		page().left = int(page().left)-1
		g.glow.at_cell(g.glow.SMOKE,spots[i],1.1)
		g.say(u,"고블린 등장",g.RED)
		g.units.erase(u) # who has just crept out waits for his turn at the end of the line
		g.units.insert(g.units.filter(func(v):return v.hp>0).size(),u)
	g.foley.play("drums",-15)
	g.profile.stale = true

func tell():
	var good = men(false)
	if not good:
		return
	var out = []
	var seeds = []
	good.shuffle()
	# powder and arrows seek the thickest of the line
	good.sort_custom(func(a,b):return g.circle(a,1).size()>g.circle(b,1).size())
	for i in mini(good.size(),1 if kind()=="isengard" else 2):
		seeds.append(good[i].cell)
	for c in seeds:
		var near_ = g.RULES.neighbours(c)
		near_.shuffle()
		if kind()=="spiders":
			for n in near_:
				if n in g.cells and n not in g.land.blocks and n not in g.land.fires and n not in out and not g.occupant(n):
					out.append(n)
					break
		else:
			for n in [c]+near_.slice(0,3 if kind()=="isengard" else (1 if kind()=="dunland" else 2)):
				if n in g.cells and n not in g.land.blocks and n not in out:
					out.append(n)
	page().cells = out.map(func(c):return [c.x,c.y])
	rung = g.clock
	g.foley.play({"isengard":"drums","harad":"draw","dunland":"howl","spiders":"screech"}[kind()],-14)

func strike():
	var k = kind()
	var F = g.glow
	var struck = cells()
	page().cells = []
	page().at = g.cycle+2
	if k=="spiders":
		for c in struck:
			if g.occupant(c):
				g.say(g.occupant(c),"강하 차단",g.GREEN)
				continue
			if int(page().left)<1:
				continue
			page().left = int(page().left)-1
			r.pending.push_front("mirkwood_spider")
			r.muster(c)
			r.strength[1] += 1
			F.at_cell(F.SNARE,c,1.2)
		g.foley.play("howl",-12)
		g.profile.stale = true
		return
	F.flash({"isengard":Color("ffb060"),"dunland":Color("ff8a40")}.get(k,Color("d8c890")),.2)
	for i in struck.size():
		var c = struck[i]
		F.at_cell(F.QUAKE if k=="harad" else F.BLAST,c,1.15 if k=="isengard" else .8,(i%5)*.04)
		if k!="harad":
			F.scar(c,"scorch")
		var u = g.occupant(c)
		if u and u.hp>0 and not ("flying" in u.traits and k!="harad"):
			var was = u.hp
			match k:
				"isengard": g.supplies.strike(u,u,8)
				"harad":
					g.supplies.strike(u,u,3)
					if u.hp<was and u.hp>0:
						u.stun = true
						g.say(u,"중독",g.GREEN)
				"dunland": g.arts.scorch(u)
		if k=="dunland" and c not in g.land.woods and c not in g.land.hills and c not in r.marked and not (g.occupant(c)):
			g.land.fires[c] = true
	g.foley.play("rockfall" if k=="isengard" else "pierce" if k=="harad" else "howl",-6)
	if k=="isengard":
		g.omens.jolt(8.0)

# The death of one captain maddens the others.
func felled(u):
	if blight()=="twins" and u.evil and u.hero:
		for v in men(true):
			if v.hero:
				v.a += 1
				g.say(v,"공격 +1",g.RED)
				g.glow.burn(v,1.0)

func ground():
	if not on() or r.screen!="":
		return
	for c in cells():
		g.hex(c,Color("ff9a3c") if kind()!="spiders" else Color("c8c8dc"),.2+.08*sin(g.clock*4),.92,3)
	var v = prey()
	if v:
		g.hex(v.cell,g.RED if not guarded(v) else g.GREEN,.12+.05*sin(g.clock*4),.86,3)
