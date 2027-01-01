extends SceneTree
func _initialize():call_deferred("check")
func check():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var f = g.foley
	var s = g.run.state
	s.merge({sound=true,mix_world=2,mix_battle=2},true)
	for stream in [f.PYRE,f.BANNER,f.VAULT]:
		assert(stream.stereo and stream.mix_rate==32000 and stream.get_length()>1.25)
		g.sound(stream,-5)
		var v = g.voices.back()
		assert(v.playing and v.get_meta("channel")=="mix_world")
		var full = v.volume_db
		s.mix_world = 1
		g.refresh_levels()
		assert(is_equal_approx(v.volume_db,full-9))
		s.mix_world = 0
		g.refresh_levels()
		assert(not v.playing)
		s.mix_world = 2
	g.recent_sound.clear()
	g.run.screen = ""
	g.showcase_index = -1
	g.land.arena_id = "moria"
	g.speed = 3
	f.reflection()
	assert(not f.next_call.has("vault"))
	g.speed = 1
	s.mix_battle = 0
	f.reflection()
	assert(not f.next_call.has("vault"))
	s.mix_battle = 2
	f.reflection()
	var echo = g.voices.back()
	assert(echo.playing and echo.stream==f.VAULT and echo.get_meta("rank")==0)
	g.clock += .8
	g.recent_sound.clear()
	f.reflection()
	assert(g.voices.back()==echo)
	g.clock += 1.2
	g.land.arena_id = "pelennor"
	f.reflection()
	assert(g.voices.back()==echo)
	print("PASS stereo world effects, environment volume, cave, priority, cooldown and 3x")
	g.free()
	quit()
