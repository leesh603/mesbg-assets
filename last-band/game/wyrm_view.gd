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
const DIRECTIONS=[Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2.DOWN,Vector2.UP]
const COVER=Color("55fff4")
const WING_BEAT=[0,0,1,2,2,1]
var vault
var parts={}
var offset=Vector2.ZERO
var focus=Vector2.ZERO
var jaw=Vector2.ZERO

func texture(key):
	if not parts.has(key):parts[key]=load("res://wyrm/"+key+".png")
	return parts[key]

# Move the camera while the old attack withdraws. The board is stationary
# when accepting orders, including on the very first touch of a new round.
func anchor(side):
	return [Vector2(-141,10),Vector2(0,50),Vector2(141,10),Vector2(0,-45),Vector2(0,50)][side]

func point(c):
	var row=floori(c/6.0)
	return Vector2(352+c%6*106+row%2*46,235+row*85)+offset

func pick(p):
	var best=60.0
	var result=-1
	for c in 24:
		var dist=(point(c)-Vector2(0,20)).distance_to(p)
		if dist<best:
			result=c
			best=dist
	return result

func tile(h,c,col,fill,weight):
	var poly=PackedVector2Array()
	for v in [Vector2(0,-51),Vector2(51,-27),Vector2(51,26),Vector2(0,51),Vector2(-51,26),Vector2(-51,-27)]:
		poly.append(point(c)+v)
	h.draw_colored_polygon(poly,fill)
	poly.append(poly[0])
	h.draw_polyline(poly,col,weight)

func floor_marks(h,r,t):
	var pulse=.5+.5*sin(t*5.5)
	var picked=r.at(r.chosen) if r.chosen>=0 else null
	for c in r.TILES:
		var d=c in r.danger and not r.broken and r.state.life>0
		var shelter=r.pattern==r.INFERNO and not d
		var allowed=picked and r.can_move(picked,c)
		var edge=Color("91acbd85")
		var fill=Color(.04,.1,.14,.36)
		if d:
			edge=Color(1,.34,.15,.64+pulse*.3)
			fill=Color(.75,.10,.04,.36+pulse*.13)
		if shelter or (allowed and not d):
			edge=COVER
			fill=Color(.03,.57,.58,.45 if shelter else .29)
		if c==r.chosen:edge=GOLD
		tile(h,c,edge,fill,3 if c==r.chosen or allowed or shelter else (2 if d else 1))
		var p=point(c)
		if d and r.time<r.impact():
			var flow=-DIRECTIONS[r.bearing]
			for n in 2:
				var v=p+Vector2(0,27)+flow*(n*7-2)
				h.draw_polyline(PackedVector2Array([v-flow*4+flow.orthogonal()*7,v,v-flow*4-flow.orthogonal()*7]),Color("ffb48a"),2)
		elif shelter:
			var v=p+Vector2(0,26)
			h.draw_polyline(PackedVector2Array([v+Vector2(-8,-8),v+Vector2(8,-8),v+Vector2(7,2),v+Vector2(0,9),v+Vector2(-7,2),v+Vector2(-8,-8)]),COVER,2)
		if allowed:h.gem(p,7,GOLD if d else MINT)

func beat(time,start,end):
	return sin(PI*clampf((time-start)/(end-start),0,1))

# Draw each hand-authored cel with its own crop, anchored at the same
# point on the skull. Only left/right approaches need mirroring.
func sprite(h,key,box,src,mirror,light):
	if mirror:
		h.draw_set_transform(Vector2(1280,0),0,Vector2(-1,1))
	h.draw_texture_rect_region(texture(key),box,src,Color(1+light,1+light*.82,1+light*.52))
	if mirror:h.draw_set_transform(Vector2.ZERO)

func flank(h,r,t,travel,flash):
	var key=["maw","tail","claw","claw"][r.pattern]
	var swing=beat(r.time,1.23,2.08) if not r.broken else 0.0
	var frame=0
	if r.pattern==r.HEART or r.broken:frame=3
	elif r.time>.94:frame=2 if r.time>1.35 and r.time<1.98 else 1
	var src=Rect2(768*(frame%2),512*floori(frame/2.0),768,512)
	var w=maxf(548,h.R-730)
	var box=Rect2(808+sin(t*1.4)*7,156+sin(t*2.3)*6,w,360)
	if key=="tail":
		box.position+=Vector2(-20,0)
		if frame==2:
			src.size.x=816
			box.position+=Vector2(-374*swing,12)
			box.size.x=1090
		if frame==3:
			src.position.x+=52
			src.size.x-=52
	elif key=="claw":
		box.position+=Vector2(-46-220*swing,-36)
		box.size+=Vector2(52,74)
	else:box.position.x-=swing*51
	box.position.x+=travel*(w+80)
	var mirror=r.bearing==r.WEST
	sprite(h,key,box,src,mirror,flash)
	focus=box.position+box.size*[Vector2(.29,.53),Vector2(.24,.35),Vector2(.71,.52),Vector2(.72,.58)][r.pattern]
	jaw=box.position+box.size*Vector2(.23,.55)
	if mirror:
		focus.x=1280-focus.x
		jaw.x=1280-jaw.x

func vertical(h,r,t,travel,flash):
	var above=r.bearing==r.NORTH
	var open=r.time>1.07 and r.time<2.11 and not r.broken
	var lunge=beat(r.time,1.22,2.2) if not r.broken else 0.0
	var source=Rect2(768*int(open),0 if above else 451,768,446 if above else 573)
	var x=640+sin(t*1.3)*9
	if above:
		var y=126+sin(t*2)*4-travel*265+33*lunge
		sprite(h,"axis",Rect2(x-205,y-116,410,232),source,false,flash)
		focus=Vector2(x,y+19)
		jaw=Vector2(x,y+34)
	else:
		var y=455+sin(t*2)*4+travel*265-108*lunge
		sprite(h,"axis",Rect2(x-206,y,412,306),source,false,flash)
		focus=Vector2(x,y+65)
		jaw=Vector2(x,y+12)

func airborne(h,r,t,flash):
	var time=r.time
	var lift=smoothstep(0,1.24,r.age)
	var dive=smoothstep(1.05,1.83,time)
	var flypast=smoothstep(2.29,3.15,time)
	var center=Vector2(640+48*sin(1.7*t),198+6*sin(3.4*t))
	var launch=Vector2(640,380)+DIRECTIONS[r.launch_from]*515
	center=launch.lerp(center,lift)-Vector2(0,137*beat(lift,0,1))
	center+=Vector2(0,31*dive+830*flypast)
	var frame=WING_BEAT[int(t*8)%WING_BEAT.size()]
	if time>1.24 and time<2.55:frame=3
	var src=[Rect2(0,0,751,443),Rect2(756,0,780,443),Rect2(0,512,742,512),Rect2(750,502,786,418)][frame]
	var width=[.87,1.0,.85,1.02][frame]*(535+225*(1-lift)+240*dive+870*flypast)
	var size=Vector2(width,width*src.size.y/src.size.x)
	# Stabilize the snout instead of anchoring the dragon to its wing tips.
	var pin=[Vector2(.51,.826),Vector2(.505,.826),Vector2(.516,.65),Vector2(.506,.82)][frame]
	var shadow=Vector2(center.x,380+570*flypast)
	h.draw_set_transform(shadow,0,Vector2(1,.23))
	for j in 4:h.draw_circle(Vector2.ZERO,width*(.24+.06*j),Color(.015,.01,.02,.13))
	h.draw_set_transform(Vector2.ZERO)
	sprite(h,"soar",Rect2(center-size*pin,size),src,false,flash)
	focus=center-Vector2(0,21)
	jaw=center+Vector2(0,8)

func piece(h,r,t):
	var recoil=beat(r.time,r.CONTACT,r.CONTACT+.44)
	var travel=1-smoothstep(0,.51,r.age)+.08*recoil
	var flash=.82*beat(r.time,r.CONTACT,r.CONTACT+.21) if r.damage else 0.
	if r.state.life==0:travel+=smoothstep(1.03,2.23,r.time)
	elif not r.broken:travel+=smoothstep(2.03,r.STOP,r.time)
	else:travel+=smoothstep(1.75,r.STOP,r.time)
	match r.bearing:
		r.NORTH,r.SOUTH:vertical(h,r,t,travel,flash)
		r.SKY:airborne(h,r,t,flash)
		_:flank(h,r,t,travel,flash)
	if r.time<0 and (r.aim or r.pattern==r.HEART):
		var k=18+3*sin(t*4)
		for j in 4:
			var a=PI*j*.5+t*.4
			h.draw_arc(focus,k,a,a+.88,9,Color("34140c"),5)
			h.draw_arc(focus,k,a,a+.88,9,GOLD,2)
		h.gem(focus,4,WHITE)

func crew(h,g,r,t,covered=false):
	var men=r.party.filter(func(u):return u.raid_pos>=0 and (u.hp>0 or r.losses.has(u.serial)))
	men.sort_custom(func(a,b):return a.raid_pos<b.raid_pos)
	for u in men:
		var c=u.raid_pos
		var protected=r.pattern==r.INFERNO and r.time>1.32 and c not in r.danger
		if covered!=protected:continue
		var pos=point(c)+Vector2(0,6)
		var travel=(r.clock-r.feet_at.get(u.serial,-1))*g.speed/.22
		var face=1 if (1280 if r.bearing==r.EAST else 0 if r.bearing==r.WEST else 640)>=pos.x else -1
		var frame=0
		var shade=Color.WHITE
		var wind=r.time-.03*(u.serial%5)
		var fighting=travel>=1 and wind>=0 and wind<(.64 if u.bow else 1.15) and r.power(u,c)>0
		if not u.hp:frame=9
		elif u.serial in r.losses and r.time<r.impact()+.53:frame=3
		elif fighting:
			if u.bow:
				frame=g.attack_frame(u.art,wind,true)
			else:
				# Close on separate lanes, strike together and return before the counter.
				var rush=smoothstep(.03,.45,wind)*(1-smoothstep(.77,1.15,wind))
				var landing=focus+Vector2(-face*(76+u.serial%3*33),45+((c/6.0)-1.5)*54)
				if r.bearing in [r.NORTH,r.SOUTH,r.SKY]:
					landing=focus+Vector2((c%6-2.5)*67,(-41 if r.bearing==r.SOUTH else 116)+u.serial%3*18)
				landing.y=clampf(landing.y,191,553)
				pos=pos.lerp(landing,rush)
				if wind<.31 or wind>.91:
					frame=7 if wind<.16 or wind>.99 else 1
				else:frame=g.attack_frame(u.art,wind-.31,false)
		elif travel<1:
			face=1 if pos.x>=point(r.start_pos[u.serial]).x else -1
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
		g.pose(u.art,frame,pos,face,shade,size,0,t*2+u.serial,h,fighting and u.bow,spear,u.serial if frame==0 else -1,false,int(u.get("livery",0)))
		g.coat=""
		if u.hp>0:
			var color=RED if c in r.danger and not r.broken else MINT
			h.bar(Rect2(pos.x-26,pos.y+3,52,6),u.hp,u.w,color)
			if r.power(u,c)>0 and r.time<0:h.gem(pos+Vector2(33,6),5,GOLD)
		if r.losses.has(u.serial):
			h.outlined("−%d"%r.losses[u.serial],pos.x-32,pos.y-91-(r.time-r.impact())*30,26,RED,64)

func button(h,box,label,active=false):
	h.knob(box,GOLD if active else BRASS,Color("8e411c") if active else DARK)
	h.write(label,box.position.x,box.get_center().y+8,22,GOLD if active else WHITE,box.size.x)

func hud(h,g,r):
	var s=r.state
	var setup=g.run.screen=="deploy"
	var f=r.force()
	var count=r.front().filter(func(u):return u.raid_pos in r.danger).size()
	# Free the sky and the central entry from the top health ribbon.
	if r.bearing==r.SKY or r.bearing==r.NORTH:
		h.plate(Rect2(116,12,217,78),BRASS,DARK)
		h.royal("SMAUG",127,44,23,GOLD,111)
		h.write("%d / %d"%[g.cycle,r.MAX_ROUNDS],244,43,19,WHITE,80)
		h.draw_rect(Rect2(131,55,187,21),Color("31131a"))
		h.draw_rect(Rect2(131,55,187.*s.life/s.maximum,21),Color("bc3224"))
		h.outlined("%d  /  %d"%[s.life,s.maximum],131,73,17,WHITE,187)
		if r.bearing==r.NORTH:
			h.plate(Rect2(961,102,294,57),BRASS,DARK)
			h.write("화염낭   %s"%("%d / %d"%[s.armor[0],s.cap[0]] if s.armor[0] else "파괴"),961,139,22,GOLD,294)
	else:
		h.plate(Rect2(116,9,915,81),BRASS,DARK)
		h.royal("SMAUG",136,46,27,GOLD,178)
		h.write("%d / %d 라운드"%[g.cycle,r.MAX_ROUNDS],136,76,19,WHITE,178)
		h.draw_rect(Rect2(335,23,670,21),Color("31131a"))
		h.draw_rect(Rect2(335,23,670.0*s.life/s.maximum,21),Color("b33427"))
		h.draw_rect(Rect2(335,23,670.0*s.life/s.maximum,4),Color("f28354"))
		h.outlined("%d  /  %d"%[s.life,s.maximum],335,42,18,WHITE,670)
		for i in 3:
			var x=338+223*i
			h.gem(Vector2(x+9,66),7,GOLD if i==r.pattern else BRASS,s.armor[i]>0)
			h.write(r.PART[i],x+26,73,20,GOLD if i==r.pattern else WHITE)
			h.write("%d/%d"%[s.armor[i],s.cap[i]] if s.armor[i] else "파괴",x+127,73,19,WHITE if s.armor[i] else MINT,78)
	button(h,MENU,"뒤로" if setup else "정지")
	button(h,SPEED,"×%d"%g.speed)
	button(h,AUTO,"자동",g.auto)
	var danger_count=r.front().filter(func(u):return u.raid_pos in r.danger).size()
	if r.time>=0:danger_count=r.threats.size()
	var alert="%s  ·  %s"%[r.BEARINGS[r.bearing],r.MOVE[r.pattern]]
	var safe=r.broken or r.pattern==r.HEART
	var info="위험 %d명   ·   피해 %d"%[danger_count,r.incoming()]
	if r.pattern==r.HEART:info="반격 없음   ·   본체 피해 2배"
	if r.broken:info="부위 파괴   ·   반격 차단"
	if not s.life:info="스마우그 격파"
	var tag_color=MINT if safe else RED
	var left=953 if r.bearing==r.EAST else 12
	h.plate(Rect2(left,103,305,83),BRASS if safe else Color("a55238"),DARK)
	h.write(alert,left,137,24,tag_color,305)
	h.write(info,left,169,19,WHITE,305)
	if s.enraged:h.outlined("격노",left,210,19,RED,58)
	if s.get("rally",0)>0:h.outlined("완전 회피  +%d"%s.rally,left+59,210,18,MINT,151)
	var reserves=r.party.filter(func(u):return u.hp>0 and u.raid_pos<0).size()
	if reserves:h.outlined("예비 %d명"%reserves,left+210,210,18,WHITE,96)
	var msg="붉은 칸을 피해 아군을 이동하세요"
	var tip=["오른쪽 3열","위쪽 2줄","왼쪽 3열","아래쪽 2줄",""][r.bearing]
	tip="근접은 %s에서 공격  ·  궁수는 전 칸"%tip
	if r.time>=0:
		msg="아군 공격   −%d"%r.damage if r.damage else "전열 재정비"
		tip="다음 라운드 심장 노출" if r.broken else info
		if r.pattern==r.INFERNO and r.time>1.:msg="초토화 브레스"
	elif r.chosen>=0:
		var u=r.at(r.chosen)
		msg="%s  ·  이동 %d칸"%[u.name,r.reach(u)]
		tip="청록색 방패로 이동  ·  금색 점은 이동 가능" if r.pattern==r.INFERNO else "청록색 칸으로 이동  ·  체력 옆 금색 표식은 공격 가능"
	elif r.pattern==r.HEART:
		msg="검은 화살을 쏠 기회입니다" if r.front().any(func(u):return u.id=="bard") else "비늘 틈으로 심장이 드러났습니다"
		tip="전원 공격 가능   ·   본체 피해 2배"
	elif r.pattern==r.INFERNO:
		msg="청록색 방패 칸으로 대피하세요"
		tip="이동 +1칸  ·  궁수와 비행 유닛만 공격 가능"
	elif r.cut(f):
		msg="이번 공격으로 %s 파괴 가능"%r.PART[r.pattern]
		tip="반격 취소  ·  다음 라운드 본체 피해 2배"
	elif r.aim:msg="붉은 칸을 피하세요  ·  %s 파괴까지 %d"%[r.PART[r.pattern],s.armor[r.pattern]-f]
	if r.time<0 and r.chosen<0 and r.next_bearing()==r.SKY and not r.cut(f):tip="다음 공격은 초토화 브레스  ·  대피할 준비를 하세요"
	if r.hint and r.clock<r.hint_until:tip=r.hint
	h.plate(Rect2(h.L,602,h.R-h.L,h.B-602),BRASS,DARK)
	h.write(msg,35,650,h.fit(msg,602,24),GOLD)
	h.write(tip,35,686,h.fit(tip,602,19),WHITE)
	button(h,UNDO,"원위치")
	button(h,AIM,"%s 집중  %d"%[r.PART[r.pattern],f] if r.aim else "본체 공격  %d"%r.hit(f),r.aim)
	button(h,GO,"전투 시작" if setup else ("결전 중" if r.time>=0 else ("대피 확정" if r.pattern==r.INFERNO else "공격 개시")),true)

# Sweep a jet from the actual jaw along the warned rank or file. The
# parts on both edges share the same wave, so no thin strip can fold.
func jet(h,a,b,time,power,wide):
	if power<.04 or a.distance_to(b)<3:return
	var side=a.direction_to(b).orthogonal()
	var colors=[Color("b8230a"),Color("f53d0c"),Color("ff8b0b"),Color("ffdb53"),Color("fff6c7")]
	for band in 5:
		var strip=PackedVector2Array()
		for signum in [1,-1]:
			for j in 29:
				var k=float(j if signum==1 else 28-j)/28.
				var ripple=sin(26*k-time*31)+.42*sin(k*92-time*44)
				var flicker=absf(sin(54*k+signum*4-time*21))
				var radius=(12+k*(wide+flicker*14))*[1.43,1.,.73,.45,.19][band]
				strip.append(a.lerp(b,k)+side*(ripple*(2+4*k)+signum*radius*power))
		h.draw_colored_polygon(strip,Color(colors[band],power*(.24 if band==0 else .91)))

# Animate hot tiles in the order the fire reaches them. Cinders last
# longer than the jet. The last cel is also the impact scar for a rake.
func scorch(h,r,c):
	var time=r.time-r.impact()
	var scale=1.0
	var cell=r.pattern==r.INFERNO
	var distance=floori(c/6.0) if cell else r.distance_to_edge(c)
	var elapsed=time+(.34 if cell else .2)-distance*(.089 if cell else .039)
	if elapsed<0:return
	var step=clampi(floori(elapsed*(9 if cell else 13)),0,7)
	if not cell and r.pattern!=r.FIRE:
		if r.pattern!=r.CLAW or time<0:return
		step=7
		scale=.8
	var pos=point(c)
	var w=(167 if cell else 137)*scale
	var height=(155+23*sin(14*c)) if cell else (114+16*cos(c))
	var src=Rect2(443*(step%4),0 if step<4 else 432,443,428 if step<4 else 455)
	var glow=1.-smoothstep(r.duration()-.36,r.duration(),r.time)
	h.draw_texture_rect_region(texture("fire"),Rect2(pos.x-w*.5,pos.y-height*.85,w,height),src,Color(1,1,1,glow))

func burst(h,p,t,amount):
	for n in 7:
		var age=fposmod(t*1.72+n*.174+p.x*.001,1)
		var rise=(1-age)*amount
		var center=p+Vector2(sin(n*7.1+p.x)*48,-age*(90+n*4)*amount)
		var size=2+5*rise
		h.draw_rect(Rect2(center-Vector2(0,19),Vector2(size,size*1.3)),Color(GOLD if n%2 else RED,rise))

func effects(h,r):
	var t=r.time
	var progress=clampf((t-.25)/.47,0,1)
	if t>.25 and t<r.CONTACT:
		for u in r.front():
			if not r.power(u,u.raid_pos):continue
			var src=point(u.raid_pos)+Vector2(0,-45)
			var dst=focus+Vector2(6*(u.serial%3-1),8*(u.serial%5-2))
			if u.bow:
				var tip=src.lerp(dst,progress)
				h.draw_line(tip,tip-src.direction_to(dst)*44,GOLD,3)
				h.gem(tip,5,WHITE)
			else:
				var a=(u.serial%4-1.5)*.65+src.direction_to(dst).angle()
				h.draw_arc(dst,25+40*progress,a-1.3,a+1.3,16,Color(1,.88,.56,progress),5)
	if r.damage and t>=r.CONTACT and t<1.36:
		h.outlined("−%d"%r.damage,clampf(focus.x-96,0,1084),clampf(focus.y-16-(t-r.CONTACT)*53,134,530),44,WHITE,192)
		for j in 19:
			var v=Vector2.RIGHT.rotated(j*2.4)
			var pos=focus+v*(40+j*6)*(t-r.CONTACT)*2
			h.draw_line(pos,pos+v*10,Color(GOLD,1-(t-r.CONTACT)),4)
	if r.broken or r.pattern==r.HEART or not r.state.life:return
	var apex=r.impact()
	var inferno=r.pattern==r.INFERNO
	var fire=inferno or r.pattern==r.FIRE
	var heat=smoothstep(apex-(.57 if inferno else .22),apex,t)*(1-smoothstep(apex+.17,apex+.56,t))
	if heat<.01 and t<apex:return
	var bounds=Rect2(h.L,h.T,h.R-h.L,h.B-h.T)
	if inferno:h.draw_rect(bounds,Color(1,.2,.03,.19*heat))
	if fire and heat>.04 and (not inferno or t<2.38):
		for c in r.danger:
			var x=c%6
			var y=floori(c/6.)
			if (r.bearing==r.EAST and x!=0) or (r.bearing==r.WEST and x!=5):continue
			if r.bearing in [r.NORTH,r.SKY] and y!=3:continue
			var end=point(c)+DIRECTIONS[r.bearing]*(225 if inferno else 34)
			var tip=jaw.lerp(end,smoothstep(apex-(.58 if inferno else .24),apex,t))
			jet(h,jaw,tip,t,heat*(1-smoothstep(2.07,2.38,t)) if inferno else heat,32 if inferno else 29)
	for c in r.danger:
		var p=point(c)
		scorch(h,r,c)
		if t<apex-.1 or heat<.02:continue
		if r.pattern==r.CLAW:
			for j in 3:
				var line=p+Vector2(14*j,-53)
				h.draw_line(line,line+Vector2(-43,69),Color(1,.34,.17,heat*.7),10)
				h.draw_line(line,line+Vector2(-43,69),Color(1,.94,.64,heat),4)
		burst(h,p,t,heat)
	if inferno:
		for c in r.TILES:
			if c not in r.danger:
				var p=point(c)-Vector2(0,27)
				h.draw_circle(p,51,Color(.12,.75,.98,heat*.21))
				h.draw_arc(p,51,PI*.87,PI*2.13,18,Color(COVER,heat),3)

func draw(h,g,r):
	var t=r.clock
	if not vault:vault=load("res://wyrm/vault.png")
	var bounds=Rect2(h.L,h.T,h.R-h.L,h.B-h.T)
	h.draw_texture_rect(vault,bounds,false,Color(.72,.73,.8))
	if r.pattern==r.INFERNO:h.draw_rect(bounds,Color(.23,.03,.02,.31))
	for j in 48:
		var x=fposmod(j*137+sin(t+j)*32,1500)-82
		var y=605-fposmod(j*77+t*(16+j%14),580)
		h.draw_rect(Rect2(x,y,3,3),Color(GOLD,.4+.23*sin(t+j)))
	var travel=smoothstep(r.duration()-.49,r.duration(),r.time) if r.state.life else 0.
	offset=anchor(r.bearing).lerp(anchor(r.next_bearing()),travel)
	floor_marks(h,r,t)
	var over=r.pattern==r.INFERNO and (r.time>1.32 or r.age<.92)
	if not over:piece(h,r,t)
	crew(h,g,r,t)
	if over:piece(h,r,t)
	effects(h,r)
	if over:crew(h,g,r,t,true)
	if g.outcome:return
	hud(h,g,r)
	if r.paused:
		h.draw_rect(Rect2(h.L,h.T,h.R-h.L,h.B-h.T),Color(0,0,0,.7))
		h.plate(Rect2(285,186,710,331),GOLD,DARK)
		h.royal("에레보르의 재앙",305,247,28,GOLD,670)
		h.write("아군을 누르고 빈칸을 선택하세요. 전원 회피 시 다음 공격 +1",305,298,19,WHITE,670)
		h.write("초토화 브레스는 방패 칸에서 회피  ·  전원 회피 시 반격 +2",305,335,19,WHITE,670)
		h.write("부위 집중은 본체 피해 60%  ·  파괴 시 반격 차단 후 피해 2배",305,374,19,MINT,670)
		button(h,CONTINUE,"계속",true)
		button(h,LEAVE,"퇴각" if g.run.active else "시련의 장")
