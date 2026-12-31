extends SceneTree
# Keep presentation isolated from battle RNG, campaign saves and versus rules.
func _initialize():call_deferred("go")

func go():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var r = g.run
	r.file = "user://qa-polish.json"
	r.state = {}
	r.fresh()
	r.refresh()
	var cues = g.CUES
	assert(cues.BEATS.size()==26)
	for id in cues.BEATS:
		var art = g.SHOWCASE.find(id)
		assert(art>=0 and cues.lead(id)>0 and cues.lead(id)<g.CONTACT)
		var contact = g.attack_frame(art,g.CONTACT,false)
		assert(contact in [1,7] if g.STRIKES.close_weapon(g.roster[id]) else contact==2,id)
		assert(g.attack_frame(art,.82,false)==0,id)
		for charging in [false,true]:
			var advance = 0.0
			for i in 83:
				var t = i*.01
				var offset = cues.travel(id,t,charging)
				if charging and t<=g.CONTACT:assert(offset>=advance,id)
				assert(absf(offset)<.20)
				advance = offset
			assert(is_zero_approx(advance))
	assert(cues.recoil(0,25,true,1)==0)
	assert(cues.recoil(.08,25,true,1)>cues.recoil(.08,80,true,1))
	for loss in 5:
		for big in [false,true]:
			var freeze = g.STRIKES.stop({damage=loss,missed=false},{hp=1-loss},big,80 if big else 25)
			assert(freeze>=.04 and freeze<=.08)
	assert(g.STRIKES.stop({missed=true},{},true)==0)
	assert(g.magic.LIST.size()==17)
	for id in g.magic.LIST:assert(id in g.FX.SIGNS)
	var m = g.hud.menu
	m.s = r.state
	m.h = g.hud
	m.g = g
	m.r = r
	assert(g.mix_gain("mix_battle")==0)
	m.handle("mix","mix_battle")
	g.recent_sound.clear()
	g.sound(preload("res://tap.wav"))
	g.sound(preload("res://arrow_release.wav"))
	assert(g.recent_sound.size()==1 and g.recent_sound.has(preload("res://tap.wav")))
	m.handle("mix","mix_world")
	r.screen = "online"
	g.online.phase = "battle"
	assert(g.foley.bed()=="")
	m.handle("mix","mix_world")
	g.online.rules.arena = 1
	assert(g.foley.bed()=="leaves" and g.mix_gain("mix_world")==-9)
	r.screen = "settings"
	m.handle("sound",null)
	assert(g.foley.bed()=="" and not g.mix_level("mix_ui"))
	m.handle("sound",null)
	m.handle("flash",null)
	g.glow.flash(Color.RED,.2)
	assert(g.glow.blink==0)
	m.handle("auto_start",1)
	r.active = true
	r.job = {}
	assert(r.starts_auto())
	r.job = {elite=true}
	assert(not r.starts_auto())
	r.job = {boss="war_troll"}
	assert(not r.starts_auto())
	m.handle("auto_start",2)
	assert(r.starts_auto())
	r.active = false
	assert(not r.starts_auto())
	r.fresh()
	assert(r.state.auto_start==2 and not r.state.flash and r.state.mix_world==1 and r.state.mix_battle==0)
	for voice in g.voices:voice.stop()
	g.free()
	await create_timer(.45).timeout
	print("PASS 26 attack rhythms, recoil, contact, 17 spell profiles, auto deployment, sound and flash settings")
	quit()
