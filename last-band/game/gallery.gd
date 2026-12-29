extends RefCounted
# The frame of the gallery: the stage itself (the fighter and his motions) is drawn by the battle node, everything to
# press or to read by the interface, dressed like the people of whoever stands there.
const PROFILE = Rect2(905,32,153,64)

static func draw(h):
	var g = h.g
	var art = g.showcase_index
	var id = g.SHOWCASE[art]
	var u = g.roster[id]
	if g.directory:
		directory(h)
		return
	h.band(Rect2(h.L,h.T,h.R-h.L,112-h.T),"under")
	h.band(Rect2(h.L,538,h.R-h.L,h.B-538),"over")
	var picking = g.picking_commander
	if g.can_deploy() and art in g.COMMANDERS:
		press(h,g.DEPLOY,"출전 중" if art==g.commander else "지휘관으로 출전",true)
	elif not picking:
		press(h,g.BACK_GROUP,"<")
		press(h,g.GROUP_TITLE,g.companies.FACTIONS[g.group])
		press(h,g.NEXT_GROUP,">")
		press(h,PROFILE,"프로필")
	press(h,g.CLOSE,"닫기")
	h.outlined(u.name,376,54,h.fit(u.name,512,30),h.GOLD if u.hero else h.PALE,520)
	var row = [["sword",u.f],["fist",u.s],["shield",u.d],["blades",u.a],["foot",clampi(roundi(u.move/45.0),5,9)]]
	if u.hero:
		row += [["flame",u.m],["will",u.will],["fate",u.t]]
	var wide = row.reduce(func(sum,e):return sum+29+h.span(str(int(e[1])),22)+14,0.0)-14
	var x = 636-wide/2
	for e in row:
		h.glyph(e[0],Vector2(x-4,64))
		h.write(int(e[1]),x+27,87,22,h.PALE)
		x += 29+h.span(str(int(e[1])),22)+14
	var facts = ["%d pt"%u.points,"상처 %d"%u.w,"용기 %d"%u.courage,"베이스 %d mm"%u.mm]
	if not g.compare:
		for i in facts.size():
			h.outlined(facts[i],1000,144+i*27,20,h.GOLD if i==0 else h.PALE,223,HORIZONTAL_ALIGNMENT_RIGHT)
	if not picking and id in g.run.RIDES:
		for i in g.run.RIDES.size():
			press(h,g.ride_box(i),g.run.RIDE_NAMES[i],id==g.run.RIDES[i])
	if g.stage_state=="":
		h.outlined("불러오는 중",0,318,24,h.PALE,1280)
		return
	press(h,g.PAIR,"단독 보기" if g.compare else "나란히 보기",g.compare)
	press(h,g.SPECIAL,"전체 재생" if g.special_only else "특수 동작",g.special_only)
	for i in 3:
		var w = g.TOOLS.size.x/3.0
		press(h,Rect2(g.TOOLS.position.x+i*w,460,w-6,64),["이전","재생" if g.pose_idx>=0 else "정지","다음"][i])
	h.outlined(g.stage_state,0,508,22,h.GOLD,1280)
	if picking:
		for k in g.COMMANDERS.size():
			var j = g.COMMANDERS[k]
			var c = g.LEADERS.position.x+(k+0.5)*g.LEADER_SLOT
			h.plate(Rect2(c-138,554,276,142),h.GOLD if j==art else h.EDGE,Color("382e24") if j==art else h.FILL)
			g.pose(j,0,Vector2(c,655),1,Color.WHITE,1,0,0,h)
			h.write(g.roster[g.SHOWCASE[j]].name,c-138,685,20,h.GOLD if j==art else h.PALE,276)
		return
	var slots = g.gallery_slots()
	var pages = ceili(g.companies.groups[g.group].size()/float(g.PER_PAGE))
	if pages>1:
		press(h,g.PREVIOUS,"<")
		press(h,g.NEXT,">")
	h.write("%d / %d"%[g.section+1,pages],0,713,19,h.GOLD,1280)
	for i in slots.size():
		var j = slots[i]
		var v = g.roster[g.SHOWCASE[j]]
		var box = g.slot_box(i)
		var c = box.get_center().x
		if j==art:
			h.plate(Rect2(c-39,560,78,126),h.GOLD,Color("4a3417"))
		g.pose(j,0,Vector2(c,655),1,Color.WHITE,minf(1.0,minf(66.0/g.HEIGHTS[j],74.0/g.companies.width(j))),0,0,h)
		h.draw_rect(Rect2(c-23,670,46,4),h.RED if v.side=="evil" else h.BLUE)

static func press(h,box,name,lit=false):
	var b = h.knob(box,h.GOLD if lit else h.EDGE,Color("5a4120") if lit else h.FILL)
	if name in ["<",">"]:
		h.glyph("left" if name=="<" else "right",b.get_center()-Vector2(21,21),Color.WHITE,3)
	else:
		h.royal(name,b.position.x,b.get_center().y+8,21,h.GOLD if lit else h.PALE,b.size.x)

static func directory(h):
	var g = h.g
	h.hall()
	h.band(Rect2(h.L,h.T,h.R-h.L,102-h.T),"under")
	h.royal("도트 도감",58,68,31,h.GOLD)
	h.write("%d명"%g.SHOWCASE.size(),58+h.royal_span("도트 도감",31)+22,66,20,h.DIM)
	press(h,g.CLOSE,"닫기")
	for i in g.companies.factions.size():
		var name = g.companies.factions[i]
		var box = g.group_rect(i)
		var evil = name!="original" and g.roster[g.SHOWCASE[g.companies.groups[name][0]]].side=="evil"
		var b = h.knob(box,h.GOLD if name==g.group else h.EDGE,Color("5a4120") if name==g.group else h.FILL)
		h.write(g.companies.FACTIONS[name],b.position.x,b.position.y+33,h.fit(g.companies.FACTIONS[name],b.size.x-16,21),h.PALE,b.size.x)
		h.write("%d명"%g.companies.groups[name].size(),b.position.x,b.position.y+59,19,h.GOLD if name=="original" else (h.RED if evil else h.BLUE),b.size.x)
