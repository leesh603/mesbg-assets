extends RefCounted
# All pointer positions are converted to landscape HUD coordinates first.
# Only the battlefield receives the additional camera transform.
const CENTER = Vector2(640,360)
const MIN_SCALE = 0.8
const MAX_SCALE = 3.0
var magnification := 1.0
var pan := Vector2.ZERO
var layout := Transform2D.IDENTITY
var camera := Transform2D.IDENTITY
var window_size := Vector2.ZERO
var fingers := {}
var start := Vector2.ZERO
var dragged := false
var mouse_down := false

func cancel():
	fingers.clear()
	mouse_down = false
	dragged = false

func reset():
	magnification = 1.0
	pan = Vector2.ZERO
	camera = Transform2D.IDENTITY

func orient(size: Vector2) -> Vector2:
	if size != window_size:
		cancel()
		window_size = size
	var portrait := size.y > size.x
	var landscape := Vector2(size.y,size.x) if portrait else size
	var factor := minf(landscape.x/1280.0,landscape.y/720.0)
	var axis := Vector2.DOWN if portrait else Vector2.RIGHT
	var down := Vector2.LEFT if portrait else Vector2.DOWN
	layout = Transform2D(axis*factor,down*factor,size/2.0-(axis*640+down*360)*factor)
	return landscape/factor

func adjust(factor: float, anchor: Vector2, shift := Vector2.ZERO):
	var old := magnification
	magnification = clampf(old*factor,MIN_SCALE,MAX_SCALE)
	# Keep the hex under the fingers while also following their midpoint.
	pan = anchor-CENTER+shift-(anchor-CENTER-pan)*(magnification/old)
	var limit := CENTER*maxf(0.0,magnification-1.0)
	pan = pan.clamp(-limit,limit)
	camera = Transform2D(Vector2.RIGHT*magnification,Vector2.DOWN*magnification,CENTER*(1-magnification)+pan)

func board_point(p: Vector2) -> Vector2:
	return camera.affine_inverse()*p

func control(i: int, right: float) -> Rect2:
	return Rect2(right-84,258+i*70,76,66)

func button(p: Vector2, right: float) -> bool:
	for i in 3:
		if control(i,right).grow(2).has_point(p):
			if i==1:
				reset()
			else:
				adjust(1.25 if i==0 else 0.8,CENTER)
			return true
	return false

func drag_motion(previous: Vector2, p: Vector2, enabled: bool):
	if not dragged and p.distance_to(start)>12:
		dragged = true
	if enabled and dragged:
		adjust(1.0,previous,p-previous)

# Dispatch a tap only after release. A pinch must never confirm an order.
func input(event: InputEvent, g, enabled: bool):
	if event is InputEventKey:
		if enabled and event.pressed:
			match event.keycode:
				KEY_EQUAL, KEY_PLUS, KEY_KP_ADD: adjust(1.25,CENTER)
				KEY_MINUS, KEY_KP_SUBTRACT: adjust(0.8,CENTER)
				KEY_0, KEY_KP_0: reset()
		return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	var p: Vector2 = layout.affine_inverse()*event.position
	if event is InputEventScreenTouch:
		if event.pressed:
			if fingers.is_empty():
				start = p
				dragged = false
			else:
				dragged = true
			fingers[event.index] = p
		elif fingers.has(event.index):
			fingers.erase(event.index)
			if not event.canceled and not dragged and fingers.is_empty() and p.distance_to(start)<=12:
				g.tap(p)
	elif event is InputEventScreenDrag and fingers.has(event.index):
		var prev: Vector2 = fingers[event.index]
		fingers[event.index] = p
		if fingers.size()==1:
			drag_motion(prev,p,enabled)
		elif fingers.size()==2 and enabled:
			var ids := fingers.keys()
			var other: Vector2 = fingers[ids[1] if ids[0]==event.index else ids[0]]
			var span := prev.distance_to(other)
			if span>4 and p.distance_to(other)>4:
				adjust(p.distance_to(other)/span,(prev+other)/2.0,(p-prev)/2.0)
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				start = p
				dragged = false
				mouse_down = true
			elif mouse_down:
				mouse_down = false
				if not event.canceled and not dragged and p.distance_to(start)<=12:
					g.tap(p)
		elif event.pressed and enabled:
			match event.button_index:
				MOUSE_BUTTON_WHEEL_UP: adjust(1.15,p)
				MOUSE_BUTTON_WHEEL_DOWN: adjust(1.0/1.15,p)
	elif event is InputEventMouseMotion and mouse_down:
		drag_motion(p-layout.affine_inverse().basis_xform(event.relative),p,enabled)
