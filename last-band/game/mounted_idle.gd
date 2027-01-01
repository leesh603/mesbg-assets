extends RefCounted

# Local coordinates in the painted 160 x 120 cell, measured from the feet.
# The saddle carries the rider, shield overlays and weapon together. A second
# pivot at the withers lets the mount look down without moving the rider.
const LOW = ["wargRider","goat","boar"]
const SPEARS = ["rohan_rider","sons_of_eorl","rohan_royal_guard_mounted",
	"eorl_the_young","eorl_the_young_mounted","eomund","rohan_redshield",
	"dol_amroth_knight","dunhere_mounted","morgul_knight","black_numenorean_mounted",
	"elf_knight","elven_lancer","galadhrim_knight","gil_galad_mounted",
	"celegorm_mounted","dead_rider","arnor_knight","easterling_kataphrakt"]
const SLOPE = ["imrahil_mounted","eomer","sons_of_eorl","gil_galad_mounted","elven_lancer"]
const NO_TAIL = ["cart","hare","boar","goat","camel","wargRider"]
# These guards actually stand or kneel on the ground. Keep their painted
# sword, lowered lance or crouch. The rest are running blocks.
const PLANTED = [
	"glorfindel_mounted","dol_amroth_knight","imrahil_mounted","sons_of_eorl",
	"rohan_royal_guard_mounted","dunhere_mounted","gamling_mounted","guthlaf_mounted",
	"rohan_redshield","morgul_knight","black_numenorean_mounted","mouth_of_sauron",
	"elven_lancer","galadhrim_knight","thranduil_mounted","fingon_mounted",
	"turgon_mounted","feanor_mounted","haradrim_raider","witchking_mounted",
	"witchking_mounted_sheet","nazgul_mounted","elendil_mounted","arvedui_mounted",
	"arathorn_mounted","halbarad_mounted","arnor_knight","dead_rider","forsaken_mounted",
	"beleg_mounted","easterling_kataphrakt","easterling_mounted_archer","tuor_mounted",
	"numenorean_knight","anarion_mounted"
]

static func painted_guard(id,kit):
	return id in PLANTED or kit in LOW or kit in ["camel","cart","hare"] or id=="warg_rider"

var triangles = PackedInt32Array()
const COLS = 8

func _init():
	for row in 6:
		for col in COLS-1:
			var a = row*COLS+col
			triangles.append_array(PackedInt32Array([a,a+1,a+COLS,a+1,a+COLS+1,a+COLS]))

# A short dip, pause and longer lift. Keep the crest and tail on separate
# clocks so a file of identical horses never nods in unison, even at 3x.
static func beat(t,period,down,hold,up):
	var f = fposmod(t,period)
	return smoothstep(0,down,f)-smoothstep(down+hold,down+hold+up,f)

static func motion(now,index,art,kit,guard):
	var seed = index*2.39996+art*.741
	var low = kit in LOW or art==11
	var phase = now*(1.64+.17*sin(seed)) + seed
	var breath = sin(phase)+.15*sin(2*phase-.81)
	var nod = beat(now+seed,6.7+.9*sin(2*seed),.46,.11,.74)
	var swish = beat(now+seed*1.37,4.8+.6*cos(seed),.29,.04,.52)
	var rise = (.59*breath+.21*sin(phase*1.65-.4))*(.68 if guard else 1.0)
	var angle = (.014*sin(phase-.87)+.089*nod)*(.46 if guard else 1.0)
	if low: angle *= .71
	if kit=="camel": angle *= .64
	if kit in ["cart","hare"]:return Vector3.ZERO
	var tail = 0.0 if kit in NO_TAIL or art==11 else .18*swish+.012*sin(phase+.72)
	return Vector3(rise,angle,tail)

# Turn the torso about the saddle. Attachments use this exact transform.
# Banners stay nearly vertical. The forward seats start over the reins.
static func seat(id,kit,guard,rise,spear=false):
	if guard and not spear and painted_guard(id,kit):return Transform2D(0,Vector2(0,-rise))
	var short_mount = kit in LOW or id=="warg_rider"
	var hip = Vector2(-5,-39 if short_mount else -49)
	var lean = .09
	if id in ["gamling_mounted","guthlaf_mounted","halbarad_mounted","camel_rider","undying_mounted"]:
		lean = .018
	elif short_mount or id in ["hera_mounted","thranduil_mounted","rohan_outrider","eowyn_mounted","mouth_of_sauron"]:
		lean = .04
	elif kit in ["knight","horseBow","lancer"] or id in SPEARS:lean = .117
	var angle = lean*(1.95 if guard else 1.0)
	var drop = (1.7 if short_mount else 2.7) if guard else 0.0
	return Transform2D(angle,hip-hip.rotated(angle)+Vector2(0,drop-rise))

func draw(on,texture,dest,src,tint,motion,id,kit,guard,spear,level=false):
	if motion==Vector3.ZERO:
		on.draw_texture_rect_region(texture,dest,src,tint)
		return
	var short_mount = kit in LOW or id=="warg_rider"
	var shoulder = Vector2(12,-35 if short_mount else -50)
	var lowered = .025 if short_mount or kit=="camel" else (.16 if guard else .047)
	var painted = guard and painted_guard(id,kit) and not spear
	if painted or level:lowered = 0
	var head = Transform2D(motion.y+lowered,shoulder-Vector2(0,motion.x))
	var rider = Transform2D(0,Vector2(0,-motion.x)) if level else seat(id,kit,guard,motion.x,spear)
	var tail_root = Vector2(-29,-41)
	var tail = Transform2D(motion.z,tail_root)
	var points = PackedVector2Array()
	var uv = PackedVector2Array()
	var extent = texture.get_size()
	# Put the top of the neck BELOW the lance or javelin. In guard,
	# the rider is forward above the reins, so keep the join lower.
	var pole = id in SPEARS or id in SLOPE or spear
	var brow = -46 if spear or id in SLOPE else -48
	var slope = .42 if spear or id in SLOPE else .68
	var tack = spear or id in ["theoden","eomer","theodred","boromir_mounted","erkenbrand_mounted","isildur_mounted","earnur_mounted","arvedui_mounted","thrydan_mounted","hera_mounted"]
	var cols = [dest.position.x,-42,-32,-24,17 if tack else 10,27 if tack else 24,39,dest.end.x]
	for row in 7:
		for col in COLS:
			var x = cols[col]
			var cut = brow-slope*clampf(x,0,46) if pole else -87.0
			if short_mount or painted:cut = -56.0

			if id=="thranduil_mounted" and not painted:cut = -107.0
			cut = clampf(cut,dest.position.y+1,-51)
			var y = [dest.position.y,cut,cut+7,-32,-23,-13,dest.end.y][row]
			var p = Vector2(x,y)
			uv.append((src.position+(p-dest.position)/dest.size*src.size)/extent)
			# Open the stance a little below the knees. Keep the exact
			# same hoof positions while breathing, nodding and bracing.
			var leg = p
			if not painted and not short_mount and kit!="camel":
				var width = smoothstep(2,17,absf(x))
				leg.x += signf(x)*width*(3.5 if x<0 else 2.0)
			if row>=5:
				p = leg
			elif row==4:
				p = p.lerp(leg,.34)-Vector2(0,motion.x*.36)
			else:
				var upper = rider*p
				if row==3:
					upper = (p-Vector2(0,motion.x)).lerp(upper,.15)
				if col>=5 and row>=2:
					var weight = (.28 if tack else .6) if col==5 else 1.0
					upper = upper.lerp(head*(p-shoulder),weight)
				if col<=2 and row in [2,3]:
					upper = upper.lerp(p-Vector2(0,motion.x),.80 if row==3 else .5)
				p = upper
			if col<=2 and row in [3,4] and motion.z!=0:
				p = p.lerp(tail*(p-tail_root),.26 if col==2 else 1.0)
			points.append(p)
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(),triangles,points,
		PackedColorArray([tint]),uv,PackedInt32Array(),PackedFloat32Array(),texture.get_rid())
