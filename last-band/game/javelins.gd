extends RefCounted

const PRICE = 20
const REACH = 4
const MEN = ["eomer","rohan_royal_guard_mounted","eomer_foot","rohan_royal_guard"]

static func active(m):
	return m.id in MEN and m.get("javelin",false)

# A permanent per-member option. It stays with the owner across a dismount.
static func toggle(r,m):
	if m.id not in MEN:return
	if not active(m) and "hunting_bow" in m.gear:
		r.alert = "사냥활 해제 필요"
		return
	if not m.get("owns_javelin",false):
		if r.state.gold<PRICE:
			r.alert = "금화 부족"
			return
		r.state.gold -= PRICE
		m.owns_javelin = true
	m.javelin = not active(m)
	r.save()

static func arm(u,id):
	u.javelin = true
	u.bow = true
	u.shootValue = 3 if id.begins_with("eomer") else 4
	u.reach = REACH
	u.shootRange = REACH*120

# The entire equipped action set is separate from the sword sheets.
const SHEET = preload("res://rohan_javelins.png")
const CELL = Vector2(288,224)
const PIVOT = Vector2(144,208)
const TALL = 184.0
enum { READY, LIFT, AIM, RELEASE, THRUST, HIT, BLOCK, DOWN, STRIDE, GATHER }
# Indexed by the battle renderer's ten pose numbers.
const ACTION = [READY,STRIDE,THRUST,HIT,BLOCK,LIFT,READY,GATHER,AIM,DOWN]
# Actual fingertips in the release painting, relative to planted feet.
const HAND = [Vector2(76,-145),Vector2(72,-149),Vector2(104,-139),Vector2(104,-135)]
const EXTEND = .155
const LENGTH = [122,118,155,153]

static func pose_index(frame,cast_time):
	if cast_time<0 or frame in [3,4,9]:return ACTION[frame]
	if cast_time<.073:return LIFT
	if cast_time<EXTEND:return AIM
	if cast_time<.52:return RELEASE
	return READY

static func draw(on,id,height,column,tint,saddle=null,ride=Vector3.ZERO,braced=false):
	var scale = float(height)/TALL
	var source = Rect2(Vector2(column,MEN.find(id))*CELL,CELL)
	var dest = Rect2(-PIVOT*scale,CELL*scale)
	if ride==Vector3.ZERO:
		on.draw_texture_rect_region(SHEET,dest,source,tint)
	else:
		saddle.draw(on,SHEET,dest,source,tint,ride,id,"rider",braced,true)

# Clipped squad and shop cards use the same ready drawing as the field.
static func card(on,id,height,base,box,tint):
	var k = height/TALL
	var all = Rect2(base-PIVOT*k,CELL*k)
	var dest = all.intersection(box) if box.has_area() else all
	if not dest.has_area():return
	var offset = Vector2(0,MEN.find(id))*CELL+(dest.position-all.position)/k
	on.draw_texture_rect_region(SHEET,dest,Rect2(offset,dest.size/k),tint)

# At fast-forward never skip the handoff to the projectile or the flight.
# Only the thrower's anticipation and flight are paced. Damage stays at CONTACT.
static func advance(dt,step,t,loose,contact):
	var limited = minf(step,dt*(.78 if step<=dt else 1.36))
	var edge = EXTEND if t<EXTEND else (loose if t<loose else contact)
	return minf(minf(limited,.047),edge-t)

static func hand(id,feet,face,height):
	return feet+HAND[MEN.find(id)]*Vector2(face,1)*height/TALL

# Move the grip, then pivot the weapon around it so that its point meets
# the chest on contact, even when the target is above or behind the rider.
static func path(start,end,f,missed,length):
	var delta = end-start
	if missed:delta += delta.normalized()*54+Vector2(0,27)
	var arc = minf(42,delta.length()*.18)
	var direction = (delta-Vector2(0,4*arc*(1-2*f))).normalized()
	var tip = start+delta*f-Vector2(0,4*arc*f*(1-f))+direction*length*.68*(1-f)
	return [tip,direction]

static func flight(g,on,id,start,end,t,missed,height):
	if t<EXTEND or t>=g.CONTACT:return
	# The shaft stays in the outstretched hand until the release cue.
	var f = maxf(0.0,(t-g.LOOSE)/(g.CONTACT-g.LOOSE))
	var length = LENGTH[MEN.find(id)]*height/TALL
	var p = path(start,end,f,missed,length)
	var k = length/68.0
	on.draw_set_transform(p[0].round(),p[1].angle(),Vector2(k,maxf(.90,k)))
	# A short wind trace behind the ferrule, never a second weapon.
	for j in 3:
		on.draw_rect(Rect2(-76-j*7,0,6,1),Color(1,.87,.62,(.77-.19*j)*sin(PI*f)))
	on.draw_rect(Rect2(-68,-2,58,4),Color("201311"))
	on.draw_rect(Rect2(-67,-1,57,2),Color("995427"))
	on.draw_rect(Rect2(-66,-1,54,1),Color("e9af62"))
	for x in [-66,-19,-16]:on.draw_rect(Rect2(x,-2,2,4),Color("f9cd64"))
	on.draw_colored_polygon(PackedVector2Array([Vector2(-14,0),Vector2(-10,-4),Vector2(1,0),Vector2(-10,4)]),Color("211923"))
	on.draw_colored_polygon(PackedVector2Array([Vector2(-13,0),Vector2(-10,-3),Vector2.ZERO,Vector2(-10,3)]),Color("979599"))
	on.draw_colored_polygon(PackedVector2Array([Vector2(-13,0),Vector2(-10,-3),Vector2.ZERO]),Color("fff4d2"))
	on.draw_set_transform(Vector2.ZERO)
