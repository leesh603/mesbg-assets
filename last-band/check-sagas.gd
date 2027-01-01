extends SceneTree
# Plays every story battle with the computer on both sides. Pass a count after "--" to measure the balance.
func _initialize():
	call_deferred("play")

func play():
	seed(7)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var r = g.run
	r.file = "user://qa-saga.json"
	r.state.sound = false
	var S = r.sagas
	var args = OS.get_cmdline_user_args()
	var times = int(args[0]) if args else 2
	var fought = 0
	var over = {}
	for i in S.LIST.size():
		var e = S.LIST[i]
		for w in e.get("waves",[]):
			for id in w[2]:
				assert(id in g.roster,id)
		for id in e.army+e.enemy+e.lose:
			assert(id in g.roster and g.SHOWCASE.has(id),id)
		if e.name=="아몬 술의 밤":
			assert(e.enemy+e.waves[0][2]+e.waves[1][2]==r.RING.NINE)
		var won = 0
		var rounds = 0
		var stars = 0
		for k in times:
			r.state.legacy.erase("sagas")
			r.skirmish(0,2,S.FIRST+i)
			assert(g.units.size()==e.army.size()+e.enemy.size())
			assert(g.units.all(func(u):return u.cell not in g.land.blocks and g.occupant(u.cell)==u),e.name)
			if e.get("nine",false):
				assert(g.units.all(func(u):return not u.evil or u.cell.x>8))
				for w in e.waves:
					var at=S.doors(w)
					assert(at.size()==3)
					for c in at:
						assert(c.x==0 if w[0]==3 else c.y==0)
						assert(not g.occupant(c) and c not in g.land.pits and c not in g.land.fires)
			r.fight()
			g.auto = true
			for step in 9000:
				g._process(.7)
				if g.outcome:
					break
			assert(g.outcome!="",e.name)
			var good = g.outcome=="승리"
			won += int(good)
			rounds += g.cycle
			stars += S.stars(e.name)
			assert(good==(S.stars(e.name)>0))
			fought += 1
		over[e.name] = [won,rounds]
		print("%-14s %d/%d  %.1fR  별 %.1f"%[e.name,won,times,float(rounds)/times,stars/maxf(1,won)])
	r.screen = "saga_menu"
	assert(r.lobby()=="saga_menu")
	print("PASS ",fought," story battles, goals, waves and honours")
	quit()
