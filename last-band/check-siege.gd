extends SceneTree
# The standing defences and the expedition's stronghold battles. "-- 8" plays every fort eight times.
func _initialize():
	call_deferred("play")

func play():
	seed(11)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var r = g.run
	var S = r.siege
	r.file = "user://qa-siege.json"
	r.state.sound = false
	r.state.might = false
	var args = OS.get_cmdline_user_args()
	var times = int(args[0]) if args else 1
	rules(g)
	for i in S.FORTS.size():
		var e = S.FORTS[i]
		var reached = []
		var rounds = 0
		var fell = [0,0,0]
		for k in times:
			r.hold_fort(i)
			assert(r.screen=="deploy" and S.on and S.wave==1 and S.waves.size()>=2,e.name)
			assert(g.units.all(func(u):return u.cell.x<=S.LINE and g.occupant(u.cell)==u))
			S.steward()
			r.fight()
			g.auto = true
			var last = 1
			for step in 60000:
				g._process(.7)
				assert(S.keep>=0 and S.gate>=0 and S.supply>=0)
				if S.wave!=last:
					last = S.wave
					if times==1:
						print("  wave ",S.wave," step ",step," R",g.cycle," keep ",S.keep," gate ",S.gate," supply ",S.supply," men ",S.alive(false).size())
					for u in g.units:
						assert(u.hp<=0 or g.occupant(u.cell)==u)
				if g.outcome or S.wave>16:
					break
			assert(g.outcome or S.wave>16,"%s wave %d"%[e.name,S.wave])
			reached.append(S.wave)
			fell[0] += int(S.keep<=0)
			fell[1] += int(S.lost_gate)
			fell[2] += S.leaked
			rounds += g.cycle
		reached.sort()
		print("%-10s 웨이브 %s  평균 %.1f라운드  성채 함락 %d  성문 파괴 %d  침입 %d"%([e.name,reached,rounds/float(times)]+fell))
	print("PASS strongholds")
	quit()

func rules(g):
	var r = g.run
	var S = r.siege
	r.hold_fort(0)
	# the road in: over the wall on foot, through the gate for cavalry, blocked for nobody
	var foot = g.make_unit("uruk_swordshield",Vector2i(12,5))
	foot.evil = true
	var troll = g.make_unit("isengard_troll",Vector2i(12,7))
	troll.evil = true
	assert(S.flow(foot)[foot.cell]<200 and S.flow(troll)[troll.cell]<200)
	assert(g.land.cost(Vector2i(6,3),foot)==5 and g.land.cost(Vector2i(6,3),troll)==99 and g.land.cost(Vector2i(6,5),foot)==99)
	assert(g.land.cost(Vector2i(6,5),g.units[0])==1)
	# works: paid, placed, taken back, and never on the wrong ground
	var had = S.supply
	assert(S.build("spike",Vector2i(9,5)) and S.supply==had-3)
	assert(not S.build("spike",Vector2i(9,5)) and not S.build("firepot",Vector2i(9,6)) and not S.build("ballista",Vector2i(9,6)))
	S.remove(Vector2i(9,5))
	assert(S.supply==had)
	S.build("spike",Vector2i(9,5))
	S.stock = {"oil":1}
	assert(S.price("oil")==0 and S.build("oil",Vector2i(9,7)) and S.supply==had-3)
	# a trap stops the walk
	r.screen = ""
	g.index = g.units.find(foot)
	g.begin()
	g.move_to([Vector2i(11,5),Vector2i(10,5),Vector2i(9,5),Vector2i(8,5)])
	assert(g.path.back()==Vector2i(9,5))
	while g.phase=="walk":
		g._process(.1)
	assert(g.phase=="art" and S.works[Vector2i(9,5)].left==2)
	# the gate gives way, and the way is open to a troll
	troll.cell = Vector2i(7,5)
	S.gate = 1
	for i in 30:
		if S.gate>0:
			g.current = troll
			S.batter(troll,Vector2i(6,5))
	assert(S.walls[Vector2i(6,5)]=="open" and g.land.cost(Vector2i(6,5),troll)==1)
	S.supply = 20
	S.mend("gate")
	assert(S.gate==4 and S.walls[Vector2i(6,5)]=="gate")
	# whoever stands on the wall is harder to hurt and harder to hit
	g.units[2].cell = Vector2i(6,3)
	foot.cell = Vector2i(7,3)
	foot.hp = 1
	g.size_up(foot,g.units[2],foot.cell)
	assert(g.units[2].wall==1 and g.units[2].high>=1 and foot.wall==0)
	assert(g.pos(Vector2i(6,3)).y==g.ground_at(Vector2i(6,3)).y-S.RISE and g.cell_at(g.pos(Vector2i(6,3)))==Vector2i(6,3))
	# reaching the keep costs it
	foot.cell = Vector2i(0,5)
	var keep = S.keep
	S.plunder(foot)
	assert(S.keep==keep-1 and foot.hp==0 and foot.fled)
	# warbands: men follow a captain and lose heart with him
	var L = g.legion
	L.form(false)
	var lord = g.units.filter(func(u):return u.hero and not u.evil and L.band(u))[0]
	var men = L.band(lord)
	for u in g.units:
		if u.hero and u!=lord:
			u.hp = 0 # nobody else to steady them
	for u in men:
		u.courage = -20
		u.rules = []
		u.hooks = {}
		u.calm = 0
	lord.hp = 0
	L.fall(lord)
	assert(men.all(func(u):return u.shaken and u.captain!=lord.serial))
	# the expedition: a defence stage is a stronghold of three waves, reserves can be called
	r.trial = -1
	r.fresh()
	r.state.draft = false
	r.state.might = false
	r.state.sound = false
	for id in ["aragorn","legolas","warrior_minas_tirith","warrior_minas_tirith","gondor_archer","gondor_archer"]:
		r.enlist(id)
	r.state.army[5].field = false
	r.state.devices = ["ballista","barrel"]
	r.refresh()
	for n in r.state.road.cols[int(r.state.road.col)]:
		n.mission = "defense"
	r.refresh()
	r.camp()
	assert(r.job.mission=="defense")
	r.start()
	assert(S.on and S.waves.size()==3 and S.stock.ballista==1 and S.stock.oil==1)
	var n = S.waves.reduce(func(sum,w):return sum+w.reduce(func(k,b):return k+b.size(),0),0)
	assert(n>=r.job.ids.size())
	S.supply = 40
	S.call_up(S.recruits()[0])
	assert(g.units.size()==6 and g.units.back().member==r.state.army[5])
	r.fight()
	g.auto = true
	for step in 9000:
		g._process(.7)
		if g.outcome:
			break
	assert(g.outcome!="")
	print("PASS walls, gate, works, warbands and an expedition stronghold: ",g.outcome)
	r.active = false
	g.outcome = ""
