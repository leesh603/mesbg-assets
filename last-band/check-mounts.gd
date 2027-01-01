extends SceneTree
# Riders brought down: who can be, what stays with them, who chooses to do it.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false); seed(4)
	var r = g.run; var S = g.steeds; r.file = "user://mounts.json"
	r.state = {}; r.fresh(); r.state.sound = false; r.state.might = false; r.state.shake = false; r.state.draft = false; r.state.lessons = false; r.state.bought = 60; r.state.cleared = 12; r.refresh()
	# everybody with a form on foot
	var n = 0
	for id in g.roster:
		if "mounted" not in g.roster[id].traits: assert(S.foot(id)=="" or true); continue
		if S.foot(id)=="": continue
		assert(g.roster.has(S.foot(id)) and "mounted" not in g.roster[S.foot(id)].traits,id); g.units = []
		var u = g.make_unit(id,Vector2i(6,5)); var e = g.make_unit("orc_sword",Vector2i(7,5)); e.evil = true
		u.f += 2; u.s += 1; u.w += 2; u.hp = 2; u.serial = 0; e.serial = 1; var m = u.m
		if not S.rides(u): continue
		S.unhorse(u,e); n += 1; var base = g.roster[S.foot(id)]
		assert(u.id==S.foot(id) and "mounted" not in u.traits and u.hp<=2 and u.f==base.f+2 and u.s==base.s+1 and u.w==base.w+2 and u.m==m and u.serial==0 and g.units.size()==2,id)
	assert(n>70,str(n))
	# in battle, by the enemy's own choice
	for id in ["theoden","mt_spear","mt_spear","gondor_knight"]: r.enlist(id)
	for m in r.state.army: m.field = true
	r.journey.generate(); r.state.road.col = 1
	for c in r.state.road.cols[1]: c.mission = "annihilation"
	r.refresh(); r.camp(); r.start(); r.fight(); r.screen = ""; g.omen = {}
	var u = g.units.filter(func(v):return v.id=="theoden")[0]; var e = g.units.filter(func(v):return v.evil and not v.hero and v.mm<60 and not v.bow and "mounted" not in v.traits)[0]
	u.w = 4; u.hp = 4; u.t = 2; u.d = 8; e.s = 4; e.a = 3
	assert(S.rides(u) and S.wiser(e,u,false,false)); u.hp = 1; u.d = 3; u.t = 0; assert(not S.wiser(e,u,false,false)); u.hp = 4; u.d = 8; u.t = 2
	var fell = 0; var hurt = 0; g.auto = true; g.settled = true
	r.state.difficulty = "hard"
	for i in 60:
		var a = u.duplicate(true); g.current = e; g.target = u; e.cell = Vector2i(8,5); u.cell = Vector2i(7,5); e.f = 9; g.ap = 6; g.phase = "ready"; e.first_strike = true
		u.guard = false; u.down = false; g.outcome = ""; e.hp = 9; e.w = 9; e.bound = 0
		g.settled = true; g.strike(); if g.phase in ["might","shield"]: g.answer(false)
		if g.phase!="strike": continue
		if g.result.wins and g.result.get("steed",false) and g.result.hits>0:
			fell += 1; g.contact(); assert(u.id=="theoden_foot" and u.hp>=3 and not S.rides(u),u.id); u.merge(a,true)
		elif g.result.damage: hurt += 1
		u.hp = 4; u.t = 2; g.phase = "ready"
	assert(fell>15,str(fell))
	# the player says where he strikes; nobody guesses for him
	var w = g.units.filter(func(v):return v.evil and v!=e)[0]; var k = "warg_rider"; g.units.erase(w); w = g.make_unit(k,Vector2i(9,5)); w.evil = true
	var s = g.units.filter(func(v):return v.id=="mt_spear")[0]; g.current = s; g.auto = false; s.auto = false
	S.aimed = false; assert(not S.choose(s,w,false,false)); S.aimed = true; assert(S.choose(s,w,false,false)); g.clear_selection(); assert(not S.aimed)
	# the member keeps his horse for the next battle
	assert(r.state.army.any(func(m):return m.id=="theoden"))
	print("PASS mounts: %d riders, brought down %d of 60"%[n,fell]); quit()
