extends Control
var view: TextureRect; var vp: SubViewport; var cam: Camera3D; var world: Node3D; var ov: Overlay
var top: VBoxContainer; var bottom: VBoxContainer
var yaw := 22.0; var ppu := 50.0; var focus := Vector3.ZERO; var pixel := true; var shake := 0.0
var pitch := -28.0; var tw_cam: Tween
var screen := ""; var battle: Battle; var tap := Callable(); var drag_start := Callable(); var drag_move := Callable(); var spin := Callable()
var snd := {}; var mute := false
func _ready() -> void:
	theme=UI.theme(); set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := ColorRect.new(); bg.color=UI.INK; bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(bg)
	var col := UI.vb(0); col.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(col)
	top=UI.vb(0); col.add_child(top); view=TextureRect.new(); view.size_flags_vertical=SIZE_EXPAND_FILL; view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; view.stretch_mode=TextureRect.STRETCH_SCALE; view.clip_contents=true; col.add_child(view)
	bottom=UI.vb(0); col.add_child(bottom)
	vp=SubViewport.new(); vp.own_world_3d=true; vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS; add_child(vp); view.texture=vp.get_texture(); view.gui_input.connect(on_input)
	cam=Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.near=1; cam.far=60; vp.add_child(cam); Stage.light(vp)
	ov=Overlay.new(); ov.main=self; ov.set_anchors_and_offsets_preset(PRESET_FULL_RECT); ov.mouse_filter=MOUSE_FILTER_IGNORE; view.add_child(ov)
	for n in ["arrow_release","arrow_impact","sword_parry","sword_flesh","axe_hit","monster_hit","death","dice_roll","cavalry_charge","ui_select","ui_confirm","ui_error","victory","defeat","war_horn"]:
		var a := AudioStreamPlayer.new(); a.stream=load("res://sfx/%s.wav"%n); a.volume_db=-7; a.max_polyphony=3; add_child(a); snd[n]=a
	get_window().size_changed.connect(fit); view.resized.connect(fit); await get_tree().process_frame; fit()
	for i in 4: await get_tree().process_frame
	fit(); title()
	var args := OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("location.search",true); if q is String: args=PackedStringArray([q])
	for a in args:
		if "gallery" in a: gallery()
		if "battle" in a: start_battle()
func sfx(n: String) -> void: if not mute: snd[n].play()
func fit() -> void:
	var dpr := maxf(1.0,DisplayServer.screen_get_scale()) if OS.has_feature("web") else 1.0; var ws := Vector2(DisplayServer.window_get_size())
	var w := get_window(); if absf(w.content_scale_factor-dpr) > .01: w.content_scale_factor=dpr
	if view.size.x < 2: return
	var phys := view.size*dpr; var dot := maxf(2.0,round(dpr*.8)) if pixel else (1.0 if dpr<1.6 else dpr/1.6)
	vp.size=Vector2i(maxi(2,int(ceil(phys.x/dot))),maxi(2,int(ceil(phys.y/dot)))); vp.msaa_3d=Viewport.MSAA_DISABLED if pixel else Viewport.MSAA_4X; view.texture_filter=TEXTURE_FILTER_NEAREST if pixel else TEXTURE_FILTER_LINEAR
	if reframe.is_valid(): reframe.call()
	place_cam()
var reframe := Callable()
func place_cam() -> void:
	if view.size.y<2.0: return
	var s := view.size.y/ppu; cam.size=s; var pw := s/vp.size.y; RenderingServer.global_shader_parameter_set("px_world",pw if pixel else pw*1.3)
	var b := Basis.from_euler(Vector3(deg_to_rad(pitch),deg_to_rad(yaw),0)); var f := focus+Vector3(randf()-.5,randf()-.5,randf()-.5)*shake
	if pixel: # move the camera by whole dots so still things never shimmer
		var l := b.inverse()*f; l.x=round(l.x/pw)*pw; l.y=round(l.y/pw)*pw; f=b*l
	cam.transform=Transform3D(b,f+b.z*25.0)
func _process(dt: float) -> void: shake=move_toward(shake,0.0,dt*.8); place_cam()
func ground(p: Vector2) -> Vector3:
	var q := p/view.size*Vector2(vp.size); var o := cam.project_ray_origin(q); var d := cam.project_ray_normal(q); return o-d*(o.y/d.y)
func to_screen(p: Vector3) -> Vector2: return cam.unproject_position(p)/Vector2(vp.size)*view.size
# ---- touch: one finger drags, two pinch, a short press taps
var touches := {}; var moved := 0.0; var pinch := 0.0; var dragging := false
func on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed: zoom(1.1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else .91); return
		if e.button_index!=MOUSE_BUTTON_LEFT or e.device==InputEvent.DEVICE_ID_EMULATION: return
		press(0,e.position,e.pressed)
	elif e is InputEventMouseMotion and touches.has(0) and e.device!=InputEvent.DEVICE_ID_EMULATION: move(0,e.position)
	elif e is InputEventScreenTouch: press(e.index+1,e.position,e.pressed)
	elif e is InputEventScreenDrag: move(e.index+1,e.position)
func press(i: int, p: Vector2, on: bool) -> void:
	if on:
		if touches.is_empty(): moved=0.0; dragging=drag_start.is_valid() and drag_start.call(p)
		touches[i]=p; pinch=0.0
	else:
		if touches.size()==1 and moved<9.0 and tap.is_valid(): tap.call(p)
		elif dragging and drag_move.is_valid(): drag_move.call(p,true)
		touches.erase(i); dragging=false; pinch=0.0
func move(i: int, p: Vector2) -> void:
	if not touches.has(i): return
	var d: Vector2 = p-touches[i]; touches[i]=p; moved+=d.length()
	if touches.size()>=2:
		var k := touches.values(); var l: float=k[0].distance_to(k[1]); if pinch>0: zoom(l/pinch)
		pinch=l; return
	if spin.is_valid(): spin.call(d); return
	if dragging: drag_move.call(p,false); return
	if moved<9.0: return
	focus+=ground(p-d)-ground(p); focus.y=0; focus.x=clampf(focus.x,-5,5); focus.z=clampf(focus.z,-7,8)
func zoom(k: float) -> void: reframe=Callable(); ppu=clampf(ppu*k,26,130)
func cam_to(y: float, p: float, f: Vector3, z: float, t: float) -> void:
	reframe=Callable()
	if tw_cam: tw_cam.kill()
	tw_cam=create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for q in [["yaw",yaw+wrapf(y-yaw,-180,180)],["pitch",p],["focus",f],["ppu",z]]: tw_cam.tween_property(self,q[0],q[1],t)
func turn() -> void: create_tween().tween_property(self,"yaw",yaw+45.0,.35).set_trans(Tween.TRANS_CUBIC); sfx("ui_select")
func clear(s: String) -> void:
	screen=s; Engine.time_scale=1.0; if battle: battle.over=true; battle=null
	tap=Callable(); drag_start=Callable(); drag_move=Callable(); spin=Callable(); reframe=Callable(); ov.items.clear(); ov.pips=Callable()
	for c in [top,bottom]: for x in c.get_children(): x.visible=false; x.queue_free()
	props.clear()
	if world: world.queue_free()
	world=Node3D.new(); vp.add_child(world); focus=Vector3.ZERO; yaw=12.0; pitch=-28.0
	if tw_cam: tw_cam.kill()
func panel(p: Control, c: Control) -> void: var q := PanelContainer.new(); q.add_child(c); p.add_child(q)
func pixbtn() -> Button:
	var b := UI.button("도트" if pixel else "매끈",func(): pass); b.pressed.connect(func(): pixel=not pixel; b.text="도트" if pixel else "매끈"; sfx("ui_select"); fit()); return b
func terrain(field: bool) -> void:
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size=Vector2(44,44); g.mesh=pm; var m := ShaderMaterial.new(); m.shader=load("res://shaders/ground.gdshader"); g.material_override=m; g.position.y=-.07; world.add_child(g)
	var mm := MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.mesh=Figure.load_data("tuft").mesh; mm.instance_count=170; var r := RandomNumberGenerator.new(); r.seed=5
	for i in mm.instance_count: mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,r.randf()*6.28).scaled(Vector3.ONE*r.randf_range(.8,1.5)),Vector3(r.randf_range(-10,10),-.07,r.randf_range(-14,13))))
	var mi := MultiMeshInstance3D.new(); mi.multimesh=mm; var gm: ShaderMaterial=Figure.toon().duplicate(); gm.next_pass=null; gm.set_shader_parameter("dim",.55); gm.set_shader_parameter("ember",0.0); mi.material_override=gm; mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; world.add_child(mi)
	if field: for q in Battle.PROPS: prop(q[0],Vector3(q[1],-.07,q[2]),q[3],q[4])
var props := []; var pm_: ShaderMaterial
func propm() -> ShaderMaterial:
	if pm_==null: pm_=Figure.toon().duplicate(); pm_.set_shader_parameter("ember",.25)
	return pm_
func prop(n: String, p: Vector3, ry: float, s: float) -> void:
	var i := MeshInstance3D.new(); i.mesh=Figure.load_data(n).mesh; i.material_override=propm(); i.position=p; props.append(i); i.rotation_degrees.y=ry; i.scale=Vector3.ONE*s; world.add_child(i)
# ---- title
const ALL := ["soldier","archer","dwarf","captain","rider","orc","orcbow","wolfrider","troll","revenant"]
const SHORT := {soldier="창방패병",archer="궁수",dwarf="드워프",captain="대장",rider="기병",orc="칼잡이",orcbow="오크궁수",wolfrider="늑대기수",troll="트롤",revenant="묘지기사"}
func spot(k: String, p: Vector3, ry := 0.0) -> Figure:
	var n := Node3D.new(); n.position=p; n.rotation_degrees.y=ry; world.add_child(n); return Stage.unit(n,k)
func title() -> void:
	clear("title"); terrain(false); yaw=0; pitch=-15; await get_tree().process_frame; if screen!="title": return
	focus=Vector3(0,1.0,0); reframe=func(): ppu=minf(view.size.x/6.6,view.size.y/6.2)
	reframe.call()
	var L := [["captain",-.55,1.5],["revenant",.95,.2],["soldier",-1.75,.3],["dwarf",2.1,1.7],["archer",-2.6,-1.6],["orc",.1,-2.2],["rider",-1.0,-3.6],["wolfrider",2.5,-2.6],["orcbow",-2.7,-4.8],["troll",1.0,-5.6]]
	for q in L: spot(q[0],Vector3(q[1],0,q[2]+1.2),(38.0 if q[0] in ["captain","soldier","archer","rider"] else -34.0))
	var v := UI.vb(2); var a := UI.label("LAST WAR BAND 2",24,Color("ffd98a"),true); a.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; var b := UI.label("새 캐릭터 샘플",13,UI.SUB); b.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; v.add_child(a); v.add_child(b); panel(top,v)
	var w := UI.vb(8); w.add_child(UI.button("전투 해 보기",func(): sfx("ui_confirm"); start_battle(),true)); w.add_child(UI.button("캐릭터 살펴보기",func(): sfx("ui_confirm"); gallery())); panel(bottom,w)
# ---- character viewer
const ANIMS := [["idle","대기"],["walk","걷기"],["attack","공격"],["shoot","사격"],["block","막기"],["hit","피격"],["die","쓰러짐"],["cheer","함성"]]
var gk := "revenant"; var ga := "idle"; var eight := false; var gf: Array = []; var gyaw := 55.0; var auto_spin := true; var shootb: Button; var gname: Label
func gallery() -> void:
	clear("gallery"); terrain(false); yaw=0; pitch=-13
	spin=func(d: Vector2): gyaw+=d.x*.6; auto_spin=false; aim()
	var h := UI.hb(); h.add_child(UI.button("뒤로",func(): sfx("ui_select"); title())); gname=UI.label("",16,Color("ffd98a"),true); gname.size_flags_horizontal=SIZE_EXPAND_FILL; gname.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; h.add_child(gname); h.add_child(pixbtn()); panel(top,h)
	var v := UI.vb(8); var g := ButtonGroup.new(); var f := UI.grid(5)
	for k in ALL:
		var b := UI.button(SHORT[k],func(on): if on: gk=k; sfx("ui_select"); ga="idle" if ga=="shoot" and not k in ["archer","orcbow"] else ga; show_fig(),false,true); b.button_group=g; b.size_flags_horizontal=SIZE_EXPAND_FILL; b.set_pressed_no_signal(k==gk); f.add_child(b)
	v.add_child(f); var g2 := ButtonGroup.new(); var f2 := UI.grid(4)
	for a in ANIMS:
		var b := UI.button(a[1],func(on): if on: ga=a[0]; sfx("ui_select"); start_anim(),false,true); b.button_group=g2; b.size_flags_horizontal=SIZE_EXPAND_FILL; b.set_pressed_no_signal(a[0]==ga); f2.add_child(b); b.pressed.connect(func(): start_anim())
		if a[0]=="shoot": shootb=b
	v.add_child(f2); var row := UI.hb(); var e := UI.button("8방향 한눈에",func(on): eight=on; sfx("ui_select"); show_fig(),false,true); e.set_pressed_no_signal(eight); e.size_flags_horizontal=SIZE_EXPAND_FILL; row.add_child(e)
	var s := UI.button("자동 회전",func(on): auto_spin=on,false,true); s.set_pressed_no_signal(auto_spin); s.size_flags_horizontal=SIZE_EXPAND_FILL; row.add_child(s); v.add_child(row); panel(bottom,v); show_fig()
func show_fig() -> void:
	for x in gf: x[0].queue_free()
	gf.clear(); gname.text=Battle.NAMES[gk]; shootb.disabled=not gk in ["archer","orcbow"]; var big := gk in ["troll","rider","wolfrider","revenant"]
	var n := 8 if eight else 1; var gap := 2.9 if big else 1.9
	for i in n:
		var nd := Node3D.new(); world.add_child(nd); if eight: nd.position=Vector3((i%4-1.5)*gap,0,(i/4-.5)*gap*(2.6 if big else 3.0))
		var fg := Stage.unit(nd,gk); gf.append([nd,fg,i*45.0 if eight else 0.0]); fg.seed_=1.0; fg.finished.connect(func(): if screen=="gallery": get_tree().create_timer(.7 if ga=="die" else .25).timeout.connect(func(): if is_instance_valid(fg) and fg.done: fg.play(ga,.15)))
	await get_tree().process_frame
	reframe=func():
		if eight: ppu=minf(view.size.x/(gap*4.15),view.size.y/(gap*1.9*2*.30+3.0)); focus=Vector3(0,.8,0)
		else: var H := 3.7 if big else 2.7; ppu=minf(view.size.y/H,view.size.x/(3.6 if big else 2.6)); focus=Vector3(0,1.35 if big else .95,0)
	reframe.call()
	aim(); start_anim()
func aim() -> void: for x in gf: x[0].rotation_degrees.y=gyaw+x[2]
func start_anim() -> void:
	for x in gf: var f: Figure=x[1]; f.speed=0.0 if ga!="walk" else (4.6 if f.mount else 1.7); if f.mount: f.mount.speed=f.speed
	for x in gf: x[1].anim="" ; x[1].play(ga,.15)
func _physics_process(dt: float) -> void: if screen=="gallery" and auto_spin: gyaw+=dt*28.0; aim()
# ---- battle shell
var bt := {}
func start_battle() -> void:
	clear("battle"); terrain(true); await get_tree().process_frame; if screen!="battle": return
	reframe=func(): ppu=clampf(view.size.x/7.2,54.0,68.0)
	reframe.call(); focus=Vector3(.1,0,-.5)
	var h := UI.hb(6); var md := UI.label("배치",16,Color("ffd98a"),true); md.size_flags_horizontal=SIZE_EXPAND_FILL; bt.phase=md
	h.add_child(UI.button("나가기",func(): sfx("ui_select"); title())); h.add_child(md); md.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	bt.auto=UI.button("자동",func(on): battle.auto=on; sfx("ui_select"); if on: battle.go.emit(),false,true); h.add_child(bt.auto); bt.auto.disabled=true
	var sp := UI.button("1×",func(): pass); sp.pressed.connect(func(): battle.speed={1:2,2:4,4:8,8:1}[battle.speed]; Engine.time_scale=battle.speed; sp.text="%d×"%battle.speed; sfx("ui_select")); h.add_child(sp); panel(top,h)
	var v := UI.vb(6); bt.name=UI.label("",15,Color("ffd98a"),true); bt.stat=UI.label("",13,UI.TEXT); bt.hint=UI.label("",13,UI.SUB); v.add_child(bt.name); v.add_child(bt.stat); v.add_child(bt.hint)
	var r := UI.hb(6); r.add_child(UI.button("시점",turn)); r.add_child(pixbtn()); bt.alt=UI.button("자동 배치",func(): battle.alt()); r.add_child(bt.alt); bt.next=UI.button("전투 시작",func(): battle.next(),true); bt.next.size_flags_horizontal=SIZE_EXPAND_FILL; r.add_child(bt.next); v.add_child(r); panel(bottom,v)
	if screen!="battle": return
	battle=Battle.new(); battle.m=self; world.add_child(battle); battle.begin()
