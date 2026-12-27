extends SceneTree
# Automatic muster: within the limits, never weaker, keeps the captain, can be taken back.
func _init():
	call_deferred("go")

func go():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	var r = g.run
	r.file = "user://check-muster.json"
	var ids = r.g.roster.keys().filter(func(id):return r.g.roster[id].side!="evil" and r.g.roster[id].points>0)
	var slow = 0
	var filled = 0
	var changed = 0
	for n in 40:
		seed(n)
		r.fresh()
		r.state.draft = false
		r.refresh()
		r.state.sound = false
		r.state.bought = n%7
		for k in 3+n%26:
			r.enlist(ids[randi()%ids.size()])
			r.state.army.back().hurt = randf()<.25
			r.state.army.back().drill = randi()%3
		var before = r.state.army.filter(func(m):return m.field)
		var order = r.state.army.duplicate()
		var lead = before[0]
		var old = r.band_worth(before)
		var t = Time.get_ticks_msec()
		r.auto_pick()
		slow = maxi(slow,Time.get_ticks_msec()-t)
		var now = r.state.army.filter(func(m):return m.field)
		assert(r.points()<=r.limit_points() and now.size()<=r.MAX_ARMY and now)
		assert(r.state.army.size()==order.size() and order.all(func(m):return m in r.state.army))
		if not lead.hurt:assert(now[0]==lead)
		else:assert(not now[0].hurt or r.state.army.all(func(m):return m.hurt))
		if not lead.hurt:assert(r.band_worth(now)>=old-.02)
		# nobody whole is left behind while there is room for him, unless the line has archers or banners enough
		if now.size()<r.MAX_ARMY:
			for m in r.state.army:
				if not m.field and r.points()+r.depot.points(m)<=r.limit_points():
					assert(r.band_worth(now+[m])<=r.band_worth(now)+.02)
		filled += int(r.points()>=r.limit_points()*.9 or now.size()==r.MAX_ARMY or now.size()==r.state.army.size())
		if r.can_undo_pick():
			changed += 1
			r.auto_pick()
			assert(r.state.army==order and r.state.army.filter(func(m):return m.field)==before)
			assert(not r.can_undo_pick())
			r.auto_pick()
			r.alert = ""
		r.camp()
		r.start()
		assert(r.allies.size()==r.field_count())
	# many recruits of one kind
	r.state.army.clear()
	r.state.bought = 0
	for n in 24:r.enlist("ranger_north")
	r.enlist("aragorn")
	r.picked = {}
	r.auto_pick()
	assert(r.points()<=r.limit_points() and r.field_count()<=r.MAX_ARMY and r.state.army.size()==25)
	assert(changed>15)
	print("PASS automatic muster: 40 bands, %d changed and taken back, %d filled, slowest %d ms"%[changed,filled,slow])
	quit()
