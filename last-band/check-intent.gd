extends SceneTree
# What is shown of the enemy's mind must be what he then does, and looking into it must change nothing.
func _initialize(): call_deferred("go")
var g
var r
func picture():
	return [g.current.serial,g.ap,g.paths,g.spent,g.route,g.index,g.phase,g.units.map(func(u):return [u.cell,u.hp,u.high,u.flank,u.moved,u.guard,u.budget])]
func go():
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	r = g.run; r.file = "user://intent.json"
	var took = 0; var told = 0; var right = 0; var none = 0; var quiet = 0
	for game in 8:
		seed(40+game)
		r.fresh(); r.refresh(); r.state.sound = false; r.state.draft = false; r.state.cleared = 2+game*2; r.state.bought = 4
		for id in ["aragorn","mt_spear","gondor_archer","mt_swordshield","rohan_rider","legolas","mt_spear","gondor_archer"]:
			if r.points()+g.roster[id].points<=r.limit_points(): r.enlist(id)
		r.journey.generate(); r.refresh()
		for m in r.state.road.cols[int(r.state.road.col)]: m.mission = "annihilation"
		r.refresh(); r.camp(); r.start(); r.fight(); g.auto = true
		var plan = null; var before = -1; var hit = null
		for step in 5000:
			g._process(.1)
			if g.outcome: break
			var u = g.current
			if u.serial!=before:
				if plan:
					if plan[1]:
						told += 1; right += int(hit!=null and is_same(hit,plan[1]))
					else:
						none += 1; quiet += int(hit==null)
				before = u.serial; hit = null; plan = null
				if u.evil and u.hp>0 and g.phase=="ready" and not is_same(u,r.boss):
					var was = picture()
					var dice = randi(); seed(dice); var a = randi(); seed(dice)
					var t = Time.get_ticks_usec()
					plan = [u,g.foresee(u)]
					took = maxi(took,Time.get_ticks_usec()-t)
					assert(randi()==a,"dice touched"); seed(dice)
					assert(picture()==was,"foresee left a trace")
			elif plan and hit==null and g.phase!="ready" and g.phase!="walk" and g.target and not g.target.evil:
				hit = g.target
	print("slowest %.1f ms"%(took/1000.0))
	print("told %d right %d · none %d quiet %d"%[told,right,none,quiet])
	assert(told>30 and right>=told*.8)
	print("PASS intent")
	quit()
