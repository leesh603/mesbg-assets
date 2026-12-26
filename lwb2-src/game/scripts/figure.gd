class_name Figure extends Node3D
## One body rig for everybody. All angles, ratios and planted feet come from here,
## so no unit can drift away from the shared view angle or proportions.
const F := {hip=0,hipr=3,spine=6,chest=9,head=12,hr=15,hl=18,wr=21,wl=24,fr=27,fl=32,root=37,g2=40,draw=41,cape=42,pr=43,pl=46,rooty=49}
const N := 50
static var cache := {}
static var mat: ShaderMaterial
var kind := "soldier"; var data: Dictionary; var sk: Skeleton3D; var mi: MeshInstance3D; var m: ShaderMaterial
var mount: Figure; var rider_of: Figure
var P := PackedFloat32Array(); var from := PackedFloat32Array(); var blend := 1.0; var blend_t := 0.12
var anim := "idle"; var t := 0.0; var phase := 0.0; var speed := 0.0; var tscale := 1.0; var seed_ := 0.0
var cape_a := 0.0; var cape_v := 0.0; var lastp := Vector3.ZERO; var lasty := 0.0; var flash := 0.0; var done := false
signal event(name: String)
signal finished
static func load_data(k: String) -> Dictionary:
	if cache.has(k): return cache[k]
	var f := FileAccess.open("res://data/%s.bin" % k, FileAccess.READ)
	var hd: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	var raw := f.get_32(); var b := f.get_buffer(f.get_length()-f.get_position()).decompress(raw, FileAccess.COMPRESSION_DEFLATE)
	var nv := int(hd.nv); var ni := int(hd.ni); var a := []; a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); v.resize(nv); n.resize(nv); c.resize(nv)
	var bo := PackedInt32Array(); var we := PackedFloat32Array(); bo.resize(nv*4); we.resize(nv*4); var ix := PackedInt32Array(); ix.resize(ni)
	var on := nv*6; var oc := on+nv*3; var ob := oc+nv*4; var ow := ob+nv*4; var oi := ow+nv*4; var q := 1.0/8192.0
	for i in nv:
		v[i] = Vector3(b.decode_s16(i*6)*q,b.decode_s16(i*6+2)*q,b.decode_s16(i*6+4)*q); n[i] = Vector3(b.decode_s8(on+i*3),b.decode_s8(on+i*3+1),b.decode_s8(on+i*3+2)).normalized(); c[i] = Color8(b[oc+i*4],b[oc+i*4+1],b[oc+i*4+2],b[oc+i*4+3])
	for i in nv*4: bo[i] = b[ob+i]; we[i] = b[ow+i]/255.0
	for i in ni: ix[i] = b.decode_u16(oi+i*2)
	a[Mesh.ARRAY_VERTEX]=v; a[Mesh.ARRAY_NORMAL]=n; a[Mesh.ARRAY_COLOR]=c; a[Mesh.ARRAY_INDEX]=ix
	var u1 := PackedVector2Array(); var u2 := PackedVector2Array(); u1.resize(nv); u2.resize(nv)
	for i in nv: u1[i]=Vector2(v[i].x,v[i].y); u2[i]=Vector2(v[i].z,0)
	a[Mesh.ARRAY_TEX_UV]=u1; a[Mesh.ARRAY_TEX_UV2]=u2 # rest position, so wear marks stick to the body
	if hd.meta.kind != "prop": a[Mesh.ARRAY_BONES]=bo; a[Mesh.ARRAY_WEIGHTS]=we
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	am.custom_aabb = AABB(Vector3(-2.5,-1,-2.5),Vector3(5,5,5))
	hd.mesh = am; hd.idx = {}; hd.pos = []
	for i in hd.bones.size(): hd.idx[hd.bones[i][0]] = i; hd.pos.append(Vector3(hd.bones[i][2][0],hd.bones[i][2][1],hd.bones[i][2][2]))
	cache[k] = hd; return hd
static func toon() -> ShaderMaterial:
	if mat == null:
		mat = ShaderMaterial.new(); mat.shader = load("res://shaders/toon.gdshader")
		var ol := ShaderMaterial.new(); ol.shader = load("res://shaders/outline.gdshader"); mat.next_pass = ol
	return mat
func setup(k: String) -> Figure:
	kind = k; data = load_data(k); sk = Skeleton3D.new(); add_child(sk); seed_ = randf()*10.0
	for i in data.bones.size():
		sk.add_bone(data.bones[i][0]); var p := int(data.bones[i][1]); var off: Vector3 = data.pos[i]
		if p >= 0: sk.set_bone_parent(i,p); off -= data.pos[p]
		sk.set_bone_rest(i,Transform3D(Basis(),off)); sk.set_bone_pose_position(i,off)
	mi = MeshInstance3D.new(); mi.mesh = data.mesh; sk.add_child(mi); mi.skeleton = NodePath("..")
	m = toon().duplicate(); mi.material_override = m
	glob.resize(data.bones.size())
	if data.meta.kind == "human":
		dims(); P = Moves.stance(kind).duplicate(); from = P.duplicate()
		if data.meta.has("string"): make_string()
	return self
# ---- cached body dimensions
var hipy:float; var U:float; var a1:float; var a2:float; var l1:float; var l2:float; var glob: Array[Transform3D] = []
var ip: Dictionary
func bp(n: String) -> Vector3: return data.pos[data.idx[n]]
func dims() -> void:
	ip = data.idx; hipy = bp("hips").y; a1 = bp("armR").distance_to(bp("foreR")); a2 = bp("foreR").distance_to(bp("handR")); U = a1+a2
	l1 = bp("thighR").distance_to(bp("shinR")); l2 = bp("shinR").distance_to(bp("footR"))
func put(i: int, g: Transform3D) -> void:
	glob[i] = g; var p := int(data.bones[i][1]); var l := g if p < 0 else glob[p].affine_inverse()*g
	sk.set_bone_pose_position(i,l.origin); sk.set_bone_pose_rotation(i,l.basis.get_rotation_quaternion())
func child(n: String, rot: Basis) -> Transform3D:
	var i: int = ip[n]; var p := int(data.bones[i][1]); var g := glob[p]*Transform3D(rot,data.pos[i]-data.pos[p]); put(i,g); return g
static func eul(p: PackedFloat32Array, o: int) -> Basis: return Basis.from_euler(Vector3(p[o],p[o+1],p[o+2]),EULER_ORDER_YXZ)
static func v3(p: PackedFloat32Array, o: int) -> Vector3: return Vector3(p[o],p[o+1],p[o+2])
static func frame(d: Vector3, pole: Vector3) -> Basis:
	var x := d.cross(pole); if x.length_squared() < 1e-8: x = d.cross(Vector3(0.3,0.2,1)); 
	x = x.normalized(); return Basis(x,d,x.cross(d))
func limb(up: String, lo: String, en: String, S: Vector3, T: Vector3, la: float, lb: float, pole: Vector3, pole0: Vector3, endb: Basis) -> Vector3:
	var d := T-S; var L := clampf(d.length(),absf(la-lb)+0.02,la+lb-0.002); d = d.normalized(); T = S+d*L
	var ca := clampf((la*la+L*L-lb*lb)/(2.0*la*L),-1,1); var pp := (pole-d*pole.dot(d)).normalized()
	var E := S+d*la*ca+pp*la*sqrt(1.0-ca*ca)
	var iu: int = ip[up]; var il: int = ip[lo]; var ie: int = ip[en]; var u0: Vector3 = (data.pos[il]-data.pos[iu]).normalized(); var w0: Vector3 = (data.pos[ie]-data.pos[il]).normalized()
	put(iu,Transform3D(frame((E-S).normalized(),pole)*frame(u0,pole0).transposed(),S)); put(il,Transform3D(frame((T-E).normalized(),pole)*frame(w0,pole0).transposed(),E)); put(ie,Transform3D(endb,T)); return T
func apply(p: PackedFloat32Array) -> void:
	var g := Transform3D(eul(p,F.root),Vector3(0,p[F.rooty]*hipy,0)); put(0,g)
	var hp := g*Transform3D(eul(p,F.hipr),Vector3(p[0]*hipy,hipy*(1.0+p[1]),p[2]*hipy)); put(ip.hips,hp)
	child("spine",eul(p,F.spine)); var ch := child("chest",eul(p,F.chest)); child("neck",Basis()); child("head",eul(p,F.head))
	var rs := g.basis; var wr := rs*eul(p,F.wr); var wl := rs*eul(p,F.wl)
	var cr := ch*(bp("armR")-bp("chest")); var cl := ch*(bp("armL")-bp("chest"))
	var ph := ch.basis
	var HR := cr+ph*(v3(p,F.hr)*U); var HL := cl+ph*(v3(p,F.hl)*U)
	var g2: float = p[F.g2]
	HR = limb("armR","foreR","handR",cr,HR,a1,a2,ph*v3(p,F.pr),Vector3(0,0,-1),wr)
	if g2 > -5.0: HL = HR+wr*Vector3(0,g2*U,0); wl = wr
	HL = limb("armL","foreL","handL",cl,HL,a1,a2,ph*v3(p,F.pl),Vector3(0,0,-1),wl)
	for s in 2:
		var n := "R" if s==0 else "L"; var o: int = F.fr if s==0 else F.fl; var A: Vector3 = bp("foot"+n)
		var tg := g*(A+Vector3(p[o],p[o+1],p[o+2])*hipy); var fb := g.basis*Basis.from_euler(Vector3(p[o+3],p[o+4],0),EULER_ORDER_YXZ)
		var kn := g.basis*Basis(Vector3.UP,p[o+4])*Vector3(0,0,1)
		if rider_of: # boots stay in the stirrups whatever the horse does
			var st = rider_of.data.meta.stirrup; var sg := -1.0 if s==0 else 1.0; tg = global_transform.affine_inverse()*(rider_of.seat_xf()*Vector3(st[0]*sg,st[1]-rider_of.data.meta.seat[1],st[2])); kn = Vector3(0.55*sg,0.2,1.0).normalized(); fb = Basis.from_euler(Vector3(-0.12,0.25*sg,0),EULER_ORDER_YXZ)
		limb("thigh"+n,"shin"+n,"foot"+n,hp*(bp("thigh"+n)-bp("hips")),tg,l1,l2,kn,Vector3(0,0,1),fb)
	var wd: float = data.meta.get("wind",.45); var ca := cape_a+p[F.cape]+wd*(.20+.10*sin(t*1.3+seed_)+.05*sin(t*3.1+seed_*2.0)); var lean := -ph.get_euler(EULER_ORDER_YXZ).x*0.75
	child("cape1",Basis(Vector3.RIGHT,ca*0.45+lean*0.2+0.02)); child("cape2",Basis(Vector3.RIGHT,ca*0.42+lean*0.6+sin(t*2.6+seed_)*(0.03+.07*wd))); child("cape3",Basis(Vector3.RIGHT,ca*0.38+lean*0.35+sin(t*2.6+seed_-0.9)*(0.05+.12*wd)))
	if strg: string_pose(HR,HL,wl,p[F.draw])
# ---- bow string and nocked arrow
var strg: Array[MeshInstance3D] = []; var arrow: Node3D
static func rod(r: float, col: Color, l := 1.0) -> MeshInstance3D:
	var c := CylinderMesh.new(); c.top_radius=r; c.bottom_radius=r; c.height=l; c.radial_segments=6; c.rings=1; var x := MeshInstance3D.new(); x.mesh=c
	var mm := StandardMaterial3D.new(); mm.albedo_color=col; mm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; x.material_override=mm; return x
static func make_arrow() -> Node3D:
	var a := Node3D.new(); var s := rod(0.011,Color("b98f5c"),0.72); a.add_child(s); var h := rod(0.02,Color("c9d2da"),0.09); (h.mesh as CylinderMesh).top_radius=0.0; h.position.y=0.40; a.add_child(h)
	var f := rod(0.026,Color("eee3c8"),0.13); f.position.y=-0.30; a.add_child(f); return a
func make_string() -> void:
	for i in 2: var r := rod(0.006,Color("d9ceb0")); sk.add_child(r); strg.append(r)
	arrow = make_arrow(); sk.add_child(arrow); arrow.visible=false
func span(r: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b-a; var l := d.length(); r.transform = Transform3D(frame(d/l,Vector3(0.1,0.3,1)).scaled_local(Vector3(1,l,1)),(a+b)*0.5)
func string_pose(HR: Vector3, HL: Vector3, wl: Basis, dr: float) -> void:
	var s = data.meta.string; var a := HL+wl*Vector3(0,s[0],s[1]); var b := HL+wl*Vector3(0,-s[0],s[1]); var mid := (a+b)*0.5
	var nock := HR if dr > 0.5 else mid
	span(strg[0],a,nock); span(strg[1],b,nock); arrow.visible = dr > 0.5
	if arrow.visible: var d := (HL-HR).normalized(); arrow.transform = Transform3D(frame(d,Vector3(0.1,1,0)),HR+d*0.36)
# ---- playback
func ride(horse: Figure) -> void: mount = horse; horse.rider = self; rider_of = horse
var rider: Figure
func play(a: String, bl := 0.12) -> void:
	if a == anim and a in ["idle","walk","ready"]: return
	from = P.duplicate(); blend = 0.0; blend_t = maxf(bl,0.001); anim = a; t = 0.0; done = false
	if mount: mount.play({"walk":"walk","die":"die"}.get(a,"rear" if a=="attack" else "idle"),bl)
func _process(dt: float) -> void: step(dt*tscale)
func step(dt: float) -> void:
	t += dt; flash = maxf(0.0,flash-dt*5.0); m.set_shader_parameter("flash",Color(1,0.95,0.85,flash*0.8))
	if data.meta.kind == "mount": step_mount(dt); return
	var mv := global_position-lastp; lastp = global_position; var yw := global_rotation.y; var dy := wrapf(yw-lasty,-PI,PI); lasty = yw
	var v := mv.length()/maxf(dt,0.001) if mv.length()<1.0 else 0.0
	var tgt := clampf(v*0.16,0,0.75)+clampf(absf(dy)/maxf(dt,0.001)*0.03,0,0.3); cape_v += ((tgt-cape_a)*70.0-cape_v*9.0)*minf(dt,0.03); cape_a = clampf(cape_a+cape_v*minf(dt,0.03),-0.05,1.0)
	if anim == "walk" and speed > 0.0: phase += dt*speed/(4.0*Moves.stride(kind)*hipy)
	var before := t-dt; var q := Moves.sample(self,anim,t); var L := Moves.length(kind,anim)
	if L > 0.0:
		for e in Moves.events(kind,anim): if before < e[0] and t >= e[0]: event.emit(e[1])
		if t >= L and not done: done = true; finished.emit()
	if blend < 1.0:
		blend = minf(1.0,blend+dt/blend_t); var k := blend*blend*(3.0-2.0*blend)
		for i in N:
			if i == F.g2 or i == F.draw: P[i] = q[i] if k > 0.5 or q[i] > -5.0 and from[i] > -5.0 else from[i]
			else: P[i] = lerpf(from[i],q[i],k)
	else: P = q
	if rider_of: global_transform = rider_of.seat_xf()*Transform3D(Basis(),Vector3(0,-hipy,0))
	apply(P)
# ---- four-legged gait
var bob := 0.0; var pitch := 0.0; var bodyf := Transform3D(); var mix := 0.0; var dieA := 0.0
func seat_xf() -> Transform3D:
	var s = data.meta.seat; return global_transform*bodyf*Transform3D(Basis(),Vector3(s[0],s[1],s[2]))
func step_mount(dt: float) -> void:
	ip = data.idx; var wf: bool = data.meta.gait == "wolf"; var walking := anim=="walk" and speed>0.0
	mix = move_toward(mix,1.0 if walking else 0.0,dt*6.0); var St := 0.42 if wf else 0.46; if walking: phase += dt*speed/(St*3.1)
	var ph := phase*TAU; var hy: float = bp("body").y; bob = sin(ph*2.0)*0.035*mix; pitch = sin(ph+0.6)*(0.09 if wf else 0.055)*mix; var rear := 0.0
	if anim=="rear": rear = sin(clampf(t/0.55,0,1)*PI)*(-0.22 if not wf else -0.12)
	if anim=="die": dieA = minf(1.0,dieA+dt*2.6)
	else: dieA = 0.0
	var de := dieA*dieA; var breathe := sin(t*1.8+seed_)*0.006
	bodyf = Transform3D(Basis.from_euler(Vector3(pitch+rear,0,de*1.35),EULER_ORDER_YXZ),Vector3(0,bob+breathe-de*hy*0.62,0))
	# rotate about the hind quarters when rearing, about the middle otherwise
	var piv := Vector3(0,hy,-0.45 if rear!=0.0 else 0.0); bodyf = Transform3D(bodyf.basis,bodyf.origin+piv-bodyf.basis*piv)
	put(0,Transform3D()); put(ip.body,bodyf*Transform3D(Basis(),bp("body"))); child("front",Basis(Vector3.RIGHT,-pitch*0.8))
	var nod := sin(ph*2.0+0.8)*0.07*mix+sin(t*0.9+seed_)*0.03; child("neck",Basis(Vector3.RIGHT,nod+(0.12 if wf else 0.18)*mix-rear*0.8)); child("head",Basis.from_euler(Vector3(-nod*0.6+rear*0.5,sin(t*0.6+seed_*2.0)*0.12*(1.0-mix),0)))
	child("tail1",Basis.from_euler(Vector3(0.25*mix+sin(t*2.3+seed_)*0.04,sin(t*1.7+seed_)*0.16,0))); child("tail2",Basis.from_euler(Vector3(0.45*mix,sin(t*1.7+seed_-0.7)*0.22,0)))
	var offs := {"FL":0.0,"FR":0.5,"BL":0.5,"BR":0.0} if not wf else {"FL":0.0,"FR":0.14,"BL":0.52,"BR":0.66}
	for k in offs:
		var u := "up"+k as String; var A := bp("ft"+k); var q := fposmod(phase+offs[k],1.0); var stance := 0.5; var z: float; var y := 0.0; var fp := 0.0
		if q < stance: z = lerpf(St*0.5,-St*0.5,q/stance)
		else: var w := (q-stance)/(1.0-stance); z = lerpf(-St*0.5,St*0.5,w*w*(3.0-2.0*w)); y = sin(w*PI)*0.17; fp = sin(w*PI)*0.8*(1.0-w*0.6)
		var tg := A+Vector3(0,y*mix,z*mix*1.55); var fb := Basis(Vector3.RIGHT,fp*mix)
		if rear!=0.0 and k[0]=="F": tg = bodyf*(A+Vector3(0,0.22 if k=="FL" else 0.12,0.12)*absf(rear)*4.0); fb = Basis(Vector3.RIGHT,0.7*absf(rear)*4.0)
		if de>0.0: tg = tg.lerp(bodyf*(A+Vector3(0,0.12,0.25 if k[0]=="F" else -0.05)),de); fb = bodyf.basis.slerp(bodyf.basis,1.0) if de>0.5 else fb
		var S: Vector3 = glob[int(data.bones[ip[u]][1])]*(bp(u)-data.pos[int(data.bones[ip[u]][1])]); var back: bool = k[0]=="B"
		var la := bp(u).distance_to(bp("lo"+k)); var lb := bp("lo"+k).distance_to(A); var pole := Vector3(0,0,-1) if back or wf else Vector3(0,0,1); if wf and back: pole = Vector3(0,0,1)
		limb(u,"lo"+k,"ft"+k,S,tg,la,lb,bodyf.basis*pole,pole,fb)
