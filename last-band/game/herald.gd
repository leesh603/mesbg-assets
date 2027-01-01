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

const LOGO = preload("res://logo.png") # baked by last-band/logo.py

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
		# Nobody casts a shadow before his drawing has arrived.
		if a>=g.companies.first and not g.sheets.ready_for("page%d"%int((a-g.companies.first)/8.0)):
			g.sheets.ask(["page%d"%int((a-g.companies.first)/8.0)],i==0)
			continue
		var scale = minf(2.55 if i==0 else 1.65, (256.0 if i==0 else 156.0)/g.companies.width(a))
		h.draw_set_transform(at,0,Vector2(1,.18))
		h.draw_circle(Vector2.ZERO,52*scale*.58,Color("05060ad9"))
		h.draw_set_transform(Vector2.ZERO)
		g.coat = m.r.depot.appearance(field[i]) if m.r.depot.g else ""
		g.pose(a,0,at,1,Color.WHITE,scale,0,0,h)
		g.coat = ""
	h.draw_texture_rect(LOGO,Rect2(30,26,472,224),false)
	h.runes("LAST",Vector2(184,254),2,Color("ffd98a"),h.wiped+.4)
	h.runes("WARBAND",Vector2(254,254),2,Color("ffd98a"),h.wiped+.6)
	for x in [70,368]:
		h.draw_rect(Rect2(x,263,96,2),AMBER)
		h.gem(Vector2(x+(96 if x<200 else 0),264),5,SUN)
	var fresh = s.get("draft",false) and not s.get("graves",[]) and not s.get("tally",{}).get("fights",0)
	var held = g.suspend.waiting()
	m.button(Rect2(700,64,320,70),"온라인 대전   1 vs 1","online")
	if held:
		m.button(Rect2(60,284,412,80),"전투 계속","resume",null,true)
	else:
		m.button(Rect2(60,284,412,80),"원정 시작" if fresh else ("원정 완수" if s.cleared>=m.r.front.last() else "원정 계속"),"new" if fresh and not s.army else ("finale" if s.cleared>=m.r.front.last() else "camp"),null,true)
	for i in 8:
		var box = Rect2(60+i%2*211,376+int(i/2)*72,201,64)
		m.buttons.append([box,["saga_menu","quick","fort_menu","trial_menu","gallery","rules","honours","settings"][i],null])
		box = h.knob(box,m.LINE,Color("161d2a"))
		h.glyph(["scroll","blades","keep","skull","grid","book","crown","cog"][i],box.position+Vector2(18,18))
		h.royal(["역사 전투","진영 전투","요새 방어","시련의 장","도트 도감","규칙","업적","설정"][i],box.position.x+54,box.position.y+41,21,Color("f3ead2"),box.size.x-58,HORIZONTAL_ALIGNMENT_LEFT)
	h.outlined("" if fresh and not held else g.suspend.title() if held else "%s%d막    ·    %s    ·    %d / %d전"%[m.r.chronicle.label(),m.r.journey.chapter()+1,m.r.job.name,s.cleared,m.r.front.last()],60,690,20,SUN,412)
