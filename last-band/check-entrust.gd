extends SceneTree
# A fighter left to the machine plays that one turn by himself, the others wait for the player.
func _init():
	call_deferred("go")

func go():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	# Keep a reproducible fight long enough for both control modes and the card checks.
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 26)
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
	r.state.army[1].auto = true # an older save with a lasting switch
	r.state.army[1].kills = 7
	r.camp()
	r.start()
	r.fight()
	assert(not r.state.army[1].has("auto") and not g.units.any(func(u):return u.get("auto",false)))
	for u in g.units: # nobody falls before both ways have been tried
		u.w = 20
		u.hp = 20
	var turns = 0
	var queued = 0
	var ordered = {}
	for step in 6000:
		if g.outcome or (turns>=4 and queued>=3):break
		var u = g.current
		if g.phase in ["might","dare","shield"] and not g.hands_off(g.ask.u):
			g.elapsed = 9
			g.answer(false)
		elif not g.playable():
			g._process(.1)
		else:
			# a hand-played turn stays with the player
			var spot = [u.cell,g.ap]
			for k in 12:g._process(.1)
			assert(is_same(g.current,u) and [u.cell,g.ap]==spot)
			# somebody else is told to act by himself when his turn comes; it does not touch this one
			var other = g.units.filter(func(v):return not v.evil and v.hp>0 and not is_same(v,u))
			if other and turns>queued:
				g.inspect = other[0]
				assert(g.hud.press(g.hud.auto_chip().get_center()) and other[0].auto and g.playable() and not g.hands_off(other[0]))
				g.inspect = null
				for k in 400:
					if g.outcome or other[0].hp<=0 or is_same(g.current,other[0]) and g.phase=="ready":break
					if g.playable():g.next_turn()
					elif g.phase in ["might","dare","shield"] and not g.hands_off(g.ask.u):
						g.elapsed = 9
						g.answer(false)
					else:g._process(.1)
				if g.outcome or other[0].hp<=0:continue
				assert(not g.playable())
				u = other[0]
				queued += 1
			else:
				g.inspect = null
				assert(g.hud.press(g.hud.auto_chip().get_center()) and u.auto and not g.playable())
				assert(g.hud.press(g.hud.auto_chip().get_center()) and not u.auto and g.playable()) # taken back
				g.entrust(u)
				turns += 1
			for k in 400:
				if g.outcome or not is_same(g.current,u):break
				g._process(.1)
			assert(g.outcome or not is_same(g.current,u))
			assert(g.outcome or not u.auto) # for that one turn only
	assert(turns>=4 and queued>=3)
	# what he has slain: this battle on top of the earlier ones, counted once after it is over
	var man = g.units.filter(func(v):return v.get("member") is Dictionary and is_same(v.member,r.state.army[1]))[0]
	man.kills = 2
	assert(g.slain(man)==9)
	r.chronicle.battle(false)
	assert(r.state.army[1].kills==9 and g.slain(man)==9)
	print("PASS one turn on their own: %d at once, %d waiting for their turn, back to the player, kills"%[turns,queued])
	quit()
