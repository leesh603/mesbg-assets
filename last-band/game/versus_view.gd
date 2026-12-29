extends RefCounted
const Rules = preload("res://versus_rules.gd")
const TEAM = [Color("74dfed"),Color("ff8967")]
const NAME = ["선","악"]
const BG = Color("0d1420f5")
const SKY = preload("res://sunset.png")
const WOOD = preload("res://forest.png")

func draw(m,v):
	var h = m.h
	var rect = Rect2(h.L,h.T,h.R-h.L,h.B-h.T)
	h.ink = false
	h.draw_texture_rect(WOOD if v.phase=="battle" else SKY,rect,false)
	h.draw_rect(rect,Color("080e172d") if v.phase=="battle" else Color("070d1966"))
	match v.phase:
		"lobby":lobby(m,v)
		"draft":draft(m,v)
		"battle":battle(m,v)
		"loading":
			m.button(Rect2(24,16,152,60),"돌아가기","vs","back")
			m.text("대전 방에 입장 중",0,350,30,m.GOLD,1280)
	if v.message:
		h.plate(Rect2(365,286,550,66),m.RED,BG)
		m.text(v.message,375,327,20,m.TEXT,530)
		if v.phase=="battle":
			m.button(Rect2(508,370,264,60),"대기실로 나가기","vs","back")

func lobby(m,v):
	var h = m.h
	m.button(Rect2(26,22,144,62),"메인으로","vs","exit")
	h.outlined("온라인 대전",310,65,40,m.GOLD,660)
	h.outlined("1 대 1    ·    양쪽 각 %d 골드    ·    최대 %d명"%[Rules.GOLD,Rules.LIMIT],310,108,23,m.TEXT,660)
	h.plate(Rect2(44,140,516,468),m.LINE,BG)
	h.plate(Rect2(580,140,656,468),m.LINE,BG)
	var free = not v.pending
	m.text("내 진영 선택",44,187,26,m.GOLD,516)
	for i in 2:
		var x = 65+i*242
		var box = Rect2(x,208,232,185)
		h.plate(box,TEAM[i] if i==v.side else m.LINE,Color(TEAM[i],.16 if i==v.side else .035))
		var a = m.g.SHOWCASE.find(["aragorn","witchking_foot"][i])
		m.g.pose(a,0,Vector2(x+116,380),1-2*i,Color.WHITE,1.55,0,m.g.clock*2,h)
		m.button(Rect2(x,398,232,60),NAME[i]+" 진영","vs",["side",i],i==v.side,free)
		m.buttons.append([box,"vs",["side",i]])
	m.text("상대는 %s 진영으로 참가합니다"%NAME[1-v.side],44,494,21,TEAM[1-v.side],516)
	m.button(Rect2(65,511,474,74),"방 만들기" if free else "연결 중","vs","create",true,free)
	m.text("방 코드로 참가",580,187,26,m.GOLD,656)
	m.text("  ".join(v.typed.rpad(6,"_").split("")),607,250,33,m.TEXT,463)
	m.button(Rect2(1076,204,136,58),"지우기","vs","erase",false,free)
	for i in v.KEYS.length():
		m.button(Rect2(604+i%8*77,278+int(i/8)*57,69,52),v.KEYS[i],"vs",["key",v.KEYS[i]],false,free)
	m.button(Rect2(604,511,608,74),"참가하기","vs","join",true,free and v.typed.length()==6)
	if v.saved:
		m.button(Rect2(406,628,468,66),"최근 방 다시 접속    "+v.saved.code,"vs","resume",false,free)
	else:h.outlined("방장이 6자리 코드를 공유하면 친구가 참가할 수 있습니다",0,668,22,m.TEXT,1280)

func draft(m,v):
	var h = m.h
	var editing = not v.ready and v.pending!="band" and not v.stopped
	var gold = Rules.GOLD-v.rules.cost(v.band)
	h.plate(Rect2(22,14,1236,80),m.LINE,BG)
	m.button(Rect2(36,25,120,58),"나가기","vs","back")
	m.text("방 코드",176,64,21,m.GRAY)
	m.text(v.code,265,66,31,m.GOLD)
	m.text(("방장" if v.host else "참가자")+"   ·   "+NAME[v.side]+" 진영",452,64,24,TEAM[v.side],230)
	m.text("상대 준비 완료" if v.rival else ("상대 편성 중" if v.joined else "상대 입장 대기"),694,64,22,m.TEXT,246)
	m.text("%d / %d 골드"%[gold,Rules.GOLD],966,65,26,m.GOLD,270)
	var label = m.g.companies.FACTIONS.get(v.house,"모든 세력")
	m.button(Rect2(26,110,196,58),"닫기" if v.choosing else label+" +","vs","houses",v.choosing,editing)
	if v.choosing and editing:
		for i in v.houses.size():
			var key = v.houses[i]
			m.button(Rect2(26+i%4*201,184+int(i/4)*73,194,63),m.g.companies.FACTIONS.get(key,"모든 세력"),"vs",["house",key],v.house==key)
		m.text("세력을 선택하면 해당 부대만 표시됩니다",229,148,20,m.TEXT,590)
	else:cards(m,v,editing,gold)
	selection(m,v,editing)

func cards(m,v,editing,gold):
	var h = m.h
	for i in 5:
		m.button(Rect2(230+i*120,110,114,58),["전체","영웅","병사","사격","기동"][i],"vs",["filter",i],v.category==i,editing)
	for i in 6:
		var idx = v.page*6+i
		if idx>=v.pool.size():break
		var id = v.pool[idx]
		var u = m.g.roster[id]
		var x = 26+i%3*269
		var y = 181+int(i/3)*217
		var box = Rect2(x,y,260,208)
		var can = editing and v.rules.valid(v.band+[id],v.side)
		var tier = m.g.legion.tier(u)[1] if u.hero else ""
		var tone = m.HERALDRY.METAL[tier] if u.hero else TEAM[v.side]
		h.plate(box,tone if can else m.LINE,BG)
		if u.hero:
			m.HERALDRY.backdrop(h,box.grow(-4),tier,m.g.clock)
			m.HERALDRY.frame(h,box,tier,m.g.clock)
			m.HERALDRY.crest(h,tier,Vector2(x+225,y+88),3)
		m.stand(id,Vector2(x+130,y+123),1.19,Rect2(x+4,y+5,252,121))
		m.text("%d G"%u.price,x+14,y+33,20,m.GOLD if u.price<=gold else m.RED)
		if id in v.band:m.text("×%d"%v.band.count(id),x+202,y+33,22,m.TEAL,50)
		m.text(u.name,x+9,y+151,h.fit(u.name,242,21),tone,242)
		m.text("전투 %d   공격 %d   체력 %d"%[u.f,u.a,u.w],x+4,y+186,18,m.GRAY,252)
		if can:m.buttons.append([box,"vs",["add",id]])
		else:h.draw_rect(box,Color("0b10174d"))
	if not v.pool:
		h.outlined("이 세력에는 해당 병종이 없습니다",26,404,24,m.TEXT,798)
		return
	m.button(Rect2(26,625,150,68),"<","vs",["page",-1],false,editing)
	h.outlined("선택하여 영입    ·    %d / %d"%[v.page+1,ceili(v.pool.size()/6.0)],180,668,22,m.TEXT,486)
	m.button(Rect2(670,625,154,68),">","vs",["page",1],false,editing)

func selection(m,v,editing):
	var h = m.h
	h.plate(Rect2(842,110,414,583),TEAM[v.side],BG)
	m.text("내 부대    %d / %d"%[v.band.size(),Rules.LIMIT],842,152,25,TEAM[v.side],414)
	for i in Rules.LIMIT:
		var box = Rect2(854,168+48*i,390,45)
		h.draw_rect(box,Color("ffffff0f"))
		m.text(str(i+1),862,box.position.y+30,18,m.GRAY)
		if i>=v.band.size():continue
		var u = m.g.roster[v.band[i]]
		m.text(u.name,889,box.position.y+30,h.fit(u.name,252,19),m.TEXT,252,HORIZONTAL_ALIGNMENT_LEFT)
		m.text(str(int(u.price)),1144,box.position.y+30,19,m.GOLD,56)
		if editing:
			m.text("×",1204,box.position.y+31,22,m.RED,32)
			m.buttons.append([box,"vs",["remove",i]])
	if editing:
		m.button(Rect2(854,562,190,52),"추천 편성","vs","sample")
		m.button(Rect2(1051,562,192,52),"비우기","vs","clear")
		m.button(Rect2(854,622,389,60),"편성 확정","vs","ready",true,not v.band.is_empty())
	else:m.text("상대 대기 중" if v.ready else "편성 전송 중",842,634,24,m.GOLD,414)

static func point(n):
	var cell = Rules.xy(n)
	return Vector2(104+(cell.x+.5*(cell.y%2))*102,162+cell.y*64)

func battle(m,v):
	var h = m.h
	var s = v.state
	var active = s.turn==v.side
	var my_turn = active and v.enabled()
	var team = int(s.turn)
	var order = []
	var total = [0,0]
	for i in s.units.size():
		var a = s.units[i]
		if a.hp:
			order.append(i)
			total[int(a.side)] += int(a.hp)
	order.sort_custom(func(i,j):return s.units[i].cell<s.units[j].cell)
	# A tap on the torso selects its owner even when the head overlaps the row above.
	order.reverse()
	for i in order:
		var c = int(s.units[i].cell)
		m.buttons.append([Rect2(point(c)-Vector2(31,55),Vector2(62,70)),"vs",["cell",c]])
	order.reverse()
	for n in Rules.SIZE:
		var p = point(n)
		var poly = PackedVector2Array()
		for j in 6:poly.append(p+Vector2(55*sin(j*PI/3),40*cos(j*PI/3)))
		var edge = Color("eee4c544")
		var focus = n==v.confirm or (v.selected>=0 and s.units[v.selected].cell==n)
		if n in v.actions or focus:
			edge = m.GOLD if focus else (m.RED if v.actions.get(n)=="hit" else m.TEAL)
			h.draw_colored_polygon(poly,Color(edge,.36 if focus else .18))
		poly.append(poly[0])
		h.draw_polyline(poly,edge,3 if focus else 1)
		m.buttons.append([Rect2(p.x-51,p.y-38,102,64),"vs",["cell",n]])
	for i in order:
		fighter(m,v,i)
	if s.event.get("shot",false) and v.age<.38:
		var p = point(s.event.from)-Vector2(0,42)
		var end = point(s.event.to)-Vector2(0,40)
		var tip = p.lerp(end,clampf((v.age-.1)/.26,0,1))
		h.draw_line(tip,tip+(p-end).normalized()*35,m.GOLD,3)
	if s.event.get("loss",0)>0 and v.age<1.4:
		var at = point(s.units[int(s.event.victim)].cell)
		h.outlined("−%d"%s.event.loss,at.x-44,at.y-48-v.age*28,30,m.RED,88)
	h.plate(Rect2(20,8,1240,62),m.LINE,BG)
	m.text("%s  ·  %s 진영"%[v.code,NAME[v.side]],37,48,21,TEAM[v.side],236)
	m.text("%d / %d 라운드"%[s.round,Rules.LAST],288,48,21,m.TEXT,190)
	m.text("전투 종료" if s.winner!=-1 else ("내 차례" if active else "상대 차례"),500,50,26,TEAM[team],206)
	m.text("선  %d"%total[0],738,48,22,TEAM[0],128)
	m.text("악  %d"%total[1],870,48,22,TEAM[1],128)
	if s.winner==-1 and not v.stopped:
		m.button(Rect2(1080,14,166,50),"취소" if v.resign else "항복","vs","resign")
	else:m.button(Rect2(1070,14,176,50),"대전 대기실","vs","back",false,not v.dirty or v.stopped)
	h.plate(Rect2(20,591,1240,115),m.LINE,BG)
	if s.winner!=-1:
		m.text("무승부" if s.winner==2 else ("승리" if s.winner==v.side else "패배"),44,665,38,m.GOLD,270)
		m.text("상대의 항복" if s.event.kind=="giveup" and s.winner==v.side else "남은 체력    %d  대  %d"%total,324,661,25,m.TEXT,554)
		m.button(Rect2(900,614,330,68),"대전 대기실","vs","back",true,not v.dirty or v.stopped)
		return
	if v.resign:
		m.text("지금 항복하고 전투를 끝낼까요?",42,658,24,m.TEXT,746)
		m.button(Rect2(876,614,350,68),"항복 확정","vs","giveup",true,v.enabled())
		return
	if v.selected>=0:
		var a = s.units[v.selected]
		var u = m.g.roster[a.id]
		m.text(u.name,34,635,h.fit(u.name,372,23),TEAM[int(a.side)],372)
		m.text("체력 %d/%d   방어 %d   이동 %d   사거리 %d"%[a.hp,u.w,u.d+int(a.guard),Rules.speed(u),Rules.reach(u)],34,678,18,m.TEXT,372)
	else:
		m.text("적 부대 전멸",38,637,24,m.GOLD,362)
		m.text("20라운드 종료 시 남은 체력으로 판정",38,678,18,m.GRAY,362)
	var hint = "행동할 아군을 선택하세요" if active else "상대가 행동 중입니다"
	if v.outgoing or v.dirty:hint = "명령 동기화 중"
	elif v.confirm>=0:
		hint = "한 번 더 눌러 이동"
		if v.actions[v.confirm]=="hit":
			var target = s.units[Rules.at(s,v.confirm)]
			hint = "%s  ·  체력 %d  ·  다시 눌러 공격"%[m.g.roster[target.id].name,target.hp]
	elif active and Rules.ready(s,v.selected):hint = "붉은 적을 공격하거나 방어하세요" if s.locked!=-1 else "청록색 칸으로 이동 · 붉은 적 공격"
	m.text(hint,416,637,h.fit(hint,544,21),m.TEXT,544)
	var logline = "한 명씩 번갈아 행동합니다"
	var e = s.event
	if e:
		var who = m.g.roster[s.units[int(e.actor)].id].name
		logline = who+"  ·  "+{"move":"이동","guard":"방어 +1","hit":("사격" if e.shot else ("반격당함" if e.actor==e.victim else "근접 공격"))+"   피해 %d"%e.loss}[e.kind]
	m.text(logline,416,676,h.fit(logline,544,19),m.GRAY,544)
	m.button(Rect2(976,614,258,68),"방어 후 종료","vs","guard",true,my_turn and Rules.ready(s,v.selected))

func fighter(m,v,i):
	var h = m.h
	var g = m.g
	var s = v.state
	var a = s.units[i]
	var p = point(a.cell)
	var pos = p+Vector2(0,4)
	var art = g.SHOWCASE.find(a.id)
	var shade = TEAM[int(a.side)]
	var frame = 4 if a.guard else 0
	var face = 1 if a.side==0 else -1
	var e = s.event
	if e and v.age<.48:
		var t = v.age/.48
		if i==e.actor and e.kind=="move":
			pos = point(e.from).lerp(pos,smoothstep(0,1,t))
			face = 1 if p.x>=point(e.from).x else -1
			frame = 1 if t<.5 else 7
			if "flying" in g.roster[a.id].traits:pos.y -= 65*sin(t*PI)
		if i==e.actor and e.kind=="hit":
			var dir = point(e.to)-p
			face = 1 if dir.x>=0 else -1
			frame = 5 if t<.25 else (2 if t<.7 else 6)
			if not e.shot:pos += dir.normalized()*26*sin(t*PI)
		if e.loss and i==e.victim and t>.6:frame = 3
	h.draw_set_transform(pos,0,Vector2(1,.30))
	h.draw_circle(Vector2.ZERO,38,Color("050811b9"))
	if i==v.selected or (s.turn==a.side and not a.used and s.locked<0):
		h.draw_arc(Vector2.ZERO,39,0,TAU,32,m.GOLD if i==v.selected else shade,4)
	h.draw_set_transform(Vector2.ZERO)
	var k = minf(g.GIANT.scale_for(g,art),minf(117.0/g.companies.width(art),93.0/g.HEIGHTS[art]))
	g.pose(art,frame,pos,face,Color("bababa") if a.used else Color.WHITE,k,0,g.clock*2+i,h,e.get("shot",false) and i==e.actor and frame==2)
	h.draw_rect(Rect2(pos.x-31,pos.y+3,62,10),Color("08090c"))
	h.draw_rect(Rect2(pos.x-29,pos.y+5,58*a.hp/g.roster[a.id].w,6),shade)
	if a.guard:h.gem(pos+Vector2(36,8),5,m.GOLD)
