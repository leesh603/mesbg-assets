extends SceneTree
func _initialize(): call_deferred("go")
func go():
	var g=load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	var n=g.SHOWCASE.size(); var img=Image.create(160*17,120*30,false,Image.FORMAT_RGBA8)
	var last=null; var li
	for a in n:
		var t=g.sheet(a)
		if t!=last:
			li=t.get_image(); li.decompress() if li.is_compressed() else null; li.convert(Image.FORMAT_RGBA8); last=t
		img.blit_rect(li,Rect2i(g.region(a,0)),Vector2i(a%17*160,int(a/17)*120))
	img.save_png("/tmp/idle.png")
	var info=[]
	for a in n: info.append([g.SHOWCASE[a],g.HEIGHTS[a],g.companies.kit(a),g.mounted(a),g.heavy(a),g.ORIGINAL.size()])
	FileAccess.open("/tmp/idle.json",FileAccess.WRITE).store_string(JSON.stringify(info))
	quit()
