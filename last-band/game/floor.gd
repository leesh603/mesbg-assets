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
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func hex(at,tint,alpha,border,width):
	tiles.append([at-SIZE/2,Color(tint,alpha),Color(tint,border),WIDTHS[float(width)]])

const TILES = preload("res://tiles.png")
const CHASMS = preload("res://chasm.png")
const TILE = Vector2(80,88)

# Pits sink, high ground is the painted ground itself lifted on a rock face, fires burn.
func ground_tiles():
	var land = g.land
	for c in land.pits:
		draw_texture_rect_region(CHASMS,Rect2(g.pos(c)-TILE*0.5,TILE),Rect2(Vector2(land.chasm*80,0),TILE))
	for c in land.fires:
		tile(2,int(g.clock*7+c.x*1.7)%4,g.pos(c))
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
		tile(1,land.theme,low)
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
