extends RefCounted
# The book of this expedition, written as it goes: battles, choices, those who fell and those who came.
# A line is {d: day, c: chapter, t: what happened, x: how it is remembered, k: kind, f: whose faces, p: picture}.
const MOST = 160
var r
var s
var page = -1 # -1 is the last one

func setup(run):
	r = run
	s = run.state
	for key in [["annals",[]],["day",1]]:
		if not s.has(key[0]):
			s[key[0]] = key[1]

# `faces` are the ids of those it is about, `sign` a picture of rulebook.gd when nobody is.
func add(text,line="",kind="road",faces=[],sign=""):
	var e = {d=int(s.day),c=r.journey.chapter(),t=text,x=line,k=kind}
	if faces: e.f = faces
	elif sign: e.p = sign
	s.annals.append(e)
	if s.annals.size()>MOST:
		s.annals.remove_at(0)

func pass_days(n): s.day = int(s.day)+n

# A battle is over: where, how, whose day it was and who stays behind.
func battle(win,dead):
	var g = r.g
	var men = g.units.filter(func(u):return not u.evil and not u.get("guest",false))
	var place = r.TASKS.get(r.job.mission,"")
	var line = ""
	var hero = []
	if men:
		var ace = men.reduce(func(a,b):return a if a.kills>=b.kills else b)
		var killed = g.units.filter(func(u):return u.evil and u.hp<=0 and u.hero).map(func(u):return u.name.split("(")[0])
		hero = [ace.id]
		if win:
			line = "%s, 적 %d명을 쓰러뜨리다."%[ace.name.split("(")[0],int(ace.kills)] if ace.kills else ""
			if killed:
				line += "%s%s 전사."%["  " if line else "",", ".join(killed.slice(0,2))]
		else:
			line = "퇴각." if r.retreat else "전열이 무너지다."
	add("%s  ·  %s  ·  %s"%[r.job.get("name",""),place,"승리" if win else "패배"],line,"win" if win else "loss",hero)
	if dead.size()==1:
		add("%s 전사"%dead[0][0],dead[0][1],"dead",[dead[0][2]])
	elif dead: # one card for all of them
		add("전사  %d명"%dead.size(),", ".join(dead.map(func(e):return e[0]))+".","dead",dead.map(func(e):return e[2]))

const ROWS = 4
# Lines written before there were pictures show the sign of their kind.
const SIGN = {"win":"m:battle","loss":"g:skull","dead":"g:skull","hero":"g:crown","tale":"m:event","road":"g:foot","act":"m:boss","duel":"g:blades"}

func pages(): return maxi(1,ceili(s.annals.size()/float(ROWS*2)))

# Two columns of cards: a picture, what happened, one line more. The dead stand in a row.
func draw(m):
	var h = m.h
	var all = s.annals
	var n = pages()
	var at = n-1 if page<0 else clampi(page,0,n-1)
	r.chronicle.book.r = r
	if not all:
		m.text("빈 책장",40,360,24,m.GRAY,1200)
	for i in mini(ROWS*2,all.size()-at*ROWS*2):
		var e = all[at*ROWS*2+i]
		var box = Rect2(26+int(i/ROWS)*617,100+(i%ROWS)*126,611,118)
		var dark = e.k in ["dead","loss"]
		var tone = {"win":m.TEAL,"loss":h.RED,"dead":h.RED,"hero":m.GOLD,"act":m.GOLD,"duel":Color("ff9d5c")}.get(e.k,m.TEXT)
		h.plate(box,m.GOLD if e.k=="act" else m.LINE,Color("1d1010f0") if dark else (Color("2a2110f0") if e.k=="act" else Color("0f1417f0")))
		h.draw_rect(Rect2(box.position+Vector2(4,6),Vector2(5,106)),tone)
		var faces = e.get("f",[])
		var x = box.position.x+18
		for id in faces.slice(0,3 if faces.size()>1 else 1):
			r.chronicle.book.picture(m,"u:"+str(id),Rect2(x,box.position.y+14,90,90))
			x += 95
		if not faces:
			r.chronicle.book.picture(m,e.get("p",SIGN.get(e.k,"g:foot")),Rect2(x,box.position.y+14,90,90))
			x += 95
		x += 12
		var wide = box.end.x-x-14
		m.text("%d일"%int(e.d),box.position.x,box.end.y-12,18,m.GRAY,597,HORIZONTAL_ALIGNMENT_RIGHT)
		m.text(e.t,x,box.position.y+42,h.fit(e.t,wide,23),tone)
		if e.x:
			m.fold(e.x,x,box.position.y+70,wide-56,18,m.TEXT)
	m.button(Rect2(410,622,120,62),"이전","annal_page",at-1,false,at>0)
	h.outlined("%d / %d"%[at+1,n],530,660,21,m.TEXT,220)
	m.button(Rect2(750,622,120,62),"다음","annal_page",at+1,false,at+1<n)
