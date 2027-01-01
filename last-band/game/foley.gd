extends RefCounted
const Strike = preload("res://strikes.gd")
# The voices of a fight. Every blow has a few takes, never the same one twice running, and what falls is heard when it lands.
const TAKES = {
	"kill":[preload("res://war_audio/kill_1.wav"),preload("res://war_audio/kill_2.wav"),preload("res://war_audio/kill_3.wav")],"smite":[preload("res://war_audio/smite_1.wav"),preload("res://war_audio/smite_2.wav"),preload("res://war_audio/smite_3.wav")],
	"round":[preload("res://war_audio/round.wav")],
	"beat":[preload("res://war_audio/beat.wav")],
	"volley":[preload("res://war_audio/volley.wav")],
	"flood":[preload("res://war_audio/flood.wav")],
	"quake":[preload("res://war_audio/quake.wav")],
	"collapse":[preload("res://war_audio/collapse.wav")],
	"radiance":[preload("res://war_audio/radiance.wav")],
	"dread":[preload("res://war_audio/dread.wav")],
	"gallop":[preload("res://war_audio/gallop.wav")],
	"wall":[preload("res://war_audio/wall.wav")],
	"host":[preload("res://war_audio/host.wav")],
	"ghosts":[preload("res://war_audio/ghosts.wav")],
	"bind":[preload("res://war_audio/bind.wav")],
	"surge":[preload("res://war_audio/surge.wav")],
	"dive":[preload("res://war_audio/dive.wav")],
	"longshot":[preload("res://war_audio/longshot.wav")],
	"blaze":[preload("res://war_audio/blaze.wav")],
	"unseat":[preload("res://war_audio/unseat.wav")],
	"promote":[preload("res://war_audio/promote.wav")],
	"far_thunder":[preload("res://war_audio/far_thunder.wav")],
	"far_clash":[preload("res://war_audio/far_clash.wav")],
	"far_drums":[preload("res://war_audio/far_drums.wav")],
	"far_horn":[preload("res://war_audio/far_horn.wav")],
	"drip":[preload("res://war_audio/drip.wav")],
	"creak":[preload("res://war_audio/creak.wav")],
	"gust":[preload("res://war_audio/gust.wav")],
	"stones":[preload("res://war_audio/stones.wav")],
	"soil":[preload("res://fx/soil_1.wav"),preload("res://fx/soil_2.wav"),preload("res://fx/soil_3.wav")],
	"canter":[preload("res://fx/canter_1.wav"),preload("res://fx/canter_2.wav"),preload("res://fx/canter_3.wav")],
	"stomp":[preload("res://war_audio/stomp_1.wav"),preload("res://war_audio/stomp_2.wav"),preload("res://war_audio/stomp_3.wav")],
	"land":[preload("res://war_audio/land_1.wav"),preload("res://war_audio/land_2.wav"),preload("res://war_audio/land_3.wav")],
	"sweep":[preload("res://war_audio/sweep_1.wav"),preload("res://war_audio/sweep_2.wav"),preload("res://war_audio/sweep_3.wav")],
	"flex":[preload("res://fx/flex_1.wav"),preload("res://fx/flex_2.wav"),preload("res://fx/flex_3.wav")],
	"loose":[preload("res://war_audio/loose_1.wav"),preload("res://war_audio/loose_2.wav"),preload("res://war_audio/loose_3.wav")],
	"edge":[preload("res://war_audio/edge_1.wav"),preload("res://war_audio/edge_2.wav"),preload("res://war_audio/edge_3.wav")],
	"iron":[preload("res://war_audio/iron_1.wav"),preload("res://war_audio/iron_2.wav"),preload("res://war_audio/iron_3.wav")],
	"wood":[preload("res://war_audio/wood_1.wav"),preload("res://war_audio/wood_2.wav"),preload("res://war_audio/wood_3.wav")],
	"pierce":[preload("res://war_audio/pierce_1.wav"),preload("res://war_audio/pierce_2.wav"),preload("res://war_audio/pierce_3.wav")],
	"wound":[preload("res://war_audio/wound_1.wav"),preload("res://war_audio/wound_2.wav"),preload("res://war_audio/wound_3.wav")],
	"aircut":[preload("res://war_audio/aircut_1.wav"),preload("res://war_audio/aircut_2.wav"),preload("res://war_audio/aircut_3.wav")],
	"axe":[preload("res://war_audio/axe_1.wav"),preload("res://war_audio/axe_2.wav"),preload("res://war_audio/axe_3.wav")],
	"beast":[preload("res://field_audio/beast.wav")],
	"bow":[preload("res://field_audio/bow.wav")],
	"claw":[preload("res://war_audio/claw_1.wav"),preload("res://war_audio/claw_2.wav"),preload("res://war_audio/claw_3.wav")],
	"drawstring":[preload("res://field_audio/drawstring_1.wav"),preload("res://field_audio/drawstring_2.wav"),preload("res://field_audio/drawstring_3.wav")],
	"flame":[preload("res://field_audio/flame.wav")],
	"flyby":[preload("res://war_audio/flyby_1.wav"),preload("res://war_audio/flyby_2.wav"),preload("res://war_audio/flyby_3.wav")],
	"giant":[preload("res://field_audio/giant.wav")],
	"horse":[preload("res://field_audio/horse.wav")],
	"lance":[preload("res://war_audio/lance_1.wav"),preload("res://war_audio/lance_2.wav"),preload("res://war_audio/lance_3.wav")],
	"maul":[preload("res://war_audio/maul_1.wav"),preload("res://war_audio/maul_2.wav"),preload("res://war_audio/maul_3.wav")],
	"rattle":[preload("res://field_audio/rattle_1.wav"),preload("res://field_audio/rattle_2.wav"),preload("res://field_audio/rattle_3.wav")],
	"riders":[preload("res://field_audio/riders.wav")],
	"shieldwall":[preload("res://field_audio/shieldwall.wav")],
	"sorcery":[preload("res://field_audio/sorcery.wav")],

	"flesh":[preload("res://fx/flesh_1.wav"),preload("res://fx/flesh_2.wav"),preload("res://fx/flesh_3.wav")],
	"plate":[preload("res://field_audio/mail_1.wav"),preload("res://field_audio/mail_2.wav"),preload("res://field_audio/mail_3.wav"),preload("res://fx/plate_1.wav"),preload("res://fx/plate_2.wav"),preload("res://fx/plate_3.wav")],
	"board":[preload("res://field_audio/shield_1.wav"),preload("res://field_audio/shield_2.wav"),preload("res://field_audio/shield_3.wav"),preload("res://fx/board_1.wav"),preload("res://fx/board_2.wav"),preload("res://fx/board_3.wav")],
	"parry":[preload("res://field_audio/clash_1.wav"),preload("res://field_audio/clash_2.wav"),preload("res://field_audio/clash_3.wav"),preload("res://fx/parry_1.wav"),preload("res://fx/parry_2.wav"),preload("res://fx/parry_3.wav")],
	"crush":[preload("res://war_audio/crush_1.wav"),preload("res://war_audio/crush_2.wav"),preload("res://war_audio/crush_3.wav")],
	"shaft":[preload("res://field_audio/splinter_1.wav"),preload("res://field_audio/splinter_2.wav"),preload("res://field_audio/splinter_3.wav"),preload("res://fx/shaft_1.wav"),preload("res://fx/shaft_2.wav")],
	"drop":[preload("res://fx/drop_1.wav"),preload("res://fx/drop_2.wav")],
	"dropmail":[preload("res://field_audio/fall.wav"),preload("res://fx/dropmail_1.wav"),preload("res://fx/dropmail_2.wav")],
	"dropgiant":[preload("res://fx/dropgiant.wav")],"whip":[preload("res://fx/whip.wav")],"heave":[preload("res://fx/heave.wav")],"draw":[preload("res://fx/draw.wav")],
	"west":[preload("res://fx/horn_west.wav")],"elven":[preload("res://fx/horn_elf.wav")],"deep":[preload("res://fx/horn_deep.wav")],"black":[preload("res://fx/horn_black.wav")],"south":[preload("res://fx/horn_sun.wav")],
	"drums":[preload("res://war_audio/drums.wav")],"screech":[preload("res://fx/screech.wav")],"eagle":[preload("res://fx/eagle.wav")],"howl":[preload("res://fx/howl.wav")],"rockfall":[preload("res://war_audio/rockfall.wav")],"seal":[preload("res://fx/seal.wav")]
}
const GREAT_HORNS = {"rohan":preload("res://fx/horn_rohan.wav"),"gondor":preload("res://fx/horn_gondor.wav")}
const HORNS = {"men":["west",1.0],"stone":["west",.89],"elf":["elven",1.0],"dwarf":["deep",1.0],"shire":["west",1.08],"iron":["black",1.0],"sun":["south",1.0]}
const BEDS = {"wind":preload("res://fx/wind.ogg"),"cave":preload("res://fx/cave.ogg"),"leaves":preload("res://fx/leaves.ogg"),"fray":preload("res://fx/fray.ogg")}
const PYRE = preload("res://watch_audio/pitchwood.wav")
const BANNER = preload("res://watch_audio/standard.wav")
const VAULT = preload("res://watch_audio/vault.wav")
const HALLS = ["erebor_hall","moria","khazad_dum","goblin_town"]
const WOODS = ["mirkwood","lothlorien","fangorn","amon_hen","shire","rivendell"]
var g
var last = {}
var waiting = [] # [seconds left, voice, loudness, pitch]
var beds = {}

# Only keep recent abilities decoded. They share the existing voice pool and mute controls.
const SKILL_LIMIT = 24
const BOSS_SOUND = {"낙뢰":"bolt","화염":"fire","파동":"wave","급습":"dive","독무":"mist","강타":"maul","돌진":"maul","강하":"dive","꼬리":"wave","채찍":"fire","그론드":"maul","거미줄":"mist","소집":"wave","비명":"dive","눈길":"mist","목소리":"mist","조롱":"mist","처형":"maul"}
var skills = {}

# These clips retain only the underlying action. Play their horn through
# the same bus and spacing rule as a muster, including in a duel.
const SIGNALS = ["spell_command","spell_fury","deed_challenge","deed_resolve",
	"hero_haleth","hero_aragorn","hero_boromir","hero_saruman"]
func skill(key,db=-3.0):
	if not g.run.state.get("sound",true):
		return
	var stream = skills.get(key)
	if stream:
		skills.erase(key)
	else:
		var path = "res://skill_audio/%s.wav"%key
		if not ResourceLoader.exists(path):
			return
		stream = load(path)
		if not stream:
			return
		if skills.size()>=SKILL_LIMIT:
			var oldest = skills.keys()[0]
			g.recent_sound.erase(skills[oldest])
			skills.erase(oldest)
	skills[key] = stream
	g.sound(stream,db,1.0,2)
	if key in SIGNALS:g.sound(preload("res://war_horn.wav"),db-7,.92 if key=="hero_boromir" else 1.0)

func boss_key(kind,warning):
	var key = BOSS_SOUND.get(kind,"maul")
	return ("boss_warn_" if warning else "boss_hit_")+key

const CONTACT = ["wood","iron","edge","pierce","wound","kill","smite"]
# Long ones that carry a moment of their own, and those that come from beyond the field.
const GREAT = ["volley","flood","quake","collapse","radiance","dread","gallop","wall","host","ghosts","bind","surge","dive","longshot","blaze","unseat","promote"]
const BEYOND = ["far_thunder","far_clash","far_drums","far_horn","drip","creak","gust","stones"]
const WEAPONS = ["aircut","axe","maul","lance","claw"]
const DETAIL = ["soil","canter","rattle","sweep","flex","flyby"]
const CALLS = ["west","elven","deep","black","south","drums","howl","giant","horse","beast","screech","eagle","rockfall"]
var duck = 0.0
var demo = -1.0
const AUDITION = [[.10,"west",-9],[1.35,"soil",-14],[1.65,"soil",-14],[2.01,"sweep",-9],[2.16,"wood",-5,"lance"],
	[2.94,"sweep",-9],[3.09,"iron",-4,"aircut"],[3.92,"flex",-12],[4.21,"loose",-6],[4.55,"pierce",-3]]

func sample(delta):
	if demo<0:return
	if g.run.screen!="settings" or not g.run.state.sound:
		demo = -1
		return
	for cue in AUDITION:
		if demo<cue[0] and demo+delta>=cue[0]:play(cue[1],cue[2],1.0,cue[3] if cue.size()>3 else "")
	demo += delta
	if demo>=5.4:demo = -1

func fast():
	if g.run.screen=="online":return g.online.phase=="battle" and g.online.speed>=3
	return g.run.screen=="" and g.showcase_index<0 and (g.speed>=3 or g.rushing)

func play(kind,loud=0.0,pitch=1.0,weapon=""):
	# Suppress crowded movement layers, never the primary strike or release.
	var rapid = fast()
	if rapid:
		if kind in ["rattle","flex","howl"]:return
		if kind=="loose":loud -= 3
		if kind=="land":loud -= 4
		if kind in CALLS:loud -= 3
	if kind in DETAIL:
		var group = "stride" if kind in ["soil","canter"] else kind
		if g.clock<next_call.get(group,-1.0):return
		next_call[group] = g.clock+(.155 if rapid else .087)
		if rapid:loud -= 4
		if duck>0:loud -= 3
	if kind in CALLS:loud -= 5.5
	if kind in CONTACT:
		if g.clock<next_call.get("contact",-1.0):return
		next_call.contact = g.clock+(.067 if rapid else .037)
	var takes = TAKES[kind]
	var i = (int(last.get(kind,-1))+1)%takes.size()
	last[kind] = i
	var priority = 3 if kind in CONTACT else (0 if kind in DETAIL else (2 if kind in WEAPONS or kind in ["loose","land"]+GREAT else 1))
	# The same cooldown admits both layers. Reserve the last voice for
	# the surface, so a glancing hit still reads as a shield or parry.
	if kind=="horse":priority=2
	if weapon:
		play(weapon,loud-(3 if rapid else 1),pitch)
	g.sound(takes[i],loud,pitch,priority)

func later(wait,kind,loud=0.0,pitch=1.0): waiting.append([wait,kind,loud,pitch])

# Keep long voices out of rapid multi-hit stacks. Use battle time, not combat RNG.
var next_call = {}
func call_once(kind,db,seconds):
	if not g.run.state.get("sound",true) or g.clock<next_call.get(kind,-1.0):
		return
	next_call[kind] = g.clock+seconds
	play(kind,db)

# Real-time gate shared by departure, charge contact and the gallery.
# The original Glorfindel and Rohan rider rows have no kit.
const HORSES = ["knight","rider","steed","lancer","horseBow","blackHorse","highKing","marshal","scoutHorse","whiteHorse","cart"]
func horse_call(kit,id):
	if id=="thranduil_mounted":return # The elk has the generic steed kit.
	if kit not in HORSES and id not in ["glorfindel_mounted","rohan_rider"]:return
	if not g.mix_level("mix_battle") or g.clock<next_call.get("horse",-1.0):return
	next_call.horse = g.clock+(5.0 if fast() else 3.8)
	play("horse",-5 if fast() else -6,.94 if kit in ["blackHorse","knight"] else 1.0)

func cavalry(u):
	if u.kit=="wargRider" or "warg" in u.id:
		call_once("howl",-15,7.0)
	else:
		horse_call(u.kit,u.id)

func muster():
	waiting.clear()
	next_call.clear()
	if not g.mix_level("mix_battle"):
		return
	# A horn of our own people, and drums under it when something great is at stake. No recorded crowd.
	var ours = g.units.filter(func(u):return not u.evil and u.hp>0)
	if g.run.siege.on or g.run.boss or g.run.trial>=0:
		play("drums",-7)
	if ours:
		var h = HORNS[g.hud.people(ours[0])]
		later(.35,h[0],-9,h[1])

# Blown over everything else: a smaller call still sounding gives way.
func great_horn(which):
	for v in g.voices:
		if v.playing and v.get_meta("channel","")=="mix_horn":
			v.stop()
	g.next_horn = 0.0
	g.sound(GREAT_HORNS[which],-7)

func horn(u,loud=-9.0):
	var h = HORNS[g.hud.people(u)]
	play(h[0],loud,h[1])

func footstep(art,charge=false,departing=false):
	var kit = g.companies.kit(art)
	if departing:horse_call(kit,g.SHOWCASE[art])
	if kit in ["wolf","wargRider","spider","bear","hare"] or g.SHOWCASE[art]=="warg_rider":
		play("soil",-17,.84)
	elif g.mounted(art):
		play("canter",-10 if charge else -12,.95)
	elif g.heavy(art):
		play("stomp",-13,.88)
	else:
		play("soil",-18 if g.HEIGHTS[art]>=70 else -21,1.04)

func wind_up(u):
	if not u.get("javelin",false) and not Strike.breath(u) and not u.get("toss",false) and u.weapon!="blowpipe":
		play("flex",-12,1.24 if u.weapon=="crossbow" else 1.0)

func release(u):
	if Strike.breath(u):
		play("flame",-8)
	elif u.get("javelin",false):
		play("sweep",-7,1.08)
	elif u.get("toss",false):
		play("sweep",-9,.79 if u.pull>1 else 1.3)
	elif u.weapon=="blowpipe":
		play("sweep",-9,1.55)
	else:
		play("loose",-4,1.31 if u.weapon=="crossbow" else 1.0)

# A mounted sword still sounds like steel, even when its visual trail
# follows a monster's dive or a charge. The rest follow the strike atlas.
func weapon_tail(u):
	if u.get("javelin",false):return "lance"
	if u.id=="witchking_foot_mace":return "maul"
	if u.weapon=="axe":return "axe"
	if u.weapon in ["sword","sword_shield"]:return "aircut"
	match Strike.style(u):
		Strike.CLEAVE:return "axe"
		Strike.SMASH,Strike.CHECK:return "maul"
		Strike.SPEAR,Strike.LANCE:return "lance"
		Strike.CLAW,Strike.BITE:return "claw"
	return "aircut"

func swing(u):
	if u.id==g.GIANT.WATCHER:return
	# At 3x the wind-up can land one video frame before the impact.
	# Leave air for a miss, which would otherwise have no cue.
	if fast():return
	var style = Strike.style(u)
	if style==Strike.CHECK:
		play("sweep",-15,1.17)
	elif style==Strike.FIRE or u.id in [g.GIANT.TYRANT,"witchking_mounted_sheet"]:
		play("flame",-11)
	elif style in [Strike.CLAW,Strike.BITE]:
		play("sweep",-12,.81)
	elif style in [Strike.SPEAR,Strike.LANCE]:
		play("sweep",-10,1.29)
	else:
		play("sweep",-8,.74 if Strike.heavy(u) else 1.0)

# One primary transient. Weapon weight sits underneath the surface it strikes.
func blow(striker,victim,res,big,dead):
	var stone = res.ranged and striker.get("toss",false)
	var fire = res.ranged and Strike.breath(striker)
	if res.missed:
		if fast() and not res.ranged:play("sweep",-9,.91)
		if res.ranged and not fire and not stone:play("flyby",-11)
		if stone:later(.09,"soil",-9,.8)
		return
	var weight = clampf((victim.mm-25)/60.0,0,1)
	if fire or stone:
		play("stomp" if fire or striker.pull>1 else "soil",-4,.86)
	elif not res.damage:
		var shield = res.get("block",false) or "shield" in victim.weapon or "shield" in victim.traits
		var parry = victim.weapon in ["sword","axe","twohanded","spear","glaive","pike","lance","cleaver"]
		var surface = "wood" if shield else ("edge" if parry or victim.d>=5 else "wound")
		play(surface,-5,1.0-.12*weight,"" if res.ranged else weapon_tail(striker))
	elif res.ranged:
		play("pierce",-3,1.0-.15*weight,"lance" if striker.get("javelin",false) else "")
		if victim.d>=6:play("rattle",-14,.93)
	elif Strike.close_weapon(striker):
		play("wood",-5,.87-.13*weight,"maul")
	else:
		var surface = "iron" if victim.d>=6 else "wound"
		var pitch = (1.0-.16*weight)*(.91 if big else 1.0)
		if dead and victim.mm<50:
			surface = "kill"
		elif big and res.damage>1:
			surface = "smite"
		play(surface,-3 if surface=="kill" else -4,pitch,weapon_tail(striker))
	if not fast() and not res.ranged and (big or striker.mm>=50 or res.damage>1):
		play("stomp",-13 if res.damage else -17,.88)
	# The soft reflection is the first layer to go when voices are busy.
	if (big or striker.mm>=50 or res.damage>1) and not res.ranged:reflection()
	if dead and victim.kit in ["wyvern","dragon"]:
		call_once("beast",-11,2.5)
	elif dead and victim.mm>=50 and ("monster" in victim.traits or victim.kit in ["giant","troll"]):
		call_once("giant",-12,2.5)

func reflection():
	if g.run.screen!="" or g.showcase_index>=0 or fast() or g.land.arena_id not in HALLS:return
	if not g.mix_level("mix_world") or not g.mix_level("mix_battle") or g.clock<next_call.get("vault",-1):return
	next_call.vault = g.clock+1.44
	g.sound(VAULT,-11 if g.mix_level("mix_battle")==2 else -20,.92,0)

# Contact freeze, fling distance and flight change when the body settles.
# Consume the cue exactly once on the first grounded drawing, even if muted.
func expect_landing(u):
	u.landing_cue = g.run.state.get("sound",true) and not u.fell and not u.fled

func landed(u):
	if not u.landing_cue:return
	u.landing_cue = false
	if not g.run.state.get("sound",true) or g.clock<next_call.get("land",-1.0):return
	next_call.land = g.clock+.065
	if u.id==g.GIANT.WATCHER:
		g.sound(g.ambience.SPLASH,-12,.84)
	else:
		var large = u.mm>=50 or g.heavy(u.art) or g.mounted(u.art)
		play("land",-9 if large else -11,.76 if large else 1.0)

# ---- what lies under the battle: wind, a hall, leaves, or a great fight all around
func bed():
	if not g.mix_level("mix_world"):return ""
	if g.run.screen=="online" and g.online.phase=="battle":
		return ["wind","leaves","cave","wind"][g.online.rules.arena]
	if g.run.screen not in ["","deploy","pause","log"] or g.showcase_index>=0 or g.outcome or not g.run.state.get("sound",true) or not g.units:
		return ""
	if g.land.sky in ["rain","gale"]:return ""
	if g.run.screen=="" and g.run.siege.on:return "fray"
	return "cave" if g.land.arena_id in HALLS else ("leaves" if g.land.arena_id in WOODS else "wind")

# Something beyond the field every now and then, so that a battle stands somewhere. It comes from the side.
var next_far = 6.0
func beyond(delta):
	next_far -= delta
	if next_far>0:return
	next_far = randf_range(7,15)
	if g.run.screen!="" or not bed() and g.land.sky not in ["rain","gale"] or g.outcome or fast() or not g.mix_level("mix_world"):return
	var bag = ["gust","gust","far_clash"]
	if g.run.siege.on:bag = ["far_clash","far_clash","far_horn","stones","far_drums"]
	elif g.land.arena_id in HALLS:bag = ["drip","drip","stones","far_drums"]
	elif g.land.arena_id in WOODS:bag = ["creak","creak","gust"]
	if g.land.sky in ["rain","gale"]:bag = ["far_thunder","far_thunder","gust"]
	elif g.land.sky=="dark":bag += ["far_drums","far_thunder"]
	var was = g.heard
	g.heard = [0.0,16.0].pick_random()
	play(bag.pick_random(),-15,randf_range(.92,1.08))
	g.heard = was

# A heart under the worst moments: what has come out of the dark, or a captain on his last wound.
var next_beat = 0.0
func heart(delta):
	next_beat -= delta
	if next_beat>0:return
	if g.run.screen=="raid" and g.run.raids.met():
		next_beat = 1.25
		play("beat",-9)
	elif g.run.screen=="" and g.phase=="ready" and not fast() and not g.outcome and g.current and not g.current.evil and g.current.hero and g.current.hp==1 and g.current.w>1:
		next_beat = 1.7
		play("beat",-15)
	else:
		next_beat = .2

func update(delta):
	sample(delta)
	if g.ambience.unlocked:
		beyond(delta)
		heart(delta)
	duck = maxf(0,duck-delta)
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
		v.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE if OS.has_feature("web") else AudioServer.PLAYBACK_TYPE_STREAM
		g.add_child(v)
		beds[now] = v
	for name in beds:
		var v = beds[name]
		if name==now and not v.playing:
			v.play()
		v.volume_db = move_toward(v.volume_db,(-11.0+g.mix_gain("mix_world")-(4 if duck>0 else 0)) if name==now else -60.0,delta*(40 if name==now else 50))
		if name!=now and v.playing and v.volume_db<=-59:
			v.stop()
