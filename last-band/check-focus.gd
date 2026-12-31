extends SceneTree
# Auto targeting is a preference for a legal attack, not an extra player action.
func _initialize(): call_deferred("go")
func ready_for(g,mission,seeds):
	var r = g.run
	seed(seeds)
	r.fresh()
	r.refresh()
	r.state.sound = false
	r.state.cleared = 6
	r.state.draft = false
	r.state.gold = 99999
	r.state.bought = 10
	for id in ["aragorn","legolas","rohan_rider","mt_spear","gondor_archer","mt_swordshield","mt_spear","gondor_archer"]:
		if r.points()+g.roster[id].points<=r.limit_points():
			r.enlist(id)
	r.journey.generate()
	r.state.road.col = 1
	var here = r.state.road.cols[1][0]
	here.kind = "battle"
	here.mission = mission
	r.state.road.pick = 0
	r.refresh()
	r.camp()
	r.auto_pick()
	r.start()
	assert(r.job.mission==mission)
	r.fight()

func go():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var r = g.run
	r.file = "user://qa-focus.json"
	g.suspend.on = false
	ready_for(g,"annihilation",17)
	var a = r.aims
	var us = r.alive(false)[0]
	var foes = r.alive(true)
	var who = foes[0]
	assert(not a.commandable())
	g.auto = true
	g.phase = "ready"
	g.cutin = {}
	g.clock += 12
	g.current = us
	g.index = g.units.find(us)
	g.ap = 6
	g.clear_selection()
	g.rebuild()
	assert(a.commandable())
	g.hud.press(g.hud.focus_key().get_center())
	assert(a.priority()!=null)
	g.hud.press(g.hud.focus_key().get_center())
	assert(a.priority()==null)
	a.signal_foe(us)
	assert(a.priority()==null)
	var tap = g.field.camera*g.pos(who.cell)
	g.tap(tap)
	assert(is_same(who,a.priority()))
	var args = OS.get_cmdline_user_args()
	if args:
		for i in 8:
			g.clock += .18
			g.queue_redraw()
			g.hud.queue_redraw()
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0]+"/focus.png")
	g.tap(tap)
	assert(not a.priority())
	var other = foes[1]
	for u in g.units:
		if u not in [us,who,other]:u.hp = 0
	g.land.blocks.clear()
	g.land.hills.clear()
	g.land.woods.clear()
	g.land.fires.clear()
	us.cell = Vector2i(7,5)
	who.cell = Vector2i(8,5)
	other.cell = Vector2i(6,5)
	g.ap = 3
	g.rebuild()
	a.brief(us)
	for enemy in [who,other]:
		enemy.leader = false
		enemy.hp = 1
		a.signal_foe(enemy)
		assert(a.order_bonus(us,enemy)>0)
		g.single_out("free",0,foes)
		assert(is_same(g.target,enemy))
	assert(g.ap==3 and g.phase=="ready")
	a.task = "ward"
	assert(not a.order_bonus(us,other))
	a.task = ""
	other.hp = 0
	assert(not a.priority())
	g.single_out("free",0,foes)
	assert(is_same(g.target,who))
	a.signal_foe(who)
	g.auto = false
	assert(not a.priority())
	r.active = false
	g.auto = true
	assert(not a.commandable() and not a.priority())
	print("PASS automatic focus, HUD tap, target switch, cost, escort role, dead target, other modes")
	g.free()
	quit()
