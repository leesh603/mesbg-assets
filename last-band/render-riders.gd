extends SceneTree
# The browser roster has no Godot runtime. Capture the same layered poses
# here, separately from the raw texture strips which the engine samples.
class Strip extends Node2D:
	var g
	func _draw():
		for f in 10:
			g.pose(g.showcase_index,f,Vector2(160+320*f,228),1,Color.WHITE,2,0,0,self)

func _initialize():
	run.call_deferred()

func run():
	var folder = OS.get_cmdline_user_args()[0].path_join("riders")
	var created = DirAccess.make_dir_recursive_absolute(folder)
	assert(created==OK)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g.hide()
	g.hud.hide()
	var stage = SubViewport.new()
	stage.size = Vector2i(3200,240)
	stage.transparent_bg = true
	stage.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var strip = Strip.new()
	strip.g=g
	stage.add_child(strip)
	var entries = g.rider_shields.IDS + g.GIANT.RIDERS
	for id in entries:
		g.showcase_index = g.SHOWCASE.find(id)
		assert(g.showcase_index>=0 and (id in g.GIANT.RIDERS or g.sheets.closeup(id)!=null))
		g.pose_idx = 0 # omit procedural embers from stills
		strip.queue_redraw()
		await RenderingServer.frame_post_draw
		var output = stage.get_texture().get_image()
		assert(not output.is_empty() and output.get_pixel(0,0).a==0)
		for f in 10:
			assert(output.get_region(Rect2i(320*f,0,320,240)).get_used_rect().size.y>70,id)
		var status = output.save_webp(folder.path_join(id+".webp"),false)
		assert(status==OK,id)
	print("Rendered ",entries.size()," rider strips")
	quit()
