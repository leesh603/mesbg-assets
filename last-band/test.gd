extends SceneTree

func _initialize():
	call_deferred("verify")

func verify():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.run.file = "user://test-warband.json"
	game.run.fresh()
	game.speed = 1
	game.reset()
	seed(126)
	assert(game.roster.size()==510 and game.units.size()==11)
	assert(game.cells.size()==187)
	assert(game.SHOWCASE.size()==game.roster.size())
	assert(game.HEIGHTS.size()==game.SHOWCASE.size() and game.TRAIL.size()==game.SHOWCASE.size())
	assert(game.BAND.get_size()==game.FRAME*Vector2(8,game.ORIGINAL.size()))
	assert(game.PORTRAITS.get_height()==game.PORTRAITS.get_width()*game.ORIGINAL.size())
	# All orientations use the same board under an independent fixed HUD.
	for size in [Vector2(1280,720),Vector2(1280,2770),Vector2(1560,720)]:
		var view = game.field
		view.orient(size)
		assert((view.layout*view.CENTER).is_equal_approx(size/2.0))
		var aim = game.pos(Vector2i(5,6))
		view.adjust(2.0,aim)
		assert(view.board_point(aim).is_equal_approx(aim))
		view.adjust(1.0,aim,Vector2(80,20))
		var pointer = view.layout*(view.camera*aim)
		assert(game.cell_at(view.board_point(view.layout.affine_inverse()*pointer))==Vector2i(5,6))
		view.reset()
		assert(view.camera==Transform2D.IDENTITY)
	game.update_view()
	print("PASS rotated landscape, zoom pivot and inverse coordinates")
	var found = {}
	game.open_stage(7,false,true)
	game.stage_input(game.GROUP_TITLE.get_center())
	assert(game.directory)
	game.stage_input(game.group_rect(3).get_center())
	assert(not game.directory and game.group=="mordor")
	game.open_stage(7,false)
	for faction in game.companies.factions:
		assert(game.group==faction)
		var ids = game.companies.groups[faction]
		for page in ceili(ids.size()/float(game.PER_PAGE)):
			assert(game.section==page)
			var slots = game.gallery_slots()
			for j in slots.size():
				var art = slots[j]
				game.stage_input(game.slot_box(j).get_center())
				assert(game.showcase_index==art)
				var id = game.SHOWCASE[art]
				found[id] = true
				assert(game.roster.has(id))
				if art>=game.ORIGINAL.size():
					assert(game.companies.kit(art) in game.companies.SETS)
				assert(game.companies.width(art)>0)
				var tex = game.sheet(art)
				assert(tex and Rect2(Vector2.ZERO,tex.get_size()).encloses(game.region(art,7)))
				game._process(.8)
				assert(game.elapsed==0 and game.index==0 and game.ap==6)
			game.stage_input(game.NEXT.get_center())
		game.stage_input(game.NEXT_GROUP.get_center())
	assert(found.size()==510 and game.companies.cache.size()<=game.companies.MAX_RESIDENT)
	print("PASS gallery, 510 field sprites and bounded page cache")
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
	game._process(.4)
	assert(game.phase=="strike" and game.ap==1 and game.support_used[0])
	game._process(.5)
	assert(game.phase=="hit" and (game.freeze>0 or game.result.missed) and game.freeze<.3)
	game._process(1.0)
	assert(game.index in [1,2] and game.freeze<=0)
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
	verify_campaign(game)
	verify_journey(game)
	verify_factions(game)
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

func verify_campaign(g):
	var r = g.run
	r.fresh()
	r.camp()
	assert(r.points()==196 and r.state.gold==35)
	assert(r.owns("glorfindel_mounted"))
	r.change(0,"glorfindel_mounted")
	r.hire("warrior_minas_tirith")
	assert(r.points()==225 and r.state.gold==15)
	r.toggle(5)
	assert(r.points()==216)
	r.start()
	assert(r.job.ids.size()==5 and r.allies.size()==5)
	assert(g.units.all(func(u):return u.cell in g.cells and g.occupant(u.cell)==u))
	r.place(Vector2i(1,2))
	r.fight()
	assert(g.current.cell==Vector2i(1,2))
	r.finish(false)
	assert(r.state.cleared==0 and r.state.gold==15 and r.state.morale==2)
	r.camp()
	r.start()
	r.fight()
	for u in g.units:
		if u.evil:
			u.hp=0
	r.check()
	r.check()
	assert(r.state.gold==83 and r.state.cleared==1 and r.state.loot.size()==3 and int(r.state.road.col)==1)
	assert(r.state.army[1].xp==6 and r.state.army[5].xp==0)
	var loaded = load("res://expedition.gd").new()
	loaded.file = r.file
	loaded.setup(g)
	assert(loaded.state.gold==83 and loaded.state.army[0].x==1 and loaded.job.n==2)
	r.state.army[1].xp = 24
	r.state.army[1].battles = 3
	r.change(1,"osgiliath_veteran")
	assert(r.state.army[1].id=="osgiliath_veteran")
	for difficulty in r.LEVELS:
		var stages = r.data.stages[difficulty]
		assert(stages.size()==70)
		for stage in stages:
			assert(stage.ids and stage.reward>0 and ResourceLoader.exists("res://expedition/%s.jpg"%stage.map))
			for id in stage.ids:
				assert(g.roster[id].side=="evil")
			if stage.boss:
				assert(stage.boss in stage.ids)
	print("PASS camp, points, reserve, deployment, reward, save/load, promotion and 280 encounters")
	r.fresh()
	r.state.sound=false
	var results = {}
	for wave in [1,2,3,4,5,6,7,8,9,11,15,20,30,50,60,70]:
		r.state.cleared = wave-1
		r.refresh()
		r.start()
		r.fight()
		g.auto=true
		for tick in 6000:
			g._process(1.3)
			if g.outcome:
				break
		assert(g.outcome and g.cycle<200)
		results[wave]=g.outcome
	print("PASS 16 campaign simulations ",results)

# Every chapter map must be walkable, every stop and spoil usable, and progress must survive a reload.
func verify_journey(g):
	var r = g.run
	var j = r.journey
	r.fresh()
	r.state.sound = false
	r.refresh()
	var seen = {}
	var step = 0
	while r.state.cleared<70:
		r.open_map()
		step += 1
		assert(step<400 and r.screen=="map")
		var ways = j.open()
		assert(ways)
		j.pick(ways.pick_random())
		if j.at_stop():
			j.enter()
			seen[r.state.stop.kind] = true
			r.open_map()
			assert(r.screen=="stop")
			r.state.gold = 500
			if r.state.stop.kind=="event":
				j.choose(randi()%2)
				assert(r.state.stop.text)
			else:
				for i in r.state.stop.offers.size():
					assert(j.describe(r.state.stop.offers[i])[0])
				j.buy(0)
			assert(r.state.stop.done.size()==1)
			j.leave()
			continue
		seen[j.node().kind] = true
		r.start()
		if not r.active or r.screen!="deploy":
			r.state.bought += 4
			for m in r.state.army.slice(1):
				m.field = false
			r.start()
		assert(r.screen=="deploy" and g.units.all(func(u):return u.cell not in g.land.blocks and g.occupant(u.cell)==u))
		assert(r.marked.all(func(c):return c not in g.land.blocks))
		r.fight()
		g.outcome = ""
		r.finish(true)
		if r.state.cleared<70:
			assert(r.state.loot.size()==3)
			for item in r.state.loot:
				assert(j.describe(item)[0])
			j.take(randi()%3)
		var copy = JSON.parse_string(JSON.stringify(r.state))
		r.state = copy
		r.refresh()
	assert(seen.size()==6)
	for n in 70:
		var old = {version=1,army=r.state.army,relics=[],gold=0,cleared=n,bought=0,difficulty="hard",sound=false,speed=1}
		r.state = JSON.parse_string(JSON.stringify(old))
		r.refresh()
		assert(r.state.road.trail.size()==int(r.state.road.col) and r.job.n==n+1 and j.open())
	r.state.cleared = 70
	r.refresh()
	for i in j.EVENTS.size():
		for k in 2:
			r.state.stop = {kind="event",event=i,done=[],text=""}
			r.state.gold = 100
			j.choose(k)
			assert(r.state.stop.text and r.state.gold>=0)
	r.fresh()
	r.state.sound = false
	r.state.cleared = 7
	for i in 3:
		r.camp()
		r.start()
		r.fight()
		r.finish(false)
	assert(r.state.cleared==5 and r.state.morale==3 and r.retreat)
	# sight, woods and hero acts
	r.camp()
	g.commander = 7
	g.reset()
	g.land.blocks = {Vector2i(7,5):0}
	assert(not g.land.sight(Vector2i(5,5),Vector2i(9,5)) and g.land.sight(Vector2i(5,3),Vector2i(9,3)))
	g.land.woods = {Vector2i(7,6):9}
	g.rebuild()
	assert(g.spent[Vector2i(7,6)]==2 and Vector2i(7,5) not in g.spent)
	g.use_feat()
	assert(g.current.again and not g.feat_ready(g.current))
	g.reset()
	print("PASS journey: ",seen.keys()," ",step," steps, events, retreat, terrain, hero acts")

func verify_factions(g):
	var r = g.run
	var count = 0
	var magic = false
	var charge = false
	for ally in r.FACTIONS.size():
		for enemy in r.FACTIONS.size():
			if ally==enemy:
				continue
			r.skirmish(ally,enemy)
			assert(g.units.all(func(u):return not u.token and g.occupant(u.cell)==u))
			assert(not g.current.evil and g.current.id==r.FACTIONS[ally].army[0])
			assert(g.team.all(func(id):return id in g.roster))
			r.fight()
			g.auto = true
			for tick in 4500:
				g._process(.5)
				if g.phase=="strike":
					magic = magic or (g.current.caster and g.result.ranged)
					charge = charge or g.current.charge
				if g.outcome:
					break
			assert(g.outcome!="" and g.cycle<100)
			count+=1
	assert(charge and magic and count==12)
	for stage in r.data.stages.normal:
		assert(stage.ids.all(func(id):return id in g.SHOWCASE))
	assert(is_equal_approx(g.hud.wound_odds(1,1,1.0,1),.5))
	assert(is_equal_approx(g.hud.wound_odds(2,2,1.0,2),.25))
	assert(is_equal_approx(g.hud.wound_odds(1,2,1.0,2,true),2.0/3.0))
	r.camp()
	g.open_stage(15,false,true)
	for i in 8:
		g.pose_idx = i
		g.stage_input(Vector2(1160,490))
		assert(g.pose_idx==(i+1)%8)
	g.stage_input(Vector2(1110,68))
	assert(g.showcase_index<0 and r.screen=="camp")
	print("PASS all 12 faction matchups, charge, magic, Fate, all 70 enemy art sets")
