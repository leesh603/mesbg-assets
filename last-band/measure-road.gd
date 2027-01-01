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

# Follow the same mandatory choices as a human player, preferring signets
# that benefit current fighters or complete their house bonus.
func choose_signet():
	var score = {"coin":3,"herb":2,"banner":3}
	for m in s.army:
		if not m.field:continue
		var u = g.roster[m.id]
		var horse = "mounted" in u.traits
		var keys = ["wind","lance","saddle"] if horse else ["wall","steel"] if not u.shootRange else ["wall"]
		if u.hero:keys.append_array(["captain","watch"])
		if u.shootRange:keys.append_array(["hunt","arrow"])
		for key in keys:score[key] = score.get(key,0)+1
	var best = ""
	var top = -1
	for id in s.signets.offers:
		var weight = score.get(id,0)
		if r.SIGNS.count(s,r.SIGNS.BOOK[id][1])==1:weight += 3
		if weight>top:
			top = weight
			best = id
	if best:
		var picked = r.SIGNS.keep(s,best)
		assert(picked)
		buys.append("signet."+best)

func prepare():
	r.camp()
	if s.loot:
		if r.beacons.watch():
			r.beacons.choose(int(r.field_count()<10))
			buys.append("beacon."+s.watch.escort)
		choose_signet()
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
			if r.screen=="rally":
				r.rally("line")
				buys.append("rally.line")
			elif r.screen=="hire":hire()
			else:break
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
		# Read the actual soldiers left on the board. The next route and the
		# ledger may already contain reinforcements, burials and injuries.
		var carried = g.units.filter(func(u):return u.get("borne",false))
		var standing = g.units.filter(func(u):return u.hp>0 and not u.evil and not u.get("guest",false))
		row.append_array([standing.size(),carried[0].id if carried else "-",s.beaten if s.has("beaten") else 0])
		logbook.store_line("\t".join(row.map(func(x):return str(x))))
		logbook.flush()
	print(n," reached ",s.cleared," losses ",losses)

func play():
	var args = OS.get_cmdline_user_args()
	logbook = FileAccess.open(args[0],FileAccess.WRITE)
	logbook.store_line("seed\tattempt\tstage\tmission\tpoints\tenemy\tfield\tgold\tpurchases\tresult\trounds\tarmy\tafter\tcleared\tstanding\tcarried\tretreats")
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
