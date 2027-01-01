extends SceneTree
# Every lord's attacks and moods, their answers, and what every land does.
func _initialize(): call_deferred("go")
var g
var r
const AT = {war_troll=4,saruman=9,witchking_fellbeast=14,mouth_of_sauron=19,goblin_king=24,azog=29,smaug=34,sauron=39,glaurung=44,carcharoth=49,ungoliant=54,gothmog_balrog=59,ancalagon=64,morgoth=69}
func field(lord):
	var stage = AT[lord]
	r.fresh(); r.refresh()
	r.state.sound = false; r.state.draft = false; r.state.gold = 99999; r.state.goal = 70; r.state.cleared = stage; r.state.bought = 9
	for id in ["aragorn","legolas","gimli","mt_spear","mt_swordshield","gondor_archer","rohan_rider","mt_spear"]:
		if g.roster.has(id): r.enlist(id)
	r.journey.generate(); r.state.road.col = 6; r.state.road.lane = 0; r.state.road.foiled = true
	r.refresh(); r.camp(); r.auto_pick()
	r.start(); r.fight()

func render(label):
	for i in 6:
		g.clock += .13
		g.queue_redraw()
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/"+label+".png")

func go():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	r = g.run
	r.file = "user://test-ward.json"
	g.suspend.on = false
	seed(11)
	var L = r.lords
	var types = {}
	var moves = 0
	var choices = 0
	var proof = OS.get_cmdline_user_args().size()>0
	var shown = false
	for id in AT:
		field(id)
		for k in L.book().moves+L.book().get("later",[]):
			if k in types:continue
			types[k] = true
			L.plan().kind = ""
			# Exercise the actual attack shapes. Choose the correct phase.
			r.rage = 0 if k in L.book().moves else int(L.book().get("from",1))
			L.plan().turn = L.moves().find(k)
			L.threaten(L.men())
			assert(L.kind()==k)
			g.phase = "ready"
			g.auto = false
			g.cutin = {}
			r.curtain = -5
			for u in L.men():
				g.current = u
				u.auto = false
				g.ap = 6
				g.clear_selection()
				g.rebuild()
				var was = u.cell
				var n = L.risk()
				var best = L.shelter(u)
				assert(u.cell==was and n==L.risk() and not g.route)
				if best!=g.ZERO:
					assert(best in g.paths and L.risk(u,best)<n and best not in g.land.fires)
					choices += 1
					if proof and not shown and k=="강하":
						await render("danger")
						assert(g.hud.ward_key.size.x>0)
						g.tap(g.hud.ward_key.get_center())
						assert(g.route==g.paths[best] and g.focus==best and g.ap==6 and u.cell==was)
						await render("shelter")
						shown = true
				for c in g.paths:
					var expected = L.risk(u,c)
					u.cell = c
					assert(L.risk()==expected,k)
					u.cell = was
					moves+=1
				g.clear_selection()
	# A miss remains punishable even if anger starts a new telegraph
	# immediately or the rider changes mounts.
	field("witchking_fellbeast")
	r.rage = 1
	var king = r.boss
	var first = int(king.d)
	L.plan().kind = "강하"
	L.plan().cells = [[8,5]]
	L.round()
	assert(king.open and king.gap==3 and king.d==first-3 and L.kind())
	L.become(king,"witchking_foot_mace")
	var foot = int(g.roster["witchking_foot_mace"].d)
	assert(king.open and king.d==foot-3)
	for i in 3:
		L.plan().kind = "조롱"
		g.spirit[0] = 3
		L.round()
		assert(king.open and king.d==foot-3)
	L.plan().kind = ""
	L.round()
	assert(not king.open and king.d==foot)
	assert(not proof or shown)
	assert(types.size()>=15 and moves>1000 and choices>=8)
	print("PASS ward preview ",types.size()," attacks, ",moves," destinations, ",choices," countermoves")
	g.free()
	quit()
