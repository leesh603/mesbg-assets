extends SceneTree
# The advance: one order walks the band up until somebody can strike, spends nothing, stops at a touch and at the first blow.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	var r = g.run; r.file = "user://march.json"
	var taps = 0; var plain = 0; var forced = 0; var led = 0; var fights = 0
	for k in 6:
		seed(900+k)
		r.fresh(); r.refresh(); r.state.sound=false; r.state.cleared=[1,6,11,13][k%4]; r.state.draft=false; r.state.bought=3+k%4
		for id in ["aragorn","mt_spear","gondor_archer","legolas","mt_swordshield","rohan_rider","mt_spear","gondor_archer"]:
			if r.points()+g.roster[id].points<=r.limit_points(): r.enlist(id)
		r.journey.generate(); r.refresh()
		for m in r.state.road.cols[int(r.state.road.col)]: m.mission = "annihilation"
		r.refresh(); r.camp(); r.start(); r.fight(); fights += 1
		var walked = 0; var might = g.units.filter(func(u):return not u.evil).map(func(u):return [u.m,u.will])
		var stopped = false
		for i in 9000:
			g._process(.1)
			if g.outcome or g.cycle>6: break
			if g.phase in ["might","dare","shield"] and g.elapsed>1.2: g.answer(true)
			if g.playable() and not g.marching:
				if g.can_march():
					g.march(); taps += 1
					assert(g.marching and g.hands_off())
					if k==0 and not stopped:
						stopped = true; g.tap(Vector2(600,300)); assert(not g.marching and not g.current.get("auto",false) and g.playable()); g.march()
				else:
					if walked==0: # nothing was spent on the way
						walked = 1
						if g.units.all(func(u):return u.kills==0) and g.cycle==1: assert(g.units.filter(func(u):return not u.evil).map(func(u):return [u.m,u.will])==might)
					if g.current.bound==0 and g.phase=="ready": if not g.reaches(): forced += 1
					g.entrust(g.current); plain += 1
			if g.marching and g.phase=="walk" and g.elapsed<.11: led += int(not g.current.evil)
			if g.marching and g.phase=="walk" and not g.current.evil: # never into reach of an enemy
				for v in g.units:
					if v.hp>0 and v.evil: assert(not g.strike_zone(v).has(g.path.back()))
	print("orders to advance per battle %.1f, walked for him %.1f, his own turns out of reach %.1f, all his own %.1f"%[taps/float(fights),led/float(fights),forced/float(fights),plain/float(fights)])
	print("PASS march")
	quit()
