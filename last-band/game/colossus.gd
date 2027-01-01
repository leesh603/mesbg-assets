extends RefCounted

# Scale belongs to the combatant, not to the board or the HUD viewport.
const SEAT = preload("res://fell_seat.gd")
const TYRANT = "witchking_fellbeast"
const HOOD = "nazgul_fellbeast"
const RIDERS = [TYRANT,HOOD]
const FELL = [TYRANT,HOOD,"fellbeast"]

static func seated(id,on,texture,frame,tint,duel=false,clock=0.0):
	var hood = id==HOOD
	var scale = SEAT.DUEL if duel else SEAT.FIELD
	if hood:scale=SEAT.HOOD_DUEL if duel else SEAT.HOOD_FIELD
	SEAT.draw(on,texture,SEAT.stance(frame),scale,tint,hood,clock)

const GLIDE = 10
const FELL_CELL = Vector2(480,360)
static var mounts = {}
static var reduced: CanvasTexture

# Keep these large textures out of memory until the creature first appears.
static func mount_sheet(id):
	if not mounts.has(id):
		mounts[id] = load("res://flight/%s.png" % id)
	return mounts[id]

# Keep the original pixel grid at 1:1 and above. When reducing the king,
# sample the area of each screen pixel so thin steel edges survive a turn.
static func flight_texture(id, on, zoom):
	var sheet = mount_sheet(id)
	if id != TYRANT or on.get_screen_transform().x.length()*zoom >= 2.94:
		return sheet
	if not reduced:
		reduced = CanvasTexture.new()
		reduced.diffuse_texture = sheet
		reduced.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	return reduced

const WATCHER = "watcher_in_the_water"

static func scale_for(g,art):
	if art==12:return 1.69
	if art==13:return 1.57
	if art<g.ORIGINAL.size():return 1.0
	return g.companies.rows[art-g.ORIGINAL.size()].scale

# Single poses that were painted smaller or larger than the rest of their sheet.
const EVEN = {
	"harding":{4:1.25},"denethor":{4:1.18},"kili":{4:1.1},"goblin_spear":{1:1.15,7:1.22},"golfimbul":{2:1.18,4:1.08,6:1.14,7:1.12},
	"betrayer":{4:1.14,6:1.1},"haleth":{7:1.14},"dark_marshal":{2:1.1,7:1.18},"shadow_lord":{2:1.14,7:1.08},"easterling_warlord":{2:1.1},
	"halbarad_mounted":{2:.88,6:.85},"dragon_knight":{2:.9},"haradrim_raider":{1:1.1,3:1.17},"goblin_bow":{2:.93,3:.94,6:.88},"undying":{6:.9},"variag_horseman":{2:.92}
}

static func even(id,frame):
	return EVEN[id].get(frame,1.0) if EVEN.has(id) else 1.0

static func display_height(g,art):
	if art<g.ORIGINAL.size():
		return g.HEIGHTS[art]+5
	return g.companies.rows[art-g.ORIGINAL.size()].extent

static func flies(g,art):
	return g.companies.kit(art) in g.companies.FLYERS and g.SHOWCASE[art] not in ["glaurung","scatha","cave_drake"]

# One stride is measured in board cells. Keep extension and gathering
# tied to distance, so increasing combat speed cannot slide the feet.
static func stride(g,art):
	var kind = g.companies.kit(art)
	if flies(g,art):return 1.75
	if g.mounted(art):return 1.13 if kind in ["goat","boar","wargRider"] else 1.31
	if g.heavy(art):return 1.49 if kind in ["oak","mammoth","giant"] else 1.26
	if kind in ["wolf","spider","hare"]:return .88
	return clampf(g.HEIGHTS[art]/75.0,.76,1.08)

static func footfall(g,art,step):
	return step/stride(g,art)

# The atlas baseline touches a foot on the upstroke and a wingtip on
# the downstroke. Register the breast in flight only, in sprite pixels.
const EAGLE_LIFT = {
	"thorondor":[-22,0,25], "gwaihir":[-17,0,17], "landroval":[-18,0,18],
	"meneldor":[-15,1,17], "great_eagle":[-16,0,15]
}

# The birds and the ridden mounts stand on their talons between flights.
static func grounded_flyer(g,art):
	return g.SHOWCASE[art] in EAGLE_LIFT or g.SHOWCASE[art] in RIDERS

static func hovers(g,art):
	return flies(g,art) and not grounded_flyer(g,art)

static func travel_frame(g,art,step,progress):
	var pose = walk_frame(g,art,step)
	if not grounded_flyer(g,art):return pose
	var edge = minf(progress,1.0-progress)
	if edge<.04:return 0
	if edge<.09:return 4
	# Clear the ground before the wingtip passes below the talons.
	if edge<.20 and pose==7 and g.SHOWCASE[art] in EAGLE_LIFT:return 6
	return pose

static func flight_offset(g,art,frame):
	if frame not in [1,6,7]:return 0
	var shifts=EAGLE_LIFT.get(g.SHOWCASE[art])
	if not shifts:return 0
	return shifts[0] if frame==1 else (shifts[2] if frame==7 else shifts[1])

# Drawings are trimmed to the lowest foot. Align the shoulders and saddle
# across the long and gathered steps without moving the shadow or hit point.
# Keys are atlas frames, since the original band has the opposite stride order.
const STEP_ORIGINS = {
	"glorfindel_foot": {7:Vector2(3,-4)},
	"glorfindel_mounted": {7:Vector2(0,-4)},
	"warrior_minas_tirith": {7:Vector2(0,-3)},
	"saruman": {7:Vector2(0,-3)},
	"elrohir": {1:Vector2(-1,-8),7:Vector2(1,0)},
	"haldir": {1:Vector2(0,-3)},
	"galadriel": {1:Vector2(0,-3)},
	"elf_spear": {1:Vector2(1,-5)},
	"gil_galad": {1:Vector2(0,-5)},
	"fingolfin": {1:Vector2(4,0),7:Vector2(-2,0)},
	"finrod_felagund": {1:Vector2(4,0)},
	"guthlaf": {1:Vector2(3,0),7:Vector2(-2,0)},
	"numenorean_marshal": {1:Vector2(3,0),7:Vector2(-2,0)},
	"beren": {1:Vector2(3,0),7:Vector2(-2,0)},
	"dalamyr": {1:Vector2(3,0),7:Vector2(-2,0)},
	"aragorn": {1:Vector2(2,0),7:Vector2(-1,0)},
	# Register shoulder or saddle heights, never the spear tip or flag.
	"uruk_sapper": {1:Vector2(0,-4)},
	"troll_shaman": {1:Vector2(-3,-5),7:Vector2(2,0)},
	"suladan": {1:Vector2(-2,-4),7:Vector2(3,0)},
	"warg_alpha": {1:Vector2(-2,-4),7:Vector2(1,0)},
	"halbarad": {1:Vector2(4,-3),7:Vector2(-1,0)},
	"stone_troll": {1:Vector2(-3,-2),7:Vector2(2,0)},
	"dead_soldier": {1:Vector2(-1,-2),7:Vector2(2,0)},
	"dwimmerlaik": {1:Vector2(3,-1),7:Vector2(-2,0)},
	"turgon": {1:Vector2(3,0),7:Vector2(-1,0)},
	"black_guard": {1:Vector2(0,-2)},
	"orc_sword": {7:Vector2(0,-3)},
	"orc_spearman": {1:Vector2(0,-2)},
	"warg_rider": {7:Vector2(0,-2)}
}

static func step_offset(g,art,frame,face):
	var shifts = STEP_ORIGINS.get(g.SHOWCASE[art])
	if shifts:
		var pivot = shifts.get(frame,Vector2.ZERO)
		return Vector2(pivot.x*face,pivot.y)
	return Vector2(0,flight_offset(g,art,frame))

# At high magnification or close to a landing there may be less than
# a full wing beat of clearance. Keep the low wing above its shadow.
static func travel_offset(g,art,frame,face,scale,lift):
	var offset = step_offset(g,art,frame,face)*scale
	if g.SHOWCASE[art] in EAGLE_LIFT:
		offset.y = minf(offset.y,.95*lift)
	return offset

static func walk_frame(g,art,step):
	var phase=fposmod(footfall(g,art,step),1.0)
	if g.SHOWCASE[art] in FELL:
		return [1,GLIDE,7,GLIDE][int(phase*4)]
	if g.SHOWCASE[art] in EAGLE_LIFT:
		return [1,6,7,6][int(phase*4)]
	if flies(g,art):return 7 if phase<.42 else 1
	# In band.png the collected pose comes first. Never repack the
	# approved strips to change the stride or the moment of lift.
	var extended=7 if art<g.ORIGINAL.size() else 1
	var collected=8-extended
	if g.mounted(art):return collected if phase<.23 or phase>.77 else extended
	if g.heavy(art):return extended if phase<.65 else collected
	return extended if phase<.53 else collected

# The gallery magnifies each step. Complete whole strides before the
# strike, using the same contact beats for the footsteps and the sprite.
static func preview_strides(g,art):
	if g.mounted(art) or g.heavy(art) or flies(g,art):return 2
	return 3 if stride(g,art)<.9 else 2

static func float_height(g,art,step,distance):
	var phase=step/distance
	if flies(g,art):
		var peak = 87 if g.companies.kit(art)=="wyvern" else 65
		var edge = .08 if grounded_flyer(g,art) else 0.0
		var amount = smoothstep(edge,.36,phase)*(1-smoothstep(.61,1-edge,phase))
		return (peak+sin(step*3.6)*3)*amount
	if g.SHOWCASE[art]==WATCHER:return 0.0
	var gait = fposmod(footfall(g,art,step),1)
	if g.mounted(art):
		# Coat and saddle move together. Four hooves off the ground only
		# around the extended pose, then a short, quiet landing.
		return 3.0*smoothstep(.21,.46,gait)*(1-smoothstep(.57,.84,gait))
	if g.heavy(art):return 1.5*smoothstep(.27,.67,gait)*(1-smoothstep(.73,.96,gait))
	return 1.4*(1-cos(gait*TAU))*.5

# Start and end of the burning edge in the full-size 480 x 360 cells.
const FLAMES = [
	Vector4(292,139,363,73),Vector4(306,134,367,89),Vector4(363,185,443,184),
	Vector4(261,145,328,110),Vector4(311,236,386,213),Vector4(188,76,284,45),
	Vector4(341,198,418,257),Vector4(305,132,360,92),Vector4(222,84,290,44),
	Vector4.ZERO,Vector4(304,136,362,92)
]

const FIRE_EDGE = [Color("ffef97"),Color("ffbc35"),Color("fe7218"),Color("e44713")]

# Match the short, irregular beat of pixel fire to real time, not 3x turns.
# On the raised blade the fire climbs the left edge rather than the tip.
static func burn(on,clock,frame,tint,scale):
	if frame==9:return
	var line = FLAMES[frame]
	var start = SEAT.rider(frame,Vector2(line.x,line.y),scale)
	var end = SEAT.rider(frame,Vector2(line.z,line.w),scale)
	var outward = start.direction_to(end).orthogonal()
	var tick = floorf(clock*14.0)
	var wind = Vector2(-1.0,-.2) if frame in [1,7,GLIDE,2] else Vector2(-.28,-.75)
	var origin = Vector2(80,114)
	for i in 6:
		var phase = tick*.62+4.13*i
		var p = start.lerp(end,(i+.51+.16*sin(phase*.61))/6.0)
		var length = 4.5+3.0*sin(phase)+2.1*sin(phase*.59)
		if frame in [5,8]:length+=2.6
		length *= scale
		for j in 4:
			var k = j/3.0
			var point = p+outward*(1+k*length)+wind*k*k*length*.7
			point.x += sin(phase+k*3)*k*1.9
			var width = (4-j*.67)*scale
			var color = FIRE_EDGE[j]*tint
			color.a = (.89-.14*j)*tint.a
			on.draw_rect(Rect2((point-Vector2.ONE*width*.5).round()/3-origin,Vector2.ONE*width/3),color)
		var t = fposmod(tick*.071+i*.382,1.0)
		var ash = p+outward*(4+t*6)+wind*13*t-Vector2(0,t*t*12)
		on.draw_rect(Rect2(ash.round()/3-origin,Vector2(.65,.95)),Color(Color("ffbf50")*tint,(1-t)*tint.a))

# The fixed waterline keeps the watcher anchored during its wind-up.
static func wave(clock,frame):
	if frame==0:
		return [0,1,7,4,7,1][int(clock/.19)%6]
	if frame in [1,7]:
		return [1,7,4,0][int(clock/.105)%4]
	return frame

static func eddy(g,at,radius,t,alpha):
	if alpha<=0:return
	for side in [-1,1]:
		var last = at+Vector2(radius,0)
		for j in range(1,27):
			var a = j*PI/26.0
			var p = at+Vector2(radius*cos(a),radius*.21*sin(a)*side+sin(a*5+t)*1.5)
			if (j+int(t*2)+side)%7<5:
				g.pixel_streak(last.round(),p.round(),Color(Color("5eeaff") if side==1 else Color("8763eb"),alpha),2)
			last = p

static func breach(g,at,t):
	var k = t-g.CONTACT+.04
	if k<0 or k>.48:return
	eddy(g,at,14+76*sqrt(k*2),k*15,(1-k*2)*.88)
	for i in 34:
		var a = i*2.399963
		var age = k-(i%6)*.013
		if age<0:continue
		var speed = 110+(i*31)%170
		var velocity = Vector2(cos(a)*(70+i%4*46),-speed)
		var point = at+velocity*age+Vector2(0,age*age*566+sin(a)*7)
		if point.y>at.y+11:continue
		var col = [Color("f4ffff"),Color("69e4ff"),Color("3b87ed"),Color("a682ff")][i%4]
		var tail = (velocity+Vector2(0,age*1132))*.027
		g.pixel_streak(point.round(),(point-tail).round(),Color(col,1-smoothstep(.28,.47,k)),2+i%3)

# Three progressively shorter drawings sink into the same horizontal water line.
static func sink(g,art,ground,face,age,tint):
	# Finish on the painted whirlpool, keeping the waterline fixed.
	var frame=3 if age<.20 else (6 if age<.38 else 9)
	g.pose(art,frame,ground,face,tint,scale_for(g,art))
	eddy(g,ground,124-age*72,age*10,tint.a)
	breach(g,ground,age+.05)

static func ash(g,at,h,fire,t,alpha):
	for i in 32:
		var q=clampf((t-(i%4)*.025)*1.8,0,1)
		var origin=Vector2(sin(i*17.54)*h*.28,-fposmod(i*.738,1)*h*.54)
		var travel=Vector2(q*q*42+sin(q*4+i)*8,-q*h*.53)
		var p=(at+origin+travel).round()
		var c=Color("ffb649") if fire else Color("a591c2")
		if i%4==0:c=Color("151424")
		g.draw_rect(Rect2(p,Vector2.ONE*(2+i%4)),Color(c,alpha*sin(q*PI)))

static func attack(art,t,g):
	var id = g.SHOWCASE[art]
	if id==WATCHER:
		if t>=.80:return 0
		return 4 if t<.12 else (5 if t<.365 else (2 if t<.54 else (3 if t<.68 else 6)))
	if id in FELL:
		if t>=.80:return 0
		return 5 if t<.29 else (2 if t<.55 else 6)
	var k = g.companies.kit(art)
	if k in ["spider","wolf","bat","eagle","bear"]:
		return 4 if t<.10 else (5 if t<.27 else (2 if t<.48 else (6 if t<.66 else 0)))
	if g.heavy(art):
		return 5 if t<.31 else (2 if t<.53 else (6 if t<.79 else 0))
	if k in g.companies.POLES or g.mounted(art):
		return 5 if t<.245 else (2 if t<.49 else (6 if t<.67 else 0))
	return 0 if t<.08 else (5 if t<.29 else (2 if t<.48 else (6 if t<.68 else 0)))

# Map actual ground distance to whole painted strides. A mount always comes
# down on collected feet. Wings finish on the glide, never mid-downstroke.
# Pick the number of complete painted strides once at departure. Changing
# speed in flight must not rewind a foot or skip to another wing pose.
static func stride_count(g,art,cells,duration,speed):
	var natural = maxi(1,roundi(cells/stride(g,art)))
	var minimum = .20 if flies(g,art) else (.16 if g.mounted(art) or g.heavy(art) else .135)
	var visible = maxi(1,roundi(duration/(minimum*maxf(speed,1))))
	return mini(natural,visible)

static func route_step(g,art,travel,cells,count=0):
	var length = stride(g,art)
	var cycles = count if count>0 else maxi(1,roundi(cells/length))
	var phase = clampf(travel/maxf(cells,.001),0,1)*cycles
	if g.SHOWCASE[art] in FELL or g.SHOWCASE[art] in EAGLE_LIFT:
		phase += .375
	elif g.heavy(art) and not g.mounted(art) and not flies(g,art):
		phase += .84
	return phase*length

static func route_lift(g,art,travel,cells,step):
	if cells<=0:return 0.0
	var t = clampf(travel/maxf(.001,cells),0.0,1.0)
	if flies(g,art):
		return float_height(g,art,travel,cells)*lerpf(.68,1.0,smoothstep(0,3,cells))
	var height = float_height(g,art,step,cells)
	return height*smoothstep(0,.12,t)*(1-smoothstep(.88,1,t))

static func route_beat(g,art,travel,cells,count=0):
	var step = route_step(g,art,travel,cells,count)
	var cycle = footfall(g,art,step)
	# Hooves touch down just before the next step.
	return floori(cycle+(.16 if g.mounted(art) else 0.0))
