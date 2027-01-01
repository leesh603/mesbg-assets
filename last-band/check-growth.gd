extends SceneTree
# Five steps of a soldier: each asks more, each gives more, each brings a specialty.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false); seed(4)
	var r = g.run; r.file = "user://growth.json"; r.state = {}; r.fresh(); r.state.sound = false; r.state.draft = false; r.state.lessons = false; r.state.bought = 30; r.refresh()
	for id in ["aragorn","mt_spear","gondor_archer"]: r.enlist(id)
	r.refresh(); var V = r.data.veterancy; assert(V.size()==5)
	for i in 4: assert(V[i+1].xp>V[i].xp and V[i+1].battles>V[i].battles and V[i+1].rank==i+2)
	var m = r.state.army[1]; var sum = -1; m.drill = 0
	assert(r.rank_of(m)==0 and r.climb(m)[0]==V[0].name and r.climbed(m)==0.0 and r.climb(r.state.army[0]).is_empty())
	for v in V:
		m.xp = v.xp-1; m.battles = v.battles; assert(r.rank_of(m)==v.rank-1 and r.climbed(m)<1.0); m.xp = v.xp; assert(r.rank_of(m)==v.rank)
		assert(r.perks.earned(m)==v.rank)
		r.active = false; r.journey.generate(); r.state.road.col = 1; for c in r.state.road.cols[1]: c.mission = "annihilation"
		r.refresh(); r.camp(); r.start(); r.fight(); r.screen = ""
		var u = g.units.filter(func(w):return w.get("member") is Dictionary and is_same(w.member,m))[0]
		var now = u.f+u.s+u.d+u.a+u.w+u.t; assert(u.rank==v.rank and now>sum or v.rank==1,v.name); sum = now
		if v.rank==5: assert(u.calm>0)
	assert(r.climb(m).is_empty() and r.climbed(m)==1.0)
	# a victory tells of the step
	m.xp = V[1].xp-1; m.battles = V[1].battles-1; r.active = false; r.refresh(); r.camp(); r.start(); r.fight(); r.screen = ""
	for w in g.units: if w.evil: w.hp = 0
	r.pending = []; g.check_end(); assert(g.outcome!="" and r.rank_of(m)==2 and r.notes.any(func(n):return V[1].name in n[0]),str(r.notes))
	print("PASS growth: %d steps"%V.size()); quit()
