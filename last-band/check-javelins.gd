extends SceneTree
const J = preload("res://javelins.gd")

func _initialize():call_deferred("test")

func test():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var r = g.run
	r.file = "user://qa-javelin.json"
	r.fresh()
	r.state.sound = false
	r.state.draft = false
	for id in J.MEN:r.enlist(id)
	r.camp()
	r.state.gold = 19
	var rules = g.online.rules
	rules.roster = g.roster
	rules.campaign.roster = g.roster
	rules.arena = 0
	assert(not rules.fits("gondor_archer","javelin"))
	J.toggle(r,r.state.army[0])
	assert(not J.active(r.state.army[0]))
	r.state.gold = 200
	for m in r.state.army:
		var gold = r.state.gold
		J.toggle(r,m)
		assert(J.active(m) and r.state.gold==gold-J.PRICE)
		assert(not r.company.fits("hunting_bow",m))
		J.toggle(r,m)
		assert(not J.active(m))
		J.toggle(r,m)
		assert(r.state.gold==gold-J.PRICE)
		var a = r.field_member(m,Vector2i(5,6))
		assert(a.bow and a.reach==4 and a.pull==3 and a.javelin)
		assert(g.RULES.shots(a)==1 and a.a>=g.roster[a.id].a)
		var b = g.make_unit("orc_sword",Vector2i(8,6))
		assert(g.RULES.open(a,b).ranged)
		b.cell = Vector2i(6,6)
		assert(not g.RULES.open(a,b).ranged)
		assert(not g.make_unit(a.id,Vector2i.ZERO).bow)
		var s = rules.start([a.id],["orc_sword"],["javelin"],[""])
		assert(rules.snapshot(JSON.parse_string(JSON.stringify(s))))
		assert(rules.cost([a.id],["javelin"])==rules.cost([a.id])+J.PRICE)
		s.turn = 0
		s.units[0].cell = 34
		s.units[1].cell = 39
		assert(not rules.options(s,0).has(39))
		s.units[1].cell = 38
		assert(rules.options(s,0).get(38)=="hit")
		var d = rules.matchup(s,0,1)
		assert(d.shot and d.attacks==1 and d.aim==a.shootValue)
		assert(rules.order(s,0,{kind="hit",rev=1,actor=0,to=38}))
		assert(s.event.shot)
		g.units.clear()
	print("PASS Rohan javelins: four forms, payment, re-equip, melee, range, duel snapshot and shot")
	g.free()
	quit()
