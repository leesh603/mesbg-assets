extends RefCounted

const TRACKS = [preload("res://horizon.ogg"),preload("res://march.ogg"),preload("res://shower.ogg")]
const SPLASH = preload("res://breach.wav")
const TREAD = preload("res://tread.wav")
const WING = preload("res://wingbeat.wav")
const FLAME = preload("res://kindle.wav")
const GAIN = [-12.0,-13.0,-17.0]
var tracks = []
var last_step = -1
var unlocked = false

func setup(g):
	for track in TRACKS:
		track.loop = true
		var player = AudioStreamPlayer.new()
		player.stream = track
		player.volume_db = -60.0
		player.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE if OS.has_feature("web") else AudioServer.PLAYBACK_TYPE_STREAM
		g.add_child(player)
		tracks.append(player)

func local_score(g):
	return not OS.has_feature("web")

func update(g,delta):
	if not unlocked or not tracks:
		return
	gallery(g)
	var field = g.run.screen in ["","deploy","pause","log"] and g.showcase_index<0
	var preview = g.run.screen=="settings" and g.foley.demo>=0
	var rain = preview or (field and not g.outcome and g.land.sky in ["rain","gale"])
	var music = int(g.run.state.get("music",2)) if local_score(g) else 0
	var live = not g.outcome and g.run.screen==""
	var cue = [not field and music>0,field and music>0,rain and g.mix_level("mix_world")>0]
	for i in tracks.size():
		var v = tracks[i]
		if cue[i] and not v.playing:
			v.play()
		var db = GAIN[i] - (7 if i<2 and music==1 else 0) - (6 if field and not live else 0)
		if i==2:
			db += g.mix_gain("mix_world")
			if g.foley.duck>0:db -= 4
			if not preview and g.land.sky=="gale":db += 2
		if not cue[i]:
			db = -60.0
		v.volume_db = move_toward(v.volume_db,db,delta*(39 if cue[i] else 66))
		if not cue[i] and v.playing and v.volume_db<=-59:
			v.stop()
	if field and live and g.phase=="walk":
		var u = g.current
		var cells = g.path.size()-1.0
		var distance = g.LIMBS.stride(minf(g.elapsed/g.pace(),cells),cells)
		var step = g.GIANT.route_beat(g,u.art,distance,cells,g.walk_cycles)
		if step!=last_step:
			last_step = step
			if g.GIANT.flies(g,u.art):
				if not step or (g.speed==1 and step%4==0):
					g.sound(WING,-8 if u.mm>=60 else -13)
			elif u.id==g.GIANT.WATCHER:
				if not step:
					g.sound(SPLASH,-14)
			elif step<g.walk_cycles:
				g.foley.footstep(u.art,u.charge,step==0)
	else:
		last_step = -1

# Compare animation beats against the previous draw time, not a frame
# number. Seeking, pausing, or closing the gallery never replays old cues.
var preview_art=-1
var preview_start=-1.0
var previous=0.0

func gallery(g):
	var art=g.showcase_index
	if art<0 or g.directory or g.pose_idx>=0 or not g.run.state.sound:
		preview_art=-1
		return
	var cycle=1.72 if g.special_only else 5.65
	var t=fmod(g.clock-g.showcase_start,cycle)
	if preview_art!=art or preview_start!=g.showcase_start or t<previous:
		previous=0.0
		preview_art=art
		preview_start=g.showcase_start
	var id=g.SHOWCASE[art]
	var unit=g.roster[id]
	var water=id==g.GIANT.WATCHER
	var fire=id in ["witchking_foot_mace","witchking_foot","balrog","gothmog_balrog"] or g.STRIKES.breath(unit)
	var magic=unit.weapon=="staff" or id in ["galadriel","arwen"]
	var winged=g.GIANT.flies(g,art)
	if not g.special_only:
		if previous<.66 and t>=.66:
			if winged:
				g.sound(WING,-11)
			elif water:
				g.sound(SPLASH,-16)
		if not winged and not water and previous<1.75:
			var beats = g.GIANT.preview_strides(g,art)
			for i in beats:
				var tick=.64+1.11*(i+.04)/beats
				if previous<tick and t>=tick:
					g.foley.footstep(art,false,i==0)
		if previous<1.93 and t>=1.93:
			if fire:
				g.sound(FLAME,-8)
			elif magic:
				g.sound(preload("res://cast.wav"),-9)
			elif unit.shootRange>0:
				g.foley.release(unit)
			elif not water:
				g.foley.play("sweep",-10)
		if previous<2.14 and t>=2.14:
			if water:
				g.sound(SPLASH,-6)
			elif not magic and not g.STRIKES.breath(unit):
				if unit.shootRange>0:
					g.foley.play("pierce",-6)
				else:
					var actor = unit.duplicate()
					actor.merge({id=id,kit=g.companies.kit(art),evil=unit.side=="evil"},true)
					g.foley.play("iron" if not g.heavy(art) else "wound",-6,1.0,g.foley.weapon_tail(actor))
		if previous<3.25 and t>=3.25:
			g.foley.play("soil",-15,.89)
	var moment=(.37 if water else .20)+(0.0 if g.special_only else 4.52)
	if previous<moment and t>=moment:
		if water:
			g.sound(SPLASH,-7)
		elif fire:
			g.sound(FLAME,-10)
		elif winged:
			g.sound(WING,-9)
		elif magic or id.begins_with("glorfindel"):
			g.sound(preload("res://cast.wav"),-11)
		elif id.begins_with("boromir") or unit.weapon in ["drum","banner"]:
			g.sound(preload("res://war_horn.wav"),-12)
		elif g.heavy(art):
			g.sound(TREAD,-9)
		else:
			g.sound(preload("res://sword_swing_02.wav"),-13)
	previous=t
