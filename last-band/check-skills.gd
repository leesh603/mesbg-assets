extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.run.state.sound = true
	var f = g.foley
	var keys = ["spell_fail","spell_resist"]
	for spell in g.magic.LIST: keys.append("spell_"+spell)
	for deed in g.deeds.LIST: keys.append("deed_"+deed)
	for art in g.arts.LIST: if art not in g.arts.LENT: keys.append("art_"+art)
	for id in g.valor.lore.acts: keys.append("hero_"+id)
	for hero in g.valor.lore.heroes:
		assert(g.valor.lore.heroes[hero] in g.valor.lore.acts)
	for power in f.BOSS_SOUND:
		keys.append(f.boss_key(power,true))
		keys.append(f.boss_key(power,false))
	assert(keys.size()==262+2*f.BOSS_SOUND.size())
	for key in keys:
		f.skill(key)
		assert(f.skills.has(key),key)
		assert(f.skills[key].get_length()>.05,key)
		assert(f.skills.size()<=f.SKILL_LIMIT)
		assert(g.recent_sound.size()<=f.SKILL_LIMIT)
	g.run.state.sound=false
	var before=f.skills.keys()
	f.skill("spell_heal")
	assert(before==f.skills.keys())
	g.run.state.sound=true
	seed(216)
	var heard={}
	for i in 60:
		g.reset()
		g.land.clear()
		g.units.clear()
		var a=g.make_unit("gandalf",Vector2i(7,5))
		var b=g.make_unit("nazgul_sword",Vector2i(10,5))
		a.evil=false
		b.evil=true
		g.prepare()
		a.m=0
		b.will=4
		g.magic.cast(a,"bind",b.cell,1)
		heard[f.skills.keys().back()]=true
		if heard.size()==3: break
	for key in ["spell_fail","spell_resist","spell_bind"]: assert(heard.has(key),key)
	print("PASS ",keys.size()," cues, bounded cache, mute, live spell outcomes ",heard)
	for voice in g.voices: voice.stop()
	g.free()
	await create_timer(.6).timeout
	quit()
