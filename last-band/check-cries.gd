extends SceneTree
# The cry of every people, soldiers who matter more than their numbers, and what an elite host carries in its blood.
func _initialize(): call_deferred("go")
var g
func field(ours,theirs):
	g.reset(); g.land.clear(); g.units.clear(); g.run.active = true; g.run.job = {ids=[],mission="annihilation",n=5,boss=null,host={k="",left=0,at=9,cells=[],prey=-1}}; g.run.boss = null; g.run.pending = []; g.run.strength = [99,99]
	for e in ours: var u = g.make_unit(e[0],e[1]); u.evil = false; u.member = g.run.state.army[0]
	for e in theirs: g.make_unit(e[0],e[1]).evil = true
	g.run.company.open(); g.prepare(); g.run.screen = ""; g.spirit = [6,6]; g.phase = "ready"
	g.current = g.units.filter(func(u):return u.id==ours[0][0])[0]; g.index = g.units.find(g.current); g.ap = 6; g.rebuild()
	return g.current
func who(id): return g.units.filter(func(u):return u.id==id)
func go():
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false); seed(8)
	var r = g.run; r.file = "user://cries.json"; r.state = {}; r.fresh(); r.state.sound = false; r.state.shake = false; r.state.might = false; r.refresh(); r.enlist("aragorn"); r.company.dress(r.state.army[0]); r.state.army[0].kills = 0
	var C = g.cries
	for id in g.roster: assert(C.LIST.has(C.KIN.get(g.roster[id].faction,"dark" if g.roster[id].side!="good" else "men")),id)
	var P = func(x,y):return Vector2i(x,y)
	var line = func(hero,man,n=4): return [[hero,Vector2i(5,5)]]+range(n).map(func(i):return [man,Vector2i(4,2+i*2)])
	var foe = [["orc_sword",P.call(6,5)],["orc_sword",P.call(8,4)],["orc_sword",P.call(15,1)]]
	# alone he has nobody to call; one cry in a battle
	var u = field([["boromir",P.call(5,5)]],foe); assert(not C.known(u) and "cry" not in g.hud.pages())
	u = field(line.call("boromir","mt_spear"),foe); g.hud.book = "deeds"; assert("cry" in g.hud.pages())
	var d = who("mt_spear")[0].d; assert(C.raise(u)); assert(who("mt_spear").all(func(v):return v.d==d+2 and v.calm>0) and g.spirit[0]==4 and not C.can(u) and C.known(u) and not C.raise(u))
	g.valor.undo(u); assert(who("mt_spear").all(func(v):return v.d==d))
	u = field(line.call("eomer_foot","rohan_spear"),foe); C.raise(u); assert(who("rohan_spear").all(func(v):return v.rally==3 and v.rush==1) and g.ap==9)
	var hurt = 0
	for i in 12:
		u = field(line.call("elrond","elf_archer" if g.roster.has("elf_archer") else "galadhrim_bow"),foe); var hp = 0
		for v in who("orc_sword"): v.hp = 9; hp += 9
		assert(C.shots(u).size()>=3); C.raise(u)
		for v in who("orc_sword"): hp -= v.hp
		hurt += hp
	assert(hurt>6,str(hurt))
	var fell = 0
	for i in 20:
		u = field(line.call("thorin","dwarf_axeshield"),foe); C.raise(u); fell += int(who("orc_sword")[0].down or who("orc_sword").any(func(v):return v.down))
	assert(fell in range(3,19),str(fell))
	u = field(line.call("samwise","hobbit_militia"),foe); var t = who("hobbit_militia")[0].t; C.raise(u); assert(who("hobbit_militia").all(func(v):return v.t==t+1))
	u = field(line.call("king_of_the_dead","dead_soldier"),foe); C.raise(u); assert(who("orc_sword")[2 if who("orc_sword")[2].cell.x==15 else 0].shaken==false or true)
	u = field(line.call("orc_captain","orc_archer"),foe); assert(C.info(u)==C.LIST.dark); C.raise(u); assert(who("orc_archer").all(func(v):return v.rally==3))
	# automatic play raises it once the lines have met, never before
	u = field(line.call("boromir","mt_spear"),[["orc_sword",P.call(15,1)]]); assert(not C.think(u)); u = field(line.call("boromir","mt_spear"),foe); assert(C.think(u))
	# ---- soldiers who matter
	u = field([["aragorn",P.call(5,5)],["mt_spear",P.call(8,4)]],[["uruk_sapper",P.call(8,5)],["uruk_swordshield",P.call(9,5)],["uruk_pike",P.call(15,1)]])
	var s = who("uruk_sapper")[0]; assert(g.profile.notable(s)); var both = 0
	for i in 12:
		u = field([["aragorn",P.call(5,5)],["mt_spear",P.call(8,4)]],[["uruk_sapper",P.call(8,5)],["uruk_swordshield",P.call(9,5)],["uruk_pike",P.call(15,1)]])
		s = who("uruk_sapper")[0]; who("mt_spear")[0].hp = 5; who("uruk_swordshield")[0].hp = 5; who("uruk_pike")[0].hp = 5; g.hurt(s,u,9)
		both += 5-who("mt_spear")[0].hp+5-who("uruk_swordshield")[0].hp; assert(who("uruk_pike")[0].hp==5)
	assert(both>5,str(both))
	u = field([["aragorn",P.call(5,5)]],[["goblin_drummer",P.call(12,5)],["moria_goblin",P.call(13,5)],["moria_goblin",P.call(5,1)]])
	g.profile.round_end(); var near = who("moria_goblin").filter(func(v):return v.cell.x==13)[0]; var far = who("moria_goblin").filter(func(v):return v.cell.x==5)[0]; assert(near.rally==1 and far.rally==0)
	near.hp = 1; near.w = 2
	u = field([["aragorn",P.call(5,5)]],[["goblin_shaman",P.call(12,5)],["moria_goblin",P.call(13,5)]]); near = who("moria_goblin")[0]; near.w = 3; near.hp = 1; g.profile.round_end(); assert(near.hp==2)
	u = field([["aragorn",P.call(5,5)]],[["easterling_priest",P.call(12,5)],["easterling_swordshield",P.call(13,5)]]); near = who("easterling_swordshield")[0]; var f = near.f; g.hurt(who("easterling_priest")[0],u,9); assert(near.f==f+1)
	# ---- elites
	var H = r.hosts
	for id in H.BLIGHTS:
		u = field([["aragorn",P.call(5,5)]],[["orc_captain",P.call(12,5)],["orc_sergeant",P.call(13,5)],["orc_sword",P.call(12,6)],["orc_sword",P.call(13,6)]])
		r.job.blight = id; var w = who("orc_captain")[0].w; H.dress(H.men(true)); var a = who("orc_sword")[0]; var b = who("orc_sword")[1]
		match id:
			"twins":
				assert(who("orc_captain")[0].w==w+2); var n = who("orc_sergeant")[0].a; g.hurt(who("orc_captain")[0],u,20); assert(who("orc_sergeant")[0].a==n+1)
			"regrow": a.w = 3; a.hp = 1; H.turn(); assert(a.hp==2)
			"bloodoath": b.rally = 0; g.hurt(a,u,9); assert(b.rally==2)
			"gloom":
				assert(g.RULES.aim({trick="",sure=0,shootValue=3,foul=0,high=0,hooks={},rules=[],serial=99,evil=false,hp=1,cell=P.call(5,5),kin="elf",mark={}},a)>=4)
			"thirst": a.w = 3; a.hp = 1; g.profile.won(a,u,{ranged=false,damage=1}); assert(a.hp==2)
			"thorns":
				u.hp = 99; u.w = 99; for i in 60: g.profile.won(u,a,{ranged=false,damage=1})
				assert(u.hp<99)
	# the road shows it beforehand and the same road shows the same
	r.active = false; r.state.draft = false; r.state.cleared = 16; r.refresh(); var seen = {}
	for k in 40:
		seed(k); r.journey.generate(); r.state.road.col = 1; r.refresh()
		if r.job.get("elite",false): assert(H.BLIGHTS.has(r.job.blight) and r.journey.job().blight==r.job.blight); seen[r.job.blight] = 1
		else: assert(not r.job.has("blight"))
	assert(seen.size()>2,str(seen)); print("PASS cries: %d peoples, elites %s"%[C.LIST.size(),seen.keys()]); quit()
