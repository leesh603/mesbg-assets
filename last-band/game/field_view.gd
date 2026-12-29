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
var base := Transform2D.IDENTITY # the player's own view
var lens := Transform2D.IDENTITY # what the director lays over it
var window_size := Vector2.ZERO
var fingers := {}
var start := Vector2.ZERO
var dragged := false
var mouse_down := false
var touch := false # fingers seen: pinch replaces the zoom buttons
var ordering := false # dragging the acting fighter instead of the map
var held := 0.0
var goal_size := 1.0
var goal_pan := Vector2.ZERO
var gliding := false
var drift := Vector2.ZERO

func cancel():
	fingers.clear()
	mouse_down = false
	dragged = false
	ordering = false
	held = 0.0

func reset():
	magnification = 1.0
	pan = Vector2.ZERO
	base = Transform2D.IDENTITY
	lens = Transform2D.IDENTITY
	camera = Transform2D.IDENTITY
	gliding = false
	drift = Vector2.ZERO

func down() -> bool:
	return mouse_down or not fingers.is_empty()

func place():
	var limit := CENTER*maxf(0.0,magnification-1.0)
	pan = pan.clamp(-limit,limit)
	base = Transform2D(Vector2.RIGHT*magnification,Vector2.DOWN*magnification,CENTER*(1-magnification)+pan)
	camera = lens*base

# Buttons and the camera that follows the fight move smoothly. Fingers move it at once.
func glide_to(size: float, point: Vector2):
	goal_size = clampf(size,MIN_SCALE,MAX_SCALE)
	var limit := CENTER*maxf(0.0,goal_size-1.0)
	goal_pan = (-(point-CENTER)*goal_size).clamp(-limit,limit)
	gliding = true
	drift = Vector2.ZERO

# Bring a board point into view only when it is near or past the edge.
func look(point: Vector2):
	if magnification<1.05 or down():
		return
	var seen := base*point
	if not Rect2(330,210,620,270).has_point(seen):
		glide_to(magnification,point)

func glide(delta: float):
	if down():
		held += delta
		gliding = false
		return
	if gliding:
		var k := 1.0-exp(-delta*9.0)
		magnification = lerpf(magnification,goal_size,k)
		pan = pan.lerp(goal_pan,k)
		if absf(magnification-goal_size)<.004 and pan.distance_to(goal_pan)<.6:
			magnification = goal_size
			pan = goal_pan
			gliding = false
		place()
	elif drift.length()>8:
		pan += drift*delta
		drift *= exp(-delta*5.5)
		place()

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
	gliding = false
	place()

func board_point(p: Vector2) -> Vector2:
	return camera.affine_inverse()*p

func control(i: int, right: float) -> Rect2:
	return Rect2(right-74,270+i*62,64,56)

# With touch only a way back to full view is needed, and only once zoomed.
func shown(i: int) -> bool:
	return absf(magnification-1.0)>.03 if i==1 else not touch

func button(p: Vector2, right: float) -> bool:
	for i in 3:
		if shown(i) and control(i,right).grow(3).has_point(p):
			if i==1:
				glide_to(1.0,CENTER)
			else:
				glide_to(magnification*(1.35 if i==0 else 1/1.35),board_point(CENTER))
			return true
	return false

func press(p: Vector2, g):
	start = p
	dragged = false
	held = 0.0
	drift = Vector2.ZERO
	ordering = g.can_order(p)
	g.hud.touch = p

func move(previous: Vector2, p: Vector2, enabled: bool, g):
	if not dragged and p.distance_to(start)>12:
		dragged = true
		g.hud.touch = null
	if not enabled or not dragged:
		return
	if ordering:
		g.order_to(board_point(p))
	else:
		adjust(1.0,previous,p-previous)
		drift = drift.lerp((p-previous)*60.0,.35)

func release(p: Vector2, g, canceled: bool):
	g.hud.touch = null
	if ordering and dragged:
		ordering = false
		g.order_done(canceled)
		drift = Vector2.ZERO
		return
	ordering = false
	if not canceled and not dragged and p.distance_to(start)<=12:
		g.hud.struck(p)
		g.tap(p)

# Dispatch a tap only after release. A pinch must never confirm an order.
func input(event: InputEvent, g, enabled: bool):
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if enabled:
				match event.keycode:
					KEY_EQUAL, KEY_PLUS, KEY_KP_ADD: glide_to(magnification*1.35,board_point(CENTER))
					KEY_MINUS, KEY_KP_SUBTRACT: glide_to(magnification/1.35,board_point(CENTER))
					KEY_0, KEY_KP_0: glide_to(1.0,CENTER)
			g.hud.key(event.keycode)
		return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	var p: Vector2 = layout.affine_inverse()*event.position
	if event is InputEventScreenTouch:
		touch = true
		if event.pressed:
			if fingers.is_empty():
				press(p,g)
			else:
				dragged = true
				if ordering:
					ordering = false
					g.order_done(true)
				g.hud.touch = null
				drift = Vector2.ZERO
			fingers[event.index] = p
		elif fingers.has(event.index):
			fingers.erase(event.index)
			if fingers.is_empty():
				release(p,g,event.canceled)
	elif event is InputEventScreenDrag and fingers.has(event.index):
		var prev: Vector2 = fingers[event.index]
		fingers[event.index] = p
		if fingers.size()==1:
			move(prev,p,enabled,g)
		elif fingers.size()==2 and enabled:
			var ids := fingers.keys()
			var other: Vector2 = fingers[ids[1] if ids[0]==event.index else ids[0]]
			var span := prev.distance_to(other)
			if span>4 and p.distance_to(other)>4:
				adjust(p.distance_to(other)/span,(prev+other)/2.0,(p-prev)/2.0)
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				mouse_down = true
				press(p,g)
			elif mouse_down:
				mouse_down = false
				release(p,g,event.canceled)
		elif event.pressed and enabled:
			match event.button_index:
				MOUSE_BUTTON_WHEEL_UP: adjust(1.15,p)
				MOUSE_BUTTON_WHEEL_DOWN: adjust(1.0/1.15,p)
				MOUSE_BUTTON_RIGHT: g.cancel_order()
	elif event is InputEventMouseMotion:
		g.hud.hover = p
		if mouse_down:
			move(p-layout.affine_inverse().basis_xform(event.relative),p,enabled,g)
