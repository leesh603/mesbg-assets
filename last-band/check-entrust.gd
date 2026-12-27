extends SceneTree
# Fighters left to the machine play by themselves, the others wait for the player.
func _init():
	call_deferred("go")

func go():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	# Keep a reproducible fight long enough for both control modes and the card checks.
	seed(26)
	var r = g.run
	r.file = "user://check-entrust.json"
	r.fresh()
	r.refresh()
	r.state.sound = false
	r.state.draft = false
	r.state.bought = 6
	for id in ["aragorn","warrior_minas_tirith","gondor_archer","boromir"]:r.enlist(id)
	for m in r.state.army:m.field = true
	for n in r.state.road.cols[int(r.state.road.col)]:n.mission = "annihilation"
	r.refresh()
	r.camp()
	# from the page of one fighter and from the list in the settings
	var menu = g.hud.menu
	menu.r = r
	menu.g = g
	menu.h = g.hud
	menu.s = r.state
	menu.index = 1
	r.screen = "member"
	menu.handle("entrust",1)
	assert(r.state.army[1].auto)
	menu.auto_from = "camp"
	r.screen = "auto"
	menu.handle("auto_page",1)
	menu.handle("entrust",3)
	assert(r.state.army[3].auto)
	menu.handle("all_direct",null)
	assert(not r.state.army.any(func(m):return m.get("auto",false)))
	menu.handle("entrust",1)
	menu.handle("entrust",0)
	r.save()
	assert(JSON.parse_string(FileAccess.get_file_as_string(r.file)).army[1].auto)
	r.camp()
	r.start()
	r.fight()
	var alone = 0
	var waited = 0
	for step in 4000:
		var u = g.current
		var spot = [u.cell,g.ap]
		if not u.evil and u.get("auto",false):
			assert(not g.playable() and not g.hud.playable())
			for k in 60:
				g._process(.1)
				if g.current!=u or g.outcome:break
			if g.current!=u or [u.cell,g.ap]!=spot:alone += 1
		elif g.playable():
			for k in 20:g._process(.1) # nothing happens until the player says so
			assert(g.current==u and [u.cell,g.ap]==spot)
			waited += 1
			g.next_turn()
		elif g.phase in ["might","dare","shield"]:
			assert(not g.hands_off(g.ask.u))
			g.elapsed = 9
			g.answer(false)
		else:
			g._process(.1)
		if g.outcome or (alone>2 and waited>5):break
	assert(alone>2 and waited>5 and not g.outcome)
	# the chip on the card hands the fighter over and takes him back
	while not g.playable() and not g.outcome:
		if g.phase in ["might","dare","shield"]:
			g.elapsed = 9
			g.answer(false)
		g._process(.1)
	assert(g.playable() and not g.outcome)
	var u = g.current
	g.inspect = null
	assert(g.hud.press(g.hud.auto_chip().get_center()) and u.auto and u.member.auto and not g.playable())
	assert(g.hud.press(g.hud.auto_chip().get_center()) and not u.auto and g.playable())
	print("PASS single fighters on their own: %d turns alone, %d waited, saved, chip and list"%[alone,waited])
	quit()
