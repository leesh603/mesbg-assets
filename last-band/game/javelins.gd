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
		r.alert = "사냥활을 먼저 해제하세요"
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

# Coordinate the planted hooves in the three atlas cells. Feet are the
# pivot even when a rider twists to launch above the shield.
const RIDERS = preload("res://throwing_riders.png")
const FOOT = preload("res://throwing_foot.png")
const ANCHORS = [
	[Vector2(246,434),Vector2(240,434),Vector2(234,434)],
	[Vector2(256,440),Vector2(249,440),Vector2(241,440)],
	[Vector2(261,435),Vector2(260,435),Vector2(194,435)],
	[Vector2(261,434),Vector2(260,434),Vector2(194,434)]
]
const HEIGHT = [362,375,330,328]

static func draw(on,id,height,t,tint):
	var i = MEN.find(id)
	var frame = 0 if t<.045 or t>=.53 else (1 if t<.20 else 2)
	var factor = float(height)/HEIGHT[i]
	var cell = Vector2(512,512)
	var source = cell * (float(RIDERS.get_width())/1536.0)
	var region = Rect2(Vector2(frame,i%2)*source,source)
	var rect = Rect2(-ANCHORS[i][frame]*factor,cell*factor)
	on.draw_texture_rect_region(RIDERS if i<2 else FOOT,rect,region,tint)

# Leaf-shaped iron point, bound grip and a brass ferrule. The tip follows
# the tangent to the arc and reaches the target precisely on contact.
static func flight(g,on,start,end,t,missed,k):
	if t<g.LOOSE or t>=g.CONTACT:return
	var f = (t-g.LOOSE)/(g.CONTACT-g.LOOSE)
	var delta = end-start
	if missed:delta += delta.normalized()*54+Vector2(0,27)
	var arc = minf(34,delta.length()*.105)
	var dir = (delta-Vector2(0,4*arc*(1-2*f))).normalized()
	var tip = start+delta*f-Vector2(0,4*arc*f*(1-f))+dir*27*k*(1-f)
	on.draw_set_transform(tip.round(),dir.angle(),Vector2.ONE*k)
	on.draw_rect(Rect2(-68,-2,58,4),Color("201311"))
	on.draw_rect(Rect2(-67,-1,57,2),Color("995427"))
	on.draw_rect(Rect2(-66,-1,54,1),Color("e9af62"))
	for x in [-66,-19,-16]:on.draw_rect(Rect2(x,-2,2,4),Color("f9cd64"))
	on.draw_colored_polygon(PackedVector2Array([Vector2(-14,0),Vector2(-10,-4),Vector2(1,0),Vector2(-10,4)]),Color("211923"))
	on.draw_colored_polygon(PackedVector2Array([Vector2(-13,0),Vector2(-10,-3),Vector2.ZERO,Vector2(-10,3)]),Color("979599"))
	on.draw_colored_polygon(PackedVector2Array([Vector2(-13,0),Vector2(-10,-3),Vector2.ZERO]),Color("fff4d2"))
	on.draw_set_transform(Vector2.ZERO)

const RUN = preload("res://throwing_run.png")
# The flying hooves cross the nominal 384-pixel rows. Use the actual
# gutters and register each pair at the saddle or the runner's hips.
const TOP = [32,396,788,1148]
const SOLE = [387,770,1132,1510]
const HIP = [[283,779],[285,792],[280,769],[280,767]]
static func run(on,id,height,frame,tint):
	var i = MEN.find(id)
	var col = int(frame==7)
	var pad = Vector2(238 if i!=1 else 248,SOLE[i]-TOP[i])
	var rect = Rect2(Vector2(HIP[i][col],SOLE[i])-pad,Vector2(2*pad.x,pad.y+3))
	var scale = float(height)/HEIGHT[i]
	var dest = Rect2(-pad*scale,rect.size*scale)
	var ratio = float(RUN.get_height())/1536
	on.draw_texture_rect_region(RUN,dest,Rect2(rect.position*ratio,rect.size*ratio),tint)
