class_name Stage
const GOOD := Color("2f5f9e"); const EVIL := Color("8e2f26")
static func light(p: Node) -> void:
	# cool key from the upper left, hard ember light from behind on the right
	var s := DirectionalLight3D.new(); s.rotation_degrees=Vector3(-46,-40,0); s.light_energy=1.0; s.light_color=Color(.96,.95,1.0); s.shadow_enabled=true; s.shadow_bias=.04; s.shadow_normal_bias=.6; s.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL; s.directional_shadow_max_distance=60; s.shadow_opacity=1.0; p.add_child(s)
	var e := WorldEnvironment.new(); var v := Environment.new(); v.background_mode=Environment.BG_COLOR; v.background_color=Color("000000"); v.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color=Color(.55,.56,.80); v.ambient_light_energy=.24; e.environment=v; p.add_child(e)
static func unit(p: Node3D, k: String) -> Figure:
	var f := Figure.new().setup(k); p.add_child(f); var r: float = f.data.meta.base
	if k in ["rider","wolfrider"]:
		var h := Figure.new().setup("horse" if k=="rider" else "wolf"); p.remove_child(f); p.add_child(h); p.add_child(f); f.ride(h); r = h.data.meta.base
	base(p,r,EVIL if k in ["orc","orcbow","wolfrider","troll","revenant"] else GOOD); return f
static func base(p: Node3D, r: float, c: Color) -> void:
	var n := Node3D.new(); n.name="Base"; p.add_child(n)
	for q in [[r,r*1.06,.07,-.035,Color("241d19")],[r*.93,r*.93,.02,.002,c],[r*.80,r*.80,.02,.006,Color("5b5346")]]:
		var m := CylinderMesh.new(); m.top_radius=q[0]; m.bottom_radius=q[1]; m.height=q[2]; m.radial_segments=32; m.rings=1; var i := MeshInstance3D.new(); i.mesh=m; i.position.y=q[3]; var s := StandardMaterial3D.new(); s.albedo_color=q[4]; s.roughness=1; s.metallic_specular=0; i.material_override=s; i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(i)
