extends SceneTree
# Automatic play goes after the task of the battle, and fighters make a name by what they slay.
func _initialize(): call_deferred("go")
func ready_for(g,mission,seeds):
	var r = g.run
	seed(seeds)
	r.fresh()
	r.refresh()
	r.state.sound = false
	r.state.cleared = 6
	r.state.draft = false
	r.state.gold = 99999
	r.state.bought = 10
	for id in ["aragorn","legolas","rohan_rider","mt_spear","gondor_archer","mt_swordshield","mt_spear","gondor_archer"]:
		if r.points()+g.roster[id].points<=r.limit_points():
			r.enlist(id)
	r.journey.generate()
	r.state.road.col = 1
	var here = r.state.road.cols[1][0]
	here.kind = "battle"
	here.mission = mission
	r.state.road.pick = 0
	r.refresh()
	r.camp()
	r.auto_pick()
	r.start()
	assert(r.job.mission==mission)
	r.fight()

func go():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var r = g.run
	r.file = "user://check-aims.json"
	var A = r.aims
	# every marked place gets its own man
	ready_for(g,"scouting",3)
	var sent = {}
	for u in r.alive(false):
		g.current = u
		g.ap = u.budget
		g.rebuild()
		A.brief(u)
		if A.task=="visit":
			assert(A.mark in r.marked and not sent.has(A.mark))
			sent[A.mark] = u
	assert(sent.size()>=2)
	# within reach he goes there before anything else, an enemy or somebody with orders does not
	var runner = r.alive(false)[0]
	runner.cell = Vector2i(7,1)
	g.current = runner
	g.ap = 6
	g.rebuild()
	A.brief(runner)
	assert(A.mark==Vector2i(8,1) and A.steer(runner).back()==Vector2i(8,1))
	runner.member.tactic = "hold"
	A.brief(runner)
	assert(A.task=="" and A.steer(runner).is_empty())
	A.brief(r.alive(true)[0])
	assert(A.task=="")
	runner.member.tactic = "free"
	# played through: tasks do get done, and every battle ends
	var done = {}
	for mission in ["scouting","purge","hold","escort","breakthrough","rescue"]:
		done[mission] = 0
		for k in 4:
			ready_for(g,mission,40+k)
			g.auto = true
			var carted = r.cart.x
			for step in 9000:
				g._process(1.0)
				if g.outcome:break
			assert(g.outcome)
			if mission=="escort":
				done[mission] += int(r.cart.x>carted)
			else:
				done[mission] += int(g.outcome=="승리" and (r.alive(true).size()>0 or r.pending.size()>0))
			g.auto = false
	assert(done.scouting+done.purge>=4 and done.escort>=3 and done.hold+done.rescue+done.breakthrough>=2)
	# A crowd at the gate: forty men held every tile of the edge and the lane behind it, the enemy's last reserve could not
	# come in, and the battle never ended.
	ready_for(g,"breakthrough",44)
	r.state.bought = 40
	for i in 30:r.enlist("mt_spear")
	r.camp()
	r.start()
	r.fight()
	for u in r.alive(true):u.hp = 0
	r.pending = ["orc_sword","orc_sword"]
	var edge = range(11)
	for u in r.alive(false):
		u.crossed = not edge.is_empty()
		if edge:u.cell = Vector2i(16,edge.pop_front())
	assert(edge.is_empty() and r.arrivals().is_empty() and r.crossed(r.alive(false))<r.quota(r.alive(false)))
	r.round_end()
	assert(g.outcome=="승리")
	# names
	var P = r.perks
	var m = {tale={"orc":11}}
	assert(P.title(m)=="" and P.ahead(m)==["오크 사냥꾼",11,12])
	m.tale.orc = 12
	assert(P.title(m)=="orc1")
	m.tale.hero = 4
	assert(P.title(m)=="hero1") # the rarer deed first
	m.tale.orc = 35
	assert(P.title(m)=="orc2") # but the greater name counts most
	for id in P.LIST:
		assert(P.LIST[id][3]!="title" or not P.fits(id,g.roster.aragorn))
	ready_for(g,"annihilation",9)
	var man = g.units.filter(func(u):return not u.evil and not u.hero)[0]
	var foe = g.units.filter(func(u):return u.evil and not u.hero and g.profile.race(u)=="orc")[0]
	for k in 12:
		r.company.felled(man,foe,{})
	assert(man.tale.orc==12 and not man.tale.has("shot"))
	r.company.felled(foe,man,{})
	assert(man.slayer==foe.name)
	r.finish(true)
	assert(P.title(man.member)=="orc1" and r.notes.any(func(n):return "오크 사냥꾼" in n[0]))
	var was = man.bane.get("orc",0)
	r.state.loot = []
	var again = g.make_unit(man.id,Vector2i(1,1))
	P.apply(again,man.member)
	assert("orc1" in again.perks and again.bane.orc==was+1)
	# the fallen are kept with the one who slew them
	ready_for(g,"annihilation",10)
	man = g.units.filter(func(u):return not u.evil and not u.hero and u.id not in r.depot.db.mounts)[0]
	man.slayer = "검은 기사"
	man.hp = 0
	r.finish(false)
	assert(r.state.graves.back().by=="검은 기사")
	print("PASS tasks on automatic ",done,", names, roll of the fallen")
	quit()
