extends SceneTree
# Campaign preparation never spends gold nor changes initiative by previewing a formation.
var g
var r
func _initialize():call_deferred("go")
func party(n=19,difficulty="normal"):
	r.state = {}
	r.fresh()
	r.refresh()
	r.state.merge({goal=70,draft=false,cleared=n,difficulty=difficulty,sound=false,gold=800,bought=9},true)
	for id in ["aragorn","rohan_rider","mt_swordshield","mt_spear","gondor_archer","rohan_spear","mt_swordshield","mt_spear","imrahil_mounted","mt_swordshield","gondor_archer","mt_spear"]:r.enlist(id)
	r.journey.generate()
	r.state.road.foiled = true
	r.camp()

func positions():
	return g.units.map(func(u):return [u.serial,u.cell])

func go():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	r = g.run
	r.file = "user://qa-council.json"
	seed(302)
	var layouts = 0
	for mission in r.TASKS:
		party(11)
		for node in r.state.road.cols[1]:node.mission = mission
		r.refresh()
		var before = var_to_str(r.state)
		var d = g.hud.menu.COUNCIL.scout(r)
		assert(d.enemy>0 and d.ours>0 and before==var_to_str(r.state))
		r.start()
		var form = r.formations
		if mission=="defense":
			assert(not form.arrange(r,0))
			continue
		var original = positions()
		for kind in 3:
			assert(form.arrange(r,kind))
			var taken = []
			for u in r.alive(false):
				var c = u.cell
				assert(c.x<=5 and c!=r.cart and c not in taken and c not in g.land.blocks and c not in g.land.fires and c not in g.land.pits and not r.sites.at(c))
				taken.append(c)
			assert(positions()!=original)
			assert(r.state.gold==800)
			layouts += 1
		assert(form.arrange(r,-1) and positions()==original)
		form.arrange(r,1)
		var deployed = positions()
		r.fight()
		assert(not form.arrange(r,2))
		for u in r.alive(false):assert(Vector2i(u.member.x,u.member.y)==u.cell)
		assert(deployed.size()==g.units.size())
	for level in r.LEVELS:
		party(19,level)
		r.start()
		r.fight()
		var staged = level in ["easy","normal"]
		assert(r.job.wings==staged)
		if staged:
			assert(r.job.waiting_chiefs==2)
			for i in 2:
				for u in r.alive(true):
					if u.leader:u.hp = 0
				r.check()
				assert(not g.outcome and r.arrivals().size()==1)
				r.round_end()
				assert(r.job.waiting_chiefs==1-i and r.alive(true).any(func(u):return u.leader and u.id=="nazgul_fellbeast"))
				g.cycle += 1
			for u in r.alive(true):
				if u.leader:u.hp = 0
			r.check()
			assert(g.outcome=="승리")
		party(6,level)
		for node in r.state.road.cols[1]:node.mission="hold"
		r.refresh()
		r.start()
		r.fight()
		var cap = r.rescue_limit()
		for u in r.alive(false):u.hp=0
		r.check()
		assert(g.outcome=="패배")
		var dismounted = r.state.army.filter(func(m):return m.has("lost_mount"))
		assert(dismounted.size()==1 and dismounted[0].lost_mount=="rohan_rider")
		assert(r.state.army.size()==cap+1 and r.state.army.all(func(m):return m.hurt))
		assert(g.units.filter(func(u):return not u.evil and u.safe).size()==cap+1)
		assert(r.rescue_limit()==0)
	party(6)
	r.start()
	r.fight()
	for u in r.alive(false):u.hp=0
	r.withdraw()
	assert(r.state.army.size()==1 and r.state.army[0].has("lost_mount") and r.rescue_limit()==3)
	# Chapter retreat also reaches an empty column. The new soldiers
	# do not bring back the casualties, and cost no recruitment money.
	for level in r.LEVELS:
		party(6,level)
		r.state.army.clear()
		r.state.morale = 1
		r.journey.lose_flag()
		if level in ["easy","normal"]:
			assert(r.state.army.size()==6 and r.state.army.all(func(m):return not g.roster[m.id].hero and g.roster[m.id].side=="good"))
		else:assert(r.state.army.is_empty())
	party(6)
	r.state.army.resize(11)
	r.recruits.open()
	var troop = r.state.market_units.ids.filter(func(id):return not g.roster[id].hero and not g.roster[id].unique)[0]
	r.recruits.adjust(troop,3)
	var forecast = r.recruits.preview()
	assert(forecast.field+forecast.reserve==3 and forecast.field>1)
	r.recruits.confirm()
	assert(r.points()==forecast.points and r.field_count()==11+forecast.field and r.state.army.size()==14)
	print("PASS ",layouts," deployments, undo, siege, four difficulties, commander waves, rescues, reserve preview")
	g.free()
	quit()
