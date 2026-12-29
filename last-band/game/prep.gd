extends RefCounted
# Preparations between two waves: works, men and repairs along the bottom, the coming wave on the right.
const TABS = ["시설","병력","정비"]
const CARDS = 7
static var page = 0

static func card(i): return Rect2(14+i*122,620,117,92)
static func tab_box(i): return Rect2(588+i*112,10,106,60)

static func draw(m):
	var h = m.h
	var S = m.r.siege
	var g = m.g
	var T = h.T
	var left = h.L+10
	h.band(Rect2(h.L,T,h.R-h.L,78-T),"under")
	m.text((S.fort.name if S.fort else m.r.TASKS.defense)+"   "+S.goal(),left+14,48,21,m.GOLD)
	var at = 562.0-14
	for e in [["보급",S.supply,m.GOLD],["성문",S.gate,m.TEXT if S.gate>3 else h.RED],["성채",S.keep,m.TEXT if S.keep>3 else h.RED]]:
		at -= h.span(str(int(e[1])),23)
		h.write(int(e[1]),at,49,23,e[2])
		at -= h.span(e[0],19)+5
		h.write(e[0],at,48,19,m.GRAY)
		at -= 16
	for i in 3:
		m.button(tab_box(i),TABS[i],"prep",["tab",i],S.tab==i)
	m.button(Rect2(h.R-126,10,116,60),"나가기","prep",["quit"])
	var rule = g.legion.words(false)
	if rule:
		var w = h.span(rule,19)+28
		h.plate(Rect2(left,76,w,32))
		m.text(rule,left+14,98,19,m.TEAL)
	h.band(Rect2(h.L,h.B-h.DEEP,h.R-h.L,h.DEEP),"over")
	coming(m)
	match S.tab:
		0: works(m)
		1: men(m)
		2: mends(m)
	m.button(Rect2(880,620,386,92),"%d웨이브 시작"%S.wave,"prep",["march"],true,g.gathered()>=1)

# The next wave, warband by warband.
static func coming(m):
	var S = m.r.siege
	var h = m.h
	var bands = S.waves[S.wave-1].filter(func(b):return b).map(func(b):return b.map(S.who))
	var box = Rect2(h.R-262,78,252,34+bands.size()*62)
	h.plate(box,Color("a34f41"))
	m.text("%d웨이브   %d명"%[S.wave,S.ahead().size()],box.position.x+14,box.position.y+26,20,h.RED)
	for k in bands.size():
		var count = {}
		for id in bands[k]:
			count[id] = count.get(id,0)+1
		var ids = count.keys()
		var y = box.position.y+36+k*62
		for j in mini(ids.size(),4):
			var u = {id=ids[j],art=m.g.SHOWCASE.find(ids[j]),evil=true}
			var first = j==0 and m.g.roster[ids[j]].hero
			var r = Rect2(box.position.x+8+j*59,y,54,54)
			h.face(u,r,h.GOLD if first else Color("a34f41"))
			if count[ids[j]]>1:
				h.outlined("×%d"%count[ids[j]],r.position.x,r.end.y-3,19,m.TEXT,52,HORIZONTAL_ALIGNMENT_RIGHT)
		if ids.size()>4:
			h.outlined("+%d"%ids.slice(4).reduce(func(n,id):return n+count[id],0),box.end.x-60,y+20,19,m.GOLD,52,HORIZONTAL_ALIGNMENT_RIGHT)

static func frame(m,i,on,lit,arg):
	var h = m.h
	var box = card(i)
	m.buttons.append([box,"prep",arg])
	return h.knob(box,m.GOLD if lit else m.LINE,Color("4a3417") if lit else (m.INK if on else Color("10131c")),on)

static func price(m,box,n,on):
	var h = m.h
	h.outlined(str(n) if n else "무료",box.position.x,box.position.y+22,20,(m.GOLD if on else h.RED) if n else m.TEAL,box.size.x-8,HORIZONTAL_ALIGNMENT_RIGHT)

static func strip(m,text,tint):
	var h = m.h
	var w = minf(h.span(text,20)+32,1240)
	h.plate(Rect2(14,570,w,33),m.GOLD)
	m.text(text,30,593,h.fit(text,w-24,20),tint)

static func works(m):
	var S = m.r.siege
	var h = m.h
	for i in S.ORDER.size():
		var id = S.ORDER[i]
		var e = S.KINDS[id]
		var on = S.supply>=S.price(id)
		var box = frame(m,i,on,S.placing==id,["place",id])
		h.draw_texture_rect_region(S.WORKS,Rect2(box.position+Vector2(8,0),Vector2(72,72)),Rect2(i*72,0,72,72),Color.WHITE if on else Color(.5,.5,.55))
		h.outlined(e[0],box.position.x,box.end.y-9,20,m.TEXT if on else m.GRAY,box.size.x)
		price(m,box,S.price(id),on)
		if S.stock.get(id,0)>1:
			h.outlined("×%d"%S.stock[id],box.position.x+4,box.position.y+22,19,m.TEAL)
	if S.placing:
		var e = S.KINDS[S.placing]
		strip(m,"%s   %s   ·   %s"%[e[0],e[4],{"floor":"성벽 외 빈 칸","wall":"성벽 위","home":"성벽 안쪽"}[e[3]]],m.TEXT)

static func men(m):
	var S = m.r.siege
	var h = m.h
	var list = S.recruits()
	var many = CARDS if list.size()<=CARDS else CARDS-1
	page = page%maxi(1,ceili(list.size()/float(many)))
	for i in many:
		var k = page*many+i
		if k>=list.size():
			break
		var e = list[k]
		var on = not e[2] and S.supply>=e[1]
		var box = frame(m,i,on,false,["call",k])
		var u = m.g.roster[e[0]]
		h.face({id=e[0],art=m.g.SHOWCASE.find(e[0]),evil=false},Rect2(box.position+Vector2(8,6),Vector2(58,58)),m.GOLD if u.hero else Color("3f8494"))
		h.outlined(u.name.split("(")[0],box.position.x+3,box.end.y-9,h.fit(u.name.split("(")[0],box.size.x-8,19),(m.GOLD if u.hero else m.TEXT) if on else m.GRAY,box.size.x-6)
		price(m,box,e[1],on)
	if list.size()>CARDS:
		var box = frame(m,CARDS-1,true,false,["page"])
		m.text("%d / %d"%[page+1,ceili(list.size()/float(many))],box.position.x,box.position.y+54,20,m.TEXT,box.size.x)
	var mine = S.alive(false).size()
	strip(m,"인원 %d / %d   ·   전투단 여유 %d"%[mine,S.HOLD,maxi(0,m.g.legion.room(false))] if list else "예비대 없음",m.TEXT)

static func mends(m):
	var S = m.r.siege
	var h = m.h
	var u = m.g.current
	for i in S.MENDS.size():
		var id = S.MENDS.keys()[i]
		var e = S.MENDS[id]
		var on = S.can_mend(id) and S.supply>=e[2]
		var box = frame(m,i,on,false,["mend",id])
		m.text(e[0],box.position.x,box.position.y+44,20,m.TEXT if on else m.GRAY,box.size.x)
		m.text(e[1],box.position.x,box.position.y+76,20,m.TEAL if on else m.GRAY,box.size.x)
		price(m,box,e[2],S.supply>=e[2])
	var line = "%s   상처 %d/%d"%[u.name,u.hp,u.w]
	if u.hero:
		line += "   ·   위력 %d/%d   ·   의지 %d/%d   ·   운명 %d/%d"%[u.m,u.m0,u.will,u.will0,u.t,u.t0]
	strip(m,line,m.TEXT)

static func handle(m,arg):
	var S = m.r.siege
	m.g.auto = false
	match arg[0]:
		"tab":
			S.tab = arg[1]
			S.placing = ""
		"quit":
			if m.r.active:
				m.r.camp()
			else:
				m.r.screen = m.r.lobby()
			S.on = false
		"march": m.r.fight()
		"place": S.placing = "" if S.placing==arg[1] else arg[1]
		"call": S.call_up(S.recruits()[arg[1]])
		"page": page += 1
		"mend": S.mend(arg[1])

static func tap(m,c):
	var S = m.r.siege
	m.g.auto = false
	if S.placing:
		if not S.build(S.placing,c):
			S.placing = "" if not m.g.occupant(c) else S.placing
			if m.g.occupant(c) and not m.g.occupant(c).evil:
				S.placing = ""
				m.g.current = m.g.occupant(c)
		return
	if S.works.has(c):
		S.remove(c)
		return
	m.r.place(c)
