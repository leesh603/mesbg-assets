extends SceneTree
# A chapter hangs together: the lord's scheme, gains for the last battle, the choice of a road, the length of a run.
func _initialize(): call_deferred("go")
var g
var r
func party(stage,goal=70):
	r.fresh()
	r.state.goal = goal
	r.refresh()
	r.state.sound = false
	r.state.draft = false
	r.state.gold = 99999
	r.state.bought = 10
	r.state.cleared = stage
	for id in ["aragorn","legolas","rohan_rider","mt_spear","gondor_archer","mt_swordshield"]:
		r.enlist(id)
	r.journey.generate()
	r.refresh()

func boss_with(gains,foiled=true):
	seed(5)
	party(9)
	r.state.road.seed = 77
	r.state.road.col = 6
	r.state.road.lane = 0
	r.state.road.foiled = foiled
	r.state.road.gains = gains
	r.refresh()
	r.start()
	assert(r.job.boss)

func men(evil): return g.units.filter(func(u):return u.evil==evil)

func go():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	r = g.run
	r.file = "user://check-front.json"
	var F = r.front
	assert(F.PLOTS.size()==14 and F.PLOTS.all(func(p):return p=="" or F.SCHEMES.has(p)))
	for task in r.TASKS:
		assert(F.GAINS.has(task) and F.SHORT.has(task) and F.text(task,1)!=F.text(task,2))
	# the first chapter is plain, later ones ask for a road
	party(0)
	assert(not F.waiting() and F.plot()=="")
	party(5)
	assert(F.waiting() and F.choose_from().size()==3 and F.plot()=="iron")
	for id in F.ROUTES:
		party(5)
		r.state.road.choices = [id]
		F.take(id)
		assert(F.route()==id and not F.waiting() and F.choose_from()==[id])
		var stops = r.state.road.cols[2].map(func(n):return n.kind)
		stops.sort()
		var plan = F.ROUTES[id][2].duplicate()
		plan.sort()
		assert(stops==plan)
		var picked = r.state.road.cols[3].filter(func(n):return n.kind=="elite").size()
		assert(picked==F.ROUTES[id][3])
		r.open_map()
		assert(r.screen=="map")
	# saved and loaded, the road is the same
	var before = JSON.stringify(r.state.road)
	r.state = JSON.parse_string(JSON.stringify(r.state))
	r.refresh()
	assert(JSON.parse_string(before)==JSON.parse_string(JSON.stringify(r.state.road)))
	# a battle won leaves its gain, a picked host two and the end of the scheme
	seed(3)
	party(5)
	F.take(F.choose_from()[0])
	r.start()
	r.finish(true)
	assert(F.gains().values()==[1] and F.plot()=="iron")
	r.active = false
	r.state.loot = []
	r.state.road.col = 1
	for n in r.state.road.cols[1]:
		n.kind = "elite"
		n.mission = "purge"
	r.refresh()
	r.start()
	r.finish(true)
	assert(F.gains().purge>=2 and F.plot()=="" and r.state.road.foiled)
	assert(r.notes.any(func(n):return "계략 격파" in n[0]))
	# what the gains do in the last battle
	boss_with([])
	var plain = r.job.ids.size()
	var standing = men(true).size()
	var chiefs = r.job.ids.filter(func(id):return g.roster[id].hero).size()
	var strong = int(r.boss.w)
	var mine = men(false)[0]
	var base = [mine.t,int(mine.f),men(false).size(),int(men(true).filter(func(u):return not u.hero)[0].f),g.spirit[0]]
	boss_with([["purge",1]])
	assert(r.job.ids.size()==plain and men(true).size()==standing-2 and r.arrivals().is_empty())
	boss_with([["commander",1]])
	assert(r.job.ids.filter(func(id):return g.roster[id].hero).size()==chiefs-1)
	boss_with([["breakthrough",1]])
	assert(int(r.boss.w)==maxi(3,strong-2))
	boss_with([["survive",1],["scouting",1],["rescue",1],["annihilation",1],["hold",1]])
	mine = men(false)[0]
	assert([mine.t,int(mine.f),men(false).size(),int(men(true).filter(func(u):return not u.hero)[0].f)]==[base[0]+1,base[1]+1,base[2]+3,base[3]-1])
	assert(men(false).filter(func(u):return u.get("guest",false)).size()==3)
	assert(g.units.all(func(u):return g.occupant(u.cell)==u))
	r.fight()
	# Aragorn can open beside Legolas. The bond adds its own point on top of scouting.
	var bond = int(g.current.get("bond_used",false))
	assert(g.current.evil or g.ap==int(g.current.budget)+2+bond)
	assert(men(false).filter(func(u):return not is_same(u,g.current)).all(func(u):return u.rally==2))
	# the scheme bites until it is foiled
	boss_with([],false)
	var lords = men(true).filter(func(u):return u.hero and not is_same(u,r.boss))
	assert(lords)
	var hard = lords.map(func(u):return int(u.d))
	boss_with([],true)
	assert(hard==men(true).filter(func(u):return u.hero and not is_same(u,r.boss)).map(func(u):return int(u.d)+1))
	# the wagons heal and bring supplies before the last battle
	party(9)
	r.state.road.col = 5
	r.state.road.lane = 0
	r.state.road.gains = [["escort",1]]
	r.state.army[1].scar = 1
	r.journey.advance()
	assert(int(r.state.army[1].scar)==0)
	# a short expedition ends after its last chapter and may go on
	party(19,20)
	r.state.road.col = 6
	r.state.road.lane = 0
	r.refresh()
	r.start()
	r.finish(true)
	r.after_battle(true)
	assert(r.state.cleared==20 and r.screen=="finale" and F.further()[0]==40)
	var band = r.state.army.size()
	F.march_on()
	assert(r.screen=="camp" and F.last()==40 and r.state.army.size()==band and r.journey.chapter()==4 and F.waiting())
	assert(int(r.state.recap.chapter)>=1)
	r.later = true
	r.open_map()
	assert(r.screen=="route")
	# beaten back once too often: the expedition is over, before that men and money come
	party(5)
	r.state.difficulty = "despair"
	r.refresh()
	for k in 3:
		var purse = int(r.state.gold)
		var size = r.state.army.size()
		r.state.morale = 1
		r.active = false
		r.start()
		r.notes = []
		assert(r.journey.lost() and r.state.gold==purse+120 and r.state.army.size()==size+2)
		assert(r.state.get("spent",false)==(k==2))
	r.after_battle(true)
	assert(r.screen=="over")
	r.camp()
	assert(r.screen=="over")
	party(20)
	r.state.difficulty = "normal"
	assert(F.tries()==6)
	F.take(F.choose_from()[0])
	# an old save without any of this still runs
	r.state.road.erase("route")
	r.state.road.erase("choices")
	r.state.road.erase("scheme")
	r.state.road.erase("gains")
	r.state.erase("goal")
	r.refresh()
	r.open_map()
	assert(r.screen=="map" and F.last()==70)
	r.start()
	r.finish(true)
	assert(F.gains().size()==1)
	print("PASS schemes, gains, roads, wagons, length of the run, old saves")
	quit()
