extends SceneTree
# The watch, brutal powers, omens, grades and the sound bank.
var g
func _init():
	call_deferred("go")

func field(list):
	g.reset()
	g.land.clear()
	g.land.arena_id = "pelennor"
	g.land.sky = "clear"
	g.units.clear()
	var out = []
	for e in list:
		var u = g.make_unit(e[0],e[1])
		u.evil = e[2]
		out.append(u)
	g.prepare()
	g.omen = {}
	return out

func play(until):
	for k in 500:
		if g.phase in ["might","shield","dare"]:g.answer(false)
		if until.call():return true
		g._process(.03)
	return false

func go():
	seed(21)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.run.file = "user://check-omens.json"
	g.run.fresh()
	g.run.refresh()
	g.run.state.sound = true
	var A = g.arts
	# ---- the watch: one arrow at the first step into range, then the walk goes on
	var shots = 0
	var wounds = 0
	for i in 50:
		var u = field([["orc_sword",Vector2i(14,5),true],["gondor_archer",Vector2i(3,5),false],["orc_sword",Vector2i(16,0),true],["aragorn",Vector2i(0,10),false]])
		var orc = u[0]
		var archer = u[1]
		while g.current!=archer:g.next_turn()
		assert(A.can_watch(archer))
		g.hud.act(2)
		assert(archer.watch and not archer.guard and g.current!=archer)
		while g.current!=orc:g.next_turn()
		archer.watch = true
		archer.reach = 8
		var road = []
		for x in range(13,8,-1):road.append(Vector2i(x,5))
		assert(g.paths.has(road[2]))
		var met = A.ambush(orc,road)
		assert(met and met[1]==archer and g.RULES.distance(road[met[0]],archer.cell)==8)
		road = g.paths[road[3]]
		var life = orc.hp
		g.target = null
		g.auto = false
		g.move_to(road)
		assert(play(func():return g.phase=="art"))
		assert(not archer.watch and orc.cell.x>=11)
		shots += 1
		assert(orc.hp==life) # still in the air
		assert(play(func():return A.arrow.is_empty()))
		wounds += int(orc.hp<life)
		assert(archer.hp==archer.w)
	assert(wounds>2 and wounds<45)
	# begins anew every turn, falls with the archer
	var w = field([["gondor_archer",Vector2i(3,5),false],["orc_sword",Vector2i(12,5),true]])
	w[0].watch = true
	g.topple(w[0],true)
	assert(not w[0].watch)
	# ---- a troll chooses; each power does what it says
	var troll = ""
	for id in g.SHOWCASE:
		if g.roster[id].mm>=60 and "troll" in id and not "mounted" in g.roster[id].traits:troll = id
	var t = field([[troll,Vector2i(8,5),false],["orc_sword",Vector2i(7,5),true],["orc_sword",Vector2i(9,5),true],["orc_sword",Vector2i(16,1),true]])
	assert(t[0].powers==A.POWERS)
	while g.current!=t[0]:g.next_turn()
	g.spirit[0] = 3
	g.ap = 6
	g.hud.act(0)
	assert(g.hud.book=="powers" and g.hud.entries()==A.POWERS)
	g.hud.open_page("barge")
	assert(g.arting and t[0].skill=="barge" and g.focus==t[0].cell)
	g.use_art(t[0].cell)
	assert(t.slice(1,3).all(func(v):return v.hp<=0 or v.down and g.RULES.distance(v.cell,t[0].cell)>=2) and g.spirit[0]==2)
	assert(play(func():return g.phase=="ready") and g.current==t[0])
	var tough = field([[troll,Vector2i(8,5),false],["warrior_minas_tirith",Vector2i(9,5),true],["orc_sword",Vector2i(16,1),true]])
	tough[1].d = 9
	var plain = g.RULES.bite(tough[0],tough[1],false,false)
	tough[0].rip = true
	assert(g.RULES.bite(tough[0],tough[1],false,false)>plain)
	tough[0].rip = false
	# the computer uses more than one of them
	var used = {}
	for i in 40:
		seed(i)
		var f = field([[troll,Vector2i(8,5),true],["warrior_minas_tirith",Vector2i(7,5),false],["warrior_minas_tirith",Vector2i(9,5),false],["aragorn",Vector2i(8+i%2,4),false]])
		if i%3==0:f[2].cell = Vector2i(3,8)
		while g.current!=f[0]:g.next_turn()
		g.spirit[1] = 3
		var e = A.best(f[0],g.appraise(f[1]).value)
		if e.cell!=g.ZERO:used[f[0].skill] = true
		f[0].spent_power = f[0].skill
		e = A.best(f[0],g.appraise(f[1]).value)
		if e.cell!=g.ZERO:used[f[0].skill] = true
	assert(used.size()>1)
	# ---- omens: told one round before, harmless to the battle's own dice, each does its work
	var O = g.omens
	var told = {}
	for n in 60:
		field([["aragorn",Vector2i(4,5),false],["warrior_minas_tirith",Vector2i(4,6),false],["orc_sword",Vector2i(10,5),true],["orc_captain",Vector2i(11,5),true]])
		g.land.arena_id = ["pelennor","erebor_hall","amon_sul"][n%3]
		g.run.trial = -1
		g.run.faction = 0
		g.run.state.cleared = n
		seed(9)
		var before = randi()
		seed(9)
		O.lots(true)
		assert(randi()==before)
		if g.omen:
			told[g.omen.id] = true
			assert(O.fits(g.omen.id) and g.omen.at in [3,4])
	g.run.state.cleared = 0
	assert(told.size()>=6)
	for id in O.LIST:
		var u = field([["aragorn",Vector2i(4,5),false],["warrior_minas_tirith",Vector2i(4,6),false],["gondor_archer",Vector2i(3,6),false],["orc_sword",Vector2i(10,5),true],["orc_captain",Vector2i(11,5),true]])
		g.cycle = 2
		g.omen = {id=id,at=3,cells=[],rung=false}
		if id in O.RAIDS:g.omen.crew = ["warg_rider","warg_rider","orc_tracker"]
		var many = g.units.size()
		assert(O.due())
		O.turn()
		assert(g.omen.rung and (g.omen.cells.size()>0)==O.info()[4])
		if id=="kingsfoil":
			u[0].cell = g.omen.cells[0]
			u[0].hp = 1
		if id=="rockfall":assert(O.hot(g.omen.cells[0]))
		if id in O.RAIDS:
			assert(g.omen.cells.size()==3 and g.omen.cells.all(func(c):return c.x==0 if id=="rear" else c.y in [0,10]))
			u[1].cell = g.omen.cells[1] # one gap is held shut
		var foul = u[2].foul
		g.cycle = 3
		O.turn()
		match id:
			"eagles":assert(u[4].hp<u[4].w or u[4].down)
			"rear","flank":assert(g.units.size()==many+2 and g.units.slice(many).all(func(v):return v.evil and v.hp>0 and g.occupant(v.cell)==v))
			"horns":assert(u[0].rally==2 and u[3].rally==0)
			"drums":assert(u[0].rally==0 and u[3].rally==2)
			"kingsfoil":assert(u[0].hp==2)
			"dawn","screech":assert(not u[0].shaken and not u[4].shaken)
			"mist":
				assert(u[2].foul==foul+1)
				g.cycle = 5
				O.turn()
				assert(u[2].foul==foul)
		assert(not O.on())
	# raiders belong to the people we fight, and only to those who send any
	field([["aragorn",Vector2i(4,5),false],["orc_sword",Vector2i(10,5),true]])
	assert(O.raiders()==O.RAIDERS.mordor and O.fits("rear"))
	field([["orc_sword",Vector2i(4,5),false],["aragorn",Vector2i(10,5),true]])
	assert(O.raiders()==[] and not O.fits("flank"))
	for f in O.RAIDERS:for id in O.RAIDERS[f]:assert(g.roster.has(id))
	# relics are never for sale
	assert(not g.run.has_method("unlock"))
	for n in 60:
		seed(n)
		g.run.fresh()
		g.run.refresh()
		g.run.state.draft = false
		g.run.enlist("aragorn")
		g.run.state.cleared = n
		var J = g.run.journey
		J.r = g.run
		J.s = g.run.state
		J.plan() if J.has_method("plan") else null
		var stop = J.stall()
		assert(stop.size() in [3,4] and stop.all(func(o):return o.kind!="relic" and o.cost>0))
	# ---- grades fall with losses and time
	var m = field([["aragorn",Vector2i(4,5),false],["warrior_minas_tirith",Vector2i(4,6),false],["warrior_minas_tirith",Vector2i(5,6),false],["orc_sword",Vector2i(10,5),true]])
	g.run.active = false
	g.run.trial = -1
	g.cycle = 4
	assert(g.run.judge()=="S")
	m[1].hp = 0
	g.cycle = 7
	assert(g.run.judge() in ["A","B"])
	m[0].hp = 0
	g.cycle = 12
	assert(g.run.judge()=="C")
	# ---- every voice is there, takes alternate
	for kind in g.foley.TAKES:
		assert(g.foley.TAKES[kind].all(func(s):return s.get_length()>.1))
	var takes = []
	for i in 6:
		g.foley.play("flesh")
		takes.append(g.foley.last.flesh)
	for i in 5:assert(takes[i]!=takes[i+1])
	for u in ["aragorn","legolas","gimli","orc_captain"]:assert(g.foley.HORNS.has(g.hud.people(g.roster[u].merged({id=u}))))
	print("PASS watch, brutal powers, omens, grades, voices: %d arrows %d wounds, powers used %s, omens drawn %d"%[shots,wounds,used.keys(),told.size()])
	quit()
