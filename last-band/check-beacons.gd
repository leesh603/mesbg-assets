extends SceneTree

var g
var r
var b
var a
var figures = false

func _initialize():call_deferred("go")

func field(chapter,mission="annihilation"):
	r.state = {}
	r.fresh()
	var state = r.state
	state.cleared = chapter*5+1
	state.goal = 70
	state.draft = false
	state.sound = false
	state.bought = 10
	for id in ["rohan_rider","mt_spear","mt_swordshield","ithilien_ranger","rohan_rider","mt_spear"]:r.enlist(id)
	r.refresh()
	state.road.pick = 0
	var here = state.road.cols[1][0]
	here.kind = "battle"
	here.mission = mission
	r.camp()
	r.start()
	assert(r.screen=="deploy")
	return r.sites.list().filter(func(e):return e.k=="beacon")

func picture(label):
	if not figures:return
	for i in 9:
		g.clock += .15
		g.queue_redraw()
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0]+"/"+label+".png")

func go():
	a = OS.get_cmdline_user_args()
	figures = a.size()>0
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	r = g.run
	r.file = "user://qa-beacon.json"
	g.suspend.on = false
	b = r.beacons
	g.hud.menu.r = r
	g.hud.menu.g = g
	g.hud.menu.h = g.hud
	seed(661)
	for house in b.WATCHES:
		assert(g.roster[house[3]].shootRange>0 and not g.roster[house[2]].shootRange)
	for ch in 14:
		var places = field(ch,"escort" if ch%2 else "hold")
		assert(places.size()==1)
		var e = places.front()
		var c = r.sites.cell(e)
		assert(c not in g.land.pits and c not in g.land.fires and c not in g.land.blocks and c not in r.marked and not g.occupant(c))
		if ch==0:await picture("race")
		r.fight()
		g.cycle = 2
		b.expire()
		assert(not e.gone)
		var u = r.alive(ch==1)[0]
		u.cell = c
		g.cycle = 3
		if ch==2:b.expire()
		r.sites.visit(u)
		assert(e.gone and e.lit==(ch not in [1,2]))
		if ch==0:await picture("lit")
		r.finish(ch!=3)
		assert((not b.watch().is_empty())==(ch not in [1,2,3]))
		if not b.watch():continue
		assert(b.watch()==b.WATCHES[b.ORDER[ch]])
		r.open_map()
		assert(r.screen=="reward")
		if ch==0:
			await picture("response")
			g.hud.menu.road.tie(g.hud.menu)
			g.hud.menu.road.handle("skip",null)
			assert(b.watch() and r.state.loot)
		var id = b.watch()[2+ch%2]
		assert(not b.choose(-1))
		g.hud.menu.road.tie(g.hud.menu)
		g.hud.menu.road.handle("call_escort",ch%2)
		assert(not b.choose(1) and r.state.watch.escort==id and r.state.loot)
		r.state = JSON.parse_string(JSON.stringify(r.state))
		r.refresh()
		assert(r.state.watch.escort==id)
		r.state.loot = []
		r.state.signets.offers = []
		r.camp()
		r.start()
		assert(r.alive(false).filter(func(v):return v.get("beacon",false) and v.guest and v.id==id).size()==2)
		r.fight()
		r.finish(ch%2==0)
		assert(not r.state.watch.escort and r.state.army.size()<=6)
	assert(not field(0,"defense"))
	print("PASS signal fires across 14 chapters, loss, expiry, enemy, choice, JSON save, one-battle allies")
	quit()
