extends RefCounted
# Battles of the legendarium: fixed companies, their own way to win and to lose, waves on a set round.
# win: ["slay",id] ["hold",rounds] ["reach",id] ["rout"]; lose: anyone whose death ends it.
const FIRST = 100 # trial numbers from here on are story battles
const RING = preload("res://ring_road.gd")
const RULES = preload("res://rules.gd")
const LIST = [
	{name="곤돌린의 몰락",when="제1시대 510년",map="gondolin",weather="clear",win=["slay","gothmog_balrog"],lose=[],limit=8,lord={w=6},
		army=["ecthelion","tuor","glorfindel_foot","gondolin_guard","gondolin_guard","elf_glaive","gondolin_guard","nargothrond_ranger"],
		enemy=["gothmog_balrog","orc_sword","orc_spearman","mirkwood_spider","orc_archer","orc_twohanded"],
		waves=[[4,true,["orc_sword2","orc_spear2"]],[6,true,["orc_swordshield","orc_sword"]]]},
	{name="최후의 동맹",when="제2시대 3441년",map="barad_dur",weather="dark",win=["slay","sauron"],lose=[],limit=9,lord={w=6,d=7,f=8},
		army=["gil_galad","elendil","isildur","elrond","cirdan","numenorean_warrior","numenorean_spearman","elf_glaive","numenorean_archer"],
		enemy=["sauron","orc_sword","orc_spearman","orc_archer"],
		waves=[[2,false,["numenorean_knight","elf_glaive","numenorean_spearman"]],[5,true,["orc_sword2","orc_spear2"]]]},
	{name="고블린 마을 탈출",when="제3시대 2941년",map="erebor_hall",weather="clear",win=["slay","goblin_king"],lose=["bilbo"],limit=7,
		army=["gandalf","thorin","dwalin","balin","kili","fili","bilbo"],
		enemy=["goblin_king","moria_goblin","goblin_spear","goblin_bow","goblin_shield","goblin_mercenary","goblin_prowler","goblin_drummer","moria_goblin","goblin_shaman"],
		waves=[[2,true,["moria_goblin","goblin_spear","goblin_shield"]],[3,true,["goblin_mercenary","goblin_prowler","goblin_bow"]],[4,true,["cave_troll","goblin_spear","goblin_bow"]]]},
	{name="다섯 군대 전투",when="제3시대 2941년",map="dale",weather="snow",win=["slay","bolg"],lose=["thorin"],limit=8,
		army=["dain","thranduil","dwalin","bard","dwarf_guardian","thorin","elf_glaive","ironhills_crossbow"],
		enemy=["bolg","gundabad_orc","gundabad_warg_rider","cave_troll","gundabad_orc","bat_swarm","hunter_orc","orc_archer","gundabad_orc"],
		waves=[[3,true,["gundabad_orc","gundabad_warg_rider","hunter_orc"]],[4,false,["beorn_bear","gwaihir"]]]},
	{name="아몬 술의 밤",nine=true,when="제3시대 3018년",map="amon_sul",weather="dark",win=["hold",5],lose=["frodo"],
		army=["aragorn","frodo","samwise","merry","pippin"],
		enemy=RING.FIRST,waves=[[3,true,RING.SECOND],[5,true,RING.THIRD]]},
	{name="마자르불의 방",score="10-khazad-dum",when="제3시대 3019년",map="erebor_hall",weather="clear",win=["rout"],lose=["frodo"],limit=7,
		army=["aragorn","gandalf","legolas","gimli","boromir","frodo","samwise","merry","pippin"],
		enemy=["cave_troll","moria_goblin","goblin_spear","goblin_bow","orc_captain","goblin_shield","moria_goblin","goblin_shaman","goblin_bow"],
		waves=[[2,true,["moria_goblin","goblin_spear","goblin_bow"]],[3,true,["goblin_prowler","goblin_spear","goblin_shield"]],[4,true,["cave_troll","goblin_bow","moria_goblin","orc_captain"]]]},
	{name="크하잣둠의 다리",score="10-khazad-dum",when="제3시대 3019년",map="erebor_hall",weather="dark",win=["reach","frodo"],lose=["frodo"],limit=6,
		army=["gandalf","aragorn","legolas","gimli","boromir","frodo","samwise","merry","pippin"],
		enemy=["orc_captain","goblin_bow","moria_goblin","goblin_spear","goblin_bow","cave_troll","goblin_shield"],
		waves=[[2,true,["balrog"],0],[3,true,["cave_troll","goblin_spear","goblin_bow","goblin_prowler"]]]},
	{name="아몬 헨",when="제3시대 3019년",map="lothlorien",weather="clear",win=["slay","lurtz"],lose=["merry","pippin"],limit=6,
		army=["boromir","merry","pippin"],
		enemy=["lurtz","uruk_scout","uruk_scout_archer","uruk_scout","ugluk","uruk_scout"],
		waves=[[3,false,["aragorn","legolas","gimli"]],[3,true,["uruk_scout","uruk_scout","uruk_scout_archer"]]]},
	{name="헬름 협곡",when="제3시대 3019년",map="helms_deep",weather="rain",win=["hold",8],lose=["theoden_foot"],
		army=["theoden_foot","aragorn","legolas","gimli","gamling","rohan_swordshield","rohan_archer","rohan_spear","rohan_swordshield"],
		enemy=["uruk_captain","uruk_swordshield","uruk_pike","uruk_crossbow","uruk_berserker","uruk_sapper","uruk_swordshield2","uruk_pike","uruk_swordshield"],
		waves=[[2,true,["uruk_swordshield","uruk_pike"]],[3,true,["uruk_swordshield","uruk_pike","uruk_berserker2"]],[5,true,["isengard_troll","uruk_crossbow","uruk_pike"]],[7,true,["isengard_troll","uruk_berserker"]],[7,false,["gandalf_white_mounted","eomer","rohan_rider"]]]},
	{name="오스길리아스 퇴각",when="제3시대 3019년",map="amon_sul",weather="fog",win=["reach","faramir"],lose=["faramir"],limit=7,
		army=["faramir","madril","damrod","osgiliath_veteran","osgiliath_spearshield","osgiliath_bow","ithilien_ranger"],
		enemy=["gothmog","morannon_orc","orc_spearman","orc_archer","orc_swordshield","mordor_uruk"],
		waves=[[2,true,["nazgul_fellbeast"],0],[4,true,["morannon_orc","orc_spearman"],0]]},
	{name="펠렌노르 평원",when="제3시대 3019년",map="pelennor",weather="gale",win=["slay","witchking_fellbeast"],lose=[],limit=7,
		army=["theoden","eomer","rohan_rider","rohan_royal_guard_mounted","rohan_rider","eowyn_mounted","rohan_outrider","merry","rohan_archer"],
		enemy=["witchking_fellbeast","gothmog","morannon_orc","orc_spearman","haradrim_raider","haradrim_bow","orc_sword"],
		waves=[[3,true,["mumakil"]],[4,false,["aragorn","legolas","gimli"]]]},
	{name="검은 문",when="제3시대 3019년",map="black_gate",weather="dark",win=["hold",8],lose=["aragorn_blackgate"],
		army=["aragorn_blackgate","gandalf_white","legolas","gimli","eomer","imrahil","warrior_minas_tirith","gondor_archer","pippin"],
		enemy=["mouth_of_sauron","morannon_orc","orc_spearman","war_troll","orc_archer","mordor_uruk","morannon_orc"],
		waves=[[3,true,["nazgul_fellbeast","morannon_orc"]],[4,false,["gwaihir"]],[5,true,["war_troll","orc_spearman","mordor_uruk"]],[7,true,["morannon_orc","orc_swordshield"]]]}
]
var r

func now(): return LIST[r.trial-FIRST] if r.trial>=FIRST and r.trial<200 else null

func called(id):
	return r.g.roster[id].name.split("(")[0]

func goal(e):
	match e.win[0]:
		"slay": return called(e.win[1])+" 처치"
		"hold": return "%d라운드 생존"%e.win[1]
		"reach": return called(e.win[1])+" 탈출"
	return "적 전멸"

func price(e):
	return "  ·  ".join(e.lose.map(func(id):return called(id)+" 전사")) if e.lose else "아군 전멸"

# The last honour differs by battle: speed where there is something to do, survival where there is not.
func honours(e): return ["승리","영웅 전원 생존","%d라운드 이내"%e.limit if e.has("limit") else "전사 2명 이하"]

func stars(name): return int(r.state.legacy.get("sagas",{}).get(name,0))

# A small group of hobbits holds the hill. No individual Ringwraith
# gets the five-wound named-boss bonus, including the first arrival.
func shadow(u):
	u.name="나즈굴"
	u.leader=false
	u.a=1
	u.f=4
	u.d=4
	u.w=1
	u.hp=1
	u.m=0
	u.t=0
	u.will=1

func settle_in():
	for u in r.g.units:
		u.starting = true
		if u.evil and now().get("nine",false):shadow(u)
		elif u.leader:
			# A named lord outlasts a single round of blows.
			u.w = maxi(u.w,5)
			for key in now().get("lord",{}):
				u[key] = now().lord[key]
			u.hp = int(u.w)
			u.stout = 2

func fallen(id): return not r.g.units.any(func(u):return u.id==id and u.hp>0 and not u.evil)

func check():
	var g = r.g
	var e = now()
	var foes = g.units.filter(func(u):return u.hp>0 and u.evil)
	var ours = g.units.filter(func(u):return u.hp>0 and not u.evil)
	if not ours or e.lose.any(fallen):
		g.outcome = "패배"
	elif e.win[0]=="slay":
		if not foes.any(func(u):return u.id==e.win[1]):
			g.outcome = "승리"
	elif e.win[0]=="reach":
		if ours.any(func(u):return u.id==e.win[1] and u.cell.x>=16):
			g.outcome = "승리"
	elif not foes and not e.get("waves",[]).any(func(w):return w[1] and w[0]>g.cycle):
		g.outcome = "승리"

func doors(w):
	if now().get("nine",false):
		return RING.flank(r.g,w[0]==now().waves[1][0],w[2].size())
	var out = []
	var x = (w[3] if w.size()>3 else 16) if w[1] else 0
	for y in r.DOORS:
		for k in 2:
			var c = Vector2i(absi(x-k),y)
			if out.size()<w[2].size() and c not in out and c not in r.g.land.blocks and not r.g.occupant(c):
				out.append(c)
				break
	return out

# Companies that step onto the field when the next round opens.
func coming():
	var e = now()
	return e.get("waves",[]).filter(func(w):return w[0]==r.g.cycle+1) if e else []

func round_end():
	var g = r.g
	var e = now()
	check()
	if g.outcome:
		return
	if e.win[0]=="hold" and g.cycle>=e.win[1]:
		g.outcome = "승리"
		r.record_trial()
		return
	for w in coming():
		var at = doors(w)
		for i in at.size():
			var u = g.make_unit(w[2][i],at[i])
			u.evil = w[1]
			u.facing = 1 if at[i].x<8 else -1
			r.company.shape_any(u)
			if u.evil and e.get("nine",false):shadow(u)
			g.glow.at_unit(g.glow.DREAD if u.evil else g.glow.BLESS,u)
		if at:
			var first = g.occupant(at[0])
			g.show_cutin(first,"증원")
	g.valor.pair_up()

func record():
	var g = r.g
	var e = now()
	var mine = g.units.filter(func(u):return not u.evil)
	var lost = mine.filter(func(u):return u.hp<=0)
	var won = [true,not lost.any(func(u):return u.hero),g.cycle<=e.limit if e.has("limit") else lost.size()<=2]
	var names = honours(e)
	for i in range(1,3):
		r.notes.append([names[i],won[i]])
	var n = won.count(true)
	if not r.state.legacy.has("sagas"):
		r.state.legacy.sagas = {}
	r.state.legacy.sagas[e.name] = maxi(stars(e.name),n)
	return n

# ---- the computer's part: runners run, the small folk stay out of reach
func steer(u):
	var e = now()
	if not e or u.evil:
		return []
	var g = r.g
	var run = e.win[0]=="reach" and u.id==e.win[1]
	if not run and not (u.id in e.lose and u.f<=3):
		return []
	var way = {}
	if run:
		for y in g.BOARD.y:
			var f = g.land.field(Vector2i(16,y),u)
			for c in f:
				way[c] = mini(way.get(c,999),f[c])
	var best = []
	var top = -INF
	for c in g.paths:
		var near = 9
		for v in g.valor.foes(u,99):
			near = mini(near,RULES.distance(v.cell,c)-int(v.reach>1))
		var worth = -way.get(c,999)*2.0+mini(near,3)*2.5 if run else mini(near,6)*2.0-g.spent[c]*.1
		if c in g.land.fires:
			worth -= 20
		if worth>top:
			top = worth
			best = g.paths[c]
	return best

# ---- the list: twelve battles in the order they were fought
func menu(m):
	var h = m.h
	var g = m.g
	var total = 0
	for e in LIST:
		total += stars(e.name)
	h.gem(Vector2(48,122),9,m.GOLD)
	m.text("%d / %d"%[total,LIST.size()*3],68,131,22,m.GOLD)
	for i in LIST.size():
		var e = LIST[i]
		var box = Rect2(32+(i%4)*306,148+int(i/4)*184,298,176)
		m.buttons.append([box,"trial",FIRST+i])
		if h.sunk(box):
			box.position.y += 3
		var got = stars(e.name)
		h.plate(box,m.GOLD if got else m.LINE,m.INK)
		var bg = m.texture(r.ground(e.map))
		var size = bg.get_size()
		var part = Rect2(size.x*.12,size.y*.30,size.x*.76,size.x*.76*92/290)
		h.draw_texture_rect_region(bg,Rect2(box.position+Vector2(4,4),Vector2(290,92)),part,Color(1.1,1.1,1.12))
		for k in 2:
			var id = (e.win[1] if e.win[0]=="slay" else e.enemy[0]) if k else (e.lose[0] if e.lose and e.lose[0] not in ["frodo","merry","bilbo"] else e.army[0])
			var at = box.position+Vector2(226 if k else 66,91)
			m.stand(id,at,1.06,Rect2(at-Vector2(62,87),Vector2(124,92)))
		m.text(e.name,box.position.x+14,box.position.y+121,h.fit(e.name,206,21),m.GOLD)
		m.text(e.when.trim_prefix("제"),box.position.x,box.position.y+153,18,m.GRAY,286,HORIZONTAL_ALIGNMENT_RIGHT)
		m.text(goal(e),box.position.x+14,box.position.y+154,h.fit(goal(e),150,20),m.TEXT)
		for k in 3:
			h.gem(Vector2(box.end.x-62+k*22,box.position.y+114),10,m.GOLD,k<got)
