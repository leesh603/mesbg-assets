extends RefCounted

const GO = Rect2(1038,623,218,75)
const AIM = Rect2(782,623,242,75)
const UNDO = Rect2(654,623,114,75)
const MENU = Rect2(23,22,78,62)
const AUTO = Rect2(1140,22,116,62)
const SPEED = Rect2(1046,22,84,62)
const CONTINUE = Rect2(393,409,236,70)
const LEAVE = Rect2(651,409,236,70)
const GOLD = Color("ffda91")
const BRASS = Color("b79563")
const WHITE = Color("fff1d9")
const MINT = Color("8ae5dd")
const RED = Color("ff8263")
const DARK = Color("0c111aee")
const SHEETS = ["maw","tail","claw"]
var vault
var parts = {}

func texture(part):
	var i = mini(2,part)
	if not parts.has(i):parts[i]=load("res://wyrm/"+SHEETS[i]+".png")
	return parts[i]

func back(h):
	if not vault:vault=load("res://wyrm/vault.png")
	var bounds=Rect2(h.L,h.T,h.R-h.L,h.B-h.T)
	h.draw_texture_rect(vault,bounds,false,Color(.78,.78,.81))
	for j in 12:
		h.draw_rect(Rect2(h.L,h.T,bounds.size.x,115-h.T+j*6),Color(.01,.02,.04,.092))
		h.draw_rect(Rect2(h.L,610-j*6,bounds.size.x,h.B-540),Color(.01,.02,.04,.092))

func point(c):
	var row = floori(c/6.0)
	return Vector2(86+c%6*109+(row%2)*44,239+row*96)

func pick(p):
	var best = 64.0
	var result = -1
	for c in 24:
		var dist = (point(c)-Vector2(0,23)).distance_to(p)
		if dist<best:
			result=c
			best=dist
	return result

func tile(h,c,col,fill,weight):
	var poly = PackedVector2Array()
	for v in [Vector2(0,-58),Vector2(52,-31),Vector2(52,29),Vector2(0,58),Vector2(-52,29),Vector2(-52,-31)]:
		poly.append(point(c)+v)
	h.draw_colored_polygon(poly,fill)
	poly.append(poly[0])
	h.draw_polyline(poly,col,weight)

func floor_marks(h,g,r):
	var pulse=.5+.5*sin(g.clock*5.5)
	var pick_unit=r.at(r.chosen) if r.chosen>=0 else null
	for c in r.TILES:
		var d=c in r.danger and not r.broken
		var allowed=pick_unit and r.can_move(pick_unit,c)
		var edge=Color("91acbd69")
		var fill=Color(.05,.14,.17,.23)
		if d:
			edge=Color(1,.37,.21,.6+pulse*.28)
			fill=Color(.77,.115,.04,.38+pulse*.12)
		if allowed and not d:
			edge=MINT
			fill=Color(.1,.69,.63,.28)
		if c==r.chosen:edge=GOLD
		tile(h,c,edge,fill,3 if c==r.chosen or allowed else (2 if d else 1))
		var v=point(c)
		if d and r.time<r.IMPACT:
			for dy in [-6,3]:
				var p=v+Vector2(0,dy+30)
				h.draw_polyline(PackedVector2Array([p+Vector2(-8,-4),p+Vector2(0,1),p+Vector2(8,-4)]),Color("ffab78"),2)
		elif allowed:
			h.gem(v,6,MINT)

func face_box(h,r,t,frame):
	var right = h.R
	var width = right-660
	var y = 105+sin(t*1.3)*7
	var height = 430.0
	var x = 662+sin(t*1.7)*6
	if r.pattern==1:
		x-=65
		width+=65
		if frame==2:
			x-=740*fast_sweep(r)
			width+=740*fast_sweep(r)
			y+=78
	if r.pattern>=2:
		x-=45
		y=74+sin(t*1.3)*5
		height=498.0
		width+=45
	if r.time>=0:
		var recoil=sin(PI*clampf((r.time-r.CONTACT)/.45,0,1))
		x+=46*recoil
		if r.broken:y+=36*recoil
		elif r.pattern==0:x-=55*fast_sweep(r)
		elif r.pattern==2:x-=232*fast_sweep(r)
		var exit=smoothstep(2.02,r.STOP,r.time)
		x+=width*exit
	elif not r.paused:
		x+=width*(1-smoothstep(0,.46,r.wait))
	return Rect2(x,y,width+112,height)

func fast_sweep(r):
	return sin(PI*clampf((r.time-1.27)/.67,0,1))

func cel(r):
	if r.pattern==3 or r.broken:return 3
	if r.time<.92:return 0
	return 1 if r.time<1.37 or r.time>2 else 2

func piece(h,r,t):
	var f=cel(r)
	var tex=texture(r.pattern)
	var src=Rect2(768*(f%2),512*floori(f/2.0),768,512)
	if r.pattern==1 and f==2:src.size.x=816
	if r.pattern==1 and f==3:
		src.position.x+=52
		src.size.x-=52
	var dest=face_box(h,r,t,f)
	var flash=1-smoothstep(r.CONTACT,r.CONTACT+.16,r.time) if r.time>=r.CONTACT else 0.0
	h.draw_texture_rect_region(tex,dest,src,Color(1+flash,1+flash,1+flash))
	var focus = dest.position+dest.size*[Vector2(.29,.54),Vector2(.38,.54),Vector2(.73,.5),Vector2(.728,.58)][r.pattern]
	if r.time<0 and (r.aim or r.pattern==3):
		var k=19+4*sin(t*4)
		for j in 4:
			var a=PI*j*.5+t*.4
			h.draw_arc(focus,k,a,a+.88,9,Color("34140c"),6)
			h.draw_arc(focus,k,a,a+.88,9,GOLD,3)
		h.gem(focus,5,WHITE)
	return focus

func crew(h,g,r,t):
	var men=r.party.filter(func(u):return u.raid_pos>=0 and (u.hp>0 or r.losses.has(u.serial)))
	men.sort_custom(func(a,b):return a.raid_pos<b.raid_pos)
	for u in men:
		var c=u.raid_pos
		var pos=point(c)+Vector2(0,6)
		var travel=(g.clock-r.feet_at.get(u.serial,-1))/.29
		var frame=0
		var shade=Color.WHITE
		var wind=r.time-.03*(u.serial%5)
		var fighting=wind>=0 and wind<(.64 if u.bow else 1.15) and r.power(u,c)>0
		if not u.hp:frame=9
		elif u.serial in r.losses and r.time<2.08:frame=3
		elif fighting:
			if u.bow:
				frame=g.attack_frame(u.art,wind,true)
			else:
				# Close on separate lanes, strike together and return before the counter.
				var rush=smoothstep(.03,.45,wind)*(1-smoothstep(.77,1.15,wind))
				var landing=Vector2(713+(u.serial%3)*31,332+((c/6.0)-1.5)*56)
				if r.pattern==3:landing.x+=132
				pos=pos.lerp(landing,rush)
				if wind<.31 or wind>.91:
					frame=7 if wind<.16 or wind>.99 else 1
				else:frame=g.attack_frame(u.art,wind-.31,false)
		elif travel<1:
			pos=point(r.start_pos[u.serial]).lerp(pos,smoothstep(0,1,travel))
			frame=1 if travel<.5 else 7
		if u.serial in r.losses:shade=Color(1,.55,.47)
		if not r.power(u,c) and r.time<0:shade=Color("9baabb")
		h.draw_set_transform(pos,0,Vector2(1,.22))
		h.draw_circle(Vector2.ZERO,37,Color(.02,.03,.05,.72))
		h.draw_set_transform(Vector2.ZERO)
		var size = minf(1.19,minf(99.0/g.HEIGHTS[u.art],114.0/g.companies.width(u.art)))
		g.coat=u.get("coat","")
		var spear=g.JAVELIN.pose_index(frame,wind if fighting else -1.0) if u.get("javelin",false) else -1
		g.pose(u.art,frame,pos,1,shade,size,0,t*2+u.serial,h,fighting and u.bow,spear,u.serial if frame==0 else -1,false,int(u.get("livery",0)))
		g.coat=""
		if u.hp>0:
			var color=RED if c in r.danger and not r.broken else MINT
			h.bar(Rect2(pos.x-26,pos.y+3,52,6),u.hp,u.w,color)
			if r.power(u,c)>0 and r.time<0:h.gem(pos+Vector2(33,6),5,GOLD)
		if r.losses.has(u.serial):
			h.outlined("−%d"%r.losses[u.serial],pos.x-32,pos.y-91-(r.time-r.IMPACT)*30,26,RED,64)

# A narrow jet at the jaws fans out over the warned rows. Sample both
# edges at the same x so the curling tongues never cross themselves.
func breath(h,jaw,end,t,heat):
	if jaw.x-end.x<2 or heat<.05:return
	var colors=[Color("ee300d"),Color("fe420d"),Color("ff8914"),Color("ffe66b"),Color("fff9c9")]
	for band in 5:
		var strip=PackedVector2Array()
		for side in [1,-1]:
			for j in 45:
				var k=float(j if side==1 else 44-j)/44
				var at=jaw.lerp(end,k)
				var ripple=sin(k*36-t*39)+.55*sin(k*104-t*47)
				var flicker=absf(sin(k*67+side*4-t*19))
				var radius=(15+38*k+flicker*14*k)*[1.44,1.,.77,.47,.21][band]
				at.y+=ripple*(2+6*k)+side*radius*heat
				strip.append(at)
		h.draw_colored_polygon(strip,Color(colors[band],heat*(.24 if band==0 else .89)))

func effects(h,g,r,target):
	var t=r.time
	var progress=clampf((t-.25)/.47,0,1)
	if t>.25 and t<r.CONTACT:
		for u in r.front():
			if not r.power(u,u.raid_pos):continue
			var src=point(u.raid_pos)+Vector2(26,-50)
			var dst=target+Vector2(0,8*(u.serial%5-2))
			if u.bow:
				var tip=src.lerp(dst,progress)
				h.draw_line(tip,tip-src.direction_to(dst)*44,GOLD,3)
				h.gem(tip,5,WHITE)
			else:
				var a=(u.serial%4-1.5)*.65
				h.draw_arc(dst,25+40*progress,a-1.3,a+1.3,16,Color(1,.88,.56,progress),5)
	if t>=r.CONTACT and t<1.55:
		h.outlined("−%d"%r.damage,820,290-(t-r.CONTACT)*53,48,WHITE,195)
		for j in 22:
			var v=Vector2.RIGHT.rotated(j*2.4)
			var pos=target+v*(40+j*6)*(t-r.CONTACT)*2
			h.draw_line(pos,pos+v*11,Color(GOLD,1-(t-r.CONTACT)),4)
	if t<1.38 or t>2.18 or r.pattern==3 or r.broken or not r.state.life:return
	var heat=clampf((t-1.38)/.24,0,1)*(1-smoothstep(1.84,2.18,t))
	var box=face_box(h,r,g.clock,2)
	var jaw=box.position+box.size*Vector2(.233,.57)
	for c in r.danger:
		var dest=point(c)
		if r.pattern==0 and c%6==0:
			var end=jaw.lerp(dest-Vector2(90,18),clampf((t-1.38)/.28,0,1))
			breath(h,jaw,end,t,heat)
		if t<r.IMPACT-.05:continue
		if r.pattern==2:
			for i in 3:
				var a=dest+Vector2(15*i,-65)
				h.draw_line(a,a+Vector2(-52,74),Color(1,.9,.58,heat),7)
		for j in 10:
			var v=Vector2(sin(c+j*4.7)*54,-fposmod(t*(142+10*j)+j*22,112))
			var size=(11-j)*heat
			h.draw_rect(Rect2(dest+v,Vector2(size,size*1.7)),Color(GOLD if j%2 else RED,heat))

func button(h,box,label,active=false):
	h.knob(box,GOLD if active else BRASS,Color("8e411c") if active else DARK)
	h.write(label,box.position.x,box.get_center().y+8,22,GOLD if active else WHITE,box.size.x)

func hud(h,g,r):
	var s=r.state
	var setup=g.run.screen=="deploy"
	var f=r.force()
	var count=r.front().filter(func(u):return u.raid_pos in r.danger).size()
	h.plate(Rect2(116,16,915,91),BRASS,DARK)
	h.royal("SMAUG",136,55,27,GOLD,178)
	h.write("%d / %d 라운드"%[g.cycle,r.MAX_ROUNDS],136,88,19,WHITE,178)
	h.draw_rect(Rect2(335,33,670,21),Color("31131a"))
	h.draw_rect(Rect2(335,33,670.0*s.life/s.maximum,21),Color("b33427"))
	h.draw_rect(Rect2(335,33,670.0*s.life/s.maximum,4),Color("f28354"))
	h.outlined("%d  /  %d"%[s.life,s.maximum],335,52,18,WHITE,670)
	for i in 3:
		var x=338+223*i
		h.gem(Vector2(x+9,80),7,GOLD if i==r.pattern else BRASS,s.armor[i]>0)
		h.write(r.PART[i],x+26,87,20,GOLD if i==r.pattern else WHITE)
		h.write("%d/%d"%[s.armor[i],s.cap[i]] if s.armor[i] else "파괴",x+127,87,19,WHITE if s.armor[i] else MINT,78)
	button(h,MENU,"뒤로" if setup else "정지")
	button(h,SPEED,"×%d"%g.speed)
	button(h,AUTO,"자동",g.auto)
	var warning=r.MOVE[r.pattern]
	if r.broken:warning="부위 파괴  ·  반격 차단"
	elif r.pattern==3:warning+="  ·  피해 2배"
	else:warning+="  ·  위험 %d명  ·  피해 %d"%[count,r.incoming()]
	h.outlined(warning,40,151,26,MINT if r.broken or r.pattern==3 else RED)
	var reserves=r.party.filter(func(u):return u.hp>0 and u.raid_pos<0).size()
	if reserves:h.outlined("예비 %d명"%reserves,501,150,20,WHITE)
	if s.life*2<=s.maximum:h.outlined("격노",924,148,23,RED)
	var msg="붉은 칸을 피해 아군을 이동하세요"
	var tip="근접은 오른쪽 3열에서 공격  ·  궁수는 전 칸"
	if r.time>=0:
		msg="집중 공격  −%d"%r.damage
		tip="부위 파괴  ·  다음 라운드 심장 노출" if r.broken else warning
	elif r.chosen>=0:
		var u=r.at(r.chosen)
		msg="%s  ·  이동 %d칸"%[u.name,r.reach(u)]
		tip="청록색 칸을 눌러 이동  ·  금색 표식은 공격 가능"
	elif r.pattern==3:
		msg="검은 화살을 쏠 기회입니다" if r.front().any(func(u):return u.id=="bard") else "비늘 틈으로 심장이 드러났습니다"
		tip="반격 없음  ·  전열로 이동해 본체 공격"
	elif r.cut(f):
		msg="이번 공격으로 %s 파괴 가능"%r.PART[r.pattern]
		tip="반격 취소  ·  다음 라운드 본체 피해 2배"
	if r.hint and g.clock<r.hint_until:tip=r.hint
	if r.time<0 and r.aim and not r.cut(f) and r.chosen<0 and not r.hint:
		msg="붉은 칸을 피하세요  ·  %s 파괴까지 %d"%[r.PART[r.pattern],s.armor[r.pattern]-f]
	h.plate(Rect2(h.L,602,h.R-h.L,h.B-602),BRASS,DARK)
	h.write(msg,35,650,24,GOLD)
	h.write(tip,35,686,19,WHITE)
	button(h,UNDO,"원위치")
	button(h,AIM,"%s 집중  %d"%[r.PART[r.pattern],f] if r.aim else "본체 공격  %d"%r.hit(f),r.aim)
	button(h,GO,"전투 시작" if setup else ("결전 중" if r.time>=0 else "공격 개시"),true)

func draw(h,g,r):
	back(h)
	var t=g.clock
	for j in 48:
		var x=fposmod(j*137+sin(t+j)*32,1500)-82
		var y=605-fposmod(j*77+t*(16+j%14),580)
		h.draw_rect(Rect2(x,y,3,3),Color(GOLD,.4+.23*sin(t+j)))
	floor_marks(h,g,r)
	var target=piece(h,r,t)
	crew(h,g,r,t)
	effects(h,g,r,target)
	if g.outcome:return
	hud(h,g,r)
	if r.paused:
		h.draw_rect(Rect2(h.L,h.T,h.R-h.L,h.B-h.T),Color(0,0,0,.7))
		h.plate(Rect2(285,186,710,331),GOLD,DARK)
		h.royal("에레보르의 재앙",305,247,28,GOLD,670)
		h.write("아군을 누르고 빈칸을 눌러 위험 범위에서 벗어나세요.",305,300,21,WHITE,670)
		h.write("부위에 집중하면 본체 피해가 60%로 줄어듭니다.",305,337,21,WHITE,670)
		h.write("파괴 시 반격 차단  ·  다음 라운드 피해 2배",305,374,21,MINT,670)
		button(h,CONTINUE,"계속",true)
		button(h,LEAVE,"퇴각" if g.run.active else "시련의 장")
