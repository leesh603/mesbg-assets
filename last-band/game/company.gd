extends RefCounted
# What the band carries between battles: traits, marks, gear, faction ties, rivals and side goals.
const QUIRKS = {
	"brave":["용감함","용기 +1",{courage=1},"영웅적"],"sturdy":["튼튼함","방어 +1  ·  용기 -1",{d=1,courage=-1}],
	"swift":["날랜 발","이동 +1  ·  방어 -1",{budget=1,d=-1}],"strong":["억센 팔","힘 +1  ·  용기 -1",{s=1,courage=-1}],
	"duelist":["검술가","결투 +1  ·  방어 -1",{f=1,d=-1}],"keen":["매서운 눈","명중 +1  ·  용기 -1",{shootValue=-1,courage=-1}],
	"skittish":["겁 많음","이동 +1  ·  용기 -1",{budget=1,courage=-1}],"hardy":["질긴 목숨","운명 +1  ·  이동 -1",{t=1,budget=-1}]
}
# How a soldier is built: [name, text, numbers, drawn size, how common]. Named heroes and monsters keep their own.
const BUILDS = {
	"":["보통","",{},1.0,34],"burly":["건장함","힘 +1",{s=1},1.07,18],"slight":["왜소함","이동 +1",{budget=1},.94,18],
	"tall":["장신","용기 +1",{courage=1},1.05,15],"solid":["다부짐","방어 +1  ·  이동 -1",{d=1,budget=-1},.97,15]
}
const MARKS = {
	"steadfast":["불굴","용기 +1",{courage=1},true],"fierce":["맹렬","결투 +1",{f=1},true],
	"dread":["전쟁 공포","용기 -1",{courage=-1},false],"weary":["탈진","이동 -1",{budget=-1},false]
}
const TACTICS = [["free","자유"],["hold","사수"],["guard","호위"],["weak","약한 적"],["strong","강한 적"]]
# Four or more of one people on the field
const TIES = {
	"angmar":["망령의 행진","이동 +1",{budget=1}],"erebor":["외로운 산","방어 +1",{d=1}],
	"dol_amroth":["백조의 돌격","기병 결투 +1",{f=1},"mounted"],"beorning":["곰의 분노","힘 +1",{s=1}],
	"maiar":["서녘의 빛","결투 +1",{f=1}],"rhun":["동방의 창벽","방어 +1",{d=1}],
	"men":["호수마을 민병대","궁수 명중 +1",{shootValue=-1},"bow"],"bree":["길잡이","이동 +1",{budget=1}],
	"valinor":["불멸의 땅","힘 +1",{s=1}],"dragon":["용의 비늘","방어 +1",{d=1}],
	"eagle":["바람의 왕","이동 +1",{budget=1}],"other":["자유민의 약속","용기 +2",{courage=2}],
	"gondor":["방벽","방어 +1",{d=1}],"dwarf":["강철 전열","방어 +1",{d=1}],"iron_hills":["강철 전열","방어 +1",{d=1}],
	"rohan":["기마대","기병 결투 +1",{f=1},"mounted"],"elf":["매의 눈","궁수 명중 +1",{shootValue=-1},"bow"],
	"lothlorien":["매의 눈","궁수 명중 +1",{shootValue=-1},"bow"],"rivendell":["엘베레스의 축복","용기 +1  ·  힘 +1",{courage=1,s=1}],
	"shire":["작은 발걸음","용기 +1  ·  이동 +1",{courage=1,budget=1}],"dead":["맹세의 군대","결투 +1  ·  용기 +2",{f=1,courage=2}],
	"numenor":["왕족의 핏줄","결투 +1  ·  용기 +1",{f=1,courage=1}],"arnor":["북방의 유산","결투 +1",{f=1}],
	"doriath":["매의 눈","궁수 명중 +1",{shootValue=-1},"bow"],"mirkwood":["매의 눈","궁수 명중 +1",{shootValue=-1},"bow"],
	"mordor":["사우론의 의지","용기 +1",{courage=1}],"isengard":["흰 손의 규율","용기 +2",{courage=2}],"moria":["어둠의 무리","이동 +1",{budget=1}],
	"gundabad":["북방의 증오","용기 +1",{courage=1}],"harad":["독화살","사격 힘 +1",{pull=1},"bow"],"easterling":["황금 방진","방어 +1",{d=1}],
	"dol_guldur":["그림자 숲","이동 +1",{budget=1}],"dunland":["오랜 원한","용기 +1",{courage=1}],"umbar":["약탈","이동 +1",{budget=1}],"angband":["옛 어둠","용기 +1",{courage=1}],
	"dale":["용살자의 후예","궁수 명중 +1",{shootValue=-1},"bow"],"fangorn":["나무의 인내","상처 +1",{w=1}],"ent":["나무의 인내","상처 +1",{w=1}]
}
const TIE = ["군심 결속","용기 +2",{courage=2}]
# Mods add to a fighter's numbers. Second entry limits who may carry it. Prices come from lore.json.
const HOARD = preload("res://hoard.gd")
const JAVELIN = preload("res://javelins.gd")
const BASE = {
	"whetstone":[{f=1}],"plate":[{d=1}],"tower_shield":[{d=2,budget=-1}],"mithril_helm":[{d=1,t=1}],"pike":[{s=1}],
	"ranger_boots":[{budget=1}],"war_horn":[{courage=1,rule="warhorn"}],"gondor_shield":[{d=1,courage=1}],"war_gauntlets":[{s=1,f=1}],
	"star_flower":[{courage=1,t=1}],"dunedain_star":[{m=1}],"wizard_powder":[{will=1}],"guardian_feather":[{t=1}],
	"elven_cloak_eq":[{veil=1,rule="stalk"}],"elfstone":[{t=1,rule="healer"}],"north_map":[{budget=1,rule="ghost"}],"galadriel_phial":[{t=1,calm=1,art="light"}],
	"hunting_bow":[{bow=4},"melee"],"galadhrim_quiver":[{reach=2},"bow"],"lorien_arrow":[{shootValue=-1},"bow"],"arrowhead":[{pull=1},"bow"],
	"rohan_lance":[{a=1},"mounted"],"rohan_saddle":[{budget=1},"mounted"],"war_pennant":[{f=1,courage=2},"mounted"],
	"anduril":[{a=1,f=1,rule="flame"},"aragorn"],"barrow_blade":[{f=1,rule="westernesse"}],"mithril_shirt_eq":[{d=1,t=1,rule="mithril charm"}],
	"king_standard":[{courage=1,rule="banner"}],"glamdring":[{a=1,rule="foehammer",art="smash"},"gandalf"],"erebor_plate":[{d=2,rule="ironwall"}],
	"durin_axe":[{s=1,rule="durin_axe burly",art="sweep"},"dwarf"],"twin_knives":[{a=1,rule="parry",art="flurry"}],"oath_stone":[{w=1,rule="oathstone"}],"sting":[{a=1,f=1,rule="spiderbane",art="feint"},"shire"],
	"palantir":[{m=1,will=1,art="foresee"}],"horn_gondor":[{courage=1,m=1,art="horn"},"boromir"],"orcrist":[{a=1,rule="goblincleaver"},"dwarf"],
	"lorien_bow":[{reach=2,rule="sharp"},"bow"],"shadowfax":[{budget=3,rule="ghost fearless"},"mounted"],"asfaloth":[{budget=2,rule="swift"},"mounted"],
	"brego":[{budget=2,rule="brego"},"mounted"],"firefoot":[{budget=2,rule="rush"},"mounted"],"hasufel":[{budget=2,rule="rider"},"mounted"],
	"ringil":[{a=1,rule="icestar",art="seven"}],"guthwine":[{f=1,edge=1,rule="friendwar"},"eomer"],"herugrim":[{f=1,rule="herugrim kingscry",art="cheer"},"theoden"],
	"aeglos":[{f=1,rule="aeglos blow",art="brace"}],"grond_eq":[{s=2,rule="mattock",art="quake"}],"belthronding":[{pull=1,reach=1,aimed=1,rule="sharp"},"bow"],"dragon_helm":[{d=1,t=1,calm=1,rule="dragonhelm"}],
	"gurthang":[{a=1,rule="wyrm bearheart"}],"black_arrow":[{rule="black_arrow",art="fatal"},"bow"],"angrist":[{f=1,rule="ironrift"}],"elendilmir":[{m=1,rule="westernstar"}],"arkenstone":[{w=1,rule="arken iron_lord"}]
}
var GEAR = {} # the older pieces and those of hoard.gd

func _init():
	GEAR = BASE.duplicate()
	for id in HOARD.GEAR:
		GEAR[id] = HOARD.GEAR[id].slice(3)

const WORDS = {f="결투",s="힘",d="방어",a="공격",w="상처",courage="용기",m="권능",will="의지",t="운명",budget="이동",reach="사거리",pull="사격 힘"}
const SPECIAL = {
	veil="피사격 명중 -1",calm="공포 면역",bow="사격 4칸",edge="부상 1회 재굴림",hunt="처치 시 권능 +1",tough="피격 부상 -1",reroll="결투 주사위 +1",
	spree="처치 시 추가 공격",aimed="명중 재굴림",riposte="결투 패배 시 힘 4 반격"
}
const FOES = {orc="오크",monster="괴수",any=""}
const WHO = {bow="궁수",melee="근접",mounted="기병",dwarf="드워프",shire="호빗",elf="요정"}
# id: [text, gold]
const GOALS = {
	"flawless":["무손실 승리",30],"blitz":["4라운드 내 승리",25],"headsman":["적 영웅 처치",25],"volley":["사격 처치 4",20],
	"rout":["처치 8",20],"charge":["돌진 처치 2",20],"monster":["괴수 처치",15],"slayer":["영웅 처치 4",25],"trap":["포위 처치 2",20]
}
const TITLES = ["흉터 입은","복수에 불타는","불사의"]
var r
var s
var tally = {}
var fled = [] # rivals made in this battle, kept only after a victory

func setup(run):
	r = run
	s = run.state
	for id in HOARD.GEAR:
		r.g.valor.lore.costs[id] = HOARD.GEAR[id].slice(0,3)
	for key in [["stash",[]],["bag",{"salve":2,"bandage":1}],["market",{at=-1,ids=[]}],["rivals",[]],["next",[]],["log",[]]]:
		if not s.has(key[0]):
			s[key[0]] = key[1]
	if not s.has("resale"):s.resale=[]
	for m in s.army:
		dress(m)
		if "rohan_saddle" in m.gear:
			m.gear.erase("rohan_saddle")
			m.tack="rohan_saddle"
	if int(s.market.at)!=int(s.cleared):
		s.market = {at=s.cleared,ids=stock(4)}

const CALLINGS = preload("res://callings.gd")

# What his comrades call him, and that with his calling.
func called(m): return m.call if m.get("call","") else r.g.roster[m.id].name
func full(m): return m.call+"  ·  "+r.g.roster[m.id].name if m.get("call","") else r.g.roster[m.id].name

func christen(m):
	if m.has("call"):
		return
	var band = r.state.army+r.state.graves if r.state.has("graves") else r.state.army
	m.call = CALLINGS.pick(r.g.roster[m.id],band.map(func(v):return v.get("call","")),randi())

func dress(m):
	christen(m)
	if not m.has("livery") and r.g.RANKS.eligible(m.id,r.g.roster[m.id]):
		m.livery = r.g.RANKS.assign(r.state.army,m.id)
	for key in [["gear",[]],["mark",""],["left",0],["tactic","free"]]:
		if not m.has(key[0]):
			m[key[0]] = key[1]
	if not m.has("quirk"):
		var u = r.g.roster[m.id]
		m.quirk = "" if u.hero else QUIRKS.keys().filter(func(q):return q!="keen" or u.shootRange>0).pick_random()

	if not m.has("build"):
		m.build = build_of(m.id,randi())

# ---- build
func build_of(id,luck):
	var u = r.g.roster[id]
	if u.hero or u.mm>=60 or u.role in ["civil","beast","monster"]:
		return ""
	var n = posmod(luck,100)
	for b in BUILDS:
		n -= BUILDS[b][4]
		if n<0:
			return b
	return ""

func shape(u,b):
	u.build = b
	u.size = BUILDS[b][3]
	# No two are cut from the same cloth.
	if u.has("serial") and not u.hero and u.mm<60:
		u.size *= lerpf(.99,1.01,posmod(hash([u.id,u.serial]),101)/100.0)
	add(u,BUILDS[b][2])

# Everyone who is not of the band; the same battle always shows the same men.
func shape_any(u):
	shape(u,build_of(u.id,hash([u.id,u.serial,u.evil,int(s.cleared) if r.active else r.trial,int(s.road.get("seed",0)) if r.active else r.opponent])))

# ---- gear
func label(id):
	return r.g.valor.lore.costs[id][0]

func worth(id):
	return int(r.g.valor.lore.costs[id][1])

# What the merchant asks; Thrain's key opens his better drawer.
func price(id): return ask(worth(id))
func ask(n): return ceili(n*.75) if "thrain_key" in s.relics else int(n)

func rarity(id):
	return int(r.g.valor.lore.costs[id][2])

# What sets it apart comes first, the plain numbers after.
func words(mods):
	var first = []
	var out = []
	for key in mods:
		if key in WORDS:
			out.append("%s %+d"%[WORDS[key],mods[key]])
		elif key=="shootValue":
			out.append("명중 %+d"%-mods[key])
		elif key in SPECIAL:
			first.append(SPECIAL[key])
		elif key=="rule":
			for one in str(mods.rule).split(" "):
				first.append(r.g.profile.RULES[one][1])
		elif key=="art":
			first.push_front("기술 %s"%r.g.arts.LIST[mods.art][0])
		elif key in FOES:
			out.append("%s부상 +%d"%[FOES[key]+" " if FOES[key] else "",mods[key]])
	return "  ·  ".join(first+out)

func effect(id):
	return words(GEAR[id][0])

func bearer(id):
	var plain = id in HOARD.COMMON
	if GEAR[id].size()<2:
		return "전 병력" if plain else "영웅"
	var who = GEAR[id][1]
	if who in WHO:
		return WHO[who]+("" if plain else " 영웅")
	for u in r.g.roster.values():
		if u.unique==who or u.unique==who+"_foot":
			return u.name.split("(")[0]+" 전용"
	return "영웅"

# What sort of thing it is. A bear or a hound of renown wears what hangs on a neck, and nothing that needs hands or a tailor.
const KINDS = {
	"무기":"aeglos anduril angmar_mace angrist aranruth barrow_blade boar_spear chain_hook drake_glaive dramborleg durin_axe glamdring grond_eq gurthang guthwine hadhafang herugrim morgul_blade mumak_lance orcrist pike ringil rohan_lance sting twin_knives whetstone gamgee_pan brown_staff",
	"활":"arrowhead belthronding black_arrow bodkin fire_arrows galadhrim_quiver hunting_bow hobbit_sling lorien_arrow lorien_bow numenor_bow yew_bow",
	"방어구":"barrow_shroud black_cloak bronze_helm dragon_helm dwarf_mask elven_cloak_eq erebor_plate galvorn gambeson gondor_shield khazad_shield mithril_helm mithril_shirt_eq plate rear_shield tower_shield war_gauntlets helm_gauntlet goat_boots iron_boots ranger_boots",
	"마구":"asfaloth brego firefoot hasufel shadowfax barding eored_spurs rohan_saddle",
	"장신구":"arkenstone beorn_token dunedain_star dunland_totem elendilmir elfstone galadriel_phial gondolin_charm guardian_feather oath_stone rivendell_circlet star_flower war_paint warg_fang woses_belt",
	"도구":"healer_satchel horn_gondor king_standard maglor_harp miner_lamp north_map orc_draught palantir red_arrow spider_venom swan_banner thief_pouch war_horn war_pennant watch_horn wizard_powder"
}
var kinds = {}

func kind(id):
	if not kinds:
		for k in KINDS:
			for one in KINDS[k].split(" "):
				kinds[one] = k
	return kinds.get(id,"도구")

func wild(m): return r.g.roster[m.id].role in ["beast","monster"]

# Why he cannot carry it, in as few words as will do; nothing when he can.
func bar(id,m):
	if fits(id,m):
		return ""
	var u = r.g.roster[m.id]
	if u.role=="civil":
		return "비전투원 착용 불가"
	if id=="hunting_bow" and JAVELIN.active(m):
		return "투창 착용 중"
	if wild(m):
		var sort = "짐승" if u.role=="beast" else "괴수"
		return sort+("은" if sort=="짐승" else "는")+" 장신구만" if u.hero else sort+" 착용 불가"
	if not u.hero and id not in HOARD.COMMON:
		return "영웅만"
	var who = GEAR[id][1]
	return WHO[who]+"만" if who in WHO else bearer(id)

func fits(id,m):
	if id=="hunting_bow" and JAVELIN.active(m):return false
	var u = r.g.roster[m.id]
	if not u.hero and id not in HOARD.COMMON or u.role=="civil":
		return false
	if wild(m) and (not u.hero or kind(id)!="장신구"):
		return false
	if GEAR[id].size()<2:
		return true
	match GEAR[id][1]:
		"bow": return u.shootRange>0
		"melee": return u.shootRange<=0
		"mounted": return "mounted" in u.traits
		"dwarf": return "dwarf" in u.traits or u.faction in ["dwarf","iron_hills"]
		"shire": return u.faction=="shire"
		"elf": return u.faction in r.g.RULES.ELVES
	return m.id.begins_with(GEAR[id][1])

func owned(id):
	return id in s.stash or id in s.resale or s.army.any(func(m):return id in m.gear or m.get("tack","")==id or m.get("steed","")==id) or id in s.get("steeds",[])

func stock(n):
	var pool = GEAR.keys().filter(func(id):
		var top = rarity(id)
		return id not in r.depot.db.steeds and not owned(id) and (top<2 or s.cleared>=(8 if top==2 else 25)))
	pool.shuffle()
	# Half the shelf is something the band can use now.
	pool.sort_custom(func(a,b):return usable(a) and not usable(b))
	var out = pool.slice(0,ceili(n/2.0))
	var rest = pool.slice(out.size())
	rest.shuffle()
	return out+rest.slice(0,n-out.size())

func usable(id):
	return s.army.any(func(m):return fits(id,m))

func find(rare):
	var pool = GEAR.keys().filter(func(id):return not owned(id) and usable(id) and (rarity(id)>=2)==rare)
	return pool.pick_random() if pool else ""

func room(m,id):
	if id=="rohan_saddle":return not m.has("tack")
	return m.gear.size()<slots(m)

func slots(m): return 2 if r.g.roster[m.id].hero else 1

# Whatever a promoted or changed fighter can no longer use goes back to the store.
func refit(m):
	for id in m.gear.duplicate():
		if not fits(id,m):
			m.gear.erase(id)
			s.stash.append(id)

func eager():
	for u in r.g.units:
		u.rally += r.g.profile.top("eager",u)

func buy(id,m=null):
	if id not in s.market.ids or owned(id):return
	if s.gold<price(id):
		r.alert = "금화 부족"
		return
	s.gold -= price(id)
	s.market.ids.erase(id)
	s.stash.append(id)
	if m and fits(id,m) and room(m,id):
		equip(m,id)
		return
	r.save()

func sell(id):
	if id not in s.stash:return
	s.stash.erase(id)
	s.resale.append(id)
	s.gold += worth(id)/2
	r.save()

func buyback(id,m):
	if id not in s.resale or s.gold<worth(id)/2:return
	s.resale.erase(id)
	s.gold-=worth(id)/2
	s.stash.append(id)
	if fits(id,m) and room(m,id):equip(m,id)
	else:r.save()

# Into a free place, or in exchange for what is in the given one.
func equip(m,id,place=-1):
	if id not in s.stash:return
	if not fits(id,m):
		r.alert = bar(id,m)
		return
	if id=="rohan_saddle":
		if m.has("tack"):
			r.alert = "안장 착용 중"
			return
		m.tack = id
	elif room(m,id):
		m.gear.append(id)
	else:
		if slots(m)==1: # his only piece is exchanged
			place = 0
		if place<0 or place>=m.gear.size():
			r.alert = "장비 칸 없음"
			return
		s.stash.append(m.gear[place])
		m.gear[place] = id
	s.stash.erase(id)
	r.save()

func strip(m,id):
	if m.get("tack","")==id:m.erase("tack")
	elif id in m.gear:m.gear.erase(id)
	else:return
	s.stash.append(id)
	r.save()

# ---- everything applied when a fighter takes the field
func add(u,mods):
	for key in mods:
		var n = mods[key]
		match key:
			"orc","monster","man","any": u.bane[key] = u.bane.get(key,0)+n
			"shootValue":
				if u.bow:
					u.shootValue = maxi(2,int(u.shootValue)+n)
			"reach":
				if u.bow:
					u.reach += n
			"bow":
				u.bow = true
				u.reach = n
				u.shootValue = 4
			"hunt": u.hunt = true
			"rule":
				if u.has("hooks"):
					r.g.profile.grant(u,n)
			"art": r.g.arts.lend(u,n)
			"spree": u.chain += 1
			"budget": u.budget = maxi(4,u.budget+n)
			_: u[key] = maxi(1 if key in ["f","s","d","a","w","courage"] else 0,int(u[key])+n)

func outfit(u,m):
	if m.has("tack") and "mounted" in u.traits:add(u,GEAR[m.tack][0])
	if m.has("steed") and "mounted" in u.traits:
		add(u,r.depot.BONUS[m.steed])
	shape(u,m.get("build",""))
	if m.quirk:
		add(u,QUIRKS[m.quirk][2])
	if m.mark:
		add(u,MARKS[m.mark][2])
	for id in m.gear:
		add(u,GEAR[id][0])
	r.destiny.bless(u,m)
	if JAVELIN.active(m):JAVELIN.arm(u,m.id)

func ties(list):
	var count = {}
	for m in list:
		var f = r.g.roster[m.id].faction
		count[f] = count.get(f,0)+1
	return count.keys().filter(func(f):return count[f]>=4)

func bind(u,list):
	u.muster = preload("res://bonds.gd").group_size(list,r.g.roster,u.faction)
	if u.muster>=2:add(u,{courage=1})
	if u.muster>=4:
		var tie = TIES.get(u.faction,TIE)
		if tie.size()<4 or tie[3]=="bow" and u.bow or tie[3] in u.traits:
			add(u,tie[2])

# ---- counters for side goals and marks
func open():
	fled = []
	tally = {kills=0,shot=0,charge=0,hero=0,monster=0,slayer=0,trap=0}

func felled(killer,victim,res):
	if killer.evil:
		victim.slayer = killer.name
		return
	tally.kills += 1
	if killer.has("member"):
		if not killer.has("tale"):
			killer.tale = {}
		var big = "monster" in victim.traits or victim.mm>=60
		var race = r.g.profile.race(victim)
		for key in [["hero",victim.hero],["monster",big],["charge",killer.charge],["shade","terror" in victim.traits],["shot",res.get("ranged",false)],["orc",race=="orc"],["man",race=="man"]]:
			if key[1]:
				killer.tale[key[0]] = int(killer.tale.get(key[0],0))+1
	tally.shot += int(res.get("ranged",false))
	tally.charge += int(killer.charge)
	tally.hero += int(victim.hero)
	tally.monster += int("monster" in victim.traits or victim.mm>=60)
	tally.slayer += int(killer.hero)
	tally.trap += int(victim.get("caught",false) and not res.get("ranged",false))

func goals(job):
	# Only goals this enemy and this band can meet.
	var foes = job.ids.size()
	var out = ["flawless","trap"]
	if foes>=10:
		out.append("rout")
	if foes>=6:
		out.append("slayer")
		if s.army.filter(func(m):return m.field and r.g.roster[m.id].shootRange>0).size()>=2:
			out.append("volley")
	if job.mission!="survive":
		out.append("blitz")
	if job.boss or job.ids.any(func(id):return r.g.roster[id].hero):
		out.append("headsman")
	if job.ids.any(func(id):return r.g.roster[id].mm>=60 or "monster" in r.g.roster[id].traits):
		out.append("monster")
	if s.army.any(func(m):return "mounted" in r.g.roster[m.id].traits):
		out.append("charge")
	return out

func met(goal):
	match goal:
		"flawless": return r.g.units.all(func(u):return u.evil or u.hp>0)
		"blitz": return r.g.cycle<=4
		"headsman": return tally.hero>0
		"volley": return tally.shot>=4
		"rout": return tally.kills>=8
		"charge": return tally.charge>=2
		"monster": return tally.monster>0
		"slayer": return tally.slayer>=4
		"trap": return tally.trap>=2
	return false

# Marks from how the fight went. An affliction fades after three stages.
func reflect():
	var notes = []
	var fallen = r.g.units.filter(func(u):return not u.evil and u.hp<=0).size()
	for u in r.g.units:
		if u.evil or u.hero or u.get("guest",false):
			continue
		var m = u.member
		var gain = ""
		if u.kills>=3 and randf()<.6:
			gain = "fierce"
		elif u.lost>=2 and u.hp>0 and randf()<.5:
			gain = "dread" if fallen>=3 else "steadfast"
		elif u.lost>=3 and randf()<.4:
			gain = "weary"
		if m.mark and not MARKS[m.mark][3] and not gain:
			m.left = int(m.left)-1
			if m.left<=0:
				m.mark = ""
		elif gain and gain!=m.mark:
			m.mark = gain
			m.left = 3
			notes.append([u,MARKS[gain][0],MARKS[gain][3]])
	return notes

# ---- rivals: an enemy hero who gets away comes back stronger
func escape(victim,killer):
	if not victim.hero or victim==r.boss or victim.leader or s.cleared>=60:
		return false
	if victim.has("rival"):
		var old = victim.rival
		if int(old.level)<3 and randf()<.25:
			old.level = int(old.level)+1
			old.foe = killer.name
			fled.append(old)
			return true
		s.gold += 25*int(old.level)
		return false
	if s.rivals.size()+fled.size()>=3 or randf()>.4:
		return false
	fled.append({id=victim.id,level=1,foe=killer.name})
	return true

func rival_name(e):
	return TITLES[clampi(int(e.level)-1,0,2)]+" "+r.g.roster[e.id].name

func toughen(u,e):
	u.name = rival_name(e)
	u.rival = e
	u.f += mini(2,int(e.level))
	u.courage += 1
	u.w += int(e.level>=2)
	u.a += int(e.level>=3)
	u.hp = int(u.w)
