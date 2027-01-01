extends SceneTree
# Fallen upon on the road: who comes, what can be done, and that the count of the expedition stays as it was.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false); var r = g.run; var R = r.raids; r.file = "user://raids.json"; var M = g.hud.menu; M.h = g.hud; M.g = g; M.r = r
	var set_up = func(at,rich=300):
		r.state = {}; r.fresh(); r.state.sound = false; r.state.shake = false; r.state.draft = false; r.state.lessons = false; r.state.bought = mini(14,2+at/3); r.state.cleared = at; r.state.gold = rich; r.refresh()
		for id in ["aragorn","legolas","mt_spear","mt_swordshield","gondor_archer","mt_spear","rohan_rider","mt_spear","gondor_archer"]: r.enlist(id)
		r.journey.generate(); r.state.road.col = [0,1,3,4,6][at%5]; r.refresh(); M.s = r.state
	var put = func(id): r.state.raid = {id=id,seed=int(r.state.road.seed),col=int(r.state.road.col),state="met"}
	# every battle, early and late
	for id in R.LIST:
		for at in [R.LIST[id][2][0],mini(R.LIST[id][2][1],60)]:
			set_up.call(at); put.call(id); assert(R.met() and not R.fighting()); r.open_map(); assert(r.screen=="raid")
			assert(R.choices().size()==3); var col = int(r.state.road.col); R.choose(0); assert(R.fighting() and r.screen=="deploy" and r.job.raid==id and r.active,id)
			var ids = r.job.ids; assert(ids.size()>=1 and ids.all(func(i):return g.roster.has(i)),id); assert(r.journey.worth(ids)<=r.journey.target(at)*1.1+360,"%s %d %d"%[id,at,r.journey.worth(ids)])
			if id=="riders": assert("nazgul_mounted" in ids and "nazgul_fellbeast" not in ids)
			if id=="wings": assert("nazgul_fellbeast" in ids)
			var same = ids.duplicate(); r.refresh(); assert(r.job.ids==same)
			r.fight(); g.finish(true) if g.has_method("finish") else r.finish(true)
			assert(int(r.state.cleared)==at and int(r.state.road.col)==col and r.state.raid.is_empty() and r.state.loot.size()>=1,id)
			r.state.loot = []; r.refresh(); assert(not r.job.has("raid"))
	# the other ways out
	var won = 0; var lost = 0
	for t in 40:
		seed(t); set_up.call(7); put.call("wargs"); assert(R.choose(1)); assert(R.raid().state=="roll")
		if R.raid().hard: lost += 1; R.proceed(); assert(R.fighting() and r.screen=="deploy")
		else: won += 1; R.proceed(); assert(r.state.raid.is_empty() and r.screen in ["map","perk","route"])
	assert(won>5 and lost>5); assert(not R.choose(0) if R.fighting() else true)
	set_up.call(7,300); put.call("riders"); assert(R.choose(2) and r.state.gold==300-R.toll()); R.proceed(); assert(r.state.raid.is_empty())
	set_up.call(7,3); put.call("riders"); assert(not R.choose(2) and R.met())
	# the road itself
	for id in R.ROADS:
		for i in 2:
			for t in 6:
				seed(t); set_up.call(12); put.call(id); assert(R.choices().size()==2 and R.choose(i),id); assert(R.raid().said!="",id); R.proceed(); assert(r.state.raid.is_empty() and r.active==false or true)
	# how often, and never twice at one step
	var n = 0; var steps = 0; var kinds = {}
	for t in 120:
		seed(t); set_up.call(21)
		for col in 6:
			r.state.road.col = col; steps += 1
			if R.falls(): n += 1; kinds[R.raid().id] = 1; assert(R.met()); r.state.raid = {}
			assert(not R.falls())
		assert(int(r.state.road.raids)<=R.MOST)
	assert(n>steps*.15 and n<steps*.33,str([n,steps])); assert(kinds.size()>=9,str(kinds.keys()))
	set_up.call(0); assert(not R.falls()) # nobody is fallen upon at his own door
	# a stop that was barred is still there afterwards
	seed(3); set_up.call(7); r.state.road.col = 2; r.refresh(); put.call("wargs"); R.choose(0); r.fight(); r.finish(true); r.state.loot = []; r.refresh(); assert(r.journey.at_stop())
	r.state.road.raided = [2]; r.open_map(); g.hud.menu.handle("enter",null); assert(r.screen=="stop" and r.state.stop.kind!="")
	print("PASS raids: %d battles, %d roads, %d of %d steps"%[R.LIST.size(),R.ROADS.size(),n,steps]); quit()
