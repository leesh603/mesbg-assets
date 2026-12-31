extends SceneTree
const FIELD = preload("res://war_horn.wav")

func _initialize():call_deferred("test")

func test():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var r = g.run
	r.file = "user://horn-mix-test.json"
	r.fresh()
	r.refresh()
	r.screen = ""
	r.state.sound = true
	r.state.mix_battle = 2
	g.showcase_index = -1
	g.speed = 1
	var f = g.foley
	assert(g.mix_level("mix_horn")==2)
	f.play("west",-9)
	var first = g.voices.back()
	assert(first.playing and first.get_meta("channel")=="mix_horn")
	g.sound(FIELD)
	assert(g.voices.back()==first)
	first.stop()
	g.clock += 2.5
	g.sound(FIELD)
	assert(g.voices.back()==first)
	g.clock += .2
	g.speed = 3
	g.sound(FIELD)
	var war = g.voices.back()
	assert(war.stream==FIELD and war.playing)
	war.stop()
	g.clock += 3.9
	f.play("deep")
	assert(g.voices.back()==war)
	g.clock += .2
	f.play("deep")
	var call = g.voices.back()
	var full = call.volume_db
	assert(call.stream==f.TAKES.deep[0] and call.playing)
	r.state.mix_horn = 1
	g.refresh_levels()
	assert(is_equal_approx(call.volume_db,full-9))
	r.state.mix_battle = 1
	g.refresh_levels()
	assert(is_equal_approx(call.volume_db,full-18))
	r.state.mix_horn = 0
	g.refresh_levels()
	assert(not call.playing)
	for key in f.SIGNALS:
		g.clock += 6
		f.skill(key)
		assert(g.voices.back().stream==f.skills[key])
		assert(g.voices.back().playing)
	g.clock += 6
	f.play("wood")
	assert(g.voices.back().playing and g.voices.back().get_meta("rank")==3)
	r.fresh()
	assert(r.state.mix_horn==0)
	r.state.mix_horn = 2
	r.state.mix_battle = 0
	assert(g.mix_level("mix_horn")==0)
	print("PASS horn spacing, independent levels, 8 layered skill cues, impact, settings carry")
	for v in g.voices:v.stop()
	g.free()
	await create_timer(.35).timeout
	quit()
