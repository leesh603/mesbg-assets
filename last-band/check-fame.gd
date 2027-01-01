extends SceneTree
# Who answers the call: the heroes of the tales often, the far wizards hardly ever, everybody sometimes.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false); var r = g.run; var R = r.recruits; r.file = "user://fame.json"
	for k in R.MAIN: assert(g.roster.keys().any(func(id):return R.root(id)==k),k)
	for draft in [true,false]:
		var n = 0; var main = 0; var wizard = 0; var who = {}
		for t in 40:
			seed(t); r.state = {}; r.fresh(); r.state.draft = draft; r.state.sound = false; r.state.cleared = 0 if draft else 6; r.state.bought = 0 if draft else 6; r.refresh()
			for k in 5:
				R.roll()
				for id in r.state.market_units.ids:
					if g.roster[id].hero: n += 1; main += int(R.root(id) in R.MAIN); wizard += int(R.root(id) in R.WIZARDS); who[R.root(id)] = 1
		assert(main>n*.5 and main<n*.8 and wizard<=n*.02 and who.size()>50,str([n,main,wizard,who.size()]))
	print("PASS fame"); quit()
