extends SceneTree
# Every stop has its picture, and what every event promises fits its place on the scroll.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	var r = g.run; r.file = "user://vistas.json"; r.state = {}; r.fresh(); r.refresh()
	for id in ["aragorn","legolas","gimli","rohan_rider"]: r.enlist(id)
	var M = g.hud.menu; M.h = g.hud; M.g = g; M.r = r
	var road = M.road; road.tie(M)
	var V = road.vistas; var h = g.hud; var T = r.stories
	assert(V.EVENTS.size()==r.journey.TALES.LIST.size())
	assert(V.TALES.keys().size()==T.LIST.size() and T.LIST.keys().all(func(k):return k in V.TALES))
	var used = {field=1}
	var stops = [{kind="rest"},{kind="trade"}]
	for i in V.EVENTS.size(): stops.append({kind="event",event=i,done=[]})
	for id in T.LIST:
		for k in T.LIST[id].parts.size(): stops.append({kind="event",tale=[id,k],done=[]})
	var tight = []
	for st in stops:
		var name = V.of(st); used[name] = 1
		assert(ResourceLoader.exists("res://vistas/%s.png"%name),str(name))
		if st.kind!="event": continue
		var view = T.scene(st)
		if road.lines(view[1],20,692).size()>2: tight.append(["story",view[0]])
		assert(view[2].size()<=4)
		for act in view[2]:
			var left = 102 if act.has("n") else 22
			var wide = 720-190-left
			if h.span(act.a,24)>wide: tight.append(["name",act.a])
			var x = 0.0; var rows = 1
			for row in T.rows(act):
				var long = h.span(row[0],20)
				if x>0 and x+long>wide: x = 0.0; rows += 1
				if long>wide: tight.append(["row",row[0],long,wide])
				x += long+26
			if rows>(3 if view[2].size()<4 else 1): tight.append(["rows",act.a,rows])
	assert(used.size()==10,str(used))
	print("tight ",tight)
	assert(tight.is_empty())
	# every act opens on its own land, once
	assert(V.ACTS.size()==14 and road.YEARS.size()==14)
	for a in V.ACTS: assert(ResourceLoader.exists("res://vistas/%s.png"%a[0]))
	for id in ["dawn","field"]: assert(ResourceLoader.exists("res://vistas/%s.png"%id))
	r.state.draft = false; r.journey.generate(); r.refresh(); r.state.stop = {}; r.state.loot = []
	assert(int(r.state.get("opened",-1))!=0 and int(r.state.road.col)==0)
	road.handle("opened",null); assert(int(r.state.opened)==0)
	assert("opened" in FileAccess.get_file_as_string(r.file)) # kept
	r.fresh(); assert(int(r.state.get("opened",-1))==-1) # and shown again on a new road
	var sheet = V.FIRES.get_image(); if sheet.is_compressed(): sheet.decompress()
	for f in 4: # flames, whatever else the sheet holds
		var hot = 0
		for x in 80:
			for y in 88:
				var q = sheet.get_pixel(f*80+x,sheet.get_height()-88+y); hot += int(q.a>.5 and q.r>.75 and q.g>.25 and q.b<.35)
		assert(hot>150,str(hot))
	print("PASS vistas: %d stops, %d places"%[stops.size(),used.size()])
	quit()
