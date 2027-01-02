extends SceneTree
# Every stop between Bree and the Black Gate: its scene is told a round ahead, comes, and leaves a sound battle behind.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.suspend.on = false
	var r = g.run
	r.file = "user://qa-scenes.json"
	r.fresh(true)
	r.refresh()
	r.state.draft = false
	r.state.sound = false
	r.state.goal = 90
	for id in ["aragorn","legolas","gimli","mt_spear","mt_swordshield","gondor_archer","rohan_rider","mt_spear","gondor_archer"]: r.enlist(id)
	var S = r.scenes
	assert(S.LIST.size()==40)
	for e in S.LIST:
		assert(e.land==[] or r.realms.KINDS.has(e.land[1]),str(e.land))
		for b in e.get("beats",[]):
			assert(S.TEXT.has(b[1]) and S.SOUND.has(b[1]) and g.foley.TAKES.has(S.SOUND[b[1]]),str(b))
			if b[1] in ["help","dawn","foe","charge"]: assert(b[3].all(func(id):return g.roster.has(id)),str(b))
			assert(g.hud.span(S.words(b),19)<=430,"%s %d"%[S.words(b),g.hud.span(S.words(b),19)])
	var kinds = {}
	var told = 0
	for stage in 40:
		for go in 2:
			seed(stage*7+go)
			r.active = false
			r.state.cleared = stage
			r.state.raid = {}
			r.journey.generate()
			r.state.road.col = r.journey.BATTLES[stage%5]
			r.state.road.lane = 0
			if stage%5!=4:
				for m in r.state.road.cols[int(r.state.road.col)]: m.mission = ["annihilation","survive"][go]
			r.refresh()
			r.camp(); r.auto_pick(); r.start(); r.fight()
			assert(r.job.scene==stage)
			var beats = S.beats()
			assert(beats==[] or r.job.has("scene_at"))
			for round_ in 8:
				var n = int(S.page().get("n",0))
				var was = S.due()
				var marks = S.cells()
				if was:
					told += 1
					assert(S.title()!="" and S.text()!="")
					kinds[S.next()[1]] = true
					assert(S.next()[1] not in ["foe","wave","charge","blast","grasp","swoop"] or marks or not r.alive(false) or not r.alive(true),S.next()[1])
				g.cycle += 1
				S.turn()
				if was: assert(int(S.page().n)==n+1)
				if S.playing():
					S.air(); S.ground()
				for c in g.units.filter(func(u):return u.hp>0).map(func(u):return u.cell):
					assert(c in g.cells and g.units.filter(func(u):return u.hp>0 and u.cell==c).size()==1,"%d %s"%[stage,c])
				g.clock += 3
				if r.alive(true).is_empty() or r.alive(false).is_empty(): break
	assert(kinds.size()==S.TEXT.size(),str(S.TEXT.keys().filter(func(k):return not kinds.has(k))))
	# a raid on the way has no scene of the place, and a kept battle still knows what was told
	r.state.raid = {id="wargs",seed=int(r.state.road.seed),col=int(r.state.road.col),state="fight"}
	assert(S.of(r.raids.job())=={})
	# the first steps of the road with the last raid already used up
	r.state.raid = {}
	r.state.cleared = 2
	for id in r.raids.LIST:
		r.state.raid_was = id
		assert(r.raids.draw()!="")
	print("PASS scenes: 40 stops, %d kinds, %d told ahead"%[kinds.size(),told])
	quit()
