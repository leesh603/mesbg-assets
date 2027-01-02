extends RefCounted
# The newer treasures. Older relics mostly raise a number; these change how a battle or the road goes.
# `r` is the expedition. What must last through a battle is kept in r.job.hoard, so that a resumed battle knows it.
# id: [name, rarity, battles before it turns up, effect]
const RELICS = {
	"mathom":["마돔 상자",0,0,"승전마다 소모품 1개"],
	"pipeweed":["롱바텀 연초",0,0,"휴식 선택 2회"],
	"red_book":["붉은 책",0,0,"출전 경험 +2"],
	"thrush":["늙은 지빠귀",0,0,"괴수 · 적 우두머리 방어 -1"],
	"druedain_drum":["드루아단의 북",0,0,"전원 수풀 감속 없음"],
	"troll_purse":["트롤의 지갑",0,0,"적 영웅 처치 시 금화 +8"],
	"mazarbul":["마자르불의 책",1,0,"포위된 아군 방어 +2"],
	"dragon_gold":["용의 황금",1,0,"승전 금화 +25  ·  전원 용기 -2"],
	"bard_string":["바르드의 활시위",1,0,"사격 처치 시 다음 행동점 +3"],
	"beacon":["곤도르의 봉화",1,0,"3라운드 로한 기병 2기 지원"],
	"thrain_key":["스라인의 열쇠",1,0,"상점 가격 -25%"],
	"fireworks":["간달프의 불꽃",1,0,"2라운드 적진 폭발  ·  힘 4"],
	"amon_hen":["아몬 헨의 시야석",1,0,"1라운드 궁수 사거리 +3"],
	"white_sapling":["백색나무 묘목",1,0,"무손실 승리 시 다음 전투 결투 +1"],
	"shelob_silk":["쉴로브의 거미줄",2,4,"1라운드 적 행동점 -3"],
	"ent_draught":["엔트의 음료",2,4,"승전 후 전원 상처 1 회복"],
	"helm_horn":["헬름의 뿔피리",2,4,"3라운드 적 전원 공포"],
	"erech_stone":["에레크의 돌",2,4,"첫 전사 시 망자 병사 2기 소환"],
	"barahir":["바라히르의 반지",2,4,"영웅 치명상 전투당 1회 버팀"],
	"thror_ring":["스로르의 반지",2,4,"승전 시 보유 금화의 10%  ·  최대 30"],
	"morgul_shard":["모르굴 칼날 조각",2,4,"다친 적 라운드마다 1/3 추가 상처  ·  영웅 의지 -1"],
	"valaroma":["발라로마",3,8,"돌진 처치 시 추가 공격"],
	"nauglamir":["나우글라미르",3,8,"영웅 방어 +1  ·  적 영웅 처치 시 상처 1 회복"],
	"luthien_cloak":["루시엔의 망토",3,8,"1라운드 적 3명 수면"],
	"gaffer_spade":["햄패스트의 삽",0,0,"1라운드 전원 방어 +1"],
	"pony_sign":["달리는 조랑말 간판",0,0,"영입 새로고침 1회 무료"],
	"wayfarer_staff":["나그네의 지팡이",0,0,"1라운드 전원 행동점 +1"],
	"smoke_ring":["간달프의 연기 고리",0,0,"1라운드 전원 은폐"],
	"riddle_box":["수수께끼 상자",0,0,"전투마다 무작위 축복"],
	"bullroarer_club":["황소울음의 곤봉",0,0,"돌진 승리 시 4+ 넘어짐"],
	"esgaroth_barrel":["에스가로스 술통",1,0,"소모품 사용 행동점 -1"],
	"broken_staff":["부러진 지팡이",1,0,"적 영웅 권능 -1"],
	"ent_bark":["나무수염의 껍질",1,0,"수풀 안 아군 방어 +1"],
	"leaf_crown":["숲왕의 단풍관",1,0,"요정 전원 은신  ·  수풀 감속 없음"],
	"mumak_bell":["무마크의 방울",1,0,"괴수 상대 부상 +1"],
	"scatha_tooth":["스카사의 이빨",1,0,"적 대장 처치 시 적 전원 공포"],
	"mearas_bridle":["메아라스의 고삐",1,0,"기병 처치 시 다음 행동점 +2"],
	"feast_cup":["황금궁의 연회잔",1,0,"적 5명 처치마다 전원 행동점 +2"],
	"golden_harp":["스로르의 황금 하프",2,4,"전원 용기 판정 통과"],
	"mirror":["갈라드리엘의 거울",2,4,"라운드마다 영웅 운명 1 회복"],
	"balrog_whip":["발로그의 채찍",2,4,"영웅 근접 부상 6 피해 2"],
	"feanor_lamp":["페아노르의 등불",2,4,"궁수 엄폐 무시"],
	"watcher_arm":["감시자의 촉수",2,4,"2라운드부터 매 라운드 적 1명 마비"],
	"sceptre":["안누미나스의 홀",2,4,"영웅 처치 시 권능 1 회복"],
	"durin_crown":["두린의 왕관",2,4,"전원 밀림 · 넘어짐 4+ 무시"],
	"smaug_scale":["스마우그의 비늘",3,8,"전원 사격 피해 5+ 무시"],
	"dead_crown":["망자왕의 왕관",3,8,"적 영웅 처치 시 망자 병사 1기 소환"],
	"iron_crown":["모르고스의 강철 왕관",3,8,"영웅 공격 +1  ·  전원 운명 -1"],
	"one_ring":["절대반지",3,10,"악의 세력 영입  ·  라운드마다 영웅 권능 1 회복  ·  3라운드 나즈굴 습격"]
}
# relic: [the rule of profile.gd it teaches, whom]
const LENT = {"bullroarer_club":["bullroar","all"],"ent_bark":["treebark","all"],"leaf_crown":["woodcraft","elf"],"mumak_bell":["bigame","all"],
	"mearas_bridle":["bridle","mounted"],"golden_harp":["fearless","all"],"balrog_whip":["cleave","hero"],"feanor_lamp":["sharp","bow"],
	"sceptre":["sceptre","hero"],"durin_crown":["stance","all"],"smaug_scale":["dragonscale","all"]}
const BOONS = [["f","결투 +1"],["d","방어 +1"],["s","힘 +1"],["budget","이동 +1"],["t","운명 +1"]] # what the riddle may answer
const CURSED = ["dragon_gold","morgul_shard","iron_crown","one_ring"] # taken only by one's own choice
# id: [name, members, how many, effect, who, what he gains]
const SETS = {
	"rings":["요정의 세 반지",["narya","nenya","vilya"],3,"영웅 권능 · 의지 +1","hero",{m=1,will=1}],
	"doriath":["도리아스의 보물",["silmaril","nauglamir","luthien_cloak","barahir"],2,"영웅 상처 +1","hero",{w=1}],
	"elendil":["엘렌딜의 유산",["narsil","crown_west","elessar","palantir","white_sapling","amon_hen","sceptre"],3,"영웅 결투 +1","hero",{f=1}],
	"durin":["두린의 보고",["durin_axe","mithril","mazarbul","thrain_key","thror_ring","durin_crown"],3,"전원 방어 +1","all",{d=1}],
	"rohan":["로한의 질주",["horseshoe","eohere_horn","warbanner","helm_horn","beacon","valaroma","mearas_bridle","feast_cup"],3,"기병 공격 +1","mounted",{a=1}],
	"lorien":["황금 숲의 선물",["lembas","phial","elven_feather","cloak","miruvor","mirror"],3,"궁수 명중 재굴림","bow",{aimed=1}],
	"shire":["샤이어의 정",["second_breakfast","mathom","pipeweed","red_book","gaffer_spade","pony_sign","riddle_box","bullroarer_club"],3,"전원 운명 +1","all",{t=1}],
	"shadow":["어둠의 유혹",["one_ring","darkpact","dragon_gold","morgul_shard","shelob_silk","iron_crown"],3,"전원 힘 +1","all",{s=1}],
	"wizards":["마법사의 유품",["fireworks","smoke_ring","broken_staff","wayfarer_staff","cart"],3,"영웅 의지 +2","hero",{will=2}],
	"erebor":["에레보르의 보물",["thrush","golden_harp","smaug_scale","bard_string","arrow","esgaroth_barrel"],3,"전원 공격 재굴림 1","all",{reroll=1}],
	"beasts":["괴물 사냥꾼",["scatha_tooth","mumak_bell","watcher_arm","balrog_whip","troll_purse"],3,"전원 괴수 부상 +1","all",{monster=1}],
	"forest":["숲의 맹약",["ent_draught","ent_bark","druedain_drum","leaf_crown"],3,"전원 이동 +1","all",{budget=1}]
}
# id: [name, price, rarity, what he gains, who may carry it]. A `rule` is one of profile.gd's.
const GEAR = {
	"hobbit_sling":["호빗 투석끈",35,0,{rule="pebbles"},"melee"],
	"bronze_helm":["룬의 청동 투구",45,0,{courage=1,rule="resist"}],
	"war_paint":["던랜드 전투 물감",50,0,{rule="rush"},"melee"],
	"boar_spear":["멧돼지창",50,0,{rule="boarspear"},"melee"],
	"rear_shield":["후위대 방패",45,0,{rule="wall"}],
	"miner_lamp":["모리아 갱도등",40,0,{rule="cave"}],
	"goat_boots":["청색산맥 산장화",65,1,{rule="swift"}],
	"gambeson":["누비 갑옷",80,1,{rule="pain"}],
	"bodkin":["송곳 화살촉",75,1,{rule="bodkin"},"bow"],
	"fire_arrows":["불화살",70,1,{rule="firearrow"},"bow"],
	"watch_horn":["경계병의 호각",90,1,{rule="watchhorn"}],
	"chain_hook":["오크 갈고리창",80,1,{rule="mattock"},"melee"],
	"dunland_totem":["던랜드 늑대 토템",75,1,{rule="mob"},"melee"],
	"barding":["마갑",85,1,{rule="horse"},"mounted"],
	"drake_glaive":["용기병의 월도",280,2,{s=1,rule="cleave",art="sweep"},"melee"],
	"angmar_mace":["앙그마르의 철퇴",290,2,{s=2,budget=-1,rule="mattock",art="sweep"},"melee"],
	"rivendell_circlet":["깊은골의 관",300,2,{will=1,rule="wise"}],
	"brown_staff":["갈색 마법사의 지팡이",270,2,{will=1,rule="brownstaff",art="stun"}],
	"black_cloak":["나즈굴의 검은 망토",260,2,{rule="blackcloak"}],
	"helm_gauntlet":["무쇠주먹의 건틀릿",290,2,{s=1,rule="brawl"},"melee"],
	"gamgee_pan":["감지의 무쇠 팬",240,2,{f=1,rule="healer",art="stun"},"shire"],
	"morgul_blade":["모르굴 단검",620,3,{courage=-1,rule="morgul venom"}],
	"dwarf_mask":["벨레고스트의 전투 가면",560,3,{d=1,calm=1,rule="pain"},"dwarf"],
	"yew_bow":["바르드의 주목활",650,3,{rule="expert"},"bow"],
	"maglor_harp":["마글로르의 하프",540,3,{rule="maglor"}],
	"iron_boots":["드워프 쇠장화",45,0,{rule="ironfoot"}],
	"woses_belt":["드루에다인 허리띠",45,0,{rule="woodcraft"}],
	"thief_pouch":["도둑의 주머니",40,0,{rule="looter"}],
	"warg_fang":["와르그 송곳니",50,0,{rule="wolfheart"}],
	"red_arrow":["붉은 화살",50,0,{rule="errand"}],
	"orc_draught":["오크 독주",55,1,{rule="frenzy"},"melee"],
	"spider_venom":["머크우드 거미독",70,1,{rule="slowing"}],
	"khazad_shield":["카자드 룬방패",75,1,{rule="shieldbash"}],
	"mumak_lance":["무마크 상아창",70,1,{monster=1,rule="tusk"},"melee"],
	"galvorn":["갈보른 갑주",85,1,{rule="galvorn"}],
	"numenor_bow":["누메노르 강철활",80,1,{pull=2,budget=-1},"bow"],
	"eored_spurs":["에오레드의 박차",75,1,{rule="rider"},"mounted"],
	"gondolin_charm":["곤돌린의 부적",110,1,{rule="charm"}],
	"beorn_token":["베오른의 징표",240,2,{s=1,rule="bearheart"}],
	"healer_satchel":["이오레스의 약주머니",260,2,{rule="healer"}],
	"barrow_shroud":["고분의 수의",280,2,{rule="shroud"}],
	"hadhafang":["하다팡",300,2,{f=1,a=1,rule="hadhafang",art="feint"},"elf"],
	"swan_banner":["돌 암로스의 은깃",480,3,{courage=1,rule="silverplume"}],
	"dramborleg":["드람보를레그",650,3,{s=1,rule="blow",art="pierce"}],
	"aranruth":["아란루스",700,3,{f=1,rule="kingsword"}]
}
# What a common soldier may carry too, one piece each.
const COMMON = ["whetstone","plate","tower_shield","pike","hunting_bow","gondor_shield","ranger_boots","galadhrim_quiver","lorien_arrow","arrowhead",
	"rohan_lance","war_pennant","iron_boots","woses_belt","thief_pouch","warg_fang","red_arrow","orc_draught","spider_venom","khazad_shield",
	"mumak_lance","galvorn","numenor_bow","eored_spurs","gondolin_charm",
	"hobbit_sling","bronze_helm","war_paint","boar_spear","rear_shield","miner_lamp","goat_boots","gambeson","bodkin","fire_arrows","watch_horn",
	"chain_hook","dunland_totem","barding"]
var r

func setup(run):
	r = run
	for id in RELICS:
		var e = RELICS[id]
		r.data.relics[id] = {name=e[0],rarity=e[1],unlock=e[2]}

static func effect(id): return RELICS[id][3] if RELICS.has(id) else ""

func has(id): return r.active and id in r.state.relics
func kept(): # what this battle remembers of them
	if not r.job.has("hoard"):
		r.job.hoard = {}
	return r.job.hoard

func count(key): return SETS[key][1].filter(func(id):return id in r.state.relics).size()
func whole(key): return count(key)>=SETS[key][2]
func family(id): # the set a relic belongs to
	for key in SETS:
		if id in SETS[key][1]:
			return key
	return ""

# Half-gathered sets call for their missing pieces.
func seek(pool):
	var lots = pool.duplicate()
	for id in pool:
		var key = family(id)
		if key and count(key)>0 and not whole(key):
			lots.append(id)
	lots.append_array(r.plays.lure(pool))
	return lots.pick_random() if lots else ""

# ---- fitting out
func friend(u):
	var g = r.g
	for key in SETS:
		var e = SETS[key]
		if whole(key) and (e[4]=="all" or e[4]=="hero" and u.hero or e[4]=="bow" and u.bow or e[4]=="mounted" and "mounted" in u.traits):
			r.company.add(u,e[5])
	if has("druedain_drum"):
		g.profile.grant(u,"woods")
	for id in LENT: # relics that teach a rule to some of us or all of us
		if has(id) and (LENT[id][1]=="all" or LENT[id][1]=="hero" and u.hero or LENT[id][1]=="bow" and u.bow or LENT[id][1]=="elf" and u.faction in g.RULES.ELVES or LENT[id][1]=="mounted" and "mounted" in u.traits):
			g.profile.grant(u,LENT[id][0])
	if has("iron_crown"):
		u.t = maxi(0,int(u.t)-1)
		u.a += int(u.hero)
	if has("gaffer_spade"):
		u.d += 1
		u.dug = 1
	if has("smoke_ring"):
		u.veil += 1
		u.hazy = 1
	if has("wayfarer_staff"):
		u.rally += 1
	if has("dragon_gold"):
		u.courage = maxi(1,int(u.courage)-2)
	if u.hero:
		if has("nauglamir"):
			u.d += 1
			g.profile.grant(u,"nauglamir")
		if has("barahir"):
			g.profile.grant(u,"lastring")
		if has("morgul_shard"):
			u.will = maxi(0,int(u.will)-1)
	if has("amon_hen") and u.bow:
		u.reach += 3
		u.farther = 3

func enemy(u):
	arm(u)
	if has("broken_staff") and u.hero:
		u.m = maxi(0,int(u.m)-1)
	if has("thrush") and (u.leader or "monster" in u.traits or u.mm>=60 or r.boss==u):
		u.d = maxi(3,int(u.d)-1)

# Captains of the enemy carry gear of their own; it belongs to whoever brings them down.
const SPOILS = ["orc_draught","spider_venom","warg_fang","iron_boots","galvorn","barrow_shroud","khazad_shield","beorn_token","war_gauntlets","whetstone","plate","mithril_helm",
	"war_paint","chain_hook","dunland_totem","gambeson","angmar_mace","black_cloak","drake_glaive"]

func arm(u):
	if not r.active or not u.hero or u.has("rival") or int(r.state.cleared)<3 or randf()>.35+.05*r.journey.chapter():
		return
	var taken = r.g.units.map(func(v):return v.get("trophy",""))
	var pool = SPOILS.filter(func(id):return id not in taken and not r.company.owned(id) and (r.company.rarity(id)<2 or r.state.cleared>=10) and not (u.bow and (GEAR[id] if GEAR.has(id) else []).size()>4))
	if pool:
		u.trophy = pool.pick_random()
		r.company.add(u,GEAR[u.trophy][3] if GEAR.has(u.trophy) else r.company.GEAR[u.trophy][0])
		u.hp = int(u.w)

func trophies():
	for u in r.g.units:
		if u.evil and u.has("trophy") and u.hp<=0 and not u.fled and not r.company.owned(u.trophy):
			r.state.stash.append(u.trophy)
			r.notes.push_front(["장비 노획  ·  %s"%r.company.label(u.trophy),true])

func side(evil): return r.g.units.filter(func(u):return u.hp>0 and u.evil==evil)

# Everyone stands in his place and the first turn is about to begin.
func open():
	if not r.active:
		return
	r.job.hoard = {}
	greet(side(true))
	if has("riddle_box"):
		var gift = BOONS.pick_random()
		for u in side(false):
			u[gift[0]] += 1
			r.g.say(u,gift[1],r.g.GOLD)

# Webs and slumber wait for the first of them; before a stronghold they come only later.
func greet(foes):
	var g = r.g
	if not foes or kept().get("greeted",false):
		return
	kept().greeted = true
	if has("shelob_silk"):
		for u in foes:
			u.stun = true
			g.glow.at_unit(g.glow.SNARE,u)
	if has("luthien_cloak"):
		var list = foes.filter(func(u):return not u.leader and u.mm<60)
		list.shuffle()
		for u in list.slice(0,3):
			u.bound = 1
			g.say(u,"수면",g.GOLD)

# A new round has begun.
func turn():
	if not r.active:
		return
	var g = r.g
	var ours = side(false)
	var foes = side(true)
	greet(foes)
	if g.cycle==2:
		for u in g.units:
			u.reach -= int(u.get("farther",0))
			u.farther = 0
			u.d -= int(u.get("dug",0))
			u.dug = 0
			u.veil -= int(u.get("hazy",0))
			u.hazy = 0
		if has("fireworks") and foes and ours:
			fireworks(foes,ours[0])
	if g.cycle==3:
		if has("helm_horn") and foes:
			g.foley.play(g.foley.HORNS[g.hud.people(ours[0])][0] if ours else "drums",-3)
			g.glow.flash(Color("f0d8a0"),.3)
			for u in side(true):
				u.shaken = u.calm<=0
				if u.shaken:
					g.say(u,"공포",g.RED)
		if has("beacon"):
			ride("rohan_rider",2,false)
		if has("one_ring"):
			ride("nazgul_mounted",1,true)
	if g.cycle==3:
		r.shade.third()
	if has("morgul_shard") and ours:
		for u in side(true):
			if u.hp<u.w and randi_range(1,3)==1:
				g.glow.at_unit(g.glow.SMOKE,u,.9)
				g.hurt(u,ours[0],1)
	if has("watcher_arm") and g.cycle>1:
		var prey = side(true).filter(func(u):return not u.leader and u.mm<60 and u.bound==0)
		if prey:
			var v = prey.pick_random()
			v.bound = 1
			g.glow.at_unit(g.glow.SNARE,v)
			g.say(v,"마비",g.GOLD)
	if has("mirror"):
		for u in ours:
			if u.hero and u.t<u.t0:
				u.t += 1
				g.say(u,"운명 +1",g.GOLD)
				break
	if has("one_ring"):
		var list = ours.filter(func(u):return u.hero and u.m<u.m0)
		list.sort_custom(func(a,b):return a.m0-a.m>b.m0-b.m)
		if list:
			list[0].m += 1
			g.say(list[0],"권능 +1",g.GOLD)
	var grave = kept().get("grave")
	if grave!=null and not kept().get("risen",false):
		kept().risen = true
		var c = Vector2i(int(grave[0]),int(grave[1]))
		summon(c,2)
	for q in kept().get("called",[]):
		summon(Vector2i(int(q[0]),int(q[1])),1)
	kept().called = []

# The dead come up out of the ground near a place.
func summon(c,n):
	var g = r.g
	var spots = g.cells.filter(func(q):return g.RULES.distance(q,c)<=2 and not g.occupant(q) and q not in g.land.blocks and q not in g.land.fires and not (r.siege.on and r.siege.solid(q)))
	spots.sort_custom(func(a,b):return g.RULES.distance(a,c)<g.RULES.distance(b,c))
	for q in spots.slice(0,n):
		guest("dead_soldier",q,false)
		g.glow.at_cell(g.glow.SMOKE,q,1.2)
	if spots:
		g.foley.play("screech",-9)

func fireworks(foes,by):
	var g = r.g
	var best = foes[0]
	var most = 0
	for u in foes:
		var n = foes.filter(func(v):return g.RULES.distance(u.cell,v.cell)<=1).size()
		if n>most:
			most = n
			best = u
	var c = best.cell
	g.glow.at_cell(g.glow.BLAST,c,2.1)
	g.glow.flash(Color("ffd070"),.35)
	g.glow.scar(c,"scorch")
	g.sound(preload("res://axe_hit.wav"),-2)
	for u in foes:
		if u.hp>0 and g.RULES.distance(u.cell,c)<=1:
			g.supplies.strike(u,by,4)
	if r.state.get("shake",true):
		g.shake = 8.0

# Whoever may turn up in the middle of the next battle: their drawings are fetched beforehand.
func visitors():
	var out = r.state.get("guests",[]).map(func(e):return e[0])
	for e in [["beacon","rohan_rider"],["one_ring","nazgul_mounted"],["erech_stone","dead_soldier"],["dead_crown","dead_soldier"]]:
		if e[0] in r.state.relics:
			out.append(e[1])
	if r.shade.riders():
		out.append("nazgul_mounted")
	return out

func guest(id,c,evil):
	var g = r.g
	var u = g.make_unit(id,c)
	u.evil = evil
	u.facing = -1 if evil else 1
	r.company.shape_any(u)
	if not evil:
		u.guest = true
		u.member = {tactic="free"}
	r.strength[int(evil)] += 1
	return u

# Riders come in from the edge of the field, theirs or ours.
func ride(id,n,evil):
	var g = r.g
	if id not in g.roster:
		return
	var came = 0
	for y in [5,3,7,1,9,4,6,2,8,0,10]:
		var c = Vector2i(16 if evil else 0,y)
		if came<n and c in g.cells and not g.occupant(c) and c not in g.land.blocks and c not in g.land.fires and not (r.siege.on and r.siege.solid(c)):
			var u = guest(id,c,evil)
			g.glow.at_cell(g.glow.SMOKE,c,1.2)
			g.say(u,"검은 기수" if evil else "봉화 지원",g.RED if evil else g.GREEN)
			came += 1
	if came:
		if evil:
			g.foley.play("screech",-3)
		elif "rohan" in id:
			g.foley.great_horn("rohan")
		else:
			g.foley.play(g.foley.HORNS.men[0],-3)

# ---- in the fight
# Somebody has been struck down; the older rules have already been told.
func felled(killer,victim,res):
	var g = r.g
	if killer.evil:
		if has("erech_stone") and not victim.evil and not victim.get("guest",false) and not kept().has("grave"):
			kept().grave = [victim.cell.x,victim.cell.y]
		return
	if has("troll_purse") and victim.hero:
		r.state.gold += 8
		g.say(killer,"금화 +8",g.GOLD)
	if has("dead_crown") and victim.hero:
		kept().called = kept().get("called",[])+[[victim.cell.x,victim.cell.y]]
	if has("scatha_tooth") and (victim.leader or is_same(victim,r.boss)):
		for u in side(true):
			if u.calm<=0 and not u.shaken:
				u.shaken = true
				g.say(u,"공포",g.RED)
	if has("feast_cup"):
		kept().toll = int(kept().get("toll",0))+1
		if kept().toll%5==0:
			for u in side(false):
				u.rally += 2
				g.say(u,"다음 행동점 +2",g.GREEN)
	if has("bard_string") and res.get("ranged",false):
		killer.rally += 3
		g.say(killer,"다음 행동점 +3",g.GREEN)
	if has("valaroma") and killer.charge and killer==g.current and not res.get("ranged",false) and not killer.get("blown",-1)==g.cycle:
		killer.blown = g.cycle
		killer.again += 1
		g.say(killer,"추가 공격",g.GOLD)

# ---- after the battle
func pay():
	return 25*int("dragon_gold" in r.state.relics)+(mini(30,int(r.state.gold)/10) if "thror_ring" in r.state.relics else 0)

func won():
	var s = r.state
	trophies()
	if "mathom" in s.relics:
		var id = r.g.supplies.ITEMS.keys().pick_random()
		if r.g.supplies.gain(id):
			r.notes.append(["마돔 상자  ·  %s"%r.g.supplies.ITEMS[id][0],true])
	if "ent_draught" in s.relics:
		for m in s.army:
			m.scar = maxi(0,int(m.get("scar",0))-1)
	if "white_sapling" in s.relics and r.g.units.all(func(u):return u.evil or u.hp>0 or u.get("guest",false)):
		s.next.append({side="good",stat="f",n=1})
		r.notes.append(["백색나무 묘목  ·  다음 전투 결투 +1",true])
