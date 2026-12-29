extends SceneTree
func _initialize():call_deferred("go")

func go():
	seed(4806)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var v = g.online
	v.file = "user://test-practice.json"
	v.open()
	var r = v.rules
	var trials = 0
	for budget in range(r.MIN_GOLD,r.MAX_GOLD+1,r.STEP):
		r.budget = budget
		for side in 2:
			var team = v.AUTO.company(r,side)
			assert(r.valid(team.ids,side,team.gear))
			trials += 1
	r.budget = r.GOLD
	check_odds(r)
	for seat in 2:
		v.open()
		v.press(["side",seat])
		v.press("practice")
		v.press("sample")
		var mine = v.band.duplicate()
		v.press("swap")
		assert(v.side!=seat)
		v.press("clear")
		v.press("swap")
		v.press("ready")
		assert(v.phase=="draft" and v.band==mine)
		v.press("swap")
		v.press("sample")
		var enemy = v.band.duplicate()
		v.press("ready")
		assert(v.side==seat and v.band==mine)
		v.press("ready")
		assert(v.phase=="battle" and v.state.rev==1)
		v.press("speed")
		v.press("speed")
		v.press("auto")
		for k in 6000:
			v.tick(.06)
			assert(v.pending=="" and not v.dirty and not v.request and v.speed==3)
			if v.state.winner!=-1:break
		assert(v.state.winner!=-1 and not v.automatic)
		v.press("again")
		assert(v.state.rev==1 and v.state.winner==-1 and v.other_band.ids==enemy)
		v.press("resign")
		v.tick(.11)
		assert(v.enabled())
		v.press("giveup")
		assert(v.state.winner==1-seat)
		v.press("edit")
		assert(v.phase=="draft" and v.band==mine and v.side==seat)
		v.press("back")
		assert(not v.practice and not v.state)
	print("PASS ",trials," budget/side drafts, forecasts, two full local battles, rematch and re-edit without networking")
	g.free()
	quit()

func check_odds(r):
	# Two 4+ strikes vs one Fate point. No damage on zero penetrations
	# or exactly one penetration and a successful save.
	assert(is_equal_approx(r.wound_chance(2,4,1),.5))
	assert(is_equal_approx(r.wound_chance(2,4,2),.4375))
	var s = r.start(["gondor_archer","rohan_rider"],["orc_sword"],["arrowhead",""],["plate"])
	var a = s.units[0]
	var b = s.units[2]
	b.guard = true
	var before = s.duplicate(true)
	var shot = r.forecast(s,0,2)
	assert(s==before and shot.shot and shot.risk==0)
	assert(shot.need==r.R.wound(4,r.roster[b.id].d+2))
	assert(is_equal_approx(shot.damage,(7-r.roster[a.id].shootValue)/6.0*r.R.share(shot.need)))
	s.units[1].cell = b.cell-1
	s.locked = 1
	var charge = r.forecast(s,1,2)
	assert(charge.charge and charge.attacks==r.roster.rohan_rider.a+1)
	var hit = 0
	var reply = 0
	for i in 10000:
		var event = {"loss":0}
		r.strike(s.duplicate(true),1,2,event)
		if event.loss:
			if event.victim==1:reply+=1
			else:hit+=1
	assert(absf(charge.damage-hit/10000.0)<.02 and absf(charge.risk-reply/10000.0)<.02)
