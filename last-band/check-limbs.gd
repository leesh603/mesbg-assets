extends SceneTree
# Weight in the motion: walks begin and end on the same tile at the same time, and no pose bends out of shape.
func _initialize():
	call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	var L = g.LIMBS
	for cells in [1,2,4,8]:
		var last = 0.0
		assert(is_zero_approx(L.stride(0.0,float(cells))) and is_equal_approx(L.stride(float(cells),float(cells)),float(cells)))
		for i in 101:
			var at = L.stride(cells*i/100.0,float(cells))
			assert(at>=last-.0001 and at<=cells+.0001)
			last = at
	g.run.file = "user://limbs.json"
	g.run.fresh(); g.run.refresh(); g.run.state.sound = false
	var n = 0
	for id in ["aragorn","gimli","legolas","rohan_rider","cave_troll","mt_spear","smaug","watcher"]:
		if not g.roster.has(id): continue
		g.units.clear()
		var a = g.make_unit(id,Vector2i(5,5))
		var b = g.make_unit("orc_sword",Vector2i(6,5))
		b.evil = not a.evil
		b.push = Vector2(1,0)
		g.current = a
		g.target = b
		for far in [false,true]:
			for i in 60:
				var form = L.flex(g,a,1,{kind="blow",t=i*.03,far=far})
				assert(absf(form[0])<.3 and form[1]>.85 and form[1]<1.15 and absf(form[2])<.12,"%s %s"%[id,form])
				n += 1
		for hard in [false,true]:
			for i in 40:
				var form = L.flex(g,b,-1,{kind="struck",t=i*.03,hard=hard})
				assert(absf(form[0])<.42 and form[1]>.8 and form[1]<1.1,str(form))
				n += 1
		for i in 40:
			g.clock += .1
			assert(absf(L.flex(g,b,-1,{kind="rest"})[0])<.13)
	print("PASS limbs: strides begin and end in step, %d poses stay in shape"%n)
	quit()
