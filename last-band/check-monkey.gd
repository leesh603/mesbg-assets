extends SceneTree
# Presses whatever can be pressed, for a long while: menus, stops, shops, deployment, orders, every mode.
# Run with a seed and a number of taps: -- 7 4000. Any script error in the log is a fault.
func _initialize(): call_deferred("go")
var trail = []
func go():
	var a = OS.get_cmdline_user_args()
	var from = int(a[0]) if a else 1
	var taps = int(a[1]) if a.size()>1 else 1500
	root.size = Vector2i(1600,720)
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	var r = g.run; r.file = "user://monkey%d.json"%from
	g.suspend.on = true; g.suspend.file = "user://monkey%d.dat"%from; g.suspend.clear()
	seed(from)
	r.fresh(); r.state.sound = false; r.state.goal = [20,40,70][from%3]; r.refresh(); r.camp(); r.screen = "title"
	var deep = a.size()>2 # begins somewhere along the road and stays on it
	if deep:
		r.state.draft = false; r.state.goal = 70; r.state.cleared = [2,8,13,19,24,33,38,44,52,59,66][from%11]; r.state.gold = 2500; r.state.bought = 6+from%9; r.state.difficulty = r.LEVELS[from%4]
		var pool = g.roster.keys().filter(func(id):return g.roster[id].side=="good" and g.roster[id].points<90)
		while r.state.army.size()<13:
			var id = pool.pick_random()
			if not r.owns(id): r.enlist(id)
		for k in 9: r.state.relics.append(r.hoard.RELICS.keys().filter(func(x):return x not in r.state.relics).pick_random())
		r.journey.generate(); r.refresh(); r.camp()
	var places = {}
	var stuck = 0
	var was = ""
	for i in taps:
		g._process(.12)
		g.hud.queue_redraw()
		await process_frame
		var h = g.hud
		var key = "%s/%s"%[r.screen if r.screen else ("end" if g.outcome else "fight"),r.trial]
		places[key] = places.get(key,0)+1
		var p = Vector2(randf_range(h.L,h.R),randf_range(h.T,h.B))
		if r.screen or g.outcome:
			var list = h.menu.buttons
			if list and randf()<.93:
				var b = list.pick_random()
				# A run is seldom thrown away, a battle seldom left.
				if b[1] in ["reset","withdraw","title","new","reroll","reroll_units"] and (deep or randf()<.85):
					continue
				trail.append([r.screen,b[1],str(b[2]).left(40)])
				p = b[0].get_center()
			elif g.outcome:
				trail.append(["end",p])
		else:
			if deep and not g.auto and randf()<.1: g.auto = true
			if g.auto and randf()<.96:
				for k in (25 if deep else 6): g._process(.4)
				if randf()<.7: continue
			if randf()<.5:
				var u = g.units.pick_random()
				p = g.field.camera*(g.pos(u.cell if randf()<.5 else g.cells.pick_random()))
			elif randf()<.6: # the command bar and the buttons at the top
				p = Vector2(randf_range(h.L,h.R),randf_range(h.B-100,h.B-8) if randf()<.8 else h.T+34)
			trail.append(["fight",g.phase,p.round()])
		trail = trail.slice(-14)
		if h.covers(p) or r.screen or g.outcome or randf()<.8:
			h.touch = p
			g.tap(p)
			h.touch = null
		if randf()<.01: g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		if randf()<.02 and not r.screen: h.sheet = g.units.pick_random(); h.back = ""; r.screen = "sheet"
		if i%400==399: # the page is closed and opened again
			r.save()
			if r.screen=="title" and g.suspend.waiting(): h.menu.handle("resume",null)
		assert(g.cells.size()==187 and g.units.size()<90)
		assert(r.state.gold>=0,"gold %s"%[trail])
		assert(r.points()<=r.limit_points() or r.state.draft,"over the limit %s"%[trail])
		for u in g.units: assert(u.hp<=u.w+4 and u.hp>=0)
	print("PASS monkey %d: %d taps, %d places %s"%[from,taps,places.size(),places.keys()])
	quit()
