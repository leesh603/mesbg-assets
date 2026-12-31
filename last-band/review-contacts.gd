extends SceneTree
# Optional native mix reference. Run in game/ with --headless --audio-driver Dummy
# --script ../review-contacts.gd -- /absolute/path/to/contacts.wav
const FIGHTERS = ["aragorn","gimli","uruk_pike","cave_troll","great_eagle","gondor_archer"]

const EXPECTED = ["aircut","axe","lance","maul","claw","pierce"]

func _initialize():
	call_deferred("record")

func record():
	var args = OS.get_cmdline_user_args()
	assert(args.size()==1 and args[0].is_absolute_path())
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.run.file = "user://review-contacts.json"
	g.run.fresh()
	g.run.refresh()
	g.run.screen = ""
	g.run.state.merge({music=0,sound=true,mix_world=0,mix_battle=2,quiet=false},true)
	var recorder = AudioEffectRecord.new()
	AudioServer.add_bus_effect(0,recorder)
	recorder.set_recording_active(true)
	var victim = g.make_unit("mt_swordshield",Vector2i(6,3))
	victim.d = 6
	var start = Time.get_ticks_msec()
	g.clock = 0.0
	var at = .4
	for speed in [1,3]:
		g.speed = speed
		assert(g.foley.fast()==(speed==3))
		for i in FIGHTERS.size():
			var id = FIGHTERS[i]
			var u = g.make_unit(id,Vector2i(5,3))
			var bow = id=="gondor_archer"
			while g.clock<at:
				await process_frame
				g.clock = (Time.get_ticks_msec()-start)*.001
			if bow:g.foley.release(u)
			else:g.foley.swing(u)
			while g.clock<at+(.30 if bow else .15)/speed:
				await process_frame
				g.clock = (Time.get_ticks_msec()-start)*.001
			g.foley.blow(u,victim,{ranged=bow,missed=false,damage=1},g.STRIKES.heavy(u),false)
			var layer = EXPECTED[i]
			var stream = g.foley.TAKES[layer][g.foley.last[layer]]
			assert(g.voices.any(func(v):return v.playing and v.stream==stream))
			print(speed,"x ",id," ",stream.resource_path.get_file())
			at += 1.2/speed
		at += .55
	await create_timer(1).timeout
	recorder.set_recording_active(false)
	var recording = recorder.get_recording()
	assert(recording.save_to_wav(args[0])==OK)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	g.free()
	print("PASS weapon mixer at 1x and 3x")
	quit()
