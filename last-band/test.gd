extends SceneTree

func _initialize():
	call_deferred("verify")

func verify():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	seed(126)
	assert(game.roster.size()==268 and game.units.size()==11)
	assert(game.cells.size()==187)
	assert(game.BAND.get_size()==game.FRAME*Vector2(8,game.SHOWCASE.size()))
	assert(game.PORTRAITS.get_height()==game.PORTRAITS.get_width()*game.SHOWCASE.size())
	for j in game.SHOWCASE.size():
		game.stage_input(Vector2(game.STRIP.position.x+(j+0.5)*game.SLOT,602))
		assert(game.showcase_index==j)
		assert(game.roster.has(game.SHOWCASE[j]))
		game._process(.8)
		assert(game.elapsed==0 and game.index==0 and game.ap==6)
	game.stage_input(Vector2(1120,64))
	assert(game.showcase_index==-1)
	assert(game.current.name==game.roster.glorfindel_foot.name)
	game.picking_commander = true
	game.stage_input(game.LEADERS.get_center())
	game.stage_input(game.DEPLOY.get_center())
	assert(game.showcase_index==-1 and game.current.art==game.MOUNTED)
	assert(game.current.hp==game.roster.glorfindel_mounted.w)
	game.choose(0)
	assert("glorfindel_mounted" not in game.choices)
	game.side = -1
	game.deploy(0)
	assert(game.current.name==game.roster.imrahil.name)
	game.deploy(7)
	assert(game.current.hp==game.roster.glorfindel_foot.w)
	assert(is_equal_approx(game.RULES.chance(game.current,game.current,false,0,0,false),0.5))
	assert(is_equal_approx(game.RULES.chance(game.units[2],game.current,false,0,0,true),0.5))
	for cell in game.cells:
		assert(game.cell_at(game.pos(cell))==cell)
		assert(Rect2(0,110,1188,495).has_point(game.pos(cell)))
		for neighbour in game.RULES.neighbours(cell):
			assert(game.RULES.distance(cell,neighbour)==1)
	assert(game.cost_to(game.units[1])==2)
	assert(game.cost_to(game.units[3])>3)
	game.select_unit(game.units[1])
	game.confirm()
	assert(game.phase=="walk" and game.ap==4)
	game.deploy(game.MOUNTED)
	assert(game.current.art==7 and game.phase=="walk")
	assert(game.STRIDE.get_size()==game.FRAME*Vector2(17,2))
	assert(game.stride_frame(7,29)==8 and game.stride_frame(8,76)==0)
	var seconds = game.walk_seconds()*(game.path.size()-1)
	game._process(seconds-.05)
	assert(game.phase=="walk" and game.ap==4)
	game._process(.06)
	assert(game.phase=="strike" and game.ap==1 and game.support_used[0])
	game._process(.5)
	game._process(.7)
	assert(game.index in [1,2])
	game.index = 2
	game.begin()
	game.select_unit(game.units[5])
	game.confirm()
	game._process(1.2)
	assert(game.phase=="strike" and game.result.ranged)
	verify_hud(game)
	var results = {}
	for battle in 24:
		game.commander = game.COMMANDERS[battle%3]
		game.reset()
		game.auto = true
		for tick in 6000:
			game._process(.7)
			assert(game.ap>=0)
			if game.phase=="ready":
				var occupied = {}
				for u in game.units:
					if u.hp>0:
						assert(u.cell not in occupied)
						occupied[u.cell] = true
			if game.outcome:
				break
		assert(game.outcome!="")
		results[game.outcome] = results.get(game.outcome,0)+1
	print("PASS 24 skirmishes ",results)
	game.audio.stop()
	game.queue_free()
	await create_timer(.5).timeout
	quit()

# Panels must stay on screen and clear of each other, and every button must answer a tap.
func verify_hud(game):
	var hud = game.hud
	for wide in [0.0,160.0]:
		hud.L = -wide
		hud.R = 1280+wide
		var boxes = [hud.mission(),hud.card(),hud.forecast(),hud.end_button()]
		for i in 3:
			boxes.append(hud.top_button(i))
		for i in 4:
			boxes.append(hud.action(i))
		for e in hud.order():
			boxes.append(e.rect)
		for a in boxes.size():
			assert(Rect2(hud.L,hud.T,hud.R-hud.L,hud.B-hud.T).encloses(boxes[a]))
			for b in a:
				assert(not boxes[a].intersects(boxes[b]))
	hud.L = 0.0
	hud.R = 1280.0
	game.commander = 0
	game.reset()
	assert(hud.press(hud.leader_button().get_center()) and game.picking_commander and game.showcase_index==0)
	game.showcase_index = -1
	assert(hud.press(hud.top_button(1).get_center()) and game.speed==3)
	hud.press(hud.top_button(1).get_center())
	game.select_unit(game.units[1])
	var o = hud.odds()
	assert(o.kill<=o.win and o.hurt<=1-o.win+.0001)
	assert(hud.press(hud.forecast().get_center()) and game.phase!="ready")
	game.reset()
	assert(hud.press(hud.action(2).get_center()) and game.units[0].guard and game.index==1)
	game.reset()
	assert(hud.press(hud.end_button().get_center()) and game.index==1)
	print("PASS HUD")
