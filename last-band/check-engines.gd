extends SceneTree
# The devices of the ground: where they stand, whom they strike, that both sides use them, and that battles with them end.
func _initialize(): call_deferred("go")
var g
var r
func field(plan,map="amon_sul"):
	r.state = {}; r.fresh(); r.refresh(); r.state.sound = false; r.state.draft = false; r.state.cleared = 6; r.state.goal = 70; r.state.bought = 12; r.state.gold = 9999
	for id in ["aragorn","legolas","mt_spear","mt_spear","gondor_archer"]: r.enlist(id)
	r.journey.generate(); r.refresh()
	for m in r.state.road.cols[int(r.state.road.col)]: m.mission = "annihilation"
	r.refresh(); r.camp(); r.start()
	g.land.build("e%d"%randi(),map,g.units.map(func(u):return u.cell)+[Vector2i(16,5)],"clear",plan)
	r.job.sites = []; r.sites.lay(); r.fight()
	return r.job.sites.filter(func(e):return e.k in r.sites.engines.KINDS)
func apart():
	for u in g.units: u.cell = Vector2i(16 if u.evil else 0,g.units.find(u)%11)
func go():
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	r = g.run; r.file = "user://engines.json"; seed(4)
	var E = r.sites.engines
	var many = {}
	for k in 12:
		for plan in g.land.PLANS:
			for e in field(plan):
				many[plan] = many.get(plan,0)+1
				assert(plan in E.KINDS[e.k][3] and r.sites.cell(e) not in g.land.blocks and not g.occupant(r.sites.cell(e)) if g.phase!="walk" else true)
	assert(many.size()==6,str(many))
	assert(field("").is_empty())
	# a bridge goes down with whoever stands on it, the last one never
	field("river"); apart()
	var foe = g.units.filter(func(u):return u.evil and not u.hero and u.mm<60 and "flying" not in u.traits)[0]
	var me = g.units.filter(func(u):return not u.evil)[0]
	var hero = g.units.filter(func(u):return not u.evil and u.hero)[0]
	var ways = g.land.spans.size(); assert(ways>=3)
	foe.cell = g.land.spans.keys()[1]; foe.stout = 0
	var e = {k="winch",x=6,y=3,gone=false}
	assert(E.zone(e,false)==[foe.cell],str(E.zone(e,false))); assert( E.worth(e,me)==1)
	var spot = foe.cell
	E.use(e,me); assert(foe.hp==0 and spot in g.land.blocks and spot in g.land.river and spot not in g.land.spans)
	hero.cell = g.land.spans.keys()[0]; spot = hero.cell; hero.hp = 3; hero.w = 3; hero.t = 0
	var evil = g.units.filter(func(u):return u.evil and u.hp>0)[0]
	assert(E.worth(e,evil)==1); E.use(e,evil); assert(hero.cell!=spot and hero.cell not in g.land.blocks and hero.hp<3)
	for i in 9: E.use(e,me)
	assert(E.zone(e,false)==[] and E.use(e,me)=="" and g.land.spans.size()>=1)
	# rocks strike friend and foe in three rows
	field("pass"); apart()
	var all = g.units.filter(func(u):return u.hp>0 and u.mm<60 and "mounted" not in u.traits)
	var bad = all.filter(func(u):return u.evil)[0]; var good = all.filter(func(u):return not u.evil and not u.hero)[0]
	bad.cell = Vector2i(8,5); good.cell = Vector2i(9,4); bad.w = 30; bad.hp = 30; good.w = 30; good.hp = 30; bad.d = 1; good.d = 1; bad.t = 0; good.t = 0
	e = {k="rocks",x=6,y=5,gone=false}
	assert(E.zone(e,false).has(Vector2i(8,5)) and not E.zone(e,false).has(Vector2i(8,8)) and E.worth(e,me)==0)
	for i in 5: E.use(e,me)
	assert(bad.hp<30 and good.hp<30 and me.hp>0)
	# a wall opens the way
	var walls = []
	for i in 9:
		walls = field("town").filter(func(q):return q.k=="wall")
		if walls: break
	apart(); var c = r.sites.cell(walls[0]); var stones = E.stones(c); assert(stones.size()==2)
	E.use(walls[0],me); assert(stones.all(func(b):return b not in g.land.blocks))
	# the banner, the lights
	field("crown"); apart(); var was = me.rally; me = g.units.filter(func(u):return not u.evil)[0]; me.shaken = true; was = me.rally
	E.use({k="cairn",x=8,y=5,gone=false},me); assert(me.rally==was+2 and not me.shaken)
	field("marsh"); apart(); foe = g.units.filter(func(u):return u.evil and u.hp>0)[0]; me = g.units.filter(func(u):return not u.evil)[0]
	foe.cell = g.cells.filter(func(q):return q not in g.land.blocks and g.RULES.neighbours(q).any(func(n):return n in g.land.river))[0]
	E.use({k="wisps",x=6,y=5,gone=false},me); assert(foe.bound>=1 and me.bound==0)
	# nobody of the machine's brings rocks on his own men by chance; a hand on the glass may
	field("pass"); apart(); me = g.units.filter(func(u):return not u.evil)[0]; good = g.units.filter(func(u):return not u.evil and u!=me)[0]
	r.job.sites = [{k="rocks",x=6,y=5,gone=false}]; me.cell = Vector2i(6,5); good.cell = Vector2i(8,5)
	g.auto = true; r.sites.visit(me); assert(not r.job.sites[0].gone)
	g.auto = false; g.marching = false; me.auto = false; r.sites.visit(me); assert(r.job.sites[0].gone)
	# kept in a battle that is put down
	var text = JSON.stringify(r.job.sites); assert(JSON.parse_string(text)[0].k=="rocks")
	# who falls with the bridge is drawn falling
	field("river"); apart(); foe = g.units.filter(func(u):return u.evil and not u.hero and u.mm<60 and "flying" not in u.traits)[0]
	foe.cell = g.land.spans.keys()[1]; foe.stout = 0; E.use({k="winch",x=6,y=3,gone=false},g.units.filter(func(u):return not u.evil)[0])
	assert(foe.fell and foe.slide.has("from"))
	print("PASS engines")
	# the machine plays with them, on both sides
	var used = {ours=0,theirs=0}; var ended = 0
	for k in 18:
		seed(70+k); field(["river","pass","town","crown","marsh","rift"][k%6]); g.auto = true
		var last = {}
		for i in 6000:
			g._process(.2)
			for u in g.units: assert(u.hp<=0 or u.cell not in g.land.river,"%s in the water"%u.id)
			for s in r.job.sites:
				if s.gone and not s.has("seen") and s.k in E.KINDS: s.seen = true; used["theirs" if g.current.evil else "ours"] += 1
			if g.outcome: break
		ended += int(g.outcome!="")
	assert(ended==18,str(ended))
	print("PASS play ",used)
	quit()
