extends SceneTree
# A battle left in the middle goes on from the same turn in a new session.
func _initialize(): call_deferred("go")

func open():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.run.file = "user://qa-suspend.json"
	g.suspend.file = "user://qa-battle.dat"
	g.reset()
	g.run.screen = "title"
	g.suspend.on = true
	return g

func picture(g):
	var rows = []
	for u in g.units:
		var keys = u.keys().filter(func(k):return not (k in ["seen","trail","push","member","recoil","landing_cue"] or u[k] is float))
		# Mixed StringName and String keys need a stable lexical comparison.
		keys.sort_custom(func(a,b):return str(a)<str(b))
		rows.append(keys.map(func(k):return [k,g.suspend.seal(u[k])]))
	return var_to_str([g.index,g.cycle,g.ap,g.spirit,g.lead,rows,g.land.fires,g.land.woods,g.run.pending,g.run.job.get("waiting_chiefs",0),g.run.progress,g.run.cart,g.run.marked,g.run.strength,g.run.siege.works,g.run.siege.gate,g.run.siege.keep])

func finish(g):
	g.auto = true
	for i in 9000:
		g._process(2.0)
		if g.outcome or g.run.screen=="deploy":
			break
	return [g.outcome,g.cycle,g.units.filter(func(u):return u.hp>0).map(func(u):return [u.serial,u.hp])]

func check_king(g):
	var page={battle={units=[]}}
	for id in g.run.RIDES:
		assert(g.roster[id].courage==8)
		page.battle.units.append({id=id,courage=2 if id=="witchking_fellbeast" else 6})
	page.battle.units.append({id="orc_sword",courage=3})
	g.suspend.restore_courage(page)
	g.suspend.restore_courage(page)
	for u in page.battle.units:
		assert(u.courage==(3 if u.id=="orc_sword" else 7))

func go():
	var done = 0
	var same = 0
	for plan in ["saga","saga2","faction","stage","stage2","wings","escort","ambush","defense","fort"]:
		var g = open()
		if plan=="saga":check_king(g)
		var r = g.run
		r.fresh()
		seed(hash("defense" if plan=="ambush" else plan))
		r.state.sound = false
		if plan in ["stage","stage2","wings","escort","ambush","defense"]:
			r.state.draft = false
			r.state.cleared = 12 if plan=="stage" else 23
			if plan in ["escort","defense"]:r.state.cleared = 6
			if plan=="wings":r.state.cleared = 19
			for id in ["aragorn","legolas","rohan_spear","rohan_swordshield","gondor_archer"]:
				r.enlist(id)
			r.refresh()
			r.journey.generate()
			r.camp()
			if plan in ["escort","defense"]:
				r.state.road.col = 1
				r.state.road.pick = 0
				var here = r.state.road.cols[1][0]
				here.kind = "battle"
				here.mission = plan
				r.refresh()
				r.camp()
			r.start()
		elif plan=="fort":
			r.hold_fort(0)
		elif plan=="faction":
			r.skirmish(0,2)
		else:
			r.skirmish(0,2,107 if plan=="saga" else 103)
		r.fight()
		if plan in ["escort","defense"]:assert(r.job.mission==plan)
		g.auto = true
		if plan=="wings":assert(r.job.waiting_chiefs==2)
		for i in 0 if plan=="wings" else 40:
			g._process(2.0)
		for i in 400:
			if g.outcome or g.phase=="ready" and not g.current.evil:
				break
			g._process(2.0)
		if g.outcome or r.screen:
			print("skip ",plan)
			continue
		g.auto = false
		g.clock += 5
		g.suspend.keep()
		r.save()
		DirAccess.copy_absolute(ProjectSettings.globalize_path("user://qa-battle.dat"),ProjectSettings.globalize_path("user://qa-copy.dat"))
		DirAccess.copy_absolute(ProjectSettings.globalize_path("user://qa-suspend.json"),ProjectSettings.globalize_path("user://qa-suspend2.json"))
		var before = picture(g)
		var omen_state = g.omens.dice.state
		var end = finish(g)
		# The page is closed and opened again.
		DirAccess.copy_absolute(ProjectSettings.globalize_path("user://qa-copy.dat"),ProjectSettings.globalize_path("user://qa-battle.dat"))
		var h = open()
		h.suspend.on = false
		DirAccess.copy_absolute(ProjectSettings.globalize_path("user://qa-suspend2.json"),ProjectSettings.globalize_path("user://qa-suspend.json"))
		h.run.state = {}
		h.run.setup(h)
		h.run.state.sound = false
		# The first game has already ended and cleared its page, so it is written again from its own copy.
		assert(FileAccess.file_exists("user://qa-copy.dat"))
		assert(h.suspend.waiting() and h.suspend.title())
		# A page saved before contact offsets and landing cues existed.
		for u in h.suspend.kept.battle.units:
			u.erase("recoil")
			u.erase("landing_cue")
		assert(h.suspend.sound(h.suspend.kept))
		if plan=="fort":h.suspend.kept.erase("omen_state")
		h.run.cart_departed = h.clock
		h.suspend.resume()
		assert(h.cart_travel()==1)
		if plan!="fort":assert(omen_state==h.omens.dice.state)
		assert(h.units.all(func(u):return not u.landing_cue and u.recoil==Vector2.ZERO))
		var after = picture(h)
		if after!=before:
			var a = before.split("\n")
			var b = after.split("\n")
			for i in mini(a.size(),b.size()):
				if a[i]!=b[i]:
					print(plan," line ",i,": ",a[i].left(160)," | ",b[i].left(160))
					break
		assert(after==before)
		# Both paths must reseed on the same future autosaves.
		h.suspend.on = true
		var again = finish(h)
		assert(again[0]!="" or h.run.screen=="deploy")
		same += int(again==end)
		done += 1
		g.free()
		h.free()
	assert(done==10 and same==done)
	print("PASS ",done," battles kept and continued from the same turn, ",same," to the very same end")
	quit()
