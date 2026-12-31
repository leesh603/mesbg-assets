extends SceneTree
const BONDS=preload("res://bonds.gd")
func _initialize():call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.suspend.on=false
	var r=g.run
	r.file="user://check-bonds.json"
	r.fresh()
	r.refresh()
	r.state.sound=false
	r.state.draft=false
	r.state.goal=70
	r.state.bought=9
	r.state.cleared=14
	for id in ["aragorn","legolas","gimli","mt_spear","mt_swordshield","gondor_archer","mt_spear","mt_spear"]:
		r.enlist(id)
	for m in r.state.army:m.field=true
	var m=g.hud.menu
	m.g=g
	m.r=r
	m.s=r.state
	var rows=BONDS.matches(m,r.state.army)
	assert(rows.size()==44)
	for row in rows:
		for p in row.pair:assert(g.roster[p[0]].hero,str(row))
	assert(rows.filter(func(row):return row.count==2).size()==3)
	assert(BONDS.gains(m,[{id="boromir"}]).contains("곤도르의 두 칼"))
	var base=g.roster.mt_spear
	for n in range(1,7):
		var u=base.duplicate(true)
		var list=[]
		for i in n:list.append({id="mt_spear"})
		r.company.bind(u,list)
		assert(u.courage==base.courage+int(n>=2) and u.d==base.d+int(n>=4))
	r.journey.generate()
	r.state.road.col=6
	r.state.road.lane=0
	r.state.road.foiled=true
	r.refresh()
	r.camp()
	r.start()
	assert(r.screen=="deploy" and r.boss)
	var hero=g.units.filter(func(u):return u.id=="aragorn")[0]
	assert(not hero.has("bond_used") and hero.muster==6)
	r.fight()
	var saved=g.elapsed
	g.arrival.start(g)
	assert(g.arrival.id=="witchking_fellbeast")
	for i in 10:g._process(.1)
	assert(saved==g.elapsed)
	var skip=InputEventKey.new()
	skip.pressed=true
	skip.keycode=KEY_SPACE
	g._input(skip)
	assert(not g.arrival.id)
	for key in g.arrival.TITLES:
		r.job.boss=key
		g.arrival.start(g)
		for j in 50:
			if not g.arrival.id:break
			g.arrival.step(g,.1)
		assert(not g.arrival.id)
	for u in g.units:u.cell=Vector2i(14,2)
	hero.cell=Vector2i(3,4)
	hero.bound=0
	hero.erase("bond_used")
	assert(BONDS.bonus(g,hero)==0)
	var guard=g.units.filter(func(u):return u.id=="mt_spear")[0]
	guard.cell=Vector2i(2,4)
	assert(BONDS.bonus(g,hero)==1)
	var partner=hero.pals[0][0]
	partner.cell=Vector2i(4,4)
	g.valor.close_ties()
	assert(hero.tie==1 and BONDS.bonus(g,hero)==2)
	assert(BONDS.bonus(g,hero)==1)
	guard.hp=0
	assert(BONDS.bonus(g,hero)==0)
	partner.hp=0
	g.valor.close_ties()
	assert(not hero.tie)
	g.units.clear()
	var e=g.make_unit("witchking_fellbeast",Vector2i(2,4))
	var v=g.make_unit("khamul_mounted",Vector2i(4,4))
	g.valor.pair_up()
	g.valor.close_ties()
	assert(e.tie and v.tie)
	v.evil=false
	g.valor.pair_up()
	g.valor.close_ties()
	assert(not e.tie and not v.tie)
	# The camp list and the field must agree at both sides of the 3-hex limit.
	for row in BONDS.matches(m,[]):
		g.units.clear()
		var left=g.make_unit(row.pair[0][0],Vector2i(1,4))
		var right=g.make_unit(row.pair[1][0],Vector2i(5,4))
		# A player leading the evil faction also commands allied units.
		for unit in g.units:
			unit.evil=false
			unit.muster=1
		g.valor.pair_up()
		g.valor.close_ties()
		assert(not left.tie and BONDS.bonus(g,left)==0,str(row))
		var base_nerve=g.profile.nerve(left)
		right.cell.x-=1
		g.valor.close_ties()
		assert(left.tie and right.tie and BONDS.title(left)==row.data[2],str(row))
		assert(g.profile.nerve(left)==base_nerve+2*int(row.data[3]=="courage"),str(row))
		assert(BONDS.bonus(g,left)==int(row.data[3]=="f") and BONDS.bonus(g,left)==0,str(row))
		right.hp=0
		g.valor.close_ties()
		assert(not left.tie and g.profile.nerve(left)==base_nerve,str(row))
	print("PASS 44 bonds, 2/4/6 thresholds, near/far, fallen, mounted, factions, intro pause, skip and 14 timers")
	quit()
