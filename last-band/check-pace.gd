extends SceneTree
# Layers that stand still are painted less often, everything that moves or is touched at once.
func _initialize(): call_deferred("go")
var g
var count = {}
func frames(n):
	count = {hud=0,ground=0,units=0}
	for i in n:
		g._process(1/60.0); await process_frame
	return count
func go():
	g = load("res://main.tscn").instantiate(); root.add_child(g); await process_frame; g.set_process(false)
	for e in [["hud",g.hud],["ground",g.ground],["units",g]]: e[1].draw.connect(func():count[e[0]] = count.get(e[0],0)+1)
	for a in 17:
		for b in 11:
			for c in [Vector2i(8,5),Vector2i(3,4),Vector2i(16,0)]:
				var v = g.RULES.axial(Vector2i(a,b))-g.RULES.axial(c)
				assert(g.RULES.distance(Vector2i(a,b),c)==maxi(absi(v.x),maxi(absi(v.y),absi(v.x+v.y))))
	var r = g.run; r.file = "user://pace.json"; seed(3); r.state = {}; r.fresh(); r.state.sound = false; r.state.draft = false; r.refresh()
	for id in ["aragorn","legolas","mt_spear"]: r.enlist(id)
	r.journey.generate(); r.refresh(); r.camp()
	await frames(260); await frames(60)
	assert(count.hud>=18 and count.hud<=24,str(count)) # a menu left alone
	g.touched += 1; g.stirred = g.clock
	await frames(30); assert(count.hud==30,str(count)) # touched
	r.state.opened = r.journey.chapter(); r.start(); r.fight()
	for i in 400:
		g._process(1/60.0)
		if g.phase=="ready" and not g.current.evil: break
	g.speed = 0.0; g.timer = 999
	await frames(260); await frames(60)
	assert(count.ground>=28 and count.ground<=34 and count.hud>=28 and count.hud<=34,str(count))
	var was = g.focus; g.focus = Vector2i(5,5) if was!=Vector2i(5,5) else Vector2i(6,5)
	await frames(1); assert(count.hud==1 and count.ground==1 and count.units==1,str(count)) # a change shows at once
	print("PASS pace")
	quit()
