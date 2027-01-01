extends SceneTree
# The host against us: worth, captains, order of the levels, missions that cannot be won by running.
func _init():
	call_deferred("go")

func go():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	var r = g.run
	var J = r.journey
	r.file = "user://check-host.json"
	r.fresh()
	r.refresh()
	r.state.draft = false
	r.state.sound = false
	r.state.goal = r.full_length()
	for id in ["glorfindel_mounted","warrior_minas_tirith","gondor_archer","warrior_minas_tirith","gondor_archer","warrior_minas_tirith"]:r.enlist(id)
	var mean = {}
	for level in r.LEVELS:
		r.state.difficulty = level
		var sum = 0.0
		for stage in 70:
			r.state.cleared = stage
			J.generate()
			r.state.road.col = 1 if stage%5 else 0
			r.refresh()
			if J.at_stop():continue
			var ids = r.job.ids
			assert(ids.size()>=4 and ids.size()<=36 and ids.all(func(id):return g.roster.has(id) and g.roster[id].side=="evil" or r.job.boss))
			assert(J.job().ids==ids) # the same road shows the same host
			# great lords keep to their own battles, and the first fights have small captains
			assert(ids.all(func(id):return id==r.job.boss or r.job.boss and r.job.get("bossAll") and id in r.job.bossAll or id not in J.LORDS and (stage>=5 or r.job.boss or not g.roster[id].hero or J.cost(id)<=55)))
			var e = J.worth(ids)
			sum += e
			if level!="easy":
				assert(ids.any(func(id):return g.roster[id].hero) or r.job.boss,"%s %d %s %s %s"%[level,stage,r.job.get("folk"),J.target(r.threat(stage)),ids])
				assert(r.threat(stage)<8 or e>200,"%s %d %d"%[level,stage,e])
		mean[level] = sum/70
	assert(mean.easy<mean.normal and mean.normal<mean.hard and mean.hard<mean.despair)
	# more room, more of them; less than in proportion
	r.state.difficulty = "normal"
	r.state.cleared = 10
	var few = J.target(10)
	r.state.bought += 8
	var many = J.target(10)
	assert(many>few and many/few<float(r.limit_points())/(r.limit_points()-400))
	r.state.bought -= 8
	# captains with a price on their heads stand in the rear, more than one blow from death
	for n in r.state.road.cols[1]:n.mission = "commander"
	r.state.cleared = 11
	J.generate()
	r.state.road.col = 1
	for n in r.state.road.cols[1]:n.mission = "commander"
	r.refresh()
	r.start()
	var heads = g.units.filter(func(u):return u.leader and u.evil)
	assert(heads.size() in [1,2,3] and heads.all(func(u):return u.cell.x>=14 and u.w>=3 and u.m>=1))
	assert(g.units.all(func(u):return g.occupant(u.cell)==u))
	# half the band has to get through
	r.job.mission = "breakthrough"
	var men = r.alive(false)
	for i in men.size():men[i].cell = Vector2i(16,i) if i<2 else Vector2i(1,i)
	for u in g.units:
		if u.evil and u.cell.x==16:u.cell = Vector2i(12,10)
	r.check()
	assert(not g.outcome)
	men[2].cell = Vector2i(16,2)
	r.check()
	assert(g.outcome=="승리")
	# the great powers stand taller than any troll, and nobody's head is under the turn strip when a chapter ends
	var tall = func(id):return g.HEIGHTS[g.SHOWCASE.find(id)]*g.GIANT.scale_for(g,g.SHOWCASE.find(id))
	for id in ["cave_troll","war_troll","mountain_troll","olog_hai"]:
		assert(tall.call("morgoth")>1.3*tall.call(id) and tall.call("melkor")>1.25*tall.call(id) and tall.call("gothmog_balrog")>tall.call(id))
	assert(tall.call("sauron")>1.8*tall.call("mt_spear") and tall.call("ungoliant")>1.3*tall.call("shelob"))
	r.state.difficulty = "normal"
	for stage in range(4,70,5):
		r.active = false
		r.state.cleared = stage
		J.generate()
		r.state.road.col = 6
		r.state.road.lane = 0
		r.refresh()
		r.start()
		for u in g.units:
			assert(not u.evil or g.pos(u.cell).y-tall.call(u.id)>=60 and g.occupant(u.cell)==u)
	print("PASS hosts: worth %d / %d / %d / %d by level, captains, missions"%[mean.easy,mean.normal,mean.hard,mean.despair])
	quit()
