extends SceneTree
# The first three victories open the game step by step, and an expedition ends with what happened to it.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	var r = g.run; r.file = "user://lessons.json"; seed(3)
	r.fresh(); r.refresh(); r.state.sound = false; r.state.draft = false
	for id in ["aragorn","mt_spear","gondor_archer"]: r.enlist(id)
	r.journey.generate(); r.refresh(); r.camp(); r.start(); r.fight()
	var L = r.lessons; var H = g.hud
	for i in 400:
		g._process(.05)
		if g.playable(): break
	assert(g.playable())
	r.state.legacy.count = {}
	assert([0,1,2,3,4,5].filter(func(i):return L.shown(i))==[1])
	H.act(0); assert(not g.arting and "1승" in g.message)
	H.act(5); assert(not H.tray and "2승" in g.message)
	H.act(1); assert(g.intent==1)
	r.state.legacy.count.win = 1
	assert([0,1,2,3,4,5].filter(func(i):return L.shown(i))==[0,1,2] and L.fresh(0) and L.news()!="")
	H.act(0); assert(not L.fresh(0) and L.fresh(2))
	r.state.legacy.count.win = 2; g.clear_selection()
	assert(L.shown(4) and L.fresh(5) and not L.fresh(0)); H.act(5); assert(H.tray and not L.fresh(5))
	r.state.legacy.count.win = 3; assert(L.step()==3 and L.news()=="" and not L.fresh(4))
	r.state.legacy.count.win = 0; r.state.lessons = false; assert(L.shown(4)); r.state.lessons = true
	r.active = false; assert(L.shown(4)) # other modes have everything from the start
	var before = r.state; before.lessons = false; r.fresh(); assert(r.state.lessons==false)
	print("PASS lessons")
	# the memories
	r.fresh(); r.refresh()
	for over in [false,true]:
		assert(r.memory.scenes(over).size() in range(1,7)) # even of nothing at all
	for id in ["aragorn","mt_spear","mt_spear"]: r.enlist(id)
	var A = r.state.army
	A[0].kills = 5; A[1].fellow = A[2].no; A[2].fellow = A[1].no; A[1].shared = 4
	for i in 4: r.state.graves.append({id="mt_spear",no=50+i,call="하드렌",battles=2+i,kills=1,by="오크 대장"})
	r.state.banner = "wall"; r.state.vows = []
	var told = r.memory.scenes(false)
	assert(told.size()==6 and told[1][1].begins_with("아라곤") and told[2][0].size()==2 and "4명" in told[4][2] and told[4][0][0]!="g:skull")
	A[0].kills = 0; r.state.graves[0].kills = 50
	assert("돌아오지 못하다" in r.memory.scenes(true)[1][2] and "끊기다" in r.memory.scenes(true).back()[1])
	r.state.graves = []; assert(r.memory.scenes(false).any(func(e):return "아무도 잃지" in e[1]))
	print("PASS memory")
	quit()
