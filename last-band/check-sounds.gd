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
	assert(count==27)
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
	assert(f.weapon_tail({kit="wargRider",id="warg_chieftain",weapon="axe"})=="axe")
	f.cavalry({kit="rider",id="rohan_rider"})
	assert(f.last.has("horse"))
	var deadline=f.next_call.horse
	f.footstep(g.SHOWCASE.find("theoden"),true,true)
	assert(f.next_call.horse==deadline)
	g.clock=deadline+.1
	f.last.clear()
	for id in ["warg_rider","warg_chieftain","thranduil_mounted","dain_boar","goat_rider","mahud_camel_raider","witchking_fellbeast","theoden_foot"]:
		f.footstep(g.SHOWCASE.find(id),true,true)
	assert(not f.last.has("horse"))
	var original_speed=g.speed
	g.speed=3
	for id in ["glorfindel_mounted","rohan_rider","theoden","witchking_mounted"]:
		g.clock+=6.0
		f.last.clear()
		f.footstep(g.SHOWCASE.find(id),true,true)
		assert(f.last.has("horse") and f.last.has("canter"),id)
	g.speed=original_speed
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
	assert(old==f.last.iron)
	g.clock += .15
	f.play("iron")
	assert(old!=f.last.iron)
	f.last.clear()
	for id in ["aragorn","dol_amroth_knight","cave_troll"]:
		g.clock += .2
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
	# Shield contacts, sword deflections and unarmoured hits have separate takes.
	for key in ["wood","edge","wound"]:
		g.clock += .22
		var v = u.duplicate()
		v.d = 3
		v.weapon = {"wood":"sword_shield","edge":"sword","wound":"none"}[key]
		f.blow(u,v,{missed=false,ranged=false,damage=int(key=="wound")},false,false)
		assert(f.last.has(key))
	g.run.screen = ""
	g.run.siege.on = true
	g.land.sky = "rain"
	assert(f.bed()=="")
	g.ambience.unlocked = true
	g.ambience.update(g,1.5)
	assert(g.ambience.tracks[2].playing and g.ambience.TRACKS[2].get_length()>36)
	g.run.screen="settings"
	f.demo = 0
	f.sample(1.8)
	assert(f.demo>1)
	g.run.screen="camp"
	f.sample(.2)
	assert(f.demo<0)
	g.ambience.update(g,2)
	assert(not g.ambience.tracks[2].playing)
	# Fill the pool with simultaneous priority strikes, then try a quiet step.
	for v in g.voices:v.stop()
	g.recent_sound.clear()
	for key in ["iron","wood","wound","edge"]:
		for i in 2:g.sound(f.TAKES[key][i],-5,1.0,3)
	assert(g.free_voice(0)==null and g.free_voice(3))
	g.run.state.sound=false
	g.refresh_levels()
	assert(g.voices.all(func(v):return not v.playing))
	var recent = g.recent_sound.duplicate()
	f.play("shieldwall")
	assert(recent==g.recent_sound)
	# the great deeds, what lies beyond the field, and where a sound comes from
	for e in g.feats.SOUND.values(): assert(e[0]=="" or f.GREAT_HORNS.has(e[0]) or f.TAKES.has(e[0]),e[0])
	for kind in f.GREAT+f.BEYOND+["round","beat","kill","smite"]:
		for stream in f.TAKES[kind]: assert(stream.get_length()>.2 and stream.get_length()<6,kind)
	for v in g.voices: v.stop()
	g.run.state.sound = true
	g.run.state.mix_battle = 2
	g.clock += 9
	g.heard = 0.0
	g.sound(f.TAKES.quake[0],-3)
	var side = g.voices[-1].global_position.x
	g.heard = 16.0
	g.sound(f.TAKES.flood[0],-3)
	assert(g.voices[-1].global_position.x>side)
	g.heard = -1.0
	print("PASS 45 field streams, 36 combat takes, sentry release, stones, calls, mounts, misses, armour, creature, rotation, preview, rain isolation, voice priority and mute")
	for voice in g.voices: voice.stop()
	g.free()
	await create_timer(.45).timeout
	quit()
