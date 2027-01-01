extends RefCounted
# The rules as picture cards: a chapter, a part of it, never more than ten cards at once.
# A card is [picture, name, what it does, small word on the right]. Pictures: see `picture`.
const CHAPTERS = ["전투","기술 · 지형","영웅 · 마법","요새 · 전투단","원정","적장 · 지역"]
const CHASM = preload("res://chasm.png")
const TERRAIN = preload("res://terrain.png")
const REALMS = preload("res://realms.png")
const BANNERS = preload("res://banners.png")
const DUEL = [
	["g:blades","결투","최고 주사위 비교"],["g:sword","공격","주사위 수  ·  타격 수"],["a:0","동률","결투 수치 우위"],["g:fist","힘","높을수록 부상 쉬움"],
	["g:shield","방어","높을수록 부상 어려움"],["d:accuracy","사격","명중 굴림  →  부상 굴림"],["g:round","주도권","라운드마다 주사위"],["g:crown","기세","처치 · 추락 · 충돌 +1"]]
const MEANS = [
	["g:flame","권능","굴림 눈 +1"],["g:will","의지","마법 시전  ·  저항"],["g:fate","운명","4+  피해 1 차단"],["d:resolve","용기","5 미만  공포에 결투 -1"],
	["m:drill","특기","진급 · 전투 경험 시 1개"],["m:heal","상처","다음 전투까지 유지"],["g:skull","전사","쓰러지면 영구 이탈  ·  영웅 재영입 불가"],["s:dread","붕괴","절반 전사 시 도주 · 동요"]]
const TACTICS = [
	["g:shield","방패","주사위 2배  ·  반격 없음"],["d:combat","협공","적 반대편 아군  ·  타격 +1"],["s:bind","포위","퇴로 없는 적 타격 2배"],["d:charge","창 지원","뒤 창병  ·  주사위 +1"],
	["a:charge","카발리 차지","2칸 돌격  ·  승리 시 넘어짐"],["g:foot","넘어짐","반격 불가  ·  피격 2배"],["d:move","교전 이탈","행동점 +2"],["g:gate","증원","붉은 칸 점거 시 차단"],["g:eye","적 의도","붉은 점선  ·  위협 버튼  전체 표시"],["b:13","낙마","말 공격  ·  기수는 도보로 전투"]]
const GROUND = [
	["c:1","구덩이","밀리면 추락  ·  병사 즉사"],["t:0","바위 · 폐허","통행 · 시야 차단"],["t:8","수풀","행동점 2  ·  피사격 -1"],["m:rest","불길","진입 시 화상"],
	["g:keep","고지","주사위 +1  ·  명중 +1"],["d:strength","충돌","부딪히면 양쪽 피해"],["g:foot","강 · 균열","다리로만 통행  ·  빠지면 추락"],["g:cog","지형 장치","칸에 멈추면 작동  ·  적도 사용"],["y:gondor","진영 주사위","문양 = 6"]]
const FORT = [
	["g:keep","성채","내구 0이면 패배"],["g:gate","성문","아군만 통과"],["g:shield","성벽","방어 +1  ·  엄폐"],["m:gold","보급","처치 · 웨이브 종료 시 획득"],["g:cog","정비","웨이브 사이 시설 · 수리"],["w:5","장치","옆 칸 아군 필요"]]
const LEGION = [
	["g:crown","전투단","영웅 행동 공유"],["s:dread","와해","대장 전사 시 용기 판정"],["m:morale","군단 규칙","같은 세력 4명"]]
const FEAT = [["m:morale","비기","전설 · 용맹 영웅의 고유 기술"],["g:round","충전","영웅마다 다른 조건  ·  프로필 표시"],["d:combat","발동","권능 · 행동점 소모 없음  ·  재충전 가능"],["m:elite","전투 시작","절반 충전"],["g:crown","첫 출정","처음 이끄는 영웅  ·  원정 내내 완충 시작"]]
const COMRADES = [
	["d:combat","전우","나란히 2전 생존  ·  결투 +1"],["g:shield","생사의 전우","4전  ·  치명상 1회 무효"],["g:sword","분노","전우 전사  ·  공격 +1"],["s:dread","비탄","3전  ·  용기 -1"],["g:skull","복수","부상 1 재굴림  ·  3명 처치 시 결투 +1"]]
const ROAD = [
	["m:morale","군기","0이면 막 처음으로"],["g:round","재도전","소진 시 원정 종료"],["g:skull","부대 전멸","원정 종료"],["m:elite","정예","결전 효과 2배  ·  계략 해제"],
	["g:grid","유물 세트","모으면 추가 효과"],["m:gear","장비 노획","장비 든 적 영웅 처치"],["b:0","기치","원정마다 하나"],["b:8","맹세","제약 최대 3  ·  결전 보상"],
	["m:boss","길 위의 습격","이동마다 판정  ·  그림자가 짙을수록 잦음"],["m:rest","그림자 감소","무사 귀환 1  ·  적장 격파 2"],["b:12","그림자 증가","영웅 전사 1  ·  악 세력 영입 1  ·  절대반지 승리마다 1"]]
const DANGER = {"steam":["c:1","증기"],"lava":["c:2","용암"],"slide":["t:0","산사태"],"barrage":["s:flame","포격"],"gaze":["g:eye","붉은 눈"],"whisper":["s:chill","망령"],"web":["r:2","거미줄"],"fire":["r:0","봉화"],"hoard":["r:1","황금"],"heal":["r:3","치유의 나무"]}
const TASKS = {"scouting":"p:3","purge":"p:1","hold":"p:0","rescue":"p:2","escort":"p:4","breakthrough":"d:march","survive":"g:round","commander":"m:boss","annihilation":"g:skull","defense":"g:keep"}
const PLOTS = {"levy":"b:8","iron":"b:9","hatred":"b:15","terror":"b:12","haste":"b:13","dark":"g:eye","plunder":"b:11"}
var r

func halves(name,list):
	var n = ceili(list.size()/8.0)
	var size = ceili(list.size()/float(n))
	return range(n).map(func(i):return [name+(" %d"%(i+1) if n>1 else ""),list.slice(i*size,(i+1)*size)])

# [name of the part, its cards]
func parts(k):
	var g = r.g
	match k:
		0: return [["결투",DUEL],["부상",[]],["능력 · 생존",MEANS],["전술",TACTICS]]
		1:
			var skill = func(id):return ["a:"+id,g.arts.LIST[id][0],g.arts.LIST[id][5],[g.arts.LIST[id][1],g.arts.LIST[id][2]]]
			return halves("기술",g.arts.ORDER.filter(func(id):return id not in g.arts.LENT).map(skill))+[["장비 기술",g.arts.LENT.map(skill)],["함성",g.cries.LIST.keys().map(func(id):return ["a:horn",g.cries.LIST[id][0],g.cries.LIST[id][1],[0,g.cries.PRICE]])]]+[["지형",GROUND]]
		2:
			return halves("영웅",g.deeds.LIST.keys().map(func(id):return ["d:"+id,g.deeds.LIST[id][0],g.deeds.LIST[id][1]]))+[["비기",FEAT]]+halves("마법",g.magic.LIST.keys().map(func(id):return ["s:"+id,g.magic.LIST[id][0],g.magic.LIST[id][4],"%d+"%g.magic.LIST[id][1]]))
		3:
			var S = r.siege
			return [["요새",FORT],["시설",range(S.ORDER.size()).map(func(i):return ["w:%d"%i,S.KINDS[S.ORDER[i]][0],S.KINDS[S.ORDER[i]][4],"보급 %d"%S.KINDS[S.ORDER[i]][1]])],
				["병사 계급",r.data.veterancy.map(func(v):return ["b:0",v.name,v.text+"  ·  특기 1","%d XP"%v.xp])],["전투단",LEGION+g.legion.TIERS.map(func(t):return ["m:morale",t[1],"병사 %d명"%t[2]])]]
		4:
			var F = r.front
			return [["결전 효과",F.GAINS.keys().map(func(id):return [TASKS[id],r.TASKS[id],F.text(id,1)])],["계략",F.SCHEMES.keys().map(func(id):return [PLOTS[id]]+F.SCHEMES[id])],["전우",COMRADES],["원정",ROAD]]+halves("운명",r.destiny.LIST.keys().map(func(k):
				var e = r.destiny.LIST[k]
				var face_ = k if g.roster.has(k) else g.roster.keys().filter(func(i):return r.family(i)==k)[0]
				return ["u:"+face_,e.name,"  ·  ".join(e.need.map(func(n):return " / ".join(n.map(func(c):return c[3]+(" %d%s"%[c[2],{"with":"전","lord":"회","live":"전"}.get(c[0],"")] if c[2]>1 else "")))))+("  ·  전사 후 귀환" if e.has("last") else "")]))
	var L = r.lords
	return halves("적장",L.LORDS.keys().map(func(id):return ["u:"+id,g.roster[id].name.split("(")[0],L.LORDS[id].weak," · ".join(L.LORDS[id].moves)])+[["g:sword","빈틈","공격 직후 방어 감소"],["g:shield","굳건","한 라운드 피해 차단"]])+[["지역",DANGER.keys().map(func(id):return DANGER[id]+[r.realms.KINDS[id][0]])]]

# g mark of the interface, m mark of the road, d heroic action, s spell, a weapon art, w work, t terrain, c pit, r land, p task, y die, b standard or seal, u fighter
func picture(m,what,box):
	var h = m.h
	var bits = what.split(":")
	var c = box.get_center()
	h.draw_rect(box,Color("0a0e10"))
	h.draw_rect(box,Color(m.LINE,.7),false,2)
	var big = 1.7 if box.size.x>100 else 1.0
	var at = Rect2(c-Vector2(24,24)*big,Vector2(48,48)*big)
	match bits[0]:
		"g": h.glyph(bits[1],c-Vector2(21,21)*(5/3.0 if big>1 else 1.0),Color.WHITE,5 if big>1 else 3)
		"m": m.road.mark(bits[1],c,3.5 if big>1 else 2.0)
		"y": h.g.dice.face(h,Rect2(c-Vector2(17,17)*(3 if big>1 else 1.5),Vector2(34,34)*(3 if big>1 else 1.5)),bits[1],6)
		"d": h.icon(h.DEEDS,h.DEED.find(bits[1]),at)
		"s": h.icon(h.LORE,h.SPELL.find(bits[1]),at)
		"a": h.icon(r.g.arts.SHEET,maxi(0,r.g.arts.ORDER.find(bits[1])),at)
		"w": h.draw_texture_rect_region(r.siege.WORKS,box.grow(-4),Rect2(int(bits[1])*72,0,72,72))
		"t": h.draw_texture_rect_region(TERRAIN,box.grow(-4),Rect2(int(bits[1])%4*96+8,int(bits[1])/4*112+20,80,88))
		"c": h.draw_texture_rect_region(CHASM,Rect2(c-Vector2(30,16),Vector2(60,33)),Rect2(int(bits[1])*80,20,80,44))
		"r": h.draw_texture_rect_region(REALMS,box.grow(-4),Rect2(int(bits[1])*96,0,96,96))
		"p": h.draw_texture_rect_region(r.PROP_SHEET,box.grow(-4),Rect2(int(bits[1])*96,16,96,96))
		"b":
			var i = int(bits[1])
			h.draw_texture_rect_region(BANNERS,Rect2(c-Vector2(24,28)*big,Vector2(48,56)*big),Rect2(i%8*24,i/8*28,24,28))
		"u": m.portrait(bits[1],c,box.size.x-8,box.size.y-8)

func draw(m):
	var h = m.h
	for k in CHAPTERS.size():
		m.button(Rect2(26+k*206,98,200,52),CHAPTERS[k],"rulepage",k,m.rule_page==k)
	var all = parts(m.rule_page)
	var part = clampi(m.rule_part,0,all.size()-1)
	for i in all.size():
		var box = Rect2(26+i*166,160,160,48)
		m.buttons.append([box,"rulepart",i])
		var lit = i==part
		h.draw_rect(box,Color("3a2a14") if lit else Color("0d1216d0"))
		h.draw_rect(Rect2(box.position+Vector2(0,45),Vector2(160,3)),m.GOLD if lit else Color(m.LINE,.6))
		m.text(all[i][0],box.position.x,box.position.y+32,21,m.GOLD if lit else m.GRAY,160)
	var cards = all[part][1]
	if not cards:
		wounds(m)
		return
	var rows = ceili(cards.size()/2.0)
	var tall = minf(470.0/rows,112)
	for i in cards.size():
		var e = cards[i]
		var box = Rect2(26+i%2*617,220+int(i/2)*tall,611,tall-8)
		h.plate(box,m.LINE,Color("0f1417f0"))
		var side = minf(box.size.y-16,80)
		picture(m,e[0],Rect2(box.position+Vector2(10,(box.size.y-side)/2),Vector2(side,side)))
		var x = box.position.x+side+28
		var y = box.get_center().y
		m.text(e[1],x,y-8,24,m.GOLD)
		m.text(e[2],x,y+25,h.fit(e[2],box.end.x-x-14,20),m.TEXT)
		if e.size()<4:
			continue
		if e[3] is Array: # action points and spirit
			for n in e[3][0]+e[3][1]:
				h.gem(Vector2(box.end.x-24-(e[3][0]+e[3][1]-1-n)*20,y-16),8,h.GREEN if n<e[3][0] else Color("ff9b4a"))
		else:
			m.text(e[3],x,y-9,20,h.RED if e[0][0]=="u" else m.TEAL,box.end.x-x-16,HORIZONTAL_ALIGNMENT_RIGHT)
	if m.rule_page==1 and part<all.size()-1:
		h.gem(Vector2(1010,184),8,h.GREEN)
		m.text("행동점",1026,191,20,m.TEXT)
		h.gem(Vector2(1126,184),8,Color("ff9b4a"))
		m.text("기세",1142,191,20,m.TEXT)
	elif m.rule_page==2:
		m.text("권능 1" if part<2 else "행동점 2",900,191,20,m.TEAL,340,HORIZONTAL_ALIGNMENT_RIGHT)

# Strength against defence, told by dice.
func wounds(m):
	var h = m.h
	for i in 5:
		var box = Rect2(26,220+i*94,1228,86)
		var y = box.get_center().y
		h.plate(box,m.LINE,Color("0f1417f0"))
		h.glyph("fist",Vector2(50,y-21),Color.WHITE,3)
		m.text("−",96,y+8,24,m.GRAY,24)
		h.glyph("shield",Vector2(124,y-21),Color.WHITE,3)
		m.text(["+2 이상","0 ~ +1","-1 ~ -2","-3 ~ -4","-5 이하"][i],206,y+9,25,m.GOLD)
		for k in 6:
			var on = k+1>=[3,4,5,6,6][i]
			h.die(Rect2(430+k*66,y-26,52,52),k+1,on,m.TEAL if on else Color("33383a"))
		m.text(["3+","4+","5+","6+","6  →  4+ ~ 6+"][i],860,y+9,25,m.TEAL,370,HORIZONTAL_ALIGNMENT_RIGHT)
