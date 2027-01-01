extends SceneTree

func _initialize():call_deferred("verify")

func verify():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.suspend.on=false
	var r=g.run
	r.file="user://ring-road-check.json"
	seed(9217)
	r.fresh(true)
	r.refresh()
	assert(r.front.last()==40)
	assert(r.front.further()[0]==60)
	r.state.goal=90
	r.state.sound=false
	r.state.draft=false
	var bosses=["nazgul_sword","balrog","lurtz","saruman","war_troll","witchking_fellbeast","shelob","mouth_of_sauron","goblin_king","azog","smaug","sauron","glaurung","carcharoth","ungoliant","gothmog_balrog","ancalagon","morgoth"]
	for level in r.LEVELS:
		r.state.difficulty=level
		for stage in 90:
			r.state.cleared=stage
			r.journey.generate()
			var job=r.journey.job()
			assert(job.n==stage+1)
			assert(job.ids.all(func(id):return id in g.roster))
			if stage<40:assert(job.story and job.map in r.GROUNDS)
			if stage==14:assert(job.ids.all(func(id):return id=="lurtz" or id in r.hosts.PACKS.scouts))
			assert(r.threat(stage)>=40 or "werewolf" not in job.ids)
			assert(job.boss=="shelob" or "shelob" not in job.ids)
			if stage%5==4:
				assert(job.boss==bosses[stage/5])
				assert(job.boss in job.ids)
				assert(job.mission=="commander")
			if stage==4:
				assert(job.ids==r.RING.NINE and job.ids.size()==9)
				assert(job.ids.all(func(id):return id in ["nazgul_sword","nazgul_sword_2","nazgul_mace"]))
				for id in job.ids:
					assert(not "mounted" in g.roster[id].traits and not "flying" in g.roster[id].traits)
	print("PASS 360 generated stages and 18 act lords")
	for stage in [4,9,14,34,54,89]:
		r.fresh(true)
		r.state.difficulty="normal"
		r.state.sound=false
		r.state.goal=90
		r.state.draft=false
		r.state.gold=99999
		r.state.cleared=stage
		r.state.bought=9
		r.refresh()
		for id in ["aragorn","legolas","gimli","mt_spear","mt_swordshield","gondor_archer","rohan_rider","mt_spear"]:
			if id in g.roster:r.enlist(id)
		r.camp()
		r.auto_pick()
		r.start()
		assert(r.boss and r.boss.id==bosses[stage/5])
		if stage==4:
			assert(r.alive(true).all(func(u):return u.cell.x>8))
			var west=r.arrivals()
			assert(west.size()==3 and west.all(func(c):return c.x==0))
			var friend=r.alive(false)[0]
			var old_cell=friend.cell
			friend.cell=west[0]
			assert(r.arrivals().size()==3 and friend.cell not in r.arrivals())
			friend.cell=old_cell
			var queue=r.pending
			r.pending=queue.slice(3)
			var north=r.arrivals()
			assert(north.size()==3 and north.all(func(c):return c.y==0))
			r.pending=queue
			assert(r.pending.size()==6 and r.job.waiting_chiefs==6)
			assert(r.alive(true).map(func(u):return u.id)+r.pending==r.RING.NINE)
			assert(r.alive(true).all(func(u):return u.leader))
			assert(r.alive(true).filter(func(u):return u.w==1).size()==2)
		assert(g.warband_score()!="")
		r.fight()
		g.auto=true
		for i in 2500:
			g._process(.65)
			if g.outcome:break
		if stage==4 and g.outcome=="승리":
			assert(r.pending.is_empty() and r.job.waiting_chiefs==0)
		print("Stage ",stage+1," ",r.job.boss," ",g.outcome," left ",r.pending.size())
		assert(g.outcome)
	r.fresh(false)
	r.state.goal=70
	r.refresh()
	assert(r.stage_at(4).boss=="war_troll" and r.stage_at(9).boss=="saruman" and r.stage_at(34).boss=="smaug")
	print("PASS extended combat and legacy path")
	quit()
