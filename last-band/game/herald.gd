extends RefCounted

const SKY = preload("res://sunset.png")
const COURT = preload("res://court.png")
const SUN = Color("ffdd94")
const AMBER = Color("c68c47")
const DARK = Color("121525")
const GLYPHS = {
	"L":["f0","60","60","60","60","60","61","63","ff"],
	"A":["18","18","34","34","66","7e","c3","c3","e7"],
	"S":["7f","c3","c1","e0","7e","07","83","c3","fe"],
	"T":["ff","db","99","18","18","18","18","18","3c"],
	"W":["db","db","db","db","db","ff","66","66","24"],
	"R":["fe","63","63","63","7e","6c","66","63","f3"],
	"B":["fe","63","63","66","7e","63","63","63","fe"],
	"N":["e7","e3","f3","d3","db","cb","cf","c7","e7"],
	"D":["fc","66","63","63","63","63","63","66","fc"]
}

# Bake the cut-metal wordmark once. Draw at integer pixel size on the menu.
var title_art
func logo():
	if title_art:
		return title_art
	var img = Image.create(116,48,false,Image.FORMAT_RGBA8)
	for line in [["LAST",31,4,15],["WAR BAND",3,23,13]]:
		var x = line[1]
		for letter in line[0]:
			if letter==" ":
				x+=4
				continue
			var paint = GLYPHS[letter]
			var step = 1 if line[1]==31 else 2
			for j in 9:
				var mask = paint[j].hex_to_int()
				for i in 8:
					if mask & (128>>i):
						var at = Vector2i(x+i,line[2]+j*step)
						var color = Color("ffefbd").lerp(Color("e4a34f"),j*.11)
						if step==2:
							color = Color("fffbe2").lerp(Color("efbd72"),j*.09)
						img.fill_rect(Rect2i(at+Vector2i(0,2),Vector2i(1,step)),Color("653720"))
						img.fill_rect(Rect2i(at,Vector2i(1,step)),color)
			x+=line[3]
	title_art=ImageTexture.create_from_image(img)
	return title_art

func divider(h,c,length):
	for d in [-1,1]:
		h.draw_line(c+Vector2(11*d,0),c+Vector2(length*d,0),AMBER,2)
		h.draw_line(c+Vector2(17*d,4),c+Vector2((length-26)*d,4),Color("846139"),1)
		h.gem(c+Vector2((length+5)*d,0),4,SUN)
	h.gem(c,9,AMBER)
	h.gem(c,5,SUN)

func motes(h,rect,t,frost,count):
	for i in count:
		var k = fposmod(t*(.055+.009*(i%7))+i*.381966,1.0)
		var at = rect.position+Vector2(rect.size.x*fposmod(i*.618+t*.012,1)+sin(k*8+i)*18,rect.size.y*(1.0-k))
		var tint = Color("a9ddff") if frost else SUN
		var light = sin(PI*k)*(.64+.32*sin(t*2+i))
		if i%3==0:
			h.draw_rect(Rect2(at.round()-Vector2.ONE*2,Vector2.ONE*7),Color(tint,light*.23))
		h.draw_rect(Rect2(at.round(),Vector2.ONE*(2+i%2)),Color(tint,light))

func title(h,m,g,s):
	var view = Rect2(h.L,h.T,h.R-h.L,h.B-h.T)
	h.draw_texture_rect(SKY,view,false)
	for i in 28:
		h.draw_rect(Rect2(h.L,h.T,(view.size.x*.53-i*17),view.size.y),Color(.01,.025,.065,.034))
	for i in 16:
		h.draw_rect(Rect2(h.L,h.B-146+i*9,view.size.x,146-i*9),Color(.016,.021,.05,.11))
	motes(h,view,g.clock,false,58)
	var field = []
	var shown = []
	for u in s.army:
		if u.field and u.id not in shown:
			shown.append(u.id)
			field.append(u)
	for extra in ["aragorn","gimli","legolas","gandalf","elrond"]:
		if field.size()>=5:break
		if extra not in shown:
			field.append({id=extra})
	var line = [3,4,1,2,0] if field.size()>=5 else [1,2,0]
	for i in line:
		if i>=field.size():continue
		var at = Vector2(846+[-4,-145,123,-236,206][i],view.position.y+view.size.y*.80+[0,-9,-12,-27,-30][i])
		var id = field[i].id
		var a = g.SHOWCASE.find(id)
		var scale = minf(2.55 if i==0 else 1.65, (256.0 if i==0 else 156.0)/g.companies.width(a))
		h.draw_set_transform(at,0,Vector2(1,.18))
		h.draw_circle(Vector2.ZERO,52*scale*.58,Color("05060ad9"))
		h.draw_set_transform(Vector2.ZERO)
		g.pose(a,0,at,1,Color.WHITE,scale,0,0,h)
	var pos = Rect2(42,64,464,192)
	h.draw_texture_rect(logo(),pos.grow(3),false,Color("100f19"))
	h.draw_texture_rect(logo(),pos,false)
	h.runes("LAST",Vector2(184,254),2,Color("ffd98a"),h.wiped+.4)
	h.runes("WARBAND",Vector2(254,254),2,Color("ffd98a"),h.wiped+.6)
	for x in [70,368]:
		h.draw_rect(Rect2(x,263,96,2),AMBER)
		h.gem(Vector2(x+(96 if x<200 else 0),264),5,SUN)
	var fresh = s.get("draft",false)
	m.button(Rect2(60,284,412,80),"원정 시작" if fresh else ("원정 완수" if s.cleared>=70 else "원정 계속"),"finale" if s.cleared>=70 else "camp",null,true)
	for i in 8:
		var box = Rect2(60+i%2*211,376+int(i/2)*72,201,64)
		m.buttons.append([box,["saga_menu","quick","fort_menu","trial_menu","gallery","rules","honours","settings"][i],null])
		box = h.knob(box,m.LINE,Color("161d2a"))
		h.glyph(["scroll","blades","keep","skull","grid","book","crown","cog"][i],box.position+Vector2(18,18))
		m.text(["역사 전투","진영 전투","요새 방어","시련의 장","도트 도감","규칙","업적","설정"][i],box.position.x+56,box.position.y+40,22)
	h.outlined("%s%d막    ·    %s    ·    %d / 70전"%[m.r.chronicle.label(),m.r.journey.chapter()+1,m.r.job.name,s.cleared],60,690,20,SUN,412)
