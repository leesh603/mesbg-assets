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
	var angle = (.026*sin(phase-.87)+.114*nod)*(.46 if guard else 1.0)
	if low: angle *= .71
	if kit=="camel": angle *= .64
	if kit in ["cart","hare"]:return Vector3.ZERO
	var tail = 0.0 if kit in NO_TAIL or art==11 else .15*swish+.018*sin(phase+.72)
	return Vector3(rise,angle,tail)

func draw(on,texture,dest,src,tint,motion,id,kit,guard,spear):
	if motion==Vector3.ZERO:
		on.draw_texture_rect_region(texture,dest,src,tint)
		return
	var short_mount = kit in LOW or id=="warg_rider"
	var shoulder = Vector2(12,-35 if short_mount else -50)
	var head = Transform2D(motion.y,shoulder)
	var tail_root = Vector2(-29,-41)
	var tail = Transform2D(motion.z,tail_root)
	var points = PackedVector2Array()
	var uv = PackedVector2Array()
	var extent = texture.get_size()
	# Put the top of the neck BELOW the lance or javelin. In guard,
	# the rider is forward above the reins, so keep the join lower.
	var pole = id in SPEARS or spear
	var brow = -46 if spear or id in SLOPE else -48
	var slope = .42 if spear or id in SLOPE else .68
	var tack = spear or id in ["theoden","theodred","boromir_mounted","erkenbrand_mounted","isildur_mounted","earnur_mounted","arvedui_mounted","thrydan_mounted","hera_mounted"]
	var cols = [dest.position.x,-42,-32,-24,17 if tack else 10,27 if tack else 24,39,dest.end.x]
	for row in 7:
		for col in COLS:
			var x = cols[col]
			var cut = brow-slope*clampf(x,0,46) if pole else -87.0
			if short_mount:cut = -56.0
			if guard:cut = maxf(cut,-57.0)
			if id=="thranduil_mounted" and not guard:cut = -107.0
			cut = clampf(cut,dest.position.y+1,-51)
			var y = [dest.position.y,cut,cut+7,-32,-23,-13,dest.end.y][row]
			var p = Vector2(x,y)
			uv.append((src.position+(p-dest.position)/dest.size*src.size)/extent)
			# Rigid contact at the fetlocks, with play confined to the
			# upper leg. Undo the saddle's rise exactly at ground level.
			if row>=5:
				p.y += motion.x
			elif row==4:
				p.y += motion.x*.45
			elif row>=2 and col>=5:
				var weight = (.25 if tack else .50) if col==5 else 1.0
				p = p.lerp(head*(p-shoulder),weight)
			if col<=2 and row in [3,4] and motion.z!=0:
				p = p.lerp(tail*(p-tail_root),.26 if col==2 else 1.0)
			points.append(p)
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(),triangles,points,
		PackedColorArray([tint]),uv,PackedInt32Array(),PackedFloat32Array(),texture.get_rid())
