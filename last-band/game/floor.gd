extends Node2D
# Ground and hex tiles, under everything else. All tiles share one texture, so a full board is a single draw call.
var g
const STAMPS = preload("res://stamps.png")
const CELL = Vector2(296,256)
const SIZE = Vector2(74,64)
const WIDTHS = {1.0:1,1.5:2,2.0:3,3.0:4}
var tiles = []
var aims = []

func _ready():
	show_behind_parent = true
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED # rivers
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func hex(at,tint,alpha,border,width):
	tiles.append([at-SIZE/2,Color(tint,alpha),Color(tint,border),WIDTHS[float(width)]])

# The bare board under everything that is marked on it.
func lattice(rects,tint):
	var part = Rect2(CELL.x,0,CELL.x,CELL.y)
	for r in rects:
		draw_texture_rect_region(STAMPS,r,part,tint)

const TILES = preload("res://tiles.png")
const CHASMS = preload("res://chasm.png")
const TILE = Vector2(80,88)

const STREAMS = [preload("res://stream_0.png"),preload("res://stream_1.png"),preload("res://stream_2.png"),preload("res://stream_3.png")]
const BRIDGE = preload("res://bridge.png")
const BANKS = preload("res://banks.png")

# The corners of a tile as the board really packs them, so that a river has no seams.
func corners(at):
	var w = g.PITCH.x/2
	var h = g.PITCH.y/3
	return [at+Vector2(0,-2*h),at+Vector2(w,-h),at+Vector2(w,h),at+Vector2(0,2*h),at+Vector2(-w,h),at+Vector2(-w,-h)]

func stream():
	var land = g.land
	var crosses = land.plan in ["river","rift"]
	var cells = land.river.keys()
	if crosses:
		cells.append_array(land.spans.keys())
	if cells.is_empty():
		return
	# Keep actual centres, including the staggered rows outside the board.
	# Negative odd map coordinates otherwise put the bank on the wrong side.
	var wet = {}
	for c in cells:
		var centre = g.ground_at(c)+Vector2(0,3)
		wet[centre] = c
		if crosses and (c.y==0 or c.y==land.size.y-1):
			var step = -1 if c.y==0 else 1
			for k in range(1,6):
				var dx = (k%2)*(.5 if c.y%2==0 else -.5)
				wet[centre+g.PITCH*Vector2(dx,step*k)] = c+Vector2i(0,step*k)
	var drift = Vector2.ZERO
	if land.stuff<2:
		drift = Vector2(sin(g.clock*.35)*3,-g.clock*(5 if land.stuff==1 else 14)).round()
	for at in wet:
		var poly = PackedVector2Array(corners(at))
		var uv = PackedVector2Array()
		for v in poly:
			uv.append((v+drift)/160.0)
		draw_colored_polygon(poly,Color.WHITE,uv,STREAMS[land.stuff])
	# Meet only dry neighbours with a bank. Each segment uses the same
	# endpoints as the water and is hidden under an intact crossing.
	for at in wet:
		var c = wet[at]
		var p = corners(at)
		for i in 6:
			var mid = (p[i]+p[(i+1)%6])/2
			if wet.has(2*mid-at):
				continue
			var row = 2*land.stuff+posmod(c.x*3+c.y+i,2)
			draw_texture_rect_region(BANKS,Rect2(mid.round()-Vector2(24,24),Vector2(48,48)),Rect2(48*i,row*48,48,48))
	if crosses:
		for c in land.spans:
			var at = g.ground_at(c)
			var kind = 2 if land.plan=="rift" else (1 if land.stuff==3 else 0)
			draw_texture_rect_region(BRIDGE,Rect2((at-Vector2(50,32)).round(),Vector2(100,64)),Rect2(kind*100,0,100,64))

# Pits sink, high ground is the painted ground itself lifted on a rock face, fires burn.
func ground_tiles():
	var land = g.land
	stream()
	for c in land.pits:
		draw_texture_rect_region(CHASMS,Rect2(g.pos(c)-TILE*0.5,TILE),Rect2(Vector2(land.chasm*80,0),TILE))
	for c in land.fires:
		tile(1,int(g.clock*7+c.x*1.7)%4,g.pos(c))
	var tops = land.hills.keys()
	tops.sort_custom(func(a,b):return a.y<b.y)
	for c in tops:
		var at = g.pos(c)
		var poly = PackedVector2Array()
		var uv = PackedVector2Array()
		var low = at+Vector2(0,land.RISE)
		for j in 6:
			var v = Vector2(33.6*cos(PI/6+j*PI/3)/cos(PI/6),28.5*sin(PI/6+j*PI/3))
			poly.append(at+v)
			uv.append((low+v-g.view_box.position)/g.view_box.size)
		tile(0,land.theme,low)
		draw_colored_polygon(poly,Color(g.view_shade*1.42,1),uv,g.view_picture)
		draw_polyline(PackedVector2Array([poly[2],poly[3],poly[4],poly[5]]),Color(1,1,.92,.30),2)
		draw_polyline(PackedVector2Array([poly[5],poly[0],poly[1],poly[2]]),Color(1,1,.92,.16),2)

func tile(row,col,at):
	draw_texture_rect_region(TILES,Rect2(at-Vector2(40,44),TILE),Rect2(Vector2(col,row)*TILE,TILE))

func _draw():
	tiles.clear()
	aims.clear()
	if g.showcase_index>=0 or g.run.screen and g.run.screen not in ["deploy","pause","sheet","log"]:
		return
	g.paint_ground(self)
	ground_tiles()
	g.paint_tiles()
	for t in tiles:
		var r = Rect2(t[0],SIZE)
		if t[1].a>0:
			draw_texture_rect_region(STAMPS,r,Rect2(Vector2.ZERO,CELL),t[1])
		draw_texture_rect_region(STAMPS,r,Rect2(Vector2(CELL.x*t[3],0),CELL),t[2])
	for a in aims:
		draw_aim(a[0],a[1],a[2],a[3])

func aim(from,to,tint,wide): aims.append([from,to,tint,wide])

# Dashes run along the ground from one fighter's feet to the other's.
func draw_aim(from,to,tint,wide):
	var way = to-from
	var far = way.length()-56
	if far<8:
		return
	var dir = way.normalized()
	var start = from+dir*26
	var t = fmod(g.clock*26,22)-22
	while t<far:
		var a = clampf(t,0,far)
		var b = clampf(t+13,0,far)
		if b>a:
			draw_line(start+dir*a+Vector2(0,2),start+dir*b+Vector2(0,2),Color(0,0,0,tint.a*.6),wide+2)
			draw_line(start+dir*a,start+dir*b,tint,wide)
		t += 22
	var tip = start+dir*(far+8)
	var side = dir.orthogonal()*(5+wide)
	draw_colored_polygon(PackedVector2Array([tip,tip-dir*15+side,tip-dir*15-side]),tint)
