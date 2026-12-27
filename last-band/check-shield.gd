extends SceneTree
# Shielding: who may, when he is asked, what it changes and that it ends with the blow.
var g
func _init():
	call_deferred("go")

func duel(mine,foe,evil_turn=true):
	var r = g.run
	r.skirmish(0,2,108)
	r.fight()
	g.auto = false
	var a = g.units.filter(func(u):return u.evil==evil_turn and u.id==foe)
	var b = g.units.filter(func(u):return u.evil!=evil_turn and u.id==mine)
	if a.is_empty() or b.is_empty():
		return []
	for i in 80:
		if g.current==a[0]:break
		g.next_turn()
	assert(g.current==a[0])
	for v in g.units:
		if v!=a[0] and v!=b[0]:v.cell = Vector2i(0,v.serial%11) if v.evil==b[0].evil else Vector2i(16,v.serial%11)
	b[0].cell = Vector2i(8,5)
	a[0].cell = Vector2i(9,5)
	a[0].charge = false
	b[0].guard = false
	b[0].bound = 0
	g.ap = 5
	g.target = b[0]
	return [a[0],b[0]]

func go():
	seed(5)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.run.file = "user://check-shield.json"
	g.run.fresh()
	g.run.refresh()
	g.run.state.sound = false
	var R = g.RULES
	g.run.skirmish(0,2,108)
	g.run.fight()
	var foes = g.units.filter(func(u):return u.evil)
	var ours = g.units.filter(func(u):return not u.evil and R.bears(u))
	assert(ours and foes.any(func(u):return R.bears(u)))
	assert(not g.units.any(func(u):return R.bears(u) and u.bow))
	var id = ours[0].id
	var foe = foes[0].id
	# asked, raised, twice the dice, no blow back, down again afterwards
	var blocks = 0
	var hurt = 0
	for i in 60:
		var p = duel(id,foe)
		var a = p[0]
		var b = p[1]
		var o = g.shield_odds(b,a)
		assert(o[1]<o[0] and not b.guard)
		var dice = R.parry(b,a)
		var life = a.hp
		var spirit = g.spirit[0]
		g.strike()
		assert(g.phase=="shield" and g.ask.u==b)
		g.answer(true)
		assert(b.guard and b.raised and R.parry(b,a)==dice+int(b.a))
		for k in 200:
			if g.phase=="might":g.answer(false)
			if g.phase=="hit":break
			g._process(.03)
		assert(g.phase=="hit" and a.hp==life)
		if g.result.block:
			blocks += 1
			assert(b.hp>0 and g.result.damage==0 and g.result.verb=="방패 막기")
			assert(g.spirit[0]==mini(spirit+1,g.arts.MOST))
		else:hurt += 1
		for k in 80:
			if g.phase!="hit":break
			g._process(.03)
		assert(not b.raised and not b.guard)
	assert(blocks>5 and hurt>0)
	# fighting back leaves the shield down
	var q = duel(id,foe)
	g.strike()
	g.answer(false)
	assert(g.phase!="shield" and not q[1].guard)
	# never against arrows, when bound, or twice for one blow; automatic when set so
	q = duel(id,foe)
	q[1].bound = 1
	assert(not g.shield_call())
	q[1].bound = 0
	g.run.state.shield = false
	assert(not g.shield_call())
	g.run.state.shield = true
	# the enemy decides for himself
	var up = 0
	var tries = 0
	for i in 12:
		for e in foes.filter(func(u):return R.bears(u)):
			var p = duel(e.id,"aragorn",false)
			if p.is_empty():continue
			g.strike()
			assert(g.phase!="shield")
			tries += 1
			up += int(p[1].raised)
	print("enemy raised ",up,"/",tries)
	assert(tries)
	print("PASS shielding: prompt, doubled dice, no counter, one blow only, %d blocks of 60"%blocks)
	quit()
