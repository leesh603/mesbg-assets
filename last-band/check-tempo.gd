extends SceneTree
const L = preload("res://limbs.gd")

func _initialize():
	call_deferred("check")

func check():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.run.file = "user://qa-tempo.json"
	g.run.fresh()
	g.run.refresh()
	g.run.state.sound = true
	g.run.screen = ""
	g.reset()
	g.speed = 3
	g.clock = 2.0
	var f = g.foley
	var a = g.make_unit("aragorn",Vector2i(3,6))
	var b = g.make_unit("orc_swordshield",Vector2i(5,6))
	assert(f.fast())
	f.swing(a)
	assert(not f.last.has("sweep"))
	f.blow(a,b,{missed=false,ranged=false,damage=0,block=true},true,false)
	assert(f.last.has("wood") and f.last.has("aircut"))
	f.blow(a,b,{missed=false,ranged=false,damage=1},false,false)
	assert(f.last.aircut==0) # a single hit cannot double the weapon layer
	var voice = g.voices.back()
	assert(voice.get_meta("rank")==3)
	g.clock += .32
	f.update(.32)
	assert(voice.playing)
	f.play("west")
	var horn = g.voices.back()
	for i in 3:
		for kind in ["iron","wood","pierce","edge"]:
			g.sound(f.TAKES[kind][i],-6,1,3)
	assert(horn.playing and horn.stream==f.TAKES.west[0])
	f.blow(a,b,{missed=true,ranged=false},false,false)
	assert(f.last.has("sweep"))
	assert(g.GIANT.stride_count(g,a.art,3,.57,3)==1)
	assert(g.GIANT.stride_count(g,a.art,3,.57,1)==3)
	assert(L.looks([0,66,33],-1,66)==[1,1])
	assert(L.looks([0,-33,0,-33],1,66)==[1,1,1])
	var turn = {shown=1}
	assert(L.pivot(turn,0,-1,3,false,false,false)[3]<0)
	assert(L.pivot(turn,.01,1,3,false,false,false)==L.REST)
	assert(L.pivot(turn,.1,-1,3,false,false,true)==L.REST)
	assert(turn.shown==-1)
	for i in 90:
		g.clock += 1.0/30
		var form = L.stance(g,a.art,1,1,false,false)
		assert(absf(form[1]-1)<.025 and form[3]==1)
	var v = g.online
	v.open()
	assert(not f.fast())
	v.state = v.rules.start(v.SAMPLE[0],v.SAMPLE[1])
	v.phase = "battle"
	v.speed = 3
	assert(f.fast())
	for pair in [["axe","axe"],["mace","maul"],["spear","lance"],["eagle","claw"]]:
		var attacker = a.duplicate()
		attacker.kit = pair[0]
		attacker.weapon = "talons" if pair[0]=="eagle" else pair[0]
		g.clock += .25
		f.blow(attacker,b,{missed=false,ranged=false,damage=1},true,false)
		assert(f.last.has(pair[1]))
	v.state.units = [v.state.units.front(),v.state.units.back()]
	v.state.units[0].cell = 39
	v.state.units[1].cell = 38
	v.fx.remember(v)
	v.state.event = {kind="move",actor=0,from=41,to=39,path=[41,40,39]}
	var before = var_to_str(v.state)
	v.age = 0
	v.fx.begin(v,true)
	v.age = 2.0
	v.fx.advance(v)
	assert(v.fx.looks[0].direction==-1 and v.fx.looks[1].direction==1)
	assert(before==var_to_str(v.state))
	v.speed = 1
	assert(not f.fast())
	v.leave()
	g.free()
	print("PASS tempo: cue priority, natural releases, stride, pivot, duel facing and state isolation")
	quit()
