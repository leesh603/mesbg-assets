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
const SCREENS = ["title","map","reward","stop"]
var m # menu (camp.gd): text, button and portrait helpers
var h
var g
var r
var j
var s

func draw(menu):
	m = menu
	h = m.h
	g = m.g
	r = m.r
	j = r.journey
	s = r.state
	match r.screen:
		"title": title()
		"map": map()
		"reward": reward()
		"stop": stop()

func mark(kind,c,size=2,tint=Color.WHITE):
	var w = 24*size
	h.draw_texture_rect_region(MARK,Rect2((c-Vector2.ONE*w/2).round(),Vector2.ONE*w),Rect2(j.MARKS[kind]*24,0,24,24),tint)

func backdrop(file,shade):
	var art = m.texture("res://expedition/%s.jpg"%file)
	var view = Rect2(h.L,h.T,h.R-h.L,h.B-h.T)
	var wide = maxf(view.size.x,view.size.y*art.get_width()/art.get_height())
	var tall = wide*art.get_height()/art.get_width()
	h.draw_texture_rect(art,Rect2(640-wide/2,360-tall/2,wide,tall),false,Color(.62,.62,.68))
	h.draw_rect(view,Color(.03,.04,.05,shade))

func header(name):
	h.draw_rect(Rect2(h.L,h.T,h.R-h.L,85-h.T),Color("0b1013ef"))
	h.draw_line(Vector2(h.L,84),Vector2(h.R,84),LINE,2)
	m.text(name,34,54,28,GOLD)
	purse(700)

func purse(x):
	for i in j.MORALE:
		mark("morale",Vector2(x+i*38,43),1.5,Color.WHITE if i<s.morale else Color(.25,.25,.27))
	mark("gold",Vector2(x+144,43),1.5)
	# Coins count up and down instead of jumping.
	if h.gold_shown<0 or absf(h.gold_shown-s.gold)<1:
		h.gold_shown = float(s.gold)
	else:
		h.gold_shown = lerpf(h.gold_shown,float(s.gold),.13)
	m.text(roundi(h.gold_shown),x+168,52,23,TEXT if absf(h.gold_shown-s.gold)>1 else GOLD)

# ---- title
func title():
	backdrop(r.job.map,.38)
	for i in 14:
		h.draw_rect(Rect2(h.L,h.B-240+i*18,h.R-h.L,18),Color(.02,.02,.03,.06*i))
	var field = s.army.filter(func(u):return u.field)
	for i in [3,4,1,2,0]:
		if i<field.size():
			var c = Vector2([866,742,1000,640,1106][i],[470,430,440,396,404][i])
			h.draw_set_transform(c+Vector2(0,96 if i==0 else 72),0,Vector2(1,.24))
			h.draw_circle(Vector2.ZERO,82 if i==0 else 58,Color(0,0,0,.5))
			h.draw_set_transform(Vector2.ZERO)
			m.portrait(field[i].id,c,214 if i==0 else 150,250 if i==0 else 190)
	for i in 34:
		var up = fmod(g.clock*(26+i%7*7)+i*53,h.B-h.T)
		var p = Vector2(h.L+fposmod(i*131.0+sin(g.clock*.7+i)*26,h.R-h.L),h.B-up)
		h.draw_rect(Rect2(p.round(),Vector2.ONE*(2+i%3)),Color(1,.62,.25,.75*(1-up/(h.B-h.T))))
	h.outlined("LAST",70,170,76,GOLD)
	h.outlined("WAR BAND",70,248,76,TEXT)
	h.draw_rect(Rect2(72,268,398,4),GOLD)
	h.draw_rect(Rect2(72,274,398,2),Color("5c4320"))
	var fresh = s.cleared==0 and not s.get("retreats",0)
	m.button(Rect2(70,318,400,82),"원정 시작" if fresh else "원정 계속","camp",null,true)
	if not fresh:
		m.text("%d막  ·  %d / 70전  ·  %s"%[j.chapter()+1,s.cleared,r.TITLES[r.LEVELS.find(s.difficulty)]],72,432,20,TEXT)
	m.button(Rect2(70,456,194,68),"진영 전투","quick")
	m.button(Rect2(276,456,194,68),"도트 도감","gallery")
	m.button(Rect2(70,536,194,68),"새 원정","new")
	m.button(Rect2(276,536,194,68),"설정","settings")

# ---- chapter map
func place(col,lane):
	var many = s.road.cols[col].size()
	return Vector2(80+col*119,380+(lane-(many-1)*.5)*148)

func trail(a,b,color,dash):
	var n = int(a.distance_to(b)/12)
	for i in n+1:
		var p = (a.lerp(b,float(i)/n)/2).round()*2
		h.draw_rect(Rect2(p-Vector2(5,5),Vector2(10,10)),Color("0b0907"))
		h.draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6) if dash else Vector2(8,8)),color)

func map():
	var road = s.road
	var now = int(road.col)
	backdrop(r.data.stages[s.difficulty][j.chapter()*5+4].map,.58)
	header("%d막   %s"%[j.chapter()+1,r.data.stages[s.difficulty][j.chapter()*5+4].title])
	m.button(Rect2(1082,13,168,58),"야영지","camp")
	if s.grit:
		m.text("절치부심 %d단계   결투 · 용기 +%d%s"%[s.grit,s.grit,"   방어 +1" if s.grit>1 else ""],40,680,19,TEAL)
	var ways = j.open()
	for col in 6:
		for lane in road.cols[col].size():
			for to in road.cols[col][lane].links:
				var walked = col<now and int(road.trail[col])==lane and (int(road.trail[col+1])==int(to) if col+1<now else true) if road.trail.size()>=now and col<now else false
				trail(place(col,lane),place(col+1,int(to)),GOLD if walked else Color("d8cba6") if col==now and lane in ways and int(road.pick)==lane or col==now-1 and int(road.trail[col])==lane else Color("8d8571"),not walked)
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
			var edge = GOLD if chosen else (TEXT if ready else (RED if here.kind=="boss" else LINE))
			if ready and not chosen and fmod(g.clock,1.1)<.55:
				edge = TEAL
			if chosen:
				h.draw_rect(box.grow(5),Color(GOLD,.30+.16*sin(g.clock*5)))
			h.plate(box,edge,Color("3a2a14f5") if chosen else (Color("3a1b17f0") if here.kind in ["boss","elite"] else INK))
			var tint = Color.WHITE if not passed and (ready or here.kind=="boss") else Color(.52,.50,.48)
			if here.kind=="boss":
				m.portrait(r.data.stages[s.difficulty][j.chapter()*5+4].boss,c,90,94)
			else:
				if here.get("rival") and not passed:
					m.portrait(here.rival.id,c-Vector2(0,9),50,60)
				else:
					mark(here.kind,c-Vector2(0,8),2,tint)
				h.write("숙적" if here.get("rival") and not passed else j.NAMES[here.kind],box.position.x,box.end.y-9,16,RED if (here.kind=="elite" or here.get("rival")) and ready else (TEXT if ready else GRAY),size)
			if ready:
				m.buttons.append([box.grow(8),"node",lane])
	panel()

func panel():
	var here = j.node()
	var x = 872
	h.plate(Rect2(x,103,386,590),GOLD,INK)
	if j.at_stop():
		mark(here.kind,Vector2(x+193,230),5)
		m.text(j.NAMES[here.kind],x,350,34,GOLD,386)
		m.text({"rest":"회복 · 훈련 · 군기 중 1","trade":"유물 · 병력 · 훈련 · 보급","event":"선택과 결과"}[here.kind],x,392,20,TEXT,386)
		m.button(Rect2(x+22,600,342,76),"입장","enter",null,true)
		return
	var job = r.job
	mark(here.kind,Vector2(x+50,150),2.5)
	m.text(job.title if job.boss else j.NAMES[here.kind],x+92,148,h.fit(job.title if job.boss else j.NAMES[here.kind],280,27),GOLD if here.kind!="elite" else RED)
	m.text("%d / 70전  ·  %s"%[job.n,job.name],x+92,176,18,GRAY)
	h.draw_line(Vector2(x+20,200),Vector2(x+366,200),LINE,1)
	m.text(r.TASKS[job.mission],x+24,236,25,TEXT)
	m.text(r.GOALS[job.mission],x+24,268,19,GRAY)
	var sky = g.land.WEATHER.get(job.modifier,null)
	var omen = g.land.HORDES.get(job.modifier,"")
	m.text((sky[0]+"  ·  "+sky[1]) if sky else (omen if omen else "맑음"),x+24,306,19,TEAL if sky else GRAY)
	h.draw_line(Vector2(x+20,326),Vector2(x+366,326),LINE,1)
	m.text("적군  %d명"%job.ids.size(),x+24,355,20,RED)
	if job.get("rival"):
		var name = r.company.rival_name(job.rival)
		m.text(name,x+130,355,h.fit(name,232,17),GOLD,232,HORIZONTAL_ALIGNMENT_RIGHT)
	var ids = {}
	if job.boss:
		ids[job.boss] = 1
	for id in job.ids:
		if id!=job.boss:
			ids[id] = ids.get(id,0)+1
	var i = 0
	for id in ids:
		if i==8:
			break
		var box = Rect2(x+22+(i%4)*87,366+int(i/4)*84,81,78)
		h.plate(box,Color("825249"),Color("291b18"))
		m.portrait(id,box.get_center()-Vector2(0,3),62,72)
		if ids[id]>1:
			h.outlined("×%d"%ids[id],box.position.x,box.end.y-8,16,TEXT,box.size.x-8,HORIZONTAL_ALIGNMENT_RIGHT)
		i += 1
	if job.get("goal"):
		var side = r.company.GOALS[job.goal]
		m.text("추가 목표",x+24,561,17,GRAY)
		m.text("%s   +%d"%[side[0],side[1]],x+110,561,18,TEXT,252,HORIZONTAL_ALIGNMENT_RIGHT)
	mark("gold",Vector2(x+38,582),1.2)
	m.text("+%d"%r.pay(),x+58,589,19,GOLD)
	m.text("전리품  유물 확정" if (here.kind in ["elite","boss"] and j.relic()!="") else "전리품  3택 1",x+140,588,17,TEXT,222,HORIZONTAL_ALIGNMENT_RIGHT)
	m.button(Rect2(x+22,604,342,74),"출전 배치","start",null,true)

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
		"relic": h.draw_texture_rect(m.texture("res://relics/relic_%s.png"%item.id),Rect2(c-Vector2(70,70),Vector2(140,140)),false)
		"troop": m.portrait(item.id,c,142,240)
		"drill":
			m.portrait(s.army[int(item.who)].id,c-Vector2(34,0),130,150)
			mark("drill",c+Vector2(66,24),2.5)
		"room": mark("trade",c,5)
		"item":
			for k in item.ids.size():
				h.draw_texture_rect(m.texture("res://items/%s.png"%item.ids[k]),Rect2(c+Vector2(-112+k*114,-54),Vector2(108,108)),false)
		"gear": h.draw_texture_rect(m.texture("res://gear/%s.png"%item.id),Rect2(c-Vector2(70,70),Vector2(140,140)),false)
		_: mark(item.kind,c,5)
	m.text(words[0],box.position.x+10,box.position.y+218,h.fit(words[0],box.size.x-24,24),GOLD if rare else TEXT,box.size.x-20)
	var width = h.span(words[1],19)
	if width>box.size.x-24 and "  ·  " in words[1]:
		var bits = words[1].split("  ·  ")
		var half = ceili(bits.size()/2.0)
		for k in 2:
			var row = "  ·  ".join(bits.slice(k*half,(k+1)*half))
			m.text(row,box.position.x+10,box.position.y+245+k*24,h.fit(row,box.size.x-24,18),GRAY,box.size.x-20)
	else:
		m.text(words[1],box.position.x+10,box.position.y+252,h.fit(words[1],box.size.x-24,19),GRAY,box.size.x-20)
	var tag = Rect2(box.position.x+14,box.end.y-72,box.size.x-28,58)
	if state:
		m.button(tag,state,"",null,false,false)
	else:
		m.button(tag,"%d 금화"%int(item.cost) if item.has("cost") else "선택",action,arg,not item.has("cost"),not item.has("cost") or s.gold>=item.cost)

func reward():
	backdrop(r.job.map,.62)
	header("전리품")
	m.text("3택 1",0,146,24,TEXT,1280)
	var n = s.loot.size()
	for i in n:
		offer(Rect2(640-(n*352-24)/2.0+i*352,176,328,350),s.loot[i],"take",i)
	m.button(Rect2(490,578,300,68),"건너뛰기","skip")

func stop():
	var st = s.stop
	backdrop(r.job.map,.62)
	header(j.NAMES[st.kind])
	if st.kind=="event":
		happening(st)
		return
	var n = st.offers.size()
	var w = 292 if n==4 else 328
	m.text("거래" if st.kind=="trade" else "3택 1",0,146,24,TEXT,1280)
	for i in n:
		var taken = i in j.used()
		var state = "완료" if taken else ("마감" if j.spent() else "")
		offer(Rect2(640-(n*(w+20)-20)/2.0+i*(w+20),176,w,350),st.offers[i],"buy",i,state)
	m.button(Rect2(490,578,300,76),"출발","leave",null,j.spent() or st.kind=="trade")

func happening(st):
	var tales = j.TALES
	var story = tales.LIST[int(st.event)]
	h.plate(Rect2(200,112,880,560),LINE,INK)
	mark("event",Vector2(640,172),3)
	m.text(story[0],200,248,31,GOLD,880)
	m.text(story[1],200,286,h.fit(story[1],820,19),GRAY,880)
	if st.done:
		m.text(story[2+int(st.done[0])][0],200,350,22,TEAL,880)
		var rows = st.text.split("\n")
		for i in rows.size():
			m.text(rows[i],200,410+i*36,h.fit(rows[i],820,25),TEXT,880)
		m.button(Rect2(470,566,340,82),"출발","leave",null,true)
		return
	for i in 2:
		var act = story[2+i]
		var box = Rect2(232+i*416,312,400,340)
		h.plate(box,LINE,Color("1c2325f6"))
		m.text(act[0],box.position.x,box.position.y+48,26,TEXT,400)
		var rows = tales.rows(act)
		for k in rows.size():
			m.text(rows[k],box.position.x,box.position.y+94+k*34,h.fit(rows[k],370,20),RED if rows[k].begins_with("실패") or rows[k].begins_with("금화 -") else TEAL,400)
		m.button(Rect2(box.position.x+20,box.end.y-88,360,70),"선택","choose",i,true,s.gold>=act[1])

func handle(action,arg):
	match action:
		"node": j.pick(arg)
		"take":
			g.sound(preload("res://reward_select.wav"))
			j.take(arg)
			r.screen = "map"
		"skip":
			s.loot = []
			r.save()
			r.screen = "map"
		"enter":
			j.enter()
			r.screen = "stop"
		"buy":
			j.buy(arg)
			if not r.alert:
				g.sound(preload("res://reward_select.wav"))
		"choose":
			j.choose(arg)
			g.sound(preload("res://ui_confirm.wav"))
		"leave":
			j.leave()
			r.screen = "map"
		"map": r.open_map()
