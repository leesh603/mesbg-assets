extends SceneTree
# The cavalry charge and prone fighters.
var g
func _init():
	call_deferred("go")

func pair(mine,foe,gap):
	g.reset()
	g.land.clear()
	g.units.clear()
	var a = g.make_unit(mine,Vector2i(4,5))
	var b = g.make_unit(foe,Vector2i(4+gap,5))
	a.evil = false
	b.evil = true
	g.make_unit("moria_goblin",Vector2i(15,1)).evil = true
	g.make_unit("gondor_archer",Vector2i(1,9)).evil = false
	g.prepare()
	return [a,b]

func play(until):
	for k in 400:
		if g.phase in ["might","shield"]:g.answer(false)
		if until.call():return true
		g._process(.03)
	printerr("stuck in ",g.phase," ",g.elapsed," screen ",g.run.screen," outcome ",g.outcome," now ",g.current.id)
	return false

func go():
	seed(11)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.run.file = "user://check-charge.json"
	g.run.fresh()
	g.run.refresh()
	g.run.state.sound = false
	var R = g.RULES
	# a clear run of two tiles is a charge, one tile or rough ground is not
	var p = pair("rohan_rider","orc_sword",4)
	var rider = p[0]
	var line = [Vector2i(5,5),Vector2i(6,5)]
	assert(rider.skill in ["charge","pin"] and "mounted" in rider.traits)
	assert(g.gallop(rider,line) and (g.gallop(rider,line.slice(0,1))==g.profile.has(rider,"rein")))
	g.land.woods[line[1]] = true
	assert(not g.gallop(rider,line))
	g.land.woods.erase(line[1])
	assert(not g.gallop(p[1],line))
	# more dice, twice the blows, and the loser is on the ground
	var knocked = 0
	var ridden = 0
	for i in 60:
		p = pair("rohan_rider","orc_sword",3)
		var a = p[0]
		var b = p[1]
		b.hp = 3
		b.w = 3
		g.target = b
		g.move_to(line)
		assert(a.charge)
		assert(play(func():return g.phase=="strike"))
		assert(R.dice(a,b,0,true)==R.dice(a,b,0,false)+1)
		assert(R.blows(a,b,true)==2*R.blows(a,b,false))
		assert(play(func():return g.phase=="hit"))
		if g.result.wins:
			ridden += 1
			assert(g.result.verb in ["카발리 차지","운명 방어"])
			if b.hp>0:
				knocked += 1
				assert(b.down and b.cell==Vector2i(7,5) and not b.guard)
		else:
			assert(not b.down)
	assert(ridden>20 and knocked>5)
	# prone: no blow back, twice the blows, holds nobody, supports nobody; the winner gets up
	var up = 0
	for i in 60:
		p = pair("warrior_minas_tirith","orc_sword",1)
		var a = p[0]
		var b = p[1]
		var plain = R.blows(a,b,false)
		assert(a.cell in g.grip(a))
		assert(g.topple(b,true) and not g.topple(b,true))
		assert(R.blows(a,b,false)==2*plain and not a.cell in g.grip(a))
		var life = a.hp
		g.target = b
		g.ap = 5
		g.strike()
		assert(play(func():return g.phase=="hit"))
		assert(a.hp==life)
		if g.result.rose:
			up += 1
			assert(not b.down)
	assert(up>8)
	# getting up costs two points; the held stay down
	p = pair("warrior_minas_tirith","orc_sword",3)
	g.topple(p[1],true)
	p[1].bound = 1
	while g.current!=p[1]:g.next_turn()
	assert(p[1].down and g.ap==2)
	g.next_turn()
	while g.current!=p[1]:g.next_turn()
	assert(not p[1].down and g.ap==p[1].budget-2)
	# riders and giants keep their feet; a man as strong as a troll is not ridden down
	assert(not g.topple(g.make_unit("rohan_rider",Vector2i(2,2)),true))
	var troll = null
	for id in g.SHOWCASE:
		if g.roster[id].mm>=60:troll = id
	assert(not g.topple(g.make_unit(troll,Vector2i(2,8)),true))
	# the art finds a run where the plain attack would only step
	p = pair("rohan_rider","orc_sword",3)
	var c = g.arts.cells(p[0]).get(p[1].cell,g.ZERO)
	assert(p[0].skill!="charge" or c!=g.ZERO and g.gallop(p[0],g.paths[c]))
	print("PASS cavalry charge and prone: %d of 60 ridden down, %d knocked prone, %d of 60 got up by winning"%[ridden,knocked,up])
	quit()
