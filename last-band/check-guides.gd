extends SceneTree
# Five roads across the four ages of the campaign. Take the road, resume
# a saved selection, deploy twice and win before checking that the aid ends.
func _initialize():call_deferred("go")

func picture(g,label):
	var args = OS.get_cmdline_user_args()
	if not args:return
	for i in 10:
		g.clock += .15
		g.queue_redraw()
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0]+"/"+label+".png")

func go():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var r = g.run
	r.file = "user://qa-guides.json"
	g.suspend.on = false
	var count = 0
	for chapter in [1,4,7,9]:
		for way in r.front.ROUTES:
			seed(chapter*581+20)
			r.state = {}
			r.fresh()
			r.state.merge({sound=false,draft=false,goal=70,bought=6,cleared=chapter*5},true)
			for id in ["mt_swordshield","gondor_archer","mt_spear","rohan_rider"]:r.enlist(id)
			r.refresh()
			r.journey.generate()
			assert(r.front.waiting() and not r.front.guides(way))
			r.state.morale = 1
			r.journey.lose_flag()
			assert(r.front.waiting() and r.state.grit==1)
			r.state.road.choices = [way]+r.front.ROUTES.keys().filter(func(id):return id!=way).slice(0,2)
			var chosen = r.front.guides(way)
			assert(chosen.n>0 and chosen.n<=6 and chosen.id in g.SHOWCASE)
			assert(not g.roster[chosen.id].hero and g.roster[chosen.id].side=="good")
			if way=="road" and chapter in [1,9]:
				r.screen = "route"
				await picture(g,"guides%d"%chapter)
			r.front.take(way)
			r.state = JSON.parse_string(JSON.stringify(r.state))
			r.refresh()
			assert(chosen==r.front.guides())
			r.state.road.pick = 0
			var lane = r.state.road.cols[0][0]
			lane.mission = "defense" if way=="pass" else "annihilation"
			r.camp()
			var paid = r.state.gold
			var size = r.state.army.size()
			for i in 2:
				r.start()
				assert(r.screen=="deploy")
				var allies = r.alive(false).filter(func(u):return u.get("guide",false))
				assert(allies.size()==chosen.n)
				for u in allies:
					assert(u.id==chosen.id and u.guest and u.cell in g.cells and g.occupant(u.cell)==u)
			assert(r.state.army.size()==size and r.state.gold==paid)
			r.fight()
			r.finish(true)
			assert(r.state.army.size()==size and not r.front.guides() and r.state.grit==1)
			count += 1
	seed(42)
	var next = randi()
	seed(42)
	for i in 240:
		assert(r.journey.prize_label("boss")=="전리품  유물 확정")
	assert(randi()==next)
	r.state.cleared = 69
	assert(r.journey.prize_label("boss")=="원정 결산")
	print("PASS ",count," guide companies, save/restore, siege, return on win, stable loot forecast")
	g.free()
	quit()
