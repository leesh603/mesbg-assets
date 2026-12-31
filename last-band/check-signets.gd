extends SceneTree
const S = preload("res://signets.gd")
func _initialize():call_deferred("go")

func go():
	seed(413)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var r = g.run
	r.file = "user://check-signets.json"
	g.suspend.on = false
	r.fresh()
	r.refresh()
	r.state.erase("signets")
	r.refresh()
	assert(not r.state.signets.held)
	r.state.sound = false
	r.state.draft = false
	r.state.gold = 900
	r.state.bought = 8
	for id in ["imrahil_mounted","mt_spear","gondor_archer","rohan_rider","mt_swordshield","rohan_spear"]:
		r.enlist(id)
	r.camp()
	r.auto_pick()
	r.start()
	r.fight()
	r.finish(true)
	r.after_battle(true)
	assert(r.screen=="reward" and r.state.loot.size()==3 and r.state.signets.offers.size()==3)
	var first = r.state.signets.offers.duplicate()
	r.state = JSON.parse_string(JSON.stringify(r.state))
	r.refresh()
	var s = r.state
	assert(s.signets.offers==first)
	assert(not S.bargain(s) and not S.keep(s,"bogus"))
	s.gold = 24
	assert(not S.redraw(s))
	s.gold = 25
	assert(S.redraw(s) and s.gold==0 and not S.redraw(s))
	assert(s.signets.offers.all(func(id):return id not in first))
	var pick = s.signets.offers[0]
	assert(S.keep(s,pick) and not S.keep(s,pick))
	assert(S.bargain(s) and not S.bargain(s) and s.gold==30)
	var key = s.signets.burden
	r.journey.take(0)
	assert(not S.bargain(s) and s.signets.held==[pick])
	r.refresh()
	s.signets.held = S.BOOK.keys()
	var man = g.make_unit("mt_spear",g.ZERO)
	var rider = g.make_unit("imrahil_mounted",g.ZERO)
	var archer = g.make_unit("gondor_archer",g.ZERO)
	for unit in [man,rider,archer]:
		var old = unit.duplicate(true)
		S.friend(g,s,unit)
		assert(unit.f==old.f+1 and unit.d==old.d+1)
		if unit.bow:assert(unit.reach==old.reach+1 and unit.shootValue==maxi(2,old.shootValue-1))
		else:assert(unit.s==old.s+1)
		if unit.hero:assert(unit.t==old.t+1 and unit.will==old.will+1 and unit.m==old.m+1 and unit.budget==old.budget+1)
		g.units.erase(unit)
	r.start()
	var before = r.pending.duplicate()
	r.pending = ["orc_sword","orc_sword"]
	var cursed = r.muster(g.ZERO)
	s.signets.burden = ""
	var ordinary = r.muster(g.ZERO)
	assert(cursed[key]==ordinary[key]+1)
	g.units.erase(cursed)
	g.units.erase(ordinary)
	r.pending = before
	s.signets.burden = key
	r.fight()
	r.withdraw()
	assert(not s.signets.burden)
	S.reset(s)
	s.loot = [{kind="gold",n=1}]
	for i in range(1,70):
		s.cleared = i
		S.won(s)
		if i in S.STEPS:
			assert(s.signets.offers.size()==3)
			assert(S.keep(s,s.signets.offers[0]))
			S.won(s) # the same stage after a chapter retreat
		assert(not s.signets.offers)
	assert(s.signets.held.size()==10)
	r.fresh()
	r.refresh()
	assert(not r.state.signets.held and not r.state.signets.claimed)
	print("PASS signets, 10 drafts, 12 perks, reload, costs, single-use risk, withdrawal and fresh run")
	quit()
