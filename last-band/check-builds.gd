extends SceneTree
# Soldiers differ in build: the numbers, the drawn size, and it stays with the man.
func _init():
	call_deferred("go")

func go():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	var r = g.run
	r.file = "user://check-builds.json"
	r.fresh()
	r.state.sound = false
	r.state.draft = false
	var C = r.company
	var count = {}
	assert(C.BUILDS.values().reduce(func(a,b):return a+b[4],0)==100)
	for n in 4000:
		var b = C.build_of("warrior_minas_tirith",randi())
		count[b] = count.get(b,0)+1
	for b in C.BUILDS:assert(absf(count[b]/40.0-C.BUILDS[b][4])<4)
	assert(C.build_of("aragorn",5)=="" and C.build_of("cave_troll",60)=="")
	r.enlist("aragorn")
	for b in C.BUILDS:
		r.enlist("warrior_minas_tirith")
		r.state.army[-1].build = b
		r.state.army[-1].quirk = ""
		r.state.army[-1].field = true
	r.refresh()
	r.camp()
	r.start()
	r.fight()
	var men = g.units.filter(func(u):return not u.evil and u.id=="warrior_minas_tirith")
	assert(men.size()==5)
	var by = {}
	for u in men:by[u.build] = u
	assert(by.burly.s==by[""].s+1 and by.slight.budget==by[""].budget+1 and by.tall.courage==by[""].courage+1)
	assert(by.solid.d==by[""].d+1 and by.solid.budget==by[""].budget-1)
	assert(g.height(by.burly)>g.height(by[""]) and g.height(by.slight)<g.height(by[""]))
	assert(g.units.all(func(u):return u.size>.92 and u.size<1.085))
	assert(g.units.all(func(u):return not u.hero or u.size==1.0))
	# kept in the save, and an older band gets its builds once
	r.save()
	var kept = JSON.parse_string(FileAccess.get_file_as_string(r.file))
	assert(kept.army[2].build=="burly")
	for m in r.state.army:m.erase("build")
	r.refresh()
	assert(r.state.army.all(func(m):return m.has("build")) and r.state.army[0].build=="")
	# the same field shows the same men
	var seen = []
	for n in 2:
		r.skirmish(1,2,3)
		seen.append(g.units.map(func(u):return [u.id,u.build,u.size]))
	assert(seen[0]==seen[1] and seen[0].any(func(e):return e[1]!=""))
	print("PASS builds: numbers, drawn size, kept, the same on both looks")
	quit()
