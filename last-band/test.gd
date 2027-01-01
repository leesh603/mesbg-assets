extends SceneTree

func _initialize():
	call_deferred("verify")

func verify():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.run.file = "user://test-warband.json"
	legacy_party(game.run)
	game.speed = 1
	game.reset()
	seed(126)
	assert(game.roster.size()==510 and game.units.size()==11)
	assert(game.cells.size()==187)
	assert(game.SHOWCASE.size()==game.roster.size())
	assert(game.HEIGHTS.size()==game.SHOWCASE.size() and game.TRAIL.size()==game.SHOWCASE.size())
	assert(game.BAND.get_size()==game.FRAME*Vector2(8,game.ORIGINAL.size()))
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
	assert(found.size()==510 and game.companies.cache.size()<=game.companies.MAX_RESIDENT*2)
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
	verify_mesbg(game)
	verify_profiles(game)
	verify_campaign(game)
	verify_journey(game)
	verify_company(game)
	verify_control(game)
	verify_arts(game)
	verify_chronicle(game)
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
		for i in hud.keys():
			boxes.append(hud.action(i))
		for e in hud.order():
			boxes.append(e.rect)
		for a in boxes.size():
			assert(Rect2(hud.L,hud.T,hud.R-hud.L,hud.B-hud.T).encloses(boxes[a]))
			for b in a:
				assert(not boxes[a].intersects(boxes[b]))
		# Lists of every length and the aimed action stay inside the foot of the screen.
		game.reset()
		for n in range(1,14):
			game.current.menu = game.deeds.LIST.keys().slice(0,n-1)
			hud.book = "deeds"
			hud.deed = ""
			var inside = [hud.card(),hud.back_button(),hud.wait_button(),hud.end_button()]
			for i in hud.entries().size():
				inside.append(hud.cell(i))
				assert(hud.stage().encloses(hud.cell(i)) and hud.cell(i).size.x>=44)
			for a in inside.size():
				for b in a:
					assert(not inside[a].intersects(inside[b]))
		hud.book = ""
		for box in [hud.confirm_box(),hud.dice_button(0),hud.dice_button(1),hud.might_button(0),hud.might_button(1)]:
			assert(hud.stage().encloses(box))
	hud.L = 0.0
	hud.R = 1280.0
	game.commander = 0
	game.reset()
	assert(hud.press(hud.leader_button().get_center()) and game.picking_commander and game.showcase_index==0)
	game.showcase_index = -1
	assert(hud.press(hud.top_button(1).get_center()) and game.speed==2)
	game.speed = 1
	hud.press(hud.top_button(1).get_center())
	game.select_unit(game.units[1])
	var o = hud.odds()
	assert(o.kill<=o.win and o.hurt<=1-o.win+.0001)
	assert(hud.press(hud.forecast().get_center()) and game.phase!="ready")
	game.reset()
	assert(hud.press(hud.action(2).get_center()) and game.units[0].guard and game.index==1)
	game.reset()
	assert(hud.press(hud.end_button().get_center()) and game.index==1)
	# A tap answers at once: sparks from a usable button, a shake from a dead one.
	hud.feel = {1:{x=0.0,v=0.0,shake=-9.0,born=-9.0,r=Rect2(0,0,90,90),on=true,strong=true,seen=hud.tick},2:{x=0.0,v=0.0,shake=-9.0,born=-9.0,r=Rect2(200,0,90,90),on=false,strong=false,seen=hud.tick}}
	hud.bursts = []
	hud.struck(Vector2(40,40))
	hud.struck(Vector2(240,40))
	assert(hud.bursts.size()==1 and hud.feel[1].v>0 and hud.feel[2].shake==game.clock)
	hud.feel = {}
	for id in game.roster:
		assert(hud.people(game.roster[id]) in hud.PEOPLES)
	# Every page of falls and special poses drawn within one frame stays in memory; a dropped one shows as a white box.
	var pages = {}
	for art in game.signals.defeat:
		pages["fallen%d"%floori(art/100.0)] = true
	for name in pages:
		assert(game.signals.keep(name)!=null)
	for name in pages:
		assert(game.signals.cache.has(name))
	print("PASS HUD")

# Fixed party for reproducible encounter and old-save balance checks.
func legacy_party(r):
	r.fresh()
	r.state.draft=false
	r.state.might=false
	r.state.gold=35
	for id in ["glorfindel_foot","warrior_minas_tirith","gondor_archer","warrior_minas_tirith","gondor_archer"]:
		r.enlist(id)

# The same battle without a stronghold around it.
func open_field(r):
	for n in r.state.road.cols[int(r.state.road.col)]:
		n.mission = "annihilation"
	r.refresh()

func verify_campaign(g):
	var r = g.run
	legacy_party(r)
	r.camp()
	assert(r.points()==196 and r.state.gold==35)
	assert(r.owns("glorfindel_mounted"))
	r.state.army[0].id="glorfindel_mounted"
	r.state.market_units={at=0,ids=["mt_swordshield"],qty={},rerolls=0}
	r.recruits.adjust("mt_swordshield",1)
	r.recruits.confirm()
	assert(r.points()==225 and r.state.gold==15)
	r.toggle(5)
	assert(r.points()==216)
	open_field(r)
	r.start()
	assert(r.job.ids.size() in range(8,13) and r.job.ids.any(func(id):return g.roster[id].hero) and r.allies.size()==5)
	assert(g.units.all(func(u):return u.cell in g.cells and g.occupant(u.cell)==u))
	r.place(Vector2i(1,2))
	r.fight()
	assert(g.current.cell==Vector2i(1,2))
	r.finish(false)
	assert(r.state.cleared==0 and r.state.gold==15+38 and r.last_reward==38 and r.state.morale==2)
	r.camp()
	open_field(r)
	r.start()
	r.fight()
	r.job.goal = ""
	r.pending.clear()
	for u in g.units:
		if u.evil:
			u.hp=0
	r.check()
	r.check()
	assert(r.state.gold==15+38+r.last_reward and r.last_reward==95+r.prize and r.prize==r.PRIZE[r.mark] and r.state.cleared==1 and r.state.loot.size()==3 and int(r.state.road.col)==1)
	assert(r.state.army[1].xp==6 and r.state.army[5].xp==0)
	var loaded = load("res://expedition.gd").new()
	loaded.file = r.file
	loaded.setup(g)
	assert(loaded.state.gold==r.state.gold and loaded.state.army[0].x==1 and loaded.job.n==2)
	loaded.journey.r = null
	loaded.company.r = null
	loaded.chronicle.r = null
	loaded.recruits.r = null
	r.state.army[1].xp = 24
	r.state.army[1].battles = 3
	r.change(1,"osgiliath_veteran")
	assert(r.state.army[1].id=="osgiliath_veteran")
	for difficulty in r.LEVELS:
		var stages = r.data.stages[difficulty]
		assert(stages.size()==70)
		for stage in stages:
			assert(stage.ids and stage.reward>0 and r.GROUNDS.has(stage.map) and ResourceLoader.exists(r.ground(stage.map)))
			for id in stage.ids:
				assert(g.roster[id].side=="evil")
			if stage.boss:
				assert(stage.boss in stage.ids)
	print("PASS camp, points, reserve, deployment, reward, save/load, promotion and 280 encounters")
	legacy_party(r)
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
	legacy_party(r)
	r.state.sound = false
	r.state.goal = r.full_length()
	r.refresh()
	var seen = {}
	var step = 0
	while r.state.cleared<r.full_length():
		r.later = true
		r.open_map()
		if r.screen=="route":
			r.front.take(r.front.choose_from().pick_random())
			r.open_map()
		step += 1
		assert(step<520 and r.screen=="map")
		var ways = j.open()
		assert(ways)
		j.pick(ways.pick_random())
		if j.at_stop():
			j.enter()
			seen[r.state.stop.kind] = true
			r.open_map()
			assert(r.screen=="stop")
			r.state.gold = 5000
			if r.state.stop.kind=="event":
				var acts = r.stories.scene(r.state.stop)[2]
				j.choose(range(acts.size()).filter(func(i):return r.stories.open(acts[i])).pick_random())
				while r.state.stop.has("riddle"):
					r.stories.answer(randi()%3)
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
		if r.state.cleared<r.full_length():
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
	for i in j.TALES.LIST.size():
		for k in 2:
			r.state.stop = {kind="event",event=i,done=[],text=""}
			r.state.gold = 100
			j.choose(k)
			assert(r.state.stop.text and r.state.gold>=0)
	legacy_party(r)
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
	assert(g.spent[Vector2i(7,6)]==1 and Vector2i(7,5) not in g.spent) # woodland folk
	assert(g.land.cost(Vector2i(7,6),g.make_unit("orc_sword",Vector2i(0,0)))==2)
	g.units.pop_back()
	verify_valor(g)
	g.reset()
	print("PASS journey: ",seen.keys()," ",step," steps, events, retreat, terrain, hero acts")

# Every hero's act must run from its written form and leave no trace once it expires.
func verify_valor(g):
	var ran = {}
	for id in g.roster:
		if not g.roster[id].hero:
			continue
		g.reset()
		g.units.clear()
		var hero = g.make_unit(id,Vector2i(7,5))
		var evil = hero.evil
		for k in 7:
			var who = [["cave_troll","uruk_berserker","warg_rider","orc_captain","witchking_foot_mace","orc_archer","orc_sword"],
				["aragorn","rohan_rider","mt_spear","gondor_archer","theoden_foot","legolas","warrior_minas_tirith"]][int(evil)][k]
			g.make_unit(who,[Vector2i(6,5),Vector2i(8,5),Vector2i(7,4),Vector2i(9,7),Vector2i(5,3),Vector2i(10,5),Vector2i(8,7)][k])
		var pal = g.make_unit(["mt_spear","orc_sword"][int(evil)],Vector2i(6,7))
		pal.hp = 1
		g.prepare()
		g.current = hero
		g.valor.undo(hero) # rules that lend something every turn
		var before = g.units.map(func(u):return [u.f,u.s,u.d,u.a,u.budget,u.courage,u.reroll,u.hold,u.calm,u.veil,u.aimed,u.chain])
		assert(g.valor.describe(hero.act))
		if not g.valor.can_act(hero):
			continue
		var list = g.valor.subjects(hero)
		if list:
			g.valor.perform(hero)
			ran[hero.act.name] = true
			assert(not hero.feat and g.units.all(func(u):return u.hp>=0 and g.cells.has(u.cell)))
			g.valor.undo(hero)
			var after = g.units.map(func(u):return [u.f,u.s,u.d,u.a,u.budget,u.courage,u.reroll,u.hold,u.calm,u.veil,u.aimed,u.chain])
			if before!=after:
				print("LEAK ",id," ",hero.act.actions," ",before," ",after)
			assert(before==after)
	# a loser with no way back is caught; otherwise he gives ground
	g.reset()
	g.units.clear()
	var a = g.make_unit("aragorn",Vector2i(7,5))
	var b = g.make_unit("orc_sword",Vector2i(8,5))
	g.size_up(a,b,a.cell)
	assert(not b.caught and g.shove(b,a) and g.RULES.distance(a.cell,b.cell)==2)
	b.cell = Vector2i(8,5)
	g.land.blocks = {}
	for c in g.exits(b.cell,a.cell):
		g.land.blocks[c] = 0
	g.size_up(a,b,a.cell)
	assert(b.caught and not g.shove(b,a) and g.RULES.blows(a,b,false)==2*int(a.a))
	assert(ran.size()>90)
	print("PASS hero acts ",ran.size()," run and expire, give ground, surround")

# Dragging, taking back a step, items and the detail window, all through the same calls a finger makes.
func verify_control(g):
	var hud = g.hud
	var f = g.field
	hud.measure(Vector2(1280,720))
	g.run.camp()
	g.commander = 7
	g.reset()
	var start = g.current.cell
	var goal = start+Vector2i(2,0)
	assert(g.can_order(g.pos(start)) and not g.can_order(g.pos(goal)) and not g.can_order(hud.action(0).get_center()))
	f.press(g.pos(start),g)
	f.move(g.pos(start),g.pos(goal),true,g)
	assert(f.ordering and g.focus==goal and g.route.size()==2)
	f.release(g.pos(goal),g,false)
	assert(g.phase=="walk" and g.memo.size()==1)
	while g.phase=="walk":
		g._process(.1)
	assert(g.current.cell==goal and g.ap==4)
	hud.press(hud.wait_button().get_center())
	assert(g.current.cell==start and g.ap==6 and g.memo.is_empty() and g.phase=="ready")
	# the last action point leaves a moment to change one's mind, then the turn ends
	g.focus = g.paths.keys().filter(func(c):return g.spent[c]==6)[0]
	g.route = g.paths[g.focus]
	g.confirm()
	while g.phase=="walk":
		g._process(.1)
	assert(g.ap==0 and g.index==0 and g.fuse>0)
	hud.press(hud.wait_button().get_center())
	assert(g.ap==6 and g.fuse==0 and g.current.cell==start)
	# dropping on empty air cancels
	f.press(g.pos(start),g)
	f.move(g.pos(start),Vector2(1270,500),true,g)
	f.release(Vector2(1270,500),g,false)
	assert(g.phase=="ready" and g.focus==g.ZERO)
	# every item, with targets found by its own rule
	legacy_party(g.run)
	g.run.state.sound = false
	g.run.refresh()
	var used = 0
	for id in g.supplies.ITEMS:
		g.reset()
		g.run.state.bag = {id:1}
		g.units[0].hp = 1
		g.units[0].bow = id=="long_shafts" or g.units[0].shootRange>0
		g.units[1].cell = Vector2i(8,5)
		var health = g.units[1].hp
		g.rebuild()
		hud.act(5)
		assert(hud.tray and g.supplies.held()==[id])
		assert(hud.press(hud.cell(0).get_center()) and g.using==id)
		var cells = g.supplies.cells(g.current,id)
		assert(cells)
		var c = Vector2i(8,5) if Vector2i(8,5) in cells else cells.keys()[0]
		g.tap(f.camera*g.pos(c)) if g.focus!=c else null
		assert(g.focus==c)
		assert(hud.press(hud.confirm_box().get_center()))
		assert(g.using=="" and g.ap=={"miruvor":8,"cram":6}.get(id,4) and g.supplies.total()==0)
		assert(g.units[0].hp==(1 if id not in ["salve","athelas_leaf","lembas","athelas_kettle"] else (int(g.units[0].w) if id=="lembas" else 2)))
		g._process(.05)
		used += 1
	for i in 12:
		g.supplies.gain("salve")
	assert(g.supplies.total()==g.supplies.LIMIT)
	g.reset()
	hud.key(KEY_1)
	hud.key(KEY_ESCAPE)
	assert(hud.press(hud.card().get_center()) and g.run.screen=="sheet" and hud.states(hud.sheet) is Array)
	hud.press_sheet(hud.close_box().get_center())
	assert(g.run.screen=="")
	f.glide_to(2.0,g.pos(Vector2i(2,2)))
	for i in 90:
		f.glide(.03)
	assert(absf(f.magnification-2.0)<.01 and not f.gliding)
	f.reset()
	hud.key(KEY_SPACE)
	assert(g.index==1)
	print("PASS drag orders, take back, ",used," items, detail window, camera, keys")

# Might after the roll, priority, heroic actions, magic and weapon rules.
func verify_mesbg(g):
	var R = g.RULES
	var M = g.magic
	var D = g.deeds
	var duel = func(mine,theirs,there=Vector2i(8,5)):
		g.reset()
		g.land.clear()
		g.units.clear()
		var a = g.make_unit(mine,Vector2i(7,5))
		var b = g.make_unit(theirs,there)
		a.evil = false
		b.evil = true
		g.make_unit("moria_goblin",Vector2i(15,1)).evil = true
		g.make_unit("gondor_archer",Vector2i(1,9)).evil = false
		g.prepare()
		return [a,b]
	# the forecast is the truth the dice follow
	for pair in [["aragorn","orc_captain"],["gimli","uruk_swordshield"],["legolas","moria_goblin"],["dwalin","azog"]]:
		var p = duel.call(pair[0],pair[1])
		g.size_up(p[0],p[1],p[0].cell)
		var n = 0
		for i in 6000:
			n += int(R.open(p[0],p[1]).wins)
		assert(absf(n/6000.0-R.chance(p[0],p[1],0,0,0,false))<.03)
	# losing by one: the hero is asked, pays and wins; or keeps his Might and loses
	g.run.state.might = true
	for yes in [true,false]:
		var asked = false
		for i in 200:
			var p = duel.call("aragorn","moria_goblin")
			g.select_unit(p[1])
			g.confirm()
			if g.phase=="might" and g.result.step=="duel":
				asked = true
				var had = p[0].m
				var n = g.ask.n
				g.answer(yes)
				assert(p[0].m==had-n if yes else not g.result.wins or g.phase=="might")
				assert(not yes or g.result.wins)
				while g.phase=="might":
					g.answer(false)
				assert(g.phase=="strike" and g.result.has("log"))
				break
			while g.phase=="might":
				g.answer(false)
		assert(asked)
	g.run.state.might = false
	# priority: every living fighter once, the winners first, a heroic move ahead of all
	var firsts = [0,0]
	for i in 60:
		var p = duel.call("aragorn","orc_captain")
		var van = i%2==1
		if van:
			D.perform(p[1],"move")
		g.line_up()
		assert(g.units.size()==4 and g.toss[0]!=g.toss[1])
		assert(g.units[0].evil==(g.lead==1) or van)
		assert(not van or g.van==p[1] and g.units[0]==p[1])
		firsts[g.lead] += 1
	assert(firsts[0]>10 and firsts[1]>10)
	# heroic actions
	var p = duel.call("aragorn","azog")
	assert("strike" in p[0].menu and "challenge" in p[0].menu)
	var m = p[0].m
	D.perform(p[0],"strike")
	assert(p[0].m==m-1 and p[0].f>g.roster.aragorn.f and not D.can(p[0],"strike"))
	p[1].f = 9
	D.perform(p[0],"challenge")
	assert(p[0].foe==p[1].serial and D.barred(g.units[2],p[0]) and not D.barred(p[0],p[1]))
	p[1].hp = 1
	g.hurt(p[1],p[0],1)
	assert(p[0].foe==-1 and p[0].m>=m-1)
	g.begin()
	assert(p[0].f==g.roster.aragorn.f and D.can(p[0],"strike"))
	p = duel.call("gimli","orc_captain")
	p[0].bulwark = 1
	assert(R.threshold_for(p[1],p[0],false,false)==6)
	# weapons and the charge
	p = duel.call("rohan_rider","orc_sword")
	assert(R.blows(p[0],p[1],true)==2*R.blows(p[0],p[1],false))
	assert(R.elven(g.make_unit("glorfindel_foot",Vector2i(1,1))) and R.heavy({weapon="twohanded"})==1)
	# every spell: held, thrown, resisted, and only out of combat
	var kinds = {}
	for id in g.SHOWCASE:
		var u = g.make_unit(id,Vector2i(0,0))
		for spell in u.spells:
			assert(M.LIST.has(spell))
			kinds[spell] = true
		g.units.pop_back()
	assert(kinds.size()==M.LIST.size())
	for spell in M.LIST:
		p = duel.call("gandalf","nazgul_sword",Vector2i(10,5))
		g.units[3].cell = Vector2i(6,5)
		g.units[3].hp = 1
		p[1].will = 0 if spell!="sap" else 2
		p[0].spells = [spell]
		var aim = {"foe":p[1].cell,"self":p[0].cell,"ally":p[0].cell}[M.LIST[spell][3]]
		if spell=="wrath":
			p[1].cell = Vector2i(9,5)
		if spell=="heal":
			p[0].hp -= 1
			aim = p[0].cell
		elif spell=="will":
			g.units[3].hero = true
			aim = g.units[3].cell
		assert(M.can(p[0]))
		assert(aim in M.cells(p[0],spell),spell)
		var will = p[0].will
		var ap = g.ap
		M.cast(p[0],spell,aim,3)
		assert(p[0].will<=will-3+int(spell=="will") and g.ap==ap-2 and not M.can(p[0]) and g.phase=="art")
		g._process(1.0)
		assert(g.phase=="ready" or g.outcome)
	assert(is_equal_approx(M.odds("bind",1,null),2/3.0))
	p = duel.call("gandalf","orc_captain",Vector2i(10,5))
	p[1].bound = 1
	g.next_turn()
	assert(g.current==p[1] and g.ap==2 and g.cost_to(p[0])==100)
	g.next_turn()
	assert(p[1].bound==0)
	p = duel.call("gandalf","orc_captain")
	assert(not M.can(p[0]) and M.why(p[0])=="교전 중")
	# by touch: the lists open, a spell is thrown, a heroic action is called
	p = duel.call("gandalf","orc_captain",Vector2i(10,5))
	var hud = g.hud
	assert(hud.press(hud.action(3).get_center()) and hud.book=="magic")
	assert(hud.press(hud.cell(0).get_center()) and g.spell==p[0].spells[0])
	assert(hud.press(hud.dice_button(1).get_center()) and g.dicing==3)
	assert(g.focus==p[1].cell)
	hud.press(hud.confirm_box().get_center())
	assert(p[0].casts==1 and g.phase=="art")
	g._process(1.0)
	m = p[0].m
	assert(hud.press(hud.action(4).get_center()) and hud.book=="deeds" and hud.deed=="")
	hud.press(hud.cell(1).get_center())
	assert(hud.deed==p[0].menu[0] and hud.mode()=="aim" and p[0].m==m)
	hud.press(hud.back_button().get_center())
	assert(hud.deed=="" and hud.mode()=="list")
	hud.press(hud.cell(1).get_center())
	hud.press(hud.confirm_box().get_center())
	assert(p[0].m==m-1 and p[0].van==1 and hud.book=="")
	print("PASS Might after the roll, priority, heroic actions, ",M.LIST.size()," spells, weapon rules")

# Special rules written on the profiles, and the heroic actions each hero may declare.
func verify_profiles(g):
	var P = g.profile
	var R = g.RULES
	var D = g.deeds
	var duel = func(mine,theirs,there=Vector2i(8,5)):
		g.reset()
		g.land.clear()
		g.units.clear()
		var a = g.make_unit(mine,Vector2i(7,5))
		var b = g.make_unit(theirs,there)
		a.evil = false
		b.evil = true
		g.make_unit("moria_goblin",Vector2i(15,1)).evil = true
		g.make_unit("gondor_archer",Vector2i(1,9)).evil = false
		g.prepare()
		return [a,b]
	# everyone has a readable profile
	var known = {}
	for id in g.SHOWCASE:
		var u = g.make_unit(id,Vector2i(0,0))
		assert(P.lines(u).all(func(e):return e[0] and e[1] and e[1].length()<44),id)
		assert(not u.hero or u.menu.size()>=3 and u.menu.all(func(k):return D.LIST.has(k)),id)
		for k in u.rules:
			known[k] = true
		g.units.pop_back()
	assert(known.size()>150)
	# Might that comes back every turn and is lost when unused
	var p = duel.call("aragorn","orc_captain")
	assert(p[0].m==4 and p[0].gift==1)
	g.profile.wake(p[0])
	assert(p[0].m==4)
	D.perform(p[0],"strength")
	assert(p[0].m==3 and p[0].gift==0 and p[0].s==8)
	# weapons and hatreds
	p = duel.call("aragorn_blackgate","mountain_troll")
	assert(R.threshold_for(p[0],p[1],false,false)<=4)
	p = duel.call("osgiliath_veteran","morannon_orc")
	var q = duel.call("mt_swordshield","morannon_orc")
	assert(R.threshold_for(p[0],p[1],false,false)==R.threshold_for(q[0],q[1],false,false)-1)
	p = duel.call("dead_soldier","orc_sword")
	assert(R.threshold_for(p[0],p[1],false,false)==R.wound(3,2))
	p = duel.call("orc_sword","cave_troll")
	p[0].s = 2
	p[0].d = 9
	assert(R.threshold_for(p[1],p[0],false,false)==R.wound(6,7)) # a monster bites two points deeper
	p[1].rip = true
	assert(R.threshold_for(p[1],p[0],false,false)==R.wound(6,2)) # the brutal power
	# armour goes on counting above a six
	assert(R.wound(3,8)==7 and R.wound(3,12)==R.WORST and R.label(7)=="6/4+" and R.label(5)=="5+")
	for n in range(3,10):
		var through = 0
		for k in 20000:through += int(R.pierces(n))
		assert(absf(through/20000.0-R.share(n))<.015)
	# shields locked together
	p = duel.call("warrior_minas_tirith","orc_sword")
	var bare = P.armour(p[0])
	for c in [Vector2i(6,5),Vector2i(7,6)]:
		g.make_unit("warrior_minas_tirith",c).evil = false
	assert(P.armour(p[0])==bare+1)
	# companions: a banner, a king, a brother
	p = duel.call("rohan_swordshield","orc_sword")
	var alone = R.chance(p[0],p[1],0,0,0,false)
	g.make_unit("gamling",Vector2i(6,5)).evil = false
	P.stale = true
	assert(R.chance(p[0],p[1],0,0,0,false)>alone)
	# dread and fearlessness
	p = duel.call("warrior_minas_tirith","nazgul_sword",Vector2i(10,5))
	assert(P.nerve(p[0])==p[0].courage-1)
	assert(P.dauntless(g.make_unit("dain",Vector2i(3,3))))
	# woodland folk hide, stones fly only from a standing start
	p = duel.call("legolas","cave_troll",Vector2i(12,5))
	assert(p[0].volley==2 and p[1].toss and p[1].reach==6)
	g.index = 1
	g.begin()
	assert(g.reach_at(p[1].cell)==6 and g.reach_at(Vector2i(11,5))==1)
	p = duel.call("orc_archer","madril",Vector2i(12,5))
	g.land.woods[p[1].cell] = 9
	assert(P.veiled(p[1],p[0].cell) and not P.veiled(p[1],Vector2i(10,5)))
	# three arrows, then the turn is over
	p = duel.call("legolas","cave_troll",Vector2i(11,5))
	p[1].hp = 40
	p[1].w = 40
	g.run.state.might = false
	var shots = 0
	for i in 400:
		if g.current!=p[0]:
			break
		if g.phase=="ready":
			g.target = p[1]
			g.cost_to(p[1])
			g.strike()
			shots += 1
		g._process(.1)
	assert(shots==3)
	# a heroic charge carries the warband along in this very round
	p = duel.call("theoden_foot","orc_captain",Vector2i(13,5))
	for c in [Vector2i(6,5),Vector2i(6,6),Vector2i(7,6)]:
		g.make_unit("rohan_swordshield",c).evil = false
	g.legion.form(false)
	g.index = 0
	g.begin()
	var line = g.legion.band(p[0])
	assert(line.size()>=2)
	D.perform(p[0],"charge")
	assert(line.has(g.units[1]) and line.has(g.units[2]) and p[0].rush==1 and g.units[1].rush==1)
	assert(R.dice(p[0],p[1],0,true)==R.dice(p[0],p[1],0,false)+1)
	# a refused challenge silences the hero who refused
	p = duel.call("elendil","azog",Vector2i(9,5))
	assert(D.rival(p[0])==p[1])
	D.reply(p[0],p[1],false)
	assert(D.silenced(p[1]) and not D.can(p[1],"strike"))
	# masters of battle answer, the Nine fade, a last blow is struck
	p = duel.call("theoden_foot","gothmog",Vector2i(9,5))
	var echoed = false
	for i in 20:
		p[0].done = {}
		p[0].m = 5
		p[1].done = {}
		var had = p[1].f
		D.perform(p[0],"defence")
		echoed = echoed or p[1].bulwark>0
	assert(echoed)
	p = duel.call("aragorn","nazgul_sword")
	p[1].will = 1
	p[1].fought = true
	P.round_end()
	assert(p[1].hp==0)
	# the profile window by touch, from a battle and from the camp
	p = duel.call("aragorn","orc_captain")
	assert(g.hud.press(g.hud.card().get_center()) and g.run.screen=="sheet" and g.hud.sheet==p[0])
	g.hud.press_sheet(g.hud.close_box().get_center())
	assert(g.run.screen=="")
	g.run.screen = "hire"
	g.hud.show_profile("uruk_berserker2")
	assert(g.run.screen=="sheet" and g.units.size()==4)
	g.hud.press_sheet(g.hud.close_box().get_center())
	assert(g.run.screen=="hire")
	g.run.screen = ""
	print("PASS ",known.size()," special rules on 510 profiles, heroic charge, challenge, warband auras, profile window")

# Weapon arts, pushes, hazards, high ground, grip, waiting, pincers, arrivals and specialties.
func verify_arts(g):
	var A = g.arts
	var R = g.RULES
	var kinds = {}
	for id in g.SHOWCASE:
		var u = g.roster[id].duplicate()
		u.kit = g.companies.kit(g.SHOWCASE.find(id))
		u.bow = u.shootRange>0
		var k = A.pick(u)
		assert(A.LIST.has(k))
		kinds[k] = kinds.get(k,0)+1
	assert(kinds.size()+2+A.LENT.size()==A.ORDER.size()) # barge and rend belong to those who hurl
	for k in 6:
		var c = Vector2i(6,5)
		assert(R.neighbours(R.neighbours(c)[k])[A.ACROSS[k]]==c)
	var duel = func(mine,theirs,there=Vector2i(8,5)):
		g.reset()
		g.land.clear()
		g.units.clear()
		var a = g.make_unit(mine,Vector2i(7,5))
		var b = g.make_unit(theirs,there)
		a.evil = false
		b.evil = true
		g.make_unit("moria_goblin",Vector2i(15,1)).evil = true
		g.make_unit("gondor_archer",Vector2i(1,9)).evil = false
		g.prepare()
		return [a,b]
	# a shield throws a soldier into a pit, a hero only takes wounds
	var p = duel.call("warrior_minas_tirith","orc_sword")
	g.land.pits[Vector2i(9,5)] = true
	g.land.blocks[Vector2i(9,5)] = -1
	assert(p[0].skill=="bash" and A.outlook(p[0],Vector2i(8,5),p[0].cell)[1]=="fall")
	assert(g.land.sight(Vector2i(7,5),Vector2i(12,5)))
	var ap = g.ap
	g.hud.act(0)
	assert(g.arting and g.focus==Vector2i(8,5))
	g.hud.act(0)
	assert(p[1].hp==0 and p[1].fell and g.ap==ap-3 and g.spirit[0]==4)
	g._process(1.0)
	assert(g.phase=="ready" and g.current==p[0])
	p = duel.call("warrior_minas_tirith","orc_captain")
	g.land.pits[Vector2i(9,5)] = true
	g.land.blocks[Vector2i(9,5)] = -1
	var hp = p[1].hp
	A.use(p[0],Vector2i(8,5))
	assert(p[1].hp==maxi(0,hp-2) and p[1].cell==Vector2i(8,5) or not p[1].hero)
	# pushed along open ground, into a wall, into a comrade
	p = duel.call("warrior_minas_tirith","orc_sword")
	A.use(p[0],Vector2i(8,5))
	assert(p[1].cell==Vector2i(9,5) and g.spirit[0]==2)
	p = duel.call("warrior_minas_tirith","orc_sword")
	g.land.blocks[Vector2i(9,5)] = 0
	assert(A.outlook(p[0],Vector2i(8,5),p[0].cell)[1]=="hit")
	A.use(p[0],Vector2i(8,5))
	assert(p[1].cell==Vector2i(8,5) and g.spirit[0]>=3)
	# leaving an enemy's side costs two more; slipping away does not
	p = duel.call("warrior_minas_tirith","orc_sword")
	assert(g.spent[Vector2i(6,5)]==3)
	p[0].sly = true
	g.rebuild()
	assert(g.spent[Vector2i(6,5)]==1)
	# height and pincer
	p = duel.call("warrior_minas_tirith","orc_sword")
	g.land.hills[Vector2i(7,5)] = true
	g.units[3].cell = Vector2i(9,5)
	g.size_up(p[0],p[1],p[0].cell)
	assert(p[0].high==1 and p[1].high==0 and p[0].flank==1 and R.blows(p[0],p[1],false)>=p[0].a+1)
	var plain = R.chance(p[0],p[1],0,0,0,false)
	p[0].high = 0
	p[0].flank = 0
	assert(R.chance(p[0],p[1],0,0,0,false)<plain)
	assert(g.pos(Vector2i(7,5)).y==g.ORIGIN.y+5*g.PITCH.y-g.land.RISE and g.cell_at(g.pos(Vector2i(7,5)))==Vector2i(7,5))
	# a braced spear stops whoever walks up
	p = duel.call("warrior_minas_tirith","rohan_spear",Vector2i(10,5))
	p[1].evil = true
	p[1].brace = true
	g.rebuild()
	var walk = g.paths[Vector2i(9,5)]
	g.move_to(walk)
	assert(g.trap==p[1])
	while g.phase=="walk":
		g._process(.1)
	assert(g.phase=="art" and not p[1].brace)
	# waiting puts the turn at the end of the round and the order returns after it
	p = duel.call("warrior_minas_tirith","orc_sword",Vector2i(12,5))
	assert(g.hold_off() and g.units.back()==p[0] and g.current==p[1])
	g.next_turn(); g.next_turn(); g.next_turn()
	assert(g.current==p[0] and not g.hold_off())
	g.next_turn()
	assert(g.cycle==2 and p[0] in g.units.slice(0,2) and not p[0].waited)
	# every art can be used and hands the turn on
	var foes = {"cheer":"","brace":"","slip":""}
	for id in ["warrior_minas_tirith","rohan_spear","uruk_berserker","orc_twohanded","glorfindel_foot","gondor_archer","rohan_rider","cave_troll","saruman","rohan_banner","warg","beorn"]:
		var far = A.pick(g.make_unit(id,Vector2i(0,0))) in ["pin","leap"]
		p = duel.call(id,"orc_sword",Vector2i(10,5) if far else Vector2i(8,5))
		g.spirit = [6,6]
		var open = A.cells(p[0])
		assert(open.size()>=1)
		g.focus = open.keys()[0]
		g.arting = true
		g.use_art(g.focus)
		for i in 40:
			g._process(.1)
			if g.current!=p[0]:
				break
		assert(g.phase=="ready" or g.outcome or g.current!=p[0])
	# arrivals are shown where they come, and a guarded door stays shut
	legacy_party(g.run)
	g.run.state.sound = false
	g.run.refresh()
	g.run.camp()
	open_field(g.run)
	g.run.start()
	g.run.fight()
	for u in g.units.filter(func(v):return v.evil).slice(4):u.hp = 0
	g.run.pending = ["orc_sword","orc_sword"]
	var shown = g.run.arrivals()
	assert(shown.size()==2 and shown[0]==Vector2i(16,5))
	g.units[0].cell = shown[0]
	assert(shown[0] not in g.run.arrivals())
	# specialties: three on offer, stable, applied in battle
	var P = g.run.perks
	var m = g.run.state.army[0]
	m.battles = 7
	assert(P.owed(m)==2 and P.waiting()==0)
	var three = P.offer(m)
	assert(three.size()==3 and P.offer(m)==three)
	P.take(m,three[0])
	assert(P.owed(m)==1 and m.perks.size()==1)
	m.perks = ["vigor","free","craft"]
	g.run.camp()
	g.run.start()
	assert(g.units[0].w==g.roster[m.id].w+1 and "free" in g.units[0].perks and A.price(g.units[0])==A.info(g.units[0])[1]-1)
	print("PASS weapon arts ",kinds)

# Honours, the battle of the day, the end of the road, the second round, threat counts and sheets.
func verify_chronicle(g):
	var r = g.run
	var L = r.chronicle
	r.file = "user://qa-chronicle.json"
	r.state = {}
	legacy_party(r)
	r.state.sound = false
	r.refresh()
	assert(L.HONOURS.size()==18 and r.state.legacy.won.is_empty())
	var seen = {}
	for i in 420:
		var plan = L.daily("2027-%d"%i)
		assert(plan.army.size() in range(3,9) and plan.enemy.size() in range(3,11))
		assert(plan.army.all(func(id):return g.roster[id].side=="good") and plan.enemy.all(func(id):return g.roster[id].side=="evil"))
		seen[plan.army[0]] = true
	assert(seen.size()>25)
	var a = L.daily("x")
	L.day_plan = {}
	assert(JSON.stringify(a)==JSON.stringify(L.daily("x")))
	var wins = 0
	for i in 16:
		L.day_plan = L.daily("t%d"%i)
		L.day_plan.date = L.today()
		r.skirmish(0,2,r.TRIALS.LIST.size())
		assert(g.units.size()==L.day_plan.army.size()+L.day_plan.enemy.size())
		r.fight()
		g.auto = true
		for step in 4000:
			g._process(1.0)
			if g.outcome:
				break
		assert(g.outcome)
		wins += int(g.outcome=="승리")
	assert(wins>=3 and wins<=14 and r.state.legacy.day.size()==1 and L.has("first"))
	# every faction can meet every other at each size
	var houses = L.houses()
	print("houses ",houses.size())
	assert(houses.size()>=16)
	for i in houses.size():
		for size in [300,500,800]:
			var plan = L.match_up(houses[i],houses[(i*7+3)%houses.size()],size,[i,size])
			assert(plan.army.size() in range(2,11) and plan.enemy.size() in range(2,11))
			assert(plan.army.all(func(id):return g.roster[id].faction==houses[i]))
			assert(plan.army.reduce(func(t,id):return t+int(g.roster[id].points),0)<=size*1.06)
	r.custom = L.match_up("gondor","rohan",500,[3,4])
	r.skirmish(0,2,r.TRIALS.LIST.size()+1)
	assert(g.units.filter(func(u):return u.evil).all(func(u):return u.faction=="rohan"))
	r.fight()
	# the last battle opens the closing screen, and a second round starts from it
	r.camp()
	r.state.cleared = 69
	r.refresh()
	r.journey.generate()
	r.camp()
	r.start()
	r.fight()
	r.finish(true)
	assert(r.state.cleared==70 and L.has("done") and int(r.state.legacy.count.act)==14)
	r.after_battle(true)
	assert(r.screen=="finale")
	var troops = r.state.army.size()
	L.again()
	assert(r.state.tour==1 and r.state.cleared==0 and r.state.army.size()==troops and r.screen=="camp")
	open_field(r)
	r.start()
	assert(r.pending.size()+g.units.filter(func(u):return u.evil).size()>=r.data.stages.normal[0].ids.size())
	var purse = r.data.gold+L.PURSE*r.state.legacy.won.size()
	r.camp()
	r.fresh()
	assert(L.has("done") and r.state.gold==purse and not r.state.tour and not r.state.sound)
	# threat: the tile beside an enemy is dangerous, counted once per enemy
	g.reset()
	g.watch_threat()
	while g.threat_line:
		g.count_threat()
	var foe = g.units.filter(func(u):return u.evil)[0]
	assert(g.RULES.neighbours(foe.cell).any(func(c):return g.threat.get(c,0)>=1))
	assert(g.threat.values().max()<=g.units.filter(func(u):return u.evil).size())
	g.ap = 5
	assert(g.hud.press(g.hud.top_button(-1).get_center()) and g.show_threat)
	# sheets: a missing one is asked for and never crashes the drawing
	assert(g.companies.names(["aragorn","aragorn"],g,false).size()==1 and g.gathered()==1.0)
	assert(g.sheets.ready_for("page0") and not g.sheets.ready_for("page999"))
	var heads = JSON.parse_string(FileAccess.get_file_as_string("res://faces.json"))
	assert(g.hud.HEADS.get_width()==26*60 and g.hud.HEADS.get_height()>=ceili(g.SHOWCASE.size()/26.0)*60)
	for id in g.SHOWCASE:
		var f = heads[id]
		assert(f[2]>=24 and f[0]>-30 and f[0]+f[2]<190 and f[1]<100)
	g.show_threat = false
	print("PASS honours, 420 daily battles (",wins,"/16 won), ending, second round, threat, faces")

func verify_company(g):
	var r = g.run
	var c = r.company
	legacy_party(r)
	r.state.sound = false
	r.camp()
	for id in c.GEAR:
		if not (c.effect(id) and c.label(id) and c.price(id)>0 and ResourceLoader.exists("res://gear/%s.png"%id) and c.bearer(id)):
			print("GEAR ",id,"|",c.effect(id),"|",c.label(id),"|",c.price(id),"|",c.bearer(id))
		assert(c.effect(id) and c.label(id) and c.price(id)>0 and ResourceLoader.exists("res://gear/%s.png"%id) and c.bearer(id))
	r.state.gold = 5000
	assert(r.state.market.ids.size()==4)
	r.state.stash = ["plate","war_gauntlets","whetstone"]
	c.equip(r.state.army[0],"plate")
	c.equip(r.state.army[0],"war_gauntlets")
	c.equip(r.state.army[0],"whetstone")
	assert(r.state.army[0].gear.size()==2 and r.state.stash==["whetstone"])
	# a soldier carries one plain piece and nothing made for heroes
	c.equip(r.state.army[1],"whetstone")
	assert(r.state.army[1].gear==["whetstone"])
	r.state.stash.append_array(["pike","war_gauntlets"])
	c.equip(r.state.army[1],"pike")
	assert(r.state.army[1].gear==["pike"] and r.state.stash.has("whetstone"))
	c.strip(r.state.army[1],"pike")
	c.equip(r.state.army[1],"war_gauntlets")
	assert(r.state.army[1].gear.is_empty() and r.state.stash.has("pike"))
	r.start()
	assert(g.units[0].d==g.roster[r.state.army[0].id].d+1 and g.units[0].f>=g.roster[r.state.army[0].id].f+1)
	r.fight()
	# a rival escapes, returns on the map with a title and pays when beaten
	r.state.rivals = [{id="orc_captain",level=2,foe="x"}]
	r.camp()
	r.journey.generate()
	r.refresh()
	var found = 0
	for col in r.state.road.cols:
		for n in col:
			found += int(n.get("rival")!=null)
	assert(found==1 and r.state.rivals.is_empty())
	print("PASS gear, equipment limits, rivals")

func verify_factions(g):
	var r = g.run
	var count = 0
	var charge = false
	var spells = 0
	var turned = 0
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
					turned += int(g.result.spent>0)
					charge = charge or g.current.charge
				spells += int(g.phase=="art" and g.current.casts>0)
				if g.outcome:
					break
			assert(g.outcome!="" and g.cycle<100)
			count+=1
	assert(charge and spells and turned and count==12)
	for stage in r.data.stages.normal:
		assert(stage.ids.all(func(id):return id in g.SHOWCASE))
	assert(is_equal_approx(g.hud.wound_odds(1,1,1.0,1),.5))
	assert(is_equal_approx(g.hud.wound_odds(2,2,1.0,2),.25))
	assert(is_equal_approx(g.hud.wound_odds(1,2,1.0,2,true),2.0/3.0))
	legacy_party(r)
	r.camp()
	g.open_stage(15,false,true)
	for i in g.POSES.size():
		g.pose_idx = i
		g.stage_input(Vector2(1160,490))
		assert(g.pose_idx==(i+1)%g.POSES.size())
	g.stage_input(Vector2(1110,68))
	assert(g.showcase_index<0 and r.screen=="camp")
	print("PASS all 12 faction matchups, charge, magic, Fate, all 70 enemy art sets")
