extends RefCounted
# One layout for drawing and tap targets, in the HUD's 1280 x 720 coordinates.
const GOLD = Color("f4c77a")
const TEXT = Color("fcf3d9")
const GRAY = Color("bbb39b")
const TEAL = Color("85d6cb")
const RED = Color("f58667")
const LINE = Color("796440")
const INK = Color("111515f4")
const SKY = preload("res://forest.png")
const PREP = preload("res://prep.gd")
const HERALDRY = preload("res://heraldry.gd")
const FORTS = preload("res://forts.gd")
var h
var g
var r
var s
var buttons = []
var page = 0
var index = 0
var toast = 0.0
var drawn = ""
var art_cache = {}
var rule_page = 0
var rule_part = 0
var shelf = 0
const COUNCIL = preload("res://council.gd")
const BONDS = preload("res://bonds.gd")
var bond_tab = false
var council_from = "camp"
var road = preload("res://road.gd").new()

func texture(file):
	if not file in art_cache:
		art_cache[file]=load(file)
	return art_cache[file]

func text(v,x,y,n=20,color=TEXT,w=0,align=HORIZONTAL_ALIGNMENT_CENTER):
	h.write(v,x,y,n,color,w,align)

func button(box,label,action,arg=null,highlight=false,enabled=true):
	var paper = h.ink
	h.ink = false
	if enabled:
		buttons.append([box,action,arg])
	if highlight and enabled:
		box = h.metal(box)
	else:
		box = h.knob(box,LINE,Color("1a2026") if enabled else Color("0e1114"),enabled)
	if label in ["<",">"]:
		h.glyph("left" if label=="<" else "right",box.get_center()-Vector2(21,21),Color.WHITE if enabled else Color(1,1,1,.35),3)
		h.rest()
		h.ink = paper
		return
	var size = 26 if highlight and box.size.y>=76 else 22
	# The badges riveted at the ends of a long golden button keep their room.
	var inset = 42 if highlight and enabled and box.size.x>=230 and box.size.y>=60 else 0
	h.royal(label,box.position.x+inset,box.get_center().y+size*.38,size,(h.INKED if highlight else TEXT) if enabled else Color("827a69"),box.size.x-inset*2)
	h.rest()
	h.ink = paper

# What the field has in store: names beside the board, a tap opens what they do.
var noted = false
func field_notes():
	var r = h.g.run
	var list = [] # [name, what it does, colour, site]
	for evil in [false,true]:
		var rule = h.g.legion.words(evil)
		if rule and not (evil and r.hosts.on()):
			var cut = rule.split("   ")
			list.append([cut[0]," ".join(cut.slice(1)),h.RED if evil else TEAL,""])
	if r.hosts.blight():
		var ill = r.hosts.BLIGHTS[r.hosts.blight()]
		list.append([ill[0],ill[1],Color("e58bff"),""])
	if r.hosts.on():
		var tie = h.g.legion.words(true)
		list.append([r.hosts.title(),r.hosts.text()+("  ·  "+tie.split("   ")[1] if tie else ""),h.RED,""])
	if r.realms.on():
		list.append([r.realms.title(),r.realms.text(),Color("ff9a3c"),""])
	for e in r.scenes.plan(r.job) if r.active else []:
		list.append([e[0],e[1],GOLD if e[2] else h.RED,""])
	if r.active and r.boss and r.lords.book().weak:
		list.append(["약점",r.lords.book().weak,GOLD,""])
	var told = {}
	for e in r.sites.list():
		told[e.k] = told.get(e.k,0)+1
	for k in told:
		var kind = r.sites.KINDS[k]
		list.append([kind[0]+("  ×%d"%told[k] if told[k]>1 else ""),kind[1],TEAL if k=="beacon" else GOLD,k])
	if not list:
		return
	var step = 31
	var wide = list.map(func(e):return h.span(e[0],20)).max()+44
	if noted:
		step = mini(54,int(456.0/list.size()))
		wide = maxf(wide,list.map(func(e):return h.span(e[1],19)).max()+44)
	var box = Rect2(h.L+6,h.T+82,wide,14+step*list.size())
	if noted:
		h.plate(box,LINE,Color("0e1216f4"))
	buttons.append([box.grow(4),"notes",null])
	var y = box.position.y+7
	for e in list:
		if e[3]:
			r.sites.icon(h,e[3],Rect2(box.position.x+2,y-3,30,30))
		else:
			h.draw_rect(Rect2(box.position.x+12,y+6,6,14),e[2])
		h.outlined(e[0],box.position.x+34,y+21,20,e[2])
		if noted:
			h.outlined(e[1],box.position.x+34,y+21+minf(23,step-26),19,TEXT)
		y += step

const JAVELIN = preload("res://javelins.gd")
# Cards, clipped portraits and battle all use the same armoured mount.
func standing_art(art,dest,source,f,tint=Color.WHITE):
	var id = g.SHOWCASE[art]
	if id in g.GIANT.RIDERS:
		g.GIANT.seated(id,h,g.GIANT.flight_texture(id,h,f),0,tint)
	else:
		# A boss reveal can be over four times the size of a roster pose.
		# Clip in logical coordinates before switching to the 2x strip.
		if f>1.0 and g.large_detail(art):
			var detailed=g.sheets.closeup(id)
			if detailed:
				h.draw_texture_rect_region(detailed,dest,Rect2(source.position*2,source.size*2),tint)
				return
		source.position += g.region(art,0).position
		h.draw_texture_rect_region(g.sheet(art),dest,source,tint)

func portrait(id,c,size,limit=999,coat="",armed=false):
	var art = g.SHOWCASE.find(id)
	var unit = g.roster[id]
	if art>=0:
		waiting(art,c,mini(size,limit))
		var factor = minf(float(size)/g.HEIGHTS[art],float(limit)/g.companies.width(art))
		h.draw_set_transform(c+Vector2(0,factor*g.HEIGHTS[art]*.48),0,Vector2.ONE*factor)
		var worn = g.sheets.strip(coat) if coat else null
		if armed:
			JAVELIN.draw(h,id,g.HEIGHTS[art],0,Color.WHITE)
		elif worn:
			h.draw_texture_rect_region(worn,Rect2(-g.FOOT,g.FRAME),Rect2(Vector2.ZERO,g.FRAME*2))
		else:
			standing_art(art,Rect2(-g.FOOT,g.FRAME),Rect2(Vector2.ZERO,g.FRAME),factor)
		h.draw_set_transform(Vector2.ZERO)

# Side by side everybody is drawn to one measure, as on the field: a man is a man's height whatever
# he carries, dwarves and hobbits stay short, and what is too large for the frame is brought down to it.
# base is where the feet stand, k the size of a man, box cuts off lances and cloaks that stick out.
# Short folk are lifted a little on a card, or a hobbit would be lost in it.
const SHORT = {"shire":1.2,"dwarf":1.08,"iron_hills":1.08,"erebor":1.08,"moria":1.08}

# Height from the ground to the helmet in the rest frame. Tall flags and
# raised weapons can leave a portrait without pushing its owner out of view.
const RIDER_TOP = {
	"imrahil_mounted":101,"dol_amroth_knight":104,"gamling_mounted":82,
	"halbarad_mounted":84,"guthlaf_mounted":81,"tuor_mounted":91,
	"khamul_mounted":95,"camel_rider":89,"gundabad_warg_rider":90,
	"mahud_camel_raider":100,"khandish_horseman":96,"witchking_mounted_sheet":96
}
const RIDER_CENTER = {
	"imrahil_mounted":-9,"dol_amroth_knight":-8,"khandish_chariot":16,
	"halbarad_mounted":-8,"guthlaf_mounted":-5,"gamling_mounted":-5,
	"gondor_knight":-7,"camel_rider":-6,"bolg_mounted":-6,"sharku":-4
}

func stand(id,base,k,box,cut=true,coat="",tint=Color.WHITE,armed=false):
	var art = g.SHOWCASE.find(id)
	if art<0:
		return
	waiting(art,box.get_center(),box.size.y*.6)
	var u = g.roster[id]
	var f = k*g.GIANT.scale_for(g,art)
	if g.mounted(art):
		# Frame the rider from the top, allowing lance tips, tails and
		# lower legs to leave compact portraits before shrinking the face.
		if cut:
			var crown = RIDER_TOP.get(id,g.HEIGHTS[art])
			base.y=maxf(base.y,box.position.y+7+f*crown)
			if box.size.x<145:base.x+=RIDER_CENTER.get(id,0)*f
	elif u.mm>=50 or u.role in ["monster","beast"] or g.GIANT.scale_for(g,art)>1.35:
		f = minf(f,minf(box.size.x*1.04/g.companies.width(art),(base.y-box.position.y)*.97/g.HEIGHTS[art]))
	else:
		f *= SHORT.get(u.faction,1.0)
	if g.run.screen=="hire" and u.hero and not g.mounted(art):
		# A trailing cape or level sword should not shrink a dismounted hero.
		f = minf(f,(base.y-box.position.y-3)/g.HEIGHTS[art])
		if id in ["dark_marshal","shadow_lord","forsaken","nazgul_sword","hera","arathorn","aragorn","tainted"]:
			base.x -= 10*f
	if armed:
		JAVELIN.card(h,id,g.HEIGHTS[art]*f,base,box if cut else Rect2(),tint)
		return
	if id in g.GIANT.RIDERS:
		if cut:
			f = minf(f,minf((base.y-box.position.y)/94.0,minf(base.x-box.position.x,box.end.x-base.x)/60.0))
		h.draw_set_transform(base.round(),0,Vector2.ONE*f)
		standing_art(art,Rect2(),Rect2(),f,tint)
		h.draw_set_transform(Vector2.ZERO)
		return
	var all = Rect2((base-g.FOOT*f).round(),g.FRAME*f)
	var part = all.intersection(box) if cut else all
	if part.has_area():
		var worn = g.sheets.strip(coat) if coat else null
		if worn: # twice as fine as the common sheets
			h.draw_texture_rect_region(worn,part,Rect2((part.position-all.position)/f*2,part.size/f*2),tint)
			return
		standing_art(art,part,Rect2((part.position-all.position)/f,part.size/f),f,tint)

func art_of(id):
	var u = g.roster[id].duplicate()
	u.kit = g.companies.kit(g.SHOWCASE.find(id))
	u.bow = u.shootRange>0
	return g.arts.pick(u)

# Marks a fighter whose sheet is still on its way.
func waiting(art,c,size):
	if g.SHOWCASE[art] in g.GIANT.RIDERS or art<g.companies.first or g.sheets.ready_for("page%d"%int((art-g.companies.first)/8.0)):
		return
	for i in 3:
		h.draw_rect(Rect2(c+Vector2(-13+i*10,-3),Vector2(6,6)),Color(TEAL,.25+.6*absf(sin(g.clock*3-i*.7))))

func background():
	var view = Rect2(h.L,h.T,h.R-h.L,h.B-h.T)
	if r.screen=="gear":
		h.draw_texture_rect(texture("res://market/shop.png"),view,false,Color(.85,.85,.85))
		h.draw_rect(view,Color("070e11aa"))
	else:
		h.hall()
	road.m = self
	road.h = h
	road.j = r.journey
	road.s = s
	var name = {"bonds":"진영과 유대","council":"작전 회의","camp":"부대 편성","oaths":"기치와 맹세","plays":"전법","factions":"진영 전투","trial_menu":"시련의 장","saga_menu":"역사 전투","fort_menu":"요새 방어","honours":"업적","graves":"전사자","annals":"원정 연대기","rules":"규칙","relics":"전투단 유물","hire":"원정대 결성" if s.get("draft",false) else "병력 영입","member":"병력 정보","gear":"프랜싱 포니","settings":"설정","auto":"자동 전투","new":"새 원정"}.get(r.screen,"LAST WAR BAND")
	# The band's purse belongs to the expedition, not to single battles or settings.
	var single = r.screen in ["settings","auto","new","factions","trial_menu","saga_menu","fort_menu","honours","rules","graves","annals","oaths","plays"]
	topbar(name,council_from if r.screen=="council" else "relics" if r.screen=="plays" else auto_from if r.screen=="auto" else "honours" if r.screen=="graves" else annals_from if r.screen=="annals" else oaths_from if r.screen=="oaths" else "title" if single or r.screen=="camp" or s.get("draft",false) else "camp",not single)

const RUNIC = {"camp":"MUSTER","oaths":"OATH","plays":"WAR","factions":"WAR","trial_menu":"DOOM","saga_menu":"SAGA","fort_menu":"WALL","honours":"FAME","graves":"SIMBELMYNE","annals":"SAGA","rules":"LORE","relics":"HOARD","hire":"OAÞ","member":"KIN","gear":"INN","settings":"RUNES","auto":"WILL","deploy":"BATTLE","reward":"SPOIL","perk":"GIFT"}

# One bar for every menu: back at the left edge, purse at the right.
func topbar(name,to,purse=true,when=""):
	h.band(Rect2(h.L,h.T,h.R-h.L,86-h.T),"under")
	var x = h.L+16
	if to:
		var b = Rect2(x,12,62,58)
		buttons.append([b.grow(8),to,null])
		b = h.knob(b)
		h.glyph("left",b.position+Vector2(10,8),Color.WHITE,3)
		x += 80
	h.royal(name,x,53,31,GOLD)
	if when:
		text(when,x+h.royal_span(name,31)+20,49,20,GRAY)
	h.runes(RUNIC.get(r.screen,"ROAD"),Vector2(x+h.royal_span(name,31)+24+(h.span(when,20)+20 if when else 0),29),2,Color(h.SPARK[h.folk],.5),h.wiped+.15)
	if purse:
		road.purse()

func chip(right,wide):
	var box = Rect2(right-wide,18,wide,48)
	h.slot(box,LINE,Color("0a0f12"))
	return box

func draw(hud):
	h = hud
	g = h.g
	r = g.run
	s = r.state
	buttons.clear()
	drawn = r.screen
	if drawn=="online":
		g.online.draw(self)
		return
	if drawn=="deploy" and r.siege.on:
		PREP.draw(self)
	elif drawn=="deploy":
		topbar("출전 배치","map" if r.active else (r.lobby() if r.trial>=0 else "title"),false)
		var goal = r.GOALS[r.job.mission] if r.active else (r.TRIALS.entry(r,r.trial).name if r.trial>=0 else r.FACTIONS[r.faction].name+"  VS  "+r.FACTIONS[r.opponent].name)
		text(goal,340,53,h.fit(goal,600,24),TEXT,600)
		for e in [[0,false,TEAL],[1,true,h.RED]]:
			h.glyph("skull" if e[1] else "shield",Vector2(h.R-196+e[0]*90,28))
			text(r.alive(e[1]).size(),h.R-164+e[0]*90,53,24,e[2])
		field_notes()
		h.band(Rect2(h.L,h.B-h.DEEP,h.R-h.L,h.DEEP),"over")
		h.draw_card()
		h.groove(356,h.B-104,96)
		if r.active:
			r.formations.draw(self)
		else:
			var list = h.states(g.current)+h.traits(g.current).map(func(t):return [t,TEAL])
			for k in mini(list.size(),6):
				var at = Vector2(382+(k%2)*250,h.B-100+int(k/2)*31)
				h.draw_rect(Rect2(at+Vector2(0,8),Vector2(4,16)),list[k][1])
				text(list[k][0],at.x+13,at.y+23,h.fit(list[k][0],226,20))
		var got = g.gathered()
		button(Rect2(h.R-346,h.B-104,332,92),"전투 시작" if got>=1 else "불러오는 중  %d%%"%int(got*100),"fight",null,true,got>=1)
	elif drawn=="pause":
		h.shade()
		h.plate(Rect2(373,140,534,492),GOLD,INK)
		h.trim(Rect2(373,140,534,492))
		h.royal("일시 정지",373,211,36,GOLD,534)
		if r.active:
			text(r.GOALS[r.job.mission],373,246,21,TEAL,534)
			if r.job.get("goal"):
				var side = r.company.GOALS[r.job.goal]
				text("추가 목표  %s  +%d"%[side[0],side[1]],373,273,20,GOLD,534)
		button(Rect2(418,282,444,68),"계속","continue",null,true)
		button(Rect2(418,365,216,68),"효과음   "+("켜짐" if s.sound else "꺼짐"),"sound")
		button(Rect2(646,365,216,68),music_label(),"music")
		button(Rect2(418,448,216,68),"권능 사용   "+("직접 선택" if s.get("might",true) else "자동"),"might")
		button(Rect2(646,448,216,68),"방패   "+("직접 선택" if s.get("shield",true) else "자동"),"shield")
		button(Rect2(418,531,216,68),"자동 전투","auto")
		button(Rect2(646,531,216,68),"퇴각" if r.active else "전투 포기","withdraw" if r.active else (r.lobby() if r.trial>=0 else "title"))
	elif drawn=="log":
		log_book()
	elif drawn in ["finale","over"]:
		r.chronicle.finale(self,drawn=="over")
	elif drawn in road.SCREENS:
		road.draw(self)
		h.ink = false
	else:
		background()
		match drawn:
			"camp": camp()
			"bonds": BONDS.page(self,bond_tab)
			"council": COUNCIL.draw(self)
			"factions": factions()
			"trial_menu": r.TRIALS.menu(self)
			"saga_menu": r.sagas.menu(self)
			"fort_menu": FORTS.menu(self)
			"honours": r.chronicle.honours(self)
			"graves": r.chronicle.graves(self)
			"annals": r.annals.draw(self)
			"rules": r.chronicle.rules(self)
			"relics": relics()
			"hire": shop()
			"member": member()
			"gear": gear()
			"new": new_run()
			"plays": r.plays.page(self)
			"oaths": r.oaths.page(self,oaths_from=="new")
			"settings": settings()
			"auto": auto_battle()
	if r.alert:
		if toast==0:
			toast = g.clock+1.5
		h.plate(Rect2(462,91,356,55),GOLD,INK)
		text(r.alert,462,127,21,GOLD,356)
		if g.clock>=toast:
			r.alert = ""
			toast = 0

var annals_from = "camp"
var oaths_from = "new"
var recalled = "" # the end that has been told already

func card(box,id,sub,price,action,arg,lit=false,called="",coat="",armed=false):
	var u = g.roster[id]
	var x = box.position.x
	var y = box.position.y
	buttons.append([box,action,arg])
	if h.sunk(box):
		box.position.y += 3
		y += 3
	h.plate(box,GOLD if h.sunk(box) or (not g.field.touch and box.has_point(h.hover)) else (TEAL if lit else LINE),Color("152427ed") if lit else INK)
	h.draw_rect(Rect2(x+6,y+6,91,box.size.y-12),Color("193033") if lit else Color("242523"))
	stand(id,Vector2(x+51,box.end.y-9),.98*(box.size.y-12)/85.0,Rect2(x+6,y+6,91,box.size.y-12),true,coat,Color.WHITE,armed)
	if called: # his own name first, his calling after it
		var q = 21 if h.span(called,21)+h.span(u.name,18)<box.size.x-140 else 18
		text(called,x+111,y+37,q)
		var from = h.span(called,q)+12
		if from+h.span(u.name,18)<=box.size.x-117: # both do not fit: his own name is enough
			text(u.name,x+111+from,y+36,h.fit(u.name,box.size.x-126-from,19),GRAY)
	else:
		text(u.name,x+111,y+37,h.fit(u.name,box.size.x-126,21))
	text(sub,x+111,y+70,h.fit(sub,box.size.x-205,19),TEAL if lit else GRAY)
	h.write(price,x+box.size.x-95,y+71,20,GOLD,80,HORIZONTAL_ALIGNMENT_RIGHT)

# A button with room for a picture on its left.
func tile(box,name,note,action,arg=null):
	buttons.append([box,action,arg])
	box = h.knob(box,LINE,Color("1a2026"))
	h.royal(name,box.position.x+68,box.position.y+(33 if note else 46),19,TEXT,box.size.x-72,HORIZONTAL_ALIGNMENT_LEFT)
	if note:
		text(note,box.position.x+70,box.position.y+57,20,GOLD)

# What the camp has to work out about the band: asked again after every touch, otherwise twice a second.
var known = {}
func once(key,make):
	var e = known.get(key)
	if not e or absf(g.clock-e[0])>.5 or g.touched!=e[2] or not is_same(e[3],s.army):
		e = [g.clock,make.call(),g.touched,s.army]
		known[key] = e
	return e[1]

# The stripes of a soldier, one for each step he has climbed.
func stripes(at,n,k=1.0):
	for i in n:
		var c = (at+Vector2(0,i*9*k)).round()
		for e in [[2,Color("0c0b0a")],[0,Color("ffcb54") if n>=5 else (Color("e9e2cf") if n>=3 else Color("c98b52"))]]:
			h.draw_polyline(PackedVector2Array([c+Vector2(-6,0)*k,c+Vector2(0,4)*k,c+Vector2(6,0)*k]),e[1],(3+e[0])*k)

const LINEUP = preload("res://lineup.gd")
var ranking = false # the ways of ordering are open

func arrow(at,up,tint):
	var k = -1 if up else 1
	h.draw_colored_polygon(PackedVector2Array([at+Vector2(-8,-5*k),at+Vector2(8,-5*k),at+Vector2(0,6*k)]),tint)

# The ways of ordering lie over the list; a tap beside them puts them away.
func ranks():
	var under = buttons
	buttons = []
	var way = LINEUP.by(s)
	var box = Rect2(30,164,732,201)
	h.draw_rect(box.grow(5),Color("05070ad8"))
	h.plate(box,GOLD,INK)
	h.trim(box)
	for k in LINEUP.WAYS.size():
		var e = LINEUP.WAYS[k]
		var b = Rect2(44+k%4*178,179+int(k/4)*89,170,82)
		button(b,e[1],"rank",e[0],e[0]==way)
		if e[0]==way:
			arrow(b.position+Vector2(142,42+(3 if h.sunk(b) else 0)),LINEUP.back(s),h.INKED)
	buttons.append([box,"",null])
	buttons.append([Rect2(h.L,90,h.R-h.L,h.B-90),"ranks",null])
	buttons.append_array(under)

func camp():
	var formed = once("formed",func():return BONDS.matches(self,s.army.filter(func(u):return u.field)).filter(func(row):return row.count>=2).size())
	button(Rect2(305,13,218,60),"진영 · 유대"+("  %d"%formed if formed else ""),"bonds",formed>0,formed>0)
	if not s.loot and not s.stop and not r.front.waiting() and not r.journey.at_stop() and s.cleared<r.front.last():
		button(Rect2(532,13,206,60),"작전 회의","council")
	text("출전",34,140,20,GRAY)
	var count = "%d명"%r.field_count() if r.MAX_ARMY==r.oaths.MANY else "%d / %d"%[r.field_count(),r.MAX_ARMY]
	text(count,80,141,24,TEAL)
	var past = 80+h.span(count,24)+12
	if s.graves and not r.journey.injured():
		text("전사 %d"%s.graves.size(),past+2,140,20,h.RED)
	if r.journey.injured():
		button(Rect2(past,102,282-past,54),"치료  %d금"%r.heal_cost(),"heal")
	var undo = r.can_undo_pick()
	button(Rect2(430,102,130,54),"무르기" if undo else "자동 편성","auto_pick",null,false,s.army.size()>1)
	var way = Rect2(290,102,132,54)
	button(way,"","ranks",null,false,s.army.size()>1)
	h.royal(LINEUP.label(LINEUP.by(s))+"순",way.position.x+10,way.get_center().y+8+(3 if h.sunk(way) else 0),22,TEXT,86)
	arrow(way.position+Vector2(110,27+(3 if h.sunk(way) else 0)),LINEUP.back(s),GOLD)
	var line = once("lineup",func():return LINEUP.order(r))
	var bound = once("ties",func():return r.company.ties(s.army.filter(func(u):return u.field)).map(func(f):
		var t = r.company.TIES.get(f,r.company.TIE)
		return "%s 결속   %s   %s"%[g.companies.FACTIONS.get(f,""),t[0],t[1]]))
	var ways = once("ways",r.plays.standing)
	if ways: # what the band as it stands knows how to do
		var said = "전법  "+r.plays.names(ways)
		bound = [said]+(bound if h.span("     ".join([said]+bound),20)<724 else [])
	if bound:
		text("     ".join(bound),34,601,h.fit("     ".join(bound),724,20),TEAL)
	var pages = ceili(s.army.size()/8.0)
	page = clampi(page,0,pages-1)
	for k in 8:
		var box = Rect2(30+k%2*370,164+int(k/2)*104,362,97)
		var i = k+page*8
		if i<s.army.size():
			i = line[i]
			var u = s.army[i]
			var sub = "부상" if u.get("hurt",false) else ("출전" if u.field else "대기")
			var lost = r.journey.scars(u)
			if lost:
				sub = "%s  ·  상처 %d / %d"%[sub,maxi(1,int(u.get("full",lost+1))-lost),int(u.get("full",lost+1))]
			if lost:
				pass
			elif r.can_promote(u):
				sub+="  ·  진급 가능"
			elif u.mark:
				sub+="  ·  "+r.company.MARKS[u.mark][0]
			elif r.rank_of(u)>0:
				sub+="  ·  "+r.data.veterancy[r.rank_of(u)-1].name
			elif r.fellows.word(u):
				sub+="  ·  "+r.fellows.word(u)[0].split("   ")[0]
			elif i==s.army.find_custom(func(m):return m.field):
				sub+="  ·  지휘관"
			else:
				sub+="  ·  %d XP"%u.xp
			card(box,u.id,sub,"%d pt"%r.depot.points(u),"member",i,u.field,u.get("call",""),r.depot.appearance(u),JAVELIN.active(u))
			if lost:
				var most = int(u.get("full",lost+1))
				h.bar(Rect2(box.position.x+111,box.end.y-17+(3 if h.sunk(box) else 0),minf(150,most*34),7),maxi(1,most-lost),most,h.RED if most-lost<=most/2.0 else TEAL)
			elif not g.roster[u.id].hero: # on the way to the next step
				var at = Vector2(box.position.x+111,box.end.y-16+(3 if h.sunk(box) else 0))
				h.draw_rect(Rect2(at,Vector2(150,6)),Color("0a0c0f"))
				h.draw_rect(Rect2(at+Vector2(1,1),Vector2(roundf(148*r.climbed(u)),4)),GOLD)
				stripes(Vector2(box.position.x+15,box.position.y+17+(3 if h.sunk(box) else 0)),r.rank_of(u))
		elif i==s.army.size():
			buttons.append([box,"hire",null])
			h.slot(box.grow(-2),LINE)
			h.glyph("plus",box.get_center()-Vector2(21,21),Color(1,1,1,.6),3)
		else:
			h.slot(box.grow(-2),Color(LINE,.45),Color("080d1190"))
	var wants = once("wants",r.recruits.needs)
	for e in [[0,"morale","병력 영입","","hire",null],[1,"trade","상점","","gear",0],[2,"","유물","%d"%s.relics.size(),"relics",null],[3,"gold","한도 +50","%d금"%(45+25*s.bought),"expand",null]]:
		var box = Rect2(30+e[0]*184,614,178,72)
		tile(box,e[2],e[3],e[4],e[5])
		if {0:"영입",3:"한도"}.get(e[0],"-") in wants:
			h.stud(box.position+Vector2(box.size.x-12,12),3)
		if e[1]:
			road.mark(e[1],box.position+Vector2(38,36+(3 if h.sunk(box) else 0)),2)
		else:
			h.icon(h.DEEDS,0,Rect2(box.position+Vector2(14,12+(3 if h.sunk(box) else 0)),Vector2(48,48)))
	if pages>1:
		button(Rect2(566,102,66,54),"<","page",-1,false,page>0)
		text("%d / %d"%[page+1,pages],632,138,20,GRAY,64)
		button(Rect2(696,102,66,54),">","page",1,false,page+1<pages)
	var job = r.job
	var field = s.army.filter(func(u):return u.field)
	h.plate(Rect2(790,103,460,583),LINE,INK)
	h.draw_texture_rect(r.map,Rect2(796,109,448,268),false,Color(.76,.75,.78))
	h.draw_rect(Rect2(796,109,448,55),Color("060e10cf"))
	h.trim(Rect2(790,103,460,583))
	# The standard stands behind the band, its vows beside it.
	if s.get("banner",""):
		var pole = Rect2(804,168,48,56)
		buttons.append([pole.grow(12),"oaths",null])
		r.oaths.draw(h,s.banner,pole.position,2)
		for i in r.oaths.count():
			r.oaths.draw(h,s.vows[i],Vector2(816,228+i*30),1)
	var complete = s.cleared>=r.front.last()
	text("원정 완수" if complete else "%d막   %s"%[r.journey.chapter()+1,job.name],815,146,22,GOLD)
	text("%d / %d전"%[s.cleared,r.front.last()],1080,146,20,TEXT,144,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in [1,2,0]:
		if i<field.size():
			var c = Vector2([1010,884,1138][i],274 if i else 262)
			h.draw_set_transform(c+Vector2(0,69 if i else 84),0,Vector2(1,.23))
			h.draw_circle(Vector2.ZERO,54,Color("00000094"))
			h.draw_set_transform(Vector2.ZERO)
			stand(field[i].id,c+Vector2(0,69 if i else 84),1.72 if i else 2.05,Rect2(c-Vector2(74,96),Vector2(148,200)),false,r.depot.appearance(field[i]),Color.WHITE,JAVELIN.active(field[i]))
	if not complete:
		var last = r.stage_at(r.journey.chapter()*5+4)
		for col in 7:
			var c = Vector2(822+col*62,424)
			var now = int(s.road.col)
			if col<6:
				h.draw_rect(Rect2(c.x+18,c.y-2,26,4),GOLD if col<now else Color("5b5140"))
			h.plate(Rect2(c-Vector2(19,19),Vector2(38,38)),GOLD if col==now else LINE,Color("8a6426") if col<now else INK)
			if col==6 or col in [2,5]:
				road.mark("boss" if col==6 else "rest",c,1)
			else:
				road.mark("battle",c,1)
		h.plate(Rect2(811,468,76,76),RED,Color("291b18"))
		portrait(last.boss,Vector2(849,505),64,66)
		text("결전",905,498,20,RED)
		text(last.title,905,530,h.fit(last.title,320,24),TEXT)
		if r.front.plot():
			text("계략  "+r.front.SCHEMES[r.front.plot()][0],960,498,20,h.RED,268,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		text("%d전 완수"%r.front.last(),811,470,28,TEXT)
	button(Rect2(1118,566,114,102),"연대기","annals")
	button(Rect2(808,566,300,102),"새 원정" if complete else ("전리품" if s.loot else "원정 지도"),"new" if complete else "map",null,true)
	if ranking and s.army.size()>1:
		ranks()

# Sets of relics: what belongs together and how much of it is here.
var kin_page = false

func kindred():
	var H = r.hoard
	var pages = ceili(H.SETS.size()/8.0)
	page = clampi(page,0,pages-1)
	var order = H.SETS.keys().filter(func(k):return H.count(k)>0)+H.SETS.keys().filter(func(k):return H.count(k)==0)
	order.sort_custom(func(a,b):return float(H.count(a))/H.SETS[a][2]>float(H.count(b))/H.SETS[b][2])
	for j in mini(8,order.size()-page*8):
		var key = order[page*8+j]
		var e = H.SETS[key]
		var x = 32+(j%2)*615
		var y = 164+int(j/2)*112
		var full = H.whole(key)
		h.plate(Rect2(x,y,600,104),GOLD if full else LINE,Color("2c2212f6") if full else INK)
		text(e[0],x+16,y+31,21,GOLD if full else TEXT)
		text("%d / %d"%[mini(H.count(key),e[2]),e[2]],x+16,y+31,20,h.GREEN if full else GRAY,566,HORIZONTAL_ALIGNMENT_RIGHT)
		text(e[3],x+16,y+58,20,TEAL if full else GRAY)
		for k in e[1].size():
			h.draw_texture_rect(texture("res://relics/relic_%s.png"%e[1][k]),Rect2(x+586-(e[1].size()-k)*46,y+48,44,44),false,Color.WHITE if e[1][k] in s.relics else Color(.3,.29,.32))
	button(Rect2(336,622,120,66),"이전","page",-1,false,page>0)
	text("%d / %d"%[page+1,pages],456,662,21,TEXT,128)
	button(Rect2(584,622,120,66),"다음","page",1,false,page+1<pages)

# One relic taken from the shelf: large, with what is told of it.
const FABLES = preload("res://fables.gd")
var look = ""

func closer():
	var item = r.data.relics[look]
	var has = look in s.relics
	h.shade()
	h.sheet_of(Rect2(180,96,920,520))
	h.draw_rect(Rect2(216,140,264,264),Color(.14,.10,.07,.92))
	h.draw_rect(Rect2(216,140,264,264),Color(.45,.28,.10),false,4)
	h.draw_texture_rect(texture("res://relics/relic_%s.png"%look),Rect2(228,152,240,240),false,Color.WHITE if has else Color(.30,.29,.32))
	text(["일반","희귀","영웅","전설"][clampi(int(item.rarity),0,3)],216,440,20,GRAY,264)
	text(item.name,516,182,h.fit(item.name,540,33),GOLD)
	text(r.effect(look),516,224,h.fit(r.effect(look),540,21),TEAL)
	var key = r.hoard.family(look)
	if key:
		text("%s  %d/%d    %s"%[r.hoard.SETS[key][0],r.hoard.count(key),r.hoard.SETS[key][2],r.hoard.SETS[key][3]],516,256,20,GRAY)
	h.draw_line(Vector2(516,276),Vector2(1056,276),Color(.36,.2,.08,.5),2)
	if has:
		var rows = road.lines(FABLES.OF.get(look,""),21,540)
		for i in rows.size():
			text(rows[i],516,318+i*34,21,TEXT)
	else:
		text("미발견",516,318,21,GRAY)
	button(Rect2(490,520,300,70),"닫기","look","",true)

func relics():
	if look:
		closer()
		return
	button(Rect2(1080,622,160,66),"전법","plays")
	button(Rect2(880,622,180,66),"목록" if kin_page else "세트 효과","kindred",not kin_page,kin_page)
	if kin_page:
		kindred()
		return
	var ids = r.data.relics.keys().filter(func(id):return id in s.relics)+r.data.relics.keys().filter(func(id):return id not in s.relics)
	var pages = ceili(ids.size()/8.0)
	page = clampi(page,0,pages-1)
	for j in 8:
		if page*8+j>=ids.size():
			break
		var id = ids[page*8+j]
		var item = r.data.relics[id]
		var x = 32+(j%2)*615
		var y = 164+int(j/2)*112
		var has = id in s.relics
		buttons.append([Rect2(x,y,600,104),"look",id])
		h.plate(Rect2(x,y,600,104),GOLD if has or h.sunk(Rect2(x,y,600,104)) else LINE,INK)
		h.draw_texture_rect(texture("res://relics/relic_%s.png"%id),Rect2(x+9,y+8,88,88),false,Color.WHITE if has else Color(.34,.33,.36))
		text(item.name,x+112,y+41,23,GOLD if has else GRAY)
		text(r.effect(id),x+112,y+(65 if r.hoard.family(id) else 77),h.fit(r.effect(id),474,20),TEXT if has else GRAY)
		if r.hoard.family(id):
			var key = r.hoard.family(id)
			text("%s  %d/%d"%[r.hoard.SETS[key][0],r.hoard.count(key),r.hoard.SETS[key][2]],x+112,y+91,19,TEAL if r.hoard.count(key) else GRAY)
		var locked = item.unlock>s.cleared
		text("보유 중" if has else ("%d전 이후"%item.unlock if locked else "미발견"),x+440,y+41,20,h.GREEN if has else GRAY,140,HORIZONTAL_ALIGNMENT_RIGHT)
	button(Rect2(336,622,120,66),"이전","page",-1,false,page>0)
	text("%d / %d"%[page+1,pages],456,662,21,TEXT,128)
	button(Rect2(584,622,120,66),"다음","page",1,false,page+1<pages)

# Any faction against any other, both bands worth the same.
var sides = ["gondor","mordor"]
var worth = 500
var seeds = [11,12]

func factions():
	for i in 3:
		button(Rect2(838+i*138,101,132,52),"%d pt"%[300,500,800][i],"worth",[300,500,800][i],worth==[300,500,800][i])
	var plan = r.custom
	if plan.get("date","")!="%d/%d"%seeds or plan.get("key","")!=str(sides,worth):
		plan = r.chronicle.match_up(sides[0],sides[1],worth,seeds)
		plan.key = str(sides,worth)
		r.custom = plan
		g.sheets.ask(g.companies.names(plan.army+plan.enemy,g,false),true)
	for side in 2:
		var x = 32+side*619
		var force = plan.enemy if side else plan.army
		h.plate(Rect2(x,167,596,410),LINE,INK)
		text("적군" if side else "아군",x+24,210,22,RED if side else TEAL)
		text(g.companies.FACTIONS[sides[side]],x+120,213,27,TEXT,356)
		text("%d pt"%force.reduce(func(sum,id):return sum+int(g.roster[id].points),0),x+440,209,20,GRAY,136,HORIZONTAL_ALIGNMENT_RIGHT)
		var bg = texture(r.ground(plan.map))
		var wide = bg.get_width()*.86
		h.draw_texture_rect_region(bg,Rect2(x+9,233,578,244),Rect2(bg.get_width()*.07,bg.get_height()*.2,wide,wide*244/578),Color(.95,.95,.97))
		var ids = []
		for id in force:
			if id not in ids:
				ids.append(id)
		for i in ids.size():
			var cell = 562.0/ids.size()
			var c = Vector2(x+17+cell*(i+.5),350)
			stand(ids[i],Vector2(c.x,418 if i==0 else 408),1.62 if i==0 else 1.32,Rect2(x+9,233,578,244))
			if force.count(ids[i])>1:
				h.outlined("×%d"%force.count(ids[i]),c.x-47,462,20,TEXT,94)
		button(Rect2(x+12,494,84,66),"<","house",[side,-1])
		button(Rect2(x+500,494,84,66),">","house",[side,1])
		button(Rect2(x+108,494,380,66),"편성 변경","reroll",side)
	button(Rect2(32,601,280,79),"고갯길 전투","classic")
	button(Rect2(893,601,356,79),"출전 배치","duel",null,true)

func shop():
	var shop = s.market_units
	var q = shop.qty
	var bill = r.recruits.total(q,"price")
	var pts = r.recruits.total(q,"points")
	var opening = s.get("draft",false)
	var captain = r.recruits.selected_captain()
	var prompt = "영웅 1명 선택 후 병사를 추천받을 수 있습니다" if opening else "승전마다 후보 교체"
	if captain:prompt = g.roster[captain].name+"  ·  함께 싸울 병사를 추천합니다"
	text(prompt,34,134,h.fit(prompt,660,21),TEAL)
	button(Rect2(708,97,195,57),"병사 추천" if captain else ("선택 비우기" if q else "추천 선택"),"advise")
	button(Rect2(913,97,337,57),"후보 교체  %d금"%r.recruits.cost(),"reroll_units")
	for i in shop.ids.size():
		var id = shop.ids[i]
		var u = g.roster[id]
		var n = int(q.get(id,0))
		var x = 30+i%3*410
		var y = 169+int(i/3)*196
		var box = Rect2(x,y,398,185)
		var tier = g.legion.tier(u) if u.hero else []
		var tone = HERALDRY.METAL[tier[1]] if u.hero else (GOLD if n else LINE)
		h.plate(box,tone,Color("263733") if n else INK)
		var portrait_box = Rect2(x+6,y+6,112,130)
		h.draw_rect(portrait_box,Color("0c1013a8"))
		if u.hero:
			HERALDRY.backdrop(h,portrait_box,tier[1],g.clock+.7*i)
		stand(id,Vector2(x+61,y+132),1.42,portrait_box)
		var room = 260
		var faction = g.companies.FACTIONS.get(u.faction,u.faction)
		var kinsmen = "%s · %s"%[faction,"영웅" if u.hero else "병사"]
		if u.hero:
			HERALDRY.frame(h,box,tier[1],g.clock+.7*i)
			var beside = room-HERALDRY.tag_width(h,tier)-6
			if h.span(u.name,18)<=beside:
				room = beside
				HERALDRY.tag(h,Vector2(x+384,y+11),tier)
			else:
				# A long title keeps the full first line. Line two holds faction and seal.
				kinsmen = faction
				var tag_x = x+124+h.span(faction,18)+4+HERALDRY.tag_width(h,tier,true)
				HERALDRY.tag(h,Vector2(tag_x,y+44),tier,true)
		text(u.name,x+124,y+37,h.fit(u.name,room,22),tone.lightened(.48) if u.hero else TEXT)
		text(kinsmen,x+124,y+68,18 if kinsmen==faction else h.fit(kinsmen,158,19),TEAL)
		# The weapon art is what a recruit adds to the band; of a great hero his great deed.
		var tale = g.feats.info(id)
		var kind = g.feats.FACE[tale[3]] if tale else art_of(id)
		h.draw_texture_rect_region(g.arts.SHEET,Rect2(x+288,y+48,28,28),Rect2(g.arts.ORDER.find(kind)*24,0,24,24))
		text("비기" if tale else g.arts.SHORT.get(kind,g.arts.LIST[kind][0]),x+320,y+68,19,GOLD)
		text("%d금"%u.price,x+124,y+102,20,GOLD)
		text("%d pt"%u.points,x+124+h.span("%d금"%u.price,20)+9,y+102,18,TEXT)
		text(g.feats.brief(tale) if tale else "결투 %d 방어 %d"%[u.f,u.d],x+124,y+102,20 if tale else 18,HERALDRY.METAL[tier[1]].lightened(.25) if tale else GRAY,262,HORIZONTAL_ALIGNMENT_RIGHT)
		if tale and not g.feats.led(id):
			h.draw_rect(Rect2(x+8,y+8,76,26),Color("7a1f16"))
			text("첫 출정",x+8,y+28,18,Color("ffe2a0"),76,HORIZONTAL_ALIGNMENT_CENTER)
		if u.unique:
			button(Rect2(x+122,y+117,260,55),"선택 취소" if n else "선택","adjust",[id,-1 if n else 1],n>0)
		else:
			button(Rect2(x+122,y+117,78,55),"-","adjust",[id,-1],false,n>0)
			text("%d명"%n,x+200,y+154,20,TEXT,104)
			button(Rect2(x+304,y+117,78,55),"+","adjust",[id,1])
		button(Rect2(x+8,y+139,108,40),"프로필","profile",[id,null])
		buttons.append([Rect2(x,y,398,114),"adjust",[id,-1 if n else 1]])
	if not shop.ids:text("후보 없음",0,360,24,GRAY,1280)
	var preview = r.recruits.preview()
	var gained=once("gained",func():return BONDS.gains(self,preview.joiners))
	text("선택  %d금   ·   잔액  %d금   ·   추가  %d pt"%[bill,s.gold-bill,pts],40,593,20,GOLD)
	if gained:text(gained,40,669,h.fit(gained,792,19),TEAL)
	var line = "출전 %d명  ·  예비 %d명  ·  출전 한도 %d / %d pt"%[preview.field,preview.reserve,preview.points,r.limit_points()]
	text(line if q else "선택 시 출전 · 예비 인원 표시",40,631,20,GOLD if preview.reserve else TEAL)
	button(Rect2(865,577,385,96),"원정대 결성" if opening else "영입 확정","confirm_hire",null,true,not q.is_empty())

const TONES = [TEXT,Color("8fd0f0"),GOLD,Color("ff9d5c")]

# Lines no wider than asked, broken between the items of a list and else between words.
func lines(v,width,size):
	var out = []
	for item in str(v).replace("  ·  "," · ").split(" · "):
		var joint = " · "
		for word in ([item] if h.span(item,size)<=width else item.split(" ")):
			if out and h.span(out[-1]+joint+word,size)<=width:
				out[-1] += joint+word
			else:
				out.append(word)
			joint = " "
	return out

func folded(v,x,y,width,size,color):
	var rows = lines(v,width-14,size)
	for i in rows.size():
		text(rows[i],x,y+(i-(rows.size()-1)*.5)*(size+5),size,color,width)

func fold(v,x,y,width,size,color,rows=2):
	var all = lines(v,width,size)
	if all.size()>rows and h.ledger!=null:
		h.ledger.append({lost=str(v)})
	for i in mini(rows,all.size()):
		text(all[i],x,y+i*(size+7),h.fit(all[i],width,size),color)

func gear_icon(id,box):
	h.draw_rect(box,Color("0a0e10"))
	h.draw_texture_rect(texture("res://gear/%s.png"%id),box.grow(-3),false)

# His numbers as he would take the field, with this gear or another.
func sheet(u,gear=null):
	var c = r.company
	if gear!=null:
		u = u.duplicate()
		u.gear = gear
	var stats = g.roster[u.id].duplicate()
	for key in u.drills:
		stats[key]+=1
	# The same code that dresses the fighter for battle feeds this sheet.
	stats.budget = clampi(roundi(stats.move/45.0),5,9)
	stats.bow = stats.shootRange>0
	stats.reach = clampi(roundi(stats.shootRange/160.0),3,8) if stats.bow else 1
	stats.perks = []
	for key in ["veil","calm","edge","tough","reroll","chain","aimed","hold","riposte"]:
		stats[key] = 0
	stats.pull = 3
	stats.bane = {}
	c.outfit(stats,u)
	r.perks.apply(stats,u)
	r.oaths.friend(stats,true)
	r.fellows.friend(stats,u)
	var rank = r.rank_of(u)
	stats.f += int(rank>=2)-int(u.hurt)
	stats.d += int(rank>=2)
	stats.w += int(rank>=3)
	stats.a += int(rank>=3 and (not stats.bow or stats.get("javelin",false)))
	return stats

func member():
	var c = r.company
	var u = s.army[index]
	var base = g.roster[u.id]
	var stats = sheet(u)
	var rank = r.rank_of(u)
	h.plate(Rect2(24,100,300,590),LINE,INK)
	h.draw_texture_rect_region(r.map,Rect2(31,107,286,576),Rect2(345,0,357,720),Color(.44,.44,.46))
	portrait(u.id,Vector2(174,336),int(205*r.company.BUILDS[u.get("build","")][3]),276,r.depot.appearance(u),JAVELIN.active(u))
	button(Rect2(196,110,118,48),"프로필","profile",[u.id,u])
	if u.id in JAVELIN.MEN:
		throw_option(u,Rect2(44,172,260,49))
	var evo = r.destiny.road(u) if not r.destiny.done(u) else {}
	if evo:
		text("운명  ·  "+evo.name,37,484,h.fit("운명  ·  "+evo.name,274,20),GOLD,274)
		var told = r.destiny.lines(u)
		for i in told.size():
			text(told[i][0],37,510+i*25,h.fit(told[i][0],274,19),TEAL if told[i][1] else TEXT,274)
	elif u.has("steed"):
		text(r.depot.db.steeds[u.steed].label,45,493,20,GOLD,258)
	var tied = r.fellows.word(u)
	if tied and not evo:
		text(tied[0],37,524,h.fit(tied[0],274,20),TEAL if tied[1] else h.RED,274)
	var bill = r.journey.bill(u)
	if bill:
		if r.journey.scars(u):
			text("상처  %d / %d"%[maxi(1,int(u.get("full",2))-r.journey.scars(u)),int(u.get("full",2))],37,470,20,h.RED,274)
		button(Rect2(44,544,260,50),"부상 치료  %d금"%bill,"treat",index,false,s.gold>=bill)
	elif not base.hero:
		button(Rect2(44,544,126,50),"탈것","stable",index)
		button(Rect2(178,544,126,50),"장비","gear",index)
	if bill:
		road.mark("heal",Vector2(66,142),2)
	button(Rect2(44,606,260,64),"예비대로" if u.field else "출전 편성","toggle",index,not u.field)
	h.trim(Rect2(24,100,300,590))
	h.plate(Rect2(334,100,480,590),LINE,INK)
	h.trim(Rect2(334,100,480,590))
	if u.get("call",""):
		text(u.call,356,144,27,GOLD)
		var from = h.span(u.call,27)+12
		text(stats.name,356+from,143,h.fit(stats.name,250-from,20),TEXT)
	else:
		text(stats.name,356,144,h.fit(stats.name,250,27),GOLD)
	var named = r.perks.title_name(u)
	var nigh = r.perks.ahead(u)
	if named:
		text(named,616,142,h.fit(named,180,20),TEAL,180,HORIZONTAL_ALIGNMENT_RIGHT)
	elif nigh:
		text("%s  %d/%d"%nigh,596,142,h.fit("%s  %d/%d"%nigh,200,19),GRAY,200,HORIZONTAL_ALIGNMENT_RIGHT)
	var step = r.climb(u)
	var told = "%d pt  ·  %d전  ·  처치 %d  ·  %d XP"%[r.depot.points(u),u.battles,int(u.get("kills",0)),u.xp]
	if step:
		told = "%d전  ·  처치 %d  ·  %s  %d / %d XP"%[u.battles,int(u.get("kills",0)),step[0],mini(u.xp,step[2]),step[2]]
	text(told,356,174,h.fit(told,436,20),TEAL)
	if not base.hero:
		h.draw_rect(Rect2(356,181,436,6),Color("0a0c0f"))
		h.draw_rect(Rect2(357,182,roundf(434*r.climbed(u)),4),GOLD)
		stripes(Vector2(52,124),rank,1.6)
	var cells = [["결투","f"],["힘","s"],["방어","d"],["공격","a"],["상처","w"],["이동","budget"],["용기","courage"],["권능","m"],["의지","will"],["운명","t"],["명중","shootValue"],["사거리","reach"]]
	for i in 12:
		var x = 350+(i%6)*76
		var y = 206+int(i/6)*62
		var key = cells[i][1]
		var show = stats.bow or i<10
		var plain = clampi(roundi(base.move/45.0),5,9) if key=="budget" else base.get(key,stats[key])
		var better = stats[key]<plain if key=="shootValue" else stats[key]>plain
		var worse = stats[key]>plain if key=="shootValue" else stats[key]<plain
		text(cells[i][0],x,y,19,GRAY,76)
		text(("%d+" if key=="shootValue" else "%d")%stats[key] if show else "-",x,y+29,23,(TEAL if better else (RED if worse else TEXT)) if show and base.shootRange>0 or i<10 else TEXT,76)
	h.draw_line(Vector2(354,308),Vector2(794,308),LINE,1)
	var y = 338
	if base.hero:
		var act = g.valor.lore.acts[g.valor.lore.heroes[u.id]] if u.id in g.valor.lore.heroes else g.valor.PLAIN
		text("영웅 행동",356,y,19,GRAY)
		var price = "무료" if act.cost==0 else ("권능" if act.resource=="might" else "의지")+" %d"%act.cost
		text(price,560,y,19,GOLD,234,HORIZONTAL_ALIGNMENT_RIGHT)
		text(act.name,356,y+30,h.fit(act.name,438,22),GOLD)
		fold(g.valor.describe(act),356,y+57,438,19,TEAL)
		var pals = g.valor.lore.bonds.filter(func(b):return kin(u.id,b[0]) or kin(u.id,b[1]))
		var tale = g.feats.info(u.id)
		if tale:
			var note = "비기   %s  ·  %s"%[tale[0],g.feats.brief(tale)]
			text(note,356,y+80,h.fit(note,438,19),HERALDRY.METAL[g.legion.tier(base)[1]].lightened(.25))
		elif pals:
			var names = pals.map(func(b):return b[2])
			var note = "유대   "+", ".join(names)
			while h.span(note,18)>438 and names.size()>1:
				names.pop_back()
				note = "유대   "+", ".join(names)+" 외 %d건"%(pals.size()-names.size())
			text(note,356,y+80,h.fit(note,438,19),TEXT)
	else:
		var q = c.QUIRKS[u.quirk]
		var build = c.BUILDS[u.get("build","")]
		var gap = 26
		var bare = u.gear and not u.mark # nothing to tell of marks: his gear takes the line
		if u.gear:
			if not bare:
				y -= 8
				gap = 21
			var line = y-4+gap*(2 if bare else 4)
			text("장비",356,line,19,GRAY)
			text(c.label(u.gear[0]),420,line,h.fit(c.label(u.gear[0]),108,20),TONES[c.rarity(u.gear[0])])
			text(c.effect(u.gear[0]),534,line,h.fit(c.effect(u.gear[0]),260,19),TEAL)
		text("체형",356,y-4,19,GRAY)
		text(build[0],420,y-4,20,GOLD if build[1] else GRAY)
		text(build[1],534,y-4,h.fit(build[1],260,19),TEAL)
		text("특성",356,y-4+gap,19,GRAY)
		text(q[0],420,y-4+gap,20,GOLD)
		text(h.close(q[1],260,19),534,y-4+gap,h.fit(h.close(q[1],260,19),260,19),TEAL)
		if not bare:
			text("흔적",356,y-4+gap*2,19,GRAY)
		if u.mark:
			var mk = c.MARKS[u.mark]
			text(mk[0],420,y-4+gap*2,20,GOLD if mk[3] else RED)
			text(mk[1]+("" if mk[3] else "  ·  %d전"%u.left),534,y-4+gap*2,19,TEAL if mk[3] else RED)
		elif not bare:
			text("없음",420,y-4+gap*2,20,GRAY)
		text("숙련",356,y-4+gap*3,19,GRAY)
		text(r.data.veterancy[rank-1].name if rank else "신병",420,y-4+gap*3,20,GOLD if rank else GRAY)
		if rank:
			var gain = r.data.veterancy[rank-1].text
			gain = h.close(gain,260,19)
			text(gain,534,y-4+gap*3,h.fit(gain,260,19),TEAL)
	# The weapon art he carries, and the specialties he has earned.
	stats.kit = g.companies.kit(g.SHOWCASE.find(u.id))
	var art = g.arts.LIST[g.arts.pick(stats)]
	h.draw_texture_rect_region(g.arts.SHEET,Rect2(350,424,36,36),Rect2(g.arts.ORDER.find(g.arts.pick(stats))*24,0,24,24))
	text(art[0],394,449,20,GOLD)
	var act_on = lines(art[5],262,19)
	fold(art[5],534,449 if act_on.size()<2 else 438,262,19 if act_on.size()<2 else 18,TEAL)
	var owed = r.perks.owed(u)
	var names = "  ·  ".join(u.get("perks",[]).map(func(id):return r.perks.LIST[id][0]))
	if named: # what the name is worth comes first
		names = r.perks.LIST[r.perks.title(u)][1]+("  ·  "+names if names else "")
	text("특기",356,486,19,GRAY)
	text(names if names else "없음",420,486,h.fit(names,370 if owed<1 else 220,20),GOLD if names else GRAY)
	if owed>0:
		button(Rect2(654,462,142,36),"선택  %d"%owed,"specialize",null,true)
	h.draw_line(Vector2(354,500),Vector2(794,500),LINE,1)
	text("자동 전투",356,526,19,GRAY)
	for k in 5:
		button(Rect2(352+k*89,536,85,52),c.TACTICS[k][1],"tactic",c.TACTICS[k][0],u.tactic==c.TACTICS[k][0])
	var cost = r.drill_cost(u)
	text("훈련  %d금"%cost,356,614,19,GRAY)
	for k in 5:
		var key = r.DRILLS.keys()[k]
		var trained = u.drills.count(key)>=r.data.caps[r.DRILLS[key]]
		button(Rect2(352+k*89,624,85,54),["결투","힘","방어","공격","상처"][k]+" +1","train",key,false,not trained and s.gold>=cost and s.cleared>0)
	h.plate(Rect2(824,100,432,590),LINE,INK)
	h.trim(Rect2(824,100,432,590))
	if not base.hero:
		ladder(u)
		return
	var slot = "장신구" if c.wild(u) else "장비"
	text(slot,846,140,24,GOLD)
	for k in 2:
		var box = Rect2(842,160+k*218,396,206)
		h.plate(box,LINE,Color("171b1c"))
		if k<u.gear.size():
			var id = u.gear[k]
			gear_icon(id,Rect2(box.position+Vector2(12,12),Vector2(104,104)))
			text(c.label(id),box.position.x+130,box.position.y+44,h.fit(c.label(id),252,22),TONES[c.rarity(id)])
			fold(c.effect(id),box.position.x+130,box.position.y+70,254,18,TEAL,3)
			button(Rect2(box.position.x+12,box.end.y-70,372,58),"해제","strip",id)
		else:
			buttons.append([box,"gear",index])
			h.slot(box.grow(-6),LINE)
			h.glyph("plus",box.get_center()-Vector2(21,34),Color(1,1,1,.7),3)
			text(slot,box.position.x,box.get_center().y+34,20,GRAY,box.size.x)
	if u.id in r.RIDES:
		button(Rect2(842,606,102,64),"상점","gear",index)
		for k in r.RIDES.size():
			var id = r.RIDES[k]
			button(Rect2(950+k%3*98,600+int(k/3)*42,94,40),r.RIDE_NAMES[k],"ride",id,id==u.id,id!=u.id)
	elif r.depot.alternate(u):
		button(Rect2(842,606,176,64),"마구간","stable",index)
		var next=r.depot.alternate(u)
		var foot="mounted" in base.traits
		var need=not foot and not u.has("steed") and not s.stable.get("horse",0)
		button(Rect2(1026,606,212,64),"하마" if foot else ("군마 구입 40금" if need else "탑승"),"buy_mount" if need else "ride","horse" if need else next,true)
	else:
		button(Rect2(842,606,396,64),"상점","gear",index)

# What an ordinary fighter can become.
func ladder(u):
	text("진급",846,140,24,GOLD)
	var e = r.depot.promotion(u)
	if not e:
		text("최종 단계",824,380,22,GRAY,432)
		return
	var ready = r.can_promote(u)
	text("%d / %d전   %d / %d XP"%[mini(u.battles,e.battles),e.battles,mini(u.xp,e.xp),e.xp],920,140,20,TEAL if ready else GRAY,316,HORIZONTAL_ALIGNMENT_RIGHT)
	var n = mini(e.targets.size(),3)
	for k in n:
		var id = e.targets[k]
		var t = g.roster[id]
		var now = g.roster[u.id]
		var box = Rect2(842,160+k*174,396,166)
		h.plate(box,GOLD if ready else LINE,Color("171b1c"))
		stand(id,box.position+Vector2(66,150),1.5,Rect2(box.position+Vector2(6,6),Vector2(120,154)))
		text(t.name,box.position.x+134,box.position.y+34,h.fit(t.name,250,20),GOLD)
		var gains = []
		for key in ["f","s","d","a","w","courage"]:
			if t[key]!=now[key]:
				gains.append("%s %+d"%[r.company.WORDS[key],t[key]-now[key]])
		if t.shootRange and not now.shootRange:
			gains.append("사격")
		if "mounted" in t.traits and not "mounted" in now.traits:
			gains.append("기마")
		gains.append("%d pt 유지"%r.depot.points(u))
		fold("  ·  ".join(gains),box.position.x+134,box.position.y+60,250,19,TEAL)
		var q=r.depot.quote(u,id)
		var title=("재탑승" if not e.tier else "승급")+"  %d금"%q.fee
		if q.kind in r.depot.STOCK:title+=" + "+r.depot.STOCK[q.kind][0]
		if q.reason and ready:title=q.reason+" · %d금"%q.fee
		button(Rect2(box.position.x+134,box.end.y-62,250,52),title,"promote",id,true,not q.reason)

func kin(id,name):
	return id==name or id.begins_with(name+"_") or g.roster[id].unique==name

# ---- gear: who carries it, what is in store, what is for sale
func throw_option(u,box):
	var owned = u.get("owns_javelin",false)
	var label = ("투창 해제" if JAVELIN.active(u) else "투창 장착") if owned else "투창 구입  %d금"%JAVELIN.PRICE
	button(box,label,"javelin",null,JAVELIN.active(u),owned or s.gold>=JAVELIN.PRICE)

func gear():
	var c = r.company
	var heroes = range(s.army.size())
	heroes.sort_custom(func(a,b):
		var x = int(g.roster[s.army[a].id].hero)*2+int(s.army[a].field)
		var y = int(g.roster[s.army[b].id].hero)*2+int(s.army[b].field)
		return x>y or x==y and a<b)
	if LINEUP.by(s)!="join":
		heroes = LINEUP.order(r)
	if index not in heroes:
		index = heroes[0] if heroes else 0
	for k in 5:
		button(Rect2(30+k*246,98,237,57),["장비 정비","소모품","마구간","지원군","함정"][k],"shelf",k,shelf==k)
	if shelf>=3:
		contracts()
		return
	if shelf==1:
		pantry()
		return
	var at = maxi(0,heroes.find(index))
	var many = 13 if shelf==0 else 6
	var first = clampi(at-many/2,0,maxi(0,heroes.size()-many))
	for k in mini(many,heroes.size()):
		var i = heroes[first+k]
		var box = Rect2(30+k*94,163,88,70) if shelf==0 else Rect2(30+k*88,163,82,70)
		h.plate(box,GOLD if i==index else LINE,Color("33260f") if i==index else INK)
		stand(s.army[i].id,Vector2(box.get_center().x,box.end.y-6),.76,box.grow(-4),true,r.depot.appearance(s.army[i]),Color.WHITE,JAVELIN.active(s.army[i]))
		buttons.append([box,"wearer",i])
	var u = s.army[index]
	if shelf==2:
		stable(u)
		return
	outfit(u)

# ---- fitting one man out: himself and his places at the left, what there is at the right, below it the piece in hand
var bin = 0 # 0 the store, 1 the merchant
var pick = "" # the piece in hand
var nook = 0 # which of his places is meant
const SHEET = [["결투","f"],["힘","s"],["방어","d"],["공격","a"],["상처","w"],["이동","budget"],["용기","courage"],["권능","m"],["의지","will"],["운명","t"],["명중","shootValue"],["사거리","reach"]]

func outfit(u):
	var c = r.company
	var base = g.roster[u.id]
	var stored = s.stash+s.resale
	var list = (stored if bin==0 else s.market.ids).duplicate()
	var able = func(id):return c.fits(id,u)
	list.sort_custom(func(a,b): # what he can carry first, the finest of it foremost
		var x = int(able.call(a))*10+c.rarity(a)
		var y = int(able.call(b))*10+c.rarity(b)
		return x>y or x==y and a<b)
	var worn = pick in u.gear or pick!="" and pick==u.get("tack","")
	if not worn and pick not in list:
		pick = list[0] if list else (u.gear[0] if u.gear else "")
		worn = pick in u.gear
	var places = c.slots(u)
	nook = clampi(nook,0,places-1)
	var full = u.gear.size()>=places
	# What he would be with the piece in hand.
	var trial = u.gear.duplicate()
	if worn:
		trial.erase(pick)
	elif pick and c.fits(pick,u) and pick!="rohan_saddle":
		if full: trial[nook] = pick
		else: trial.append(pick)
	var now = sheet(u)
	var then = sheet(u,trial)
	if worn: # what he owes to the piece he has on
		var bare = then
		then = now
		now = bare
	# ---- himself
	h.plate(Rect2(30,243,392,449),LINE,INK)
	h.trim(Rect2(30,243,392,449))
	var frame = Rect2(40,253,140,150)
	h.draw_rect(frame,Color("0c1013"))
	stand(u.id,Vector2(110,396),1.55,frame,true,r.depot.appearance(u),Color.WHITE,JAVELIN.active(u))
	var name = u.get("call","") if u.get("call","") else base.name
	text(name,194,284,h.fit(name,216,23),GOLD)
	if u.get("call",""):
		text(base.name,194,312,h.fit(base.name,216,19),TEXT)
	else:
		text(("영웅" if base.hero else "병사")+({"monster":"  ·  괴수","beast":"  ·  짐승"}.get(base.role,"")),194,312,19,TEXT)
	var rule = "비전투원 불가" if base.role=="civil" else (("장신구만  ·  %d칸"%places if base.hero else "착용 불가") if c.wild(u) else ("모든 장비  ·  %d칸"%places if base.hero else "일반 장비  ·  1칸"))
	text(rule,194,342,h.fit(rule,216,19),TEAL)
	var sorts = [["mounted","기병"]] if "mounted" in base.traits else []
	sorts.append(["","궁수" if base.shootRange>0 else ("근접  ·  투창" if JAVELIN.active(u) else "근접")])
	text("  ·  ".join(sorts.map(func(e):return e[1])),194,371,19,GRAY)
	if u.has("tack"):
		button(Rect2(190,378,222,34),"안장 해제","strip",u.tack)
	for k in places:
		var box = Rect2(40,416+k*66,372,60)
		var mine = u.gear[k] if k<u.gear.size() else ""
		var held = mine!="" and mine==pick
		h.plate(box,GOLD if held or full and k==nook and not worn else LINE,Color("33260f") if held else Color("171b1c"))
		if mine:
			gear_icon(mine,Rect2(box.position+Vector2(5,5),Vector2(50,50)))
			text(c.label(mine),box.position.x+66,box.position.y+26,h.fit(c.label(mine),298,20),TONES[c.rarity(mine)])
			text(brief(c.effect(mine),298,18),box.position.x+66,box.position.y+50,18,TEAL)
		else:
			h.slot(box.grow(-4),LINE)
			text("빈 칸",box.position.x,box.position.y+38,19,GRAY,box.size.x)
		buttons.append([box,"nook",k])
	for i in 12:
		var key = SHEET[i][1]
		var x = 38+i%6*63
		var y = 572+int(i/6)*62
		if i>9 and not now.bow and not then.bow:
			text(SHEET[i][0],x,y,18,GRAY,63)
			text("-",x,y+29,22,GRAY,63)
			continue
		var d = int(then[key])-int(now[key])
		var good = d<0 if key=="shootValue" else d>0
		if d: h.draw_rect(Rect2(x+2,y-17,59,54),Color(TEAL if good else RED,.16))
		text(SHEET[i][0],x,y,18,GRAY,63)
		if d:
			text(("%d+" if key=="shootValue" else "%d")%then[key],x,y+29,23,TEAL if good else RED,34)
			text("%+d"%(-d if key=="shootValue" else d),x+31,y+28,18,TEAL if good else RED,30)
		else:
			text(("%d+" if key=="shootValue" else "%d")%then[key],x,y+29,22,TEXT,63)
	# ---- what there is
	button(Rect2(434,243,196,54),"보관함  %d"%stored.size(),"bin",0,bin==0)
	button(Rect2(638,243,196,54),"상점  %d"%s.market.ids.size(),"bin",1,bin==1)
	if u.id in JAVELIN.MEN:
		throw_option(u,Rect2(842,243,160,54))
	var pages = maxi(1,ceili(list.size()/6.0))
	page = clampi(page,0,pages-1)
	if bin==1:
		button(Rect2(1010,243,240,54),"상품 교체  8금","restock",null,false,s.gold>=8)
	elif pages>1:
		button(Rect2(1010,243,70,54),"<","page",-1,false,page>0)
		text("%d / %d"%[page+1,pages],1080,278,20,GRAY,100)
		button(Rect2(1180,243,70,54),">","page",1,false,page+1<pages)
	for k in mini(6,list.size()-page*6):
		ware(Rect2(434+k%2*412,305+int(k/2)*88,404,82),list[page*6+k],u)
	if not list:
		text("보관함 비어 있음" if bin==0 else "품절",434,440,21,GRAY,816)
	# ---- the piece in hand
	var box = Rect2(434,573,816,119)
	h.plate(box,TONES[c.rarity(pick)] if pick else LINE,Color("171b1c"))
	if not pick:
		return
	gear_icon(pick,Rect2(box.position+Vector2(10,12),Vector2(94,94)))
	var why = c.bar(pick,u)
	var x = box.position.x+118
	text(c.label(pick),x,box.position.y+32,h.fit(c.label(pick),206,22),TONES[c.rarity(pick)])
	var sort = c.kind(pick)+"  ·  "+(why if why else ("착용 중" if worn else c.bearer(pick)))
	text(sort,x+212,box.position.y+31,h.fit(sort,216,18),RED if why else GRAY,216,HORIZONTAL_ALIGNMENT_RIGHT)
	fold(c.effect(pick),x,box.position.y+61,428,19,TEAL)
	var art = c.GEAR[pick][0].get("art","")
	if art: # what the thing teaches him; the piece it would replace is lit on the left
		text(g.arts.LIST[art][0],x,box.position.y+109,18,GOLD)
		var from = h.span(g.arts.LIST[art][0],18)+14
		var tale = g.arts.LIST[art][5]
		text(tale,x+from,box.position.y+109,h.fit(tale,428-from,18),TEXT)
	elif not worn and not why and full and pick!="rohan_saddle":
		var swap = "교체 대상   "+c.label(u.gear[nook])
		text(swap,x,box.position.y+109,h.fit(swap,428,18),GOLD)
	var a = Rect2(box.end.x-258,box.position.y+20,248,80)
	var word = "교체" if full and pick!="rohan_saddle" else "장착"
	if worn:
		button(a,"해제","strip",pick)
	elif bin==1:
		var cost = c.price(pick)
		var fitted = not why and (not full or pick=="rohan_saddle")
		if not art and (not full or why):
			text("바로 장착" if fitted else "보관함으로",x,box.position.y+109,18,GOLD if fitted else GRAY)
		button(a,"구매  %d금"%cost,"purchase",pick,not why,s.gold>=cost)
	elif pick in s.resale:
		button(a,"재구매  %d금"%(c.worth(pick)/2),"buyback",pick,false,s.gold>=c.worth(pick)/2)
	else:
		button(Rect2(a.position,Vector2(140,80)),word,"equip",pick,true,not why)
		button(Rect2(a.position+Vector2(148,0),Vector2(100,80)),"판매 %d"%(c.worth(pick)/2),"sell",pick)

# As much of a list as a line holds; the dots say there is more, which the piece in hand tells in full.
func brief(v,width,size):
	var words = v.split("  ·  ")
	var line = words[0]
	for i in range(1,words.size()):
		if h.span(line+"  ·  "+words[i]+("" if i==words.size()-1 else "  …"),size)>width:
			return line+"  …"
		line += "  ·  "+words[i]
	return line

func ware(box,id,u):
	var c = r.company
	var why = c.bar(id,u)
	var held = id==pick
	h.plate(box,GOLD if held else (TONES[c.rarity(id)] if c.rarity(id)>1 and not why else LINE),Color("33260f") if held else INK)
	gear_icon(id,Rect2(box.position+Vector2(7,7),Vector2(68,68)))
	var x = box.position.x+86
	var note = why if why else (c.kind(id) if bin==0 else "%d금"%c.price(id))
	var side = h.span(note,18)
	text(c.label(id),x,box.position.y+33,h.fit(c.label(id),300-side,20),TONES[c.rarity(id)])
	text(brief(c.effect(id),306,18),x,box.position.y+62,18,TEAL)
	if why: # out of his reach: shown, but in the shade
		h.draw_rect(box.grow(-3),Color(.04,.05,.06,.58))
	text(note,x,box.position.y+33,18,RED if why else (GOLD if bin else GRAY),308,HORIZONTAL_ALIGNMENT_RIGHT)
	buttons.append([box,"piece",id])

# One-use items: always in stock, eight to a bag.
func pantry():
	var P = g.supplies
	text("소모품",32,222,23,GOLD)
	text("가방  %d / %d"%[P.total(),P.LIMIT],150,221,20,TEAL if P.total()<P.LIMIT else RED)
	var pages = ceili(P.ITEMS.size()/12.0)
	page = clampi(page,0,pages-1)
	button(Rect2(1000,170,76,54),"<","page",-1,false,page>0)
	text("%d / %d"%[page+1,pages],1080,206,20,GRAY,90)
	button(Rect2(1174,170,76,54),">","page",1,false,page+1<pages)
	for k in mini(12,P.ITEMS.size()-page*12):
		var id = P.ITEMS.keys()[page*12+k]
		var item = P.ITEMS[id]
		var box = Rect2(30+(k%3)*409,238+int(k/3)*112,402,106)
		var n = int(P.bag().get(id,0))
		h.plate(box,TEAL if n else LINE,INK)
		h.draw_rect(Rect2(box.position+Vector2(8,8),Vector2(90,90)),Color("0a0e10"))
		h.draw_texture_rect(texture("res://items/%s.png"%id),Rect2(box.position+Vector2(11,11),Vector2(84,84)),false)
		if n:
			h.outlined("×%d"%n,box.position.x+8,box.position.y+94,20,TEXT,86,HORIZONTAL_ALIGNMENT_RIGHT)
		text(item[0],box.position.x+108,box.position.y+30,h.fit(item[0],284,20),GOLD)
		fold(item[4],box.position.x+108,box.position.y+54,184,19,TEAL)
		button(Rect2(box.end.x-106,box.position.y+44,96,52),"%d 금"%P.price(id),"stockup",id,true,s.gold>=P.price(id) and P.total()<P.LIMIT)

func log_book():
	h.shade()
	h.sheet_of(Rect2(140,50,1000,620))
	h.runes("SAGA",Vector2(1000,92),2,Color("8a4a22"))
	h.royal("전투 기록",180,116,28,GOLD)
	# Two columns, newest first: who, against whom, what the dice said, what came of it.
	for i in mini(g.history.size(),10):
		var part = str(g.history[i]).split("   ",false)
		var box = Rect2(172+i%2*474,134+int(i/2)*88,462,80)
		h.draw_rect(box,Color(.36,.2,.08,.20 if i==0 else .09))
		h.draw_rect(Rect2(box.position,Vector2(5,box.size.y)),Color("a8761f") if i==0 else Color(.36,.2,.08,.4))
		var names = part[0].split(" > ") if part else []
		if names.size()<2 and part.size()>2 and part[1].strip_edges()==">":
			names = [part[0],part[2]]
			part = [part[0]]+Array(part).slice(3)
		var x = box.position.x+16
		var at = 0
		for name in names:
			if at: h.glyph("sword",Vector2(x+2,box.position.y+28),Color("8a4a22"),2)
			if at: x += 34
			var who = g.units.filter(func(u):return u.name==name)
			if not who: # gone from the field already
				for id in g.roster:
					if g.roster[id].name==name and g.SHOWCASE.find(id)>=0:
						who = [{art=g.SHOWCASE.find(id),evil=g.roster[id].side!="good"}]
						break
			if who:
				var frame = Rect2(x,box.position.y+10,60,60)
				h.face(who[0],frame,h.RED if who[0].evil else TEAL)
				x += 68
			at += 1
		var bits = Array(part).slice(1).map(func(e):return e.strip_edges().trim_prefix("·").strip_edges()).filter(func(e):return e!="")
		var hurt = ""
		for e in bits:
			if e.begins_with("피해 "): hurt = e.trim_prefix("피해 ")
		bits = bits.filter(func(e):return not e.begins_with("피해 "))
		bits = bits.filter(func(e):return e not in ["공격","반격"])
		var wide = box.end.x-x-(94 if hurt else 14)
		var title = "  >  ".join(names)
		if h.span(title,20)>wide and names.size()>1: # the picture says who struck
			title = names[1]
		text(title,x+4,box.position.y+33,h.fit(title,wide,20),TEXT)
		text(h.joined(bits,wide,19),x+4,box.position.y+61,19,GRAY)
		if hurt: # what came of it
			var none = hurt=="0"
			text("막음" if none else "-"+hurt,box.end.x-82,box.position.y+(49 if none else 53),21 if none else 34,GRAY if none else h.RED,72)
	if not g.history:
		text("기록 없음",150,360,22,GRAY,980)
	button(Rect2(490,588,300,66),"닫기","continue",null,true)

func music_label():
	return "음악   "+["꺼짐","작게","켜짐"][int(s.get("music",2))]

var plan_goal = 40

# A lord rising out of the frame, `tall` pixels high from his feet; what does not fit is cut at the edge.
func loom(id,box,tall):
	var art = g.SHOWCASE.find(id)
	var f = tall/float(g.GIANT.display_height(g,art))
	var base = Vector2(box.get_center().x,box.position.y+maxf(tall+6,box.size.y-8))
	if id in g.GIANT.RIDERS:
		stand(id,Vector2(box.get_center().x,box.end.y-6),f/g.GIANT.scale_for(g,art),box)
		return
	var all = Rect2((base-g.FOOT*f).round(),g.FRAME*f)
	var cut = all.intersection(box)
	if cut.has_area():
		standing_art(art,cut,Rect2((cut.position-all.position)/f,cut.size/f),f)

# Length, level, go.
func new_run():
	h.plate(Rect2(200,112,880,568),LINE,INK)
	h.trim(Rect2(200,112,880,568))
	text("원정 길이",240,162,22,GOLD)
	for i in 3:
		var e = r.RING.LENGTHS[i]
		var box = Rect2(240+i*270,182,260,196)
		var lit = plan_goal==e[0]
		buttons.append([box,"length",e[0]])
		h.plate(box,GOLD if lit else LINE,Color("3a2a14f5") if lit else Color("0d1216"))
		loom(r.RING.stage(r.data.stages[s.difficulty],e[0]-1).boss,Rect2(box.position+Vector2(6,6),Vector2(248,130)),[142,178,232][i])
		h.draw_rect(Rect2(box.position+Vector2(6,118),Vector2(248,72)),Color("0a0e10e8"))
		text(e[1],box.position.x,box.position.y+146,24,GOLD if lit else TEXT,260)
		text("%s  ·  %d전"%[e[2],e[0]],box.position.x,box.position.y+176,20,TEAL if lit else GRAY,260)
	text("난이도",240,424,22,GOLD)
	for i in 4:
		button(Rect2(240+i*203,440,191,66),r.TITLES[i],"level",i,r.LEVELS[i]==s.difficulty)
	var begun = not (s.get("draft",false) and s.army.is_empty())
	if begun:
		text("진행 중인 원정 초기화",200,556,20,h.RED,880)
	button(Rect2(240,580,150,78),"취소","title")
	var box = Rect2(406,580,292,78)
	button(box,"","oaths")
	var give = 3 if h.sunk(box) else 0
	r.oaths.draw(h,r.oaths.flag,box.position+Vector2(16,11+give),2)
	text(r.oaths.BANNERS[r.oaths.flag].name,box.position.x+76,box.position.y+34+give,21,GOLD)
	if r.oaths.vows:
		for i in r.oaths.vows.size():
			r.oaths.draw(h,r.oaths.vows[i],box.position+Vector2(74+i*32,43+give),1)
	else:
		text("맹세 없음",box.position.x+76,box.position.y+61+give,18,GRAY)
	h.glyph("right",box.position+Vector2(246,25+give))
	button(Rect2(714,580,326,78),"원정 시작","reset",null,true)

const CHANNELS = ["mix_battle","mix_world","mix_ui","mix_horn"]
const VOLUME = ["꺼짐","작게","보통"]

func settings():
	var panel = Rect2(181,110,918,555)
	h.plate(panel,LINE,INK)
	h.trim(panel)
	h.royal("원정 난이도",212,161,25,GOLD)
	for i in 4:
		button(Rect2(212+i*216,177,207,74),r.TITLES[i],"level",i,r.LEVELS[i]==s.difficulty)
	h.royal("소리와 연출",212,295,25,GOLD)
	var listening = g.foley.demo>=0
	if listening:text("미리듣기 중",442,292,20,TEAL)
	button(Rect2(644,254,207,54),"나팔   "+VOLUME[g.mix_level("mix_horn")],"mix","mix_horn",false,g.mix_level("mix_battle")>0)
	button(Rect2(860,254,207,54),"듣기 중지" if listening else "소리 미리듣기","audition",null,listening,g.mix_level("mix_world")>0 or g.mix_level("mix_battle")>0)
	for i in 3:
		var key = CHANNELS[i]
		var name = ["전투음","환경음","버튼음"][i]
		button(Rect2(212+i*216,312,207,74),name+"   "+VOLUME[g.mix_level(key)],"mix",key,false,s.sound)
	button(Rect2(860,312,207,74),music_label(),"music")
	button(Rect2(212,398,207,74),"효과음   "+("켜짐" if s.sound else "꺼짐"),"sound")
	button(Rect2(428,398,207,74),"진동·흔들림   "+("켜짐" if s.shake else "꺼짐"),"shake")
	button(Rect2(644,398,207,74),"섬광   "+("켜짐" if s.get("flash",true) else "꺼짐"),"flash")
	button(Rect2(860,398,207,74),"카메라   "+("켜짐" if s.get("camera",true) else "꺼짐"),"camera")
	h.royal("진행",212,520,25,GOLD)
	button(Rect2(212,540,207,74),"전투 속도   ×%d"%g.speed,"speed")
	button(Rect2(428,540,207,74),"자동 전투","auto")
	button(Rect2(644,540,207,74),"학습   "+("켜짐" if s.get("lessons",true) else "꺼짐"),"lessons")
	button(Rect2(860,540,207,74),"새 원정","new")
	text("비  alex36917 / Porrumentzio (CC BY)   ·   바람  Félix Blume   ·   효과음  Kenney",209,647,18,GRAY,862)

# ---- the heroes' orders for a battle that runs by itself
var auto_from = "settings"
const STAND = ["금지","보통","선호"]

func auto_battle():
	var will = s.get("heroic",{})
	var ids = g.deeds.LIST.keys()+["own"]
	for i in ids.size():
		var id = ids[i]
		var box = Rect2(30+i%3*410,98+int(i/3)*99,400,92)
		var now = int(will.get(id,0))
		buttons.append([box,"heroic",id])
		h.knob(box)
		if now>0:
			h.draw_rect(box.grow(-4),Color(GOLD,.9),false,3)
		var press_ = Vector2(0,3 if h.sunk(box) else 0)
		h.icon(h.DEEDS,h.DEED.find(id),Rect2(box.position+Vector2(12,18)+press_,Vector2(56,56)))
		if now<0:
			h.draw_rect(Rect2(box.position+Vector2(12,18)+press_,Vector2(56,56)),Color(.05,.04,.04,.66))
		var name = "고유 행동" if id=="own" else g.deeds.LIST[id][0]
		var words = "영웅별 고유 행동" if id=="own" else g.deeds.LIST[id][1]
		h.royal(name,box.position.x+80,box.position.y+34+press_.y,20,GRAY if now<0 else TEXT,200,HORIZONTAL_ALIGNMENT_LEFT)
		h.royal(STAND[now+1],box.end.x-114,box.position.y+34+press_.y,20,[h.RED,GRAY,GOLD][now+1],100,HORIZONTAL_ALIGNMENT_RIGHT)
		var rows = lines(words,310,18)
		for k in mini(2,rows.size()):
			text(rows[k],box.position.x+80,box.position.y+(68 if rows.size()<2 else 59+k*22)+press_.y,18,GRAY)
	h.royal("권능 배분",440,552,24,GOLD)
	for k in 3:
		button(Rect2(560+k*228,494,220,92),["굴림 우선","균형","행동 우선"][k],"thrift",k,int(s.get("thrift",1))==k)
	h.royal("원정 시작 시",40,653,23,GOLD)
	for k in 3:
		button(Rect2(207+k*243,606,232,76),["직접 조작","일반전만 자동","모두 자동"][k],"auto_start",k,int(s.get("auto_start",0))==k)
	button(Rect2(1010,606,240,76),"초기화","heroic_reset",null,false,not will.is_empty() or int(s.get("thrift",1))!=1 or int(s.get("auto_start",0))!=0)

func press(p):
	if drawn!=r.screen:
		return
	r.alert = ""
	toast = 0
	for b in buttons:
		if b[0].has_point(p):
			handle(b[1],b[2])
			return
	if r.screen=="deploy" and r.siege.on:
		PREP.tap(self,g.cell_at(g.field.board_point(p)))
	elif r.screen=="deploy":
		if p.y<h.B-h.DEEP:
			r.place(g.cell_at(g.field.board_point(p)))

func handle(action,arg):
	known.clear()
	if action not in ["ranks","rank",""]:
		ranking = false
	match action:
		"": pass
		"ranks": ranking = not ranking
		"rank":
			LINEUP.choose(s,arg)
			page = 0
			r.save()
		"bonds":
			bond_tab = arg
			page = 0
			r.screen = "bonds"
		"council":
			council_from = r.screen
			r.screen = "council"
		"online":g.online.open()
		"vs":g.online.press(arg)
		"camp":
			if r.screen!="member": # back from one of them: the same page again
				page = 0
			r.camp()
		"resume": g.suspend.resume()
		"withdraw":
			r.screen = ""
			r.withdraw()
		"gallery":
			g.open_stage(g.SHOWCASE.find("aragorn"),false,true)
		"quick": r.screen = "factions"
		"classic":
			g.suspend.clear()
			g.reset()
		"worth": worth = arg
		"house":
			var all = r.chronicle.houses()
			sides[arg[0]] = all[posmod(all.find(sides[arg[0]])+arg[1],all.size())]
		"reroll": seeds[arg] = randi()%100000
		"duel": r.skirmish(0,2,r.TRIALS.LIST.size()+1)
		"trial_menu","saga_menu","fort_menu","honours","rules","finale","factions","graves": r.screen = action
		"grave_page": r.chronicle.leaf = arg
		"annals":
			annals_from = r.screen
			r.annals.page = -1
			r.screen = "annals"
		"annal_page": r.annals.page = arg
		"again": r.chronicle.again()
		"march_on": r.front.march_on()
		"length": plan_goal = arg
		"peek": road.peek = arg
		"route":
			r.front.take(arg)
			r.open_map()
			r.save()
		"perk":
			r.perks.take(s.army[arg[0]],arg[1])
			g.sound(preload("res://reward_select.wav"),-4)
			if r.screen=="perk":
				r.open_map()
		"later":
			r.later = true
			r.open_map()
		"specialize":
			r.later = false
			r.screen = "perk"
		"rulepage":
			rule_page = arg
			rule_part = 0
		"rulepart": rule_part = arg
		"trial": r.skirmish(0,2,arg)
		"fort": r.hold_fort(arg)
		"profile": h.show_profile(arg[0],arg[1])
		"prep": PREP.handle(self,arg)
		"shield":
			s.shield = not s.get("shield",true)
			r.save()
		"might":
			s.might = not s.get("might",true)
			r.save()
		"audition":
			g.foley.demo = 0.0 if g.foley.demo<0 else -1.0
		"mix":
			if arg in CHANNELS and s.sound:
				s[arg] = (g.mix_level(arg)+1)%3
				g.refresh_levels()
				r.save()
		"flash":
			s.flash = not s.get("flash",true)
			r.save()
		"music":
			s.music = (int(s.get("music",2))+1)%3
			r.save()
		"settings","new","title","pause": r.screen = action
		"oaths":
			oaths_from = r.screen
			r.screen = action
		"plays": r.screen = action
		"lessons": s.lessons = not s.get("lessons",true)
		"recalled": recalled = "%d/%d"%[int(s.cleared),int(s.tally.fights)]
		"banner": r.oaths.flag = arg
		"vow": r.oaths.swear(arg)
		"auto":
			auto_from = r.screen
			r.screen = "auto"
		"heroic":
			var will = s.get("heroic",{})
			will[arg] = {0:1,1:-1,-1:0}[int(will.get(arg,0))]
			if will[arg]==0:
				will.erase(arg)
			s.heroic = will
			r.save()
		"auto_start":
			s.auto_start = arg
			r.save()
		"heroic_reset":
			s.auto_start = 0
			s.heroic = {}
			s.thrift = 1
			r.save()
		"thrift":
			s.thrift = arg
			r.save()
		"relics":
			page = 0
			kin_page = false
			look = ""
			r.screen = action
		"look": look = arg
		"kindred":
			page = 0
			kin_page = arg
		"heal": r.heal_all()
		"camera":
			s.camera = not s.get("camera",true)
			r.save()
		"shake":
			s.shake = not s.shake
			r.save()
		"treat":
			var patient=s.army[arg]
			var bill = r.journey.bill(patient)
			if bill and s.gold>=bill:
				patient.hurt = false
				patient.scar = 0
				s.gold -= bill
				r.save()
		"restock":
			if s.gold>=8:
				s.gold-=8
				s.market.ids=r.company.stock(4)
				r.save()
		"buy_mount": r.depot.buy(arg)
		"steed": r.depot.purchase_steed(s.army[index],arg)
		"change_steed": r.depot.change_steed(s.army[index],arg)
		"contract": r.depot.purchase(arg[0],arg[1])
		"gear","stable":
			shelf = 2 if action=="stable" else 0
			index = arg
			page = 0
			r.screen = "gear"
		"wearer":
			index = arg
			nook = 0
			page = 0
			if pick not in s.stash+s.resale+s.market.ids or not r.company.fits(pick,s.army[arg]):
				pick = "" # what suits him best comes to hand
		"bin":
			bin = arg
			page = 0
			pick = ""
		"piece": pick = arg
		"nook":
			nook = arg
			var his = s.army[index].gear
			if arg<his.size(): # his own piece in hand, or, asked again, the place meant for the one in hand
				pick = his[arg] if pick!=his[arg] else ""
		"javelin": JAVELIN.toggle(r,s.army[index])
		"shelf":
			shelf = arg
			page = 0
		"stockup":
			s.gold -= g.supplies.price(arg)
			g.supplies.gain(arg)
			g.sound(preload("res://reward_select.wav"),-6)
			r.save()
		"equip": r.company.equip(s.army[index],arg,nook)
		"strip": r.company.strip(s.army[index],arg)
		"sell": r.company.sell(arg)
		"purchase": r.company.buy(arg,s.army[index])
		"buyback": r.company.buyback(arg,s.army[index])
		"tactic":
			s.army[index].tactic = arg
			r.save()
		"continue": r.screen = ""
		"level":
			s.difficulty = r.LEVELS[arg]
			r.refresh()
			r.save()
		"sound":
			s.sound = not s.sound
			g.refresh_levels()
			r.save()
		"speed":
			g.speed = g.speed%3+1
			r.save()
		"reset":
			r.fresh(true)
			s = r.state
			s.goal = plan_goal
			r.refresh()
			r.oaths.begin()
			g.speed = 1
			r.camp()
			page = 0
		"start":
			if not r.raids.bars():r.start()
		"notes": noted = not noted
		"fight": r.fight()
		"form": r.formations.arrange(r,arg)
		"hire": r.recruits.open()
		"adjust": r.recruits.adjust(arg[0],arg[1])
		"reroll_units": r.recruits.reroll()
		"advise": r.recruits.advise()
		"confirm_hire":
			page = 0
			r.recruits.confirm()
		"page": page+=arg
		"member":
			index = arg
			r.screen = "member"
		"toggle":
			r.toggle(arg)
			if not r.alert:
				r.screen = "camp"
		"auto_pick":
			r.auto_pick()
			page = 0
		"expand": r.expand()
		"train": r.train(s.army[index],arg)
		"ride": r.remount(index,arg)
		"promote": r.change(index,arg)
		_:
			road.tie(self) # the camp may be the first page of a session
			road.handle(action,arg)

func stable(m):
	var d=r.depot
	var next=d.alternate(m)
	var active=g.roster[m.id].name+(" · "+d.db.steeds[m.steed].label if m.has("steed") else "")
	text(active,574,208,h.fit(active,342,21),GOLD)
	if next:
		button(Rect2(925,166,325,62),("하마" if "mounted" in g.roster[m.id].traits else "탑승")+" · "+g.roster[next].name,"ride",next,true)
	for i in d.STOCK.size():
		var key=d.STOCK.keys()[i]
		var entry=d.STOCK[key]
		var x=32+i*246
		h.plate(Rect2(x,247,234,134),LINE,INK)
		text("%s  × %d"%[entry[0],s.stable.get(key,0)],x,290,21,TEXT,234)
		button(Rect2(x+10,306,214,60),"구입  %d금"%entry[1],"buy_mount",key,false,s.gold>=entry[1])
	text("명마   ·   선택한 영웅 전용   ·   구매 즉시 탑승",34,427,20,GOLD)
	for i in d.db.steeds.size():
		var key=d.db.steeds.keys()[i]
		var item=d.db.steeds[key]
		var x=32+i*246
		var owned=r.company.owned(key)
		var fit=d.named(m,key)
		h.plate(Rect2(x,447,234,232),GOLD if fit else LINE,INK)
		if fit: # as he would look in the saddle
			var up = d.db.rides.get(m.id,m.id)
			stand(up,Vector2(x+112,531),.84,Rect2(x+6,450,222,84),true,d.coat({steed=key},up))
		else:
			h.draw_texture_rect(texture("res://market/eq_"+key+".png"),Rect2(x+78,453,78,78),false,Color(1,1,1,.55))
		text(item.label,x,552,21,GOLD if fit else TEXT,234)
		folded(d.EFFECT[key],x,587,234,18,TEAL)
		if owned and fit:
			var on = m.get("steed","")==key
			button(Rect2(x+10,608,214,59),"내리기" if on else ("갈아타기" if m.has("steed") else "탑승"),"change_steed",key,not on)
		else:
			button(Rect2(x+10,608,214,59),"보유 중" if owned else ("%d금"%item.cost if fit else "탑승 불가"),"steed",key,true,fit and not owned and s.gold>=item.cost)

func contracts():
	var allies=shelf==3
	var kind="allies" if allies else "devices"
	var list=r.depot.db[kind]
	var width=410 if allies else 308
	text("다음 전투만 참전  ·  한 부대 계약" if allies else "적이 중앙선에 진입하면 이동마다 하나씩 발동",36,213,22,GOLD)
	text("계약 완료" if allies and s.support else ("" if allies else "대기 중  %d개"%s.devices.size()),911,213,20,TEAL,330)
	for i in (3 if allies else 4):
		var idx=(i+int(s.cleared)+1)%list.size()
		var item=list[idx]
		var x=30+i*width
		var w=width-12
		h.plate(Rect2(x,244,w,407),LINE,Color("111515d0"))
		if allies:
			for j in item.ids.size():
				var c = Vector2(x+w/2+(j-(item.ids.size()-1)*.5)*127,440)
				stand(item.ids[j],c,1.8,Rect2(c-Vector2(90,182),Vector2(180,190)),false)
		else:
			h.draw_texture_rect(texture("res://market/trap_"+item.type+".png"),Rect2(x+w/2-66,293,132,132),false)
		text(item.label,x,486,23,GOLD,w)
		var details="전투 종료 시 이탈" if allies else item.desc
		folded(details,x,524,w,19,TEAL)
		button(Rect2(x+16,561,w-32,70),("계약" if allies else "구매")+"   %d금"%item.cost,"contract",[kind,idx],true,s.gold>=item.cost and (not allies or not s.support))
