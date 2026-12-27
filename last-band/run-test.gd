extends SceneTree
# Whole campaign smoke test. Every purchase uses the camp rules and actual rewards.
func _initialize():
	call_deferred("play")

func play():
	seed(113)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var r = g.run
	r.file = "user://qa-expedition.json"
	r.fresh()
	r.state.sound = false
	r.state.draft=false
	r.state.gold=35
	for id in ["glorfindel_mounted","warrior_minas_tirith","gondor_archer","warrior_minas_tirith","gondor_archer"]:
		r.enlist(id)
	var attempts = 0
	var tries = {}
	var lost = {}
	while r.state.cleared<70:
		r.camp()
		var wave = r.job.n
		# Buy enough room to field the next unit before hiring.
		while r.state.army.size()<12:
			var id = "rohan_rider"
			if r.state.army.size()==8:
				id = "theoden_foot"
			elif r.state.army.size()==10:
				id = "imrahil"
			if r.points()+g.roster[id].points>r.limit_points():
				var cost = 45+25*r.state.bought
				if r.state.gold<cost:
					break
				r.expand()
			elif r.state.gold>=g.roster[id].price:
				r.state.market_units={at=r.state.cleared,ids=[id],qty={},rerolls=0}
				r.recruits.adjust(id,1)
				r.recruits.confirm()
			else:
				break
		if r.state.army.size()==12:
			for id in r.data.relics:
				r.unlock(id)
			for stat in ["a","w","s","d","f"]:
				for member in r.state.army:
					if r.drill_cost(member)<=r.state.gold:
						r.train(member,stat)
		for attempt in 3:
			if r.journey.injured():
				r.heal_all()
			r.start()
			r.fight()
			r.state.loot = []
			g.auto=true
			attempts+=1
			for step in 8000:
				g._process(2.0)
				if g.outcome:
					break
			assert(g.outcome and g.ap>=0)
			tries[wave] = tries.get(wave,0)+1
			if g.outcome=="패배":
				var k = "%d %s hp%s"%[wave,r.job.mission,r.boss.hp if r.boss else 0]
				lost[k] = lost.get(k,0)+1
			if g.outcome=="승리":
				r.journey.take(randi()%r.state.loot.size()) if r.state.loot else null
				print("wave ",wave," won in ",g.cycle," rounds after ",attempt+1," tries, pts ",r.points()," gold ",r.state.gold)
				break
		if attempts>400:
			print("STALLED wave ",wave," ",tries," ",lost)
			quit(1)
			return
	r.camp()
	print("attempts per stage ",tries)
	print("PASS continuous run from camp to stage 70, attempts ",attempts)
	g.queue_free()
	await process_frame
	quit()
