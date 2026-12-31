extends SceneTree
# Hope and shadow: the scale, its four times, what moves it and the bargains.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false); seed(4)
	var r = g.run; var D = r.shade; r.file = "user://shade.json"
	r.state = {}; r.fresh(); r.state.sound = false; r.state.shake = false; r.state.might = false; r.state.draft = false; r.state.lessons = false; r.state.bought = 9; r.state.cleared = 7; r.refresh()
	for id in ["aragorn","legolas","mt_spear","mt_spear","mt_spear","gondor_archer"]: r.enlist(id)
	r.refresh(); var s = r.state
	assert(D.level()==4 and D.tier()==1)
	# an old save has no scale yet
	s.erase("shade"); r.refresh(); assert(D.level()==4)
	var start = func():
		r.active = false; r.journey.generate(); r.state.road.col = 1
		for c in r.state.road.cols[1]: c.mission = "annihilation"
		r.refresh(); r.camp(); r.start(); r.fight(); r.screen = ""
	var stats = func(n,might=false):
		s.shade.n = n; s.shade.might = might; seed(9); start.call(); var a = g.units.filter(func(u):return u.id=="aragorn")[0]; var e = g.units.filter(func(u):return u.evil and not u.hero)[0]
		return [a.courage,a.t,a.s,e.f,e.id]
	var mid = stats.call(4); var hope = stats.call(1); var dark = stats.call(10); var strong = stats.call(4,true)
	assert(hope[0]==mid[0]+1 and hope[1]==mid[1]+1 and dark[3]==mid[3]+1 and dark[4]==mid[4] and strong[2]==mid[2]+1,str([mid,hope,dark,strong]))
	# the riders
	for e in [[4,0],[6,1],[10,2]]:
		s.shade.n = e[0]; start.call(); g.omen = {}; var n = g.units.filter(func(u):return u.id=="nazgul_mounted").size(); D.third(); assert(g.units.filter(func(u):return u.id=="nazgul_mounted").size()==n+e[1])
	var paid = func(n): s.shade.n = n; return r.pay()
	assert(paid.call(6)>paid.call(4) and paid.call(9)>paid.call(6) and paid.call(0)==paid.call(4))
	# what moves it by itself
	var after = func(n,fell,boss=null,ring=false):
		s.shade.n = 4; start.call(); s.shade.n = n; s.relics = ["one_ring"] if ring else []
		for id in fell: for u in g.units: if u.id==id and not u.evil and u.hp>0: u.hp = 0; break
		D.won({boss=boss}); s.relics = []; return D.level()
	assert(after.call(4,[])==3 and after.call(4,["aragorn"])==5 and after.call(4,["mt_spear"])==4 and after.call(4,["mt_spear","mt_spear","mt_spear"])==5)
	assert(after.call(4,[],"azog")==2 and after.call(4,[],null,true)==4 and after.call(0,[])==0 and after.call(10,["aragorn"])==10)
	r.notes = []; s.shade.n = 5; D.shift(1,"영웅 전사"); assert(r.notes.size()==2); D.hired(["mt_spear"]); assert(D.level()==6); D.hired(["orc_sword"]); assert(D.level()==7)
	# bargains, once in an act
	s.shade.n = 4; s.gold = 100; s.relics = []; s.graves = []
	assert(D.why("call")!="" and D.why("fire")!="" and not D.act("call"))
	assert(D.act("coin") and s.gold==180 and D.level()==6 and not D.act("coin"))
	assert(D.act("song") and s.gold==140 and D.level()==4)
	var m = s.army[0]; r.journey.bury(m); assert(r.slain("aragorn")); assert(D.act("call") and D.level()==7 and s.army.any(func(x):return x.id=="aragorn") and not r.slain("aragorn"))
	s.relics = ["horn","dragon_gold","narsil"]; assert(D.fuel()=="dragon_gold"); s.relics.append("one_ring"); assert(D.fuel()=="one_ring" and D.act("fire") and D.level()==0 and "one_ring" not in s.relics and s.relics.size()==3)
	assert(D.why("song")!=""); s.cleared = 10; r.refresh(); assert(D.why("coin")=="" and D.act("might") and s.shade.might)
	s.shade.n = 9; s.shade.used = {}; assert(not D.act("coin") and D.act("song"))
	# kept through a save, gone with a new expedition
	s.shade.n = 8; r.save(); var kept = JSON.parse_string(FileAccess.get_file_as_string(r.file)); assert(int(kept.shade.n)==8)
	var M = g.hud.menu; M.h = g.hud; M.g = g; M.r = r; M.s = s
	r.active = false; r.screen = "map"; g.hud.menu.handle("shade",null); assert(r.screen=="shade"); g.hud.menu.handle("close_signets",null); assert(r.screen=="map"); for id in g.run.data.relics: s.relics = [id]; assert(D.words("fire") is String)
	print("PASS shade"); quit()
