extends SceneTree
# Run from game/ with a real viewport, e.g.
# godot --audio-driver Dummy -s ../review-field.gd -- /absolute/output/path
# Captures the board first, then replays the same actor code at fixed cells so
# successive frames can be compared without the camera or other units moving.

class Field extends "res://battle.gd":
	var pinned = false
	var anchor = Vector2.ZERO

	func pos(cell):
		if pinned:
			return anchor + Vector2(cell.x*PITCH.x,0)
		return super.pos(cell)

const FORMATION = [
	"aragorn","boromir","faramir","ithilien_ranger","ranger_north",
	"glorfindel_foot","aragorn_mounted","aragorn_blackgate","aragorn_blackgate_mounted","dain_boar",
	"warrior_minas_tirith","gondor_archer","orc_sword","uruk_swordshield","orc_archer"
]
var g
var output
var actors = []
var large = false

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].is_absolute_path() or DisplayServer.get_name()=="headless":
		push_error("A graphical viewport and absolute capture directory are required")
		quit(1)
		return
	output = args[0]
	DirAccess.make_dir_recursive_absolute(output)
	call_deferred("review")

func capture(name):
	g.queue_redraw()
	g.ground.queue_redraw()
	g.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	var path = output.path_join(name)
	var err = img.save_png(path) if name.ends_with(".png") else img.save_jpg(path,.96)
	if err!=OK:
		push_error("Failed to save "+path)
		quit(1)

func review():
	seed(28)
	g = Field.new()
	root.add_child(g)
	g.set_process(false)
	g.run.state.sound = false
	g.reset()
	g.units.clear()
	for i in FORMATION.size():
		var u = g.make_unit(FORMATION[i],Vector2i(2+3*(i%5),2+4*int(i/5)))
		u.facing = 1
	g.prepare()
	g.phase = "ready"
	g.clock = 3.8
	g.update_view()
	await process_frame
	g.clock += 1
	g.hud.wiped = -8
	await capture("battle.png")
	g.field.adjust(1.65,g.pos(Vector2i(5,4)))
	g.update_view()
	for i in 5:
		await process_frame
	await capture("zoom.png")

	g.field.reset()
	g.update_view()
	g.hud.hide()
	g.units.clear()
	g.current = null
	g.target = null
	g.run.screen = "review"
	g.pinned = true
	g.draw.connect(draw_rows)
	var roster = []
	var manifest = FileAccess.open(output.path_join("rows.tsv"),FileAccess.WRITE)
	if not manifest:
		quit(1)
		return
	for i in g.SHOWCASE.size():
		var u = g.make_unit(g.SHOWCASE[i],Vector2i.ZERO)
		u.facing = 1
		roster.append(u)
		manifest.store_line("rows%03d.jpg\t%d\t%s"%[i-i%5,1+i%5,u.id])
	manifest.close()
	g.units.clear()
	for i in range(0,roster.size(),5):
		actors = roster.slice(i,i+5)
		await capture("rows%03d.jpg"%i)
	# Long wings and weapons can overlap other rows. Give them a whole page.
	large = true
	g.scale = Vector2(.75,.75)
	var count = 0
	for u in roster:
		if g.size_of(u)>1.24 or g.GIANT.flies(g,u.art):
			actors = [u]
			await capture(u.id+".jpg")
			count += 1
	print("Captured ",roster.size()," fighters and ",count," separate wide views")
	quit()

func draw_rows():
	if large:
		g.draw_texture_rect(g.MAPS[0],Rect2(0,0,1720,960),false,Color(.7,.72,.78))
	else:
		g.paint_ground(g)
	for j in actors.size():
		var u = actors[j]
		for k in 7:
			g.anchor = Vector2(205+425*(k%4),430+470*int(k/4)) if large else Vector2(85+180*k,130+j*143)
			u.cell = Vector2i.ZERO
			g.current = u
			g.phase = "ready"
			g.clock = 4.0
			g.elapsed = 0.0
			var ranged = u.bow and not (large and g.heavy(u.art))
			g.target = {cell=Vector2i.RIGHT}
			g.result = {counter=false,ranged=ranged,missed=false,impact=g.pos(Vector2i.RIGHT)}
			if k==1 or k==2:
				g.phase = "walk"
				g.path = [Vector2i.LEFT,Vector2i.ZERO,Vector2i.RIGHT]
				var step = g.GIANT.stride(g,u.art)*(.12 if k==1 else .58)
				g.elapsed = step*g.pace()
				g.anchor.x += round((1.0-step)*g.PITCH.x)
			elif k>=3:
				var t = [.035,.095,.21,.47][k-3] if ranged else [.045,.19,.395,.59][k-3]
				g.phase = "strike" if t<g.CONTACT else "hit"
				g.elapsed = t if t<g.CONTACT else t-g.CONTACT
			g.actor(u)
