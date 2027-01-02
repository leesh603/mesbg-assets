extends SceneTree
# Every lord's attacks and moods, their answers, and what every land does.
func _initialize(): call_deferred("go")
var g
var r
const AT = {war_troll=4,saruman=9,witchking_fellbeast=14,mouth_of_sauron=19,goblin_king=24,azog=29,smaug=34,sauron=39,glaurung=44,carcharoth=49,ungoliant=54,gothmog_balrog=59,ancalagon=64,morgoth=69}
func field(lord,map="",_s=0):
	var stage = AT[lord]
	r.fresh(); r.refresh()
	r.state.sound = false; r.state.draft = false; r.state.gold = 99999; r.state.goal = 70; r.state.cleared = stage; r.state.bought = 9
	for id in ["aragorn","legolas","gimli","mt_spear","mt_swordshield","gondor_archer","rohan_rider","mt_spear"]:
		if g.roster.has(id): r.enlist(id)
	r.journey.generate(); r.state.road.col = 6; r.state.road.lane = 0; r.state.road.foiled = true
	r.refresh(); r.camp(); r.auto_pick()
	r.start(); r.fight()
	if map: # the land under their feet, whatever the road says
		r.job.erase("scene"); g.land.arena_id = map; r.realms.lay()
func go():
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	r = g.run; r.file = "user://lords.json"
	var L = r.lords
	seed(11)
	for level in r.LEVELS: # no chapter of any level ends without its lord
		for i in range(4,70,5):
			var e = r.data.stages[level][i]
			assert(e.boss in L.LORDS and e.boss in e.bossAll and e.mission=="commander","%s %d"%[level,i])
	var n = 0
	for id in L.LORDS:
		var e = L.LORDS[id]
		assert(g.roster.has(id),id)
		for k in e.moves+e.get("later",[]):
			assert(L.KINDS.has(k),k)
			assert(g.foley.BOSS_SOUND.has(k),k)
		field(id)
		assert(r.boss and r.boss.id==id,id)
		var b = r.boss
		L.plan().turn = 0
		for step in e.moves.size():
			L.plan().kind = ""
			L.threaten(L.men())
			assert(L.kind()==e.moves[step],id)
			assert(not r.warning or L.KINDS[L.kind()][1])
			L.marked(); L.ground(); L.lure(L.men()[0].cell,L.men()[0])
			var keep = b.d
			var free = b.get("open",false)
			for u in L.men(): u.hp = 9; u.w = 9
			L.release()
			assert(b.open and (free or b.d<keep),id)
			assert(L.kind()=="" and r.warning==[])
			assert(g.units.filter(func(u):return u.hp>0 and u.cell in g.land.blocks).is_empty(),id+" "+e.moves[step])
			var where = {}
			for u in g.units:
				if u.hp>0:
					assert(u.cell not in where,id+" two on a tile "+e.moves[step]); where[u.cell] = true
			n += 1
		b.w = 9
		for step in 2:
			b.hp = 6-3*step
			var hp = b.hp
			r.check()
			assert(r.rage==step+1,id)
			assert(b.hp==hp and r.boss==b and b in g.units)
		L.burdens(b)
		r.job = JSON.parse_string(JSON.stringify(r.job)) # a resumed battle reads the same page
		L.plan().kind = ""
		L.threaten(L.men()); L.cells(); L.marked(); L.release()
	print("PASS lords: %d attacks"%n)
	# answers
	field("saruman","orthanc",9)
	var b = r.boss
	var hero = L.men().filter(func(u):return u.hero)[0]
	hero.will = 0
	L.plan().merge({kind="목소리",who=hero.serial},true)
	assert(L.marked().size()==1)
	L.release(); assert(hero.bound==1)
	hero.bound = 0
	var side = g.RULES.neighbours(b.cell).filter(func(c):return c in g.cells and not g.occupant(c) and c not in g.land.blocks)
	hero.cell = side[0]
	L.plan().merge({kind="목소리",who=hero.serial},true)
	assert(L.marked()==[]); L.release(); assert(hero.bound==0)
	field("azog","erebor",9)
	var v = L.men()[0]; v.hp = 5; v.w = 5
	for u in L.men(): if u!=v: u.cell = Vector2i(0,0)
	L.plan().merge({kind="처형",who=v.serial},true)
	L.release(); assert(v.hp==3,str(v.hp))
	field("goblin_king","mirkwood",9)
	L.plan().turn = 1; L.plan().kind = ""
	L.threaten(L.men()); assert(L.kind()=="소집")
	var before = r.alive(true).size()
	var c = L.cells()
	L.men()[0].cell = c[0]
	L.release(); assert(r.alive(true).size()==before+c.size()-1)
	field("witchking_fellbeast","pelennor",14)
	assert(r.boss.w>=7)
	var might = [r.boss.s,r.boss.a]
	r.boss.w = 9; r.boss.hp = 6; r.check() # first he grows fiercer in the saddle
	assert(r.boss.id=="witchking_fellbeast" and r.boss.a==might[1]+1 and L.next() in ["강하","비명"])
	r.boss.hp = 3; r.check() # then he falls, and is no weaker for it
	assert(r.boss.id=="witchking_foot_mace" and not "flying" in r.boss.traits and L.next() in ["강타","비명"] and r.boss.leader)
	assert(r.boss.s>=might[0] and r.boss.a==might[1]+2,str([r.boss.s,r.boss.a]))
	field("smaug","erebor",9)
	var bow = L.men().filter(func(u):return u.bow)[0]
	assert(g.RULES.threshold_for(bow,r.boss,true,false)<=g.RULES.threshold_for(bow,r.boss.duplicate().merged({soft=0},true),true,false))
	print("PASS answers")
	# lands
	for map in g.land.LOOKS:
		assert(r.realms.LANDS.has(map),map)
		field("war_troll",map,9)
		var R = r.realms
		assert(R.on() and R.text() and R.of({map=map,mission=""}))
		for u in g.units: u.hp = 9; u.w = 9
		if R.danger():
			r.boss = null
			g.cycle = 3; r.warning = []
			R.turn(); assert(R.due() and R.cells(),map)
			var hot = R.cells()[0]; assert(g.omens.hot(hot))
			g.cycle = 4; R.turn(); assert(not R.due(),map)
			R.turn(); assert(not R.due()); g.cycle = 6; R.turn(); assert(R.due(),map)
		else:
			assert(R.cells(),map)
			var u = L.men()[0]
			for w in L.men(): if w.faction not in g.RULES.ELVES and not w.hero and w.mm<60: u = w
			u.cell = R.cells()[0]; u.hp = 3
			var gold = r.state.gold; var had = g.spirit[0]; g.spirit[0] = 0
			R.visit(u); R.round_end()
			match R.kind():
				"web": assert(u.bound==1,map)
				"hoard": assert(r.state.gold==gold+15)
				"fire": assert(g.spirit[0]==1)
				"heal": assert(u.hp==4)
		R.ground()
	print("PASS lands")
	# every lord fought out by automatic play
	var tally = {}
	for id in L.LORDS:
		seed(77); field(id); g.auto = true
		for u in L.men(): # men fit to stand there
			u.f += 3; u.d += 3; u.w += 5; u.hp = u.w; u.a += 1
		var kinds = {}
		for step in 5000:
			g._process(1.0)
			if L.kind(): kinds[L.kind()] = true
			if g.outcome: break
		tally[id] = "%s r%d %d"%["W" if g.outcome=="승리" else ("L" if g.outcome else "?"),g.cycle,kinds.size()]
		assert(g.outcome,id)
	print("PASS fought ",tally)
	quit()
