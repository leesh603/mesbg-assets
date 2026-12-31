extends SceneTree
# Whose host it is: lords come with their own, every people has its own way, and the Ring opens the market to the dark.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	var r = g.run; var H = r.hosts; r.file = "user://hosts.json"; r.state = {}; r.fresh(); r.state.sound = false; r.state.draft = false; r.state.shake = false; r.state.might = false; r.refresh()
	for id in ["aragorn","legolas","boromir","mt_spear","mt_spear","mt_swordshield","gondor_archer","gondor_archer"]: r.enlist(id)
	for id in H.LORDS: assert(g.roster.has(id),id); assert(H.folk(H.LORDS[id][0]).size()>1,id)
	for id in H.PACKS.values().reduce(func(a,b):return a+b): assert(g.roster.has(id),id)
	var field = func(stage,boss,seed_):
		seed(seed_); r.state.cleared = stage; r.state.stop = {}; r.state.loot = []; r.refresh(); r.journey.generate(); r.state.road.col = 6 if boss else 1; r.refresh()
		for n in r.state.road.cols[1]: n.mission = "annihilation"
		r.refresh(); r.active = false; r.start(); r.fight(); r.screen = ""
	# the goblin king leads goblins and nobody else; every lord mostly his own
	for level in r.LEVELS:
		r.state.difficulty = level
		for k in 14:
			r.state.cleared = k*5+4; r.refresh(); r.journey.generate(); r.state.road.col = 6; r.refresh()
			var b = r.job.boss
			if not H.LORDS.has(b): continue
			var men = r.job.ids.filter(func(id):return id not in (r.job.bossAll if r.job.bossAll else [b]))
			var own = men.filter(func(id):return H.among(id,H.LORDS[b][0]))
			assert(own.size()*10>=men.size()*5,"%s %d/%d"%[b,own.size(),men.size()])
			if b=="goblin_king":
				assert(men.all(func(id):return id in H.PACKS.goblins),str(men))
				if level!="easy": assert(men.size()>=24,str(men.size()))
	r.state.difficulty = "normal"
	# every people's way comes into play
	var seen = {}; var came = 0; var hits = 0
	for s in 60:
		field.call([6,11,16,21,26,31,36,41][s%8],false,s)
		var k = H.kind()
		if not k: continue
		seen[k] = seen.get(k,0)+1
		for u in g.units: u.w += 6; u.hp = u.w
		var chiefs = g.units.filter(func(u):return u.evil and u.hero)
		if k=="moria":
			var n = H.men(true).size(); var left = int(H.page().left); g.cycle = 2; H.turn(); assert(H.men(true).size()==n+2+int(r.job.boss=="goblin_king") and H.page().left<=left-2)
			var fresh = H.men(true).filter(func(u):return u.id.begins_with("goblin") or u.id=="moria_goblin"); assert("skitter" in fresh[0].rules); came += 1
			for u in chiefs: u.hp = 0
			H.turn(); assert(H.page().left==left-2) # no chief, no more of them
		elif k=="mordor" and chiefs:
			var u = H.men(true).filter(func(v):return not v.hero and v.mm<50)[0]
			for v in chiefs: v.cell = Vector2i(16,10)
			u.cell = Vector2i(9,0); u.rally = 0; H.turn(); assert(u.rally==0); chiefs[0].cell = Vector2i(9,1); H.turn(); assert(u.rally==2)
		elif k=="gundabad":
			H.turn(); var v = H.prey(); assert(v and not v.evil)
			for u in H.men(false): if u!=v: u.cell = Vector2i(0,0)
			v.cell = Vector2i(5,5); assert(H.hunted(v))
			var mates = H.men(false).filter(func(u):return u!=v); mates[0].cell = Vector2i(4,5); mates[1].cell = Vector2i(6,5); assert(not H.hunted(v))
		elif H.KINDS[k][2]:
			r.warning = []; g.omen = {}; r.job.realm.cells = []; g.cycle = 4; H.turn()
			if not H.due(): continue
			var cells = H.cells(); assert(cells.all(func(c):return c in g.cells and c not in g.land.blocks))
			if k=="spiders": # whoever stands there keeps the spider off
				var u = H.men(false)[0]; u.cell = cells[0]; var n = H.men(true).size(); H.turn(); assert(H.men(true).size()==n+cells.size()-1,str([n,H.men(true).size(),cells.size()]))
			else:
				var hp = 0
				for u in g.units: hp += u.hp
				assert(H.hot(cells[0])); H.turn(); assert(not H.due())
				for u in g.units: hp -= u.hp
				hits += hp
	assert(seen.size()>=8,str(seen)); assert(hits>4 and came>1,str([hits,came]))
	# who stands with his fellows is safe from the pack
	g.reset(); g.land.clear(); g.units.clear()
	var a = g.make_unit("wild_warg",Vector2i(8,5)); a.evil = true; var b = g.make_unit("mt_spear",Vector2i(7,5)); b.evil = false; g.make_unit("moria_goblin",Vector2i(15,1)).evil = true
	g.profile.grant(a,"pack"); var alone = g.RULES.skill(a,b); var m = g.make_unit("mt_spear",Vector2i(6,5)); m.evil = false; assert(alone==g.RULES.skill(a,b)+1)
	# the Ring
	r.active = false; r.state.relics = []; r.state.cleared = 14; r.state.gold = 9000; r.refresh()
	assert(not r.recruits.eligible("orc_sword") and not r.recruits.eligible("gothmog"))
	r.state.relics = ["one_ring"]; r.refresh(); assert(r.recruits.eligible("orc_sword") and r.recruits.eligible("gothmog") and not r.recruits.eligible("sauron"))
	for i in 20:
		r.recruits.roll(); var ids = r.state.market_units.ids; assert(ids.size()==6)
		assert(ids.any(func(id):return g.roster[id].side=="evil" and g.roster[id].hero) and ids.any(func(id):return g.roster[id].side=="evil" and not g.roster[id].hero) and ids.any(func(id):return g.roster[id].side=="good"),str(ids))
	# as many take the field as the points allow
	r.state.relics = []; r.state.army.clear(); r.state.cleared = 24; r.state.bought = 9; r.refresh()
	r.enlist("aragorn"); for i in 29: r.enlist(["hobbit_shirriff","mt_spear","hobbit_militia"][i%3])
	assert(r.field_count()==30 and r.points()<=r.limit_points(),str([r.field_count(),r.points()]))
	r.state.road.col = 6; r.journey.generate(); r.state.road.col = 6; r.refresh(); r.start()
	var ours = g.units.filter(func(u):return not u.evil); var spots = {}
	for u in ours: spots[u.cell] = true; assert(u.cell in g.cells and u.cell not in g.land.blocks and u.cell.x<=5,str(u.cell))
	assert(ours.size()==30 and spots.size()==30)
	for k in 3: assert(r.formations.arrange(r,k)); spots = {}; for u in ours: spots[u.cell] = true; 
	assert(spots.size()==30); r.fight(); r.screen = ""; assert(g.hud.order().size()>5)
	r.state.banner = ""; r.auto_pick(); assert(r.field_count()>=12 and r.points()<=r.limit_points())
	print("PASS hosts: ",seen); quit()
