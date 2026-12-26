extends Node2D

const FONT = preload("res://Galmuri11-Bold.ttf")
const BAND = preload("res://band.png")
const BOARD = Vector2i(17,11)
const PITCH = Vector2(66,42)
const ORIGIN = Vector2(95,163)
const FRAME = Vector2(160,120)
const FOOT = Vector2(80,114)
const PORTRAITS = preload("res://portraits.png")
const HEIGHTS = [75,85,70,70,65,67,87,75,96,60,75,83,95,90,80,96,84,70,75]
const WALK = [1,7]
const SWING = [0,4,5,5,5,5,2,2,2,6,6,6,6,4,0,0]
const SHOOT = [5,5,2,2,6,6,6,6,6,6,6,4,4,0,0,0]
const GOLD = Color("e8bf75")
const INK = Color("090b10de")
const PALE = Color("eee7d7")
const BLUE = Color("8bdadf")
const MAPS = [preload("res://forest.png"),preload("res://gate.png")]
const RED = Color("f27b64")
const GREEN = Color("a6df83")
const FX = preload("res://effects.gd")
const RULES = preload("res://rules.gd")
const ZERO = Vector2i(-99,-99)
# IDs in sprite and portrait atlas order, independent of deployment.
const SHOWCASE = [
	"imrahil","witchking_foot_mace","warrior_minas_tirith","gondor_archer",
	"orc_sword","orc_archer","orc_captain","glorfindel_foot","glorfindel_mounted",
	"moria_goblin","uruk_berserker","warg_rider","war_troll",
	"cave_troll","saruman","rohan_rider","theoden_foot","rohan_swordshield","uruk_swordshield"
]
const MOUNTED = 8
const COMMANDERS = [7,MOUNTED,0]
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
var intent = -1
var run = preload("res://expedition.gd").new()
const TOKENS = preload("res://expedition/units.webp")
var field = preload("res://field_view.gd").new()
var hud = preload("res://hud.gd").new()

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(audio)
	hud.g = self
	hud.top_level = true
	add_child(hud)
	for y in BOARD.y:
		for x in BOARD.x:
			cells.append(Vector2i(x,y))
	reset()
	run.setup(self)
	update_view()

func can_deploy():
	return not gallery_home and not run.active and run.faction<0 and cycle==1 and index==0 and phase=="ready" and ap==6 and not auto and not outcome

func deploy(art):
	if art not in COMMANDERS or not can_deploy():
		return
	commander = art
	if team[0]==SHOWCASE[art]:
		team[0] = "boromir"
	reset()
	showcase_index = -1

func make_unit(id,cell):
	var u = roster[id].duplicate()
	u.id = id
	u.cell = cell
	u.art = SHOWCASE.find(id)
	u.token = u.art<0
	u.hp = int(u.w)
	u.evil = u.side=="evil"
	u.caster = u.art==14
	u.charge = false
	u.bow = u.shootRange>0 or u.caster
	if u.caster:
		u.shootRange = 800
		u.shootValue = 4
	u.reach = clampi(roundi(u.shootRange/160.0),3,8) if u.bow else 1
	u.budget = clampi(roundi(u.move/45.0),5,9) if run.active or run.faction>=0 else 6
	u.guard = false
	u.facing = -1 if u.evil else 1
	u.serial = units.size()
	u.leader = false
	u.rank = 0
	u.relics = []
	u.first_shot = true
	u.first_strike = true
	u.ward_used = false
	u.kills = 0
	u.moved = false
	units.append(u)
	return u

func reset():
	run.active = false
	run.faction = -1
	run.screen = ""
	team = ["boromir","orc_captain"]
	units.clear()
	for entry in FORMATION:
		var art = commander if units.is_empty() else entry[0]
		make_unit(SHOWCASE[art],Vector2i(entry[1],entry[2]))
	prepare()

func prepare():
	field.reset()
	side = -1
	showcase_index = -1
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
	current.charge = false
	if current.caster and current.will<=0:
		current.bow = false
		current.reach = 1
	current.moved = false
	ap = current.budget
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
	intent = -1

func next_turn():
	for i in units.size()+1:
		index = (index+1)%units.size()
		if index == 0:
			if run.active:
				run.round_end()
				if outcome:
					return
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
		if RULES.distance(c,enemy.cell) <= current.reach:
			if paths[c].size()<best:
				best = paths[c].size()
				route = paths[c]
	return best

func move_to(steps):
	current.moved = true
	if "mounted" in current.traits and steps.size()>=3:
		current.charge = true
		sound(preload("res://cavalry_charge.wav"))
	path = [current.cell]+steps
	phase = "walk"
	elapsed = 0
	ap -= steps.size()

func strike():
	var extra = 0
	var faction = int(current.evil)
	if boost:
		current.m -= 1
	if (current.serial==0 or current.leader or current.art==1) and not support_used[faction]:
		support_used[faction] = true
		extra = 1
	result = RULES.attack(current,target,boost,extra,roster[team[faction]].f)
	if current.caster and result.ranged:
		current.will-=1
	current.facing = 1 if pos(target.cell).x>pos(current.cell).x else -1
	phase = "strike"
	elapsed = 0
	ap -= 3
	if current.caster and result.ranged:
		sound(preload("res://cast.wav"))
	else:
		sound(preload("res://arrow_release.wav") if result.ranged else preload("res://dice_roll.wav"))

func sound(stream):
	if not run.state.get("sound",true):
		return
	audio.stream = stream
	audio.play()

func note(text):
	message = text
	timer = 2.15

func check_end():
	if run.active:
		run.check()
		return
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
			var reach = current.reach
			var steps = paths[c].size()
			var score = maxi(0,d-reach)*20+steps+u.hp*0.4
			if run.active and run.job.mission=="commander" and u.leader and not current.evil:
				score-=26 if current.bow else 10
			if run.active and c in run.warning and not current.evil:
				score+=70
			if steps+3>ap:
				score += 10
			if score<best:
				best = score
				target = u
				best_path = paths[c]
	if run.active and run.job.mission=="defense" and current.evil and not current.bow:
		var objective = run.marked[0]
		if RULES.distance(current.cell,objective)>1 and best>10:
			var shortest = RULES.distance(current.cell,objective)
			for c in paths:
				var d = RULES.distance(c,objective)
				if d<shortest:
					shortest = d
					best_path = paths[c]
	boost = current.m>0
	if best_path.size()>0:
		if best_path.size()+3>ap or RULES.distance(best_path.back(),target.cell)>current.reach:
			target = null
		move_to(best_path)
	elif target and ap>=3 and RULES.distance(current.cell,target.cell)<=current.reach:
		strike()
	else:
		current.guard = ap>=2
		next_turn()

func can_zoom():
	return run.screen in ["","deploy"] and not outcome and side<0 and showcase_index<0

func update_view():
	hud.measure(field.orient(get_viewport_rect().size))
	hud.transform = field.layout
	transform = field.layout if showcase_index>=0 else field.layout*field.camera

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and field:
		field.cancel()

func _process(delta):
	clock += delta
	update_view()
	queue_redraw()
	hud.queue_redraw()
	if run.screen or outcome or side>=0 or showcase_index>=0:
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
				if run.active:
					run.check()
					if outcome:
						return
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
				if victim.hp==0:
					var killer = target if result.counter else current
					killer.kills+=1
				if result.damage>1:
					sound(preload("res://critical_hit.wav"))
				elif not result.damage and not result.missed:
					sound(preload("res://sword_parry.wav"))
				elif result.ranged and not current.caster and not result.missed:
					sound(preload("res://arrow_impact.wav"))
				elif not result.ranged:
					sound(preload("res://axe_hit.wav") if current.art in [12,13] else preload("res://sword_flesh.wav"))
				note("%s\n%s"%[result.verb,"피해 %d"%result.damage if result.damage else "피해 없음"])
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
		if roster[id].side==units[side].side and id!=units[side].id:
			choices.append(id)

func hex(c,tint,alpha,border,width=1.0):
	var poly = PackedVector2Array()
	for j in 6:
		poly.append(pos(c)+Vector2(PITCH.x/sqrt(3.0),PITCH.y*2/3)*Vector2.from_angle(PI/6+j*PI/3))
	if alpha:
		draw_colored_polygon(poly,Color(tint,alpha))
	poly.append(poly[0])
	draw_polyline(poly,Color(tint,border),width,true)

func paint_board():
	var ground = run.map if run.active or run.faction>=0 else MAPS[arena]
	var wide = maxf(hud.R-hud.L,(hud.B-hud.T)*ground.get_width()/ground.get_height())
	wide /= minf(field.magnification,1.0)
	var tall = wide*ground.get_height()/ground.get_width()
	draw_texture_rect(ground,Rect2(640-wide/2,360-tall/2,wide,tall),false,Color(.54,.55,.60) if run.active or run.faction>=0 else Color(.92,.93,1))
	for c in cells:
		hex(c,PALE,0,.038)
	if run.active:
		if run.job.mission in ["defense","hold","rescue","escort"]:
			for c in RULES.neighbours(run.marked[0]):
				if c in cells:
					hex(c,GOLD,.12,.56,1.5)
		for c in run.marked:
			hex(c,GOLD,.22,.84,2)
			if run.job.mission in run.PROPS and not occupant(c):
				var point = pos(c)
				draw_texture_rect(run.PROPS[run.job.mission],Rect2(point.x-34,point.y-57,68,68),false)
		for c in run.warning:
			if c in cells:
				hex(c,RED,.42,.96,3)
	if run.screen=="deploy":
		for c in cells:
			if c.x<=5 and c!=run.cart:
				hex(c,BLUE,.08,.36)
	if run.screen!="deploy" and phase == "ready" and not current.evil and not auto:
		for c in paths:
			var tint = GREEN if paths[c].size()<=ap-3 else PALE
			var loud = 5 if intent==0 else 1 # the move button lights up reachable ground
			hex(c,tint,(.035 if tint==GREEN else .008)*loud,.055*loud)
		for c in route:
			hex(c,GOLD,0.22,0.9,2)
		for u in units:
			if u.hp>0 and u.evil and RULES.distance(u.cell,current.cell)<=current.reach and ap>=3:
				hex(u.cell,RED,.30 if intent==1 else .12,1 if intent==1 else .62,3 if intent==1 else 2)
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
	Color("cf9f78"), Color("d0ab79"), Color("d38261"), Color("f4d895"), Color("ffe3a0"),
	Color("d39152"),Color("fe6842"),Color("cea772"),Color("ffbd81"),
	Color("d6c8ab"),Color("8ae5ff"),Color("87dca7"),Color("efc76f"),Color("95d1a6"),Color("e38b69")]

func pixel_streak(a:Vector2, b:Vector2, color:Color, width=2):
	var steps = maxi(1,ceili(a.distance_to(b)*.5))
	for i in steps+1:
		var p = a.lerp(b,float(i)/steps)
		draw_rect(Rect2((p*.5).round()*2,Vector2.ONE*width),color)

func combat_fx():
	var src = pos(current.cell)-Vector2(0,height(current)*.52)
	var dst = pos(target.cell)-Vector2(0,height(target)*.52)
	var t = elapsed if phase=="strike" else CONTACT+elapsed
	if current.caster and result.ranged:
		FX.spell(self,src,dst,t)
	else:
		swing_fx(src,dst,t,current.art,result.ranged)
	if phase!="hit":
		return
	var hit = src if result.counter else dst
	FX.impact(self,hit,current if result.counter else target)
	var text = "-%d"%result.damage if result.damage else ("빗나감" if result.missed else "방어")
	label(text,hit.x-54,hit.y-32-elapsed*38,24,Color.BLACK,110)
	label(text,hit.x-55,hit.y-34-elapsed*38,24,RED if result.damage else PALE,110)


func fx_color(art):
	return PALE if art<0 else TRAIL[art]

func swing_fx(src,dst,t,art,ranged):
	var color = fx_color(art)
	var dir = src.direction_to(dst)
	if art==14 and ranged:
		FX.spell(self,src,dst,t)
		return
	if ranged:
		if t>=.18 and t<CONTACT:
			var p = src.lerp(dst,(t-.18)/.21)
			var ortho = dir.orthogonal()
			pixel_streak(p-dir*24,p,color)
			pixel_streak(p-dir*4,p,PALE)
			for side in [-1,1]:
				pixel_streak(p-dir*25+ortho*side*3,p-dir*19,PALE)
	elif art in [11,15] and t>=.24 and t<.56:
		var f = clampf((t-.24)/.15,0,1)
		var tip = src.lerp(dst,f)
		for j in [-1,0,1]:
			var p = tip+dir.orthogonal()*j*6
			pixel_streak(p-dir*(28-abs(j)*9),p,Color(FX.WHITE if j==0 else color,1-smoothstep(.39,.56,t)),3)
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

func pose(art, frame, center, face, tint, zoom=1):
	draw_set_transform(center.round(),0,Vector2(face,1)*zoom)
	draw_texture_rect_region(BAND,Rect2(-FOOT,FRAME),Rect2(Vector2(frame,art)*FRAME,FRAME),tint)
	draw_set_transform(Vector2.ZERO)

# Hold the anticipation on a heavy weapon. Contact still lands on the
# same simulation tick for every weapon, independent of playback speed.
func attack_frame(art,t,ranged):
	if art in [12,13]:
		return 5 if t<.31 else (2 if t<.47 else (6 if t<.74 else 0))
	if art in [11,15]:
		return 5 if t<.23 else (2 if t<.50 else (6 if t<.64 else 0))
	if art==14:
		return 5 if t<.17 else (2 if t<.55 else (6 if t<.68 else 0))
	return (SHOOT if ranged else SWING)[clampi(int(t*20),0,15)]

func lunge(t):
	return .19*smoothstep(.24,.38,t)-.19*smoothstep(.50,.75,t)-.13*sin(PI*clampf(t/.26,0,1))

func token_rect(u):
	return Rect2(int(u.slot)%24*128,floori(u.slot/24.0)*128,128,128)

func height(u):
	return clampi(74+int((u.mm-25)*.8),68,112) if u.token else HEIGHTS[u.art]

func actor(u):
	var center = pos(u.cell)
	var face = u.facing
	var frame = 4 if u.guard else 0
	var shadow = center
	var tint = Color.WHITE
	if u==current and phase=="walk":
		var step = minf(elapsed/0.19,path.size()-1.001)
		var a = pos(path[int(step)])
		var b = pos(path[int(step)+1])
		shadow = a.lerp(b,fmod(step,1))
		center = shadow-Vector2(0,2*abs(sin(step*PI)))
		FX.walk(self,shadow,1 if b.x>a.x else -1,step,u.mm>=40)
		face = 1 if b.x>a.x else -1
		frame = WALK[int(step*2)%2] if u.art not in [12,13] else WALK[int(step*1.5)%2]
	elif u==current and phase in ["strike","hit"]:
		var t = elapsed if phase=="strike" else elapsed+CONTACT
		frame = attack_frame(u.art,t,result.ranged)
		if not result.ranged:
			center = center.lerp(pos(target.cell),lunge(t)*(1.65 if u.charge else 1.0))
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
	draw_circle(Vector2.ZERO,clampf(u.mm*.82,23,41),Color("00000088"))
	draw_set_transform(Vector2.ZERO)
	if u.token:
		var h = height(u)
		draw_texture_rect_region(TOKENS,Rect2(center.x-h/2.0,center.y-h,h,h),token_rect(u),tint)
	else:
		pose(u.art,frame,center,face,tint)
	if u.leader:
		hud_bar(Rect2(center.x-18,center.y+14,36,3),1,1,GOLD)
	if frame==0 and u.art==1:
		for j in 4:
			var age = fmod(clock*1.6+j*.25,1.0)
			var ember = center+Vector2(face*(-17+j*5+sin(age*5+j)*2),-32-age*12+j*7)
			draw_rect(Rect2(ember.round(),Vector2(2,2)),Color(TRAIL[1],1.0-age))
	var colour = RED if u.evil else BLUE
	hud_bar(Rect2(center.x-20,center.y+6,40,5),u.hp,u.w,colour)
	if u.guard:
		var radius = 51 if u.art==MOUNTED else 39
		var pivot = center-Vector2(0,radius-7)
		for r in range(3):
			draw_circle(pivot,radius-r*3,Color(BLUE,.06))
		draw_arc(pivot,radius,0,TAU,42,BLUE,2,true)
	if u==current and phase=="ready":
		var v = center-Vector2(0,(height(u)+6)+sin(clock*4)*2)
		draw_colored_polygon(PackedVector2Array([v+Vector2(-7,-9),v+Vector2(7,-9),v]),GOLD)

func hud_bar(r,hp,most,color):
	draw_rect(r.grow(2),Color("060504"))
	var w = (r.size.x-(most-1)*2)/most
	for j in int(most):
		draw_rect(Rect2(r.position.x+j*(w+2),r.position.y,w,r.size.y),color if j<hp else Color("4a3a31"))

func _draw():
	if run.screen in ["camp","hire","leader","member","new","settings","factions","relics"]:
		return
	if showcase_index>=0:
		draw_stage()
		return
	paint_board()

func confirm():
	if target:
		if cost_to(target)+3>ap:
			note("행동점 부족")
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
	field.input(event,self,can_zoom())

func tap(p):
	if can_zoom() and field.button(p,hud.R):
		return
	if run.screen:
		hud.menu.press(p)
		return
	if showcase_index>=0:
		stage_input(p)
		return
	if outcome:
		if run.active:
			if Rect2(392,366,495,76).has_point(p):
				if p.x<640 and run.state.cleared<70:
					run.refresh()
					run.start()
				else:
					run.camp()
			return
		if Rect2(392,366,495,76).has_point(p):
			if p.x>640:
				run.camp()
			elif run.faction>=0:
				run.screen = "factions"
			else:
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
	if hud.press(p) or phase!="ready" or current.evil or auto:
		return
	p = field.board_point(p)
	var nearest = cell_at(p)
	var picked = occupant(nearest)
	if not picked and nearest!=focus and (nearest==ZERO or pos(nearest).distance_to(p)>13):
		for u in units:
			var extent = Vector2(32,height(u)) if u.art==MOUNTED or u.token else Vector2(18,60)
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
			note("이동 불가")

# Normalized hex coordinates keep touch selection aligned with the sloped edges.
func cell_at(point):
	for c in cells:
		var d = (point-pos(c)).abs()/PITCH
		if d.x<=0.5 and d.y+d.x*2.0/3.0<=2.0/3.0:
			return c
	return ZERO

# The inspection stage uses the same atlas, attack timeline and effects as combat.
const STRIP = Rect2(32,548,1216,140)
const SLOT = 64
const LEADERS = Rect2(208,548,864,156)
const LEADER_SLOT = 288
var picking_commander = false
var showcase_index = -1
var showcase_start = 0.0
var gallery_home = false
var pose_idx = -1
var compare = false
const POSES = [0,1,7,4,5,2,6,3]
const CAPTIONS = ["대기","이동 I","이동 II","방어","준비","타격","회수","피격"]
const TOOLS = Rect2(895,460,328,64)
const PAIR = Rect2(58,460,234,64)

func open_stage(art,picking,home=false):
	gallery_home = home
	pose_idx = -1
	compare = false
	picking_commander = picking
	showcase_index = art
	showcase_start = clock

func stage_input(p):
	if Rect2(1070,32,153,64).has_point(p):
		showcase_index = -1
		if gallery_home:
			gallery_home = false
			run.camp()
	elif TOOLS.has_point(p):
		var action = int((p.x-TOOLS.position.x)/(TOOLS.size.x/3.0))
		if action==1:
			pose_idx = -1 if pose_idx>=0 else 0
		else:
			pose_idx = posmod(maxi(0,pose_idx)+action-1,POSES.size())
	elif PAIR.has_point(p):
		compare = not compare
		if compare and pose_idx<0:
			pose_idx = 0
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
	var bow = art in [3,5,14]
	var zoom = 3 if HEIGHTS[art]>84 else 4
	var loop = fmod(clock-showcase_start,4.4)
	var screen = Rect2(hud.L,hud.T,hud.R-hud.L,hud.B-hud.T)
	draw_texture_rect_region(MAPS[arena],screen,Rect2(264,200,960,960*screen.size.y/screen.size.x),Color(.57,.63,.76))
	draw_rect(screen,Color("0b101a55"))
	draw_rect(Rect2(hud.L,538,screen.size.x,hud.B-538),Color("0b101aee"))
	draw_line(Vector2(hud.L,538),Vector2(hud.R,538),Color("806541"),2)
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
	if loop>=.64 and loop<1.75:
		state = "이동"
		var stride = (loop-.64)*4.5
		frame = WALK[int(stride*2)%2]
		v.y -= 7*abs(sin(PI*stride))
		v.x += 32*stride
	elif t>=0 and t<.80:
		state = "마법" if art==14 else ("사격" if bow else "공격")
		frame = attack_frame(art,t,bow)
		v.x += 160 if bow else 160+lunge(t)*360
	elif loop>=2.55 and loop<3.23:
		state = "방어"
		frame = 4
		v.x += 160
	elif loop>=3.23 and loop<3.65:
		state = "피격"
		frame = 3
		v.x += 160-56*sin((loop-3.23)*PI/.42)
	elif loop>=3.65:
		v.x += 160*(1-smoothstep(3.65,4.4,loop))
		frame = 1 if loop<4.12 else 0
	v.x -= 124
	if pose_idx>=0:
		frame = POSES[pose_idx]
		state = "%s   %d/8"%[CAPTIONS[pose_idx],pose_idx+1]
		v = Vector2(640,455)
	if compare:
		var ref = MOUNTED if art in [MOUNTED,11,15] else 7
		if art==ref:
			ref = 15 if art==MOUNTED else 10
		zoom = 3
		v.x+=214
		var ref_pos = Vector2(v.x-452,v.y)
		draw_set_transform(Vector2(ref_pos.x,455),0,Vector2(1,.18))
		draw_circle(Vector2.ZERO,96,Color("000000ad"))
		draw_set_transform(Vector2.ZERO)
		pose(ref,frame,ref_pos,1,Color.WHITE,zoom)
		label(roster[SHOWCASE[ref]].name,252,128,21,GOLD,300)
		label(unit.name,707,128,21,PALE,300)
	draw_set_transform(Vector2(v.x,455),0,Vector2(1,.18))
	draw_circle(Vector2.ZERO,111 if art==MOUNTED else 102,Color("000000ad"))
	draw_set_transform(Vector2.ZERO)
	pose(art,frame,v,1,Color.WHITE,zoom)
	if pose_idx<0 and t>=0 and t<.56:
		draw_set_transform(Vector2(v.x,v.y-HEIGHTS[art]*zoom*.50),0,Vector2(zoom,zoom))
		swing_fx(Vector2.ZERO,Vector2(140 if bow else 69,0),t,art,bow)
		draw_set_transform(Vector2.ZERO)
	panel(PAIR,GOLD if compare else Color("685d4b"))
	label("단독 보기" if compare else "나란히 보기",PAIR.position.x,500,22,GOLD,PAIR.size.x)
	for i in 3:
		var w = TOOLS.size.x/3.0
		var x = TOOLS.position.x+i*w
		panel(Rect2(x,460,w-4,64))
		label(["이전","재생" if pose_idx>=0 else "정지","다음"][i],x,500,22,PALE,w-4)
	label(state,0,505,22,GOLD,1280)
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
			panel(Rect2(x-31,554,62,133),GOLD,Color("382e24"))
		pose(j,0,Vector2(x,651),1,Color.WHITE,minf(1.0,61.0/HEIGHTS[j]))
		draw_line(Vector2(x-23,668),Vector2(x+23,668),RED if u.side=="evil" else BLUE,3)
