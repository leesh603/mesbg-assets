extends SceneTree
# Run with a renderer, not --headless. Compare a drawing with and without
# its equipment layers, including the ordinary pages, details and horse strips.
class Plain extends RefCounted:
	func draw(_g,_on,_art,_f,_tint,_detail=null):
		pass

class Proof extends Node2D:
	var g
	var art
	var detail
	var fixes
	var plain = Plain.new()
	func _draw():
		for i in 2:
			g.rider_shields = fixes if i else plain
			for f in 10:
				var center = Vector2(160+320*(f%5),228+240*(i*2+floori(f/5.0)))
				if not detail:
					# The field path is selected by camera magnification.
					g.showcase_index = -1
				else:
					g.showcase_index = art
				g.pose(art,f,center,-1 if g.coat else 1,Color.WHITE,2,0,0,self)

func _initialize():
	run.call_deferred()

func run():
	assert(DisplayServer.get_name()!="headless")
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1600,960)
	var board = Proof.new()
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g.hide()
	g.hud.hide()
	g.field.magnification=1
	board.g=g
	board.fixes=g.rider_shields
	root.add_child(board)
	var coats = JSON.parse_string(FileAccess.get_file_as_string("res://coats.json"))
	var cases = 0
	var touched = 0
	# These two shields are already on the arm in every source cel.
	var painted = ["theoden","eomer"]
	for id in painted:assert(id not in board.fixes.IDS)
	for id in board.fixes.IDS + painted:
		board.art = g.SHOWCASE.find(id)
		assert(board.art>=0)
		var variants = ["field","detail"]
		for color in coats.get(id,{}).values():
			variants.append("coat_"+id+"_"+color)
		var reference = []
		for variant in variants:
			board.detail = variant!="field"
			g.coat = variant if variant.begins_with("coat_") else ""
			if g.coat: assert(g.sheets.strip(g.coat)!=null)
			elif board.detail: assert(g.sheets.closeup(id)!=null)
			board.queue_redraw()
			await RenderingServer.frame_post_draw
			var image = root.get_texture().get_image()
			var changed = []
			for f in 10:
				var pos = Vector2i(320*(f%5),240*floori(f/5.0))
				var a = image.get_region(Rect2i(pos,Vector2i(320,240)))
				var b = image.get_region(Rect2i(pos+Vector2i(0,480),Vector2i(320,240)))
				if a.get_data()!=b.get_data():
					changed.append(f)
					# No layer may reach the hooves or a neighbouring pose.
					for box in [Rect2i(0,0,56,240),Rect2i(270,0,50,240),Rect2i(0,197,320,43)]:
						assert(a.get_region(box).get_data()==b.get_region(box).get_data(),str(id," ",variant," ",f," ",box))
			assert(changed.is_empty() == (id in painted),id+variant)
			if reference.is_empty():
				reference = changed
				touched+=changed.size()
			assert(reference==changed,id+variant)
			cases+=1
		print(id," ",reference)
	print("PASS ",cases," rider strips and ",touched," corrected poses")
	quit()
