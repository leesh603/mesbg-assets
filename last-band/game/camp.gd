extends RefCounted
# One layout for drawing and tap targets, in the HUD's 1280 x 720 coordinates.
const GOLD = Color("f4c77a")
const TEXT = Color("fcf3d9")
const GRAY = Color("bbb39b")
const TEAL = Color("85d6cb")
const RED = Color("f58667")
const LINE = Color("796440")
const INK = Color("111515f4")
const FILTERS = ["전체","영웅","보병","궁병","기병","괴수","영입 가능"]
const SKY = preload("res://forest.png")
var h
var g
var r
var s
var buttons = []
var page = 0
var index = 0
var category = 0
var options = []
var faction_filter = 0
var filters = ["all"]
var toast = 0.0
var drawn = ""
var player = 0
var enemy = 2
var art_cache = {}
var road = preload("res://road.gd").new()

func texture(file):
	if not file in art_cache:
		art_cache[file]=load(file)
	return art_cache[file]

func text(v,x,y,n=20,color=TEXT,w=0,align=HORIZONTAL_ALIGNMENT_CENTER):
	h.write(v,x,y,n,color,w,align)

func button(box,label,action,arg=null,highlight=false,enabled=true):
	if highlight and enabled:
		h.gold_plate(box)
	else:
		h.plate(box,LINE if enabled else Color("47423a"),INK)
	text(label,box.position.x,box.get_center().y+8,h.fit(label,box.size.x-14,22), (Color("241908") if highlight else TEXT) if enabled else Color("918977"),box.size.x)
	if enabled:
		buttons.append([box,action,arg])

func portrait(id,c,size,limit=999):
	var art = g.SHOWCASE.find(id)
	var unit = g.roster[id]
	if art<0:
		h.draw_texture_rect_region(g.TOKENS,Rect2(c-Vector2.ONE*size/2,Vector2.ONE*size),g.token_rect(unit))
	else:
		var factor = minf(float(size)/g.HEIGHTS[art],float(limit)/g.companies.width(art))
		h.draw_set_transform(c+Vector2(0,factor*g.HEIGHTS[art]*.48),0,Vector2.ONE*factor)
		h.draw_texture_rect_region(g.sheet(art),Rect2(-g.FOOT,g.FRAME),g.region(art,0))
		h.draw_set_transform(Vector2.ZERO)

func background():
	var view = Rect2(h.L,h.T,h.R-h.L,h.B-h.T)
	h.draw_texture_rect(SKY,view,false,Color(.39,.39,.43))
	h.draw_rect(view,Color("070e11aa"))
	h.draw_rect(Rect2(h.L,h.T,view.size.x,85-h.T),Color("0b1013ef"))
	h.draw_line(Vector2(h.L,84),Vector2(h.R,84),LINE,2)
	h.gem(Vector2(38,42),19,GOLD)
	h.gem(Vector2(38,42),9,Color("35280f"))
	text("LAST WAR BAND",73,54,30,GOLD)
	text("%d / %d pt"%[r.points(),r.limit_points()],430,52,22,TEAL)
	road.m = self
	road.h = h
	road.j = r.journey
	road.s = s
	road.purse(690)
	if r.screen=="camp":
		button(Rect2(1010,13,240,58),"메인 메뉴","title")
	else:
		button(Rect2(1082,13,168,58),"돌아가기","title" if r.screen in ["settings","new","factions"] else "camp")

func draw(hud):
	h = hud
	g = h.g
	r = g.run
	s = r.state
	buttons.clear()
	drawn = r.screen
	if drawn=="deploy":
		h.plate(Rect2(24,18,742,70))
		text("출전 배치",46,63,28,GOLD)
		text(r.GOALS[r.job.mission] if r.active else r.FACTIONS[r.faction].name+"  VS  "+r.FACTIONS[r.opponent].name,242,62,21)
		text("%d명"%r.alive(false).size(),636,62,22,TEAL)
		button(Rect2(24,619,170,76),"뒤로" if r.active else "메뉴","map" if r.active else "title")
		h.plate(Rect2(212,619,656,76))
		text("선택",240,667,21,TEAL)
		text(g.current.name,320,667,22)
		button(Rect2(926,619,330,76),"전투 시작","fight",null,true)
	elif drawn=="pause":
		h.shade()
		h.plate(Rect2(373,140,534,416),GOLD,INK)
		text("일시 정지",373,211,31,GOLD,534)
		if r.active:
			text(r.GOALS[r.job.mission],373,256,22,TEAL,534)
		button(Rect2(418,282,444,68),"계속","continue",null,true)
		button(Rect2(418,365,444,68),"효과음   "+("켜짐" if s.sound else "꺼짐"),"sound")
		button(Rect2(418,448,444,68),"전투 포기","camp" if r.active else "title")
	elif drawn in road.SCREENS:
		road.draw(self)
	else:
		background()
		match drawn:
			"camp": camp()
			"factions": factions()
			"relics": relics()
			"leader","hire": shop()
			"member": member()
			"new","settings": settings()
	if r.alert:
		if toast==0:
			toast = g.clock+1.5
		h.plate(Rect2(462,91,356,55),GOLD,INK)
		text(r.alert,462,127,21,GOLD,356)
		if g.clock>=toast:
			r.alert = ""
			toast = 0

func card(box,id,sub,price,action,arg,lit=false):
	var u = g.roster[id]
	var x = box.position.x
	var y = box.position.y
	h.plate(box,TEAL if lit else LINE,Color("152427ed") if lit else INK)
	h.draw_rect(Rect2(x+6,y+6,91,box.size.y-12),Color("193033") if lit else Color("242523"))
	portrait(id,Vector2(x+52,box.get_center().y),box.size.y-20,88)
	text(u.name,x+111,y+37,h.fit(u.name,box.size.x-126,21))
	text(sub,x+111,y+70,h.fit(sub,box.size.x-205,17),TEAL if lit else GRAY)
	h.write(price,x+box.size.x-95,y+71,18,GOLD,80,HORIZONTAL_ALIGNMENT_RIGHT)
	buttons.append([box,action,arg])

func camp():
	text("부대 편성",34,139,27,GOLD)
	text("출전  %d / %d"%[r.field_count(),r.MAX_ARMY],202,138,20,TEAL)
	button(Rect2(384,99,174,54),"유물  %d/%d"%[s.relics.size(),r.data.relics.size()],"relics")
	if s.cleared==0:
		button(Rect2(568,99,193,54),"지휘관 변경","leader")
	elif r.journey.injured():
		button(Rect2(568,99,193,54),"전원 치료  %d금"%r.heal_cost(),"heal")
	var pages = ceili(s.army.size()/8.0)
	page = clampi(page,0,pages-1)
	for k in 8:
		var box = Rect2(30+k%2*370,166+int(k/2)*105,362,98)
		var i = k+page*8
		if i<s.army.size():
			var u = s.army[i]
			var sub = "부상" if u.get("hurt",false) else ("출전" if u.field else "대기")
			if r.can_promote(u):
				sub+="  ·  진급 가능"
			elif r.rank_of(u)>0:
				sub+="  ·  "+r.data.veterancy[r.rank_of(u)-1].name
			elif i==s.army.find_custom(func(m):return m.field):
				sub+="  ·  지휘관"
			else:
				sub+="  ·  %d XP"%u.xp
			card(box,u.id,sub,"%d pt"%g.roster[u.id].points,"member",i,u.field)
		elif i==s.army.size():
			button(box,"+  병력 영입","hire")
		else:
			h.draw_rect(box.grow(-3),Color("080d1180"))
			h.draw_rect(box.grow(-3),Color("78694966"),false,2)
			h.gem(box.get_center(),10,LINE,false)
	button(Rect2(30,611,180,72),"병력 영입","hire")
	button(Rect2(220,611,246,72),"+50 pt   /   %d금"%(45+25*s.bought),"expand")
	button(Rect2(495,611,80,72),"<","page",-1,false,page>0)
	text("%d / %d"%[page+1,pages],574,655,20,GRAY,108)
	button(Rect2(682,611,80,72),">","page",1,false,page+1<pages)
	var job = r.job
	var field = s.army.filter(func(u):return u.field)
	h.plate(Rect2(790,103,460,583),LINE,INK)
	h.draw_texture_rect(r.map,Rect2(796,109,448,268),false,Color(.76,.75,.78))
	h.draw_rect(Rect2(796,109,448,55),Color("060e10cf"))
	var complete = s.cleared>=70
	text("원정 완수" if complete else "%d막   %s"%[r.journey.chapter()+1,job.name],815,146,22,GOLD)
	text("%d / 70전"%s.cleared,1080,146,20,TEXT,144,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in [1,2,0]:
		if i<field.size():
			var c = Vector2([1010,884,1138][i],274 if i else 262)
			h.draw_set_transform(c+Vector2(0,69 if i else 84),0,Vector2(1,.23))
			h.draw_circle(Vector2.ZERO,54,Color("00000094"))
			h.draw_set_transform(Vector2.ZERO)
			portrait(field[i].id,c,138 if i else 172,142)
	if not complete:
		var last = r.data.stages[s.difficulty][r.journey.chapter()*5+4]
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
		text("결전",905,498,18,RED)
		text(last.title,905,530,h.fit(last.title,320,24),TEXT)
	else:
		text("70전 완수",811,470,28,TEXT)
	button(Rect2(808,566,424,102),"새 원정" if complete else ("전리품" if s.loot else "원정 지도"),"new" if complete else "map",null,true)

func relics():
	text("전투단 유물",32,144,27,GOLD)
	var ids = r.data.relics.keys()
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
		var price = r.PRICES[int(item.rarity)]
		h.plate(Rect2(x,y,600,104),GOLD if has else LINE,INK)
		h.draw_texture_rect(texture("res://relics/relic_%s.png"%id),Rect2(x+9,y+8,88,88),false)
		text(item.name,x+112,y+41,23,GOLD)
		text(r.EFFECTS[id],x+112,y+77,19,GRAY)
		var locked = item.unlock>s.cleared
		var tag = "보유 중" if has else ("%d전 이후"%item.unlock if locked else "%d 금화"%price)
		button(Rect2(x+423,y+18,160,68),tag,"unlock",id,false,not locked and not has and s.gold>=price)
	button(Rect2(456,622,120,66),"이전","page",-1,false,page>0)
	text("%d / %d"%[page+1,pages],576,662,21,TEXT,128)
	button(Rect2(704,622,120,66),"다음","page",1,false,page+1<pages)

func factions():
	text("진영 전투",38,143,30,GOLD)
	for side in 2:
		var selected = enemy if side else player
		var x = 32+side*619
		h.plate(Rect2(x,167,596,399),LINE,INK)
		var force = r.FACTIONS[selected]
		var color = RED if side else TEAL
		text("적군" if side else "아군",x+24,209,22,color)
		text(force.name,x+163,213,26,TEXT,270)
		text("%d명"%force.army.size(),x+494,209,21,GRAY,90)
		h.draw_texture_rect(texture("res://expedition/%s.jpg"%force.map),Rect2(x+9,233,578,233),false,Color(.48,.49,.52))
		var ids = []
		for id in force.army:
			if id not in ids:
				ids.append(id)
		for i in ids.size():
			var cell = 562.0/ids.size()
			var c = Vector2(x+17+cell*(i+.5),346)
			portrait(ids[i],c,137 if i==0 else 103,cell-4)
			h.outlined("×%d"%force.army.count(ids[i]),c.x-47,451,19,TEXT,94)
		for i in 4:
			button(Rect2(x+12+i*144,483,140,66),r.FACTIONS[i].name,"enemy" if side else "player",i,selected==i)
	button(Rect2(32,601,280,79),"고갯길 전투","classic")
	button(Rect2(893,601,356,79),"출전 배치","duel",null,true)

func list_options():
	options = []
	if r.screen=="leader":
		options = r.LEADERS.duplicate()
		return
	if filters.size()==1:
		for name in g.companies.factions:
			if name!="original" and g.companies.groups[name].any(func(i):return g.roster[g.SHOWCASE[i]].side=="good"):
				filters.append(name)
	for id in g.roster:
		var u = g.roster[id]
		if u.side!="good" or (faction_filter!=0 and u.faction!=filters[faction_filter]):
			continue
		if [true,u.hero,not u.hero and not u.shootRange and u.mm<=32,u.shootRange>0,
			"mounted" in u.traits or u.role=="cavalry","monster" in u.traits or u.mm>40,
			u.price<=s.gold and not r.owns(id)][category]:
			options.append(id)
	options.sort_custom(func(a,b):
		if (a in g.ORIGINAL)!=(b in g.ORIGINAL):
			return a in g.ORIGINAL
		return g.roster[a].price<g.roster[b].price)

func shop():
	var leader = r.screen=="leader"
	if leader:
		text("첫 지휘관",34,148,28,GOLD)
	else:
		for j in FILTERS.size():
			button(Rect2(30+j*174,106,166,57),FILTERS[j],"filter",j,j==category)
	var pages = maxi(1,ceili(options.size()/12.0))
	for k in 12:
		var i = page*12+k
		if i>=options.size():
			break
		var id = options[i]
		var u = g.roster[id]
		var box = Rect2(30+(k%3)*409,178+int(k/3)*105,402,98)
		var sub = "%d pt  ·  전투 %d  방어 %d"%[u.points,u.f,u.d]
		var price = "선택" if leader else ("보유 중" if r.owns(id) else "%d 금"%u.price)
		card(box,id,sub,price,"select" if leader else "buy",id,s.army[0].id==id if leader else (not r.owns(id) and s.gold>=u.price))
	if not options:
		text("영입 가능 병력 없음",0,388,24,GRAY,1280)
	if not leader:
		button(Rect2(974,612,66,72),"<","faction",-1)
		button(Rect2(1043,612,145,72),"모든 진영" if faction_filter==0 else g.companies.FACTIONS[filters[faction_filter]],"faction",0)
		button(Rect2(1191,612,66,72),">","faction",1)
	text("총 %d명"%options.size(),50,659,21,GRAY)
	button(Rect2(356,612,179,72),"이전","page",-1,false,page>0)
	text("%d  /  %d"%[page+1,pages],536,656,21,TEXT,208)
	button(Rect2(746,612,179,72),"다음","page",1,false,page+1<pages)

func member():
	var u = s.army[index]
	var stats = g.roster[u.id].duplicate()
	for key in u.drills:
		stats[key]+=1
	h.plate(Rect2(138,146,1004,446),LINE,INK)
	h.draw_texture_rect_region(r.map,Rect2(147,155,351,428),Rect2(345,0,590,720),Color(.44,.44,.46))
	portrait(u.id,Vector2(322,370),262,360)
	text(stats.name,537,208,29,GOLD)
	text("%d pt   /   %d mm   /   %d전   /   %d XP"%[stats.points,stats.mm,u.battles,u.xp],537,253,21,TEAL)
	var rank = r.rank_of(u)
	for i in 6:
		text(["전투","힘","방어","공격","상처","위력"][i],536+i*92,307,18,GRAY,76)
		text(int([stats.f+int(rank>=2),stats.s,stats.d+int(rank>=2),stats.a+int(rank>=3 and not stats.shootRange),stats.w+int(rank>=3),stats.m][i]),536+i*92,344,26,TEXT,76)
	if not u.id in r.data.promotions:
		text("이동 %d   ·   의지 %d   ·   운명 %d"%[clampi(roundi(stats.move/45.0),5,9),stats.will,stats.t],537,409,21,TEAL)
		if stats.shootRange:
			text("사격 %d+   ·   사거리 %d"%[stats.shootValue,clampi(roundi(stats.shootRange/160.0),3,8)],537,453,20,GRAY)
	if u.id in r.data.promotions:
		var e = r.data.promotions[u.id]
		text("진급   %d전  ·  %d XP"%[e.battles,e.xp],537,390,19,GOLD)
		var w = 562.0/e.targets.size()
		for j in e.targets.size():
			var id = e.targets[j]
			button(Rect2(537+j*w,408,w-8,62),g.roster[id].name,"promote",id,false,r.can_promote(u))
	var cost = r.drill_cost(u)
	h.plate(Rect2(138,602,1004,89),LINE,INK)
	text("훈련  %d금"%cost,165,655,22,GOLD)
	for k in 5:
		var key = r.DRILLS.keys()[k]
		var trained = key in u.drills
		var label = ["전투","힘","방어","공격","상처"][k]+(" 완료" if trained else " +1")
		button(Rect2(342+k*157,614,149,65),label,"train",key,false,not trained and s.gold>=cost and s.cleared>0)
	button(Rect2(537,495,550,66),"예비대로" if u.field else "출전 편성","toggle",index,not u.field)

func settings():
	h.plate(Rect2(248,145,784,430),LINE,INK)
	if r.screen=="new":
		text("기존 원정 초기화",248,309,30,GOLD,784)
		button(Rect2(304,400,320,80),"취소","title")
		button(Rect2(656,400,320,80),"새 원정 시작","reset",null,true)
		return
	text("원정 난이도",289,204,25,GOLD)
	for i in 4:
		button(Rect2(289+i*178,234,166,69),r.TITLES[i],"level",i,r.LEVELS[i]==s.difficulty)
	button(Rect2(289,340,342,70),"효과음   "+("켜짐" if s.sound else "꺼짐"),"sound")
	button(Rect2(645,340,342,70),"전투 속도   ×%d"%g.speed,"speed")
	button(Rect2(289,440,698,70),"화면 흔들림 · 진동   "+("켜짐" if s.shake else "꺼짐"),"shake")

func press(p):
	if drawn!=r.screen:
		return
	r.alert = ""
	toast = 0
	for b in buttons:
		if b[0].has_point(p):
			g.sound(preload("res://ui_select.wav"),-10)
			handle(b[1],b[2])
			return
	if r.screen=="deploy":
		r.place(g.cell_at(g.field.board_point(p)))

func handle(action,arg):
	match action:
		"camp":
			page = 0
			r.camp()
		"gallery":
			r.screen = ""
			g.open_stage(g.SHOWCASE.find("aragorn"),false,true)
			g.pose_idx = 0
			g.compare = true
		"quick": r.screen = "factions"
		"classic": g.reset()
		"player":
			player = arg
			if player==enemy:
				enemy = (player+2)%4
		"enemy":
			enemy = arg
			if player==enemy:
				player = (enemy+2)%4
		"duel": r.skirmish(player,enemy)
		"settings","new","title": r.screen = action
		"relics":
			page = 0
			r.screen = action
		"heal": r.heal_all()
		"shake":
			s.shake = not s.shake
			r.save()
		"continue": r.screen = ""
		"level":
			s.difficulty = r.LEVELS[arg]
			r.refresh()
			r.save()
		"sound":
			s.sound = not s.sound
			r.save()
		"speed":
			g.speed = 3 if g.speed==1 else 1
			r.save()
		"reset":
			r.fresh()
			g.speed = 1
			r.camp()
			handle("leader",null)
		"start": r.start()
		"fight": r.fight()
		"faction":
			page = 0
			faction_filter = posmod(faction_filter+arg,filters.size()) if arg else 0
			list_options()
		"hire","leader","filter":
			page = 0
			if action=="filter":
				category = arg
			else:
				category = 6
				faction_filter = 0
				r.screen = action
			list_options()
		"page": page+=arg
		"member":
			index = arg
			r.screen = "member"
		"toggle":
			r.toggle(arg)
			if not r.alert:
				r.screen = "camp"
		"expand": r.expand()
		"train": r.train(s.army[index],arg)
		"unlock": r.unlock(arg)
		"select": r.change(0,arg)
		"promote": r.change(index,arg)
		"buy":
			r.hire(arg)
			if category==6:
				list_options()
				if not options:
					r.screen = "camp"
					page = int((s.army.size()-1)/8)
				else:
					page = mini(page,ceili(options.size()/12.0)-1)
		_: road.handle(action,arg)
