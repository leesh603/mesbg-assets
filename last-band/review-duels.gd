extends SceneTree
# Capture real movement, dice, blocks, strikes and recovery at a fixed rate.
# From game/: godot --write-movie /path/duels.avi --fixed-fps 24 --resolution 448x288 -s ../review-duels.gd -- /path/trace.jsonl
# For a held ready pose and initial turn, use --fixed-fps 30 and put
# --tempo=1 or --tempo=3 after the trace filename, before the fighter IDs.
# Use --javelins instead of the ID list for the four Rohan throwing sets, or --javelin-contact for melee.
var fps = 24
var g
var tick = 0
var trace
var frames = []
var snd = []
var distant = false

class Battle extends "res://battle.gd":
	var cues = []
	func sound(stream,loud=0.0,pitch=1.0,priority=1):
		super.sound(stream,loud,pitch,priority)
		if run.state.sound and voices.back().stream==stream:
			cues.append([stream.resource_path.get_file(),snappedf(voices.back().volume_db,.1)])

func _initialize():
	call_deferred("review")

func shot():
	g._process(1.0/fps)
	# Keep the whole path in view and suppress only the surrounding menu.
	var scale = minf(1.0,222.0/(g.height(g.units[0])+95 if g.GIANT.flies(g,g.units[0].art) else g.height(g.units[0])+15))
	if distant:scale = minf(scale,.86)
	var offset = Vector2(224 if distant else 209,225)-g.pos(Vector2i(9 if distant else 8,6))*scale
	g.transform = Transform2D(0.0,Vector2.ONE*scale,0,offset)*g.jolt()
	await RenderingServer.frame_post_draw
	var u = g.units[0]
	var s = u.seen
	var screen = g.transform * s.at
	var v = g.units[1]
	var other = g.transform * v.seen.at
	frames.append([tick,g.phase,s.frame,roundi(screen.x),roundi(screen.y),s.face,snappedf(g.elapsed,.001),
		v.seen.frame,roundi(other.x),roundi(other.y),u.hp,v.hp])
	if g.cues:
		snd.append([tick,g.cues])
		g.cues=[]
	tick+=1

func review():
	var args=OS.get_cmdline_user_args()
	var tempo = args.size()>1 and args[1] in ["--tempo=1","--tempo=2","--tempo=3"]
	var rate = 1
	if tempo:
		fps = 30
		rate = int(args[1].get_slice("=",1))
		args.remove_at(1)
	trace=FileAccess.open(args[0],FileAccess.WRITE)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	g=Battle.new()
	root.add_child(g)
	g.set_process(false)
	g.hud.hide()
	g.run.state.music=0
	g.run.state.sound=true
	g.ambience.unlocked=true
	g.reset()
	g.speed=rate
	g.clock=2.0
	var ids=g.SHOWCASE.duplicate()
	if args.size()>1: ids=Array(args).slice(1)
	var throws = ids==["--throws"]
	var close = ids==["--javelin-contact"]
	var javelins = ids==["--javelins"] or close
	if javelins:ids=g.JAVELIN.MEN.duplicate()
	if throws:
		ids = []
		for id in g.SHOWCASE:
			if g.make_unit(id,Vector2i.ZERO).toss:ids.append(id)
			g.units.clear()
	for id in ids:
		var art=g.SHOWCASE.find(id)
		if art<0:push_error("Unknown fighter "+id);quit(1);return
		seed(851+art)
		g.units.clear()
		g.tremor={}
		g.shake=0
		g.punch=0
		g.arts.arrow=[]
		var u=g.make_unit(id,Vector2i(9 if throws else 6,6))
		if javelins:g.JAVELIN.arm(u,id)
		distant = not close and (u.bow and not u.toss or throws)
		var v=g.make_unit("warrior_minas_tirith" if u.evil else "orc_swordshield",Vector2i(12 if distant else 10,6))
		g.make_unit("warrior_minas_tirith",Vector2i(1,1))
		g.make_unit("orc_swordshield",Vector2i(16,10))
		g.prepare()
		# These are independent encounters. Never suppress a call because
		# the previous clip used the same mount or weapon.
		g.foley.next_call.clear()
		g.recent_sound.clear()
		g.auto=true
		g.face_foes()
		frames=[]
		snd=[]
		if tempo:u.facing=-1
		for i in (41 if tempo else 4):
			if tempo:g.elapsed=-1
			await shot()
		if tempo:g.elapsed=0
		g.target=v
		var steps=[Vector2i(7,6),Vector2i(8,6),Vector2i(9,6)]
		if throws:
			g.strike()
		else:
			if not g.spent.has(steps.back()) or g.reach_at(steps.back())<g.RULES.distance(steps.back(),v.cell):
				push_error("no legal path "+id)
				quit(1)
				return
			g.move_to(steps)
		var hit=false
		for i in (145 if tempo else 105):
			await shot()
			if g.phase=="hit":
				if g.current!=u or g.result.ranged!=distant:
					push_error("incorrect strike "+id)
					quit(1)
					return
				hit=true
			if hit and g.phase!="hit":break
		if not hit or g.phase=="hit":push_error("unresolved "+id+" "+g.phase);quit(1);return
		for i in (13 if tempo else 4):
			if tempo:g.elapsed=-1
			await shot()
		trace.store_line(JSON.stringify({"id":id,"frames":frames,"sounds":snd,"ranged":g.result.ranged,"counter":g.result.counter,"damage":g.result.damage}))
		trace.flush()
		if art%25==0:print("duel ",art," ",id," ",tick)
	print("Finished ",ids.size()," duels at ",tick)
	trace.close()
	g.free()
	quit()
