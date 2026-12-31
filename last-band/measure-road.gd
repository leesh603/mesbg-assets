extends SceneTree
# A persistent Normal expedition per seed. No injected fighters, XP or gold.
# Run in an isolated HOME with --script ../measure-road.gd -- FILE [runs] [goal]
var g
var r
var s
var buys = []
var logbook
func _initialize():call_deferred("play")

func record(kind,before):
	buys.append("%s:%d"%[kind,before-s.gold])

func hire():
	var before = s.gold
	var start = s.army.size()
	r.recruits.open()
	r.recruits.advise()
	if s.market_units.qty:
		r.recruits.confirm()
		for m in s.army.slice(start):buys.append("hire."+m.id)
		record("bill",before)
	else:r.camp()

func prepare():
	r.camp()
	if s.loot:
		var choice = 0
		for kind in ["raise","room","relic","troop","gold"]:
			var i = s.loot.find_custom(func(x):return x.kind==kind)
			if i>=0:
				choice = i
				break
		buys.append("loot."+s.loot[choice].kind)
		r.journey.take(choice)
	if r.front.waiting():r.front.take(r.front.choose_from()[0])
	if r.journey.at_stop():
		r.journey.enter()
		if s.stop.kind=="rest":r.journey.buy(0 if r.journey.injured() else 1)
		r.journey.leave()
	r.refresh()
	r.journey.pick(r.journey.open()[0])
	for m in s.army:
		while r.perks.owed(m)>0:
			r.perks.take(m,r.perks.offer(m)[0])
	if r.journey.injured():
		var before = s.gold
		r.heal_all()
		record("heal",before)
	var price = 45+25*s.bought
	if r.field_count()<r.MAX_ARMY and r.limit_points()-r.points()<30 and s.gold>=price+50:
		r.expand()
		buys.append("room:%d"%price)
	if r.field_count()<r.MAX_ARMY and s.gold>=35 and r.points()+6<=r.limit_points():hire()
	for m in s.army:
		if not m.field or not r.can_promote(m):continue
		for id in r.depot.promotion(m).targets:
			if r.depot.quote(m,id).reason:continue
			var before = s.gold
			r.depot.promote(m,id)
			if s.gold<before:
				record("promote."+id,before)
				break
	for stat in ["a","w","d","s"]:
		for m in s.army:
			if not m.field or r.drill_cost(m)>s.gold-65:continue
			var before = s.gold
			r.train(m,stat)
			if s.gold<before:record("train."+m.id+"."+stat,before)
	if not r.can_undo_pick():r.auto_pick()

func run_seed(n,goal):
	seed(n)
	r.state = {}
	r.fresh()
	s = r.state
	s.sound = false
	s.goal = 70
	s.music = 0
	r.refresh()
	buys.clear()
	for reroll in 5:
		hire()
		if s.army:break
		r.recruits.reroll()
	assert(s.army)
	var losses = 0
	for attempt in range(1,goal*4+1):
		if s.cleared>=goal or s.get("spent",false):break
		if not s.army:
			r.fold()
			if r.screen!="hire":break
			hire()
			if not s.army:break
		prepare()
		r.start()
		assert(r.screen=="deploy" and r.field_count()>0 and r.points()<=r.limit_points())
		var row = [n,attempt,s.cleared+1,r.job.mission,r.points(),r.journey.worth(r.job.ids),r.field_count(),s.gold,",".join(buys)]
		buys.clear()
		r.fight()
		g.auto = true
		for tick in 8000:
			g._process(2.0)
			if g.outcome:break
		assert(g.outcome)
		losses += int(g.outcome!="승리")
		assert(s.gold>=0)
		if s.army and not r.field_count():r.auto_pick()
		row.append_array([g.outcome,g.cycle,s.army.size(),s.gold,s.cleared])
		logbook.store_line("\t".join(row.map(func(x):return str(x))))
		logbook.flush()
	print(n," reached ",s.cleared," losses ",losses)

func play():
	var args = OS.get_cmdline_user_args()
	logbook = FileAccess.open(args[0],FileAccess.WRITE)
	logbook.store_line("seed\tattempt\tstage\tmission\tpoints\tenemy\tfield\tgold\tpurchases\tresult\trounds\tarmy\tafter\tcleared")
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	r = g.run
	r.file = "user://qa-road.json"
	for n in (int(args[1]) if args.size()>1 else 3):
		run_seed(113+n*997,int(args[2]) if args.size()>2 else 30)
	logbook.close()
	g.free()
	quit()
