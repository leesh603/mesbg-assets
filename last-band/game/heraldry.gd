extends RefCounted
# Same names and command limits as Legion.tier. Market rarity affects the draw only.
const METAL = {
	"소영웅":Color("efad79"), "불굴":Color("70c9ff"),
	"용맹":Color("ce99ff"), "전설":Color("ffcb54")
}
# A shield, a tower, a winged star and a crown. The silhouettes also work in greyscale.
const CRESTS = {
	"소영웅":[
		"......+......",
		"....++#++....",
		"..++#####++..",
		"..#**+#+++#..",
		"..#**+#+++#..",
		"..#**+#+++#..",
		"..+**+#++++..",
		"...+*+#+++...",
		"....+##++....",
		".....+#+.....",
		"......+......"],
	"불굴":[
		".##..###..##.",
		".##..###..##.",
		".+++++++++++.",
		"..*+++++++*..",
		"...#++*+++...",
		"...#++*+++...",
		"...#++++++...",
		"...#+...++...",
		"..##+...+++..",
		"..#++...+++..",
		".##########+."],
	"용맹":[
		"......#......",
		"......#......",
		"#....+#+....#",
		"###..+#+..###",
		".++########+.",
		"..++#####++..",
		".++..+#+..++.",
		"...+++#+++...",
		"....+.#.+....",
		"......+......",
		"......+......"],
	"전설":[
		"......#......",
		".....###.....",
		"#.....+.....#",
		"##...+#+...##",
		".#+..+#+..+#.",
		".#+++#*#+++*.",
		".+#++***++#+.",
		"..+#++*++#+..",
		"..+++++++++..",
		"..*********..",
		"..########+.."]
}

# Cache the small reliefs instead of issuing a draw call per pixel every frame.
static var seals = {}
static func crest(h,name,center,scale):
	if not seals.has(name):
		var img = Image.create(13,11,false,Image.FORMAT_RGBA8)
		var tone = METAL[name]
		var shades = [Color.TRANSPARENT,tone.darkened(.54),tone,tone.lightened(.66)]
		for y in 11:
			for x in 13:
				img.set_pixel(x,y,shades[".*+#".find(CRESTS[name][y][x])])
		seals[name] = ImageTexture.create_from_image(img)
	var size = Vector2(13,11)*scale
	h.draw_texture_rect(seals[name],Rect2((center-size*.5).round(),size),false)

# Behind the sprite so the glints never cover faces or weapons.
static func backdrop(h,box,name,time):
	var tone = METAL[name]
	h.draw_rect(box,Color(tone,.12))
	if name not in ["용맹","전설"]:return
	var count = 5 if name=="전설" else 3
	for i in count:
		var age = fposmod(time*.38+i*.39,1.0)
		var light = sin(PI*age)
		var at = box.position+Vector2(box.size.x*[.14,.84,.26,.73,.46][i],box.size.y*(.85-.7*age))
		at = at.round()
		var ray = roundf(1+3*light)
		var ink = Color(tone.lightened(.48),light*.85)
		h.draw_rect(Rect2(at-Vector2(1,ray+1),Vector2(2,ray*2+2)),ink)
		h.draw_rect(Rect2(at-Vector2(ray,1),Vector2(ray*2,2)),ink)

static func frame(h,box,name,time):
	var tone = METAL[name]
	var shine = tone.lightened(.59)
	var rich = name in ["용맹","전설"]
	h.draw_rect(box.grow(-2),tone.darkened(.39),false,2)
	h.draw_rect(box.grow(-3),tone,false,2)
	if rich:
		h.draw_rect(box.grow(-6),Color(tone,.36),false,1)
	for sx in [-1,1]:
		for sy in [-1,1]:
			var edge = Vector2(box.position.x if sx==1 else box.end.x,box.position.y if sy==1 else box.end.y)
			var step = Vector2(sx,sy)
			h.draw_rect(Rect2(edge,Vector2(25,4)*step).abs(),tone)
			h.draw_rect(Rect2(edge,Vector2(4,21)*step).abs(),tone)
			h.draw_rect(Rect2(edge+step*2,Vector2(16,2)*step).abs(),shine)
			if rich:
				h.gem(edge+step*7,6,tone)
	if not rich:return
	var t = fposmod(time+(1.2 if name=="용맹" else 0.0),4.6)
	if t>2.0:return
	var at = box.position+Vector2(roundf(14+(box.size.x-28)*t/2.0),3)
	var amount = sin(t*PI*.5)
	for i in 4:
		var width = 4+i*7
		h.draw_rect(Rect2(at-Vector2(width,1),Vector2(2*width,2)),Color(shine,.24*amount))
	if name=="전설":
		var ray = roundf(6*amount)
		h.draw_rect(Rect2(at-Vector2(1,ray),Vector2(2,2*ray)),Color(shine,amount))
		h.draw_rect(Rect2(at-Vector2(3,2),Vector2(6,4)),Color(shine,amount))

static func tag_width(h,tier,small=false):
	return ceilf(h.royal_span(tier[1],18 if small else 20))+(34 if small else 46)

static func tag(h,top,tier,small=false):
	var name = tier[1]
	var tone = METAL[name]
	var width = tag_width(h,tier,small)
	var box = Rect2(top-Vector2(width,0),Vector2(width,32))
	h.draw_rect(box,Color("090b10"))
	h.draw_rect(box.grow(-2),tone.darkened(.81))
	h.draw_rect(box.grow(-1),Color(tone,.78),false,1)
	crest(h,name,box.position+Vector2(16 if small else 20,16),2)
	h.royal(name,box.position.x+(30 if small else 37),top.y+23,18 if small else 20,tone.lightened(.34))

static func profile(h,tier):
	var name = tier[1]
	var tone = METAL[name]
	var center = Vector2(217,94)
	for side in [-1,1]:
		var line = Rect2(center+Vector2(side*37,-1),Vector2(side*55,2)).abs()
		h.draw_rect(line,tone.darkened(.25))
		h.gem(center+Vector2(side*92,0),6,tone)
	crest(h,name,center,4)
	h.royal(name if name=="소영웅" else name+" 영웅",92,150,27,tone,250)
	h.write("병사 최대 %d명 지휘"%tier[2],92,575,22,tone.lightened(.5),250)
