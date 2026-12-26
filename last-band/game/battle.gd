extends Node2D

const FONT = preload("res://Galmuri11-Bold.ttf")
const STRIDE = preload("res://stride.png")
const BAND = preload("res://band.png")
const BOARD = Vector2i(17,11)
const PITCH = Vector2(66,42)
const ORIGIN = Vector2(49,163)
const FRAME = Vector2(160,120)
const FOOT = Vector2(80,114)
const PORTRAITS = preload("res://portraits.png")
const HEIGHTS = [75,85,70,70,65,67,87,75,96]
const WALK = [1,7]
const SWING = [0,4,5,5,5,5,2,2,2,6,6,6,6,4,0,0]
const SHOOT = [5,5,2,2,6,6,6,6,6,6,6,4,4,0,0,0]
const GOLD = Color("e8bf75")
const INK = Color("090b10de")
const PALE = Color("eee7d7")
const BLUE = Color("8bdadf")
const MAPS = [preload("res://forest.png"),preload("res://gate.png")]
const ICONS = preload("res://skills.png")
const RED = Color("f27b64")
const GREEN = Color("a6df83")
const RULES = preload("res://rules.gd")
const ZERO = Vector2i(-99,-99)
# IDs in sprite and portrait atlas order, independent of deployment.
const SHOWCASE = [
	"imrahil","witchking_foot_mace","warrior_minas_tirith","gondor_archer",
	"orc_sword","orc_archer","orc_captain","glorfindel_foot","glorfindel_mounted"
]
const MOUNTED = 8
const COMMANDERS = [7,MOUNTED,0]
const COMMANDER_BUTTON = Rect2(12,98,231,55)
const DEPLOY = Rect2(56,32,220,64)
const FORMATION = [
	[0,6,5],[4,9,4],[3,4,3],[5,14,3],[2,5,1],[1,11,5],
	[2,5,8],[4,10,1],[3,2,7],[6,9,8],[4,13,7]
]
var roster: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://roster.json"))
var units = []
var current
var index = 0
var cycle = 1
var arena = 0
var ap = 6
var clock = 0.0
var phase = "ready"
var elapsed = 0.0
var speed = 1
var auto = false
var boost = false
var target = null
var inspect = null
var path = []
var paths = {}
var route = []
var result = {}
var message = ""
var timer = 0.0
var outcome = ""
var audio = AudioStreamPlayer.new()
var cells = []
var team = ["boromir","orc_captain"]
var side = -1
var choices = []
var page = 0
var commander = COMMANDERS[0]
var support_used = [false,false]
var focus = ZERO

func _ready():
	add_child(audio)
	for y in BOARD.y:
		for x in BOARD.x:
			cells.append(Vector2i(x,y))
	reset()

func can_deploy():
	return cycle==1 and index==0 and phase=="ready" and ap==6 and not auto and not outcome

func deploy(art):
	if art not in COMMANDERS or not can_deploy():
		return
	commander = art
	if team[0]==SHOWCASE[art]:
		team[0] = "boromir"
	reset()
	showcase_index = -1

func reset():
	units.clear()
	for entry in FORMATION:
		var art = commander if units.is_empty() else entry[0]
		var u = roster[SHOWCASE[art]].duplicate()
		u.cell = Vector2i(entry[1],entry[2])
		u.art = art
		u.hp = int(u.w)
		u.evil = u.side == "evil"
		u.bow = u.art in [3,5]
		u.guard = false
		u.facing = -1 if u.evil else 1
		u.serial = units.size()
		units.append(u)
	support_used = [false,false]
	auto = false
	outcome = ""
	timer = 0
	cycle = 1
	index = 0
	begin()

func begin():
	current = units[index]
	current.guard = false
	ap = 6
	boost = false
	phase = "ready"
	clear_selection()
	rebuild()

func clear_selection():
	elapsed = 0
	target = null
	inspect = null
	route = []
	focus = ZERO

func next_turn():
	for i in units.size():
		index = (index+1)%units.size()
		if index == 0:
			cycle += 1
		if units[index].hp > 0:
			begin()
			return

func pos(c):
	return ORIGIN + PITCH*Vector2(c.x+0.5*(c.y%2),c.y)

func occupant(c):
	for u in units:
		if u.hp>0 and u.cell == c:
			return u
	return null

func rebuild():
	paths = {current.cell:[]}
	var open = [current.cell]
	while not open.is_empty():
		var c = open.pop_front()
		if paths[c].size() >= ap:
			continue
		for n in RULES.neighbours(c):
			if n.x<0 or n.x>=BOARD.x or n.y<0 or n.y>=BOARD.y or n in paths or occupant(n)!=null:
				continue
			paths[n] = paths[c]+[n]
			open.append(n)

func cost_to(enemy):
	var best = 100
	for c in paths:
		if RULES.distance(c,enemy.cell) <= (5 if current.bow else 1):
			if paths[c].size()<best:
				best = paths[c].size()
				route = paths[c]
	return best

func uses_stride(art):
	return art == 7 or art == MOUNTED

func walk_seconds():
	if not uses_stride(current.art):
		return .19
	return .42 if current.art == MOUNTED else .62

func stride_frame(art, distance):
	var stride_length = 76.0 if art == MOUNTED else 58.0
	return roundi(distance * 16.0 / stride_length) % 16

func move_to(steps):
	path = [current.cell]+steps
	phase = "walk"
	elapsed = 0
	ap -= steps.size()

func strike():
	var extra = 0
	var faction = int(current.evil)
	if boost:
		current.m -= 1
	if (current.serial==0 or current.art==1) and not support_used[faction]:
		support_used[faction] = true
		extra = 1
	result = RULES.attack(current,target,boost,extra,roster[team[faction]].f)
	current.facing = 1 if pos(target.cell).x>pos(current.cell).x else -1
	phase = "strike"
	elapsed = 0
	ap -= 3
	sound(preload("res://arrow_release.wav") if result.ranged else preload("res://dice_roll.wav"))

func sound(stream):
	audio.stream = stream
	audio.play()

func note(text):
	message = text
	timer = 2.15

func check_end():
	if units.all(func(u): return u.hp<=0 or not u.evil):
		outcome = "승리"
	elif units.all(func(u): return u.hp<=0 or u.evil):
		outcome = "패배"

func decide():
	var best = INF
	var best_path = []
	for u in units:
		if u.hp<=0 or u.evil==current.evil:
			continue
		for c in paths:
			var d = RULES.distance(c,u.cell)
			var reach = 5 if current.bow else 1
			var steps = paths[c].size()
			var score = maxi(0,d-reach)*20+steps+u.hp*0.4
			if steps+3>ap:
				score += 10
			if score<best:
				best = score
				target = u
				best_path = paths[c]
	boost = current.m>0
	if best_path.size()>0:
		if best_path.size()+3>ap or RULES.distance(best_path.back(),target.cell)>(5 if current.bow else 1):
			target = null
		move_to(best_path)
	elif target and ap>=3 and RULES.distance(current.cell,target.cell)<=(5 if current.bow else 1):
		strike()
	else:
		current.guard = ap>=2
		next_turn()

func _process(delta):
	clock += delta
	queue_redraw()
	if outcome or side>=0 or showcase_index>=0:
		return
	timer -= delta
	elapsed += delta*speed
	match phase:
		"ready":
			if (current.evil or auto) and elapsed>0.47:
				decide()
		"walk":
			if elapsed>=walk_seconds()*(path.size()-1):
				current.cell = path.back()
				if target:
					strike()
				elif ap==0 or auto or current.evil:
					next_turn()
				else:
					phase = "ready"
					clear_selection()
					rebuild()
		"strike":
			if elapsed>=CONTACT:
				phase = "hit"
				elapsed = 0
				var victim = current if result.counter else target
				victim.hp = maxi(0,victim.hp-result.damage)
				sound(preload("res://sword_flesh.wav") if result.damage else preload("res://sword_parry.wav"))
				note(result.log)
		"hit":
			if elapsed>0.61:
				check_end()
				if not outcome:
					next_turn()
func label(text,x,y,size=24,color=PALE,width=0):
	draw_string(FONT,Vector2(x,y),str(text),HORIZONTAL_ALIGNMENT_CENTER if width else HORIZONTAL_ALIGNMENT_LEFT,width if width else -1,size,color)

func panel(rect,edge=Color("685d4b"),fill=INK):
	draw_rect(rect,fill)
	draw_rect(rect,Color(edge,.86),false,1.5)

func choose(i):
	side = i
	page = 0
	choices.clear()
	for id in roster:
		if roster[id].side == ["good","evil"][side] and id != SHOWCASE[commander if i==0 else 1]:
			choices.append(id)

func draw_roster():
	draw_rect(Rect2(0,0,1280,720),Color("070a10ee"))
	label("지원 명단   /   각 지휘관의 첫 공격에 주사위 1개와 전투력 지원",60,66,23,GOLD)
	for i in 2:
		panel(Rect2(60+i*300,90,284,60),GOLD if side==i else PALE)
		label(["아군","적군"][i]+" · "+roster[team[i]].name,60+i*300,130,mini(20,int(274.0/(5+roster[team[i]].name.length()))),PALE,284)
	label("닫기",1080,128,25,GOLD,130)
	for k in 12:
		if page*12+k >= choices.size():
			break
		var id = choices[page*12+k]
		var u = roster[id]
		var x = 60+(k%3)*390
		var y = 170+int(k/3)*108
		panel(Rect2(x,y,378,98),BLUE if team[side]==id else Color("615948"))
		label(u.name,x+12,y+38,mini(20,int(344.0/u.name.length())),PALE,350)
		label("전투 %d   힘 %d   방어 %d   공격 %d"%[u.f,u.s,u.d,u.a],x,y+76,18,GOLD,378)
	label("이전",260,664,26,GOLD,160)
	label("%d / %d"%[page+1,ceili(choices.size()/12.0)],540,664,24,PALE,200)
	label("다음",860,664,26,GOLD,160)

func portrait(u,x,y,w,lit=false):
	var area = Rect2(x,y,w,w)
	panel(area,GOLD if lit else Color("665b4b"),Color("491e1b") if u.evil else Color("1a3040"))
	var side = PORTRAITS.get_width()
	draw_texture_rect_region(PORTRAITS,area,Rect2(0,u.art*side,side,side))
	draw_rect(Rect2(x,y+w-3,w,3),RED if u.evil else BLUE)

func hex(c,tint,alpha,border,width=1.0):
	var poly = PackedVector2Array()
	for j in 6:
		poly.append(pos(c)+Vector2(PITCH.x/sqrt(3.0),PITCH.y*2/3)*Vector2.from_angle(PI/6+j*PI/3))
	if alpha:
		draw_colored_polygon(poly,Color(tint,alpha))
	poly.append(poly[0])
	draw_polyline(poly,Color(tint,border),width,true)

func paint_board():
	draw_texture_rect(MAPS[arena],Rect2(0,0,1280,720),false,Color(.92,.93,1))
	for c in cells:
		hex(c,PALE,0,.038)
	if phase == "ready" and not current.evil and not auto:
		for c in paths:
			var tint = GREEN if paths[c].size()<=ap-3 else PALE
			hex(c,tint,.035 if tint==GREEN else .008,.055)
		for c in route:
			hex(c,GOLD,0.22,0.9,2)
		for u in units:
			if u.hp>0 and u.evil and RULES.distance(u.cell,current.cell)<=(5 if current.bow else 1) and ap>=3:
				hex(u.cell,RED,.12,.62,2)
		if target:
			hex(target.cell,RED,.2,1,3)
	if phase!="walk":
		hex(current.cell,GOLD,.1+.045*sin(clock*4),.88,2)
	var sorted = units.duplicate()
	sorted.sort_custom(func(a,b):return a.cell.y<b.cell.y)
	for u in sorted:
		if u.hp>0 or (phase=="hit" and u in [target,current]):
			actor(u)
	if phase in ["strike","hit"]:
		combat_fx()

# A single timing track drives anticipation, contact and recovery. The damage
# roll remains in _process so a skipped render frame never skips a hit.
const CONTACT = 0.39
const TRAIL = [Color("b2c9e5"), Color("f89343"), Color("cfd3d9"), Color("cfbc9e"),
	Color("cf9f78"), Color("d0ab79"), Color("d38261"), Color("f4d895"), Color("ffe3a0")]

func pixel_streak(a:Vector2, b:Vector2, color:Color, width=2):
	var steps = maxi(1,ceili(a.distance_to(b)*.5))
	for i in steps+1:
		var p = a.lerp(b,float(i)/steps)
		draw_rect(Rect2((p*.5).round()*2,Vector2.ONE*width),color)

func combat_fx():
	var src = pos(current.cell)-Vector2(0,56 if current.art==MOUNTED else 37)
	var dst = pos(target.cell)-Vector2(0,49 if target.art==MOUNTED else 37)
	var t = elapsed if phase=="strike" else CONTACT+elapsed
	swing_fx(src,dst,t,current.art,result.ranged)
	if phase!="hit":
		return
	var hit = src if result.counter else dst
	var burst = minf(elapsed/.33,1.0)
	var spark = TRAIL[current.art] if result.damage>0 else GOLD
	if burst<1:
		for j in 7:
			var ray = Vector2.from_angle(j*2.4)
			var point = hit+ray*(6+burst*(12+(j*17)%18))
			pixel_streak(point,point+ray*(1-burst)*8,Color(spark,1-burst),2)
	var text = "-%d"%result.damage if result.damage else ("빗나감" if result.ranged else "방어")
	label(text,hit.x-54,hit.y-32-elapsed*38,24,Color.BLACK,110)
	label(text,hit.x-55,hit.y-34-elapsed*38,24,RED if result.damage else PALE,110)


func swing_fx(src,dst,t,art,ranged):
	var color = TRAIL[art]
	var dir = src.direction_to(dst)
	if ranged:
		if t>=.18 and t<CONTACT:
			var p = src.lerp(dst,(t-.18)/.21)
			var ortho = dir.orthogonal()
			pixel_streak(p-dir*24,p,color)
			pixel_streak(p-dir*4,p,PALE)
			for side in [-1,1]:
				pixel_streak(p-dir*25+ortho*side*3,p-dir*19,PALE)
	elif t>=.26 and t<.56:
		var progress = (t-.26)/.30
		var origin = src.lerp(dst,.12)
		var angle = dir.angle()
		var side_sign = 1 if dir.x>=0 else -1
		for i in 46:
			var rate = float(i)/45
			if rate>progress*2.0 or rate<progress*2.0-1.05:
				continue
			var ray = Vector2.from_angle(angle+side_sign*lerpf(-1.43,1.02,rate))
			var width = sin(rate*PI)*3.5
			var edge = origin+ray*48
			pixel_streak(edge-ray*(width+3),edge,Color(color,.2))
			pixel_streak(edge-ray*width,edge,Color(color,.68))
			pixel_streak(edge,edge+ray,Color("fffeddcc"))

func pose(art, frame, center, face, tint, zoom=1, walking=false):
	draw_set_transform(center.round(),0,Vector2(face,1)*zoom)
	if art == MOUNTED and frame == 0 and not walking:
		walking = true
		frame = 16
	var row = art - 7 if walking else art
	draw_texture_rect_region(STRIDE if walking else BAND,Rect2(-FOOT,FRAME),Rect2(Vector2(frame,row)*FRAME,FRAME),tint)
	draw_set_transform(Vector2.ZERO)

func lunge(t):
	return .19*smoothstep(.24,.38,t)-.19*smoothstep(.50,.75,t)-.13*sin(PI*clampf(t/.26,0,1))

func actor(u):
	var center = pos(u.cell)
	var face = u.facing
	var frame = 4 if u.guard else 0
	var shadow = center
	var tint = Color.WHITE
	var walking = false
	if u==current and phase=="walk":
		var step = minf(elapsed/walk_seconds(),path.size()-1.001)
		var a = pos(path[int(step)])
		var b = pos(path[int(step)+1])
		shadow = a.lerp(b,fmod(step,1))
		face = 1 if b.x>a.x else -1
		walking = uses_stride(u.art)
		if walking:
			center = shadow
			var distance = a.distance_to(shadow)
			for i in int(step):
				distance += pos(path[i]).distance_to(pos(path[i+1]))
			frame = stride_frame(u.art,distance)
		else:
			center = shadow-Vector2(0,4*abs(sin(step*PI)))
			frame = WALK[int(step*2)%2]
	elif u==current and phase in ["strike","hit"]:
		var t = elapsed if phase=="strike" else elapsed+CONTACT
		var tick = clampi(int(t*20),0,15)
		frame = SHOOT[tick] if result.ranged else SWING[tick]
		if not result.ranged:
			center = center.lerp(pos(target.cell),lunge(t))
			shadow = center
	if phase=="hit" and result.counter and u==target and not u.guard and elapsed<.38:
		face = 1 if pos(current.cell).x>center.x else -1
		frame = 2 if elapsed<.22 else 6
		center = center.lerp(pos(current.cell),.27*sin(PI*elapsed/.38))
	if phase=="hit" and elapsed<.42 and u==(current if result.counter else target):
		tint = Color(1.42,.69,.62) if result.damage else Color(1.3,1.3,1.3)
		frame = 3 if result.damage else 4
		center.x -= face*7*sin(PI*elapsed/.42)
		if not u.hp:
			tint.a = 1-elapsed/.42
	elif not u.hp:
		return
	draw_set_transform(shadow,0,Vector2(1,.32))
	draw_circle(Vector2.ZERO,34 if u.art==MOUNTED else 25,Color("00000088"))
	draw_set_transform(Vector2.ZERO)
	pose(u.art,frame,center,face,tint,1,walking)
	if frame==0 and u.art==1:
		for j in 4:
			var age = fmod(clock*1.6+j*.25,1.0)
			var ember = center+Vector2(face*(-17+j*5+sin(age*5+j)*2),-32-age*12+j*7)
			draw_rect(Rect2(ember.round(),Vector2(2,2)),Color(TRAIL[1],1.0-age))
	var colour = RED if u.evil else BLUE
	draw_rect(Rect2(center.x-19,center.y+5,38,5),Color("080809"))
	for j in int(u.hp):
		draw_rect(Rect2(center.x-18+j*36/u.w,center.y+6,36/u.w-1,3),colour)
	if u.guard:
		var radius = 51 if u.art==MOUNTED else 39
		var pivot = center-Vector2(0,radius-7)
		for r in range(3):
			draw_circle(pivot,radius-r*3,Color(BLUE,.06))
		draw_arc(pivot,radius,0,TAU,42,BLUE,2,true)
	if u==current and phase=="ready":
		var v = center-Vector2(0,(HEIGHTS[u.art]+6)+sin(clock*4)*2)
		draw_colored_polygon(PackedVector2Array([v+Vector2(-7,-9),v+Vector2(7,-9),v]),GOLD)

func _draw():
	if showcase_index>=0:
		draw_stage()
		return
	paint_board()
	var count = units.filter(func(u):return u.hp>0 and u.evil).size()
	panel(Rect2(0,10,245,78))
	label(["고갯길의 매복","성문 앞의 전투"][arena],18,40,21,GOLD)
	label("적을 전멸시키세요   %d/6"%(6-count),18,71,17)
	if can_deploy():
		panel(COMMANDER_BUTTON,GOLD)
		label("지휘관 선택",12,134,20,GOLD,231)
	panel(Rect2(310,9,76,52))
	label("%d R"%cycle,310,44,22,GOLD,76)
	var x = 390
	for j in units.size():
		var u = units[(index+j)%units.size()]
		if u.hp>0:
			portrait(u,x,10,50,u==current)
			x+=54
	for k in 3:
		var left = 1025+k*82
		panel(Rect2(left,13,75,45),GOLD if k==2 and auto else Color("74634d"))
		label(["지원","×%d"%speed,"자동"][k],left,43,18,PALE,75)
	var i = 0
	for u in units:
		if not u.evil:
			if u.hp>0:
				portrait(u,1200,138+i*77,57,u==current or u==inspect)
			i+=1
	var shown = inspect if inspect else current
	panel(Rect2(12,610,340,100))
	portrait(shown,23,621,76)
	draw_circle(Vector2(89,686),11,INK)
	label("+",80,693,18,GOLD,18)
	label(shown.name,112,637,19,GOLD)
	label("생명 %d/%d    위력 %d"%[shown.hp,shown.w,shown.m],112,666,18,PALE)
	label("전투 %d   힘 %d   방어 %d"%[shown.f,shown.s,shown.d],112,693,17,BLUE)
	var playable = phase=="ready" and not current.evil and not auto
	if playable:
		panel(Rect2(435,637,410,78))
		var projected = ap
		if target:
			projected -= cost_to(target)+3
		elif focus!=ZERO:
			projected -= route.size()
		for j in 6:
			var v = Vector2(578+j*25,624)
			draw_set_transform(v,PI/4)
			panel(Rect2(-7,-7,14,14),Color("272016"),GREEN if j<projected else (GOLD if j<ap else Color("602526")))
			draw_set_transform(Vector2.ZERO)
		for j in 3:
			var icon = 3 if j==1 and current.bow else j
			x = 442+j*99
			draw_texture_rect_region(ICONS,Rect2(x,645,91,62),Rect2((icon%2)*627,icon/2*627,627,627))
			draw_rect(Rect2(x,683,91,24),Color("050508cc"))
			label(["이동 1","사격 3" if current.bow else "공격 3","방어 2"][j],x,702,17,PALE,91)
		panel(Rect2(739,644,98,63),GOLD if boost else Color("514a44"))
		label("위력 +1",739,681,18,GOLD if current.m else Color.GRAY,98)
		panel(Rect2(1096,646,157,59))
		label("차례 종료",1096,684,21,PALE,157)
		if target:
			var cost = cost_to(target)+3
			var shoot = current.bow and RULES.distance(target.cell,current.cell)>1
			var need = RULES.wound(3 if shoot else current.s,target.d+int(shoot and target.guard))
			panel(Rect2(856,605,230,106),RED)
			label("사거리 밖" if cost>ap else "공격 확정   ·   %d점"%cost,856,636,19,RED,230)
			var extra = int(current.serial==0 and not support_used[0])
			var odds = RULES.chance(current,target,boost,extra,roster[team[0]].f,shoot)
			var preview = ("사격 명중" if shoot else "결투 승리")+"  %d%%"%roundi(100*odds)
			label(preview if cost<=ap else "이동 후 다시 선택",856,667,18,PALE,230)
			label("부상 %d+   피해 0~%d"%[need,current.a],856,696,17,PALE,230)
		elif focus!=ZERO:
			panel(Rect2(855,647,213,58),GREEN)
			label("이동 확정  ·  %d점"%route.size(),855,683,19,GREEN,213)
		elif timer<=0:
			label("빈 칸이나 적 선택",854,685,18,PALE,225)
	if playable and timer>0 and not target and focus==ZERO:
		panel(Rect2(375,64,530,33))
		label(message,375,87,17,PALE,530)
	if not playable:
		panel(Rect2(437,647,410,56))
		label(message if timer>0 else current.name+" 행동 중",437,682,17,GOLD,410)
	if side>=0:
		draw_roster()
	if outcome:
		draw_rect(Rect2(0,0,1280,720),Color("0304049e"))
		panel(Rect2(360,228,560,250),GOLD)
		label(outcome,360,315,48,GOLD,560)
		for j in 2:
			panel(Rect2(392+260*j,366,235,71))
			label(["다시 도전","다른 전장"][j],392+260*j,411,23,PALE,235)

func confirm():
	if target:
		if cost_to(target)+3>ap:
			note("행동점이 부족합니다")
			return
		if route.is_empty():
			strike()
		else:
			move_to(route)
	elif focus!=ZERO:
		move_to(route)

func select_unit(u):
	if u==target:
		confirm()
		return
	clear_selection()
	inspect = u
	if u.evil:
		target = u
		cost_to(u)

func _input(event):
	if not (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT):
		return
	var p = event.position
	if showcase_index>=0:
		stage_input(p)
		return
	if side<0 and can_deploy() and COMMANDER_BUTTON.has_point(p):
		picking_commander = true
		showcase_index = commander
		showcase_start = clock
		return
	if not outcome and side<0 and Rect2(15,613,94,92).has_point(p):
		picking_commander = false
		showcase_index = (inspect if inspect else current).art
		showcase_start = clock
		return
	if outcome:
		if Rect2(392,366,495,71).has_point(p):
			if p.x>640:
				arena = 1-arena
			reset()
		return
	if side >= 0:
		if p.y < 160:
			if p.x>1000:
				side = -1
			elif p.x<650:
				choose(int(p.x>=360))
		elif p.y>603:
			page = clampi(page+int(p.x>800)-int(p.x<480),0,ceili(choices.size()/12.0)-1)
		elif Rect2(60,170,1170,432).has_point(p):
			var k = page*12+int((p.y-170)/108)*3+int((p.x-60)/390)
			if k<choices.size():
				team[side] = choices[k]
				side = -1
		return
	if p.y<70 and p.x>1020:
		if p.x<1104:
			choose(0)
		elif p.x<1185:
			speed = 3 if speed==1 else 1
		else:
			auto = not auto
			if phase=="ready":
				clear_selection()
		return
	if phase!="ready" or current.evil or auto:
		return
	if p.y<70:
		var x = 390
		for j in units.size():
			var u = units[(index+j)%units.size()]
			if u.hp>0:
				if p.x>=x and p.x<x+54:
					select_unit(u)
					return
				x+=54
		return
	if p.x>1188 and p.y>=138 and p.y<523:
		var ally = units[int((p.y-138)/77)*2]
		if ally.hp>0:
			select_unit(ally)
		return
	if p.y>=610:
		if p.x>1090:
			next_turn()
		elif p.x>847:
			confirm()
		elif p.x>737:
			if current.m>0:
				boost = not boost
				note("위력 사용 시 결투 또는 사격 눈 +1" if boost else "위력 취소")
			else:
				note("남은 위력이 없습니다")
		elif p.x>634:
			if ap>=2:
				current.guard = true
				note("방어 태세   ·   다음 차례까지 결투 주사위 2배")
				next_turn()
			else:
				note("행동점이 부족합니다")
		elif p.x>538:
			if target:
				confirm()
			else:
				clear_selection()
				note("적을 선택하세요   ·   이동 후 공격 가능")
		elif p.x>431:
			if focus!=ZERO:
				confirm()
			else:
				clear_selection()
				note("이동할 칸을 선택하세요   ·   한 칸에 1점")
		return
	var nearest = cell_at(p)
	var picked = occupant(nearest)
	if not picked and nearest!=focus and (nearest==ZERO or pos(nearest).distance_to(p)>13):
		for u in units:
			var extent = Vector2(32,86) if u.art==MOUNTED else Vector2(18,60)
			if u.hp>0 and Rect2(pos(u.cell)-extent,Vector2(extent.x*2,extent.y+2)).has_point(p):
				picked = u
	if picked:
		select_unit(picked)
	elif nearest==focus and focus!=ZERO:
		confirm()
	else:
		clear_selection()
		if nearest in paths:
			focus = nearest
			route = paths[nearest]
		else:
			note("이동 범위를 벗어났습니다")

# Normalized hex coordinates keep touch selection aligned with the sloped edges.
func cell_at(point):
	for c in cells:
		var d = (point-pos(c)).abs()/PITCH
		if d.x<=0.5 and d.y+d.x*2.0/3.0<=2.0/3.0:
			return c
	return ZERO

# The inspection stage uses the same atlas, attack timeline and effects as combat.
const STRIP = Rect2(64,548,1152,140)
const SLOT = 128
const LEADERS = Rect2(208,548,864,156)
const LEADER_SLOT = 288
var picking_commander = false
var showcase_index = -1
var showcase_start = 0.0

func stage_input(p):
	if Rect2(1070,32,153,64).has_point(p):
		showcase_index = -1
	elif DEPLOY.has_point(p):
		deploy(showcase_index)
	elif picking_commander:
		if LEADERS.has_point(p):
			showcase_index = COMMANDERS[int((p.x-LEADERS.position.x)/LEADER_SLOT)]
	elif STRIP.has_point(p):
		showcase_index = int((p.x-STRIP.position.x)/SLOT)
	showcase_start = clock

func draw_stage():
	var art = showcase_index
	var unit = roster[SHOWCASE[art]]
	var bow = art in [3,5]
	var zoom = 3 if art==MOUNTED else 4
	var loop = fmod(clock-showcase_start,4.4)
	draw_texture_rect_region(MAPS[arena],Rect2(0,0,1280,720),Rect2(264,200,960,540),Color(.57,.63,.76))
	draw_rect(Rect2(0,0,1280,720),Color("0b101a55"))
	draw_rect(Rect2(0,538,1280,182),Color("0b101aee"))
	draw_line(Vector2(0,538),Vector2(1280,538),Color("806541"),2)
	label(unit.name,0,77,35,PALE,1280)
	if can_deploy() and art in COMMANDERS:
		panel(DEPLOY,GOLD)
		label("출전 중" if art==commander else "지휘관으로 출전",56,74,22,GOLD,220)
	panel(Rect2(1070,32,153,64))
	label("닫기",1070,74,24,GOLD,153)
	var t = loop-1.75
	var v = Vector2(605,455)
	var frame = 0
	var state = "대기"
	var walking = false
	var travel = (76 if art==MOUNTED else 58)*zoom if uses_stride(art) else 160
	if loop>=.64 and loop<1.75:
		state = "이동"
		walking = uses_stride(art)
		var progress = (loop-.64)/1.11
		v.x += travel*progress
		if walking:
			frame = stride_frame(art,travel*progress/zoom)
		else:
			frame = WALK[int(progress*10)%2]
			v.y -= 19*abs(sin(PI*progress*5))
	elif t>=0 and t<.80:
		state = "사격" if bow else "공격"
		frame = (SHOOT if bow else SWING)[int(t*20)]
		v.x += travel if bow else travel+lunge(t)*360
	elif loop>=2.55 and loop<3.23:
		state = "방어"
		frame = 4
		v.x += travel
	elif loop>=3.23 and loop<3.65:
		state = "피격"
		frame = 3
		v.x += travel-56*sin((loop-3.23)*PI/.42)
	elif loop>=3.65:
		v.x += travel*(1-smoothstep(3.65,4.4,loop))
		walking = uses_stride(art)
		if walking:
			frame = stride_frame(art,(v.x-605)/zoom)
		else:
			frame = 1 if loop<4.12 else 0
	v.x -= 124+(travel-160)
	draw_set_transform(Vector2(v.x,455),0,Vector2(1,.18))
	draw_circle(Vector2.ZERO,111 if art==MOUNTED else 102,Color("000000ad"))
	draw_set_transform(Vector2.ZERO)
	pose(art,frame,v,1,Color.WHITE,zoom,walking)
	if t>=0 and t<.56:
		draw_set_transform(Vector2(641,290 if art==MOUNTED else 307),0,Vector2(zoom,zoom))
		swing_fx(Vector2.ZERO,Vector2(140 if bow else 69,0),t,art,bow)
		draw_set_transform(Vector2.ZERO)
	label(state,0,510,22,GOLD,1280)
	if picking_commander:
		for k in COMMANDERS.size():
			var id = COMMANDERS[k]
			var u = roster[SHOWCASE[id]]
			var x = LEADERS.position.x+(k+0.5)*LEADER_SLOT
			var selected = id==art
			panel(Rect2(x-138,554,276,142),GOLD if selected else Color("665b4b"),Color("382e24") if selected else INK)
			pose(id,0,Vector2(x,655),1,Color.WHITE)
			label(u.name,x-138,685,19,GOLD if selected else PALE,276)
		return
	for j in SHOWCASE.size():
		var u = roster[SHOWCASE[j]]
		var x = STRIP.position.x+(j+0.5)*SLOT
		if j==showcase_index:
			panel(Rect2(x-62,554,124,133),GOLD,Color("382e24"))
		pose(j,0,Vector2(x,652),1,Color.WHITE)
		draw_line(Vector2(x-23,668),Vector2(x+23,668),RED if u.side=="evil" else BLUE,3)
