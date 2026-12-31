extends SceneTree
# Run in a rendered window (-s ../check-impact.gd). Sampling after drawing
# catches desynchronisation between simulated time and the displayed poses.
class Battle extends "res://battle.gd":
	var impacts = []
	var cues = []
	func sound(stream,loud=0.0,pitch=1.0,priority=1):
		cues.append(stream.resource_path.get_file())
		if stream.resource_path.get_file().begins_with("land_") or stream==ambience.SPLASH:
			impacts.append([clock,stream.resource_path.get_file(),pitch])
		super.sound(stream,loud,pitch,priority)

var g
func _initialize():
	call_deferred("check")

func setup(id):
	g.units.clear()
	g.tremor = {}
	g.foley.next_call.clear()
	g.impacts.clear()
	g.make_unit("aragorn",Vector2i(8,6))
	var v = g.make_unit(id,Vector2i(9,6))
	v.evil = true
	g.make_unit("orc_swordshield",Vector2i(15,9))
	g.make_unit("boromir",Vector2i(1,2))
	g.prepare()
	g.auto = true
	g.target = v
	g.face_foes()
	return v

func step(delta):
	g._process(delta)
	await RenderingServer.frame_post_draw

func timed_fall(id,speed,fps):
	var v = setup(id)
	g.speed = speed
	g.strike()
	# Keep the real contact path but force a lethal roll for each body type.
	assert(g.phase=="strike",id)
	g.result.counter = false
	g.result.damage = v.hp
	g.result.missed = false
	g.result.block = false
	g.result.charge = false
	g.contact()
	assert(g.freeze>0)
	var first = -1.0
	for i in ceili(.84*fps):
		await step(1.0/fps)
		if v.seen.frame==9 and first<0:first = g.clock
		if first<0:
			assert(g.impacts.is_empty(),id+" premature cue")
		if first>=0 and g.clock-first>.09:break
	assert(first>0 and g.impacts.size()==1,id+" missing or duplicate cue")
	assert(g.impacts[0][0]==first,id+" late cue")
	assert((g.impacts[0][1]=="breach.wav")==(id==g.GIANT.WATCHER))

func crowd():
	g.units.clear()
	g.foley.next_call.clear()
	g.impacts.clear()
	var giant = g.make_unit("cave_troll",Vector2i(8,6))
	for c in g.RULES.neighbours(giant.cell):
		g.make_unit("warrior_minas_tirith",c)
	g.make_unit("mumakil",Vector2i(7,9))
	g.make_unit("gondor_archer",Vector2i(3,6))
	g.make_unit("orc_swordshield",Vector2i(13,6))
	g.prepare()
	g.auto = true
	giant.skill = "barge"
	assert(giant.skill in giant.powers)
	g.cues.clear()
	g.arts.use(giant,giant.cell)
	assert(g.cues.has("art_barge.wav"))
	assert(not g.cues.has("monster_hit.wav") and not g.cues.has("push.wav"))
	var down = g.units.filter(func(u):return u.down)
	assert(down.size()>=2)
	for i in 14:
		await step(1.0/30)
		if i==10 and OS.has_environment("CROWD_CAPTURE"):
			root.get_texture().get_image().save_png(OS.get_environment("CROWD_CAPTURE"))
	assert(g.impacts.size()==1)
	for u in down:
		assert(u.seen.frame==9 and not u.landing_cue)
	var victim = setup("orc_swordshield")
	var archer = g.make_unit("gondor_archer",Vector2i(5,6))
	g.arts.loose(archer,victim)
	archer.shot_miss = false
	g.arts.arrow[2] = victim.hp
	for i in 23:
		await step(1.0/30)
		if victim.seen.frame!=9:assert(g.impacts.is_empty())
		else:assert(g.impacts.size()==1)
	assert(victim.hp==0 and g.impacts.size()==1)

func check():
	seed(8301)
	g = Battle.new()
	root.add_child(g)
	g.set_process(false)
	g.hud.hide()
	g.run.state.music = 0
	g.run.state.sound = true
	g.reset()
	g.clock = 2.0
	var trials = 0
	for id in ["orc_swordshield","dol_amroth_knight","cave_troll","witchking_fellbeast",g.GIANT.WATCHER]:
		for speed in [1,2,3]:
			for fps in [24,60]:
				await timed_fall(id,speed,fps)
				trials += 1
	g.speed = 1
	var victim = setup("orc_swordshield")
	g.hurt(victim,g.current,victim.hp)
	g.run.state.sound = false
	for i in 10:await step(.04)
	g.run.state.sound = true
	await step(.04)
	assert(g.impacts.is_empty() and not victim.landing_cue)
	victim = setup("orc_swordshield")
	var neighbour = g.make_unit("orc_swordshield",Vector2i(8,5))
	for u in [victim,neighbour]:g.hurt(u,g.current,u.hp)
	for i in 10:await step(.04)
	assert(g.impacts.size()==1 and not victim.landing_cue and not neighbour.landing_cue)
	victim = setup("orc_swordshield")
	var large = g.make_unit("mumakil",Vector2i(8,7))
	await step(.02)
	var foot = victim.seen.at
	var near = g.foreground_alpha(large,foot+Vector2(0,38))
	assert(near>=.17 and near<.40)
	assert(g.foreground_alpha(large,foot+Vector2(0,-40))==1.0)
	assert(g.foreground_alpha(large,foot+Vector2(400,40))==1.0)
	await crowd()
	print("PASS ",trials," rendered falls at 1x/2x/3x, 24/60 Hz, mute, simultaneous falls, foreground cover, sentry and 10-unit barge")
	for voice in g.voices:voice.stop()
	g.free()
	await create_timer(.45).timeout
	quit()
