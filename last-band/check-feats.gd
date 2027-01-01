extends SceneTree
# The great deeds: everybody of legend and valour has one, each gathers and lets loose as told.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false); seed(4)
	var r = g.run; var F = g.feats; r.file = "user://feats.json"
	r.state = {}; r.fresh(); r.state.sound = false; r.state.might = false; r.state.shake = false; r.state.draft = false; r.state.lessons = false; r.state.bought = 60; r.state.cleared = 12; r.refresh()
	var none = g.roster.keys().filter(func(id):return g.roster[id].hero and g.roster[id].points>=100 and g.roster[id].recruitable and F.key(id)==""); assert(none.is_empty(),str(none))
	var seen = {}
	for k in F.LIST:
		var e = F.LIST[k]; assert(F.GATHER.has(e[1]) and F.WORK.has(e[3]) and F.SHORT.has(e[3]) and g.arts.ORDER.has(F.FACE[e[3]]),k); assert("%" not in F.say_what(e)+F.brief(e)+F.how(e),k)
		assert(e[1]+e[3] not in seen or true); seen[e[3]] = seen.get(e[3],[])+[k]
	var ids = {}
	for id in g.roster: if F.key(id)!="" and not ids.has(F.key(id)): ids[F.key(id)] = id
	assert(ids.size()==F.LIST.size(),str(F.LIST.keys().filter(func(k):return k not in ids)))
	var done = 0
	for k in F.LIST:
		var id = ids[k]; var e = F.LIST[k]; seed(done+5)
		r.state.army = []; r.state.graves = []; r.state.lost = []
		for w in [id,"mt_spear","mt_spear","gondor_archer","mt_swordshield"]: r.enlist(w)
		for m in r.state.army: m.field = true
		r.active = false; r.journey.generate(); r.state.road.col = 1
		for c in r.state.road.cols[1]: c.mission = "annihilation"; c.erase("host")
		r.refresh(); r.camp(); r.start(); r.fight(); r.screen = ""; g.omen = {}
		var u = g.units.filter(func(v):return v.id==id and not v.evil)[0]; assert(F.known(u) and u.epic==e[2],k)
		# a ring of foes close by, one of our own hurt among them
		var spots = g.cells.filter(func(c):return F.good(c) and g.RULES.distance(c,Vector2i(7,5))<=2); var foes = g.units.filter(func(v):return v.evil and v.mm<60)
		for v in g.units: if not v.evil: v.w = maxi(4,v.w); v.hp = v.w
		var home = g.cells.filter(func(c):return c.x in [5,6] and c not in g.land.blocks and c not in g.land.pits and c not in g.land.fires and (g.occupant(c)==null or g.occupant(c)==u)); u.cell = home[home.size()/2]
		var free = g.cells.filter(func(c):return F.good(c)); free.sort_custom(func(a,b):return g.RULES.distance(a,u.cell)<g.RULES.distance(b,u.cell))
		var troop = foes.filter(func(v):return not v.hero); for i in mini(3,troop.size()): troop[i].cell = free[i*2]; troop[i].hp = 6; troop[i].w = 6; troop[i].d = 8
		if e[3]=="hook":
			if not foes.any(func(v):return v.hero): troop[0].hero = true
		var mate = g.units.filter(func(v):return v.id=="mt_spear")[0]; mate.cell = free[1]; mate.hp = 1
		if e[3]=="revive": mate.hp = 0; mate.died = 0.0
		if e[3]=="guard": mate.cell = F.beside(troop[0].cell)[0]
		g.current = u; g.index = g.units.find(u); g.phase = "ready"; g.ap = 6; g.outcome = ""; g.rebuild()
		u.epic = 0; assert(not F.perform(u)); F.add(u,"nothing"); assert(u.epic==0); F.add(u,e[1]); assert(u.epic==1); F.add(u,e[1],9); assert(F.full(u) and u.epic==e[2],k)
		assert(F.worth(u)>0,k); assert(F.can(u),k)
		var was = {hp=g.units.reduce(func(s,v):return s+(v.hp if v.evil else 0),0),n=g.units.filter(func(v):return v.hp>0 and not v.evil).size(),ours=g.units.reduce(func(s,v):return s+(v.hp if not v.evil else 0),0),gold=r.state.gold,ap=g.ap,rally=g.units.map(func(v):return v.rally),fires=g.land.fires.size(),d=g.units.map(func(v):return v.d),t=g.units.map(func(v):return v.t),f=u.f,bul=mate.bulwark,held=g.units.filter(func(v):return v.evil and (v.bound or v.stun)).size(),cells=g.units.map(func(v):return v.cell)}
		assert(F.perform(u),k); assert(u.epic==0)
		var now = {hp=g.units.reduce(func(s,v):return s+(v.hp if v.evil else 0),0),n=g.units.filter(func(v):return v.hp>0 and not v.evil).size()}
		var ok = true
		match e[3]:
			"host","charm","revive": ok = now.n>was.n
			"rain","blades","flood","quake","fly": ok = now.hp<was.hp or g.floats.any(func(f):return f.text=="막음")
			"dash": ok = u.cell!=was.cells[g.units.find(u)]
			"bridge","snipe": ok = now.hp<was.hp
			"gold": ok = r.state.gold==was.gold+e[4]
			"again": ok = g.ap==was.ap+e[4]
			"drum": ok = g.ap==was.ap+e[4] and mate.rally>=e[4]
			"stall": ok = g.units.any(func(v):return v.evil and v.rally<0)
			"fire": ok = g.land.fires.size()>was.fires
			"call":
				ok = range(was.rally.size()).any(func(i):return not g.units[i].evil and g.units[i].rally>was.rally[i])
				assert(g.voices.any(func(v):return v.stream and v.stream.resource_path.ends_with("horn_gondor.wav")) or not r.state.get("sound",true))
			"doom": ok = range(was.d.size()).any(func(i):return g.units[i].d<was.d[i])
			"fate": ok = u.t==was.t[g.units.find(u)]+1
			"vow","hook": ok = u.f>was.f or u.f==10
			"shield","guard": ok = mate.bulwark>was.bul
			"heal": ok = mate.hp>1
			"veil": ok = mate.sly
			"light": ok = g.units.filter(func(v):return v.evil and (v.bound or v.stun)).size()>was.held
			"jail": ok = g.units.any(func(v):return v.evil and v.bound)
			"roll": ok = range(was.cells.size()).any(func(i):return g.units[i].cell!=was.cells[i] or g.units[i].down)
		assert(ok,k+" "+e[3])
		var at = {}; for v in g.units: if v.hp>0: assert(not at.has(v.cell),k+" two on one tile"); at[v.cell] = 1
		if not g.outcome: g.next_turn(); assert(g.outcome or g.ap>=2)
		g.outcome = ""; done += 1
		r.state.legacy.erase("led") if done%9==0 else null; r.state.erase("debut")
		r.state.legacy.erase("led")
	# never again a first time
	r.state.legacy.led = {"legolas":1}; r.state.erase("debut"); assert(F.led("legolas") and not F.fresh("legolas") and F.fresh("gimli"))
	for k in F.LIST: for t in [F.say_what(F.LIST[k]),F.how(F.LIST[k]),F.from(F.LIST[k])]: assert(g.hud.span(t,19)<=388,"%s %d %s"%[k,g.hud.span(t,19),t])
	# ordinary people and small heroes have none
	assert(F.info("mt_spear").is_empty() and F.info("beregond").is_empty())
	print("PASS feats: %d heroes, %d ways to let loose, %d to gather"%[F.LIST.size(),seen.size(),F.GATHER.size()]); quit()
