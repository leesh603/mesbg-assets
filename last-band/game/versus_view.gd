extends RefCounted
const Rules = preload("res://versus_rules.gd")
const TEAM = [Color("74dfed"),Color("ff8967")]
const NAME = ["선","악"]
const BG = Color("0d1420f5")
const SKY = preload("res://sunset.png")
var ground
var current = -1
const WOOD = preload("res://forest.png")

func draw(m,v):
	var h = m.h
	var rect = Rect2(h.L,h.T,h.R-h.L,h.B-h.T)
	h.ink = false
	if v.phase=="battle":
		if current!=v.rules.arena:
			current = v.rules.arena
			ground = load("res://grounds/keep.png") if current==2 else (load("res://grounds/basalt.png") if current==3 else WOOD)
		h.draw_texture_rect(ground,rect,false,Color(.81,.84,.9))
	else:
		h.draw_texture_rect(SKY,rect,false)
		h.draw_rect(rect,Color("070d1966"))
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
	h.outlined("전술 대전",310,65,40,m.GOLD,660)
	h.outlined("1 대 1    ·    같은 예산    ·    최대 %d명"%Rules.LIMIT,310,108,23,m.TEXT,660)
	h.plate(Rect2(44,140,516,468),m.LINE,BG)
	h.plate(Rect2(580,140,656,468),m.LINE,BG)
	var free = not v.pending
	m.button(Rect2(66,151,88,50),"−","vs",["budget",-1],false,free and v.rules.budget>Rules.MIN_GOLD)
	m.text("각 %d 골드"%v.rules.budget,156,186,26,m.GOLD,292)
	m.button(Rect2(450,151,88,50),"+","vs",["budget",1],false,free and v.rules.budget<Rules.MAX_GOLD)
	for i in 2:
		var x = 65+i*242
		var box = Rect2(x,208,232,185)
		h.plate(box,TEAM[i] if i==v.side else m.LINE,Color(TEAM[i],.16 if i==v.side else .035))
		var a = m.g.SHOWCASE.find(["aragorn","witchking_foot"][i])
		m.g.pose(a,0,Vector2(x+116,380),1-2*i,Color.WHITE,1.55,0,m.g.clock*2,h)
		m.button(Rect2(x,398,232,60),NAME[i]+" 진영","vs",["side",i],i==v.side,free)
		m.buttons.append([box,"vs",["side",i]])
	m.button(Rect2(66,461,71,48),"<","vs",["arena",-1],false,free)
	m.text("전장   ·   "+Rules.MAPS[v.rules.arena].name,143,493,21,m.GOLD,316)
	m.button(Rect2(467,461,71,48),">","vs",["arena",1],false,free)
	m.button(Rect2(65,511,270,74),"방 만들기" if free else "연결 중","vs","create",true,free)
	m.button(Rect2(345,511,194,74),"AI 연습전","vs","practice",false,free)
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
	var gold = v.rules.budget-v.rules.cost(v.band,v.equipment)
	h.plate(Rect2(22,14,1236,80),m.LINE,BG)
	m.button(Rect2(36,25,120,58),"나가기","vs","back")
	if v.practice:
		var mine = v.side==v.player
		m.text(Rules.MAPS[v.rules.arena].name,172,65,23,m.GOLD,150)
		m.text(("내 부대" if mine else "AI 부대")+"   ·   "+NAME[v.side]+" 진영",325,64,22,TEAM[v.side],213)
		m.button(Rect2(557,25,183,58),"AI 편성 보기" if mine else "내 부대 보기","vs","swap")
		m.text(("AI" if mine else "나")+"  %d명 · %d 골드"%[v.other_band.ids.size(),v.rules.cost(v.other_band.ids,v.other_band.gear)],749,63,18,m.TEXT,207)
	else:
		m.text(Rules.MAPS[v.rules.arena].name,162,64,18,m.GRAY,100)
		m.text(v.code,265,66,31,m.GOLD)
		m.text(("방장" if v.host else "참가자")+"   ·   "+NAME[v.side]+" 진영",452,64,24,TEAM[v.side],230)
		m.text("상대 준비 완료" if v.rival else ("상대 편성 중" if v.joined else "상대 입장 대기"),694,64,22,m.TEXT,246)
	m.text("%d / %d 골드"%[gold,v.rules.budget],966,65,26,m.GOLD,270)
	if v.shop>=0 and editing:
		shop(m,v)
		selection(m,v,editing)
		return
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
		var can = editing and v.can_hire(id)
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
		var group = v.forms.get(u.unique,[])
		if group.size()>1:
			var label = "형태 전환" if v.member(id)<0 or id in v.band else "다른 형태"
			m.button(Rect2(x+12,y+157,236,45),label+"  %d/%d"%[group.find(id)+1,group.size()],"vs",["form",idx],false,editing)
			if can and v.member(id)>=0:m.text("교체",x+194,y+33,19,m.TEAL,56)
		else:m.text("전투 %d   공격 %d   체력 %d"%[u.f,u.a,u.w],x+4,y+186,18,m.GRAY,252)
		if can:m.buttons.append([box,"vs",["add",id]])
		else:h.draw_rect(Rect2(x,y,260,154 if group.size()>1 else 208),Color("0b10174d"))
	if not v.pool:
		h.outlined("이 세력에는 해당 병종이 없습니다",26,404,24,m.TEXT,798)
		return
	m.button(Rect2(26,625,150,68),"<","vs",["page",-1],false,editing)
	h.outlined("선택하여 영입    ·    %d / %d"%[v.page+1,ceili(v.pool.size()/6.0)],180,668,22,m.TEXT,486)
	m.button(Rect2(670,625,154,68),">","vs",["page",1],false,editing)

func item_texture(m,item):
	return m.texture("res://gear/"+("rohan_lance" if item=="javelin" else item)+".png")

func shop(m,v):
	var h = m.h
	var id = v.band[v.shop]
	var current = v.equipment[v.shop]
	m.button(Rect2(26,110,168,58),"편성으로","vs",["shop",-1])
	var label = m.g.roster[id].name+"  ·  장비 1개"
	h.outlined(label,208,149,h.fit(label,610,23),m.TEXT,610)
	for i in Rules.ITEMS.size():
		var item = Rules.ITEMS.keys()[i]
		if item=="arrowhead" and id in Rules.JAVELIN.MEN:item = "javelin"
		var worn = current==item
		var x = 26+i%3*269
		var y = 181+int(i/3)*217
		var box = Rect2(x,y,260,208)
		var can = v.can_equip(item)
		h.plate(box,m.GOLD if worn else m.LINE,BG)
		if worn:h.draw_rect(box.grow(-6),m.GOLD,false,2)
		h.draw_texture_rect(item_texture(m,item),Rect2(x+83,y+10,94,94),false)
		m.text(v.rules.costs[item][0],x,y+125,23,m.TEXT,260)
		m.text("사거리 4 · 힘 3" if item=="javelin" else Rules.ITEMS[item],x,y+153,19,m.TEAL,260)
		var price = "%d 골드"%v.rules.price(item)
		var action = "장착 중 · 환불" if worn else price+(" · 교체" if current else " · 구매")
		if not can:action = price+" · 잔액 부족" if v.rules.fits(id,item) else "사격 유닛 전용"
		m.text(action,x,y+188,19,m.GOLD if can else m.GRAY,260)
		if can:m.buttons.append([box,"vs",["equip","" if worn else item]])
	h.outlined("교체 시 기존 장비 전액 환불    ·    오른쪽에서 장착 대상 선택",26,668,21,m.TEXT,798)

func selection(m,v,editing):
	var h = m.h
	h.plate(Rect2(842,110,414,583),TEAM[v.side],BG)
	m.text(("AI 부대" if v.practice and v.side!=v.player else "내 부대")+"  %d / %d"%[v.band.size(),Rules.LIMIT],854,152,22,TEAM[v.side],200)
	if not v.legacy:
		m.button(Rect2(1055,116,188,47),"장비 상점" if v.shop<0 else "상점 닫기","vs",["shop",0 if v.shop<0 else -1],v.shop>=0,editing and not v.band.is_empty())
	for i in Rules.LIMIT:
		var box = Rect2(854,168+48*i,390,45)
		h.draw_rect(box,Color("b47a344e") if v.shop==i else Color("ffffff0f"))
		if i<v.equipment.size() and v.equipment[i]:
			h.draw_texture_rect(item_texture(m,v.equipment[i]),Rect2(853,box.position.y+5,35,35),false)
		else:m.text(str(i+1),862,box.position.y+30,18,m.GRAY)
		if i>=v.band.size():continue
		var u = m.g.roster[v.band[i]]
		m.text(u.name,889,box.position.y+30,h.fit(u.name,252,19),m.TEXT,252,HORIZONTAL_ALIGNMENT_LEFT)
		m.text(str(int(u.price)+v.rules.price(v.equipment[i])),1144,box.position.y+30,19,m.GOLD,56)
		if editing:
			m.text("×",1204,box.position.y+31,22,m.RED,32)
			if not v.legacy:m.buttons.append([Rect2(box.position,Vector2(336,45)),"vs",["shop",i]])
			m.buttons.append([Rect2(1190,box.position.y,54,45),"vs",["remove",i]])
	if editing:
		m.button(Rect2(854,562,190,52),"다시 뽑기" if v.practice and v.band else "추천 편성","vs","sample")
		m.button(Rect2(1051,562,192,52),"비우기","vs","clear")
		var label = "편성 확정"
		if v.practice:label = "연습전 시작" if v.side==v.player else "AI 편성 완료"
		var complete = not v.band.is_empty() and (not v.practice or v.side!=v.player or not v.other_band.ids.is_empty())
		if v.practice and v.side==v.player and not v.other_band.ids:label = "AI 부대를 편성하세요"
		m.button(Rect2(854,622,389,60),label,"vs","ready",true,complete)
	else:m.text("상대 대기 중" if v.ready else "편성 전송 중",842,634,24,m.GOLD,414)

const PITCH_X = 102.0

static func point(n):
	var cell = Rules.xy(n)
	return Vector2(104+(cell.x+.5*(cell.y%2))*PITCH_X,222+cell.y*55)

func percent(p):
	if p>0 and p<.01:return "<1%"
	if p<1 and p>.99:return ">99%"
	return "%d%%"%roundi(100*p)

# Forest canopy is behind the fighters, low brush overlaps the feet.
func terrain(h,board,front):
	for cell in board.trees:
		var art = board.trees[cell]+(4 if front else 0)
		Rules.Terrain.paint(h,point(cell),Rules.xy(cell),art,true)
	if not front:
		for cell in board.walls:
			Rules.Terrain.paint(h,point(cell),Rules.xy(cell),board.walls[cell],true)

func summary(m,v):
	var h = m.h
	h.draw_rect(Rect2(20,78,1240,510),Color("08102099"))
	for team in 2:
		var x = 37+team*609
		var shade = TEAM[team]
		h.plate(Rect2(x,86,597,493),shade,BG)
		var rows = []
		var best = -1
		var top = 0
		var sums = [0,0,0,0]
		for a in v.state.units:
			if a.side!=team:continue
			var score = 2*a.record[0]+3*a.record[1]+2*a.record[2]+a.record[3]
			if score>top:
				top = score
				best = rows.size()
			for j in 4:sums[j]+=int(a.record[j])
			rows.append(a)
		m.text(NAME[team]+" 진영",x+14,128,26,shade,113)
		var total = "피해 %d    처치 %d    회복 %d    운명 방어 %d"%sums
		m.text(total,x+138,126,h.fit(total,444,19),m.GOLD,447)
		h.draw_rect(Rect2(x+14,141,569,2),Color(shade,.36))
		m.text("전투원",x+61,172,19,m.GRAY,170,HORIZONTAL_ALIGNMENT_LEFT)
		var headers = ["체력","피해","처치","회복","운명","기술"]
		for j in 6:m.text(headers[j],x+253+j*54,172,18,m.GRAY,54)
		for i in rows.size():
			var a = rows[i]
			var y = 183+i*48
			var name_ = m.g.roster[a.id].name
			h.draw_rect(Rect2(x+13,y,571,46),Color(m.GOLD,.17) if best==i else Color(shade,.08 if i%2==0 else .025))
			h.face({"art":m.g.SHOWCASE.find(a.id),"evil":team==1},Rect2(x+15,y+2,42,42),m.GOLD if best==i else shade)
			var ink = m.GOLD if best==i else (m.TEXT if a.hp else m.GRAY)
			m.text(name_,x+65,y+29,h.fit(name_,181,18),ink,181,HORIZONTAL_ALIGNMENT_LEFT)
			var values = [a.hp]+a.record+[a.get("uses",int(a.act)+int(a.cast))]
			for j in 6:
				m.text(str(int(values[j])),x+253+j*54,y+30,19,(shade if j==0 else ink) if values[j] else m.GRAY,54)

func spellbook(m,v,a,slots):
	var h = m.h
	var keys = slots.keys()
	keys.erase("act")
	var height = 109+keys.size()*74
	var top = 319-height*.5
	h.draw_rect(Rect2(h.L,h.T,h.R-h.L,h.B-h.T),Color("030812ba"))
	m.buttons.clear()
	h.plate(Rect2(173,top,934,height),m.LINE,BG)
	h.face({"art":m.g.SHOWCASE.find(a.id),"evil":a.side==1},Rect2(197,top+12,62,62),TEAM[int(a.side)])
	m.text(m.g.roster[a.id].name+"  ·  주문서",274,top+50,25,m.GOLD,375,HORIZONTAL_ALIGNMENT_LEFT)
	m.text("의지 %d    행동점 %d"%[v.resources.will,v.resources.ap],666,top+49,21,m.TEAL,247)
	m.button(Rect2(947,top+15,136,55),"닫기","vs","cancel")
	var y = top+84
	for key in keys:
		var d = slots[key]
		var why = v.unavailable[key]
		var box = Rect2(195,y,890,67)
		h.knob(box,m.LINE,Color("182733") if not why else Color("13181f"),not why)
		var ink = m.TEXT if not why else m.GRAY
		var caption = {"ally":"아군","self":"자신","foe":"적"}[d.aim]+" %d칸"%d.reach
		m.text(d.title,215,y+42,h.fit(d.title,170,23),m.GOLD if not why else m.GRAY,170,HORIZONTAL_ALIGNMENT_LEFT)
		m.text("%d+"%d.difficulty,393,y+42,22,m.TEAL,61)
		m.text(caption,465,y+42,18,ink,113)
		var width = 282 if why else 424
		m.text(d.text,598,y+42,h.fit(d.text,width,20),ink,width,HORIZONTAL_ALIGNMENT_LEFT)
		if why:
			h.draw_rect(Rect2(888,y+5,183,57),Color("13181ff8"))
			m.text(why,890,y+42,18,m.RED,179)
		else:
			h.gem(Vector2(1051,y+34),7,m.TEAL)
			m.buttons.append([box,"vs",["spell",key]])
		y += 74

func campaign_orders(m,v):
	var a = v.state.units[v.selected]
	var slots = v.rules.book(a)
	var stats = v.resources
	var h = m.h
	if v.choosing_spell:
		spellbook(m,v,a,slots)
		return
	if v.slot:
		var d = slots[v.slot]
		var ready = v.confirm>=0
		var heading = d.title
		var bottom = d.text
		var width = 476
		if v.slot=="act":
			if d.limit>1:bottom = bottom.replace(" %d명"%d.limit," 최대 %d명"%d.limit)
			var price = ("권능" if d.resource=="might" else "의지")+" %d"%d.cost if d.cost else "무료"
			var hint = v.unavailable.act
			if not hint:hint = "대상 %d명"%v.actions.size()
			heading += " · "+price+" · "+hint
			var cond = v.rules.campaign.condition(a.id)
			if cond:
				h.plate(Rect2(214,76,852,44),m.LINE,BG)
				m.text(cond,237,106,h.fit(cond,806,19),m.TEXT,806)
		else:
			width = 276
			heading += " %d+  ·  "%d.difficulty
			heading += "성공 %d%%"%v.preview.chance if ready else "대상 선택"
			m.button(Rect2(763,612,62,70),"<","vs",["dice",-1],false,v.dice>1)
			m.text("의지",825,633,16,m.TEAL,71)
			m.text(str(v.dice),825,673,25,m.TEXT,71)
			m.button(Rect2(896,612,62,70),">","vs",["dice",1],false,v.dice<mini(4,stats.will))
		m.text(heading,474,636,h.fit(heading,width,22),m.GOLD,width)
		m.text(bottom,474,674,h.fit(bottom,width,19),m.TEXT,width)
		m.button(Rect2(970,615,88,66),"취소","vs","cancel")
		m.button(Rect2(1064,615,174,66),"기술 확정" if v.slot=="act" else "시전 확정","vs","confirm",true,ready)
		return
	var has_spells = slots.size()>int(slots.has("act"))
	var heading = slots.act.title if slots.has("act") else "주문서"
	var note = "권능 %d   의지 %d   행동점 %d"%[stats.m,stats.will,stats.ap]
	if a.bound:heading = "마비 · 이동만 가능"
	elif a.again:heading = "추가 공격 %d회"%a.again
	elif a.act:heading = "기술 사용 완료"
	elif v.state.event.get("power") and v.state.event.actor==v.selected:
		heading = slots[v.state.event.power].title+"  ·  "+("성공" if v.state.event.get("success",true) else ("저항" if v.state.event.resisted else "실패"))
	var width = 316 if has_spells and slots.has("act") else 435
	m.text(heading,475,636,h.fit(heading,width,22),m.GOLD,width)
	m.text(note,475,675,h.fit(note,width,19),m.TEXT,width)
	if slots.has("act"):
		m.button(Rect2(802 if has_spells else 922,614,117,67),"기술","vs","act",false,not a.act and not a.bound)
	if has_spells:
		m.button(Rect2(926,614,117,67),"마법 %d"%(slots.size()-int(slots.has("act"))),"vs","cast",false,not a.cast and not a.bound)
	m.button(Rect2(1051,614,178,67),"행동 종료" if a.bound else "방어 종료","vs","guard",true)

func orders(m,v):
	var s = v.state
	var a = s.units[v.selected]
	var slots = v.rules.book(a)
	var bottom = "기술과 주문은 각각 전투당 1회" if slots.size()>1 else "전투당 1회 · 사용 시 행동 종료"
	var headline = "행동을 선택하세요"
	if v.slot:
		var power = slots[v.slot]
		var aim = {"ally":"아군","heal":"부상 아군","melee":"인접 적","foe":"적","shot":"사격 대상","bolt":"적"}[power.aim]
		var reach = Rules.reach(v.rules.profile(a)) if power.aim=="shot" else power.reach
		headline = power.title+"  ·  "+aim+" %d칸"%reach if v.actions else power.title+"  ·  대상 없음"
		bottom = power.text
		if not v.actions:
			if power.aim=="heal":bottom = "범위 안에 부상당한 아군이 없습니다"
			elif power.aim in ["shot","bolt"]:bottom = "인접한 적이나 막힌 사선을 확인하세요"
		m.button(Rect2(1024,614,204,67),"취소","vs","cancel")
	else:
		var names = []
		var x = 802 if slots.size()>1 else 922
		for key in slots:
			var spent = a[key]
			names.append(slots[key].title)
			m.button(Rect2(x,614,117,67),"소진" if spent else ("기술" if key=="act" else "마법"),"vs",key,false,not spent)
			x += 124
		headline = "  ·  ".join(names)
		var map = Rules.field(s)
		if v.tile in map.walls:bottom = "장애물 · 지상 이동 및 시야 차단"
		elif v.tile in map.trees and v.tile!=a.cell:bottom = "숲 · 이동 비용 2 · 적 사격 -1"
		elif a.status:bottom = Rules.Powers.STATUS[a.status]
		elif int(a.cell) in map.trees:bottom = "숲 엄폐 · 적 사격 명중 -1"
		m.button(Rect2(1051,614,178,67),"방어 종료","vs","guard",true)
	var width = 530 if v.slot else (316 if slots.size()>1 else 438)
	m.text(headline,475,637,m.h.fit(headline,width,21),m.GOLD,width)
	m.text(bottom,475,676,m.h.fit(bottom,width,18),m.TEXT,width)

func forecast(m,v):
	var h = m.h
	var dest = v.confirm
	var d = v.preview
	var moving = v.actions[dest]=="move"
	var title = "이동 확정"
	if moving:
		var count = d.targets.size()
		h.glyph("blades",Vector2(494,621),m.GOLD,3)
		m.text("이동 후 공격 가능한 적   %d명"%count,548,637,22,m.TEXT,392)
		var help = "붉은 표식의 적을 공격하거나 방어" if count else "이동 후 기술 사용 또는 방어"
		if dest in Rules.field(v.state).trees:help = "숲 엄폐  ·  적 사격 명중 -1"
		m.text(help,548,674,19,m.GOLD,392)
	else:
		var b = v.state.units[Rules.at(v.state,dest)]
		var u = v.rules.profile(b)
		h.face({"art":m.g.SHOWCASE.find(b.id),"evil":b.side==1},Rect2(477,606,84,84),TEAM[int(b.side)])
		var nameplate = u.name+"  ·  체력 %d/%d"%[b.hp,u.w]
		if d.get("cover",false):nameplate += " · 엄폐"
		if d.get("support",false):
			var power = v.rules.book(v.state.units[v.selected])[v.slot]
			m.text(nameplate,574,633,h.fit(nameplate,374,21),m.TEXT,374)
			m.text(power.text,574,675,h.fit(power.text,374,19),m.GOLD,374)
			m.button(Rect2(970,615,88,66),"취소","vs","cancel")
			m.button(Rect2(1064,615,174,66),"시전 확정" if v.slot=="cast" else "기술 확정","vs","confirm",true,v.enabled())
			return
		m.text(nameplate,574,633,h.fit(nameplate,374,21),m.TEXT,374)
		for k in 2:
			var x = 575+k*195
			var chance = d.damage if k==0 else d.risk
			var color = m.TEAL if k==0 else m.RED
			m.text(("적 부상 확률  " if k==0 else "내 부상 확률  ")+percent(chance),x,666,18,color,176)
			h.draw_rect(Rect2(x,676,176,6),Color("423c37"))
			h.draw_rect(Rect2(x,676,roundi(176*chance),6),color)
		title = "사격 확정" if d.shot else ("돌격 확정" if d.charge else "공격 확정")
	if v.slot:title = "시전 확정" if v.slot=="cast" else "기술 확정"
	m.button(Rect2(970,615,88,66),"취소","vs","cancel")
	m.button(Rect2(1064,615,174,66),title,"vs","confirm",true,v.enabled())

func battle(m,v):
	var h = m.h
	var s = v.state
	var active = s.turn==v.side
	var board = Rules.field(s)
	terrain(h,board,false)
	var my_turn = active and v.enabled()
	var fx = v.fx
	var busy = v.age<fx.duration
	var finished = s.winner!=-1 and not busy
	var team = int(s.turn)
	var acting = fx.attacker if fx.kind=="hit" else fx.actor
	var order = []
	var total = [0,0]
	for i in s.units.size():
		var a = s.units[i]
		var hp = fx.shown_hp(v,i)
		if hp or (busy and fx.victim==i):order.append(i)
		total[int(a.side)] += hp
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
		for j in 6:poly.append(p+Vector2(55*sin(j*PI/3),36*cos(j*PI/3)))
		var edge = Color("eee4c531")
		if n in s.get("fires",[]):
			v.fx.glow_row(h,v.fx.Glow.FLARE,int(m.g.clock*10)%8,p-Vector2(0,23),.85,Color("ff9845"))
			edge = m.RED
		var focus = n==v.confirm or (v.selected>=0 and s.units[v.selected].cell==n)
		if (n in v.actions or focus) and not busy and not v.automatic:
			var hostile = v.actions.get(n)=="hit" or (v.slot!="" and v.rules.book(s.units[v.selected])[v.slot].aim not in ["self","ally","heal"])
			edge = m.GOLD if focus else (m.RED if hostile else m.TEAL)
			h.draw_colored_polygon(poly,Color(edge,.36 if focus else .18))
		if v.confirm>=0 and not busy and n in v.preview.get("targets",[]):
			edge = m.RED
			h.draw_colored_polygon(poly,Color(edge,.26))
		poly.append(poly[0])
		h.draw_polyline(poly,edge,3 if focus and not busy else 1)
		m.buttons.append([Rect2(p.x-51,p.y-30,102,57),"vs",["cell",n]])
	if v.confirm>=0 and not busy and v.selected>=0:
		var path = v.preview.get("path",[s.units[v.selected].cell,v.confirm])
		for j in range(1,path.size()):
			var start = point(path[j-1])
			var step = point(path[j])
			var count = maxi(2,roundi(start.distance_to(step)/14.0))
			for i in range(1,count+1):
				var pulse = fposmod(m.g.clock*2-i/float(count),1)
				h.gem(start.lerp(step,float(i)/count),5 if pulse<.25 else 3,m.TEXT if pulse<.25 else m.GOLD)
		if v.actions[v.confirm]=="move":
			var a = s.units[v.selected]
			if v.fx.looks.size()!=s.units.size():v.fx.remember(v)
			var art = m.g.SHOWCASE.find(a.id)
			var face = 1 if point(v.confirm).x>=point(path[-2]).x else -1
			m.g.pose(art,0,point(v.confirm)+Vector2(0,4),face,Color(1,.97,.78,.48),scale_for(m.g,art),0,0,h,false,Rules.JAVELIN.READY if a.get("gear","")=="javelin" else -1,-1,true,v.fx.looks[v.selected].livery)
	var bars = []
	for i in order:bars.append(fighter(m,v,i))
	terrain(h,board,true)
	for j in order.size():health(m,v,order[j],bars[j])
	if v.confirm>=0 and not busy:
		var targets = v.preview.get("targets",[v.confirm])
		for cell in targets:
			var at = point(cell)+Vector2(0,24)
			h.gem(at,10,Color("160e0c"))
			h.gem(at,7,m.TEAL if v.preview.get("support") and s.units[Rules.at(s,cell)].side==v.side else m.RED)
			h.gem(at,3,m.TEXT)
	fx.draw(v,h)
	h.plate(Rect2(20,8,1240,68),m.LINE,BG)
	m.text("%s  ·  %s 진영"%["연습" if v.practice else v.code,NAME[v.side]],32,50,20,TEAM[v.side],210)
	h.glyph("round",Vector2(263,28),m.GOLD)
	m.text("%d / %d"%[s.round,Rules.LAST],296,50,21,m.TEXT,90)
	var turn = "내 차례" if active else ("AI 차례" if v.practice else "상대 차례")
	if busy and fx.actor>=0:
		team = int(s.units[acting].side)
		turn = NAME[team]+" 행동 중"
	m.text("전투 종료" if finished else turn,390,51,24,TEAM[team],178)
	for i in 2:
		var x = 579+105*i
		m.text(NAME[i]+"  %d"%total[i],x,42,20,TEAM[i],94)
		var cap = 0
		for a in s.units:
			if a.side==i:cap += int(m.g.roster[a.id].w)
		h.draw_rect(Rect2(x+6,52,82,8),Color("08090c"))
		h.draw_rect(Rect2(x+8,54,78*float(total[i])/cap,4),TEAM[i])
	if s.winner==-1 and not v.stopped:
		for i in 2:
			var box = [Rect2(797,15,115,54),Rect2(918,15,166,54)][i]
			var hot = v.speed>1 if i==0 else v.automatic
			var b = h.knob(box,m.GOLD if hot else m.LINE,Color("5a4120") if hot else BG,not v.resign)
			var tint = m.GOLD if hot else m.TEXT
			h.glyph("fast" if i==0 else "auto",b.position+Vector2(11,13),tint)
			h.royal("×%d"%v.speed if i==0 else ("오토 끄기" if hot else "오토 켜기"),b.position.x+40,b.position.y+35,21,tint,b.size.x-46)
			h.rest()
			if not v.resign:m.buttons.append([box,"vs","speed" if i==0 else "auto"])
		m.button(Rect2(1092,15,154,54),"취소" if v.resign else "항복","vs","resign")
	elif finished or v.stopped:m.button(Rect2(1070,15,176,54),"대전 대기실","vs","back",false,not v.dirty or v.stopped)
	h.plate(Rect2(20,591,1240,115),m.LINE,BG)
	if finished:
		if s.get("arena",0):
			m.button(Rect2(805,15,249,54),"전장 보기" if v.report else "전투 통계","vs","report")
			if v.report:summary(m,v)
		h.award("DRAW" if s.winner==2 else ("VICTORY" if s.winner==v.side else "DEFEAT"),162,664,48,244,m.GOLD)
		var result = "전멸" if 0 in total else "20라운드 판정"
		if s.event.kind=="giveup":result = NAME[1-int(s.winner)]+" 진영 항복"
		m.text(result+"  ·  남은 체력  %d 대 %d"%total,298,661,22,m.TEXT,554)
		if v.practice:
			m.button(Rect2(880,614,174,68),"다시 편성","vs","edit")
			m.button(Rect2(1064,614,170,68),"재대결","vs","again",true)
		else:m.button(Rect2(900,614,330,68),"대전 대기실","vs","back",true,not v.dirty or v.stopped)
		return
	if v.resign:
		m.text("지금 항복하고 전투를 끝낼까요?",42,658,24,m.TEXT,746)
		m.button(Rect2(876,614,350,68),"항복 확정","vs","giveup",true,v.enabled())
		return
	var inspecting = v.selected
	if (busy or inspecting<0) and acting>=0:inspecting = acting
	if inspecting>=0:
		var a = s.units[inspecting]
		var u = v.rules.profile(a)
		var gear = a.get("gear","")
		var shade = TEAM[int(a.side)]
		var hp = fx.shown_hp(v,inspecting)
		h.face({"art":m.g.SHOWCASE.find(a.id),"evil":a.side==1},Rect2(34,603,90,90),shade)
		if gear:h.draw_texture_rect(item_texture(m,gear),Rect2(87,653,40,40),false)
		m.text(u.name,137,630,h.fit(u.name,311,22),shade,311,HORIZONTAL_ALIGNMENT_LEFT)
		h.bar(Rect2(138,644,182,10),hp,u.w,shade)
		m.text("%d / %d"%[hp,u.w],325,658,18,m.TEXT,70)
		h.glyph("fate",Vector2(398,636))
		m.text(str(int(a.fate)),427,658,18,m.GOLD,24)
		m.text("방어 %d    이동 %d    사거리 %d"%[u.d+int(a.guard),Rules.speed(u),Rules.reach(u)],137,684,18,m.TEXT,313,HORIZONTAL_ALIGNMENT_LEFT)
	else:
		h.glyph("blades",Vector2(47,628),m.GOLD,3)
		m.text("적 부대 전멸",96,637,24,m.GOLD,355)
		m.text("20라운드 종료 시 남은 체력으로 판정",96,678,18,m.GRAY,355)
	h.draw_rect(Rect2(463,608,2,81),Color(m.LINE,.68))
	if my_turn and not v.automatic and v.resources and v.rules.book(s.units[v.selected]) and (v.slot or v.choosing_spell or v.confirm<0):
		campaign_orders(m,v)
		return
	if v.confirm>=0 and not busy:
		forecast(m,v)
		return
	if my_turn and not v.automatic and not Rules.campaign_mode(s) and s.get("arena",0) and Rules.ready(s,v.selected) and v.rules.book(s.units[v.selected]):
		orders(m,v)
		return
	var hint = "행동할 아군을 선택하세요" if active else "상대가 행동 중입니다"
	if busy and fx.actor>=0:
		hint = {"hit":"반격" if fx.actor==fx.victim else ("사격" if s.event.shot else "근접 공격"),"move":"이동 중","guard":"방어 태세","giveup":"항복"}.get(fx.kind,"")
		if fx.power:hint = fx.power.title+("  ·  반격" if fx.kind=="hit" and fx.actor==fx.victim else "")
	elif v.outgoing:hint = "명령 전송 중"
	elif v.automatic:hint = "자동 전투 중" if active else "자동 전투 대기 중"
	elif active and Rules.ready(s,v.selected):hint = "붉은 적을 공격하거나 방어하세요" if s.locked!=-1 else "청록색 칸으로 이동 · 붉은 적 공격"
	m.text(hint,477,636,h.fit(hint,478,22),m.TEXT,478)
	var logline = board.name+"  ·  숲 엄폐 시 적 사격 -1" if s.get("arena",0) else "한 명씩 번갈아 행동합니다"
	var e = s.event
	if e:
		var who = m.g.roster[s.units[int(e.actor)].id].name
		if e.kind=="power":
			var skill = v.rules.book(s.units[int(e.actor)])[e.power]
			logline = e.get("note",m.g.roster[s.units[int(e.target)].id].name+"  ·  "+skill.text)
		elif e.kind=="hit" and fx.victim>=0:
			var victim_name = m.g.roster[s.units[fx.victim].id].name
			logline = victim_name+"  ·  "+("피해 %d"%e.loss if e.loss else ("운명으로 방어" if e.get("saved",false) else "방어 성공"))
			var attacker_name = m.g.roster[s.units[fx.attacker].id].name
			if e.get("missed",false):logline = attacker_name+("  ·  시전 실패" if fx.spell else "  ·  사격 빗나감")
			if v.age<fx.contact:logline = attacker_name+("  ·  반격 준비" if fx.result.counter else "  ·  공격 준비")
		else:logline = who+"  ·  "+{"move":"이동","guard":"방어 +1","hit":"공격","giveup":"항복"}.get(e.kind,"")
	if not busy:
		if v.tile in board.walls:logline = "장애물 · 지상 이동과 시야 차단"
		elif v.tile in board.trees:logline = "숲 · 이동 비용 2 · 적 사격 명중 -1"
		if v.selected>=0 and s.units[v.selected].get("status",""):logline = Rules.Powers.STATUS[s.units[v.selected].status]
	m.text(logline,477,677,h.fit(logline,478,19),m.GOLD,478)
	m.button(Rect2(976,614,258,68),"방어 후 종료","vs","guard",true,my_turn and not v.automatic and Rules.ready(s,v.selected))

func scale_for(g,art):
	# The flight sheets have a 3x source and show both rider and mount.
	if g.SHOWCASE[art] in g.GIANT.FELL:return 1.68
	# Measure horses with the same yardstick as their foot form.
	if g.mounted(art):return g.GIANT.scale_for(g,art)
	return minf(g.GIANT.scale_for(g,art),minf(117.0/g.companies.width(art),93.0/g.HEIGHTS[art]))

func fighter(m,v,i):
	var h = m.h
	var g = m.g
	var s = v.state
	var a = s.units[i]
	var p = point(a.cell)
	var pos = p+Vector2(0,4)
	var art = g.SHOWCASE.find(a.id)
	var shade = TEAM[int(a.side)]
	var frame = 9 if a.get("down",false) else (4 if a.guard else 0)
	if v.fx.looks.size()!=s.units.size():v.fx.remember(v)
	var memory = v.fx.looks[i]
	var face = memory.direction
	var lift = 0.0
	var fx = v.fx
	var tint = Color("c5c4c0") if a.used else Color.WHITE
	var offset = Vector2.ZERO
	var shooting = false
	var resting = not a.get("down",false)
	var walking = false
	var lock = false
	if v.age<fx.duration:
		if fx.kind=="move" and i==fx.actor:
			var motion = fx.moving(v)
			var cells = fx.path.size()-1
			var step = g.GIANT.route_step(g,art,motion[1],cells,fx.cycles)
			face = motion[2]
			walking = true
			pos = motion[0]+Vector2(0,4)
			frame = g.GIANT.travel_frame(g,art,step,motion[1]/maxf(cells,1.0))
			var rise = g.GIANT.route_lift(g,art,motion[1],cells,step)
			offset = g.GIANT.travel_offset(g,art,frame,face,scale_for(g,art),rise)
			var clearance = maxf(0,pos.y-76-g.HEIGHTS[art]*scale_for(g,art)+offset.y)
			lift = minf(rise,clearance)
			resting = false
			if not g.GIANT.flies(g,art) and a.id!=g.GIANT.WATCHER:
				for j in 6:
					var t = fposmod(g.GIANT.footfall(g,art,step)+j*.167,1)
					var dust = pos-Vector2(face*(13+t*27),sin(t*PI)*((j%3)*4+5))
					h.draw_rect(Rect2(dust.round(),Vector2(5,3)),Color(.83,.73,.51,.42*(1-t)))
		if fx.kind=="power":
			for change in s.event.get("changes",[]):
				if change[0]==i and change[1]!=a.cell:
					pos = point(change[1]).lerp(p,smoothstep(fx.contact,fx.contact+.25,v.age))+Vector2(0,4)
		if (fx.kind=="power" or fx.spell) and i==fx.actor:
			face = 1 if point(s.units[fx.target].cell).x>p.x else (-1 if point(s.units[fx.target].cell).x<p.x else face)
			frame = g.signals.frame(g,art,v.age)
			resting = false
			tint = Color.WHITE
		elif fx.kind=="hit":
			var life = fx.elapsed(v)
			var t = g.CONTACT+life
			if i==fx.attacker:
				var dir = point(s.units[fx.victim].cell)-p
				lock = t>=.12
				shooting = fx.result.ranged
				tint = Color.WHITE
				frame = g.attack_frame(art,t,shooting)
				if not shooting:offset += dir.normalized()*100*g.attack_step(fx.source,t)
				resting = false
			elif i==fx.victim:
				resting = false
				lock = life>=0
				if fx.result.counter and t<.3:frame = g.attack_frame(art,t,false)
				if not fx.result.missed and life>=0:
					offset = fx.receiver.push*g.CUES.recoil(life,fx.receiver.mm,fx.heavy,fx.result.damage)
					if life<.3:frame = 3 if fx.result.damage else (4 if a.guard else 0)
					if fx.result.damage and g.run.state.get("flash",true):tint = Color(1.8,1.45,1.18).lerp(Color.WHITE,smoothstep(.0,.16,life))
					if not a.hp:
						frame = 3 if life<.1 else 9
						tint.a = 1-smoothstep(.24,.58,life)
	h.draw_set_transform(pos,0,Vector2(1,.30))
	var airborne = clampf(lift/85.0,0,1)
	h.draw_circle(Vector2.ZERO,38-10*airborne,Color(.02,.03,.07,(.72-.36*airborne)*tint.a))
	if i==v.selected or (s.turn==a.side and not a.used and s.locked<0):
		h.draw_arc(Vector2.ZERO,39,0,TAU,32,m.GOLD if i==v.selected else shade,4)
	h.draw_set_transform(Vector2.ZERO)
	var k = scale_for(g,art)
	if g.GIANT.hovers(g,art) and frame!=9:
		lift += minf(g.LIMBS.hover(g.clock,i),maxf(0,pos.y-lift-76-g.HEIGHTS[art]*k))
	var shift = g.LIMBS.pivot(memory,g.clock,face,v.speed,g.heavy(art) or g.mounted(art),walking,lock)
	var base = g.LIMBS.stance(g,art,i,face,a.guard,a.hp*2<=g.roster[a.id].w) if resting else g.LIMBS.REST
	g.bend = g.LIMBS.settled(base,shift)
	var spear_pose = -1
	if a.get("gear","")=="javelin":
		var cast_time = v.age if shooting and not fx.spell else -1.0
		spear_pose = Rules.JAVELIN.pose_index(frame,cast_time)
	g.pose(art,frame,pos+offset-Vector2(0,lift),face,tint,k,0,0,h,shooting,spear_pose,i if resting else -1,true,memory.livery)
	g.bend = g.LIMBS.REST
	return pos

func health(m,v,i,pos):
	var h = m.h
	var g = m.g
	var a = v.state.units[i]
	var shade = TEAM[int(a.side)]
	var hp = v.fx.shown_hp(v,i)
	var trail = minf(hp,a.hp)+v.fx.remaining(v,i)
	if hp<=0 and trail<=0:return
	var wounds = int(g.roster[a.id].w)
	var width = maxi(46,wounds*5)
	var box = Rect2((pos-Vector2(width*.5,-5)).round(),Vector2(width,8))
	g.hud_bar(box,hp,wounds,shade,trail,h)
	if a.get("bound") or a.get("shaken") or a.get("down"):
		h.gem(box.position+Vector2(-9,4),8,m.RED)
	elif a.get("mods"):
		h.gem(box.position+Vector2(-9,4),8,m.RED if a.mods.values().min()<0 else m.GOLD)
	if a.get("status",""):
		var debuff = a.status in ["weak","dread","bind"]
		h.gem(box.position+Vector2(-9,4),8,m.RED if debuff else m.GOLD)
	if a.guard:h.draw_texture_rect_region(h.ACTIONS,Rect2(box.end-Vector2(2,17),Vector2(22,22)),Rect2(48,0,24,24))
	if i==v.selected and not v.automatic:
		h.gem(Vector2(pos.x,box.end.y+8),5,m.GOLD)
