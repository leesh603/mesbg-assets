extends RefCounted
# The great deed of a hero of legend or valour. Each gathers strength in a way of his own and lets it loose in a way of his own:
# who leads the band decides how the band has to fight. It costs nothing, takes no action points and can be gathered again.
# u.epic counts what is gathered; it is an ordinary number on the fighter, so a battle put aside keeps it.
const RULES = preload("res://rules.gd")
const WARD = 7 # how far most of them carry
# hero (by family) -> [name, how it is gathered, how much, what it does, how much, who comes]
const LIST = {
	"aragorn":["북방의 호령","near",3,"drum",3], "aragorn_blackgate":["망자의 길","near",3,"host",3,"dead_soldier"],
	"boromir":["마지막 뿔나팔","crowd",2,"guard",2], "legolas":["셈하는 화살","shot",3,"rain",6], "gimli":["도끼의 합창","kill",2,"blades",3],
	"gandalf":["다리 위의 지팡이","cast",2,"roll",2], "gandalf_white":["닷새째의 빛","round",3,"light",4],
	"glorfindel":["빛의 기수","big",2,"terror",5], "elrond":["브루이넨의 물살","round",3,"flood",3], "galadriel":["황금 숲의 등불","cast",2,"heal",2],
	"gil_galad":["서리의 창","big",2,"stall",3], "thranduil":["겨울 왕의 춤","duel",3,"blades",3], "celeborn":["말로른의 화살","round",3,"rain",5],
	"theoden":["왕의 부름","deed",2,"host",2,"rohan_rider"], "eomer":["에오레드 돌파","ride",2,"dash",6], "theodred":["여울목의 버팀","crowd",2,"roll",2],
	"dunhere":["마지막 질주","loss",1,"dash",5], "eorl_the_young":["북방의 질풍","ride",2,"drum",3], "helm_hammerhand":["눈보라의 유령","kill",2,"terror",5],
	"frealaf":["산성의 역습","wound",1,"again",4], "eomund":["국경 추격","ride",2,"hook",3], "faramir":["이실리엔의 매복","shot",2,"veil",0],
	"imrahil":["백조의 쐐기","ride",2,"host",2,"dol_amroth_knight"], "isildur":["반지를 벤 칼","big",2,"doom",3], "elendil":["서쪽의 맹세","deed",2,"vow",1],
	"earnur":["왕의 도전","duel",2,"hook",3], "arvedui":["북방의 마지막 왕","loss",1,"revive",2], "arathorn":["레인저의 덫","kill",2,"rain",4], "halbarad":["접힌 군기","near",3,"heal",2],
	"beorn":["곰의 분노","wound",2,"quake",1], "beorn_bear":["곰의 분노","wound",2,"quake",2], "grimbeorn":["산길의 주인","kill",2,"roll",2],
	"radagast":["하늘의 벗","cast",2,"host",1,"great_eagle"], "tom_bombadil":["노래하는 숲","round",2,"roll",3], "pallando":["푸른 속삭임","cast",2,"charm",1], "alatar":["푸른 번개","cast",2,"bolt",5],
	"king_of_the_dead":["깨어난 맹세","kill",2,"host",2,"dead_soldier"],
	"thorin":["원정대여 일어서라","loss",1,"revive",2], "dain":["철산의 증원","kill",2,"host",2,"iron_guard"], "dain_boar":["멧돼지 돌파","ride",2,"dash",5], "durin_vi":["크하잣둠의 망치","hold",2,"quake",2],
	"azaghal":["용을 물린 칼","big",2,"doom",4], "nain":["동문의 돌격","kill",2,"dash",4], "thrain":["일곱 반지의 하나","kill",2,"gold",20], "thror":["산 아래의 황금","round",3,"gold",25], "bard":["마지막 한 발","shot",2,"snipe",3],
	"gwaihir":["바람의 군주","kill",2,"fly",3], "landroval":["하늘의 구조","loss",1,"guard",2], "meneldor":["젊은 날개","round",2,"fly",4], "thorondor":["왕의 강하","big",2,"fly",2],
	"feanor":["꺼지지 않는 불","kill",2,"fire",1], "fingolfin":["별 아래의 결투","deed",2,"hook",4], "fingon":["벗을 찾는 하프","loss",1,"heal",3], "turgon":["숨은 도시의 성벽","hold",2,"shield",3],
	"ecthelion":["분수의 영주","wound",2,"flood",3], "maedhros":["왼손의 맹세","wound",2,"vow",1], "finrod_felagund":["대신 받은 상처","wound",1,"shield",4], "celegorm":["사냥개의 주인","kill",2,"host",2,"war_hound"],
	"maglor":["바다의 애가","near",3,"heal",2], "gwindor":["눈물의 돌격","loss",1,"dash",6], "celebrimbor":["반지 장인","deed",2,"fate",1], "earendil":["새벽별의 뱃길","round",3,"light",5],
	"maeglin":["숨은 길","duel",2,"veil",0], "eol":["난 엘모스의 그늘","hold",2,"stall",2], "galdor":["나무 문의 주인","hold",2,"rain",5], "thingol":["회색 망토의 왕","near",3,"shield",3], "melian":["안개의 장막","cast",2,"stall",4],
	"luthien":["잠의 노래","cast",2,"charm",2], "beren":["외팔의 약탈자","duel",2,"fly",3], "turin":["그늘진 운명","loss",1,"vow",2], "tuor":["바다의 부름","round",3,"flood",3],
	"hurin_thalion":["일흔 번의 도끼","crowd",2,"again",5], "huor":["끝까지 선 자","crowd",2,"shield",3],
	"thrydan":["산사람의 봉기","kill",3,"drum",3], "bolg":["북방의 공포","kill",3,"terror",5], "khamul":["동방의 그림자","kill",2,"doom",3], "dark_marshal":["무너진 전열","big",2,"terror",5], "dwimmerlaik":["마른 의지","round",3,"stall",3],
	"shadow_lord":["밤의 장막","round",3,"veil",0], "forsaken":["버려진 자의 손","duel",2,"hook",3], "tainted":["썩은 땅","wound",2,"quake",2], "undying":["죽음 너머","loss",1,"revive",2], "betrayer":["배신의 속삭임","kill",3,"charm",1]
}
const GATHER = {"near":"3칸 내 아군 처치 %d","crowd":"적 2명 교전 %d라운드","shot":"사격 피해 %d회","kill":"처치 %d","cast":"마법 시전 %d회","round":"%d라운드 경과","big":"영웅 · 괴수 타격 %d회",
	"duel":"결투 승리 %d회","deed":"영웅적 행동 %d회","ride":"기마 돌격 %d회","loss":"아군 전사 %d","wound":"받은 상처 %d","hold":"제자리 %d차례"}
const WORK = {"drum":"아군 전원 다음 행동점 +%d","host":"%s %d명 참전","guard":"위급한 아군 곁으로 도약  ·  주변 적 밀침","rain":"7칸 내 적 %d명 사격  ·  부상 4+","blades":"인접한 적 전원 2회 타격  ·  부상 %d+",
	"roll":"3칸 내 적 전원 %d칸 밀침  ·  프론","light":"%d칸 내 적 전원 1턴 마비","terror":"%d칸 내 적 용기 판정  ·  실패 시 마비","flood":"전방 5칸 물살  ·  부상 %d+ · 프론","heal":"4칸 내 아군 상처 +%d  ·  공포 해제",
	"stall":"적 전원 다음 행동점 -%d","dash":"%d칸 돌파  ·  경로의 적 부상 4+ · 프론","again":"행동점 +%d  ·  결투 주사위 +1","hook":"7칸 내 적 영웅을 끌어와 결투 +%d","veil":"아군 전원 은폐  ·  다음 공격 협공",
	"doom":"7칸 내 가장 강한 적 방어 -%d","vow":"전투 종료까지 결투 · 힘 · 공격 +%d  ·  중첩","revive":"전사한 아군 %d명 상처 1로 복귀","quake":"%d칸 내 적 전원 부상 4+  ·  프론","charm":"7칸 내 적 병사 %d명 전향",
	"bolt":"번개 %d연쇄  ·  피해 1","gold":"금화 +%d","snipe":"가장 강한 적 저격  ·  피해 %d","fly":"가장 강한 적 곁으로 강하  ·  2회 타격  ·  부상 %d+","fire":"가까운 적 주변 %d칸 불길  ·  부상 4+","shield":"%d칸 내 아군 피격 부상 6+","fate":"아군 전원 운명 +%d"}
const SHORT = {"drum":"전군 가속","host":"원군 %d명","guard":"아군 구출","rain":"화살비 %d발","blades":"칼바람","roll":"밀쳐내기","light":"마비의 빛","terror":"공포의 함성","flood":"물살","heal":"전군 회복","stall":"적 전체 둔화",
	"dash":"돌파","again":"행동점 +%d","hook":"적장 도발","veil":"전군 은폐","doom":"방어 -%d","vow":"끝없는 강화","revive":"전사자 복귀","quake":"대지 강타","charm":"적병 전향","bolt":"연쇄 번개","gold":"금화 +%d","snipe":"저격","fly":"강하","fire":"불길","shield":"전군 방벽","fate":"운명 +%d"}
const FACE = {"drum":"cheer","host":"horn","guard":"brace","rain":"pin","blades":"sweep","roll":"blast","light":"light","terror":"horn","flood":"blast","heal":"cheer","stall":"stun","dash":"charge","again":"flurry","hook":"pierce","veil":"slip",
	"doom":"rend","vow":"seven","revive":"cheer","quake":"quake","charm":"foresee","bolt":"light","gold":"foresee","snipe":"fatal","fly":"leap","fire":"blast","shield":"bash","fate":"foresee"}
const LOUD = Color("ffcb54")
var g

func key(id): # of a roster entry
	var u = g.roster[id]
	if not u.hero or u.points<100:
		return ""
	for k in [id,id.trim_suffix("_mounted").trim_suffix("_foot"),u.unique,g.run.family(id)]:
		if LIST.has(k):
			return k
	return ""
func info(id): return LIST.get(key(id),[])
func say_what(e): return WORK[e[3]]%[g.roster[e[5]].name,e[4]] if e[3]=="host" else (WORK[e[3]]%e[4] if "%d" in WORK[e[3]] else WORK[e[3]])
func brief(e): return SHORT[e[3]]%e[4] if "%d" in SHORT[e[3]] else SHORT[e[3]]
func how(e): return GATHER[e[1]]%e[2]

func known(u): return g.run.active and u.hero and not u.evil and not u.get("guest",false) and not info(u.id).is_empty()
func full(u): return known(u) and int(u.get("epic",0))>=int(info(u.id)[2])
func can(u): return full(u) and not u.bound and g.phase=="ready" and u==g.current and worth(u)>0
func why(u): return "충전 %d / %d"%[int(u.get("epic",0)),info(u.id)[2]] if not full(u) else ("마비" if u.bound else "대상 없음")

# ---- everybody comes half gathered; whom nobody has led before comes ready, for as long as his first expedition lasts
func led(id): return g.run.state.legacy.get("led",{}).has(key(id))
func fresh(id): return key(id)!="" and (not led(id) or key(id) in g.run.state.get("debut",[]))
func open():
	var s = g.run.state
	for u in g.units:
		if not known(u):
			continue
		var k = key(u.id)
		if not led(u.id):
			if not s.legacy.has("led"):
				s.legacy.led = {}
			s.legacy.led[k] = 1
			if not s.has("debut"):
				s.debut = []
			s.debut.append(k)
		u.epic = int(info(u.id)[2]) if k in s.get("debut",[]) else int(info(u.id)[2])/2

# ---- gathering
func add(u,what,n=1):
	if not known(u) or u.hp<=0 or full(u) or info(u.id)[1]!=what:
		return
	u.epic = mini(int(info(u.id)[2]),int(u.get("epic",0))+n)
	if full(u):
		g.say(u,"비기 완성",LOUD)
		g.glow.burn(u,.9)
		g.foley.call_once("sorcery",-13,2.2)

func ours(): return g.units.filter(func(v):return v.hp>0 and known(v))

func felled(by,v):
	if v.evil and not by.evil:
		add(by,"kill")
		if "mounted" not in by.traits: # thrown from his horse he gathers sword in hand
			add(by,"ride")
		for u in ours():
			if u!=by and RULES.distance(u.cell,by.cell)<=3:
				add(u,"near")
	elif not v.evil and not v.get("guest",false):
		for u in ours():
			if u!=v:
				add(u,"loss")

func struck(by,v,res): # a blow or a shot has been settled
	if not res.ranged:
		add(by,"duel")
	if res.damage:
		if res.ranged:
			add(by,"shot")
		if v.hero or v.mm>=60:
			add(by,"big")
		add(v,"wound",int(res.damage))

func rested(u):
	if not u.moved:
		add(u,"hold")

func round():
	for u in ours():
		add(u,"round")
		if near(u.cell,1).size()>1:
			add(u,"crowd")

# ---- who is within its reach
func sealed(w): return g.run.lords.sealed(w)
func near(c,far): return g.units.filter(func(w):return w.hp>0 and w.evil and RULES.distance(w.cell,c)<=far)
func mates(u,far=99): return g.units.filter(func(v):return v.hp>0 and not v.evil and RULES.distance(v.cell,u.cell)<=far)
func closest(u,list):
	list.sort_custom(func(a,b):return RULES.distance(a.cell,u.cell)*100+a.serial<RULES.distance(b.cell,u.cell)*100+b.serial)
	return list
func strong(u,far=WARD): # the greatest foe who can still be hurt
	var list = near(u.cell,far).filter(func(w):return not sealed(w))
	list.sort_custom(func(a,b):return a.points*10-RULES.distance(a.cell,u.cell)>b.points*10-RULES.distance(b.cell,u.cell))
	return list
func good(c): return c in g.cells and not g.occupant(c) and c not in g.land.blocks and c not in g.land.pits and c not in g.land.fires and not (g.run.siege.on and g.run.siege.solid(c))
func beside(c): return RULES.neighbours(c).filter(good)
func hurt_mate(u):
	var list = mates(u,WARD).filter(func(v):return v!=u and near(v.cell,1) and (beside(v.cell) or RULES.distance(v.cell,u.cell)<2))
	list.sort_custom(func(a,b):return near(a.cell,1).size()*3-a.hp+int(a.hero)*2>near(b.cell,1).size()*3-b.hp+int(b.hero)*2)
	return list
func lane(u,n): # the straight run that meets the most of them: [tiles, where it ends]
	var best = [[],g.ZERO,0]
	for k in 6:
		var c = u.cell
		var tiles = []
		var end = g.ZERO
		var met = 0
		for i in n:
			c = RULES.neighbours(c)[k]
			if c not in g.cells or c in g.land.blocks or c in g.land.pits or c in g.land.fires or g.run.siege.on and g.run.siege.solid(c):
				break
			var w = g.occupant(c)
			if w and (not w.evil or w.mm>=60):
				break
			tiles.append(c)
			met += int(w!=null)
			if not w:
				end = c
				if met>best[2]:
					best = [tiles.duplicate(),end,met]
	return best
func wave(u): # those who stand on the side of the nearest foe
	var all = closest(u,near(u.cell,5))
	if not all:
		return []
	var way = g.pos(u.cell).direction_to(g.pos(all[0].cell))
	return all.filter(func(w):return g.pos(u.cell).direction_to(g.pos(w.cell)).dot(way)>.55)
func fallen(): return g.units.filter(func(v):return v.hp<=0 and not v.evil and not v.fled and not v.get("guest",false) and v.has("member") and g.run.among(v.member,g.run.state.army))
func willing(u): return closest(u,near(u.cell,WARD).filter(func(w):return not w.hero and w.mm<60 and not w.leader and w.points<=40 and not w.has("rival") and not g.profile.notable(w)))

func targets(u):
	var e = info(u.id)
	match e[3]:
		"rain": return closest(u,near(u.cell,WARD).filter(func(w):return not sealed(w))).slice(0,e[4])
		"blades": return near(u.cell,1).filter(func(w):return not sealed(w))
		"roll": return near(u.cell,3).filter(func(w):return w.mm<60)
		"light","terror": return near(u.cell,e[4]).filter(func(w):return w.mm<100 and w.bound==0)
		"flood": return wave(u)
		"stall": return near(u.cell,99)
		"quake": return near(u.cell,e[4]).filter(func(w):return not sealed(w))
		"dash": return lane(u,e[4])[0].map(func(c):return g.occupant(c)).filter(func(w):return w!=null)
		"hook": return strong(u).filter(func(w):return w.hero and w.mm<60).slice(0,1) if beside(u.cell) else []
		"doom","snipe": return strong(u).slice(0,1)
		"fly": return strong(u,99).filter(func(w):return not beside(w.cell).is_empty()).slice(0,1)
		"fire": return closest(u,near(u.cell,WARD)).slice(0,1)
		"bolt": return closest(u,near(u.cell,WARD).filter(func(w):return not sealed(w))).slice(0,1)
		"charm": return willing(u).slice(0,e[4])
		"guard": return hurt_mate(u).slice(0,1)
		"heal": return mates(u,4).filter(func(v):return v.hp<v.w or v.shaken)
		"shield": return mates(u,e[4])
		"revive": return fallen().slice(-e[4])
		"drum","veil","fate": return mates(u)
	return [u]
func worth(u): return targets(u).size()

# ---- letting it loose
# Armour is no answer to a great deed: the roll that wounds is the same against everyone.
func hit(w,u,need,times=1):
	for i in times:
		if w.hp>0 and not sealed(w):
			if randi_range(1,6)>=need:
				g.hurt(w,u,1)
			else:
				g.say(w,"막음",g.PALE)

func leap(u,c):
	u.slide = {from=g.pos(u.cell),at=g.clock}
	u.cell = c

func perform(u):
	if not can(u):
		return false
	var e = info(u.id)
	var n = int(e[4])
	var F = g.glow
	var list = targets(u)
	u.epic = 0
	g.memo = []
	var jolt = 6.0
	g.show_cutin(u,e[0],"art_"+{"rain":"pin","snipe":"pin","blades":"sweep","dash":"charge","quake":"barge"}.get(e[3],"cheer"))
	F.burn(u,1.6)
	F.flash(Color("ffe6a8"),.22)
	match e[3]:
		"drum":
			jolt = 0
			for v in list:
				F.at_unit(F.BLESS,v)
				g.cries.gain(u,v,n)
		"host":
			var came = 0
			var ring = g.cells.filter(good)
			ring.sort_custom(func(a,b):return RULES.distance(a,u.cell)*100+a.y<RULES.distance(b,u.cell)*100+b.y)
			for c in ring.slice(0,n):
				var v = g.run.hoard.guest(e[5],c,false)
				F.at_cell(F.SMOKE,c,1.3)
				g.say(v,"참전",g.GREEN)
				came += 1
			g.legion.form(false)
		"guard":
			var v = list[0]
			var room = beside(v.cell)
			if room and RULES.distance(u.cell,v.cell)>1:
				room.sort_custom(func(a,b):return near(a,1).size()>near(b,1).size())
				leap(u,room[0])
			for w in near(v.cell,1)+near(u.cell,1).filter(func(w):return RULES.distance(w.cell,v.cell)>1):
				F.at_unit(F.RUSH,w)
				if g.shove(w,u,n) or w.mm<60:
					g.topple(w)
			for m in [u,v]:
				g.valor.lend(u,m,"bulwark",1)
				F.at_unit(F.WARD,m,1.2)
		"rain":
			g.sound(preload("res://arrow_release.wav"),-2)
			for w in list:
				F.scar(w.cell,"arrow")
				hit(w,u,4)
		"blades":
			F.at_unit(F.RUSH,u,2.0)
			g.foley.play("sweep",-8,.8)
			for w in list:
				hit(w,u,n,2)
		"roll":
			F.at_unit(F.QUAKE,u,2.6)
			list.reverse()
			for w in list:
				g.shove(w,u,n)
				g.topple(w)
		"light","terror":
			F.at_unit(F.BLESS if e[3]=="light" else F.DREAD,u,3.0)
			for w in list:
				if e[3]=="terror" and g.valor.steady(w):
					continue
				if w.hero: # a captain only loses his step
					w.stun = true
				else:
					w.bound = 1
				F.at_unit(F.SNARE,w)
				g.say(w,"둔화" if w.hero else "마비",g.PALE)
		"flood":
			F.flash(Color("9fd8ff"),.3)
			jolt = 10.0
			list.reverse()
			for w in list:
				F.at_unit(F.FLARE,w,1.2)
				hit(w,u,n)
				if w.hp>0:
					g.shove(w,u,1)
					g.topple(w)
		"heal":
			jolt = 0
			for v in list:
				v.hp = mini(int(v.w),int(v.hp)+n)
				v.shaken = false
				F.at_unit(F.BLESS,v)
				g.say(v,"상처 +%d"%n,g.GREEN)
		"stall":
			for w in list:
				w.rally -= n
				F.at_unit(F.SNARE,w,.8)
			g.say(u,"적 행동점 -%d"%n,LOUD)
		"dash":
			var run_ = lane(u,n)
			leap(u,run_[1])
			F.at_unit(F.RUSH,u,1.8)
			g.foley.cavalry(u) if "mounted" in u.traits else g.foley.play("stomp",-9,.9)
			for w in list:
				hit(w,u,4)
				g.topple(w)
		"again":
			g.ap += n
			u.feat = true
			g.valor.lend(u,u,"edge",1)
			g.say(u,"행동점 +%d"%n,g.GREEN)
		"hook":
			var w = list[0]
			var room = beside(u.cell)
			room.sort_custom(func(a,b):return RULES.distance(a,w.cell)<RULES.distance(b,w.cell))
			if RULES.distance(w.cell,u.cell)>1:
				leap(w,room[0])
			F.at_unit(F.DREAD,w,1.3)
			g.valor.lend(u,u,"f",n)
			g.say(u,"결투 +%d"%n,g.GREEN)
		"veil":
			jolt = 0
			for v in list:
				v.sly = true
				g.valor.lend(u,v,"veil",1)
				F.at_unit(F.SMOKE,v)
		"doom":
			var w = list[0]
			w.d = maxi(2,int(w.d)-n)
			F.at_unit(F.DREAD,w,1.5)
			g.say(w,"방어 -%d"%n,g.RED)
		"vow":
			u.f = mini(10,int(u.f)+n)
			u.s = mini(10,int(u.s)+n)
			u.a += n
			g.say(u,"결투 · 힘 · 공격 +%d"%n,g.GREEN)
		"revive":
			jolt = 0
			for v in list:
				var room = [v.cell] if good(v.cell) else g.cells.filter(good)
				if not room:
					continue
				room.sort_custom(func(a,b):return RULES.distance(a,u.cell)<RULES.distance(b,u.cell))
				v.cell = room[0]
				v.hp = 1
				v.died = -9.0
				v.down = false
				v.bound = 0
				v.shaken = false
				if g.run.job.get("litter",{}).get("who",-1)==v.serial:
					g.run.job.erase("litter")
				F.at_unit(F.BLESS,v,1.4)
				g.say(v,"복귀",g.GREEN)
			g.legion.form(false)
		"quake":
			F.at_cell(F.QUAKE,u.cell,2.4,0,Color(1,1,1,.85))
			F.scar(u.cell,"crack")
			g.foley.play("stomp",-7,.7)
			jolt = 13.0
			for w in list:
				hit(w,u,4)
				g.topple(w)
		"charm":
			for w in list:
				w.evil = false
				w.guest = true
				w.member = {tactic="free"}
				w.captain = -1
				w.rally = 0
				g.run.strength[1] -= 1
				g.run.strength[0] += 1
				F.at_unit(F.SNARE,w,1.2)
				g.say(w,"전향",g.GREEN)
			g.legion.form(false)
		"bolt":
			var w = list[0]
			var been = []
			for i in n:
				been.append(w)
				F.at_unit(F.BOLT,w,1.1,i*.09)
				g.hurt(w,u,1)
				var next = closest(w,near(w.cell,3).filter(func(v):return v not in been and not sealed(v)))
				if not next:
					break
				w = next[0]
		"gold":
			jolt = 0
			g.run.state.gold += n
			g.sound(preload("res://coin.wav"),-6)
			g.say(u,"금화 +%d"%n,LOUD)
		"snipe":
			var w = list[0]
			g.sound(preload("res://arrow_release.wav"),0)
			F.scar(w.cell,"arrow")
			F.at_unit(F.FINISH,w,1.2)
			var room = int(w.hp)-int(w.floor) if w.has("floor") and w.floor>0 else 99
			g.hurt(w,u,mini(n,room))
		"fly":
			var w = list[0]
			var room = beside(w.cell)
			if RULES.distance(w.cell,u.cell)>1:
				leap(u,closest(u,room.map(func(c):return {cell=c,serial=0}))[0].cell)
			F.at_unit(F.QUAKE,w,1.4)
			jolt = 10.0
			hit(w,u,n,2)
			g.topple(w)
		"fire":
			var at = list[0].cell
			for c in g.cells:
				if RULES.distance(c,at)<=n and c not in g.land.hills and c not in g.land.woods and c not in g.land.blocks and c not in g.land.pits:
					var w = g.occupant(c)
					if w and not w.evil:
						continue
					g.land.fires[c] = true
					F.at_cell(F.BLAST,c,.9)
					if w:
						hit(w,u,4)
		"shield":
			jolt = 0
			for v in list:
				g.valor.lend(u,v,"bulwark",1)
				F.at_unit(F.WARD,v)
		"fate":
			jolt = 0
			for v in list:
				v.t += n
				F.at_unit(F.BLESS,v)
				g.say(v,"운명 +%d"%n,g.GREEN)
	if jolt:
		g.omens.jolt(jolt)
	g.history.push_front("%s   비기   %s"%[u.name,e[0]])
	g.history = g.history.slice(0,10)
	var count = g.run.state.legacy
	if not count.has("feats"):
		count.feats = {}
	count.feats[key(u.id)] = int(count.feats.get(key(u.id),0))+1
	g.profile.stale = true
	g.check_end()
	if g.phase=="ready" and not g.outcome:
		g.rebuild()
	return true

# When the battle runs by itself: as soon as it tells.
const LEAST = {"rain":3,"roll":2,"light":3,"terror":3,"flood":2,"stall":4,"quake":2,"drum":4,"veil":4,"heal":2,"shield":2}
func think(u):
	if not can(u):
		return false
	var e = info(u.id)
	var met = not near(u.cell,5).is_empty()
	if e[3] in ["drum","veil","shield","stall","again","vow","host","fate"] and not met:
		return false
	return worth(u)>=LEAST.get(e[3],1) and perform(u)
