extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var r = g.run
	var cues = {
		"08-refuge": ["title","settings"],
		"09-bag-end": ["new","hire","camp","member","bonds"],
		"05-silver": ["map","route"],
		"06-basalt": ["gear"],
		"03-iron": ["trial_menu","saga_menu"],
		"04-ashes": ["reward","finale"],
		"01-embers": ["annals"]
	}
	for cue in cues:
		for key in cues[cue]:
			r.screen = key
			assert(g.warband_score()==cue,key)
	r.screen = "deploy"
	r.faction = 0
	assert(g.warband_score()=="07-muster")
	r.faction = 1
	assert(g.warband_score()=="02-riders")
	g.land.arena_id = "helms_deep"
	assert(g.warband_score()=="08-refuge")
	r.trial = 0
	for screen in ["deploy","","log","pause","sheet"]:
		r.screen = screen
		assert(g.warband_score()=="08-refuge")
	g.land.arena_id = "pelennor"
	assert(g.warband_score()=="07-muster")
	r.trial = -1
	g.land.arena_id = ""
	r.faction = 2
	assert(g.warband_score()=="03-iron")
	r.active = true
	r.job = {"map":"erebor"}
	assert(g.warband_score()=="06-basalt")
	r.job.map = "lothlorien"
	assert(g.warband_score()=="05-silver")
	r.boss = {"hp":1}
	assert(g.warband_score()=="03-iron")
	r.job.map = "hornburg"
	assert(g.warband_score()=="08-refuge")
	g.outcome = "승리"
	assert(g.warband_score()=="04-ashes")
	var seen = {}
	for i in g.SHOWCASE.size():
		g.showcase_index = i
		seen[g.warband_score()] = true
	assert(seen.size()==5)
	print("PASS warband score routing and ",g.SHOWCASE.size()," gallery entries")
	g.free()
	quit()
