extends RefCounted
# What is told when an expedition is over: up to six pictures made of what happened to this band and no other.
var r

# [picture ids, heading, line, tone]
func scenes(over):
	var s = r.state
	var g = r.g
	var out = []
	var name = func(m):return r.company.called(m).split("(")[0]
	var all = s.army+s.graves
	if s.get("banner",""):
		var vows = s.vows.map(func(v):return r.oaths.VOWS[v][0])
		out.append([["b:%d"%r.oaths.BANNERS.keys().find(s.banner)],"%s의 기치 아래"%r.oaths.BANNERS[s.banner].name,("맹세를 걸고 길을 나서다.  "+", ".join(vows)+"." if vows else "맹세 없이 길을 나서다."),"gold"])
	var brave = all.filter(func(m):return int(m.get("kills",0))>0)
	brave.sort_custom(func(a,b):return int(a.kills)>int(b.kills))
	if brave:
		var m = brave[0]
		var gone = r.among(m,s.graves)
		out.append([["u:"+m.id],name.call(m)+("  ·  "+r.perks.title_name(m) if r.perks.title_name(m) else ""),"적 %d명을 쓰러뜨리다.%s"%[int(m.kills),"  그리고 돌아오지 못하다." if gone else ""],"gold"])
	# comrades: the pair that went furthest together
	var pair = []
	for m in s.army:
		var other = r.fellows.mate(m)
		if other and (not pair or int(m.get("shared",0))>int(pair[0].get("shared",0))):
			pair = [m,other]
	if pair:
		out.append([["u:"+pair[0].id,"u:"+pair[1].id],"%s와 %s"%[name.call(pair[0]),name.call(pair[1])] if false else "%s  ·  %s"%[name.call(pair[0]),name.call(pair[1])],"%d전을 나란히 버티다."%maxi(1,int(pair[0].get("shared",1))),"teal"])
	var sworn = s.annals.filter(func(e):return "복수를 마치다" in e.t)
	if sworn:
		var e = sworn.back()
		out.append([(e.get("f",[]).map(func(id):return "u:"+str(id)) if e.get("f",[]) else ["g:blades"]),e.t,e.x,"red"])
	# whom it cost most to lose, and who took most of them
	var lost = s.graves.duplicate()
	lost.sort_custom(func(a,b):return int(a.get("battles",0))*3+int(a.get("kills",0))>int(b.get("battles",0))*3+int(b.get("kills",0)))
	if lost and not (brave and is_same(lost[0],brave[0])):
		var m = lost[0]
		out.append([["u:"+m.id],name.call(m)+", 쓰러지다","%s%d전 끝에 눕다."%[str(m.by)+"의 손에  " if m.get("by","") else "",int(m.get("battles",0))],"red"])
	var toll = {}
	for m in s.graves:
		if m.get("by",""):
			toll[m.by] = toll.get(m.by,0)+1
	var worst = ""
	for k in toll:
		if worst=="" or toll[k]>toll[worst]:
			worst = k
	if worst and toll[worst]>1:
		var id = ""
		for k in g.roster:
			if g.roster[k].name==worst:
				id = k
				break
		out.append([["u:"+id] if id else ["g:skull"],worst,"아군 %d명을 앗아간 적."%toll[worst],"red"])
	elif not s.graves:
		out.append([["g:crown"],"아무도 잃지 않다","떠난 자가 모두 돌아오다.","gold"])
	var felled = s.annals.filter(func(e):return e.k=="act")
	if felled and out.size()<5:
		var e = felled.back()
		out.append([(e.get("f",[]).map(func(id):return "u:"+str(id)) if e.get("f",[]) else ["m:boss"]),e.t.split("   ")[-1],"%s의 끝."%e.t.split("   ")[0],"gold"])
	out = out.slice(0,5)
	var t = s.tally
	if over:
		out.append([["g:skull"],"길은 여기서 끊기다","%d전에서 멈추다.  %d명이 남다."%[int(s.cleared),s.army.size()],"red"])
	else:
		out.append([["g:crown"],"길의 끝에 서다","%d전을 싸워 %d명이 돌아오다."%[int(t.fights),s.army.size()],"gold"])
	return out

func draw(m,over):
	var h = m.h
	var list = scenes(over)
	r.chronicle.book.r = r
	if over: # few are left standing
		m.road.vistas.band([[120,0],[226,12],[330,4]],1.42)
	else:
		m.road.vistas.band([[790,0],[690,10],[590,2],[490,12],[390,0],[290,12],[190,2],[96,10]],1.42,-300*(1-smoothstep(0,2.2,r.g.clock-h.wiped)))
	h.outlined("원정의 기억",240,h.T+58,44,h.RED if over else m.GOLD,800)
	h.herald.divider(h,Vector2(640,h.T+76),220)
	var top = 92
	var rows = ceili(list.size()/2.0)
	var tall = 132
	for i in list.size():
		var e = list[i]
		var late = smoothstep(.25+i*.35,.7+i*.35,r.g.clock-h.wiped)
		if late<=0:
			continue
		var tone = {"gold":m.GOLD,"teal":m.TEAL,"red":h.RED}[e[3]]
		var box = Rect2(36+i%2*608+(1-late)*(-40 if i%2==0 else 40),top+int(i/2)*(tall+10),600,tall)
		h.plate(box,m.LINE,Color("0f1417f2"))
		h.draw_rect(Rect2(box.position+Vector2(4,6),Vector2(5,tall-12)),tone)
		var x = box.position.x+18
		for p in e[0].slice(0,2):
			r.chronicle.book.picture(m,p,Rect2(x,box.position.y+14,108,108))
			x += 114
		x += 12
		var wide = box.end.x-x-14
		m.text(e[1],x,box.position.y+50,h.fit(e[1],wide,25),tone)
		m.fold(e[2],x,box.position.y+82,wide,20,m.TEXT)
	m.button(Rect2(930,612,310,76),"계속","recalled",null,true)
