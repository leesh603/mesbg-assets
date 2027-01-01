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
const ANCHOR=Vector2(-194,20)
const COVER=Color("55fff4")
var vault
var parts={}
var offset=Vector2.ZERO
var focus=Vector2.ZERO
var jaw=Vector2.ZERO

func texture(key):
	if not parts.has(key):parts[key]=load("res://wyrm/"+key+".png")
	return parts[key]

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
			var flow=Vector2.LEFT
			for n in 2:
				var v=p+Vector2(0,27)+flow*(n*7-2)
				h.draw_polyline(PackedVector2Array([v-flow*4+flow.orthogonal()*7,v,v-flow*4-flow.orthogonal()*7]),Color("ffb48a"),2)
		elif shelter:
			var v=p+Vector2(0,26)
			h.draw_polyline(PackedVector2Array([v+Vector2(-8,-8),v+Vector2(8,-8),v+Vector2(7,2),v+Vector2(0,9),v+Vector2(-7,2),v+Vector2(-8,-8)]),COVER,2)
		if allowed:h.gem(p,7,GOLD if d else MINT)

func beat(time,start,end):
	return sin(PI*clampf((time-start)/(end-start),0,1))

# The eye is the registration point. In the open cel the muzzle is higher
# and the throat moves forward, so tracking the cell corner would pop.
const EYE=[Vector2(251,279),Vector2(251,279),Vector2(262,185),Vector2(268,332)]
const MOUTH=[Vector2(130,386),Vector2(132,386),Vector2(178,304),Vector2(160,436)]
const FANG=[Vector2(92,417),Vector2(111,402),Vector2(108,242),Vector2(126,445)]

func piece(h,r,t):
	var at=r.time
	var apex=r.impact()
	var dead=r.state.life<=0
	var stunned=r.broken or dead
	var exposed=r.pattern==r.OPENING
	var bite=r.pattern==r.BITE
	var roar=r.pattern==r.ROAR
	var blast=r.pattern==r.INFERNO
	var wind=smoothstep(r.CONTACT,apex-.30,at)
	var snap=smoothstep(apex-.31,apex+.02,at)
	var release=smoothstep(apex+.17,r.duration(),at)
	var recover=1.-release
	var recoil=beat(at,r.CONTACT,r.CONTACT+.46) if r.damage else 0.
	var breathe=sin(t*1.7)
	var eye=Vector2(957+4*sin(t*.85),344+6*breathe)
	var frame=0
	if stunned or exposed:
		var drop=smoothstep(r.CONTACT,1.3,at) if stunned else 1.
		if not dead and exposed:drop*=1.-smoothstep(apex,r.duration(),at)
		eye+=Vector2(-44,42 if not dead else 183)*drop
		if drop>.34:frame=3
	else:
		# Telegraph the attack even while the player is repositioning.
		var ready=smoothstep(0,.56,r.age)*recover
		if bite:
			eye+=Vector2(14,14)*ready
			eye+=(Vector2(48,-47)*wind+Vector2(-224,61)*snap)*recover
			if wind>.31 and at<apex-.04:frame=2
			elif ready>.6 and at<apex:frame=1
		elif roar:
			eye+=Vector2(24,-32)*ready
			eye+=(Vector2(10,-33)*wind+Vector2(-89,38)*snap)*recover
			if at>apex-.22 and at<apex+.41:frame=2
			elif wind>.35 and release<.69:frame=1
		else:
			var rows=0.
			if not blast:
				for c in r.danger:rows+=floori(c/6.)
				rows=rows/r.danger.size()-1.5
			eye+=Vector2(5,-24 if blast else rows*29)*ready
			eye+=(Vector2(38,-34)*wind+Vector2(-96,39)*snap)*recover
			if at>apex-(.61 if blast else .31) and at<apex+.40:frame=2
			elif release<.77 and (blast or wind>.15):frame=1
	eye+=Vector2(27,-12)*recoil
	# The cut edge of the neck stays beyond the right edge, even in the
	# bite lunge. Use one consistent scale for the whole encounter.
	var scale=clampf((h.R-860)/464.,1.04,1.19)
	eye.x+=minf(46,maxf(0,h.R-1280)*.32)
	eye.x=maxf(eye.x,minf(h.R,1520)-scale*464)
	# Lift before the jaw opens, then ease back after it closes. Keep
	# the bottom fang above the command panel through the whole breath.
	if not stunned and not exposed:
		var lift=smoothstep(r.CONTACT,apex-(.61 if blast else .32),at)
		lift*=1.-smoothstep(apex+.40,r.duration(),at)
		eye.y=lerpf(eye.y,minf(eye.y,590.-scale*311.),lift)
	if not dead:eye.y=minf(eye.y,594.-scale*(170 if frame==3 else 193))
	var origin=(eye-EYE[frame]*scale).round()
	var box=Rect2(origin,Vector2(768,512)*scale)
	var src=Rect2(768*(frame%2),512*floori(frame/2.0),768,512)
	var light=Color.WHITE.lerp(Color("ff8162"),.53*recoil)
	if dead:light=light.lerp(Color("423240"),smoothstep(.8,2.,at))
	h.draw_texture_rect_region(texture("maw"),box,src,light)
	jaw=origin+MOUTH[frame]*scale
	focus=eye+Vector2(15,69)
	if r.aim:
		match r.pattern:
			r.FIRE:focus=eye+Vector2(131,39)*scale
			r.BITE:focus=origin+FANG[frame]*scale
			r.ROAR:focus=eye+Vector2(-13,-59)*scale
	elif exposed:focus=eye+Vector2(128,-31)*scale
	if blast and not stunned and at<apex:
		var strength=.5+.18*sin(t*4)+.32*wind
		for j in 7:h.draw_circle(jaw,16+j*10,Color(1,.25,.025,.07*strength))
		burst(h,jaw,t,strength)
	if at<0 and (r.aim or exposed):
		var k=20+2*sin(t*4)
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
		var face=1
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
	var alert=r.MOVE[r.pattern]
	var safe=r.broken or r.pattern==r.OPENING
	var info="위험 %d명   ·   피해 %d"%[danger_count,r.incoming()]
	if r.pattern==r.OPENING:info="반격 없음   ·   본체 피해 2배"
	if r.broken:info="부위 파괴   ·   반격 차단"
	if not s.life:info="스마우그 격파"
	var tag_color=MINT if safe else RED
	var reserves=r.party.filter(func(u):return u.hp>0 and u.raid_pos<0).size()
	h.plate(Rect2(116,98,670,52),BRASS if safe else Color("a55238"),DARK)
	h.write(alert,122,132,23,tag_color,182)
	h.write(info,305,131,h.fit(info,242,19),WHITE,242)
	var next_move=r.OPENING if r.time<0 and r.cut(f) else r.upcoming()
	h.write("다음  "+r.MOVE[next_move] if g.cycle<r.MAX_ROUNDS else "마지막 공격",550,131,18,BRASS,225)
	if s.enraged:h.outlined("격노",803,132,20,RED,62)
	if s.get("rally",0)>0:h.outlined("완전 회피  +%d"%s.rally,799,162,18,MINT,151)
	if reserves:h.outlined("예비 %d명"%reserves,8,132,18,WHITE,103)
	var msg="붉은 칸을 피해 아군을 이동하세요"
	var tip="근접은 오른쪽 3열에서 공격  ·  궁수는 전 칸"
	if r.time>=0:
		msg="아군 공격   −%d"%r.damage if r.damage else "전열 재정비"
		tip="다음 라운드 목덜미 노출" if r.broken else info
		if r.pattern==r.INFERNO and r.time>1.:msg="초토화 브레스"
	elif r.chosen>=0:
		var u=r.at(r.chosen)
		msg="%s  ·  이동 %d칸"%[u.name,r.reach(u)]
		tip="청록색 방패로 이동  ·  금색 점은 이동 가능" if r.pattern==r.INFERNO else "청록색 칸으로 이동  ·  체력 옆 금색 표식은 공격 가능"
	elif r.pattern==r.OPENING:
		msg="검은 화살을 쏠 기회입니다" if r.front().any(func(u):return u.id=="bard") else "고개가 꺾여 목덜미가 드러났습니다"
		tip="전원 공격 가능   ·   본체 피해 2배"
	elif r.pattern==r.INFERNO:
		msg="청록색 방패 칸으로 대피하세요"
		tip="이동 +1칸  ·  궁수와 비행 유닛만 공격 가능"
	elif r.cut(f):
		msg="이번 공격으로 %s 파괴 가능"%r.PART[r.pattern]
		tip="추가 피해 10  ·  반격 취소  ·  다음 공격 2배"
	elif r.aim:msg="붉은 칸을 피하세요  ·  %s 파괴까지 %d"%[r.PART[r.pattern],s.armor[r.pattern]-f]
	if r.time<0 and r.chosen<0 and r.upcoming()==r.INFERNO and not r.cut(f):tip="다음 공격은 초토화 브레스  ·  대피할 준비를 하세요"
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

func shock(h,r):
	var dt=r.time-r.impact()
	# Concentric sound fronts travel left from the jaws. Bite sends
	# chips up where the teeth close, never beyond the threatened ranks.
	if r.pattern==r.ROAR:
		for i in 3:
			var u=clampf((dt+.16-i*.11)/.68,0,1)
			if u<=0 or u>=1:continue
			h.draw_arc(jaw,60+912*u,PI-.6,PI+.6,44,Color(GOLD,.8*sin(PI*u)),6-2*i)
	for c in r.danger:
		var age=dt+.08-r.distance_to_edge(c)*.041
		if age<0 or age>.56:continue
		var u=age/.56
		var p=point(c)
		h.draw_set_transform(p,0,Vector2(1,.46))
		h.draw_circle(Vector2.ZERO,44,Color(.22,.06,.03,.62*(1-u)))
		h.draw_arc(Vector2.ZERO,17+37*u,0,TAU,20,Color(GOLD,(1-u)*.9),4)
		h.draw_set_transform(Vector2.ZERO)
		for j in 5:
			var v=Vector2(sin(c*7+j*11)*52*u,-sin(u*PI)*(28+8*j))
			h.draw_rect(Rect2(p+v,Vector2(6,6)),Color(BRASS,1-u))

func scorch(h,r,c):
	var time=r.time-r.impact()
	var cell=r.pattern==r.INFERNO
	var elapsed=time+(.34 if cell else .2)-r.distance_to_edge(c)*(.055 if cell else .039)-.059*absf(sin(33.1*c))
	if elapsed<0:return
	var step=clampi(floori(elapsed*(9 if cell else 13)),0,7)
	var pos=point(c)
	var w=(167 if cell else 137)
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
	if r.broken or r.pattern==r.OPENING or not r.state.life:return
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
	if not fire:
		shock(h,r)
		return
	if heat>.04 and (not inferno or t<2.38):
		for row in 4:
			var c=row*6
			if not inferno and c not in r.danger:continue
			var end=point(c)+Vector2.LEFT*65
			var tip=jaw.lerp(end,smoothstep(apex-(.58 if inferno else .24),apex,t))
			jet(h,jaw,tip,t,heat*(1-smoothstep(2.07,2.38,t)) if inferno else heat,132 if inferno else 125,row)
	for c in r.danger:
		var p=point(c)
		scorch(h,r,c)
		if t<apex-.1 or heat<.02:continue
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
	offset=ANCHOR
	if g.run.state.get("shake",true) and not r.broken and r.state.life and r.pattern!=r.OPENING:
		var impulse=beat(r.time,r.impact(),r.impact()+.23)
		offset.x-=impulse*(4 if r.pattern==r.FIRE else 8)
	if r.time<0:
		piece(h,r,t)
		floor_marks(h,r,t)
	else:
		floor_marks(h,r,t)
		piece(h,r,t)
	crew(h,g,r,t)
	effects(h,r)
	if r.pattern==r.INFERNO and r.time>1.32:crew(h,g,r,t,true)
	if g.outcome:return
	hud(h,g,r)
	if r.paused:
		h.draw_rect(Rect2(h.L,h.T,h.R-h.L,h.B-h.T),Color(0,0,0,.7))
		h.plate(Rect2(285,186,710,331),GOLD,DARK)
		h.royal("에레보르의 재앙",305,247,28,GOLD,670)
		h.write("아군을 누르고 빈칸을 선택하세요. 전원 회피 시 다음 공격 +1",305,298,19,WHITE,670)
		h.write("초토화 브레스는 방패 칸에서 회피  ·  전원 회피 시 반격 +2",305,335,19,WHITE,670)
		h.write("부위 집중 시 본체 피해 60%  ·  파괴 시 추가 피해 10과 반격 차단",305,374,19,MINT,670)
		button(h,CONTINUE,"계속",true)
		button(h,LEAVE,"퇴각" if g.run.active else "시련의 장")
