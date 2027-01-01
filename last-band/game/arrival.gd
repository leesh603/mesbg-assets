extends RefCounted
# Storyboard, captions and cue points from the original Web game.
const RING=preload("res://arrivals/sauron-ring-sheet.png")
const OMEN=preload("res://arrivals/boss_dark_omen.wav")
const BEAT=preload("res://arrivals/boss_fell_wing.wav")
const SHRIEK=preload("res://arrivals/boss_nazgul_shriek.wav")
const SEAL=preload("res://arrivals/boss_ring_seal.wav")
const LANDING=1.46
const DRAGONS=["smaug","ancalagon","glaurung"]
const TITLES={
	"nazgul_sword":"THE NINE","witchking_foot":"THE NINE","lurtz":"LURTZ","shelob":"SHELOB","balrog":"BALROG",
	"sauron":"SAURON","witchking_fellbeast":"THE WITCH KING","smaug":"SMAUG",
	"war_troll":"WAR TROLL","saruman":"SARUMAN","mouth_of_sauron":"MOUTH OF SAURON",
	"goblin_king":"THE GOBLIN KING","azog":"AZOG","glaurung":"GLAURUNG",
	"carcharoth":"CARCHAROTH","ungoliant":"UNGOLIANT","gothmog_balrog":"GOTHMOG",
	"ancalagon":"ANCALAGON","morgoth":"MORGOTH"
}
var id=""
var elapsed=0.0
var duration=0.0
var cues=[]
var still=false

func start(g):
	id=g.run.job.boss
	if not id:return
	g.field.cancel()
	g.hud.touch=null
	elapsed=0
	still=not g.run.state.get("shake",true)
	duration=3.1
	cues=[[0,OMEN,-8]]
	match id:
		"nazgul_sword","witchking_foot":cues.append([.64,SHRIEK,-9])
		"sauron":
			duration=4.15
			cues.append([1.24,SEAL,-5])
		"witchking_fellbeast":
			duration=4.25
			cues.append([0,BEAT,-6])
			cues.append([1.05,SHRIEK,-9])
		"smaug","glaurung","ancalagon":
			duration=3.9
			if id!="glaurung":cues.append([.1,BEAT,-5])
			cues.append([.85,preload("res://kindle.wav"),-6])
			cues.append([1.32,preload("res://breach.wav"),-8])
		_:
			cues.append([.58,preload("res://monster_hit.wav") if g.run.boss.mm>=50 else preload("res://sword_swing.wav"),-9])

func finish(g):
	id=""
	cues.clear()
	g.run.curtain=g.clock-2.61
	g.hud.last_screen=""
	g.hud.wiped=-9.0
	g.hud.queue_redraw()
	g.field.cancel()
	for v in g.voices:
		if v.playing and v.stream and v.stream.resource_path.begins_with("res://arrivals/"):v.stop()

func step(g,dt):
	if g.outcome or g.run.screen or not g.run.active or not g.run.boss:
		finish(g)
		return
	elapsed+=minf(dt,.1)*[1.0,1.0,1.32,1.66][clampi(g.speed,1,3)]
	while cues and elapsed>=cues[0][0]:
		var cue=cues.pop_front()
		g.sound(cue[1],cue[2],1,3)
	if elapsed>=duration:finish(g)
	g.hud.queue_redraw()

func frame():
	if id=="sauron":
		if still:return 4
		if elapsed<.72:return 0
		if elapsed>=2.26:return 5
		return mini(4,1+floori((elapsed-.72)/.26))
	if still or elapsed>=LANDING:return 0
	return [1,10,7,10][floori(elapsed*6.0)%4]

# The same flight poses, crown, saddle and burning sword as the battle.
func ride_in(h,open):
	var g=h.g
	var descent=1.0 if still else smoothstep(.0,LANDING,elapsed)
	var shade=1.0 if still else smoothstep(.19,.76,elapsed)
	var land=0.0 if still else clampf((elapsed-LANDING)/.48,0,1)
	var x=310 if still else 310+450*(1-smoothstep(0,.78,elapsed))
	var at=Vector2(x,590-223*(1-descent))
	var zoom=lerpf(2.22,4.52,descent)
	if not still and elapsed<LANDING:at.y+=30*smoothstep(LANDING-.16,LANDING,elapsed)
	var ink=Color(shade,shade,shade,open)
	# Enter as a silhouette behind the titles, settle on the two claws.
	h.draw_set_transform(Vector2(317,589),0,Vector2(1,.16))
	h.draw_circle(Vector2.ZERO,58+74*descent,Color(0,0,0,.6*open*descent))
	if land>0 and land<1:
		h.draw_arc(Vector2.ZERO,50+172*land,0,TAU,64,Color("abdfef",.55*(1-land)),3)
	h.draw_set_transform(Vector2.ZERO)
	g.pose(g.run.boss.art,frame(),at,-1,ink,zoom,0,0,h)

func draw(h):
	var g=h.g
	var r=g.run
	var boss=r.boss
	var t=elapsed
	var cool=id in ["witchking_fellbeast","azog","saruman","ungoliant"]
	var color=Color("abdfef") if cool else (Color("ffb451") if id=="sauron" else Color("ff8245"))
	var enter=smoothstep(0,.45,t)
	var show=1-smoothstep(duration-.32,duration,t)
	var open=enter*show
	var bg=Rect2(h.L,h.T,h.R-h.L,h.B-h.T)
	h.draw_rect(bg,Color("030608",.87*open))
	var ground=Rect2(h.L,74,h.R-h.L,560)
	h.draw_rect(ground,Color(color.darkened(.92),.78*open))
	for i in 16:
		h.draw_circle(Vector2(333,350),340-i*18,Color(color,.017*open))
	for y in [70,634]:
		h.draw_rect(Rect2(640-640*open,y,1280*open,3),Color(color,.78))
		h.draw_rect(Rect2(h.L,y+6,h.R-h.L,1),Color(color,.32*open))
	# Sparks rise in the heat. The cold encounters carry drifting ash.
	for i in 80:
		var p=fmod(i*.618+(0.0 if still else t*(.16 if cool else .24)),1.0)
		var x=h.L+fmod(i*177.0+(0.0 if still else t*34),h.R-h.L)
		var y=88+(p if cool else 1-p)*530
		h.draw_rect(Rect2(x,y,2+i%3,2+i%3),Color(color,open*sin(p*PI)*.62))
	var fly=id in DRAGONS
	var land=smoothstep(.52,1.38,t) if fly else enter
	if fly and not still:
		var sweep=smoothstep(.15,1.35,t)
		for i in 52:
			var x=1600*sweep-295+i*5
			var tall=(65+95*absf(sin(i*2.7)))*sin(PI*sweep)
			h.draw_rect(Rect2(x,628-tall,6,tall),Color(color,.52))
	var pos=Vector2(329,352)
	var slide=0.0 if still else 1-land
	if id=="witchking_fellbeast":
		ride_in(h,open)
	elif id=="sauron":
		var cell=frame()
		var dest=Rect2(pos-Vector2(256+110*slide,256),Vector2(512,512))
		var region=Rect2(cell%3*512,int(cell/3)*512,512,512)
		h.draw_texture_rect_region(RING,dest,region,Color(1,1,1,open))
		if not still and t>1.24 and t<1.85:
			var shock=(t-1.24)/.61
			h.draw_arc(pos+Vector2(92,-71),45+150*shock,0,TAU,64,Color(color,1-shock),3)
	else:
		h.menu.h=h
		h.menu.g=g
		if fly and not still:
			if id!="glaurung" and t<.8:
				g.pose(boss.art,1,Vector2(1500-t*1900,500),-1,Color(0,0,0,.84),3.2,0,0,h)
			pos.y-=slide*410
		h.menu.portrait(boss.id,pos-Vector2(150*slide,0),435,548)
	var x=592
	var w=618
	var info=g.valor.lore.intro.get(id,["적장",""])
	h.write("결전    /    "+info[0],x,161,23,Color(color,open),w)
	h.royal(TITLES.get(id,id.to_upper()),x,228,48,Color("f7e5bd",open),w)
	h.write(r.RING.HOST_NAME if r.job.get("nine",false) else boss.name,x,278,31,Color("fff6e3",open),w)
	h.herald.divider(h,Vector2(x+w/2,308),214*open)
	var line={"witchking_foot":"불을 꺼라. 아홉이 언덕을 오른다.","balrog":"돌다리가 흔들리고 불길이 심연에서 솟는다.","lurtz":"흰 손의 사냥꾼이 활시위를 당긴다.","shelob":"빛을 들어라. 그물 너머에 두 눈이 있다.","witchking_fellbeast":"살아 있는 그 어떤 인간도 나를 막을 수 없다!","sauron":"절대반지의 주인이 돌아왔다.","smaug":"나는 불이요, 나는 죽음이다!"}.get(id,info[1])
	if r.job.get("nine",false):line="불빛 너머로 검은 두건 아홉이 언덕을 오른다."
	var alpha=show*smoothstep(.35,.73,t)
	h.write(line,x,366,h.fit(line,w,25),Color("fff4db",alpha),w)
	var plan=r.lords.book()
	if t>.62:
		h.draw_rect(Rect2(x+4,410,w-8,124),Color("030508ae"))
		h.draw_rect(Rect2(x+4,410,4,124),color)
		h.write("기술    "+"   /   ".join(r.lords.moves()),x,453,21,h.PALE,w)
		var counter="약점    "+plan.weak if plan.weak else r.GOALS[r.job.mission]
		h.write(counter,x,503,h.fit(counter,w-40,23),color,w)
		var gains="   ·   ".join(r.front.lines())
		if gains:h.write(gains,x,584,h.fit(gains,w,19),h.GREEN,w)
	h.write("화면을 눌러 건너뛰기",h.R-326,687,19,h.PALE,280)
	h.draw_rect(Rect2(h.L,637,(h.R-h.L)*t/duration,3),Color("ffe2aa"))

# A shorter, non-blocking cue on each phase change. Use the same action list
# that changed the board, including form changes and weakness adjustments.
static func change_text(acts):
	var parts=[]
	for act in acts:
		match act[0]:
			"a":parts.append("공격 %+d"%act[1])
			"s":parts.append("힘 %+d"%act[1])
			"budget":parts.append("이동 %+d"%act[1])
			"soft":parts.append("사격 방어 -%d"%act[1])
			"adds":parts.append("증원 대기 +%d"%act[1])
			"call":parts.append("소환")
			"fire":parts.append("화염 지대")
			"quake":parts.append("지반 붕괴")
			"become":parts.append("지상전" if act[1]=="witchking_foot_mace" else "와르그 탑승")
			"rule":parts.append("휩쓸기")
			"dread":parts.append("공포")
			"song":parts.append("모리아군 결투 +1")
			"acid":parts.append("산성 피")
			"burn":parts.append("화상")
			"hunger":parts.append("굶주림")
			"foul":parts.append("어둠")
	return "  ·  ".join(parts)

static func rage(h,cut,age):
	var appear=smoothstep(0,.16,age)*(1-smoothstep(1.85,2.1,age))
	var x=h.L+10-410*(1-appear)
	var y=h.B-252
	var bg=Rect2(x,y,394,130)
	var color=Color("ff844b") if cut.stage==1 else Color("ff504e")
	h.plate(bg,color,Color("230f11f7"))
	h.face(cut.unit,Rect2(x+11,y+20,88,88),color)
	h.write("격노   %d / 2"%cut.stage,x+115,y+31,18,color)
	h.write(cut.text,x+115,y+69,h.fit(cut.text,268,27),h.GOLD)
	h.write(cut.detail,x+115,y+104,h.fit(cut.detail,268,18),h.PALE)
	h.draw_rect(Rect2(x,y+127,394*(1-age/2.1),3),color)
