extends RefCounted
# Preview the selected road without rolling offers, advancing a stop, or
# applying a purchase. Keep this page out of the battle and its dice.
const ADVICE = {
	"defense":"성벽 위에는 궁수, 성문 안쪽에는 창병",
	"hold":"거점 한 칸 안에서 적보다 높은 점유력 유지",
	"rescue":"포로 곁의 적을 먼저 몰아내고 구출 후에도 버티세요.",
	"scouting":"서로 다른 길로 나눠 정찰 지점 네 곳을 밟으세요.",
	"purge":"양쪽 소굴로 기동대를 보내고 중앙에서 적을 막으세요.",
	"escort":"두 명은 수레 곁에 남기고 앞길 먼저 확보",
	"breakthrough":"동쪽 끝을 밟은 병사는 돌아와도 생존 시 인정",
	"commander":"적장의 퇴로를 막고 여러 방향에서 협공",
	"survive":"마지막 한 명이라도 7라운드 종료까지 지키세요.",
	"annihilation":"앞줄에 방패병을 세우고 한 명씩 집중 공격"
}

static func scout(r):
	var team = r.state.army.filter(func(m):return m.field)
	var ids = r.enemy_line().ids
	if r.job.get("rival"):ids.append(r.job.rival.id)
	var gallery = []
	var roles = [0,0,0,0]
	for id in ids:
		var u = r.g.roster[id]
		if id not in gallery:gallery.append(id)
		roles[0] += int(u.hero)
		roles[1] += int(u.shootRange>0)
		roles[2] += int("mounted" in u.traits)
		roles[3] += int(u.mm>=50 or "monster" in u.traits)
	gallery.sort_custom(func(a,b):return r.g.roster[a].points>r.g.roster[b].points)
	if r.job.boss:
		gallery.erase(r.job.boss)
		gallery.push_front(r.job.boss)
	var debt = r.journey.injured().size()
	var choices = []
	for i in r.state.army.size():
		var m = r.state.army[i]
		if not r.can_promote(m):continue
		for id in r.depot.promotion(m).targets:
			var q = r.depot.quote(m,id)
			if not q.reason and not r.owns(id,i):
				choices.append([i,id,q.fee])
				break
	return {roles=roles,faces=gallery.slice(0,3),count=ids.size(),enemy=r.journey.worth(ids),
		ours=team.reduce(func(n,m):return n+r.g.roster[m.id].points,0),hurt=debt,choices=choices}

static func row(m,y,icon,title,note,button,action,arg=null,on=true):
	var box = Rect2(686,y,556,101)
	m.h.slot(box,m.LINE,Color("101a20ec"))
	m.h.glyph(icon,box.position+Vector2(15,29),m.GOLD if on else m.GRAY,3)
	title = m.h.shortened(title,319)
	note = m.h.shortened(note,320)
	m.text(title,752,y+39,m.h.fit(title,319,23),m.TEXT)
	m.text(note,752,y+73,m.h.fit(note,320,19),m.TEAL if on else m.GRAY)
	m.button(Rect2(1081,y+15,144,71),button,action,arg,false,on)

static func draw(m):
	var h = m.h
	var r = m.r
	var s = r.state
	var job = r.job
	var d = m.once("council",func():return scout(r))
	var frame = Rect2(30,104,624,580)
	h.plate(frame,m.LINE,m.INK)
	h.draw_texture_rect(r.map,Rect2(37,111,610,309),false,Color(.68,.71,.79))
	h.draw_rect(Rect2(37,111,610,61),Color("090e15dc"))
	h.trim(frame)
	var name = "%d전  ·  %s"%[job.n,job.title if job.boss else job.name]
	name = h.shortened(name,365)
	h.royal(name,54,151,h.fit(name,365,26),m.GOLD)
	m.text(r.TASKS[job.mission],424,150,22,m.TEXT,198,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in d.faces.size():
		var id = d.faces[i]
		var x = 342 if i==0 else (143 if i==1 else 541)
		var base = 354 if i==0 else 361
		h.draw_set_transform(Vector2(x,base),0,Vector2(1,.22))
		h.draw_circle(Vector2.ZERO,73,Color("030306bd"))
		h.draw_set_transform(Vector2.ZERO)
		m.portrait(id,Vector2(x,base-(83 if i==0 else 66)),172 if i==0 else 136,211 if i==0 else 166)
		var title = h.shortened(m.g.roster[id].name,180)
		h.draw_rect(Rect2(x-94,371,188,35),Color("05090fce"))
		m.text(title,x-90,396,h.fit(title,180,20),m.GOLD if i==0 else m.TEXT,180)
		m.buttons.append([Rect2(x-93,181,186,228),"profile",[id,null]])
	m.text("아군  %d명   %d pt"%[r.field_count(),d.ours],56,456,22,m.TEAL)
	m.text("적군  %d명   %d pt"%[d.count,d.enemy],329,456,22,m.RED,296,HORIZONTAL_ALIGNMENT_RIGHT)
	var left = clampf(float(d.ours)/maxf(1,d.ours+d.enemy),0,1)*568
	h.draw_rect(Rect2(56,471,568,9),m.RED)
	h.draw_rect(Rect2(56,471,left,9),m.TEAL)
	h.gem(Vector2(56+left,475),8,m.GOLD)
	m.text("기본 포인트 비교   ·   훈련과 장비 효과 제외",56,510,18,m.GRAY)
	for i in 4:
		m.text(["영웅","사격","기마","대형"][i]+"  %d"%d.roles[i],56+i*142,551,21,m.TEXT)
	h.draw_line(Vector2(56,571),Vector2(625,571),m.LINE,2)
	var hint = ADVICE[job.mission]
	var formation = "성벽 배치" if job.mission=="defense" else "추천 진형   "+r.formations.NAMES[r.formations.suggest(r)]
	if r.stagger_wings():
		formation = "나즈굴 증원  ·  2, 3라운드에 한 기씩"
		hint = "선발대를 포위하고 동쪽 증원로에 궁수 배치"
	m.text(formation,56,610,23,m.GOLD)
	m.text(hint,56,650,h.fit(hint,566,21),m.TEXT)
	row(m,105,"plus","부상자 %d명"%d.hurt,"전원 치료  %d금"%r.heal_cost() if d.hurt else "모두 건강합니다","치료","heal",null,d.hurt>0 and s.gold>=r.heal_cost())
	row(m,218,"shield","출전 %d명"%r.field_count() if r.MAX_ARMY==r.oaths.MANY else "출전 %d / %d명"%[r.field_count(),r.MAX_ARMY],"남은 한도  %d pt   ·   예비대 %d명"%[r.limit_points()-r.points(),s.army.size()-r.field_count()],"부대 편성","camp")
	if d.choices:
		var pick = d.choices[0]
		var who = s.army[pick[0]]
		var fee = "  %d금"%pick[2]
		var target = h.shortened(m.g.roster[pick[1]].name,320-h.span(fee,18))
		var note = m.g.roster[who.id].name+" → "+target+fee
		if h.span(note,18)>320:note = target+fee
		row(m,331,"crown","진급 가능  %d명"%d.choices.size(),note,"병력 정보","member",pick[0])
	else:
		var i = r.perks.waiting()
		row(m,331,"crown","특기 선택 가능" if i>=0 else "병력 성장",m.g.roster[s.army[i].id].name if i>=0 else "훈련과 진급 조건 확인","특기 선택" if i>=0 else "병력 정보","specialize" if i>=0 else "member",0)
	row(m,444,"blades","병력 보충","영입 전에 출전과 예비 인원 확인","병력 영입","hire")
	var limit = r.rescue_limit()
	var status = "전멸 시 최대 %d명 구조  ·  4명 이상 쓰러지면 1회"%limit if limit else ("이번 전투 구조 소진" if s.difficulty in ["easy","normal"] or r.expanded() else "전멸 시 구조 없음")
	m.text(status,686,583,h.fit(status,556,20),m.TEAL if limit else m.GRAY,556)
	m.button(Rect2(686,606,205,78),"원정 지도","map")
	m.button(Rect2(903,606,339,78),"출전 배치","start",null,true,r.field_count()>0 and r.points()<=r.limit_points())
