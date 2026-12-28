extends Node2D
# White silhouette of whoever was just struck, over the board and under the HUD.
var g

func _ready():
	material = ShaderMaterial.new()
	material.shader = preload("res://flash.gdshader")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _draw():
	if g.phase!="hit" or g.clock>g.flash_until or not g.result.damage or g.run.screen or g.showcase_index>=0:
		return
	var u = g.current if g.result.counter else g.target
	if u.has("seen"):
		g.bend = u.seen.get("bend",g.LIMBS.REST)
		g.body(self,u,u.seen.frame,u.seen.at,u.seen.face,Color("fff4e0"),u.seen.turn)
		g.bend = g.LIMBS.REST
