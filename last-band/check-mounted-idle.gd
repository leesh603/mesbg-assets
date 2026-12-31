extends SceneTree
# Use an actual graphics device at 1280x720. Check all ordinary atlas
# rows plus the two equipped riders, including their guard drawings.
var g
var riders = []
var panel = Node2D.new()
var first = 0
var frame = 0
var face = 1
const PAGE = 48

func _initialize():
	call_deferred("check")

func check():
	assert(DisplayServer.get_name()!="headless")
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g.hide()
	g.hud.hide()
	g.field.magnification = 1
	root.add_child(panel)
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.draw.connect(render)
	for art in g.SHOWCASE.size():
		if g.mounted(art):
			riders.append([art,false])
	for id in g.JAVELIN.MEN:
		var art = g.SHOWCASE.find(id)
		if g.mounted(art):riders.append([art,true])
	for id in g.saddle.PLANTED:
		assert(g.SHOWCASE.find(id)>=0 and g.mounted(g.SHOWCASE.find(id)),id)
	var contact = {}
	var count = 0
	for begin in range(0,riders.size(),PAGE):
		first = begin
		for direction in [1,-1]:
			face = direction
			for pose in [0,4]:
				frame = pose
				var still = []
				var moved = {}
				for sample in 17:
					g.clock = sample*.47
					g.speed = 1 if sample<8 else 3
					panel.queue_redraw()
					await RenderingServer.frame_post_draw
					var picture = root.get_texture().get_image()
					for i in mini(PAGE,riders.size()-first):
						var art = riders[first+i][0]
						var tile = Vector2i(i%8*160,floori(i/8.0)*120)
						var feet = picture.get_region(Rect2i(tile+Vector2i(0,104),Vector2i(160,14))).get_data()
						var body = picture.get_region(Rect2i(tile+Vector2i(0,18),Vector2i(160,70))).get_data()
						if sample==0:
							still.append([feet,body])
							# Compare each facing separately to avoid mirrored sampling ties.
							var key = first+i
							var id = g.SHOWCASE[art]
							if pose==0:
								contact[key] = feet
							elif riders[key][1] or not g.saddle.painted_guard(id,g.companies.kit(art)):
								assert(feet==contact[key],"guard shifts feet "+id)
						else:
							assert(feet==still[i][0],"foot slip "+g.SHOWCASE[art])
							if body!=still[i][1]:moved[i]=true
				for i in still.size():
					var art = riders[first+i][0]
					if g.companies.kit(art) not in ["cart","hare"]:
						assert(moved.has(i),"still "+g.SHOWCASE[art])
					count += 1
	print("PASS mounted idle ",count," ready/guard renders, planted feet and independent motion")
	g.free()
	panel.free()
	quit()

func render():
	panel.draw_rect(Rect2(0,0,1280,720),Color("1b282b"))
	for i in mini(PAGE,riders.size()-first):
		var at = Vector2(i%8*160+80,floori(i/8.0)*120+114)
		var rider = riders[first+i]
		var pose = g.JAVELIN.pose_index(frame,-1) if rider[1] else -1
		g.pose(rider[0],frame,at,face,Color.WHITE,1,0,0,panel,false,pose,first+i)
