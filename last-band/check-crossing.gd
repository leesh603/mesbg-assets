extends SceneTree
var g
var r
func _initialize():call_deferred("go")

func field(n):
	seed(43)
	r.state = {}
	r.fresh()
	r.state.merge({sound=false,goal=70,draft=false,bought=20,cleared=12},true)
	for i in n:
		r.enlist("rohan_rider" if i==0 else "mt_swordshield")
	r.refresh()
	r.journey.generate()
	r.state.road.pick = 0
	var here = r.journey.node()
	here.mission = "breakthrough"
	here.kind = "battle"
	r.camp()
	r.start()
	assert(r.screen=="deploy")
	r.fight()
	g.auto = false
	g.cutin = {}
	g.clock += 9
	g.phase = "ready"
	g.current = r.alive(false)[0]
	g.index = g.units.find(g.current)
	g.ap = 7
	g.clear_selection()
	g.rebuild()

func picture():
	var args = OS.get_cmdline_user_args()
	if not args:return
	for i in 15:
		g.clock += .08
		g.queue_redraw()
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0]+"/crossing.png")

func go():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	r = g.run
	r.file = "user://qa-cross.json"
	g.suspend.file = "user://qa-cross.dat"
	g.suspend.on = true
	field(40)
	var line = r.alive(false)
	assert(r.quota(line)==20 and line.size()==40 and r.crossed(line)==0)
	assert(r.marked.size()==11)
	var edge = Vector2i(16,5)
	for i in 12:
		var u = line[i]
		var at = u.cell
		u.cell = edge
		g.memo = [{}]
		r.check()
		assert(u.crossed and not g.memo and not g.outcome)
		u.cell = at
		r.check()
		assert(r.crossed(line)==i+1)
	g.suspend.keep()
	g.suspend.kept = {}
	assert(g.suspend.waiting())
	g.suspend.resume()
	line = r.alive(false)
	assert(r.crossed(line)==12)
	var veteran = line.filter(func(u):return u.get("crossed",false))[0]
	veteran.cell = edge
	r.check()
	assert(r.crossed(line)==12)
	veteran.hp = 0
	assert(r.crossed(r.alive(false))==11 and r.quota(r.alive(false))==20)
	for u in line.filter(func(v):return not v.get("crossed",false)).slice(0,9):
		var at = u.cell
		u.cell = edge
		r.check()
		u.cell = at
	assert(g.outcome=="승리" and r.alive(true))
	field(8)
	line = r.alive(false)
	var rider = line.filter(func(u):return u.id=="rohan_rider")[0]
	for v in r.alive(true):
		if v.cell.x>=13:v.hp = 0
	g.land.blocks.clear()
	g.land.fires.clear()
	g.land.pits.clear()
	g.current = rider
	g.ap = 6
	rider.cell = Vector2i(12,5)
	g.rebuild()
	r.aims.brief(rider)
	var path = r.aims.steer(rider)
	assert(path and path.back().x==16)
	rider.cell = path.back()
	r.check()
	g.rebuild()
	r.aims.brief(rider)
	var next = r.aims.steer(rider)
	assert(next and next.back().x==15)
	g.clock += 1
	await picture()
	rider.member.tactic = "guard"
	r.aims.brief(rider)
	assert(not r.aims.task)
	print("PASS 40 on 11 exit cells, repeated crossings, survival, saved progress, flank and relief")
	g.free()
	quit()
