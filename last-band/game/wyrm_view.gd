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
	return [Vector2(-79,10),Vector2(0,50),Vector2(79,10),Vector2(0,-45),Vector2(0,50)][side]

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

# The head, chest and tail root stay behind the corresponding edge.
# Darken into the vault before changing bearing instead of sliding across it.
func sprite(h,key,box,src,mirror,light):
	if mirror:h.draw_set_transform(Vector2(1280,0),0,Vector2(-1,1))
	h.draw_texture_rect_region(texture(key),box,src,light)
	if mirror:h.draw_set_transform(Vector2.ZERO)

func flank(h,r,t,travel,light):
	var key=["maw","tail","claw","claw"][r.pattern]
	var spent=r.broken or not r.state.life
	var wind=0. if spent else smoothstep(.72,1.32,r.time)
	var strike=0. if spent else smoothstep(1.29,1.61,r.time)
	var settle=smoothstep(1.82,2.52,r.time)
	var frame=0
	if r.pattern==r.HEART or spent:frame=3
	elif r.time>.89:frame=2 if r.time>1.34 else 1
	var src=Rect2(768*(frame%2),512*floori(frame/2.0),768,512)
	var w=maxf(556,h.R-734)
	var box=Rect2(802+travel*92,177+sin(t*1.65)*3+travel*18,w,355)
	if key=="tail":
		box.position+=Vector2(-14+34*wind,10-57*wind)
		if frame==2:
			# Uncoil once and drag the point along the ground.
			box.size.x=w+445
			box.size.y=474
			box.position+=Vector2(-432*strike+72*settle,-36+43*strike+22*settle)
	elif key=="claw":
		box.position+=Vector2(-54+33*wind-125*strike,-61-57*wind+123*strike)
		box.size+=Vector2(170,95)
		# Keep the heart and its targeting ring inside the 16:9 safe area.
		if r.pattern==r.HEART:box.position.x-=74
	else:
		box.position+=Vector2(48*wind-103*strike,-29*wind+65*strike+26*settle)
		if spent:box.position.y+=76*smoothstep(.78,1.85,r.time)
	var mirror=r.bearing==r.WEST
	sprite(h,key,box,src,mirror,light)
	var barb=[Vector2(.40,.19),Vector2(.21,.23),Vector2(.30,.57),Vector2(.32,.41)][frame]
	focus=box.position+box.size*[Vector2(.33,.51),barb,Vector2(.64,.51),Vector2(.70,.57)][r.pattern]
	jaw=box.position+box.size*(Vector2(.29,.58) if frame==2 else Vector2(.27,.76))
	if mirror:
		focus.x=1280-focus.x
		jaw.x=1280-jaw.x

func vertical(h,r,t,travel,light):
	var above=r.bearing==r.NORTH
	var active=not r.broken and r.state.life>0
	var open=active and r.time>1.30
	var wind=smoothstep(.74,1.28,r.time) if active else 0.
	var lunge=smoothstep(1.3,1.6,r.time) if active else 0.
	var source=Rect2(768*int(open),0 if above else 454,768,446 if above else 570)
	var x=640+sin(t*.82)*4
	if above:
		var y=124+sin(t*1.5)*3-travel*66-18*wind+43*lunge
		sprite(h,"axis",Rect2(x-218,y-120,436,250),source,false,light)
		focus=Vector2(x,y+12)
		jaw=Vector2(x,y+(35 if open else 70))
	else:
		var y=451+sin(t*1.4)*3+travel*62+28*wind-129*lunge
		sprite(h,"axis",Rect2(x-206,y,412,306),source,false,light)
		focus=Vector2(x,y+65)
		jaw=Vector2(x,y+12)

func airborne(h,r,t,travel,light):
	# A single downstroke on arrival, then long glides. Lock the wings
	# through the breath and lift away without a foreground zoom.
	var dive=smoothstep(1.13,2.08,r.time) if r.state.life else 0.
	var lift=smoothstep(2.57,r.SKY_END,r.time)
	var center=Vector2(640+21*sin(t*.93),206+5*sin(t*2.2)+61*dive-93*travel)
	if not r.state.life:center.y+=188*smoothstep(.72,2.8,r.time)
	var phase=fposmod(r.age,2.64)
	var frame=0 if phase<.31 else 1 if phase<.49 else 2 if phase<.79 else 1
	if r.time>=0:frame=3 if r.time>1.42 and lift<.51 and r.state.life else (0 if lift>=.51 else 1)
	var src=[Rect2(0,0,738,444),Rect2(755,0,781,444),Rect2(0,515,727,509),Rect2(751,505,785,422)][frame]
	# Pixel coordinates of the muzzle in each crop, independent of wingspan.
	var pin=[Vector2(384,365),Vector2(397,365),Vector2(384,298),Vector2(401,329)][frame]
	var scale=(.89+.13*dive-.18*travel)
	h.draw_set_transform(Vector2(center.x,377+54*dive),0,Vector2(1,.24))
	for j in 5:h.draw_circle(Vector2.ZERO,scale*(132+42*j),Color(.01,.01,.023,.115*light.a))
	h.draw_set_transform(Vector2.ZERO)
	sprite(h,"soar",Rect2(center-pin*scale,src.size*scale),src,false,light)
	focus=center-Vector2(0,31)
	jaw=center

func piece(h,r,t):
	var sky=r.pattern==r.INFERNO
	var arrival=1-smoothstep(0,.76 if sky else .43,r.age)
	var leave=smoothstep(r.duration()-(.87 if sky or r.broken else .54),r.duration(),r.time)
	var shade=maxf(arrival,leave)
	var recoil=beat(r.time,r.CONTACT,r.CONTACT+.45) if r.damage else 0.
	var light=Color.WHITE.lerp(Color(.19,.15,.23,0),shade)
	light+=Color(.24,.13,.06,0)*recoil
	var travel=shade+.07*recoil
	match r.bearing:
		r.NORTH,r.SOUTH:vertical(h,r,t,travel,light)
		r.SKY:airborne(h,r,t,travel,light)
		_:flank(h,r,t,travel,light)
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

# Pin the hot core at the mouth. Each warned lane gets a different cel.
func jet(h,a,b,time,power,wide,seed_index):
	var length=a.distance_to(b)
	if power<.04 or length<6:return
	var frame=(floori(time*13)+seed_index)%4
	var height=wide*(.38+.62*power)
	var src=Rect2(0,frame*256,1536,256)
	h.draw_set_transform(a,(b-a).angle(),Vector2(1,-1 if b.x<a.x else 1))
	h.draw_texture_rect_region(texture("breath"),Rect2(-6,-height*.59,length+12,height),src,Color(1,1,1,power))
	h.draw_set_transform(Vector2.ZERO)

func rake(h,r,c,elapsed):
	# The near cuts land first. A sharp tip leads a widening, cooling scar.
	var age=elapsed+.09-r.distance_to_edge(c)*.034
	if age<0:return
	var cut=-DIRECTIONS[r.bearing].rotated(.28*sin(19*c))
	var depth=1.-smoothstep(.14,.61,age)
	var point_on_floor=point(c)+cut*(smoothstep(0,.145,age)*91-45)
	for j in range(-1,2):
		var tip=point_on_floor+cut.orthogonal()*j*14+cut*(8 if j==0 else 0)
		var back=tip-cut*(87-abs(j)*16)*smoothstep(0,.145,age)
		if back.distance_to(tip)<1:continue
		for n in 2:
			var width=cut.orthogonal()*(5 if n==0 else 2)
			var tint=Color("290d0c") if n==0 else Color("ffb25d")
			h.draw_colored_polygon(PackedVector2Array([back,tip+width,tip+cut*12,tip-width]),Color(tint,depth))

# Animate hot tiles in the order the fire reaches them. Cinders last
# longer than the jet. The last cel is also the impact scar for a rake.
func scorch(h,r,c):
	var time=r.time-r.impact()
	var scale=1.0
	var cell=r.pattern==r.INFERNO
	var distance=floori(c/6.0) if cell else r.distance_to_edge(c)
	var elapsed=time+(.34 if cell else .2)-distance*(.089 if cell else .039)-.059*absf(sin(33.1*c))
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
	if fire and t>r.CONTACT and t<apex+.4:
		var gather=smoothstep(r.CONTACT,apex-.19,t)*(1-smoothstep(apex,apex+.4,t))
		for j in 12:
			h.draw_circle(jaw,9+j*7,Color(1,.24,.025,.048*gather))
		if t<apex:
			for i in 21:
				var k=fposmod(1.56*t+i*.37,1.)
				var pos=jaw+Vector2.from_angle(i*2.4)*(1-k)*(88+i*3)
				h.draw_rect(Rect2(pos,Vector2.ONE*(2+3*k)),Color(GOLD,gather*k))
	if heat<.01 and t<apex:return
	var bounds=Rect2(h.L,h.T,h.R-h.L,h.B-h.T)
	if inferno:h.draw_rect(bounds,Color(1,.2,.03,.19*heat))
	if fire and heat>.04 and (not inferno or t<2.38):
		for c in r.danger:
			var x=c%6
			var y=floori(c/6.)
			if (r.bearing==r.EAST and x!=0) or (r.bearing==r.WEST and x!=5):continue
			if r.bearing in [r.NORTH,r.SKY] and y!=3:continue
			var end=point(c)-DIRECTIONS[r.bearing]*(23 if inferno else 62)
			var tip=jaw.lerp(end,smoothstep(apex-(.58 if inferno else .24),apex,t))
			jet(h,jaw,tip,t,heat*(1-smoothstep(2.07,2.38,t)) if inferno else heat,121 if inferno else 138,x+y)
	for c in r.danger:
		var p=point(c)
		scorch(h,r,c)
		if t<apex-.1 or heat<.02:continue
		if r.pattern==r.CLAW:rake(h,r,c,t-apex)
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
	var travel=smoothstep(r.duration()-.83,r.duration(),r.time) if r.state.life and r.front() and g.cycle<r.MAX_ROUNDS else 0.
	offset=anchor(r.bearing).lerp(anchor(r.next_bearing()),travel)
	if g.run.state.get("shake",true) and not r.broken and r.state.life and r.pattern!=r.HEART:
		var impulse=beat(r.time,r.impact(),r.impact()+.23)
		offset-=DIRECTIONS[r.bearing]*impulse*(4 if r.pattern==r.FIRE else 8)
	floor_marks(h,r,t)
	var over=r.pattern==r.INFERNO and r.time>1.32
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
