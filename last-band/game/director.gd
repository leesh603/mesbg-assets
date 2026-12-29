extends RefCounted
# The camera of a fight: it leans in on a duel, closer for heroes, charges and kills, and goes back for the next order.
# It lies over the player's own zoom (field_view) and never changes that.
const REST = 1.0
const HOLD = .30 # it lingers a little, so two blows in a row do not pump the view
var g
var size := 1.0
var focus := Vector2(640,360)
var cues := {} # somebody asked for a look at a place: {at,point,size,long}
var since := 9.0

func on(): return g.run.state.get("camera",true)
func cue(point,size_=1.35,long=.9):
	cues = {at=g.clock,point=point,size=size_,long=long}

func reset():
	size = 1.0
	cues = {}
	since = 9.0

# What the moment asks for: [size, board point], or nothing.
func wish():
	if not on() or g.showcase_index>=0 or g.side>=0 or g.outcome or g.run.screen!="":
		return null
	if cues:
		if g.clock-cues.at<cues.long:
			return [cues.size,cues.point]
		cues = {}
	if g.phase not in ["strike","hit","might","shield"] or not g.target or not g.result:
		return null
	var a = g.pos(g.current.cell)-Vector2(0,g.height(g.current)*.45)
	var b = g.pos(g.target.cell)-Vector2(0,g.height(g.target)*.45)
	var grave = g.current.hero or g.target.hero or g.current.charge or g.target.leader or maxi(g.current.mm,g.target.mm)>=60
	var near = 1.42 if grave else 1.26
	var victim = g.current if g.result.counter else g.target
	var last = g.phase=="hit" and victim.hp<=0
	if last:
		near += .22 if grave else .10
		a = a.lerp(b if victim==g.target else a,.55)
		b = b if victim==g.target else a
	# Hurried battles keep to the moments that count.
	if g.speed>1 or g.rushing:
		if not (last and grave) and g.phase not in ["might","shield"]:
			return null
		near = minf(near,1.35)
	# Both of them stay in sight, whatever flies between.
	var gap = (b-a).abs()*g.field.magnification
	near = minf(near,minf(760.0/maxf(1,gap.x+190),400.0/maxf(1,gap.y+150)))
	return [maxf(1.0,near),(a+b)/2] if near>1.03 else null

func step(delta):
	var aim = wish()
	since = 0.0 if aim else since+delta
	var room = clampf(2.1/g.field.magnification,1.0,1.7)
	if aim and not g.field.down():
		var k = 1.0-exp(-delta*(9.0 if aim[0]>size else 5.0))
		if size<1.02:
			focus = g.field.base*aim[1]
		size = lerpf(size,minf(aim[0],room),k)
		focus = focus.lerp(g.field.base*aim[1],1.0-exp(-delta*7.0))
	elif since>HOLD or g.field.down() or g.phase=="ready" and not g.current.evil and not g.hands_off():
		size = lerpf(size,1.0,1.0-exp(-delta*7.0))
		if size<1.004:
			size = 1.0
	var H = g.hud
	var box = Rect2(H.L,H.T,H.R-H.L,H.B-H.T)
	var shift = box.get_center()-focus*size
	# The edge of the ground is never pulled into view.
	shift.x = clampf(shift.x,box.end.x*(1-size),box.position.x*(1-size))
	shift.y = clampf(shift.y,box.end.y*(1-size),box.position.y*(1-size))
	g.field.lens = Transform2D(Vector2.RIGHT*size,Vector2.DOWN*size,shift if size>1 else Vector2.ZERO)
	g.field.place()
