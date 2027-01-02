extends SceneTree
# A persistent expedition per seed. No injected fighters, XP or gold.
# Run in an isolated HOME with --script ../measure-road.gd -- FILE [runs] [goal] [level] [first] [old]
# The Ring's road from Bree unless the last word is "old". Raids are fought, paid off or fled, gear is worn, and the
# shadow is sung away when it grows too long, as the pages on the road offer it.
var g
var r
var s
var level = "normal"
var ring = true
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

# Whatever lies in the store goes to the first fighter in the line who can carry it.
func outfit():
	for id in s.stash.duplicate():
		for m in s.army:
			if m.field and r.company.fits(id,m) and r.company.room(m,id):
				r.company.equip(m,id)
				break

# True when something on the road took this step, so the band has to look to itself again.
func waylaid():
	if not r.raids.bars():return false
	var R = r.raids
	var whole = s.army.filter(func(m):return m.field and not m.hurt).size()
	var list = R.choices()
	var pick = 0
	if R.fight_of(R.raid().id):
		if whole<6:pick = 2 if list[2][3] and s.gold>=R.toll()+50 else 1
	elif r.journey.injured() and list[1][3]:pick = 1
	buys.append("raid.%s.%d"%[R.raid().id,pick])
	assert(R.choose(pick))
	if R.met():R.proceed()
	return not R.fighting()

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
	if r.can_undo_pick() and r.points()>r.limit_points():r.picked = {}
	if not r.can_undo_pick():r.auto_pick()
	outfit()
	if r.shade.tier()>=2 and not r.shade.why("song") and s.gold>=90:
		r.shade.act("song")
		buys.append("song")
	elif r.field_count()<9 and r.shade.level()<=3 and not r.shade.why("call"):
		if r.shade.act("call"):buys.append("call")

func run_seed(n,goal):
	seed(n)
	r.state = {}
	r.fresh(ring)
	s = r.state
	s.sound = false
	s.difficulty = level
	s.goal = 90 if ring else 70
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
		for step in 4:
			if not waylaid():break
			prepare()
		if r.screen!="deploy":r.start()
		assert(r.screen=="deploy" and r.field_count()>0 and r.points()<=r.limit_points())
		var row = [n,attempt,s.cleared+1,r.job.mission,r.points(),r.journey.worth(r.job.ids),r.field_count(),s.gold,",".join(buys)]
		var what = [level,r.job.get("raid","-"),r.job.boss if r.job.boss else "-",int(r.job.get("elite",false)),int(r.job.get("mettle",0)),r.job.ids.size(),s.morale,int(s.grit),r.shade.level(),s.relics.size()]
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
		row.append_array(what)
		logbook.store_line("\t".join(row.map(func(x):return str(x))))
		logbook.flush()
	print(n," reached ",s.cleared," losses ",losses)

func play():
	var args = OS.get_cmdline_user_args()
	logbook = FileAccess.open(args[0],FileAccess.WRITE)
	logbook.store_line("seed\tattempt\tstage\tmission\tpoints\tenemy\tfield\tgold\tpurchases\tresult\trounds\tarmy\tafter\tcleared\tstanding\tcarried\tretreats\tlevel\traid\tboss\telite\tmettle\tfoes\tflags\tgrit\tshadow\trelics")
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	r = g.run
	r.file = "user://qa-road.json"
	if args.size()>3:level = args[3]
	assert(level in r.LEVELS)
	ring = args.size()<6 or args[5]!="old"
	var first = int(args[4]) if args.size()>4 else 0
	for n in range(first,first+(int(args[1]) if args.size()>1 else 3)):
		run_seed(113+n*997,int(args[2]) if args.size()>2 else 40)
	logbook.close()
	g.free()
	quit()
