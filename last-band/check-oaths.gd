extends SceneTree
# Every standard and vow: what it gives, what it takes, how it opens, and what it pays.
func _initialize(): call_deferred("go")
var g
var r
func start(flag,vows=[],stage=0):
	r.state = {}
	r.fresh(); r.refresh()
	r.state.legacy.count = {charge=99,shot=99,act=9,win=99,relic=9,hero=99}
	var O = r.oaths
	O.flag = flag; O.vows = vows
	r.state.sound = false; r.state.goal = 70
	var bag = g.supplies.total()
	O.begin()
	assert(g.supplies.total()==bag+2*int(flag=="free"))
	var gold = r.state.gold
	r.state.draft = false; r.state.gold = 9999; r.state.bought = 9; r.state.cleared = stage
	for id in ["aragorn","mt_spear","gondor_archer","rohan_rider","mt_swordshield","legolas","mt_spear","mt_spear","gondor_archer","mt_spear"]: r.enlist(id)
	for m in r.state.army: m.build = ""; m.mark = ""; m.quirk = ""
	r.state.stash = []
	r.journey.generate(); r.state.road.seed = 5
	for col in r.state.road.cols:
		for n in col: n.sky = "clear"
	if stage%5==4: r.state.road.col = 6; r.state.road.lane = 0
	r.refresh()
	return gold
func men():
	r.camp(); r.start()
	var out = {}
	for u in g.units:
		if not u.evil and not u.get("guest",false) and not out.has(u.id):
			out[u.id] = [u.f,u.s,u.d,u.w,u.budget,u.courage,u.reach,u.m,u.t]
	return out
func foes(): return g.units.filter(func(u):return u.evil)
func go():
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	r = g.run; r.file = "user://oaths.json"
	var O = r.oaths
	r.fresh(); r.refresh(); r.state.legacy.count = {}
	assert(O.BANNERS.keys().filter(func(b):return O.open(b))==["free","wall"])
	seed(3)
	var base = start("free"); var plain = men(); var worth = r.journey.target(0)
	var at = {f=0,s=1,d=2,w=3,budget=4,courage=5,reach=6,m=7,t=8}
	var want = {"wall":[["mt_spear","d",1],["mt_spear","budget",-1],["aragorn","d",0],["rohan_rider","d",0]],
		"horse":[["rohan_rider","s",1],["mt_spear","courage",-1]],"bow":[["gondor_archer","reach",1],["gondor_archer","d",-1],["mt_spear","d",0]],
		"few":[["mt_spear","f",1],["mt_spear","w",1],["aragorn","w",0]],"hired":[["aragorn","courage",-1],["mt_spear","courage",-1]],
		"seek":[],"crown":[["aragorn","m",1],["aragorn","t",1],["mt_spear","f",-1]]}
	for id in want:
		seed(3)
		var gold = start(id)
		if id=="hired": assert(gold==base+200)
		if id=="seek": assert(r.state.relics.size()==1 and r.limit_points()==r.data.limit+9*r.data.step-50)
		if id=="horse": assert(int(r.state.stable.horse)==1)
		if id=="few": assert(r.field_count()==8)
		if id=="seek": r.state.relics = []
		var now = men()
		for e in want[id]:
			assert(int(now[e[0]][at[e[1]]])-int(plain[e[0]][at[e[1]]])==e[2],"%s %s"%[id,e])
		# the shop follows the standard
		if O.want():
			for i in 12:
				r.recruits.roll()
				var troops = r.state.market_units.ids.filter(func(x):return not g.roster[x].hero)
				var fit = troops.filter(func(x):return r.recruits.role(g.roster[x])==O.want() or O.want()=="foot" and r.recruits.role(g.roster[x])=="pole")
				assert(fit.size()>=2,"%s %s"%[id,troops])
	print("PASS standards")
	seed(3); start("free",["host"]); r.journey.target(0)
	assert(absf(r.journey.target(0)/worth-1.15)<.001)
	seed(3); start("free"); var pay = r.front.pay(); var tries = r.front.tries()
	seed(3); start("free",["purse","last","swift"])
	assert(absf(r.front.pay()/pay-.8)<.001 and r.front.tries()==tries-2)
	r.camp(); r.start(); r.fight()
	assert(foes().all(func(u):return u.rally>=2))
	seed(3); start("free",[],4); r.camp(); r.start(); var a = foes().map(func(u):return [u.id,u.d,u.m,u.w]); var lord = r.boss.w
	seed(3); start("free",["iron","wrath","star"],4); r.camp(); r.start(); var b = foes().map(func(u):return [u.id,u.d,u.m,u.w])
	assert(r.boss.w==lord+3 and r.boss.hp==r.boss.w)
	for i in a.size():
		assert(a[i][0]==b[i][0])
		if not g.roster[a[i][0]].hero: assert(b[i][1]==a[i][1]+1)
		else: assert(b[i][2]==a[i][2]+1)
	# a lord falls
	var gold = r.state.gold; var relics = r.state.relics.size()
	O.won(r.job)
	assert(r.state.gold==gold+120 and r.state.relics.size()==relics+1 and O.best("free")!="")
	# a match beside the expedition knows nothing of it
	r.active = false
	r.skirmish(0,2)
	assert(g.units.size()>0)
	# an older expedition has no standard and plays on
	r.fresh(); r.refresh(); assert(O.title()=="" and r.MAX_ARMY==r.oaths.MANY and r.oaths.pay()==1.0)
	# the pages: choose, come back, set out
	var M = g.hud.menu
	r.state.legacy.count = {}
	r.screen = "new"; M.draw(g.hud) if false else null
	M.h = g.hud; M.g = g; M.r = r; M.s = r.state
	M.handle("oaths",null); assert(r.screen=="oaths" and M.oaths_from=="new")
	M.handle("banner","wall"); O.vows = []
	for v in ["host","iron","star","last"]: M.handle("vow",v)
	assert(O.vows==["host","iron","star"])
	M.handle("vow","host"); M.handle("new",null); M.handle("reset",null)
	assert(r.state.banner=="wall" and r.state.vows==["iron","star"])
	print("PASS vows and pages")
	quit()
