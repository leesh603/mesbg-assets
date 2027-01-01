extends SceneTree
# Open the rendered rulebook and chronicle in fresh sessions. Every
# expedition and menu should be collectable as soon as its battle closes.
func _initialize():call_deferred("go")

func session(i):
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.run.file = "user://qa-house.json"
	g.run.fresh()
	g.run.state.sound = false
	g.run.state.draft = false
	g.run.enlist("mt_spear")
	g.run.refresh()
	g.run.annals.add("돌파","기병대가 돌아오다","hero",["rohan_rider"])
	g.run.camp()
	for page in ["camp","annals","rules","camp","map"]:
		g.run.screen = page
		g.clock += 1.5
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
	var weak = [weakref(g.run),weakref(g.hud.menu),weakref(g.run.chronicle.book),weakref(g.run.journey)]
	g.free()
	await process_frame
	var held = weak.map(func(x):return x.get_ref()!=null)
	print("cycle ",i," retained run/menu/book/journey ",held," resources ",Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)," objects ",Performance.get_monitor(Performance.OBJECT_COUNT))
	return true not in held

func go():
	var released = true
	for i in 6:
		var ok = await session(i)
		released = released and ok
	if not released:
		print("FAIL retained session")
		quit(1)
		return
	print("PASS six independent renders of camp, annals, rulebook, map and cleanup")
	quit()
