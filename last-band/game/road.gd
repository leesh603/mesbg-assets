extends RefCounted
# Screens of the journey: title, chapter map, spoils and stops. Logic is in journey.gd.
const MARK = preload("res://marks.png")
const GOLD = Color("f4c77a")
const TEXT = Color("fcf3d9")
const GRAY = Color("bbb39b")
const TEAL = Color("85d6cb")
const RED = Color("f58667")
const LINE = Color("796440")
const INK = Color("111515f4")
const SCREENS = ["title","map","rally","reward","stop","perk","route","signets","shade","raid"]
var vistas = preload("res://vistas.gd").new()
var signal_at = -1.0
var began = -1.0 # when the opening of this act came up
var peek = null # a place further on that is being looked at: [col,lane]
var m # menu (camp.gd): text, button and portrait helpers
var h
var g
var r
var j
var s

func tie(menu):
	m = menu
	h = m.h
	g = m.g
	r = m.r
	j = r.journey
	s = r.state
	vistas.tie(menu)

func draw(menu):
	tie(menu)
	match r.screen:
		"title": title()
		"map": map()
		"rally": rally()
		"route": routes()
		"reward":
			if r.beacons.watch():answer()
			elif s.signets.offers:signets(true)
			else:reward()
		"signets":signets(false)
		"shade":r.shade.page(self)
		"raid":r.raids.page(self)
		"stop": stop()
		"perk": specialty()

func mark(kind,c,size=2,tint=Color.WHITE):
	var w = 24*size
	h.draw_texture_rect_region(MARK,Rect2((c-Vector2.ONE*w/2).round(),Vector2.ONE*w),Rect2(j.MARKS[kind]*24,0,24,24),tint)

# When the great deeds at the end of each chapter came to pass.
func year(now):
	if r.expanded() and now==0:return "제3시대 3018년"
	return YEARS[r.threat(now*5)/5]

const YEARS = ["제3시대 3019년","제3시대 3019년","제3시대 3019년","제3시대 3019년","제3시대 2941년","제3시대 2941년","제3시대 2941년","","제1시대 455년","제1시대 466년","제1시대 472년","제1시대 510년","제1시대 545년",""]

func header(name):
	m.topbar(name,"camp" if r.screen in ["map","route"] else "close_signets" if r.screen=="shade" else "",true,year(j.chapter()) if r.screen=="map" else "")

func purse():
	var gold = m.chip(h.R-16,134)
	var flags = m.chip(gold.position.x-10,130)
	var force = m.chip(flags.position.x-10,158)
	for i in j.MORALE:
		mark("morale",Vector2(flags.position.x+27+i*38,42),1.5,Color.WHITE if i<s.morale else Color(.25,.25,.27))
	mark("gold",Vector2(gold.position.x+26,42),1.5)
	h.glyph("blades",force.position+Vector2(6,10))
	m.text("%d / %d"%[m.r.points(),m.r.limit_points()],force.position.x+38,50,21,TEAL if m.r.points()<=m.r.limit_points() else RED)
	if h.gold_seen!=int(s.gold):
		if h.gold_seen>=0:
			h.g.sound(preload("res://coin.wav"),-10)
		h.gold_seen = int(s.gold)
	# Coins count up and down instead of jumping.
	if h.gold_shown<0 or absf(h.gold_shown-s.gold)<1:
		h.gold_shown = float(s.gold)
	else:
		h.gold_shown = lerpf(h.gold_shown,float(s.gold),.13)
	m.text(roundi(h.gold_shown),gold.position.x+50,50,23,TEXT if absf(h.gold_shown-s.gold)>1 else GOLD)

# ---- title
func title():
	h.herald.title(h,m,g,s)

# ---- chapter map
func place(col,lane):
	var many = s.road.cols[col].size()
	return Vector2(80+col*116,380+(lane-(many-1)*.5)*148)

func trail(a,b,color,dash):
	var n = int(a.distance_to(b)/(14 if dash else 9))
	for i in n+1:
		var p = (a.lerp(b,float(i)/n)/2).round()*2
		var size = 6 if dash else 8
		h.draw_rect(Rect2(p-Vector2.ONE*(size/2+2),Vector2.ONE*(size+4)),Color(.90,.77,.55,.55))
		h.draw_rect(Rect2(p-Vector2.ONE*size/2,Vector2.ONE*size),color)

# ---- the land of the chapter, drawn in ink on a sheet of its own
const CHART = preload("res://chart.png")
const STAMPS = ["range","peak","hills","wood","firs","tower","ruin","fire","marsh","rose"]
const LANDS = {"mirkwood":["wood","firs","wood","marsh","hills"],"lothlorien":["wood","wood","hills","firs","peak"],"erebor":["range","peak","firs","ruin","hills"],"dol_guldur":["firs","wood","tower","marsh","peak"],
	"minas_morgul":["range","peak","tower","fire","marsh"],"gorgoroth":["fire","range","peak","tower","fire"],"angband":["fire","range","range","peak","tower"],"gondolin":["range","peak","range","firs","tower"],"black_gate":["range","tower","marsh","fire","peak"],
	"pelennor":["hills","tower","wood","range","hills"],"isengard":["range","tower","firs","peak","wood"]}
var drawn_land = ""
var marks = []
var river = []

func survey():
	var key = "%d/%d"%[j.chapter(),int(s.road.seed)]
	if key==drawn_land:
		return
	drawn_land = key
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(key)
	var kinds = LANDS.get(r.stage_at(j.chapter()*5+4).map,["range","peak","hills","wood","firs","ruin"])
	river = []
	var x = rng.randf_range(230,620)
	var bend = rng.randf()*TAU
	for k in 34:
		var y = 122+k*17.0
		river.append(Vector2(x+sin(bend+k*.31)*34+sin(bend*2+k*.13)*46,y))
	marks = []
	var roads = []
	for col in 6:
		for lane in s.road.cols[col].size():
			for to in s.road.cols[col][lane].links:
				roads.append([place(col,lane),place(col+1,int(to))])
	for tries in 700:
		if marks.size()>=30:
			break
		var p = Vector2(rng.randf_range(maxf(h.L+80,-110),800),rng.randf_range(150,662))
		var clear = marks.all(func(m):return absf(m[1].x-p.x)>78 or absf(m[1].y-p.y)>52)
		for way in roads:
			clear = clear and Geometry2D.get_closest_point_to_segment(p,way[0],way[1]).distance_to(p)>52
		for col in 7:
			for lane in s.road.cols[col].size():
				var c = place(col,lane)
				clear = clear and (absf(c.x-p.x)>84 or absf(c.y-p.y)>76)
		for q in river:
			clear = clear and q.distance_to(p)>44
		if clear and not (p.x<h.L+(128 if h.L<=-90 else 10)+190 and p.y>540) and p.y<580 and not (p.x<h.L+400 and p.y<180) and not (p.x>600 and p.y<180):
			marks.append([kinds[rng.randi()%kinds.size()],p])
	marks.sort_custom(func(a,b):return a[1].y<b[1].y)

func chart():
	survey()
	var page = Rect2(h.L+(128 if h.L<=-90 else 10),94,854-h.L-(128 if h.L<=-90 else 10),612)
	h.sheet_of(page)
	h.ink = false
	var ink = Color("3e2210")
	for k in [[14,2,.75],[20,1,.5]]:
		var e = page.grow(-k[0])
		h.draw_rect(e,Color(ink,k[2]),false,k[1])
	for c in [page.position+Vector2(17,17),Vector2(page.end.x-17,page.position.y+17),page.end-Vector2(17,17),Vector2(page.position.x+17,page.end.y-17)]:
		h.draw_rect(Rect2(c-Vector2(6,6),Vector2(12,12)),Color("7c2f12"))
		h.draw_rect(Rect2(c-Vector2(2,2),Vector2(4,4)),Color("ead2a2"))
	var flow = river.filter(func(p):return p.x>page.position.x+24 and p.x<page.end.x-24)
	if flow.size()>1:
		h.draw_polyline(PackedVector2Array(flow),Color(ink,.8),11)
		h.draw_polyline(PackedVector2Array(flow),Color("b9b08a"),7)
	for m_ in marks:
		if m_[1].x>page.position.x+54:
			h.draw_texture_rect_region(CHART,Rect2((m_[1]-Vector2(40,32)).round(),Vector2(80,64)),Rect2(STAMPS.find(m_[0])*40,0,40,32),Color(1,1,1,.88))
	h.draw_texture_rect_region(CHART,Rect2(page.position.x+26,page.end.y-104,100,80),Rect2(360,0,40,32))
	h.ink = true
	m.text(r.job.name,page.position.x+36,page.position.y+50,27,GOLD)
	h.ink = false

# ---- the opening of an act: the land, the band coming in, and who waits at its end
func boss_label(last):
	return r.RING.HOST_NAME if last.get("nine",false) else g.roster[last.boss].name

func opening():
	var now = j.chapter()
	var last = r.stage_at(now*5+4)
	var act = r.RING.ACTS[now].slice(1,3) if r.expanded() and now<8 else vistas.ACTS[r.threat(now*5)/5]
	if began<0:
		began = g.clock
	var t = g.clock-began
	var ease = func(a,b):return smoothstep(a,b,t)
	vistas.draw(act[0],.12)
	# The lord of the act: a shape against the sky first.
	var u = g.roster[last.boss]
	var great = u.mm>=50 or u.role in ["monster","beast"]
	var box = Rect2(790,206,460,464) if great else Rect2(870,250,320,420)
	var lit = ease.call(1.7,2.7)
	if last.get("nine",false):
		box.position.x -= 94
		# The other eight climb the ridge before their captain steps into the light.
		for i in 8:
			var x = [571,651,731,811,1018,1083,1148,1213][i]
			var y = [578,560,548,542,542,548,560,578][i]
			var delay = .18*mini(i,7-i)
			var tint = Color(.46,.51,.64,.96*ease.call(.55+delay,1.9+delay))
			h.draw_set_transform(Vector2(x,y),0,Vector2(1,.2))
			h.draw_circle(Vector2.ZERO,46,Color(0,0,0,.6*tint.a))
			h.draw_set_transform(Vector2(2*x,0),0,Vector2(-1,1))
			m.stand(r.RING.NINE[i+1],Vector2(x,y),1.65,Rect2(x-79,y-175,158,180),false,"",tint)
	h.draw_set_transform(Vector2(box.get_center().x,vistas.FEET),0,Vector2(1,.2))
	h.draw_circle(Vector2.ZERO,190 if great else 86,Color(0,0,0,.5))
	h.draw_set_transform(Vector2(box.get_center().x*2,0),0,Vector2(-1,1)) # he looks at those who come
	m.stand(last.boss,Vector2(box.get_center().x,vistas.FEET+4),4.4 if great else 2.9,box,false,"",Color(.03,.02,.05).lerp(Color.WHITE,lit))
	h.draw_set_transform(Vector2.ZERO)
	vistas.band([[452,0],[352,34],[256,4],[164,38],[82,6]],1.6,-420*(1-ease.call(.1,1.7)))
	# Bars above and below, as for something told.
	h.draw_rect(Rect2(h.L,h.T,h.R-h.L,40),Color("05060a"))
	h.draw_rect(Rect2(h.L,h.B-40,h.R-h.L,40),Color("05060a"))
	for i in 10:
		h.draw_rect(Rect2(h.L,h.T+40,h.R-h.L,(228-h.T)*(1-i*.09)),Color(.02,.02,.04,.075))
	var a = ease.call(.3,.9)
	h.outlined("%s%d막"%[r.chronicle.label(),now+1],0,96-10*(1-a),27,Color(GOLD,a),1280)
	h.outlined(last.title,0,154,h.fit(last.title,900,52),Color(TEXT,ease.call(.6,1.2)),1280)
	if t>.9: h.herald.divider(h,Vector2(640,176),250*ease.call(.9,1.4))
	if year(now): h.outlined(year(now),0,208,20,Color(GRAY,ease.call(1.1,1.6)),1280)
	h.outlined(act[1],0,246 if year(now) else 214,22,Color(TEXT,ease.call(1.4,2.0)),1280)
	if lit>0: h.outlined(boss_label(last),box.position.x-60,h.B-11,h.fit(boss_label(last),box.size.x+120,25),Color(RED,lit),box.size.x+120)
	m.button(Rect2(536,h.B-116,230,70),"원정 지도","opened",null,true)

func map():
	if int(s.get("opened",-1))!=j.chapter() and int(s.road.col)==0:
		opening()
		return
	var road = s.road
	var now = int(road.col)
	h.hall()
	chart()
	header("%s%d막   %s"%[r.chronicle.label(),j.chapter()+1,r.stage_at(j.chapter()*5+4).title])
	tidings()
	r.shade.badge(m,h)
	if s.signets.held:
		m.button(Rect2(h.L+(128 if h.L<=-90 else 10)+12,607,112,72),"인장 %d"%s.signets.held.size(),"view_signets")
	if s.watch.escort or (not j.at_stop() and r.beacons.available()):
		var label = g.roster[s.watch.escort].name+"  ×2" if s.watch.escort else "봉화 선점  ·  지원군"
		h.plate(Rect2(596,152,240,38),Color("c7823c"),Color("341f19"))
		m.text(label,600,178,h.fit(label,230,20),GOLD,230)
	if s.signets.burden:
		h.plate(Rect2(318,152,240,38),Color("8e2118"),Color("3b1711"))
		m.text("다음 전투  적 %s +1"%r.SIGNS.FOES[s.signets.burden],318,178,20,Color("ffbe93"),240)
	var sheet_end = 846
	h.write("남은 재도전 %d"%maxi(0,r.front.tries()),sheet_end-250,140,20,Color("7c2f12"),236,HORIZONTAL_ALIGNMENT_RIGHT)
	if s.grit:
		var page = h.L+(128 if h.L<=-90 else 10)
		h.write("절치부심 %d단계   결투 · 용기 +%d%s"%[s.grit,s.grit,"  · 방어 +1" if s.grit>1 else ""],page+38,174,20,Color("7c2f12"))
	var ways = j.open()
	for col in 6:
		for lane in road.cols[col].size():
			for to in road.cols[col][lane].links:
				var walked = col<now and int(road.trail[col])==lane and (int(road.trail[col+1])==int(to) if col+1<now else true) if road.trail.size()>=now and col<now else false
				trail(place(col,lane),place(col+1,int(to)),Color("8c2a16") if walked else Color("4a2a14") if col==now and lane in ways and int(road.pick)==lane or col==now-1 and int(road.trail[col])==lane else Color("9a7547"),not walked)
	for col in 7:
		for lane in road.cols[col].size():
			var here = road.cols[col][lane]
			var c = place(col,lane)
			if col==now-1 and int(road.lane)==lane:
				mark("morale",c+Vector2(4,-58+sin(g.clock*3)*3),2)
			var ready = col==now and lane in ways
			var chosen = ready and j.node()==here
			var passed = col<now
			var size = 104 if here.kind=="boss" else 76
			var box = Rect2(c-Vector2.ONE*size/2,Vector2.ONE*size)
			h.draw_rect(Rect2(box.position+Vector2(4,5),box.size),Color(.24,.13,.05,.38))
			var edge = GOLD if chosen else (TEXT if ready else (RED if here.kind=="boss" else LINE))
			if ready and not chosen and fmod(g.clock,1.1)<.55:
				edge = TEAL
			if chosen:
				h.draw_rect(box.grow(6),Color(.55,.12,.04,.55+.25*sin(g.clock*5)))
			h.plate(box,edge,Color("3a2a14f5") if chosen else (Color("3a1b17f0") if here.kind in ["boss","elite"] else INK))
			var tint = Color.WHITE if not passed and (ready or here.kind=="boss") else Color(.52,.50,.48)
			if here.kind=="boss":
				m.portrait(r.stage_at(j.chapter()*5+4).boss,c,90,94)
			else:
				if here.get("rival") and not passed:
					m.portrait(here.rival.id,c-Vector2(0,9),50,60)
				else:
					mark(here.kind,c-Vector2(0,8),2,tint)
				h.write("숙적" if here.get("rival") and not passed else (r.front.SHORT[here.mission] if here.get("mission") else "이야기" if here.kind=="event" and r.stories.waiting() and not passed else j.NAMES[here.kind]),box.position.x,box.end.y-9,19,RED if (here.kind=="elite" or here.get("rival")) and ready else (TEXT if ready else GRAY),size)
			if peek and int(peek[0])==col and int(peek[1])==lane:
				h.draw_rect(box.grow(5),Color("1c5f63"),false,4)
			if ready:
				m.buttons.append([box.grow(8),"node",lane])
			elif not passed:
				m.buttons.append([box.grow(8),"peek",[col,lane]])
	if peek and (int(peek[0])<=now or int(peek[1])>=road.cols[int(peek[0])].size()):
		peek = null
	if peek:
		ahead(road.cols[int(peek[0])][int(peek[1])])
	else:
		panel()

# The lord's scheme and what the band has won for the last battle, under the chart.
func tidings():
	var F = r.front
	var x = h.L+(128 if h.L<=-90 else 10)+134
	var w = 846-x
	h.draw_rect(Rect2(x,594,w,100),Color("0c1113ec"))
	h.draw_rect(Rect2(x,594,w,100),LINE,false,2)
	h.draw_line(Vector2(x+12,644),Vector2(x+w-12,644),Color(LINE,.6),1)
	var gone = s.road.get("foiled",false)
	var plot = s.road.get("scheme","")
	if plot:
		m.text("계략",x+14,627,20,GRAY)
		m.text(F.SCHEMES[plot][0],x+62,627,20,GRAY if gone else RED)
		var from = x+76+h.span(F.SCHEMES[plot][0],20)
		var tip = "격파" if gone else "정예 격파 시 해제"
		m.text(F.SCHEMES[plot][1],from,627,h.fit(F.SCHEMES[plot][1],x+w-from-h.span(tip,19)-26,20),GRAY if gone else TEXT)
		m.text(tip,x+14,627,19,TEAL,w-28,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		m.text("계략",x+14,627,20,GRAY)
		m.text("없음",x+62,627,20,GRAY)
	var won = F.lines()
	m.text("결전",x+14,677,20,GRAY)
	var line = "  ·  ".join(won) if won else "승리마다 효과 1개"
	m.text(line,x+62,677,h.fit(line,w-76,20),TEAL if won else GRAY)

# Something further on: only what can be known from here.
func ahead(here):
	var F = r.front
	var x = 872
	h.sheet_of(Rect2(x-8,96,402,604))
	var boss = here.kind=="boss"
	var last = r.stage_at(j.chapter()*5+4)
	if here.kind in j.STOPS:
		mark(here.kind,Vector2(x+193,230),5)
		h.royal(j.NAMES[here.kind],x,352,36,GOLD,386)
		m.text({"rest":"회복 · 훈련 · 군기 · 전우","trade":"장비 · 병력 · 훈련 · 보급","event":"선택과 결과"}[here.kind],x,392,20,TEXT,386)
	elif boss:
		h.plate(Rect2(x+22,116,342,232),RED,Color("291b18"))
		m.portrait(last.boss,Vector2(x+193,236),230,160)
		h.royal(last.title,x+10,392,28,GOLD,366)
		m.text(boss_label(last),x,422,h.fit(boss_label(last),360,20),RED,386)
		m.text("결전 효과",x+24,464,20,GRAY)
		var won = F.lines()
		for i in mini(won.size(),4):
			m.text(won[i],x+24,494+i*27,h.fit(won[i],340,20),TEAL)
		if not won:
			m.text("없음",x+24,494,20,GRAY)
	else:
		mark(here.kind,Vector2(x+50,150),2.5)
		h.royal(j.NAMES[here.kind],x+92,162,28,RED if here.kind=="elite" else GOLD,284,HORIZONTAL_ALIGNMENT_LEFT)
		h.draw_line(Vector2(x+20,200),Vector2(x+366,200),LINE,1)
		m.text(r.TASKS[here.mission],x+24,230,25,TEXT)
		m.text(r.GOALS[here.mission],x+24,257,h.fit(r.GOALS[here.mission],340,20),GRAY)
		var sky = g.land.WEATHER.get(here.sky,null)
		m.text((sky[0]+"  ·  "+sky[1]) if sky else "맑음",x+24,284,20,TEAL if sky else GRAY)
		h.draw_line(Vector2(x+20,326),Vector2(x+366,326),LINE,1)
		var n = 2 if here.kind=="elite" else 1
		m.text("결전 효과",x+24,366,20,GRAY)
		m.text(F.text(here.mission,n),x+24,398,h.fit(F.text(here.mission,n),340,23),TEAL)
		if n>1:
			m.text("유물 전리품  ·  보상 +50%",x+24,436,20,GOLD)
			if F.plot():
				m.text("계략 해제   %s"%F.SCHEMES[F.plot()][0],x+24,468,20,RED)
	m.button(Rect2(x+22,604,342,74),"현재 위치","peek",null)

# ---- a new chapter: what the last one brought, and three roads to choose from
func routes():
	var F = r.front
	var last = r.stage_at(j.chapter()*5+4)
	vistas.draw("peak",.45)
	header("%s%d막   %s"%[r.chronicle.label(),j.chapter()+1,"후퇴 후 재집결" if s.grit else "행로 선택"])
	var old = s.get("act",{}) if s.grit else s.get("recap",{})
	h.plate(Rect2(40,108,330,578),LINE,INK)
	m.text("이번 막 전황" if s.grit else "%d막 결산"%int(old.get("chapter",j.chapter())),40,150,26,GOLD,330)
	var fell = old.get("fell",[])
	var rows = [["전투","%d승 %d패"%[int(old.get("won",0)),int(old.get("fights",0))-int(old.get("won",0))]],["처치",int(old.get("kills",0))],["획득 금화",int(old.get("gold",0))],["전사","%d명"%fell.size()]]
	for i in 4:
		m.text(rows[i][0],64,196+i*36,20,GRAY)
		m.text(rows[i][1],64,196+i*36,22,TEXT,282,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in mini(fell.size(),4):
		var box = Rect2(60+i*73,324,68,84)
		h.draw_rect(box,Color("0b0e12"))
		m.stand(fell[i],Vector2(box.get_center().x,box.end.y-8),.8,box.grow(-3))
		h.draw_rect(box,Color(.35,.05,.03,.25))
	h.draw_line(Vector2(60,424),Vector2(350,424),LINE,1)
	h.plate(Rect2(60,440,92,104),RED,Color("291b18"))
	m.portrait(last.boss,Vector2(106,492),80,94)
	m.text("다음 결전",166,464,20,RED)
	m.text(last.title,166,494,h.fit(last.title,188,22),TEXT)
	m.text(boss_label(last),166,522,h.fit(boss_label(last),188,20),GRAY)
	var plot = s.road.get("scheme","")
	if plot:
		m.text("계략   "+F.SCHEMES[plot][0],60,580,h.fit("계략   "+F.SCHEMES[plot][0],290,21),RED)
		m.text(F.SCHEMES[plot][1],60,610,h.fit(F.SCHEMES[plot][1],290,20),TEXT)
		m.text("정예 격파 시 해제",60,640,20,TEAL)
	var list = F.choose_from()
	for i in list.size():
		var e = F.ROUTES[list[i]]
		var late = smoothstep(i*.07,.24+i*.07,g.clock-h.wiped-.12)
		var box = Rect2(400,108+i*197+(1-late)*40,840,184)
		h.plate(box,LINE,INK)
		h.draw_rect(Rect2(box.position+Vector2(8,8),Vector2(10,168)),Color(GOLD,.55))
		h.royal(e[0],box.position.x+40,box.position.y+54,30,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT)
		m.text(e[1],box.position.x+40,box.position.y+90,h.fit(e[1],272,22),TEAL)
		var troop = F.guides(list[i])
		if troop:
			m.portrait(troop.id,box.position+Vector2(553,61),88,112)
			var title = troop.label
			m.text(title,box.position.x+250,box.position.y+53,h.fit(title,236,21),TEXT,236,HORIZONTAL_ALIGNMENT_RIGHT)
			m.text("첫 승리까지 동행",box.position.x+250,box.position.y+85,19,GOLD,236,HORIZONTAL_ALIGNMENT_RIGHT)
		var x = box.position.x+58
		for kind in e[2]:
			mark(kind,Vector2(x,box.position.y+136),1.8)
			m.text(j.NAMES[kind],x+26,box.position.y+143,20,GRAY)
			x += 116
		mark("elite",Vector2(x,box.position.y+136),1.8)
		m.text("정예 %s"%("많음" if e[3]>1 else "보통"),x+26,box.position.y+143,20,RED if e[3]>1 else GRAY)
		m.button(Rect2(box.end.x-210,box.position.y+53,186,78),"선택","route",list[i],true)

func panel():
	var here = j.node()
	var x = 872
	h.sheet_of(Rect2(x-8,96,402,604))
	if j.at_stop() and not r.raids.fighting():
		mark(here.kind,Vector2(x+193,230),5)
		h.royal(j.NAMES[here.kind],x,352,36,GOLD,386)
		m.text({"rest":"회복 · 훈련 · 군기 · 전우","trade":"장비 · 병력 · 훈련 · 보급","event":"선택과 결과"}[here.kind],x,392,20,TEXT,386)
		if here.kind=="event" and r.stories.waiting():
			m.text("이어지는 이야기",x,452,20,GRAY,386)
			m.text(r.stories.label(),x,486,h.fit(r.stories.label(),360,24),GOLD,386)
		m.button(Rect2(x+22,600,342,76),"입장","enter",null,true)
		return
	var job = r.job
	mark(here.kind,Vector2(x+50,150),2.5)
	var ill = r.hosts.BLIGHTS.get(job.get("blight",""),[])
	h.royal(job.raid_name if job.has("raid") else job.title if job.boss else j.NAMES[here.kind]+("  ·  "+ill[0] if ill else ""),x+92,148,27,GOLD if here.kind!="elite" else RED,284,HORIZONTAL_ALIGNMENT_LEFT)
	var plan = r.plan_of(job)
	var where = "%d / %d전  ·  %s%s"%[job.n,r.front.last(),job.name,"  ·  "+g.land.PLANS[plan][0] if plan else ""]
	if h.span(where,19)>290: # the name of the place stands over the map already
		where = "%d / %d전%s"%[job.n,r.front.last(),"  ·  "+g.land.PLANS[plan][0] if plan else ""]
	if ill:
		where = ill[1]
	m.text(where,x+92,176,h.fit(where,280,20),RED if ill else GRAY)
	h.draw_line(Vector2(x+20,200),Vector2(x+366,200),LINE,1)
	if job.get("story") and not job.has("raid"):
		m.text(job.story,x+24,227,h.fit(job.story,340,21),GOLD)
	else:
		m.text(r.TASKS[job.mission],x+24,230,25,TEXT)
	var task="나즈굴 9기  ·  동쪽 → 서쪽 → 북쪽" if job.get("nine",false) else r.GOALS[job.mission]
	m.text(task,x+24,257,h.fit(task,340,20),GRAY)
	var sky = g.land.WEATHER.get(job.modifier,null)
	var omen = g.land.HORDES.get(job.modifier,"")
	if sky or omen:
		h.glyph("rain" if sky else "skull",Vector2(x+22,267))
		m.text((sky[0]+"  ·  "+sky[1]) if sky else omen,x+58,287,20,TEAL if sky else RED)
	var realm = g.run.realms.of(job)
	var told = g.run.scenes.plan(job)
	if told: # names only: what they do is told where the band takes its places
		var names = ([realm.split("  ·  ")[0]] if realm else [])+Array(told.map(func(e):return e[0]))
		while names.size()>1 and h.span(" · ".join(names),19)>300: # the events matter more than the place
			names.pop_front()
		realm = "  ·  ".join(names)
	if realm:
		var row = 316 if sky or omen else 287
		h.glyph("eye",Vector2(x+22,row-20))
		realm = h.close(realm,310,19)
		m.text(realm,x+58,row,h.fit(realm,310,19),Color("e8a05a"),310,HORIZONTAL_ALIGNMENT_LEFT)
	h.draw_line(Vector2(x+20,326),Vector2(x+366,326),LINE,1)
	m.text("적군  %d명"%job.ids.size(),x+24,355,20,RED)
	if job.get("rival"):
		var name = r.company.rival_name(job.rival)
		m.text(name,x+130,355,h.fit(name,232,19),GOLD,232,HORIZONTAL_ALIGNMENT_RIGHT)
	var ids = {}
	if job.boss:
		ids[job.boss] = maxi(1,job.ids.count(job.boss))
	for id in job.ids:
		if id!=job.boss:
			ids[id] = ids.get(id,0)+1
	var i = 0
	for id in ids:
		if i==8:
			break
		var box = Rect2(x+22+(i%4)*87,362+int(i/4)*83,81,78)
		h.plate(box,Color("825249"),Color("291b18"))
		m.stand(id,Vector2(box.get_center().x,box.end.y-8),.84,box.grow(-4))
		if ids[id]>1:
			h.outlined("×%d"%ids[id],box.position.x,box.end.y-8,19,TEXT,box.size.x-8,HORIZONTAL_ALIGNMENT_RIGHT)
		i += 1
	if not job.boss:
		h.glyph("crown",Vector2(x+24,531))
		var brings = r.front.text(job.mission,2 if job.elite else 1)
		m.text(brings,x+62,552,h.fit(brings,300,20),TEAL)
	if job.get("goal"):
		var side = r.company.GOALS[job.goal]
		h.glyph("auto",Vector2(x+24,557))
		m.text(side[0],x+62,578,20,TEXT)
		m.text("+%d금"%side[1],x+110,578,20,GOLD,252,HORIZONTAL_ALIGNMENT_RIGHT)
	mark("gold",Vector2(x+38,594),1.2)
	m.text("+%d"%(r.pay()+15*int("coin" in s.signets.held)),x+58,601,20,GOLD)
	m.text(j.prize_label(here.kind),x+140,600,19,TEXT,222,HORIZONTAL_ALIGNMENT_RIGHT)
	var wants = r.recruits.needs()
	m.button(Rect2(x+22,612,132,72),"작전 회의","council")
	if wants:
		h.stud(Vector2(x+126,618),3)
	m.button(Rect2(x+164,612,200,72),"출전 배치","start",null,true)

# ---- cards shared by spoils and stops
func offer(box,item,action,arg,state=""):
	var late = smoothstep(arg*.07,.24+arg*.07,g.clock-h.wiped-.12)
	box.position.y += (1-late)*70 # cards are dealt one after another
	var words = j.describe(item)
	var rare = item.kind=="relic" or item.kind=="gear" and r.company.rarity(item.id)>1
	h.plate(box,GOLD if rare else LINE,Color("2c2212f6") if rare else INK)
	var c = Vector2(box.get_center().x,box.position.y+96)
	h.draw_rect(Rect2(box.position+Vector2(14,14),Vector2(box.size.x-28,166)),Color("0a0e10"))
	match item.kind:
		"relic": h.draw_texture_rect(m.texture("res://relics/relic_%s.png"%item.id),Rect2(c-Vector2(62,76),Vector2(124,124)),false)
		"troop": m.stand(item.id,c+Vector2(0,74),1.75,Rect2(box.position+Vector2(14,14),Vector2(box.size.x-28,166)))
		"drill":
			m.stand(s.army[int(item.who)].id,c+Vector2(-34,74),1.65,Rect2(box.position+Vector2(14,14),Vector2(box.size.x-28,166)),true,r.depot.appearance(s.army[int(item.who)]),Color.WHITE,m.JAVELIN.active(s.army[int(item.who)]))
			mark("drill",c+Vector2(66,24),2.5)
		"fire":
			for k in 2:
				var who = r.fellows.find(int([item.a,item.b][k]),s.army)
				if who:
					m.stand(who.id,c+Vector2(-72+k*144,74),1.5,Rect2(box.position+Vector2(14,14),Vector2(box.size.x-28,166)),true,r.depot.appearance(who),Color.WHITE,m.JAVELIN.active(who))
			mark("rest",c+Vector2(0,36),2.5+.12*sin(g.clock*9))
			if r.fellows.find(int(item.a),s.army): m.text("전우",box.position.x,box.position.y+40,20,GOLD,box.size.x)
		"wake": h.draw_texture_rect_region(h.LORE,Rect2(c-Vector2(60,60),Vector2(120,120)),Rect2(8*24,0,24,24))
		"raise":
			var who = j.returning(item)
			if who:
				m.stand(who.id,c+Vector2(0,72),1.62,box.grow(-15).intersection(Rect2(c.x-150,c.y-80,300,158)),true,r.depot.appearance(who),Color.WHITE,m.JAVELIN.active(who))
		"room": mark("trade",c,5)
		"item":
			for k in item.ids.size():
				h.draw_texture_rect(m.texture("res://items/%s.png"%item.ids[k]),Rect2(c+Vector2(-112+k*114,-54),Vector2(108,108)),false)
		"gear": h.draw_texture_rect(m.texture("res://gear/%s.png"%item.id),Rect2(c-Vector2(62,76),Vector2(124,124)),false)
		_: mark(item.kind,c,5)
	# What it brings: one line, two, or three closer together; smaller before an item of the list is torn apart.
	var width = box.size.x-24
	var size = 20
	var rows = [words[1]]
	if h.span(words[1],20 if "  ·  " in words[1] else 18)>width:
		while size>18 and Array(words[1].split("  ·  ")).any(func(v):return h.span(v,size)>width): size -= 1
		rows = m.BREAKS.rows(words[1],width,size,h.FONT,3,"  ·  ")
		if rows.size()>2:
			size = 18
			rows = m.BREAKS.rows(words[1],width,size,h.FONT,3,"  ·  ")
	m.text(words[0],box.position.x+10,box.position.y+(218 if rows.size()<3 else 210),h.fit(words[0],box.size.x-24,24),GOLD if rare else TEXT,box.size.x-20)
	if rows.size()>1:
		for k in mini(3,rows.size()):
			m.text(rows[k],box.position.x+10,box.position.y+(245+k*24 if rows.size()<3 else 231+k*19),size,GRAY,box.size.x-20)
	else:
		m.text(words[1],box.position.x+10,box.position.y+252,h.fit(words[1],box.size.x-24,20),GRAY,box.size.x-20)
	if item.kind=="relic" and r.hoard.family(item.id):
		var key = r.hoard.family(item.id)
		var have = r.hoard.count(key)+int(item.id not in s.relics)
		m.text("%s  %d/%d"%[r.hoard.SETS[key][0],have,r.hoard.SETS[key][2]],box.position.x+10,box.position.y+172,19,h.GREEN if have>=r.hoard.SETS[key][2] else GOLD,box.size.x-20)
	if item.kind=="gear" and r.company.bearer(item.id):
		m.text(r.company.bearer(item.id),box.position.x+10,box.position.y+172,19,GRAY,box.size.x-20)
	var tag = Rect2(box.position.x+14,box.end.y-72,box.size.x-28,58)
	if state:
		m.button(tag,state,"",null,false,false)
	else:
		m.button(tag,"%d 금화"%int(item.cost) if item.has("cost") else "선택",action,arg,not item.has("cost"),not item.has("cost") or s.gold>=item.cost)

# Keep the three loot actions unchanged. Browse comrades in the space
# below them. The arrows move a page, the portraits change only the pick.
func roll(i):
	var who = j.returning(s.loot[i])
	if not who:return
	var all = s.graves
	var index = all.find_custom(func(t):return is_same(t,who))
	var start = index/6*6
	h.plate(Rect2(40,490,1200,88),LINE,INK)
	m.text("귀환할 전우 선택",60,525,22,GOLD)
	m.text("부상 상태로 합류",60,558,19,GRAY)
	m.button(Rect2(260,500,68,68),"<","seek",[i,all[maxi(0,start-6)].no],false,start>0)
	for k in range(start,mini(start+6,all.size())):
		var other = all[k]
		var box = Rect2(340+(k-start)*88,498,80,72)
		var chosen = index==k
		h.plate(box,GOLD if chosen else LINE,Color("594220") if chosen else Color("10151b"))
		m.stand(other.id,box.get_center()+Vector2(0,32),.86,box.grow(-3))
		if not chosen:m.buttons.append([box,"seek",[i,other.no]])
	m.button(Rect2(868,500,68,68),">","seek",[i,all[mini(all.size()-1,start+6)].no],false,start+6<all.size())
	var head = "%d/%d   ·   참전 %d회"%[index+1,all.size(),int(who.battles)]
	m.text(head,956,525,h.fit(head,268,20),TEXT)
	var mate = r.fellows.mate(who)
	var line = "전우  "+r.company.called(mate) if mate else "%d전 실종  ·  처치 %d명"%[int(who.get("fell",0))+1,int(who.get("kills",0))]
	m.text(line,956,557,h.fit(line,268,19),TEAL if mate else GRAY)

func reward():
	vistas.draw("field")
	vistas.band([[150,0],[262,34],[372,6],[486,38],[604,2],[718,34],[828,8]])
	header("전리품")
	var n = s.loot.size()
	h.outlined("%d택 1"%n,0,116,23,TEXT,1280)
	for i in n:
		offer(Rect2(640-(n*352-24)/2.0+i*352,132,328,350),s.loot[i],"take",i)
		if s.loot[i].kind=="raise" and g.clock-h.wiped>.65:roll(i)
	var v = s.signets
	if v.deal and not v.burden:
		h.plate(Rect2(40,587,884,98),Color("995743"),Color("1d1114f9"))
		h.glyph("skull",Vector2(64,620))
		m.text("금단의 전리품",114,627,24,GOLD)
		m.text("다음 전투에서 적 전체 %s +1"%r.SIGNS.FOES[v.deal],114,661,21,RED)
		m.button(Rect2(558,600,348,72),"위험 감수   +%d금"%v.bonus,"bargain")
	elif v.burden:
		h.plate(Rect2(40,587,884,98),LINE,INK)
		m.text("금화 +%d 획득   ·   다음 전투에서 적 전체 %s +1"%[v.bonus,r.SIGNS.FOES[v.burden]],50,646,23,GOLD,864)
	m.button(Rect2(970,600,270,72),"건너뛰기","skip")

func signets(pick):
	var book = r.SIGNS
	var v = s.signets
	h.hall()
	header("원정의 인장" if pick else "보유 인장")
	if not pick:
		for i in book.HOUSES.size():
			var house = book.HOUSES.keys()[i]
			var info = book.HOUSES[house]
			var n = book.count(s,house)
			var x = 32+i*306
			var tone = Color(info[2])
			h.plate(Rect2(x,116,294,440),tone,INK)
			m.text("%s   %d/3"%[info[0],n],x,162,24,tone,294)
			m.text("2종  ·  "+info[1],x,198,20,TEXT if n>=2 else GRAY,294)
			var y = 236
			for id in book.BOOK:
				var row = book.BOOK[id]
				var owned = id in v.held
				if row[1]!=house:continue
				h.draw_texture_rect(m.texture("res://gear/%s.png"%row[2]),Rect2(x+8,y,60,60),false,Color.WHITE if owned else Color(1,1,1,.28))
				m.text(row[0],x+74,y+21,21,tone if owned else Color("858c8e"))
				m.text(row[3],x+74,y+49,h.fit(row[3],210,19),TEXT if owned else Color("858c8e"))
				y+=98
		m.text("흐린 인장은 아직 획득하지 않았습니다.",0,597,20,GRAY,1280)
		m.button(Rect2(458,610,364,76),"지도 보기","close_signets",null,true)
		return
	h.outlined("이번 원정이 끝날 때까지 유지됩니다. 같은 계열 두 개를 모으면 추가 효과가 열립니다.",0,141,22,TEXT,1280)
	for i in v.offers.size():
		var id = v.offers[i]
		var row = book.BOOK[id]
		var info = book.HOUSES[row[1]]
		var tone = Color(info[2])
		var x = 67+i*388
		var n = book.count(s,row[1])
		h.plate(Rect2(x,171,370,376),tone,INK)
		m.text("%s   %d → %d"%[info[0],n,n+1],x,210,21,tone,370)
		h.draw_texture_rect(m.texture("res://gear/%s.png"%row[2]),Rect2(x+127,216,116,116),false)
		m.text(row[0],x,359,27,GOLD,370)
		m.text(row[3],x,392,22,TEXT,370)
		h.draw_line(Vector2(x+24,410),Vector2(x+346,410),LINE,1)
		m.text(("조합 완성" if n==1 else ("활성 중" if n else "2종"))+"  ·  "+info[1],x,443,20,TEAL if n else GRAY,370)
		m.button(Rect2(x+22,461,326,66),"인장 새기기","keep_signet",id,true)
	var available = not v.changed and book.pool(s).size()>=3
	m.button(Rect2(420,586,440,76),"후보 교체   %d금  ·  1회"%book.FEE if available else "후보 교체 불가","redraw_signets",null,false,available and s.gold>=book.FEE)

# One fighter, three specialties.
func specialty():
	var i = r.perks.waiting()
	if i<0:
		r.open_map()
		return
	var u = s.army[i]
	var base = g.roster[u.id]
	vistas.draw("camp",.42)
	header("특기")
	h.plate(Rect2(40,112,330,560),GOLD,INK)
	for k in 9:
		h.draw_rect(Rect2(48,430-k*26,314,26),Color(1,.8,.4,.012*(9-k)))
	m.portrait(u.id,Vector2(205,330),272,300)
	m.text(base.name,40,540,h.fit(base.name,300,25),GOLD,330)
	m.text("영웅" if base.hero else (r.data.veterancy[r.rank_of(u)-1].name if r.rank_of(u) else "신병"),40,572,20,TEAL,330)
	var have = u.get("perks",[])
	m.text("  ·  ".join(have.map(func(id):return r.perks.LIST[id][0])),48,612,h.fit("  ·  ".join(have.map(func(id):return r.perks.LIST[id][0])),300,20),TEXT,314)
	m.text("%d전"%u.battles,40,646,20,GRAY,330)
	var list = r.perks.offer(u)
	for k in list.size():
		var e = r.perks.LIST[list[k]]
		var late = smoothstep(k*.07,.24+k*.07,g.clock-h.wiped-.12)
		var box = Rect2(400,112+k*164+(1-late)*40,840,150)
		h.plate(box,LINE,INK)
		h.draw_rect(Rect2(box.position+Vector2(8,8),Vector2(10,134)),Color(GOLD,.55))
		m.text(e[0],box.position.x+42,box.position.y+62,30,GOLD)
		m.text(e[1],box.position.x+42,box.position.y+106,22,TEAL)
		m.button(Rect2(box.end.x-210,box.position.y+36,186,78),"선택","perk",[i,list[k]],true)
	m.button(Rect2(970,612,270,60),"나중에","later")
	var rest = s.army.filter(func(w):return r.perks.owed(w)>0).size()
	if rest>1:
		m.text("대기 %d명"%rest,400,650,20,GRAY)

func stop():
	var st = s.stop
	vistas.draw(vistas.of(st))
	if st.kind=="event":
		vistas.band([[900,0],[992,34],[1088,4],[1184,36]])
		header(j.NAMES[st.kind])
		happening(st)
		return
	if st.kind=="rest": # round the fire
		vistas.band([[430,8],[322,34],[850,10],[214,4],[112,36]])
		vistas.fire(Vector2(640,656),1.6)
	else:
		vistas.band([[116,0],[222,34],[326,6],[436,38],[540,2]])
	header(j.NAMES[st.kind])
	var n = st.offers.size()
	var w = 292 if n==4 else 328
	h.outlined("거래" if st.kind=="trade" else "%d택 1"%n,0,116,23,TEXT,1280)
	for i in n:
		var taken = i in j.used()
		var state = "완료" if taken else ("마감" if j.spent() else "")
		offer(Rect2(640-(n*(w+20)-20)/2.0+i*(w+20),132,w,350),st.offers[i],"buy",i,state)
	m.button(Rect2(970,596,270,76),"출발","leave",null,j.spent() or st.kind=="trade")

# Broken between phrases, see breaks.gd. `most` is how many lines the page has room for.
func lines(text,size,width,most=0): return m.BREAKS.rows(text,width,size,h.FONT,most)

var cast_at = -9.0 # when the die of an event left the hand
var fell = false

func lead_people(): # whose die it is: that of the greatest in the band
	var men = s.army.filter(func(u):return u.get("field",true))
	men.sort_custom(func(a,b):return g.roster[a.id].points>g.roster[b.id].points)
	return g.roster[men[0].id].faction if men else "original"

# The scroll on the left, the place itself and the band on the right.
const PAGE = Rect2(20,92,780,606)

func happening(st):
	var T = r.stories
	var view = T.scene(st)
	h.sheet_of(PAGE)
	var x = PAGE.position.x+44
	var w = PAGE.size.x-88
	var c = PAGE.get_center().x
	if st.has("tale"):
		var parts = T.LIST[st.tale[0]].parts.size()
		for k in parts:
			h.gem(Vector2(c+(k-(parts-1)/2.0)*30,122),8 if k==int(st.tale[1]) else 5,Color("8c2a16") if k<=int(st.tale[1]) else Color("b79a68"))
	else:
		mark("event",Vector2(c,122),1.3)
	m.text(view[0],x,172,h.fit(view[0],w,30),GOLD,w)
	var story = lines(view[1],20,w)
	for i in story.size():
		m.text(story[i],x,206+i*27,20,GRAY,w)
	if st.done:
		var act = view[2][int(st.done[0])]
		m.text(act.a,x,306,24,TEAL,w)
		if st.has("die"): # it falls before the story goes on
			var won = int(st.die[0])>=int(st.die[1])
			var t = g.clock-cast_at
			if t<g.dice.FALL+.75:
				if t>=g.dice.FALL and not fell:
					fell = true
					g.foley.play("seal",-5)
				h.royal("%d+"%int(st.die[1]),x,382,30,Color(.36,.2,.08),w)
				g.dice.great(h,Vector2(c,484),102,lead_people(),int(st.die[0]),t,won)
				if t>=g.dice.FALL:
					h.royal("성공" if won else "실패",x,612,36,Color("2f6b2a") if won else Color("8c2a16"),w)
				m.buttons.append([Rect2(h.L,h.T,h.R-h.L,h.B-h.T),"land",null])
				return
			g.dice.face(h,Rect2(x+w-68,268,68,68),lead_people(),int(st.die[0]))
			h.write("성공" if won else "실패",x+w-160,310,20,Color("2f6b2a") if won else Color("8c2a16"),84,HORIZONTAL_ALIGNMENT_RIGHT)
		var tail = lines(str(st.get("tail","")),21,w)
		for i in tail.size():
			m.text(tail[i],x,350+i*30,21,TEXT,w)
		h.draw_line(Vector2(c-190,414),Vector2(c+190,414),Color(.36,.2,.08,.45),2)
		var rows = st.text.split("\n")
		for i in mini(rows.size(),4):
			m.text(rows[i],x,452+i*33,h.fit(rows[i],w,23),GOLD,w)
		m.button(Rect2(c-170,594,340,78),"출발","leave",null,true)
		return
	if st.has("riddle"):
		var q = T.riddle()
		m.text("%d / %d"%[int(st.riddle.at)+1,st.riddle.turns.size()],x,314,20,TEAL,w)
		var ask = lines(q[0],25,w,3)
		for i in ask.size():
			m.text(ask[i],x,362+i*36,25,TEXT,w)
		var wide = (w-32)/3.0
		for i in 3:
			m.button(Rect2(x+i*(wide+16),520,wide,84),q[1][i],"answer",i)
		return
	var acts = view[2]
	var tall = 400.0/maxi(3,acts.size())
	var top = 270+(400-tall*acts.size())/2.0
	for i in acts.size():
		var act = acts[i]
		var box = Rect2(x-14,top+i*tall,w+28,tall-10)
		var mate = T.helper(act.n) if act.has("n") else null
		h.draw_rect(box,Color(.36,.2,.08,.10) if not mate else Color(.62,.42,.08,.20))
		h.draw_rect(Rect2(box.position,Vector2(5,box.size.y)),Color("a8761f") if mate else Color(.36,.2,.08,.45))
		var left = box.position.x+22
		if act.has("n"): # who knows this way
			var face = Rect2(left,box.position.y+(box.size.y-64)/2,64,64)
			if mate:
				h.face({art=g.SHOWCASE.find(mate.id),evil=false},face,GOLD)
			else:
				h.slot(face,Color(LINE,.5))
				h.glyph("plus",face.position+Vector2(11,11),Color(1,1,1,.3),3)
			left += 80
		var right = box.end.x-190
		m.text(act.a,left,box.position.y+36,h.fit(act.a,right-left,24),TEXT,right-left,HORIZONTAL_ALIGNMENT_LEFT)
		if act.has("n"):
			var name = r.company.called(mate).split("(")[0] if mate else T.who(act.n)+" 필요"
			var from = left+h.span(act.a,24)+16
			if from+h.span(name,19)<right: m.text(name,from,box.position.y+35,19,GOLD if mate else GRAY,0,HORIZONTAL_ALIGNMENT_LEFT)
		# What it promises, one after another, on three lines at most.
		var at = Vector2(left,box.position.y+64)
		for row in T.rows(act):
			var long = h.span(row[0],20)
			if at.x>left and at.x+long>right:
				at = Vector2(left,at.y+25)
			m.text(row[0],at.x,at.y,h.fit(row[0],right-at.x,20),RED if row[1] else TEAL,0,HORIZONTAL_ALIGNMENT_LEFT)
			at.x += long+26
		m.button(Rect2(box.end.x-176,box.position.y+(box.size.y-76)/2,164,76),"선택","choose",i,true,T.open(act))

func handle(action,arg):
	if r.screen=="reward" and r.beacons.watch() and action!="call_escort":return
	match action:
		"remuster":
			if r.rally(arg):g.sound(g.foley.BANNER,-5)
		"leave_banner":
			if r.screen=="rally":r.screen = "over"
		"opened":
			s.opened = j.chapter()
			began = -1.0
			r.save()
		"node":
			peek = null
			j.pick(arg)
		"call_escort":
			if r.screen=="reward" and r.beacons.choose(arg):
				signal_at = -1.0
				r.save()
				g.sound(preload("res://reward_select.wav"))
		"view_signets": r.screen = "signets"
		"shade": r.screen = "shade"
		"shade_act":
			if r.screen=="shade" and r.shade.act(arg):
				g.foley.play("screech" if r.shade.ACTS[arg][2]>0 else "seal",-14)
		"close_signets": r.screen = "map"
		"redraw_signets","keep_signet","bargain":
			if r.screen!="reward":return
			var done = false
			match action:
				"redraw_signets": done = r.SIGNS.redraw(s)
				"keep_signet": done = r.SIGNS.keep(s,arg)
				"bargain": done = r.SIGNS.bargain(s)
			if done:
				r.save()
				g.sound(preload("res://reward_select.wav"))
		"seek":
			if j.seek(arg[0],arg[1]):g.foley.play("seal",-16,.94)
		"take":
			if r.screen!="reward" or s.signets.offers or not j.take(arg):return
			g.sound(preload("res://reward_select.wav"))
			r.screen = "route" if r.front.waiting() else "map"
		"skip":
			if s.signets.offers:return
			s.loot = []
			r.save()
			r.screen = "route" if r.front.waiting() else "map"
		"raid":
			if r.screen=="raid" and r.raids.choose(arg):
				if r.screen=="raid" and r.raids.raid().has("die"):
					cast_at = g.clock
					fell = false
					g.stirred = g.clock+g.dice.FALL
					g.sound(preload("res://dice_roll.wav"),-3)
				else:
					cast_at = -9.0
					g.sound(preload("res://ui_confirm.wav"))
		"raid_on":
			if r.screen=="raid":r.raids.proceed()
		"enter":
			if r.raids.fighting():
				r.start()
				return
			if r.raids.bars():return
			j.enter()
			r.screen = "stop"
		"buy":
			j.buy(arg)
			if not r.alert:
				g.sound(preload("res://reward_select.wav"))
		"choose":
			j.choose(arg)
			if s.stop and s.stop.has("die"):
				cast_at = g.clock
				fell = false
				g.stirred = g.clock+g.dice.FALL
				g.sound(preload("res://dice_roll.wav"),-3)
				return
			g.sound(preload("res://ui_confirm.wav"))
		"answer":
			g.sound(preload("res://reward_select.wav") if r.stories.answer(arg) else preload("res://ui_confirm.wav"))
		"land": cast_at = minf(cast_at,g.clock-g.dice.FALL) if g.clock-cast_at<g.dice.FALL else -9.0
		"leave":
			j.leave()
			r.screen = "route" if r.front.waiting() else "map"
		"map": r.open_map()

func answer():
	var house = r.beacons.watch()
	if signal_at<0 or signal_at>g.clock:signal_at = g.clock
	var elapsed = g.clock-signal_at
	h.draw_rect(Rect2(h.L,h.T,h.R-h.L,h.B-h.T),Color("0c121b"))
	var width = maxf(h.R-h.L,1280)
	var box = Rect2(640-width*.5,0,width,width*846.0/1860.0)
	h.draw_texture_rect(m.texture("res://vistas/beacons.png"),box,false)
	var fires = [Vector2(.253,.488),Vector2(.598,.396),Vector2(.765,.385),Vector2(.919,.41)]
	for i in fires.size():
		var at = box.position+box.size*fires[i]
		var pulse = maxf(0,1-absf(elapsed-.52*i-.45)*1.8)
		var radius = (62 if i==0 else 22)*(1+.55*pulse)
		for j in 5:h.draw_circle(at,radius*(.4+.24*j),Color(1,.57,.18,(.04+.07*pulse)*(1-j*.14)))
		if i==0:vistas.sparks(at,62,30)
		elif elapsed>.52*i:vistas.sparks(at,12,6,.36)
	h.outlined("봉화의 부름",0,84,42,GOLD,1280)
	h.outlined(house[1],0,130,23,TEXT,1280)
	h.draw_rect(Rect2(h.L,425,h.R-h.L,h.B-425),Color("0b1016ed"))
	h.draw_rect(Rect2(h.L,425,h.R-h.L,2),Color("ab8757"))
	h.outlined(house[0]+"  ·  다음 전투에 함께할 지원군을 선택하세요",0,471,25,GOLD,1280)
	for i in 2:
		var id = house[2+i]
		var u = g.roster[id]
		var x = 96+560*i
		var card = Rect2(x,496,528,182)
		h.plate(card,LINE,Color("16242a"))
		m.stand(id,Vector2(x+90,654),1.52,Rect2(x+9,505,160,160),false)
		m.text(u.name+"  ×2",x+176,542,26,TEXT,328)
		var role = "원거리 엄호" if u.shootRange else ("기동 돌격" if "mounted" in u.traits else "전열 방어")
		m.text("%s   ·   전투 %d   방어 %d"%[role,u.f,u.d],x+176,578,20,TEAL,328)
		m.button(Rect2(x+182,596,316,64),"지원 요청","call_escort",i,true)

func rally():
	var width = h.R-h.L
	h.draw_rect(Rect2(h.L,h.T,width,h.B-h.T),Color("0c141e"))
	h.draw_texture_rect(m.texture("res://vistas/standard.png"),Rect2(h.L,0,width,minf(width*.455,710)),false)
	h.outlined("다시 세운 깃발",426,95,48,GOLD,800)
	h.outlined("돌무더기 곁에 쓰러진 깃발을 누군가 다시 세웠다.",430,148,23,TEXT,800)
	var terms = r.muster_terms()
	var tries = r.front.tries()
	h.draw_rect(Rect2(h.L,424,width,h.B-424),Color("0d141ded"))
	h.draw_rect(Rect2(h.L,424,width,2),LINE)
	h.outlined("%d막 처음으로 후퇴   ·   재도전 %d → %d회   ·   전사자는 돌아오지 않습니다"%[j.chapter()+1,tries,tries-1],30,467,25,GOLD,1220)
	for i in 2:
		var x = 92+562*i
		var label = "예비병 %d명   ·   보유 금화 %d금"%[terms[0],s.gold+terms[1]] if not i else "새 영입 후보 6명   ·   보유 금화 %d금"%(s.gold+terms[1]+terms[2])
		m.text(label,x,521,22,TEAL,534)
		m.button(Rect2(x+10,544,514,76),"새 대장을 영입한다" if i else "예비병을 소집한다","remuster","captain" if i else "line",true)
	m.button(Rect2(481,644,318,60),"원정 결산 보기","leave_banner")
