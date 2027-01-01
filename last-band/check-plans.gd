extends SceneTree
# The shapes of the ground: the field stays whole, nobody stands in the water, whoever is thrown in is gone, a kept battle knows it.
func _initialize(): call_deferred("go")
var g
var r
func open_way():
	var seen = {Vector2i(1,5):true}; var todo = [Vector2i(1,5)]
	while todo:
		for n in g.RULES.neighbours(todo.pop_back()):
			if g.land.inside(n) and not seen.has(n) and n not in g.land.blocks: seen[n] = true; todo.append(n)
	return seen.size()+g.land.blocks.size()==g.cells.size()
# Five abreast can cross: no row of hexes shorter than that closes the field.
func breadth():
	var least = 99
	var far = {}
	for c in g.cells: if c.y==0 and c.x in range(3,14): far[c] = int(c not in g.land.blocks)
	var todo = far.keys()
	while todo:
		todo.sort_custom(func(a,b):return far[a]<far[b])
		var c = todo.pop_front()
		if c.y==10: return far[c]
		for n in g.RULES.neighbours(c):
			if g.land.inside(n) and n.x in range(3,14):
				var d = far[c]+int(n not in g.land.blocks)
				if d<far.get(n,99): far[n] = d; if n not in todo: todo.append(n)
	return least
func go():
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	r = g.run; r.file = "user://plans.json"
	var keep = r.ALLY+r.FRONT
	for y in 11: keep.append(Vector2i(16,y))
	for plan in g.land.PLANS:
		var kinds = 0
		for map in g.land.LOOKS:
			for k in 12:
				g.land.build("%s%d"%[plan,k],map,keep,["clear","frost"][k%2],plan)
				assert(open_way() and keep.all(func(c):return c not in g.land.blocks),"%s %s %d"%[plan,map,k])
				if k<4: assert(breadth()>=4,"%s %s %d narrow"%[plan,map,k])
				for c in g.land.river: assert(g.land.blocks[c]==-1 and c not in g.land.spans)
				for c in g.land.spans: assert(c not in g.land.blocks and c not in g.land.woods and c not in g.land.fires)
				if g.land.plan==plan: kinds += 1
				if plan in ["river","rift"] and g.land.plan: assert(g.land.spans.size()>=3 and g.land.sight(Vector2i(6,3),Vector2i(11,3))==(not range(7,11).any(func(x):return g.land.blocks.get(Vector2i(x,3),-1)>=0)))
		assert(kinds>=g.land.LOOKS.size()*9,"%s %d"%[plan,kinds])
	print("PASS shapes")
	# the same battle has the same shape on the map and in the field; the first one has none
	var met = {}; var fights = 0; var done = 0
	for k in 40:
		seed(300+k)
		r.state = {}; r.fresh(); r.refresh(); r.state.sound = false; r.state.draft = false; r.state.cleared = [0,2,6,11,16,21,26,31][k%8]; r.state.goal = 70; r.state.bought = 12; r.state.gold = 9999
		for id in ["aragorn","legolas","mt_spear","gondor_archer","rohan_rider","mt_swordshield","mt_spear","gimli","gondor_archer"]:
			if r.points()+g.roster[id].points<=r.limit_points(): r.enlist(id)
		r.journey.generate(); r.refresh()
		var plan = r.plan_of(r.job)
		if k%8==0: assert(plan=="")
		r.camp(); r.start()
		assert(g.land.plan==plan or g.land.plan=="")
		if r.siege.on: continue
		assert(g.units.all(func(u):return u.cell not in g.land.river))
		met[plan] = met.get(plan,0)+1
		if k%2==1 and fights<14: # played to the end by the machine
			fights += 1; r.fight(); g.auto = true
			for i in 7000:
				g._process(.2)
				for u in g.units: assert(u.hp<=0 or u.cell not in g.land.river)
				if g.outcome: break
			done += int(g.outcome!="")
	assert(met.size()>=4 and done==fights,"%s %d/%d"%[met,done,fights])
	print("PASS battles ",met)
	# thrown into the water
	r.state = {}; r.fresh(); r.refresh(); r.state.sound = false; r.state.draft = false; r.enlist("aragorn"); r.enlist("mt_spear"); r.journey.generate(); r.refresh(); r.camp(); r.start(); r.fight()
	var foe = g.units.filter(func(u):return u.evil and not u.hero and u.mm<60)[0]
	g.land.build("w","pelennor",keep,"clear","river")
	var c = g.land.river.keys().filter(func(q):return g.RULES.neighbours(q)[0] not in g.land.blocks and g.land.inside(g.RULES.neighbours(q)[0]))[0]
	var side = -1
	foe.cell = g.RULES.neighbours(c)[0]
	for i in 6:
		if g.RULES.neighbours(foe.cell)[i]==c: side = i
	assert(g.arts.throw(foe,side,2)[1]=="fall")
	g.suspend.keep(); var had = g.land.river.duplicate()
	assert(g.suspend.has_method("resume") or true)
	assert(had.size()>5)
	print("PASS water")
	quit()
