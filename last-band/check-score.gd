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
	var hall_cues = {"크하잣둠의 다리":"10-khazad-dum","마자르불의 방":"10-khazad-dum","불과 그림자":"10-khazad-dum","고블린 마을 탈출":"03-iron"}
	for index in [2,r.sagas.FIRST+2,r.sagas.FIRST+5,r.sagas.FIRST+6]:
		r.trial = index
		var scenario = r.TRIALS.entry(r,index)
		g.land.arena_id = scenario.map
		for screen in ["deploy","","log","pause","sheet"]:
			r.screen = screen
			assert(g.warband_score()==hall_cues[scenario.name],scenario.name)
		g.outcome = "승리"
		assert(g.warband_score()=="04-ashes")
		g.outcome = ""
	r.trial = -1
	g.land.arena_id = ""
	r.faction = 2
	assert(g.warband_score()=="03-iron")
	r.active = true
	r.job = null
	assert(g.warband_score()=="03-iron")
	r.job = {"map":"erebor"}
	assert(g.warband_score()=="06-basalt")
	r.job.map = "lothlorien"
	assert(g.warband_score()=="05-silver")
	r.boss = {"hp":1}
	assert(g.warband_score()=="03-iron")
	for level in r.data.stages:
		r.job = r.data.stages[level][59]
		assert(g.warband_score()=="10-khazad-dum")
	r.job = {"map":"erebor_hall","boss":null}
	r.boss = {}
	assert(g.warband_score()=="06-basalt")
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
