extends SceneTree
# Use the live pose renderer (including equipment overlays) instead of source PNGs.
# Run with a 1280x720 X display, --script ../review-roster.gd -- /tmp/review [pages]
const FIRST = ["aragorn","boromir","legolas","gimli","gandalf","dain_boar",
	"glorfindel_foot","glorfindel_mounted","theoden_foot","theoden","imrahil","imrahil_mounted",
	"dol_amroth_knight_foot","dol_amroth_knight","mt_swordshield","gondor_archer","witchking_foot","witchking_mounted",
	"witchking_fellbeast","nazgul_fellbeast","orc_sword","orc_archer","cave_troll","balrog"]
const POSES = [0,1,7,5,2,6,4,3,8,9]
var g
var page = 0
var ids = []
var sheet = Node2D.new()

func _initialize(): call_deferred("review")

func draw():
	for j in 6:
		var index = page*6+j
		if index>=ids.size(): break
		var art = g.SHOWCASE.find(ids[index])
		sheet.draw_rect(Rect2(0,120*j,1280,120),Color("233039") if j%2 else Color("16212a"))
		sheet.draw_line(Vector2(0,j*120+100),Vector2(1280,j*120+100),Color("33434a"))
		for i in 10:
			g.pose(art,POSES[i],Vector2(64+128*i,100+j*120),1,Color.WHITE,.79,0,0,sheet)
		sheet.draw_string(g.FONT,Vector2(8,j*120+116),ids[index],HORIZONTAL_ALIGNMENT_LEFT,-1,12)

func review():
	var args = OS.get_cmdline_user_args()
	var dir = args[0]
	DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.visible = false
	g.hud.visible = false
	root.add_child(sheet)
	sheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sheet.draw.connect(draw)
	ids = FIRST.duplicate()
	for id in g.SHOWCASE:
		if id not in ids:ids.append(id)
	assert(ids.size()==510)
	var count = clampi(int(args[1]),1,85) if args.size()>1 else 85
	var path = dir+"/review.tsv"
	var prior = {}
	if FileAccess.file_exists(path):
		for row in FileAccess.get_file_as_string(path).split("\n"):
			var cells = row.split("\t",true,3)
			if cells.size()==4:prior[cells[1]] = cells[2]+"\t"+cells[3]
	for k in count:
		page = k
		sheet.queue_redraw()
		await RenderingServer.frame_post_draw
		var err = root.get_texture().get_image().save_png(dir+"/%02d.png"%k)
		if err!=OK:quit(1);return
	if count<85:path = dir+"/subset.tsv"
	var index = FileAccess.open(path,FileAccess.WRITE)
	index.store_line("page\tunit\tvisual_grade\tissue")
	for i in mini(ids.size(),count*6):
		index.store_line("%d\t%s\t%s"%[i/6,ids[i],prior.get(ids[i],"pending\t")])
	index.close()
	print("PASS review sheets ",count," x 6 x 10")
	quit()
