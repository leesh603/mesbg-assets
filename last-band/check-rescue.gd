extends SceneTree
# Carry an ally in the field. Exercise both the battle page on disk and
# the persistent company, including a survivor who needs treatment.
var g
var r

func _initialize():call_deferred("go")

func picture(label):
	var args = OS.get_cmdline_user_args()
	if not args:return
	for frame in 15:
		g.clock += .05
		g.queue_redraw()
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0]+"/"+label+".png")

func field():
	seed(665)
	r.state = {}
	r.fresh()
	r.state.merge({draft=false,sound=false,cleared=6,bought=8,gold=500},true)
	for id in ["aragorn","legolas","mt_spear","mt_swordshield","rohan_rider","gondor_archer"]:
		r.enlist(id)
	r.refresh()
	r.journey.generate()
	r.state.road.col = 1
	r.state.road.pick = 0
	var first = r.state.road.cols[1][0]
	first.kind = "battle"
	first.mission = "annihilation"
	r.refresh()
	r.camp()
	r.start()
	r.fight()
	g.auto = false
	g.current = who("legolas")
	g.index = g.units.find(g.current)
	g.current.cell = Vector2i(5,5)
	who("aragorn").cell = Vector2i(6,5)
	g.land.blocks.erase(Vector2i(6,5))
	g.land.fires.erase(Vector2i(6,5))
	g.land.pits.erase(Vector2i(6,5))
	g.ap = 7
	g.clock += 10
	r.curtain = -10
	g.phase = "ready"
	g.cutin = {}
	g.clear_selection()
	g.rebuild()

func who(id):
	return g.units.filter(func(u):return u.id==id)[0]

func save_turn():
	g.clock += 5
	g.suspend.keep()
	g.suspend.kept = {}
	assert(g.suspend.waiting())
	g.suspend.resume()

func go():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	r = g.run
	r.file = "user://qa-carry.json"
	g.suspend.file = "user://qa-carry.dat"
	g.suspend.on = true
	var aid = r.RESCUE
	field()
	var foe = r.alive(true)[0]
	var rider = who("rohan_rider")
	rider.hp = 0
	aid.fallen(r,rider)
	assert(not aid.mark(r))
	var foot = who("mt_spear")
	foot.hp = 0
	for key in ["guest","fled","safe","evil"]:
		foot[key] = true
		aid.fallen(r,foot)
		assert(not aid.mark(r))
		foot[key] = false
	aid.fallen(r,foot)
	assert(aid.patient(r,aid.mark(r))==foot)
	g.hurt(who("aragorn"),foe,99)
	var spot = who("aragorn").cell
	assert(aid.mark(r).at==spot)
	aid.fallen(r,foot)
	assert(aid.mark(r).at==spot)
	assert(not aid.carry(r,foe))
	assert(not aid.carry(r,g.current))
	assert(not aid.carry(r,who("aragorn")))
	g.cycle += 1
	assert(aid.mark(r))
	g.cycle += 1
	assert(not aid.mark(r))
	field()
	g.hurt(who("aragorn"),r.alive(true)[0],99)
	save_turn()
	assert(aid.patient(r,aid.mark(r))==who("aragorn"))
	assert(spot in g.paths)
	g.focus = spot
	g.route = g.paths[spot]
	assert(not who("aragorn").safe)
	await picture("leaf")
	g.move_to(g.route)
	for i in 40:
		g._process(.06)
		if g.phase!="walk":break
	assert(g.current.cell==spot and who("aragorn").safe and who("aragorn").hp==0)
	assert(g.memo.is_empty() and r.job.carried and not aid.mark(r))
	await picture("carried")
	save_turn()
	assert(who("aragorn").safe and r.job.carried)
	g.hurt(who("mt_spear"),r.alive(true)[0],99)
	assert(not aid.mark(r))
	var survivor = who("aragorn").member
	r.finish(false,true)
	assert(r.among(survivor,r.state.army) and survivor.hurt)
	assert(not r.state.army.any(func(m):return m.id=="mt_spear"))
	field()
	g.hurt(who("aragorn"),r.alive(true)[0],99)
	g.current.cell = spot
	r.sites.visit(g.current)
	assert(r.job.carried)
	survivor = who("aragorn").member
	save_turn()
	assert(g.suspend.waiting())
	g.suspend.desert()
	assert(r.among(survivor,r.state.army) and survivor.hurt)
	print("PASS rescue exclusions, priority, deadline, movement, suspension, withdrawal and desertion")
	g.free()
	quit()
