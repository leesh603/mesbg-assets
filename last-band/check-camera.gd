extends SceneTree
# The camera of a fight, saves as a browser keeps them, and the recommended first band.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	var r = g.run; r.file = "user://camera.json"
	r.fresh(); r.state.sound = false; r.state.draft = false; r.state.gold = 9999; r.state.bought = 8; r.state.cleared = 6; r.refresh()
	for id in ["aragorn","legolas","gimli","rohan_rider","mt_spear","gondor_archer"]: r.enlist(id)
	r.journey.generate(); r.camp(); r.start(); r.fight()
	var most = 1.0; var calm = 0
	for speed in [1,3]:
		g.speed = speed
		for i in 5000:
			if g.outcome: break
			g.auto = i%900<800 # now and then the player takes over
			if not g.auto and g.phase in ["might","shield","dare"]: g.answer(false)
			g._process(1/30.0)
			var D = g.director
			most = maxf(most,D.size)
			assert(D.size>=1 and D.size<=1.71)
			var H = g.hud
			var a = g.field.lens*Vector2(H.L,H.T); var b = g.field.lens*Vector2(H.R,H.B)
			assert(a.x<=H.L+.6 and a.y<=H.T+.6 and b.x>=H.R-.6 and b.y>=H.B-.6,"the edge shows")
			var p = g.pos(Vector2i(8,5))
			assert((g.field.board_point(g.field.camera*p)-p).length()<.1)
			if g.phase=="ready" and not g.auto and not g.current.evil and g.elapsed>1.5:
				assert(D.size<1.02); calm += 1
	assert(most>1.25)
	r.state.camera = false; g.director.reset()
	assert(g.director.wish()==null)
	# saves
	var V = load("res://vault.gd")
	for web in [true,false]:
		V.web = web
		var f = "user://vault-test.json"
		assert(V.write(f,"abc") and FileAccess.get_file_as_string(f)=="abc")
		assert(V.write(f,"de") and FileAccess.get_file_as_string(f)=="de")
		assert(not FileAccess.file_exists(f+".tmp"))
		V.drop(f); V.drop(f)
		assert(not FileAccess.file_exists(f) or FileAccess.get_file_as_string(f)=="")
		g.suspend.on = true; g.suspend.file = "user://vault-battle.dat"; g.suspend.kept = {}
		V.write(g.suspend.file,{form=-1}); assert(not g.suspend.waiting())
		g.suspend.clear(); assert(not g.suspend.waiting())
	# recommended band
	for k in 40:
		seed(k); r.fresh(); r.refresh(); r.recruits.open(); r.recruits.advise()
		var q = r.state.market_units.qty
		var n = q.values().reduce(func(a,b):return a+b,0)
		assert(n>=7 and n<=12,str(q))
		assert(r.recruits.total(q,"price")<=r.state.gold and r.recruits.total(q,"points")<=r.limit_points())
		assert(q.keys().filter(func(id):return g.roster[id].hero).size()<=1)
		r.recruits.advise(); assert(r.state.market_units.qty.is_empty())
	print("PASS camera to %.2f, %d calm frames, saves, recommended band"%[most,calm])
	quit()
