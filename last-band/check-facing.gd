extends SceneTree
# Through whole automatic battles nobody at rest looks away from the nearest foe.
func _init():
	call_deferred("go")

func go():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	var r = g.run
	r.file = "user://check-facing.json"
	r.fresh()
	r.state.sound = false
	r.state.draft = false
	var seen = 0
	var turned = 0
	for match_ in 6:
		seed(match_)
		r.skirmish(match_%4,(match_+1+match_/4)%4)
		r.fight()
		g.auto = true
		var late = {}
		for step in 5000:
			var before = g.units.map(func(u):return u.facing)
			g._process(.12)
			if g.outcome:break
			for i in mini(before.size(),g.units.size()):turned += int(g.units[i].facing!=before[i])
			if g.phase not in ["ready","strike"]:continue
			g.face_foes()
			for u in g.units:
				if u.hp<=0 or u.down:continue
				var x = g.pos(u.cell).x
				if g.phase=="strike" and u in [g.current,g.target]:
					var v = g.target if u==g.current else g.current
					var way = g.pos(v.cell).x-x
					assert(absf(way)<4 or way*u.facing>0)
					continue
				var foes = g.units.filter(func(v):return v.hp>0 and v.evil!=u.evil)
				if not foes or u==g.current:continue
				var near = foes.reduce(func(a,v):return mini(a,g.RULES.distance(u.cell,v.cell)),999)
				var close = foes.filter(func(v):return g.RULES.distance(u.cell,v.cell)==near).map(func(v):return (g.pos(v.cell).x-x)*u.facing)
				seen += 1
				# Beside an enemy at once, farther off after a moment's thought.
				if close.any(func(w):return w>-4): late.erase(u.serial)
				elif near<=1: assert(false)
				else:
					if not late.has(u.serial): late[u.serial] = g.clock
					assert(g.clock-late[u.serial]<1.2)
	assert(turned>20)
	# straight up and down he keeps looking the way he did; a real change of direction turns him
	var W = g.PITCH.x
	assert(g.LIMBS.looks([0,W/2,0,W/2,0],1,W)==[1,1,1,1] and g.LIMBS.looks([0,W/2,0,W/2,0],-1,W)==[-1,-1,-1,-1])
	assert(g.LIMBS.looks([0,W,2*W],-1,W)==[1,1] and g.LIMBS.looks([0,-W/2,-W],1,W)[0]==-1)
	print("PASS facing: %d fighters at rest looked at, %d turns"%[seen,turned])
	quit()
