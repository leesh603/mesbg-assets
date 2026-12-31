extends SceneTree
# What the dice show is what was thrown; every people has its own; the great throws come before the reckoning and can be hurried.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false); var D = g.dice
	assert(D.SHEET.get_height()==D.peoples.size()*D.CELL and D.SHEET.get_width()==8*D.CELL)
	for u in g.roster.values(): assert(u.faction in D.peoples,u.faction)
	var img = D.SHEET.get_image(); if img.is_compressed(): img.decompress()
	var seen = {}
	for k in D.peoples.size():
		var h = hash(img.get_region(Rect2i(170,k*34,34,34)).get_data()); assert(h not in seen,D.peoples[k]); seen[h] = 1
	var r = g.run; r.file = "user://dice.json"; seed(8); r.state = {}; r.fresh(); r.state.sound = false; r.state.draft = false; r.state.lessons = false; r.state.cleared = 6; r.state.bought = 9; r.refresh()
	for id in ["aragorn","gimli","legolas","mt_spear"]: r.enlist(id)
	r.state.relics.append("miruvor"); r.journey.generate(); r.refresh()
	for m in r.state.road.cols[int(r.state.road.col)]: m.mission = "annihilation"
	r.refresh(); r.camp(); r.start(); r.fight()
	# courage: the words and the dice agree
	var u = g.units.filter(func(v):return not v.evil)[0]
	for i in 200:
		D.live.clear(); var won = D.courage(u,3); var e = D.live[0]
		assert(won==(e.list[0]+e.list[1]+3>=10) and won==e.won)
	# fate in a duel
	var foe = g.units.filter(func(v):return v.evil)[0]; var fates = 0
	for i in 300:
		u.t = 2; u.hp = 3
		var res = {wins=false,ranged=false,missed=false,hits=2,left=2,right=5,threshold=4,charge=false,spent=0,need=0}
		g.RULES.finish(u,foe,res)
		for t in res.throws:
			if t[3]=="운명":
				fates += 1; assert(t[0]==u and t[1].size()==2 and t[4]==(t[1].any(func(n):return n>=4)) and 2-t[1].filter(func(n):return n>=4).size()>=res.damage)
	assert(fates==300)
	# spells
	g.RULES.best_roll(3); assert(g.RULES.thrown.size()==3)
	# events: the chance as a die
	for e in [[1.0,0],[.95,2],[.5,4],[.35,5],[.2,6],[.65,3]]: assert(r.stories.need({p=e[0]})==e[1],str(e))
	# the reckoning waits for the draught
	var saved = 0; var lost = 0
	for k in 40:
		r.fates = []; r.notes = []
		for v in g.units:
			if not v.evil and v.hero: v.hp = 0; v.safe = false
		var army = r.state.army.duplicate(); r.toll(); r.state.army = army
		assert(r.fates.size()==3)
		for f in r.fates:
			assert(f.won==(f.roll>=4)); saved += int(f.won); lost += int(not f.won)
	assert(saved>40 and lost>40,str([saved,lost]))
	g.outcome = "승리"; r.ended = g.clock; g.hud.menu.h = g.hud; g.hud.menu.g = g; g.hud.menu.r = r
	assert(g.hud.fated()); g.hud.fate_of = r.fates; g.hud.fate = 0; g.hud.fate_at = g.clock
	for k in 3:
		g.hud.fate_on(); assert(g.clock-g.hud.fate_at>=D.FALL-.001 and g.hud.fate==k)
		g.hud.fate_on(); assert(g.hud.fate==k+1)
	assert(not g.hud.fated() and r.ended==g.clock)
	print("PASS dice: %d peoples, %d of %d heroes back"%[D.peoples.size(),saved,saved+lost])
	quit()
