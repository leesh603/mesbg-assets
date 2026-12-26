extends Node2D

const FONT = preload("res://Galmuri11-Bold.ttf")
const ART = [preload("res://prince.png"),preload("res://king.png")]
# Individual bounds keep the lunging blades and capes inside their frames.
const CUTS = [
	[[0,0,512,471],[512,0,512,471],[1024,0,512,471],[0,510,430,474],[430,515,612,466],[1042,510,494,471]],
	[[0,0,512,453],[512,0,512,453],[1024,0,512,453],[0,480,470,477],[470,490,570,467],[1040,490,496,467]]
]
const GOLD = Color("e8bf75")
const INK = Color("090b10de")
const PALE = Color("eee7d7")
const BLUE = Color("8bdadf")
const TROOPS = preload("res://troops.png")
const MAPS = [preload("res://forest.png"),preload("res://gate.png")]
const ICONS = preload("res://skills.png")
const RED = Color("f27b64")
const GREEN = Color("a6df83")
const RULES = preload("res://rules.gd")
const ZERO = Vector2i(-99,-99)
const FORMATION = [
	["imrahil",4,4,0],["orc_sword",6,3,4],
	["gondor_archer",2,2,3],["orc_archer",9,2,5],
	["warrior_minas_tirith",3,1,2],["witchking_foot_mace",8,4,1],
	["warrior_minas_tirith",3,6,2],["orc_sword",7,1,4],
	["gondor_archer",1,5,3],["orc_captain",6,6,4],["orc_sword",9,5,4]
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
var fighters = [roster.imrahil,roster.witchking_foot_mace]
var support_used = [false,false]
var focus = ZERO

func _ready():
	add_child(audio)
	for y in 8:
		for x in 12:
			cells.append(Vector2i(x,y))
	reset()

func reset():
	units.clear()
	for entry in FORMATION:
		var u = roster[entry[0]].duplicate()
		u.cell = Vector2i(entry[1],entry[2])
		u.art = entry[3]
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
	return Vector2(67+94*c.x+47*(c.y%2),172+57*c.y)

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
			if n.x<0 or n.x>=12 or n.y<0 or n.y>=8 or n in paths or occupant(n)!=null:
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
	if current.art<2 and not support_used[faction]:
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
	if outcome or side>=0:
		return
	timer -= delta
	elapsed += delta*speed
	match phase:
		"ready":
			if (current.evil or auto) and elapsed>0.47:
				decide()
		"walk":
			if elapsed>=0.19*(path.size()-1):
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
			if elapsed>=0.39:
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
		if roster[id].side == ["good","evil"][side] and roster[id] != fighters[i]:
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

const FACES = [[171,18,186],[184,49,190],[90,20,126],[94,335,117],[93,651,141],[94,972,138]]

func portrait(u,x,y,w,lit=false):
	var f = FACES[u.art]
	var area = Rect2(x,y,w,w)
	panel(area,GOLD if lit else Color("665b4b"),Color("491e1b") if u.evil else Color("1a3040"))
	draw_texture_rect_region(ART[u.art] if u.art<2 else TROOPS,area,Rect2(f[0],f[1],f[2],f[2]))
	draw_rect(Rect2(x,y+w-3,w,3),RED if u.evil else BLUE)

func hex(c,tint,alpha,border,width=1.0):
	var poly = PackedVector2Array()
	for j in 6:
		poly.append(pos(c)+Vector2(54,38)*Vector2.from_angle(PI/6+j*PI/3))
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
	if phase=="strike" and result.ranged:
		var p = pos(current.cell)-Vector2(0,60)
		var q = pos(target.cell)-Vector2(0,60)
		var v = p.lerp(q,clampf((elapsed-.12)/.27,0,1))
		draw_line(v,v+v.direction_to(p)*42,GOLD,3)
	if phase=="hit":
		var v = pos(current.cell if result.counter else target.cell)
		var n = result.damage
		label("-%d"%n if n else "무효",v.x-55,v.y-106-elapsed*64,29,RED if n else PALE,110)

func actor(u):
	var center = pos(u.cell)
	var face = u.facing
	var frame = 0
	var tint = Color.WHITE
	var hero = u.art<2
	if hero:
		frame = [0,1,2,1][int(clock*3)%4]
	if u==current and phase=="walk":
		var step = minf(elapsed/0.19,path.size()-1.001)
		var a = pos(path[int(step)])
		var b = pos(path[int(step)+1])
		center = a.lerp(b,fmod(step,1))-Vector2(0,5*abs(sin(step*PI)))
		face = 1 if b.x>a.x else -1
		frame = int(step*2)%2
	elif u==current and phase in ["strike","hit"]:
		var progress = elapsed if phase=="strike" else elapsed+0.39
		if progress<.7:
			frame = (3 if progress<.19 else (4 if progress<.47 else 5)) if hero else (1 if progress<.14 else 2)
			if not result.ranged:
				center = center.lerp(pos(target.cell),sin(PI*progress/.7)*.41)
	if phase=="hit" and result.counter and u==target and not u.guard and elapsed<.38:
		face = 1 if pos(current.cell).x>center.x else -1
		frame = 4 if hero else 2
		center = center.lerp(pos(current.cell),.27*sin(PI*elapsed/.38))
	if phase=="hit" and elapsed<.42 and u==(current if result.counter else target):
		tint = Color(1.7,.54,.49) if result.damage else Color(1.3,1.3,1.3)
		frame = 0 if hero else 3
		center.x -= face*12*sin(PI*elapsed/.42)
		if not u.hp:
			tint.a = 1-elapsed/.42
	elif not u.hp:
		return
	var cut
	if hero:
		var r = CUTS[u.art][frame]
		cut = Rect2(r[0],r[1],r[2],r[3])
	else:
		var col = [0,302,605,985,1254]
		var row = [0,312,634,938,1254]
		cut = Rect2(col[frame],row[u.art-2],col[frame+1]-col[frame],row[u.art-1]-row[u.art-2])
	var size_factor = [.284,.344,.39,.39,.4,.4][u.art]
	if u.serial==9:
		size_factor = .48
		tint *= Color(1.2,.86,.7)
	draw_set_transform(center,0,Vector2(1,.35))
	draw_circle(Vector2.ZERO,40,Color("00000088"))
	draw_set_transform(center.round(),0,Vector2(face,1)*size_factor)
	var offset = 0 if hero else 10
	draw_texture_rect_region(ART[u.art] if hero else TROOPS,Rect2(-cut.size.x/2,-cut.size.y+offset,cut.size.x,cut.size.y),cut,tint)
	draw_set_transform(Vector2.ZERO)
	var colour = RED if u.evil else BLUE
	draw_rect(Rect2(center.x-28,center.y+8,56,6),Color("080809"))
	for j in int(u.hp):
		draw_rect(Rect2(center.x-27+j*54/u.w,center.y+9,54/u.w-1,4),colour)
	if u.guard:
		for r in range(3):
			draw_circle(center-Vector2(0,48),57-r*4,Color(BLUE,.06))
		draw_arc(center-Vector2(0,48),57,0,TAU,42,BLUE,2,true)
	if u==current and phase=="ready" and u.cell.y>0:
		var v = center-Vector2(0,(143 if hero else 121)+sin(clock*4)*3)
		draw_colored_polygon(PackedVector2Array([v+Vector2(-9,-11),v+Vector2(9,-11),v]),GOLD)

func _draw():
	paint_board()
	var count = units.filter(func(u):return u.hp>0 and u.evil).size()
	panel(Rect2(0,10,245,78))
	label(["고갯길의 매복","성문 앞의 전투"][arena],18,40,21,GOLD)
	label("적을 전멸시키세요   %d/6"%(6-count),18,71,17)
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
			var extra = int(current.art==0 and not support_used[0])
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
		panel(Rect2(375,72,530,39))
		label(message,375,99,18,PALE,530)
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
	var nearest = ZERO
	var dist = 58.0
	for c in cells:
		var d = ((p-pos(c))*Vector2(1,1.55)).length()
		if d<dist:
			dist = d
			nearest = c
	var picked = occupant(nearest)
	if not picked:
		for u in units:
			if u.hp>0 and Rect2(pos(u.cell)-Vector2(32,94),Vector2(64,96)).has_point(p):
				picked = u
	if picked and nearest!=focus:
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
