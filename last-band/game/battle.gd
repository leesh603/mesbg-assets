extends Node2D

const FONT = preload("res://Galmuri11-Bold.ttf")
const BG = preload("res://ruins.png")
const ART = [preload("res://prince.png"),preload("res://king.png")]
# Individual bounds keep the lunging blades and capes inside their frames.
const CUTS = [
	[[0,0,512,471],[512,0,512,471],[1024,0,512,471],[0,510,430,474],[430,515,612,466],[1042,510,494,471]],
	[[0,0,512,453],[512,0,512,453],[1024,0,512,453],[0,480,470,477],[470,490,570,467],[1040,490,496,467]]
]
const GOLD = Color("e8bf75")
const INK = Color("0c111bf5")
const PALE = Color("eee7d7")
const BLUE = Color("8bdadf")
const FIRE = Color("ff976b")
const INTENT = ["검격  ·  공격 +1", "철퇴  ·  힘 +2", "빈틈  ·  방어 -2"]
var roster: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://roster.json"))
var fighters = [roster.imrahil, roster.witchking_foot_mace]
var team = ["boromir","orc_captain"]
var hp = [0,0]
var side = -1
var page = 0
var choices = []
var turn = 1
var might = 0
var cooldown = 0
var clock = 0.0
var phase = -1.0
var attacker = 0
var damage = 0
var blocked = false
var report = ""
var outcome = ""
var audio = AudioStreamPlayer.new()

func _ready():
	add_child(audio)
	reset()

func reset():
	hp = [fighters[0].w, fighters[1].w]
	might = fighters[0].m
	turn = 1
	cooldown = 0
	report = "결투에서 이기면 공격 횟수만큼 부상 주사위를 굴립니다"
	outcome = ""

func dice(count):
	var rolls = []
	for i in count:
		rolls.append(randi_range(1,6))
	rolls.sort()
	rolls.reverse()
	return rolls

func winner(left, right, f, enemy_f):
	if left != right:
		return int(right > left)
	if f != enemy_f:
		return int(enemy_f > f)
	return randi_range(0,1)

# The duel uses S4–6 against D4–6. Shielding wins space but cannot wound.
func resolve(action):
	var intent = (turn-1)%3
	var guard = action == 1
	var hero = fighters[0]
	var king = fighters[1]
	var left = dice(hero.a * (2 if guard else 1))
	var right = dice(king.a + int(intent == 0))
	var fight = hero.f
	var support = ""
	var enemy_f = king.f
	if action == 2:
		if might == 0:
			return
		if left[0] < 6:
			might -= 1
			left[0] += 1
	if action == 3:
		if cooldown > 0:
			return
		var ally = roster[team[0]]
		left.append_array(dice(1))
		fight = max(fight,ally.f)
		cooldown = 3
		support = ally.name + " 지원   "
	if intent == 1:
		right.append_array(dice(1))
		enemy_f = max(enemy_f,roster[team[1]].f)
		support += roster[team[1]].name + " 지원   "
	attacker = winner(left.max(), right.max(), fight, enemy_f)
	var strength = fighters[attacker].s + (2 if attacker == 1 and intent == 1 else 0)
	var defence = fighters[1-attacker].d - (2 if attacker == 0 and intent == 2 else 0)
	var target = clampi(4 + ceili(float(defence-strength)/2.0),3,6)
	var strikes = dice(fighters[attacker].a)
	damage = 0
	for roll in strikes:
		damage += int(roll >= target)
	var result = "부상 %d+  %s   피해 %d" % [target,strikes,damage]
	blocked = guard and attacker == 0
	if blocked:
		damage = 0
		result = "방패로 막음"
	report = "%s결투 %d 대 %d   ·   %s 승   ·   %s" % [support,left.max(),right.max(),fighters[attacker].name,result]
	phase = 0.0
	sound(preload("res://dice_roll.wav"))

func sound(stream):
	audio.stream = stream
	audio.play()

func _process(delta):
	clock += delta
	if phase >= 0:
		var previous = phase
		phase += delta
		if previous < 0.4 and phase >= 0.4:
			hp[1-attacker] = maxi(0,hp[1-attacker]-damage)
			sound(preload("res://sword_flesh.wav") if damage else preload("res://sword_parry.wav"))
		if phase >= 1.05:
			phase = -1
			if hp.min() == 0:
				outcome = "승리" if hp[1] == 0 else "패배"
			else:
				turn += 1
				cooldown = maxi(0,cooldown-1)
	queue_redraw()

func label(text,x,y,size=24,color=PALE,width=0):
	draw_string(FONT,Vector2(x,y),str(text),HORIZONTAL_ALIGNMENT_CENTER if width else HORIZONTAL_ALIGNMENT_LEFT,width if width else -1,size,color)

func panel(rect,edge=Color("685d4b"),fill=INK):
	draw_rect(rect,fill)
	draw_rect(rect,edge,false,2)

func actor(i):
	var x = [388,892][i]
	var frame = [0,1,2,1][int(clock*4+i)%4]
	var shade = Color.WHITE
	var scale_factor = [0.78,0.96][i]
	if phase >= 0 and (1 if blocked else attacker) == i:
		var advance = smoothstep(0.17,0.42,phase) - smoothstep(0.69,1.03,phase)
		x += (1-2*i)*advance*277
		if phase < 0.4:
			frame = 3
		elif phase < 0.57:
			frame = 4
		elif phase < 0.86:
			frame = 5
	elif phase >= 0.4 and phase < 0.75:
		x += (2*i-1)*sin((phase-0.4)*PI/0.35)*34
		if damage:
			shade = Color(2,0.55,0.45)
	if hp[i] == 0 and phase < 0:
		return
	var cut = CUTS[i][frame]
	draw_set_transform(Vector2(x,494),0,Vector2(1,0.135))
	draw_circle(Vector2.ZERO,154,Color("000000a0"))
	draw_set_transform(Vector2(round(x),490),0,Vector2(1-2*i,1)*scale_factor)
	draw_texture_rect_region(ART[i],Rect2(-cut[2]/2.0,-cut[3],cut[2],cut[3]),Rect2(cut[0],cut[1],cut[2],cut[3]),shade)
	draw_set_transform(Vector2.ZERO)
	if phase >= 0.4 and phase < 0.94 and attacker != i:
		label("−%d"%damage if damage else "방어",x-90,230-int(phase*100),44,FIRE if damage else GOLD,180)

func _draw():
	draw_texture_rect(BG,Rect2(0,0,1280,720),false,Color(.77,.81,.9))
	for j in 44:
		var p = Vector2(fmod(j*337+clock*17,1280),510-fmod(j*83+clock*(15+j%11),440))
		draw_rect(Rect2(p,Vector2(3,3)),Color(1,.65,.28,.48))
	actor(1-attacker)
	actor(attacker)
	for i in 2:
		var unit = fighters[i]
		var x = [34,834][i]
		var tint = [BLUE,FIRE][i]
		panel(Rect2(x,20,412,90),tint)
		label(unit.name,x+18,56,27,tint)
		label("생명 %d / %d"%[hp[i],unit.w],x+275,54,20)
		for j in unit.w:
			draw_rect(Rect2(x+18+j*126,66,122,7),tint if j<hp[i] else Color("383848"))
		label("전투 %d      힘 %d      방어 %d      공격 %d"%[unit.f,unit.s,unit.d,unit.a],x+18,99,19)
	panel(Rect2(504,0,272,73),GOLD)
	label("LAST WAR BAND",504,26,19,GOLD,272)
	label("제 %02d 턴"%turn if not outcome else outcome,504,59,24,PALE,272)
	draw_rect(Rect2(0,512,1280,208),INK)
	draw_line(Vector2(0,512),Vector2(1280,512),GOLD,2)
	label(report,10,546,mini(22, int(1220.0/maxi(report.length(),1))),PALE,1260)
	if outcome:
		panel(Rect2(450,580,380,98),GOLD)
		label("다시 결투",450,640,30,GOLD,380)
	elif phase < 0:
		label("지원 명단  ·  "+roster[team[0]].name,42,584,mini(21,int(600.0/(10+roster[team[0]].name.length()))),BLUE)
		label("적의 예고  ·  "+INTENT[(turn-1)%3],745,584,21,FIRE,495)
		var tips = ["기본 결투","주사위 2배 · 반격 불가","최고 눈 +1 · 잔여 %d"%might,"결투 주사위 +1" if not cooldown else "%d턴 후 사용"%cooldown]
		for i in 4:
			var x = 40+i*302
			var disabled = (i==2 and not might) or (i==3 and cooldown>0)
			var tint = Color("737988") if disabled else GOLD
			panel(Rect2(x,603,292,97),tint,Color("2e2924") if i==0 else Color("171e29"))
			label(["검격","방패 방어","위력 사용","지원 요청"][i],x,644,27,tint,292)
			label(tips[i],x,680,19,PALE,292)
	if side != -1:
		draw_roster()

func choose(i):
	side = i
	page = 0
	choices.clear()
	for id in roster:
		if roster[id].side == ["good","evil"][side] and roster[id] != fighters[i]:
			choices.append(id)

func draw_roster():
	draw_rect(Rect2(0,0,1280,720),Color("070a10ee"))
	label("지원 명단   /   전투력이 높은 아군이 동점 판정에 참여합니다",60,66,23,GOLD)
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

func _input(event):
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or phase >= 0:
		return
	var p = event.position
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
	elif outcome:
		if Rect2(450,580,380,98).has_point(p):
			reset()
	elif Rect2(40,603,1208,97).has_point(p):
		resolve(int((p.x-40)/302))
	elif Rect2(30,550,600,52).has_point(p):
		choose(0)
