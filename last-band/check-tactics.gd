extends SceneTree
# Preview is read-only. The next round uses the exact same control rule.
func _initialize():call_deferred("go")

func go():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var r = g.run
	r.file = "user://qa-tactics.json"
	var bows = 0
	var flying = 0
	for art in g.SHOWCASE.size():
		var u = g.roster[g.SHOWCASE[art]]
		if g.STRIKES.close_weapon(u):
			bows += 1
			for tick in 81:
				assert(g.attack_frame(art,tick*.01,false) in [0,1,7],g.SHOWCASE[art])
			assert(g.attack_frame(art,g.CONTACT,false) in [1,7],g.SHOWCASE[art])
			if u.shootRange>0:assert(g.attack_frame(art,g.LOOSE,true)==2,g.SHOWCASE[art])
		if g.GIANT.flies(g,art):flying += 1
		for cells in [1,2,5,9]:
			var first = g.GIANT.route_step(g,art,0,cells)
			var last = g.GIANT.route_step(g,art,cells,cells)
			var count = g.GIANT.footfall(g,art,last-first)
			assert(is_equal_approx(count,roundf(count)) and count>=.99,g.SHOWCASE[art])
			assert(is_zero_approx(g.GIANT.route_lift(g,art,0,cells,first)))
			assert(is_zero_approx(g.GIANT.route_lift(g,art,cells,cells,last)))
			if g.GIANT.flies(g,art):
				assert(g.GIANT.route_lift(g,art,cells*.5,cells,(first+last)*.5)>35)
	assert(bows>=52 and flying>0)
	assert(g.LIMBS.looks([102,153,102,153,102],-1,102)==[-1,-1,-1,-1])
	assert(g.LIMBS.looks([102,204,306,255],-1,102)==[1,1,1])
	seed(3)
	r.fresh()
	r.refresh()
	r.state.sound = false
	r.state.cleared = 6
	r.state.gold = 99999
	r.state.bought = 10
	r.state.draft = false
	for id in ["aragorn","mt_spear","mt_swordshield"]:r.enlist(id)
	r.journey.generate()
	r.state.road.col = 1
	r.state.road.pick = 0
	var here = r.state.road.cols[1][0]
	here.kind = "battle"
	here.mission = "escort"
	r.refresh()
	r.camp()
	r.auto_pick()
	r.start()
	r.fight()
	assert(r.job.mission=="escort")
	g.phase = "ready"
	g.auto = false
	g.target = null
	r.cart = Vector2i(9,5)
	r.marked = [r.cart]
	for u in g.units:u.cell = Vector2i(1,1)
	var guard = r.alive(false)[0]
	var other = r.alive(false)[1]
	var foe = r.alive(true)[0]
	g.current = guard
	guard.auto = false
	g.route = [r.cart+Vector2i.LEFT]
	assert(r.control().ours==0)
	var forecast = r.control(true)
	assert(forecast.preview and forecast.ours>0 and forecast.change>0)
	assert(guard.cell==Vector2i(1,1) and not r.control().change)
	guard.cell = g.route.back()
	assert(r.control().change==forecast.change)
	other.cell = r.cart+Vector2i.RIGHT
	assert(r.control().change==3)
	foe.cell = r.cart
	assert(r.control().change==0)
	r.job.mission = "hold"
	r.progress = 2
	guard.cell = Vector2i(1,1)
	other.cell = Vector2i(1,2)
	assert(r.control().change==-1)
	r.progress = 0
	assert(r.control().change==0)
	r.job.mission = "rescue"
	r.rescued = false
	assert(r.control(true).change==0)
	foe.cell = Vector2i(16,3)
	assert(r.control(true).change==1 and not r.rescued)
	r.rescued = true
	assert(r.control().change==1)
	r.job.mission = "escort"
	r.cart = Vector2i(15,5)
	r.marked = [r.cart]
	guard.cell = r.cart+Vector2i.LEFT
	assert(r.control().change==1)
	r.round_end()
	assert(r.cart.x==16 and r.marked[0]==r.cart)
	g.free()
	print("PASS ",bows," close-weapon sets, ",flying," flyers, whole strides, control forecasts and cart arrival")
	quit()
