extends RefCounted
# The book of this expedition, written as it goes: battles, choices, those who fell and those who came.
# A line is {d: day, c: chapter, t: what happened, x: how it is remembered, k: kind}.
const MOST = 160
const TONE = {"win":Color("3d5a1e"),"loss":Color("8c2a16"),"dead":Color("8c2a16"),"hero":Color("8a5a12"),"tale":Color("1f4e63"),"road":Color("5a4426"),"act":Color("6b3a12"),"duel":Color("7a1f4a")}
var r
var s
var page = -1 # -1 is the last one

func setup(run):
	r = run
	s = run.state
	for key in [["annals",[]],["day",1]]:
		if not s.has(key[0]):
			s[key[0]] = key[1]

func add(text,line="",kind="road"):
	s.annals.append({d=int(s.day),c=r.journey.chapter(),t=text,x=line,k=kind})
	if s.annals.size()>MOST:
		s.annals.remove_at(0)

func pass_days(n): s.day = int(s.day)+n

# A battle is over: where, how, whose day it was and who stays behind.
func battle(win,dead):
	var g = r.g
	var men = g.units.filter(func(u):return not u.evil and not u.get("guest",false))
	var place = r.TASKS.get(r.job.mission,"")
	var line = ""
	if men:
		var ace = men.reduce(func(a,b):return a if a.kills>=b.kills else b)
		var killed = g.units.filter(func(u):return u.evil and u.hp<=0 and u.hero).map(func(u):return u.name.split("(")[0])
		if win:
			line = "%s, 적 %d명을 쓰러뜨리다."%[ace.name.split("(")[0],int(ace.kills)] if ace.kills else ""
			if killed:
				line += "%s%s 전사."%["  " if line else "",", ".join(killed.slice(0,2))]
		else:
			line = "퇴각." if r.retreat else "전열이 무너지다."
	add("%s  ·  %s  ·  %s"%[r.job.get("name",""),place,"승리" if win else "패배"],line,"win" if win else "loss")
	for e in dead:
		add("%s 전사"%e[0],e[1],"dead")

const ROWS = 7

func pages(): return maxi(1,ceili(s.annals.size()/float(ROWS*2)))

func draw(m):
	var h = m.h
	var all = s.annals
	var n = pages()
	var at = n-1 if page<0 else clampi(page,0,n-1)
	h.sheet_of(Rect2(60,92,1160,520))
	h.draw_rect(Rect2(638,116,4,472),Color(.36,.2,.08,.28))
	for k in 12:
		h.draw_rect(Rect2(616+k*2,116,2,472),Color(.36,.2,.08,.012*k))
		h.draw_rect(Rect2(664-k*2,116,2,472),Color(.36,.2,.08,.012*k))
	if not all:
		m.text("빈 책장",60,360,24,Color("7c6440"),1160)
	var last = [-1,-1]
	for i in mini(ROWS*2,all.size()-at*ROWS*2):
		var e = all[at*ROWS*2+i]
		var x = 96+int(i/ROWS)*576
		var y = 150+(i%ROWS)*66
		if i%ROWS==0 or int(e.d)!=last[0]:
			h.write("%d일"%int(e.d),x,y,19,Color("9a7547"),50,HORIZONTAL_ALIGNMENT_RIGHT)
		last = [int(e.d),int(e.c)]
		h.write(e.t,x+62,y,h.fit(e.t,440,20),TONE.get(e.k,TONE.road))
		if e.x:
			h.write(e.x,x+62,y+26,h.fit(e.x,440,19),Color("5c4a30"))
	m.button(Rect2(410,628,120,62),"이전","annal_page",at-1,false,at>0)
	h.outlined("%d / %d"%[at+1,n],530,666,21,m.TEXT,220)
	m.button(Rect2(750,628,120,62),"다음","annal_page",at+1,false,at+1<n)
