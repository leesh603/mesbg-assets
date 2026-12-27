extends RefCounted
# The voices of a fight. Every blow has a few takes, never the same one twice running, and what falls is heard when it lands.
const TAKES = {
	"flesh":[preload("res://fx/flesh_1.wav"),preload("res://fx/flesh_2.wav"),preload("res://fx/flesh_3.wav")],
	"plate":[preload("res://fx/plate_1.wav"),preload("res://fx/plate_2.wav"),preload("res://fx/plate_3.wav")],
	"board":[preload("res://fx/board_1.wav"),preload("res://fx/board_2.wav"),preload("res://fx/board_3.wav")],
	"parry":[preload("res://fx/parry_1.wav"),preload("res://fx/parry_2.wav"),preload("res://fx/parry_3.wav")],
	"crush":[preload("res://fx/crush_1.wav"),preload("res://fx/crush_2.wav"),preload("res://fx/crush_3.wav")],
	"shaft":[preload("res://fx/shaft_1.wav"),preload("res://fx/shaft_2.wav")],
	"drop":[preload("res://fx/drop_1.wav"),preload("res://fx/drop_2.wav")],
	"dropmail":[preload("res://fx/dropmail_1.wav"),preload("res://fx/dropmail_2.wav")],
	"dropgiant":[preload("res://fx/dropgiant.wav")],"whip":[preload("res://fx/whip.wav")],"heave":[preload("res://fx/heave.wav")],"draw":[preload("res://fx/draw.wav")],
	"west":[preload("res://fx/horn_west.wav")],"elven":[preload("res://fx/horn_elf.wav")],"deep":[preload("res://fx/horn_deep.wav")],"black":[preload("res://fx/horn_black.wav")],"south":[preload("res://fx/horn_sun.wav")],
	"drums":[preload("res://fx/drums.wav")],"screech":[preload("res://fx/screech.wav")],"eagle":[preload("res://fx/eagle.wav")],"howl":[preload("res://fx/howl.wav")],"rockfall":[preload("res://fx/rockfall.wav")],"seal":[preload("res://fx/seal.wav")]
}
const HORNS = {"men":["west",1.0],"stone":["west",.89],"elf":["elven",1.0],"dwarf":["deep",1.0],"shire":["west",1.33],"iron":["black",1.0],"sun":["south",1.0]}
const BEDS = {"wind":preload("res://fx/wind.ogg"),"cave":preload("res://fx/cave.ogg"),"leaves":preload("res://fx/leaves.ogg"),"fray":preload("res://fx/fray.ogg")}
const HALLS = ["erebor_hall","moria","khazad_dum","goblin_town"]
const WOODS = ["mirkwood","lothlorien","fangorn","amon_hen","shire","rivendell"]
var g
var last = {}
var waiting = [] # [seconds left, voice, loudness, pitch]
var beds = {}

func play(kind,loud=0.0,pitch=1.0):
	var takes = TAKES[kind]
	var i = (int(last.get(kind,-1))+1+Time.get_ticks_msec()%maxi(1,takes.size()-1))%takes.size()
	last[kind] = i
	g.sound(takes[i],loud,pitch)

func later(wait,kind,loud=0.0,pitch=1.0): waiting.append([wait,kind,loud,pitch])

func horn(u,loud=-9.0):
	var h = HORNS[g.hud.people(u)]
	play(h[0],loud,h[1])

# What a blow sounds like: what struck, what it met and who falls.
func blow(striker,victim,res,big,dead):
	if res.missed:
		return
	var weight = clampf((victim.mm-25)/60.0,0,1)
	if not res.damage:
		play("board" if victim.guard or "shield" in victim.weapon else "parry",0.0 if victim.guard else -3.0,1.0-.12*weight)
		if big and not res.ranged:
			play("crush",-9,1.1)
		return
	if res.ranged:
		play("shaft",0,1.0-.15*weight)
	else:
		play("plate" if victim.d>=6 else "flesh",-1,1.0-.2*weight)
		if big or striker.mm>=50:
			play("crush",-2 if striker.mm>=50 else -5,1.0-.14*clampf((striker.mm-40)/60.0,0,1))
	if dead:
		later(.32 if victim.mm>=50 else .24,"dropgiant" if victim.mm>=50 or "mounted" in victim.traits else ("dropmail" if victim.d>=5 else "drop"),-3,.96+.02*(victim.serial%5))

# ---- what lies under the battle: wind, a hall, leaves, or a great fight all around
func bed():
	if g.run.screen not in ["","deploy","pause","log"] or g.showcase_index>=0 or g.outcome or not g.run.state.get("sound",true) or not g.units:
		return ""
	if g.run.screen=="" and (g.run.siege.on or g.units.filter(func(u):return u.hp>0).size()>=18):
		return "fray"
	if g.land.sky in ["rain","gale"]:
		return ""
	return "cave" if g.land.arena_id in HALLS else ("leaves" if g.land.arena_id in WOODS else "wind")

func update(delta):
	for w in waiting:
		w[0] -= delta
		if w[0]<=0:
			play(w[1],w[2],w[3])
	waiting = waiting.filter(func(w):return w[0]>0)
	if not g.ambience.unlocked:
		return
	var now = bed()
	if now and not beds.has(now):
		var v = AudioStreamPlayer.new()
		BEDS[now].loop = true
		v.stream = BEDS[now]
		v.volume_db = -60.0
		v.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		g.add_child(v)
		beds[now] = v
	for name in beds:
		var v = beds[name]
		if name==now and not v.playing:
			v.play()
		v.volume_db = move_toward(v.volume_db,(-13.0 if g.run.state.get("quiet",false) else -6.0) if name==now else -60.0,delta*(40 if name==now else 50))
		if name!=now and v.playing and v.volume_db<=-59:
			v.stop()
