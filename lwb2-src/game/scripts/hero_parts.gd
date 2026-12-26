extends Node2D
## Inked paper doll. Coordinates are pixels in the orthographic camera plane.
## Keep the original skin as a shadow caster and use the rig for all timing.
const SCALE := 100.0
const CENTER := Vector2(320, 320)

var rig: Figure
var card: Sprite3D
var view_basis: Basis
var facing: Vector3

func attach(f: Figure, dark: bool) -> void:
	rig = f
	wraith = dark
	f.mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var canvas := SubViewport.new()
	canvas.size = Vector2i(CENTER * 2)
	canvas.disable_3d = true
	canvas.transparent_bg = true
	canvas.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	f.add_child(canvas)
	canvas.add_child(self)
	position = CENTER
	card = Sprite3D.new()
	card.texture = canvas.get_texture()
	card.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	card.pixel_size = 1.0 / SCALE
	card.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	card.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(card)

func _process(dt: float) -> void:
	var cam := rig.get_viewport().get_camera_3d()
	if not cam: return
	view_basis = cam.global_basis.inverse() * rig.global_basis
	facing = view_basis * rig.glob[rig.ip.chest].basis.z
	# Offset toward camera along its ray so the boots clear the plinth.
	card.global_position = rig.global_position + cam.global_basis.z * 0.52
	card.modulate = Color(1,1,1).lerp(Color(3,2.8,2.5),rig.flash)
	if wraith: swing_chain(minf(dt, .05))
	queue_redraw()

const K := Color("100e17")
const HAIR := Color("302024")
const UMBER := Color("604033")
const TAN := Color("b4794b")
const SKIN := Color("e69d64")
const GLOW := Color("ffdb94")
const IRON := Color("4a4961")
const STEEL := Color("9297ad")
const EDGE := Color("e1e6e8")
const HOT := Color("ff671e")
var wraith := false
var cloth: Color
var fold: Color
var trim: Color
var layers := []
var chain := Vector3(0,-.68,0)
var velocity := Vector3.ZERO
var previous := Vector3.ZERO
var chain_start: Vector3

func bone(key: String) -> Transform3D:
	return rig.glob[rig.ip[key]]

func project(v: Vector3) -> Vector2:
	var q := view_basis * v
	return Vector2(q.x,-q.y) * SCALE

func pt(key: String, offset := Vector3.ZERO) -> Vector2:
	return project(bone(key)*offset)

func depth(v: Vector3) -> float:
	# Order by ground depth, independent of the height of the limb.
	return view_basis.inverse().z.slide(Vector3.UP).dot(v)

func layer(z: float, painter: Callable) -> void:
	layers.append([z,painter])

func poly(c: Color, coords: Array, border := false) -> void:
	var a := PackedVector2Array()
	for i in range(0,coords.size(),2): a.append(Vector2(coords[i],coords[i+1]))
	draw_colored_polygon(a,c)
	if border:
		a.append(a[0])
		draw_polyline(a,K,2.4)

func line(c: Color, x: float, y: float, u: float, v: float, width := 2.0) -> void:
	draw_line(Vector2(x,y),Vector2(u,v),c,width)

func dot(c: Color, x: float, y: float, r: float) -> void:
	draw_circle(Vector2(x,y),r,c)

func align(a: Vector2, b: Vector2, length: float, width := 1.0) -> void:
	draw_set_transform(a,(b-a).angle()-PI/2,Vector2(width,maxf(.12,a.distance_to(b)/length)))

func _draw() -> void:
	if not rig or not rig.ip.has("head"): return
	cloth = Color("252036") if wraith else Color("1d382e")
	fold = Color("433754") if wraith else Color("416348")
	trim = Color("766287") if wraith else Color("8eaa68")
	var z := depth(bone("chest").origin)
	layer(z, torso)
	layer(z+.014, collar)
	layer(depth(bone("cape2").origin), cape)
	layer(depth(bone("head").origin)+.14, head)
	for side in ["L","R"]:
		var arm := bone("arm"+side).origin
		var elbow := bone("fore"+side).origin
		var hand := bone("hand"+side).origin
		var knee := bone("shin"+side).origin
		var foot := bone("foot"+side).origin
		layer(depth(knee)-.07, thigh.bind(side))
		layer(depth((knee+foot)*.5)-.05, shin.bind(side))
		layer(depth(foot)-.03, boot.bind(side))
		layer(depth((arm+elbow)*.5), sleeve.bind(side))
		layer(depth(arm)+.028, shoulder.bind(side))
		layer(depth(elbow.lerp(hand,.63))+.032, bracer.bind(side))
		layer(depth(hand)+.07, glove.bind(side))
		if side == "R": layer(depth(hand)+.058, sword)
		elif wraith: layer(depth(hand)+.058, flail)
	layers.sort_custom(func(a,b): return a[0] < b[0])
	for entry in layers: entry[1].call()
	layers.clear()

func thigh(side: String) -> void:
	align(pt("thigh"+side),pt("shin"+side),40)
	poly(K,[-11,-5,11,-5,9,43,-9,43])
	poly(cloth if wraith else HAIR,[-9,-2,8,-2,6,40,-7,40])
	poly(fold if wraith else UMBER,[-8,20,4,22,-6,30,2,31,-7,37])

func shin(side: String) -> void:
	align(pt("shin"+side),pt("foot"+side),36)
	poly(IRON if wraith else HAIR,[-9,-2,9,-2,7,34,0,39,-7,33],true)
	poly(STEEL if wraith else UMBER,[-7,2,1,7,-2,34,-6,26])
	poly(IRON if wraith else TAN,[-7,14,7,10,7,14,-7,18])
	line(EDGE if wraith else UMBER,-6,23,5,21)
	poly(IRON,[-10,-3,0,-9,10,-3,8,6,0,11,-8,6],true)
	poly(STEEL,[-9,-2,0,-7,5,-3,0,7])
	line(EDGE,-8,-2,0,-6)

func boot(side: String) -> void:
	var ankle := pt("foot"+side)
	var toe := pt("foot"+side,Vector3(0,-.04,.14))
	align(ankle,toe,12)
	poly(K,[-9,-6,9,-5,10,14,6,20,-6,20,-10,14])
	poly(IRON if wraith else HAIR,[-7,-3,7,-2,8,14,4,17,-6,17,-8,12])
	poly(STEEL if wraith else UMBER,[-6,10,1,7,7,11,4,14,-6,15])
	line(EDGE if wraith else TAN,-6,9,1,7)

func torso() -> void:
	var hip := pt("hips")
	align(pt("neck"),hip,53,.74+.26*absf(facing.z))
	var coat := cloth if wraith else UMBER
	var light := fold if wraith else TAN
	poly(coat,[-21,0,20,0,23,16,16,46,29,83,7,75,0,60,-11,84,-30,79,-16,46,-24,18],true)
	poly(K,[-19,18,17,28,14,39,6,45,10,66,0,55,-5,68,-5,37])
	poly(light,[-21,8,-5,16,-8,34,-16,26])
	poly(HAIR if not wraith else fold,[-15,48,-3,50,-13,79,-26,77])
	poly(light,[-14,54,-8,53,-22,76])
	line(light,11,54,23,78)
	for i in 3:
		line(IRON if wraith else UMBER,-15,31+i*4,12,34+i*4)
	poly(HAIR,[15,4,20,8,-14,46,-19,42],true)
	line(light,17,6,-16,42)
	poly(HAIR,[-18,41,17,44,18,52,-18,50],true)
	poly(STEEL if wraith else TAN,[-7,44,3,44,5,51,-8,51],true)
	line(K,-5,47,2,47)
	if not wraith:
		poly(UMBER,[8,47,21,45,24,57,11,60],true)
		line(TAN,10,49,20,48)
		dot(GLOW,16,52,1.5)

func collar() -> void:
	align(pt("neck"),pt("chest"),26)
	poly(cloth,[-32,8,-21,-9,18,-10,31,4,22,18,0,23,-23,17],true)
	poly(fold,[-29,6,-19,-7,0,4,22,-5,29,5,12,4,1,12,-16,3])
	poly(trim,[-29,6,-18,-5,-4,2,-19,-1])
	poly(K,[-25,10,0,16,21,8,1,21])
	if facing.z > -.15:
		var x := clampf(facing.x*15+7,-13,19)
		poly(STEEL,[x,6,x+6,10,x,19,x-5,11],true)
		line(EDGE,x-2,10,x+2,10)

func cape() -> void:
	# Adjacent panels share their seam points so the three bones can bend independently.
	draw_set_transform(Vector2.ZERO)
	var a := pt("cape1")
	var b := pt("cape2")
	var c := pt("cape3")
	var end := pt("cape3",Vector3(0,-.39,-.27))
	var wind := (11.0 if wraith else 7.0)*sin(rig.t*2.6+rig.seed_)
	b.x -= facing.x*9
	c.x += wind*.35 - facing.x*26
	end.x += wind - facing.x*(62 if wraith else 35)
	var down := (end-a).normalized()
	var across := down.orthogonal()
	var width := 28 + 17*absf(facing.z)
	var rows := [a,b,c,end]
	var widths := [21.0,25.0,width*.86,width]
	var bands := [-1.0,-.86,-.7,-.58,-.33,-.18,.0,.24,.4,.67,.78,.88,1.0]
	var colors := [cloth,fold,trim,fold,cloth,K,cloth,fold,cloth,fold,trim,cloth]
	var fringe := [10,1,7,-5,3,14,-2,10,5,-3,9,1,14]
	for i in 3:
		var row := PackedVector2Array()
		var next := PackedVector2Array()
		for j in bands.size():
			row.append(rows[i]+across*widths[i]*bands[j])
			var hem := 0.0
			if i == 2:
				hem = fringe[j] if wraith else 6.0*cos(bands[j]*4.0+rig.t*2)
			next.append(rows[i+1]+across*widths[i+1]*bands[j]+down*hem)
		for j in colors.size():
			# Triangles stay valid even when a fold is edge-on.
			panel(row[j],row[j+1],next[j],colors[j])
			panel(row[j+1],next[j+1],next[j],colors[j])
		draw_line(row[0],next[0],K,2)
		draw_line(row[-1],next[-1],K,2)
		if i == 2: draw_polyline(next,K,2)

func panel(a: Vector2,b: Vector2,c: Vector2,color: Color) -> void:
	if absf((b-a).cross(c-a)) > .05:
		draw_colored_polygon(PackedVector2Array([a,b,c]),color)

func sleeve(side: String) -> void:
	align(pt("arm"+side),pt("fore"+side),26)
	poly(cloth if wraith else HAIR,[-11,-5,11,-4,10,28,0,34,-10,28],true)
	poly(fold if wraith else UMBER,[-9,0,4,3,-5,20,7,19,-8,27])

func shoulder(side: String) -> void:
	var arm := pt("arm"+side)
	var elbow := pt("fore"+side)
	draw_set_transform(arm,(elbow-arm).angle()-PI/2)
	if wraith:
		for i in 3:
			var y := 9-i*7
			poly(IRON,[-16,y+12,-12,y-5,0,y-11,12,y-6,16,y+12,3,y+4,-7,y+5],true)
			poly(STEEL,[-15,y+9,-11,y-4,0,y-9,7,y-6,-4,y-2])
			line(EDGE,-12,y-3,-2,y-8)
	else:
		poly(cloth,[-15,18,-14,-7,-2,-14,13,-9,17,18,6,12,-4,11],true)
		poly(fold,[-14,12,-13,-5,-3,-12,11,-7,16,12,5,4,-4,3])
		poly(trim,[-12,5,-9,-6,0,-11,8,-7,-1,-6])
		line(trim,-13,12,-4,8)

func bracer(side: String) -> void:
	align(pt("fore"+side),pt("hand"+side),26)
	poly(IRON if wraith else HAIR,[-9,0,0,-7,9,0,7,25,-7,25],true)
	poly(STEEL if wraith else UMBER,[-8,1,0,-5,1,21,-6,22])
	for y in [3,16,21]:
		line(STEEL if wraith else TAN,-8,y,8,y-2,3)
		line(EDGE,-7,y-1,-2,y-2)
	if wraith: poly(EDGE,[-6,4,0,2,-4,14])

func glove(side: String) -> void:
	var h := pt("hand"+side)
	draw_set_transform(h)
	poly(IRON if wraith else HAIR,[-9,-4,-4,-9,7,-7,10,2,5,9,-7,7],true)
	for i in 3:
		var y := -5+i*5
		line(STEEL if wraith else UMBER,-6,y,5,y+1,4)
		line(EDGE if wraith else TAN,-5,y-1,-1,y-1)
	dot(STEEL if wraith else SKIN,6,-3,3)

func head() -> void:
	var basis := view_basis * bone("head").basis
	var look := basis.z
	var side := absf(look.x)
	var angle := atan2(basis.y.x,basis.y.y) if rig.anim == "die" else clampf(atan2(basis.y.x,basis.y.y),-.28,.28)
	draw_set_transform(pt("head", Vector3(0,.16,0)),angle,Vector2(-1 if look.x < 0 else 1,1))
	if wraith: crown(side,look.z)
	else: ranger(side,look.z)

func ranger(side: float, front: float) -> void:
	# The hair surrounds the jaw even at profile. Near locks cover the far eye.
	poly(HAIR,[-24,19,-21,1,-25,5,-19,-13,-8,-21,7,-21,17,-14,21,-4,22,19,14,16,16,26,-7,22,-18,26,-15,15],true)
	poly(UMBER,[-20,4,-18,-12,-7,-19,6,-19,14,-12,4,-15,-9,-11])
	poly(TAN,[-19,-5,-13,-15,2,-19,-10,-13])
	poly(K,[-20,18,-11,1,-12,13,-5,6,-13,22,-13,14])
	poly(UMBER,[-23,17,-20,6,-12,-2,-16,10])
	if front < -.16:
		poly(K,[-8,-13,1,-5,3,9,7,3,5,15,13,10,9,21,-8,21,-1,13])
		poly(UMBER,[4,-13,14,-8,17,12,11,1])
		return
	var x := side*13
	var l := x-15
	var r := minf(19,x+14)
	poly(UMBER,[l,-5,r,-6,r,13,x+4,23,x-5,22,l,12],true)
	poly(SKIN,[l,-3,x-3,-9,r,-5,r,10,x+2,17,l+2,9])
	poly(GLOW,[x-4,-4,r,-5,r,5,x+2,8])
	poly(HAIR,[l,6,x-7,14,x,12,r,10,x+3,22,x-4,22,l+1,15])
	line(SKIN,x-4,15,x+3,15)
	line(K,x-3,16,x+3,16,1)
	line(K,x-12,0,x-3,3,3)
	line(EDGE,x-10,4,x-5,5,1.5)
	dot(K,x-6,5,2.2)
	if side < .69:
		line(K,x+3,3,x+11,0,3)
		line(EDGE,x+4,5,x+9,4,1.5)
		dot(K,x+7,5,2.1)
	poly(TAN,[x,3,x+4,10,x-3,11])
	line(GLOW,x+1,6,x+4,9)
	# Swept fringe and cheek locks.
	poly(HAIR,[-21,6,-17,-11,-6,-17,x+3,-14,x-5,-6,l+1,1,l-1,14,l-6,21,l-4,5])
	poly(UMBER,[-18,-4,-7,-13,x,-14,-4,-8])
	poly(HAIR,[x,-12,12,-15,19,-7,21,3,r-4,-2])
	line(UMBER,5,-12,14,-7)
	poly(HAIR,[l+3,8,x-5,16,x+4,18,x-4,23,l+2,17])
	line(UMBER,l+5,14,x-4,20)
	line(SKIN,x-3,15,x+2,15,1.5)
	if side > .4: dot(TAN,l+2,7,3)

func crown(side: float, front: float) -> void:
	var x := side*16
	poly(cloth,[-21,19,-18,-10,0,-19,17,-12,20,15,13,24,-7,22,-18,27],true)
	poly(fold,[-19,16,-13,-9,2,-6,-13,9,-12,20])
	poly(K,[-12,20,-3,-5,6,-9,1,16,7,26])
	for i in 5:
		var u := -19+i*9
		var h := 24+7*(i%2)
		poly(IRON,[u-5,-7,u*1.4,-h,u+6,-8],true)
		line(STEEL,u*1.4,-h+2,u,-10)
	poly(IRON,[-22,-11,1,-19,18,-11,21,-1,0,6,-21,-3],true)
	poly(STEEL,[-21,-11,0,-18,13,-13,-6,-11,-16,-5])
	line(EDGE,-21,-10,-3,-16)
	if front < -.16:
		line(STEEL,-20,-4,8,2)
		return
	var r := minf(x+15,21)
	poly(K,[x-17,-6,r,-6,r,18,x+2,25,x-15,13],true)
	poly(IRON,[x-18,-6,x-12,-4,x-6,18,x-15,11],true)
	poly(STEEL,[x-17,-6,x-11,-2,x-8,14])
	poly(IRON,[x-9,-9,x-2,-43,x+6,-11,x+3,3,x+4,24,x-3,11],true)
	poly(STEEL,[x-7,-9,x-2,-39,x,-6,x+3,18])
	line(EDGE,x-2,-36,x,-10)
	line(EDGE,x-16,-7,x,-3)
	line(HOT,x+3,2,x+4,19,1.4)

func sword() -> void:
	var hand := pt("handR")
	var blade := pt("handR",Vector3(0,.92,0))-hand
	draw_set_transform(hand,blade.angle()+PI/2,Vector2(1,maxf(.12,blade.length()/92)))
	poly(HAIR,[-3,16,-3,-10,3,-10,3,16],true)
	poly(IRON,[-5,-10,-5,-76,0,-92,5,-76,5,-10],true)
	poly(HOT if wraith else EDGE,[-4,-11,-4,-76,0,-90,0,-11])
	poly(GLOW if wraith else STEEL,[0,-11,0,-89,4,-76,4,-11])
	if wraith:
		for i in 7:
			var y := -13-i*10
			var s := -1 if i%2 else 1
			var flare := s*(9+sin(rig.t*13+i*4)*3)
			poly(HOT,[s*3,y,flare,y-16,s*3,y-10])
		line(EDGE,0,-13,0,-87)
	else:
		line(STEEL,-2,-12,-2,-59,1.5)
		line(EDGE,3,-60,3,-76,1)
	poly(IRON,[-16,-14,0,-11,16,-14,13,-7,0,-5,-13,-7],true)
	line(EDGE,-14,-12,0,-9)
	line(EDGE,0,-9,14,-12)
	dot(TAN,0,-10,3)
	dot(K,0,16,5)
	dot(STEEL,0,16,3)

func swing_chain(dt: float) -> void:
	# A constrained pendulum, kept in world space when the wrist turns.
	var anchor := bone("handL")*Vector3(.18,.27,.05)
	var world := rig.global_transform*anchor
	var delta := world-previous
	previous = world
	chain_start = anchor
	if delta.length() < .45: chain -= delta
	velocity += Vector3.DOWN*dt*12.0
	chain += velocity*dt
	chain = chain.normalized()*.68
	velocity = velocity.slide(chain.normalized())*exp(-dt*2.5)
	var floor_y := rig.global_position.y+.16
	if world.y+chain.y < floor_y:
		chain.y = floor_y-world.y
		velocity.y = maxf(0,velocity.y)

func flail() -> void:
	draw_set_transform(Vector2.ZERO)
	var a := pt("handL")
	var b := project(chain_start)
	var end := project(chain_start+rig.global_basis.inverse()*chain)
	draw_line(a,b,K,9)
	draw_line(a,b,STEEL,5)
	for i in 7:
		var p := b.lerp(end,i/7.0)
		var q := b.lerp(end,(i+1)/7.0)
		draw_line(p,q,K,7)
		draw_line(p,q,STEEL if i%2 else IRON,4)
	draw_set_transform(end,chain.x*2)
	for i in 8:
		var d := Vector2.from_angle(i*TAU/8)
		var n := d.orthogonal()*5
		panel(d*12+n,d*12-n,d*25,K)
		panel(d*12+n*.68,d*12-n*.68,d*22,STEEL)
	dot(K,0,0,16)
	dot(IRON,0,0,14)
	poly(STEEL,[-14,-3,-7,-12,3,-14,10,-8,2,-6,-4,2])
	poly(EDGE,[-5,0,0,-6,5,0,0,5])
