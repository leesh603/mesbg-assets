extends SceneTree
# The order shown in the camp: every way, turned round, and the army itself untouched.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false); seed(4)
	var r = g.run; var L = load("res://lineup.gd"); r.file = "user://lineup.json"
	r.state = {}; r.fresh(); r.state.sound = false; r.state.draft = false; r.state.lessons = false; r.state.bought = 9; r.state.cleared = 7; r.refresh()
	for id in ["mt_spear","aragorn","gondor_archer","legolas","rohan_rider","mt_spear","eomer","mt_swordshield","gondor_archer","mt_spear"]: r.enlist(id)
	r.refresh(); var s = r.state; var army = s.army.duplicate(); var n = army.size()
	s.army[4].hurt = true; s.army[5].kills = 7; s.army[2].kills = 3; s.army[0].field = false
	assert(L.order(r)==range(n)) # an old save knows nothing of it
	var hero = func(i): return g.roster[s.army[i].id].hero
	for e in L.WAYS:
		s.lineup = {by=e[0],back=false}; var a = L.order(r)
		var all = a.duplicate(); all.sort(); assert(all==range(n),e[0])
		s.lineup.back = true; var b = L.order(r); b.reverse(); assert(a==b,e[0])
	s.lineup = {by="kills",back=false}; assert(L.order(r).slice(0,2)==[5,2])
	s.lineup.by = "wound"; assert(L.order(r)[0]==4)
	s.lineup.by = "field"; assert(L.order(r).filter(func(i):return not s.army[i].field).has(0) and s.army[L.order(r)[0]].field and s.army[L.order(r)[-1]].field==s.army[0].field)
	s.lineup.by = "points"; var p = L.order(r).map(func(i):return r.depot.points(s.army[i])); for i in n-1: assert(p[i]>=p[i+1])
	s.lineup.by = "hero"; var h = L.order(r).map(hero); assert(h.find(false)==h.count(true) and hero.call(L.order(r)[0]))
	# by touch: open, choose, turn round, put away
	var M = g.hud.menu; M.h = g.hud; M.g = g; M.r = r; M.s = s; s.erase("lineup"); r.camp()
	assert(r.screen=="camp"); M.page = 1; M.handle("ranks",null); assert(M.ranking); M.handle("rank","points"); assert(L.by(s)=="points" and not L.back(s) and M.page==0 and M.ranking)
	M.handle("rank","points"); assert(L.back(s)); M.handle("rank","hero"); assert(not L.back(s)); M.handle("ranks",null); assert(not M.ranking)
	M.page = 1; M.handle("member",L.order(r)[8]); assert(r.screen=="member" and not M.ranking); M.handle("camp",null); assert(M.page==1)
	assert(range(n).all(func(i):return is_same(s.army[i],army[i])))
	print("PASS lineup: %d ways"%L.WAYS.size()); quit()
