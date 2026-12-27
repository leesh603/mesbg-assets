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
	var clips = {}
	for kind in ["soil","canter","stomp","land","sweep","flex","loose","edge","iron","wood","pierce","wound"]:
		for stream in f.TAKES[kind]:
			assert(stream.get_length()>.1 and stream.get_length()<.95)
			assert(not clips.has(stream.resource_path))
			clips[stream.resource_path] = true
	assert(clips.size()==36)
	g.run.state.sound = true
	g.run.skirmish(1,2)
	f.muster() # a horn of our own, no shouting crowd
	assert(f.waiting.size()==1 and f.waiting[0][1]==f.HORNS[g.hud.people(g.units[0])][0] and not f.last.has("drums"))
	g.run.skirmish(0,1,2)
	f.muster()
	assert(f.last.has("drums"))
	f.cavalry({kit="wargRider",id="warg_rider"})
	assert(f.last.has("howl") and not f.last.has("horse"))
	f.cavalry({kit="rider",id="rohan_rider"})
	assert(f.last.has("horse"))
	var u = {mm=25,weapon="axe",kit="axe",id="test",traits=[],d=6,serial=1,guard=false,shootRange=10}
	var res = {missed=true,ranged=true,damage=0}
	f.blow(u,u,res,false,false)
	assert(f.last.has("flyby") and not f.last.has("iron"))
	res.ranged=false
	res.missed=false
	res.damage=1
	f.blow(u,u,res,false,false)
	assert(f.last.has("axe") and f.last.has("iron"))
	u.kit="wyvern"
	f.blow(u,u,res,false,true)
	assert(f.last.has("beast"))
	var old = f.last.iron
	f.play("iron")
	assert(old!=f.last.iron)
	f.last.clear()
	for id in ["aragorn","dol_amroth_knight","cave_troll"]:
		f.footstep(g.SHOWCASE.find(id))
	assert(f.last.has("soil") and f.last.has("canter") and f.last.has("stomp"))
	var stone = g.make_unit("cave_troll",Vector2i(2,2))
	assert(stone.toss)
	f.wind_up(stone)
	f.release(stone)
	f.blow(stone,u,{damage=1,ranged=true,missed=false},true,false)
	assert(f.last.has("sweep") and not f.last.has("loose") and not f.last.has("flex") and not f.last.has("pierce"))
	var bow = g.make_unit("gondor_archer",Vector2i(3,2))
	var mark = g.make_unit("orc_swordshield",Vector2i(6,2))
	g.arts.loose(bow,mark)
	assert(f.last.has("flex") and not f.last.has("loose"))
	g.arts.settle(g.LOOSE-.001)
	assert(not f.last.has("loose"))
	g.arts.settle(g.LOOSE)
	assert(f.last.has("loose"))
	var released = f.last.loose
	g.arts.settle(g.CONTACT-.01)
	assert(f.last.loose==released)
	g.run.state.sound=false
	var recent = g.recent_sound.duplicate()
	f.play("shieldwall")
	assert(recent==g.recent_sound)
	print("PASS 45 field streams, 36 combat takes, sentry release, stones, calls, mounts, misses, armour, creature, rotation and mute")
	for voice in g.voices: voice.stop()
	g.free()
	await create_timer(.45).timeout
	quit()
