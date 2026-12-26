extends Node2D
# Ground and hex tiles, under everything else. All tiles share one texture, so a full board is a single draw call.
var g
const STAMPS = preload("res://stamps.png")
const CELL = Vector2(296,256)
const SIZE = Vector2(74,64)
const WIDTHS = {1.0:1,1.5:2,2.0:3,3.0:4}
var tiles = []

func _ready():
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func hex(at,tint,alpha,border,width):
	tiles.append([at-SIZE/2,Color(tint,alpha),Color(tint,border),WIDTHS[float(width)]])

func _draw():
	tiles.clear()
	if g.showcase_index>=0 or g.run.screen and g.run.screen not in ["deploy","pause","sheet","log"]:
		return
	g.paint_ground(self)
	g.paint_tiles()
	for t in tiles:
		var r = Rect2(t[0],SIZE)
		if t[1].a>0:
			draw_texture_rect_region(STAMPS,r,Rect2(Vector2.ZERO,CELL),t[1])
		draw_texture_rect_region(STAMPS,r,Rect2(Vector2(CELL.x*t[3],0),CELL),t[2])
