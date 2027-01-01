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
		verify_cast(g,a,s)
		g.units.clear()
	# A fall replaces the base unit. It must preserve the optional spear,
	# including its range, without giving one to a sword-armed marshal.
	for equipped in [false,true]:
		for id in ["eomer","rohan_royal_guard_mounted"]:
			var rider=g.make_unit(id,Vector2i(5,6))
			var foe=g.make_unit("orc_sword",Vector2i(6,6))
			if equipped:J.arm(rider,id)
			if id=="eomer":assert(g.STRIKES.style(rider)==(g.STRIKES.SPEAR if equipped else g.STRIKES.GOLD))
			g.steeds.unhorse(rider,foe)
			assert(rider.id==g.steeds.foot(id) and rider.art==g.SHOWCASE.find(rider.id))
			assert(J.active(rider)==equipped)
			if equipped:
				assert(rider.bow and rider.reach==4 and rider.shootRange==480)
				assert(rider.shootValue==(3 if id=="eomer" else 4))
				assert(g.STRIKES.style(rider)==g.STRIKES.SPEAR)
			elif id=="eomer":
				assert(not rider.bow and "spear" not in rider.traits and rider.weapon=="sword_shield")
				assert(g.STRIKES.style(rider)==g.STRIKES.GOLD)
			g.units.clear()
	print("PASS dismounted marshal and royal guard with and without throwing spears")
	print("PASS Rohan javelins: four forms, payment, re-equip, melee, range, duel snapshots, all poses, both facings, launch and 1×/3× flight")
	g.free()
	quit()

func verify_cast(g,a,s):
	assert(g.STRIKES.style(a)==g.STRIKES.SPEAR)
	assert(J.SHEET.get_size()==J.CELL*Vector2(10,4))
	for i in 10:
		assert(J.pose_index(i,-1)==[J.READY,J.STRIDE,J.THRUST,J.HIT,J.BLOCK,J.LIFT,J.READY,J.GATHER,J.AIM,J.DOWN][i])
	assert(J.pose_index(5,.13)==J.AIM)
	assert(J.pose_index(2,g.LOOSE)==J.RELEASE)
	assert(J.pose_index(6,g.CONTACT)==J.RELEASE)
	assert(J.pose_index(0,.57)==J.READY)
	var feet = Vector2(430,251)
	var length = J.LENGTH[J.MEN.find(a.id)]*g.height(a)/J.TALL
	for face in [-1,1]:
		var start = J.hand(a.id,feet,face,g.height(a))
		assert(signf(start.x-feet.x)==face and start.y<feet.y)
		for offset in [Vector2(175*face,0),Vector2(0,-145),Vector2(226*face,125)]:
			var end = feet+offset
			var at = J.path(start,end,0,false,length)
			assert((at[0]-at[1]*length*.68).distance_to(start)<.01)
			assert(J.path(start,end,1,false,length)[0].distance_to(end)<.01)
			assert(J.path(start,end,1,true,length)[0].distance_to(end)>20)
	var v = g.online
	v.phase = "battle"
	v.pending = true
	v.state = s
	for rate in [1,3]:
		v.speed = rate
		v.age = 0
		v.fx.remember(v)
		v.fx.begin(v,true)
		assert(v.fx.source.javelin and v.fx.result.ranged)
		var flight = 0
		var transfers = 0
		for i in 40:
			v.tick(1.0/30)
			if v.age>=v.fx.contact:break
			if v.age>=g.LOOSE:flight+=1
			elif v.age>=J.EXTEND:transfers+=1
		assert(v.age>=v.fx.contact and transfers>0 and flight>=4)
	v.pending = false
	v.phase = "lobby"
