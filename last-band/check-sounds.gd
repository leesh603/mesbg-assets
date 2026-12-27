extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var f = g.foley
	var count = 0
	for kind in f.TAKES:
		for stream in f.TAKES[kind]:
			if "field_audio/" in stream.resource_path:
				assert(stream.get_length() > .04 and stream.get_length() < 3)
				count += 1
	assert(count==45)
	g.run.state.sound = true
	g.run.skirmish(1,2)
	f.muster() # a horn of our own, no shouting crowd
	assert(f.waiting.size()==1 and f.waiting[0][1]==f.HORNS[g.hud.people(g.units[0])][0] and not f.last.has("drums"))
	g.run.skirmish(0,1,2)
	f.muster()
	assert(f.last.has("drums"))
	f.cavalry({kit="wargRider",id="warg_rider"},true)
	assert(f.last.has("howl") and not f.last.has("horse"))
	f.cavalry({kit="rider",id="rohan_rider"},true)
	assert(f.last.has("horse"))
	var u = {mm=25,weapon="axe",kit="axe",id="test",traits=[],d=6,serial=1,guard=false,shootRange=10}
	var res = {missed=true,ranged=true,damage=0}
	f.blow(u,u,res,false,false)
	assert(f.last.has("flyby") and not f.last.has("plate"))
	res.ranged=false
	res.missed=false
	res.damage=1
	f.blow(u,u,res,false,false)
	assert(f.last.has("axe") and f.last.has("plate"))
	u.kit="wyvern"
	f.blow(u,u,res,false,true)
	assert(f.last.has("beast"))
	var old = f.last.plate
	f.play("plate")
	assert(old!=f.last.plate)
	g.run.state.sound=false
	var recent = g.recent_sound.duplicate()
	f.play("shieldwall")
	assert(recent==g.recent_sound)
	print("PASS 45 streams, calls, mounts, misses, armour, creature, rotation and mute")
	for voice in g.voices: voice.stop()
	g.free()
	await create_timer(.45).timeout
	quit()
