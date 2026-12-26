extends Node3D
## dev-only contact sheet: godot res://shot.tscn -- out.png "kind:anim:time:yaw,..." cols shrink height
var A := OS.get_cmdline_user_args()
func _ready() -> void:
	var items := A[1].split(","); var cols := int(A[2]); var sh := int(A[3]); var H := float(A[4]) if A.size()>4 else 2.6; var cw := 240; var chh := 270
	var rows := ceili(items.size()/float(cols)); get_window().size = Vector2i(cols*cw,rows*chh)
	var root := GridContainer.new(); root.columns = cols; root.add_theme_constant_override("h_separation",0); root.add_theme_constant_override("v_separation",0); add_child(root)
	for it in items:
		var q := it.split(":"); var c := SubViewportContainer.new(); c.stretch=true; c.stretch_shrink=sh; c.custom_minimum_size=Vector2(cw,chh); c.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST; root.add_child(c)
		var v := SubViewport.new(); v.own_world_3d=true; v.render_target_update_mode=SubViewport.UPDATE_ALWAYS; if sh==1: v.msaa_3d=Viewport.MSAA_4X
		c.add_child(v); Stage.light(v); var cam := Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=H; v.add_child(cam)
		cam.rotation_degrees=Vector3(float(A[5]) if A.size()>5 else -24.0,0,0); cam.position=Vector3(0,H*.36,0)+cam.basis.z*12.0; RenderingServer.global_shader_parameter_set("px_world",H/(chh/float(sh)))
		var hold := Node3D.new(); v.add_child(hold); hold.rotation_degrees.y=float(q[3]); var f := Stage.unit(hold,q[0]); 
		var fs: Array = [f]; if f.mount: fs=[f.mount,f]
		for g in fs: g.set_process(false); g.speed=2.0; g.play(q[1],0.0)
		var tt := float(q[2])
		for i in int(tt*60)+1: for g in fs: g.step(1.0/60.0)
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(A[0]); get_tree().quit()
