extends Node2D

const FONT = preload("res://Galmuri11-Bold.ttf")
const BOW_POSES = {
	"celegorm": preload("res://celegorm-bow.png"),
	"celegorm_mounted": preload("res://celegorm_mounted-bow.png"),
	"tauriel": preload("res://tauriel-bow.png"),
	"mablung": preload("res://mablung-bow.png"),
	"haldir": preload("res://haldir-bow.png")
}
const BOW_COLUMNS = {5:0, 2:1, 6:2, 0:3, 4:4}
# Same world-space registration as BAND, with twice the linear resolution.
const DETAILED_POSES = {
	"glorfindel_foot": preload("res://glorfindel_foot.png"),
	"glorfindel_mounted": preload("res://glorfindel_mounted.png")
}
const BAND = preload("res://band.png")
const BOARD = Vector2i(17,11)
const PITCH = Vector2(66,42)
const ORIGIN = Vector2(95,163)
const JAVELIN = preload("res://javelins.gd")
const FRAME = Vector2(160,120)
const FOOT = Vector2(80,114)
var HEIGHTS = [75,85,70,70,65,67,87,75,96,60,75,86,95,90,80,96,84,70,75]
# Brace (4) is a deep kneel. Never flash it between a standing attack and idle.
const SWING = [0,0,5,5,5,5,2,2,2,6,6,6,6,0,0,0]
const GOLD = Color("e8bf75")
const INK = Color("090b10de")
const PALE = Color("eee7d7")
const BLUE = Color("8bdadf")
const MAPS = [preload("res://forest.png"),preload("res://gate.png")]
const RED = Color("f27b64")
const GREEN = Color("a6df83")
const FX = preload("res://effects.gd")
const RULES = preload("res://rules.gd")
const GIANT = preload("res://colossus.gd")
const CUES = preload("res://combat_cues.gd")
const STRIKES = preload("res://strikes.gd")
const ZERO = Vector2i(-99,-99)
# IDs in sprite and portrait atlas order, independent of deployment.
const ORIGINAL = [
	"imrahil","witchking_foot_mace","warrior_minas_tirith","gondor_archer",
	"orc_sword","orc_archer","orc_captain","glorfindel_foot","glorfindel_mounted",
	"moria_goblin","uruk_berserker","warg_rider","war_troll",
	"cave_troll","saruman","rohan_rider","theoden_foot","rohan_swordshield","uruk_swordshield"
]
var SHOWCASE = []
var companies = preload("res://companies.gd").new()
const MOUNTED = 8
const COMMANDERS = [7,MOUNTED,0]
const DEPLOY = Rect2(56,32,220,64)
const FORMATION = [
	[0,6,5],[4,9,4],[3,4,3],[5,14,3],[2,5,1],[1,11,5],
	[2,5,8],[4,10,1],[3,2,7],[6,9,8],[4,13,7]
]
var roster: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://roster.json"))
var units = []
var current
var index = 0
var cycle = 1
var arena = 0
var ap = 6
var clock = 0.0
var phase = "ready"
var elapsed = 0.0
var speed = 1
var auto = false
var target = null
var inspect = null
var path = []
var paths = {}
var spent = {} # action points needed for each reachable tile
var quotes = {}
var danger = {} # tiles the inspected enemy can strike next turn
var cutin = {}
var arrival = preload("res://arrival.gd").new()
var valor = preload("res://valor.gd").new()
var floats = []
var glow = preload("res://glow.gd").new()
var supplies = preload("res://supplies.gd").new()
var arts = preload("res://arts.gd").new()
var cries = preload("res://cries.gd").new()
var feats = preload("res://feats.gd").new()
var steeds = preload("res://mounts.gd").new()
var foley = preload("res://foley.gd").new()
var omens = preload("res://omens.gd").new()
var dice = preload("res://dice.gd").new()
var omen = {} # the omen on its way, kept with the battle
var deeds = preload("res://deeds.gd").new()
var magic = preload("res://magic.gd").new()
var legion = preload("res://legion.gd").new()
var profile = preload("res://profile.gd").new()
var suspend = preload("res://suspend.gd").new()
var director = preload("res://director.gd").new()
var ram = ZERO # gate or barricade a walking enemy will strike
var spell = "" # spell being aimed
var dicing = 1 # dice of Will the player will throw
var ask = {} # a hero may still turn the dice: {u,n}
var lead = 0 # side with priority this round
var toss = [] # the roll for it
var van = null # who called a heroic move this round
var spirit = [2,1] # shared by a side, spent on weapon arts
var arting = false # the weapon art is being aimed
var stamp = "" # art carried by the coming blow
var art_cell = ZERO # where a walking fighter will use his art
var trap = null # braced spearman waiting on the route
var using = "" # item being aimed
var fuse = 0.0 # seconds before a spent turn ends by itself
var memo = [] # steps that can still be taken back
var dragging = false
var loss = 0 # wounds the forecast expects
var history = [] # recent rolls, newest first
var land = preload("res://terrain.gd").new()
var route = []
var result = {}
var message = ""
var timer = 0.0
var outcome = ""
var voices = []
var heard = -1.0 # the column a sound comes from; none is the middle
var struck_at = -9.0 # the moment of contact; runs on through hit stop
var freeze = 0.0 # hit stop: the battle clock holds on contact
var drag = 0.0 # slow motion after the deciding blow
var shake = 0.0
var kick = Vector2.ZERO
var kick_at = -9.0 # the camera is driven along the blow first and swings back afterwards
var tremor = {} # heavy blows lift whoever stands near
var punch = 0.0
var punch_at = Vector2.ZERO
var swung = false
var flash_until = 0.0
var base = Transform2D.IDENTITY # what the effects are drawn relative to
var flash = preload("res://flash.gd").new()
var cells = []
var team = ["boromir","orc_captain"]
var side = -1
var choices = []
var page = 0
var commander = COMMANDERS[0]
var support_used = [false,false]
var focus = ZERO
var intent = -1
var run = preload("res://expedition.gd").new()
var online = preload("res://online.gd").new()
var field = preload("res://field_view.gd").new()
var hud = preload("res://hud.gd").new()

var ambience = preload("res://ambience.gd").new()
var signals = preload("res://signals.gd").new()
const SHIELDS = preload("res://rider_shields.gd")
var rider_shields = SHIELDS.new()
var sheets = preload("res://sheets.gd").new()
var ground = preload("res://floor.gd").new()

func _exit_tree():
	# Release every back-reference to the RefCounted expedition, including
	# rules that are initialised only after visiting a map or a camp.
	for part in [run.aims,run.front,run.siege,run.sagas,run.recruits,run.journey,run.company,
		run.hoard,run.stories,run.annals,run.feuds,run.sites,run.sites.engines,run.lords,
		run.realms,run.scenes,run.hosts,run.destiny,run.shade,run.raids,run.beacons,run.chronicle,run.chronicle.book,run.oaths,run.fellows,run.plays,run.lessons,run.memory,run.perks]:
		part.r = null
	arts.g = null
	cries.g = null
	feats.g = null
	steeds.g = null
	foley.g = null
	omens.g = null
	deeds.g = null
	magic.g = null
	legion.g = null
	profile.g = null
	profile.auras = []
	RULES.book = null
	run.siege.g = null
	land.siege = null
	if hud:
		hud.menu.road.m = null
		hud.menu.road.vistas.m = null

func _ready():
	var sunlight = ShaderMaterial.new()
	sunlight.shader = preload("res://field_light.gdshader")
	material = sunlight
	add_child(sheets)
	companies.sheets = sheets
	signals.sheets = sheets
	ground.g = self
	add_child(ground)
	ambience.setup(self)
	companies.register(self)
	valor.g = self
	dice.setup(self)
	glow.g = self
	supplies.g = self
	arts.g = self
	cries.g = self
	feats.g = self
	steeds.g = self
	foley.g = self
	omens.g = self
	deeds.g = self
	magic.g = self
	suspend.g = self
	director.g = self
	legion.g = self
	profile.g = self
	RULES.book = profile
	run.siege.g = self
	land.siege = run.siege
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Use Web Audio buffers so a late render frame cannot starve the mixer.
	for i in 8:
		var voice = AudioStreamPlayer2D.new() # heard from where it happens, equally loud everywhere
		voice.top_level = true
		voice.max_distance = 1000000.0
		voice.attenuation = .0001
		voice.area_mask = 0
		voice.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE if OS.has_feature("web") else AudioServer.PLAYBACK_TYPE_STREAM
		add_child(voice)
		voices.append(voice)
	flash.g = self
	add_child(flash)
	hud.g = self
	hud.top_level = true
	add_child(hud)
	for y in BOARD.y:
		for x in BOARD.x:
			cells.append(Vector2i(x,y))
	reset()
	run.setup(self)
	online.g = self
	update_view()
	if OS.has_feature("web"):
		var query = str(JavaScriptBridge.eval("window.location.search"))
		open_link(query)

# A gallery bookmark can open a specific combatant on the Web without
# changing a save. Ignore unknown names, and never execute query contents.
func open_link(query:String):
	var params = {}
	for kv in query.trim_prefix("?").split("&",false):
		var pair = kv.split("=",true,1)
		if pair.size()==2:
			params[pair[0]] = pair[1].uri_decode()
	if run.screen=="title" and ("online" in params or "room" in params):
		online.open(params.get("room",""))
		return true
	if run.screen=="title" and params.get("raid","")=="smaug" and not suspend.waiting():
		run.skirmish(0,2,4)
		return true
	var art = SHOWCASE.find(params.get("unit",""))
	if art<0 or run.screen!="title":
		return false
	open_stage(art,false,true)
	special_only = params.get("pose","")=="special"
	style_pair = params.get("compare","")=="dain"
	compare = style_pair or params.get("compare","")=="1"
	return true

# Sheets the coming battle cannot start without.
var needed = []

func expect(ids):
	needed = companies.names(ids,self,false)
	sheets.ask(needed,true)
	sheets.ask(companies.names(ids,self))
	if OS.has_feature("web"):
		var large=[]
		for id in ids:
			var art=SHOWCASE.find(id)
			if art>=0 and large_detail(art) and id not in large:large.append(id)
		sheets.prepare_details(large)

func gathered():
	var p = sheets.progress(needed)
	return 1.0 if p[1]==0 else p[0]/float(p[1])

# The free skirmish of the title formation, where a supporting commander lends a die.
func can_deploy_side(): return not run.active and run.faction<0

func can_deploy():
	return not gallery_home and not run.active and run.faction<0 and cycle==1 and index==0 and phase=="ready" and ap==6 and not auto and not outcome

func deploy(art):
	if art not in COMMANDERS or not can_deploy():
		return
	commander = art
	if team[0]==SHOWCASE[art]:
		team[0] = "boromir"
	reset()
	showcase_index = -1

const RANKS = preload("res://ranks.gd")

func make_unit(id,cell):
	var u = roster[id].duplicate()
	u.id = id
	u.cell = cell
	u.art = SHOWCASE.find(id)
	u.token = u.art<0
	u.kit = companies.kit(u.art)
	u.hp = int(u.w)
	u.build = ""
	u.size = 1.0
	u.evil = u.side=="evil"
	if RANKS.eligible(id,u):
		var start = int(run.state.get("cleared",0)) if run.active else 0
		u.livery = RANKS.assign(units,id,start)
	u.charge = false
	u.bow = u.shootRange>0
	u.reach = clampi(roundi(u.shootRange/160.0),3,8) if u.bow else 1
	u.budget = clampi(roundi(u.move/45.0),5,9) if run.active or run.faction>=0 else 6
	u.guard = false
	u.down = false # prone: no blow back, twice the blows taken, two points to get up
	u.down_at = -9.0
	u.rise_at = -9.0
	u.watch = false # arrow on the string for whoever comes into range
	u.rip = false # this blow is judged by strength against strength
	u.held = 0 # rounds spent waiting for the line
	u.raised = false # the shield is up for this one blow only
	u.facing = -1 if u.evil else 1
	u.serial = units.size()
	u.leader = false
	u.rank = 0
	u.relics = []
	u.first_shot = true
	u.first_strike = true
	u.ward_used = false
	u.kills = 0
	u.moved = false
	u.died = -9.0
	u.recoil = Vector2.ZERO
	u.landing_cue = false
	u.push = Vector2.RIGHT
	u.cover = false
	u.foul = 0
	u.feat = true
	u.again = 0
	u.rally = 0
	u.pull = 3 # strength of a drawn bow
	u.backed = 0
	u.caught = false
	u.hunt = false
	u.spree = false
	u.slide = {}
	u.trail = 0.0
	u.hit_at = -9.0
	u.fling = 1.0
	u.shot_to = Vector2.ZERO
	u.shot_miss = false
	u.safe = false
	u.order_at = -5.0
	profile.ready(u)
	valor.ready(u)
	valor.caps(u)
	arts.ready(u)
	deeds.ready(u)
	magic.ready(u)
	legion.ready(u)
	land.apply(u)
	units.append(u)
	return u

func reset():
	sheets.priority.clear()
	run.active = false
	run.faction = -1
	run.trial = -1
	run.screen = ""
	team = ["boromir","orc_captain"]
	land.clear()
	units.clear()
	for entry in FORMATION:
		var art = commander if units.is_empty() else entry[0]
		make_unit(SHOWCASE[art],Vector2i(entry[1],entry[2]))
	prepare()

const WYRM = preload("res://wyrm.gd")
var raid

func raiding():
	return raid!=null and raid.visible(self)

func prepare():
	raid=null
	if arrival.id:arrival.finish(self)
	# A replacement army can have the same serial and focus as the previous one.
	scene_was = []
	arts.arrow = []
	arts.sentry = null
	field.reset()
	run.ended = -1.0
	side = -1
	showcase_index = -1
	support_used = [false,false]
	auto = false
	marching = false
	outcome = ""
	cutin = {}
	run.feuds.voice = {}
	floats = []
	history = []
	memo = []
	using = ""
	spirit = [2,1]
	stamp = ""
	ask = {}
	lead = 0
	toss = []
	van = null
	trap = null
	glow.clear()
	ram = ZERO
	valor.pair_up()
	legion.muster()
	if not run.active:
		run.strength = [units.filter(func(u):return not u.evil).size(),units.filter(func(u):return u.evil).size()]
	freeze = 0.0
	drag = 0.0
	timer = 0
	cycle = 1
	index = 0
	begin()
	if WYRM.encounter(self):
		for u in units:
			if u.id=="smaug" and u.evil:
				raid=WYRM.new()
				raid.setup(self,u)
				break

func begin():
	current = units[index]
	run.siege.maps = {}
	valor.undo(current)
	profile.stale = true
	profile.wake(current)
	current.feat = true
	current.spree = false
	current.guard = false
	current.brace = false
	current.watch = false
	current.rip = false
	arts.calm_down(current)
	current.sly = false
	current.charge = false
	current.done = {}
	current.casts = 0
	current.moved = false
	current.again = 0
	ap = current.budget+current.rally+preload("res://bonds.gd").bonus(self,current)
	if current.rally<0:
		ap = maxi(2,ap)
	if current.shaken:
		current.shaken = false
		ap = maxi(2,ap-3)
		say(current,"공포",RED)
	if current.stun:
		current.stun = false
		ap = maxi(2,ap-3)
		say(current,"행동점 -3",RED)
	if current.bound==2:
		current.bound = 0
	if current.bound:
		# Held by magic for this one turn: a step or two, no blow.
		current.bound = 2
		ap = 2
		say(current,"마비",RED)
	elif current.down:
		rise(current)
		ap = maxi(2,ap-2)
		say(current,"기립  행동점 -2",GOLD)
	current.rally = 0
	memo = []
	hud.tray = false
	hud.deed = ""
	hud.book = ""
	phase = "ready"
	clear_selection()
	rebuild()
	if marching and not current.evil:
		if reaches() or current.bound or march_way().is_empty():
			marching = false
		else:
			current.auto = true
	field.look(pos(current.cell))
	suspend.keep()

# Nobody shows his back to the enemy: every fighter turns to the nearest foe, or to the one he deals with.
var faced = -9.0

func face_foes():
	var men = units.filter(func(u):return u.hp>0)
	for u in men:
		if u.down or u==current and phase in ["walk","art"]:
			continue
		var x = pos(u.cell).x
		var other = null
		if phase in ["strike","hit","shield","might","dare"] or phase=="ready" and target:
			other = target if u==current else (current if u==target and phase!="ready" else null)
		if other:
			turn_to(u,x,pos(other.cell).x)
			continue
		var near = 999
		var sum = 0.0
		var held = false # someone just as near stands where he already looks
		for v in men:
			if v.evil==u.evil:
				continue
			var d = RULES.distance(u.cell,v.cell)
			if d>near:
				continue
			if d<near:
				near = d
				sum = 0.0
				held = false
			var way = pos(v.cell).x-x
			sum += way
			held = held or way*u.facing>=4
		if near>=999 or held or absf(sum)<4:
			u.wish = 0
		elif near<=1:
			turn_to(u,x,x+sum)
		else:
			# Farther off he makes sure first, and they do not all look round in the same moment.
			var side_ = 1 if sum>0 else -1
			if u.get("wish",0)!=side_:
				u.wish = side_
				u.wish_at = clock
			elif clock-u.wish_at>.25+.07*(int(u.serial)%5):
				u.wish = 0
				turn_to(u,x,x+sum)

func turn_to(u,from,at):
	if absf(at-from)>=4:
		u.facing = 1 if at>from else -1

# ---- prone
func topple(v,sure=false):
	if v.hp<=0 or v.down or v.mm>=60 or "mounted" in v.traits or "flying" in v.traits or arts.firm(v) or not sure and profile.stands(v):
		return false
	v.down = true
	v.down_at = clock
	v.guard = false
	v.raised = false
	v.brace = false
	v.watch = false
	v.facing = -1 if v.push.x>0 else 1
	say(v,"넘어짐",RED)
	if phase=="art":
		foley.expect_landing(v)
	else:
		sound(preload("res://push.wav"),-4)
	return true

func rise(v):
	v.down = false
	v.rise_at = clock

# A clear run on open ground: what makes a ride a charge.
func gallop(u,steps):
	return "mounted" in u.traits and steps.size()>=(1 if profile.has(u,"rein") else 2) and not steps.any(func(c):return land.cost(c,u)>1)

func clear_selection():
	steeds.aimed = false
	elapsed = 0
	target = null
	inspect = null
	route = []
	focus = ZERO
	intent = -1
	danger = {}
	using = ""
	arting = false
	spell = ""
	art_cell = ZERO
	loss = 0

# Both sides throw for priority; the winner's fighters lead the alternating order.
# A heroic move puts its caller and those beside him ahead of everyone.
func line_up():
	toss = []
	var wise = [0,0]
	for u in units:
		if u.hp>0 and u.hooks.has("lead"):
			wise[int(u.evil)] = 1
	while not toss or toss[0]==toss[1]:
		toss = [mini(6,randi_range(1,6)+wise[0]),mini(6,randi_range(1,6)+wise[1])]
	var seers = units.filter(func(u):return u.hp>0 and u.has("foresee") and int(u.foresee)==cycle-1)
	if seers and seers.all(func(u):return u.evil==seers[0].evil): # who looked into the stone knew it beforehand
		var k = int(seers[0].evil)
		toss = [mini(toss[0],5),mini(toss[1],5)]
		toss[k] = 6
	lead = int(toss[1]>toss[0])
	van = null
	var ranks = [[],[]]
	var calls = []
	for u in units:
		if u.foe>=0 and cycle>=u.until:
			u.foe = -1
		if u.hp>0:
			ranks[int(u.evil)].append(u)
			if u.van:
				calls.append(u)
			u.van = 0
	var order = []
	if calls:
		var bold = [calls.filter(func(u):return not u.evil),calls.filter(func(u):return u.evil)]
		var turn = randi_range(0,1) if bold[0] and bold[1] else int(not bold[0])
		van = bold[turn][0]
		var near = legion.heed(van)
		near.sort_custom(func(a,b):return RULES.distance(a.cell,van.cell)<RULES.distance(b.cell,van.cell))
		order = [van]+near.slice(0,5)
		for u in order:
			ranks[turn].erase(u)
			glow.at_unit(glow.BLESS,u)
	for i in maxi(ranks[0].size(),ranks[1].size()):
		for k in [lead,1-lead]:
			if i<ranks[k].size():
				order.append(ranks[k][i])
	units = order+units.filter(func(u):return u.hp<=0)

func next_turn():
	fuse = 0
	if run.active: # leaps and hooks bring people there as well
		run.sites.visit(current)
		run.realms.visit(current)
	current.rush = 0
	feats.rested(current)
	current.auto = false
	if current.bound==2:
		current.bound = 0
	for i in units.size()+1:
		var wrap = index+1>=units.size()
		index = 0 if wrap else index+1
		if wrap:
			# Everyone who held back returns to his own place in the order.
			units.sort_custom(func(a,b):return a.serial<b.serial)
			for u in units:
				u.waited = false
			arts.stir(false)
			arts.stir(true)
			profile.round_end()
			feats.round()
			check_end()
			if halted():
				return
			if run.active:
				run.round_end()
				if halted():
					return
			elif run.siege.on:
				run.siege.round_end()
			elif run.sagas.now():
				run.sagas.round_end()
				if halted():
					return
			cycle += 1
			if run.screen=="" and not foley.fast():
				foley.call_once("round",-12,3.0)
			line_up()
			hud.round_at = clock
			omens.turn()
			run.scenes.turn()
			run.realms.turn()
			if run.active:
				run.hosts.turn()
			run.hoard.turn()
			run.plays.turn()
			check_end()
			if halted():
				return
			if run.siege.on:
				run.siege.volley()
				check_end()
				if halted():
					return
		var u = units[index]
		if u.hp > 0:
			var nerve = valor.falter(u)
			if nerve=="도주":
				u.hp = 0
				u.fled = true
				u.died = clock
				say(u,nerve,PALE)
				valor.undo(u)
				check_end()
				if halted():
					return
				continue
			if u.cell in land.fires:
				arts.scorch(u)
				check_end()
				if halted():
					return
				if u.hp<=0:
					continue
			begin()
			if nerve:
				ap = maxi(2,ap-3)
				say(u,nerve,RED)
				rebuild()
			return

func ground_at(c): return ORIGIN + PITCH*Vector2(c.x+0.5*(c.y%2),c.y)

func pos(c):
	return ground_at(c)-Vector2(0,land.RISE if c in land.hills else (run.siege.RISE if run.siege.high(c) else 0))

# Give up the turn for now and act last this round.
func hold_off():
	if phase!="ready" or current.evil or current.waited or current.moved or ap<current.budget or index==units.size()-1:
		return false
	current.waited = true
	current.rally += maxi(0,ap-current.budget)
	units.remove_at(index)
	units.append(current)
	index -= 1
	say(current,"대기",PALE)
	next_turn()
	return true

func clear_picks():
	target = null
	inspect = null
	route = []
	focus = ZERO
	danger = {}
	using = ""
	arting = false
	spell = ""
	loss = 0

func occupant(c):
	for u in units:
		if u.hp>0 and u.cell == c:
			return u
	return null

func rebuild():
	var way = roam(current,ap)
	paths = way[0]
	spent = way[1]
	quotes = {}
	valor.close_ties()
	if not current.evil and not hands_off():
		watch_threat()
	for u in units:
		u.high = 0
		u.flank = 0
		u.cover = u.cell in land.woods or run.siege.high(u.cell) or (u.bow and "cloak" in u.relics)

# Enemies hold whoever stands beside them: stepping away costs two points more.
func grip(u):
	var out = {}
	if "flying" in u.traits or u.sly or "free" in u.perks:
		return out
	for v in units:
		if v.hp>0 and v.evil!=u.evil and not v.shaken and not v.stun and not v.down and not (u.mm>=60 and v.mm<50):
			for n in RULES.neighbours(v.cell):
				out[n] = true
	return out

# Cheapest walk to every tile within a budget. Woods and high ground cost two points.
func roam(u,limit):
	var ways = {u.cell:[]}
	var price = {u.cell:0}
	var held = {}
	for other in units:
		if other.hp>0 and other!=u:
			held[other.cell] = true
	var held_fast = grip(u)
	var steps = []
	for i in limit+1:
		steps.append([])
	steps[0].append(u.cell)
	for d in limit:
		for c in steps[d]:
			if price[c]!=d:
				continue
			for n in RULES.neighbours(c):
				if n.x<0 or n.x>=BOARD.x or n.y<0 or n.y>=BOARD.y or n in held or n in land.blocks or run.siege.on and run.siege.solid(n):
					continue
				var v = d+land.cost(n,u)+(2 if c in held_fast else 0)
				if v<=limit and v<price.get(n,99):
					price[n] = v
					ways[n] = ways[c]+[n]
					steps[v].append(n)
	return [ways,price]

func cost_to(enemy):
	if deeds.barred(current,enemy) or current.bound:
		route = []
		return 100
	if enemy.serial not in quotes:
		var best = 100
		var way = []
		for c in paths:
			var d = RULES.distance(c,enemy.cell)
			if spent[c]<best and d<=reach_at(c) and (d<2 or sees(c,enemy)):
				best = spent[c]
				way = paths[c]
		quotes[enemy.serial] = [best,way]
	route = quotes[enemy.serial][1]
	return quotes[enemy.serial][0]

# Stones are thrown from a standing start.
func reach_at(c): return 1 if current.toss and (c!=current.cell or current.moved) else int(current.reach)

func sees(c,enemy):
	return (land.sight(c,enemy.cell) or profile.has(current,"farsee")) and not profile.veiled(enemy,c)

func hidden(enemy):
	return RULES.distance(current.cell,enemy.cell)<=reach_at(current.cell) and not sees(current.cell,enemy)

# Every tile within a distance, kept because the board never changes shape.
var discs = {}

func disc(c,far):
	var key = Vector3i(c.x,c.y,far)
	if not discs.has(key):
		discs[key] = cells.filter(func(q):return RULES.distance(c,q)<=far)
	return discs[key]

func strike_zone(u):
	var zone = {}
	for c in roam(u,maxi(0,u.budget-3))[0]:
		for q in disc(c,1 if u.toss and c!=u.cell else int(u.reach)):
			zone[q] = true
	return zone

# How many enemies could strike each tile on their next turn.
var show_threat = false
var threat = {}
var threat_line = []

func watch_threat():
	threat = {}
	plans = {}
	threat_line = units.filter(func(u):return u.hp>0 and u.evil)

# ---- what the enemy has in mind: whom he would strike if his turn came now. Weighed exactly as he will weigh it.
var plans = {} # serial of the enemy -> serial of his victim, -1 when he reaches nobody

func foresee(u):
	var kept = [current,ap,paths,spent,quotes,target,route,art_cell,u.moved]
	var stance = units.map(func(v):return [v.high,v.flank])
	current = u
	u.moved = false
	ap = u.budget+u.rally
	if u.shaken or u.stun:
		ap = maxi(2,ap-3)
	var way = roam(u,ap)
	paths = way[0]
	spent = way[1]
	var out = null
	var home = u.cell
	var skill = u.skill
	if not (run.siege.on and run.siege.dash(u)):
		run.aims.brief(u)
		# He walks, looks round again and may think better of it.
		for look in 2:
			var walk = single_out("free",0,units.filter(func(v):return v.hp>0 and v.evil!=u.evil))
			var stand = walk.back() if walk else u.cell
			var ready = at_hand(stand)
			out = target if ready else null
			var art = arts.best(u,appraise(target).value if ready else 0.0)
			if art.cell!=ZERO:
				var struck = occupant(art.cell)
				out = struck if struck and struck.evil!=u.evil else null
				break
			if not ready or stand==u.cell:
				break
			ap -= spent[stand]
			u.cell = stand
			u.moved = true
			way = roam(u,ap)
			paths = way[0]
			spent = way[1]
	u.cell = home
	u.skill = skill
	current = kept[0]
	ap = kept[1]
	paths = kept[2]
	spent = kept[3]
	quotes = kept[4]
	target = kept[5]
	route = kept[6]
	art_cell = kept[7]
	u.moved = kept[8]
	for i in units.size():
		units[i].high = stance[i][0]
		units[i].flank = stance[i][1]
	return out

# The first enemy to come after the acting fighter in this round.
func next_foe():
	for i in range(index+1,units.size()):
		if units[i].hp>0 and units[i].evil and not is_same(units[i],run.boss): # a lord announces his own blows
			return units[i]
	return null

# One a frame, the most pressing first.
func guess():
	var who = next_foe()
	if inspect and inspect.evil and inspect.hp>0 and inspect.serial not in plans:
		who = inspect
	if not who or who.serial in plans:
		who = null
		if show_threat:
			for u in units:
				if u.hp>0 and u.evil and u.serial not in plans:
					who = u
					break
	if who:
		var victim = foresee(who)
		plans[who.serial] = victim.serial if victim else -1

func victim_of(u):
	var n = plans.get(u.serial,-1)
	for v in units:
		if n>=0 and v.serial==n and v.hp>0:
			return v
	return null

func aimed_at(u):
	return units.filter(func(v):return v.evil and v.hp>0 and int(plans.get(v.serial,-1))==int(u.serial)).size()

func paint_plans():
	var first = next_foe()
	for u in units:
		if u.hp<=0 or not u.evil or u.serial not in plans:
			continue
		var main = u==first or u==inspect
		if not main and not show_threat:
			continue
		var v = victim_of(u)
		if v:
			ground.aim(pos(u.cell),pos(v.cell),Color(1,.36,.26,.95) if main else Color(1,.72,.5,.8),4 if main else 3)
			if main:
				hex(v.cell,RED,.10+.05*sin(clock*5),.75,2)

func count_threat():
	for i in 3:
		if not threat_line:
			return
		var u = threat_line.pop_back()
		if u.hp>0:
			for c in strike_zone(u):
				threat[c] = threat.get(c,0)+1

func circle(u,far):
	return units.filter(func(v):return v.hp>0 and v.evil==u.evil and RULES.distance(u.cell,v.cell)<=far)

# ---- hero acts (valor.gd): once per round, paid with Might or Will
func feat_ready(u):
	return valor.can_act(u) and not valor.subjects(u).is_empty()

func use_feat():
	var goal = target
	var list = valor.subjects(current)
	if not valor.perform(current):
		return
	memo = []
	glow.act(current,list)
	var act_key = valor.lore.heroes.get(current.id,"")
	show_cutin(current,current.act.name,"hero_"+act_key if act_key else "deed_combat")
	# Companions visibly answer allied orders, including ordinary troops
	# with no hero action of their own. The game clock keeps running.
	for ally in list:
		if ally!=current and ally.evil==current.evil and ally.hp>0:
			ally.order_at = clock + .035*(1+ally.serial%4)
	if goal and goal.hp<=0:
		clear_selection()
	rebuild()
	if target:
		cost_to(target)
	check_end()

# Short words that rise from a fighter.
func say(u,text,color):
	var row = floats.filter(func(f):return f.unit==u and clock-f.at<.6).size()
	floats.append({unit=u,text=text,color=color,at=clock+row*.16,row=row})

func draw_floats():
	floats = floats.filter(func(f):return clock-f.at<1.3)
	# The newest stands lowest; whatever was said before moves up out of its way.
	var under = {}
	for i in range(floats.size()-1,-1,-1):
		var f = floats[i]
		var age = clock-f.at
		if age<0:
			continue
		var key = f.unit.serial if f.unit else f.cell
		var want = maxf(22*smoothstep(0,1.1,age),under.get(key,-99.0)+21)
		f.lift = lerpf(f.get("lift",want),want,.35)
		under[key] = maxf(f.lift,want)
		var feet = pos(f.unit.cell) if f.unit else pos(f.cell)
		var at = feet-Vector2(0,(height(f.unit) if f.unit else 86)+8+f.lift)
		var fade = 1-smoothstep(.85,1.25,age)
		draw_string_outline(FONT,at-Vector2(70,0),f.text,HORIZONTAL_ALIGNMENT_CENTER,140,18,7,Color(.05,.03,.02,fade))
		draw_string(FONT,at-Vector2(70,0),f.text,HORIZONTAL_ALIGNMENT_CENTER,140,18,Color(f.color,fade))

# Damage outside a duel: thrown spears, ripostes, boss powers.
func hurt(v,by,n):
	heard = float(v.cell.x)
	var left = profile.cling(v,n)
	if left<n:
		say(v,"버팀",GOLD)
		n = left
	v.hp = maxi(0,v.hp-n)
	v.hit_at = clock
	v.push = pos(by.cell).direction_to(pos(v.cell)) if by!=v else Vector2.RIGHT
	say(v,"-%d"%n,RED)
	if v.hp>0:
		profile.hurt(v)
	if v.hp==0 and not v.fled:
		v.died = clock
		v.recoil = Vector2.ZERO
		foley.expect_landing(v)
		profile.fell(v)
		run.RESCUE.fallen(run,v)
		valor.undo(v)
		legion.fall(v)
		if by.evil!=v.evil:
			deeds.ended(by,v)
			by.kills += 1
			arts.stir(by.evil,1+int("reap" in by.perks))
			if run.active:
				run.felled(by,v,{})

# Tiles a loser may give ground to: away from the winner, free and open.
func exits(cell,from,leaving=null):
	return RULES.neighbours(cell).filter(func(c):
		if RULES.distance(c,from)<2 or c.x<0 or c.x>=BOARD.x or c.y<0 or c.y>=BOARD.y or c in land.blocks or c in land.fires or run.siege.on and not run.siege.yields(cell,c):
			return false
		var who = occupant(c)
		return not who or who==leaving)

func shove(v,by,steps=1):
	var start = pos(v.cell)
	var moved = false
	for i in steps:
		var way = pos(by.cell).direction_to(pos(v.cell))
		var open = exits(v.cell,by.cell)
		if not open:
			break
		open.sort_custom(func(a,b):return pos(v.cell).direction_to(pos(a)).dot(way)>pos(v.cell).direction_to(pos(b)).dot(way))
		v.cell = open[0]
		moved = true
	if moved:
		v.slide = {from=start,at=clock}
	return moved

func backed(u,cell):
	return int(units.any(func(v):return v.hp>0 and not v.down and v!=u and v.evil==u.evil and ("spear" in v.traits or "pike" in v.traits or v.weapon in ["spear","pike","spear_shield"]) and RULES.distance(v.cell,cell)==1))

# Position decides a duel: spears behind, companions beside, no way out.
func size_up(a,b,stand):
	var close = RULES.distance(stand,b.cell)<2
	var climb = int(land.tall(stand))-int(land.tall(b.cell))
	b.wall = int(climb<0 and run.siege.high(b.cell))
	a.wall = int(climb>0 and run.siege.high(stand))
	a.lit = int(run.siege.lit(stand))
	a.high = 1+int("hill" in a.perks) if climb>0 else 0
	b.high = 1+int("hill" in b.perks) if climb<0 else 0
	a.flank = int(close and (a.sly or pincer(a,b,stand)!=null))
	b.flank = 0
	a.backed = backed(a,stand) if close else 0
	b.backed = backed(b,b.cell) if close else 0
	a.standard = int(close and under_banner(a,stand))
	b.standard = int(close and under_banner(b,b.cell))
	b.caught = close and b.hold<=0 and not profile.has(b,"slip") and exits(b.cell,stand,a if stand!=a.cell else null).is_empty()
	a.caught = close and a.hold<=0 and not profile.has(a,"slip") and exits(stand,b.cell,a if stand!=a.cell else null).is_empty()

# A banner within two tiles lends one more die.
func under_banner(u,cell):
	return units.any(func(v):return v.hp>0 and not v.down and v!=u and v.evil==u.evil and ("banner" in v.traits or v.weapon=="banner") and RULES.distance(v.cell,cell)<=2)

# A companion straight across from the attacker.
func pincer(a,b,stand):
	var round = RULES.neighbours(b.cell)
	var k = round.find(stand)
	var v = occupant(round[arts.ACROSS[k]]) if k>=0 else null
	return v if v and v!=a and v.evil==a.evil and not v.stun and not v.down else null

func show_cutin(u,text,cue=""):
	u.order_at = clock
	cutin = {unit=u,text=text,at=clock}
	if cue:
		foley.skill(cue)
	else:
		foley.horn(u)

# ---- direct control: drag the fighter onto a tile or an enemy
func can_order(p):
	if raiding():return false
	if using or arting or spell or outcome or showcase_index>=0 or side>=0:
		return false
	var at = field.board_point(p)
	if run.screen=="deploy":
		var u = occupant(cell_at(at))
		return u!=null and not u.evil and p.y<(580 if run.siege.on else 600) and not run.siege.placing
	if run.screen or phase!="ready" or current.evil or hands_off() or hud.covers(p):
		return false
	return cell_at(at)==current.cell or Rect2(pos(current.cell)-Vector2(24,height(current)),Vector2(48,height(current)+12)).has_point(at)

func order_to(at):
	dragging = true
	var c = cell_at(at)
	if run.screen=="deploy":
		if current==null or not hud.lift:
			var u = occupant(cell_at(field.board_point(field.start)))
			if u:
				current = u
				hud.lift = true
		focus = c
		return
	var u = occupant(c)
	if not u:
		for v in units:
			if v.hp>0 and v.evil and Rect2(pos(v.cell)-Vector2(20,height(v)),Vector2(40,height(v)+8)).has_point(at):
				u = v
	if u and u.evil:
		if u!=target:
			clear_selection()
			select_unit(u)
			sound(preload("res://ui_select.wav"),-16)
	elif c!=focus:
		clear_selection()
		if c in paths and c!=current.cell:
			focus = c
			route = paths[c]
			sound(preload("res://ui_select.wav"),-20)

func order_done(canceled):
	dragging = false
	if run.screen=="deploy":
		hud.lift = false
		if not canceled:
			run.swap(current,focus)
		focus = ZERO
		return
	if canceled or (not target and focus==ZERO):
		clear_selection()
	elif target and cost_to(target)+3>ap:
		note(refusal(target))
		clear_selection()
	else:
		confirm()

func refusal(v):
	return "일대일" if deeds.barred(current,v) else ("마비" if current.bound else ("시야 막힘" if hidden(v) else "사거리 밖"))

func cancel_order():
	if phase=="ready" and not current.evil and not run.screen:
		clear_selection()

func take_back():
	if not memo or phase!="ready" or current.evil:
		return
	fuse = 0
	var m = memo.pop_back()
	current.cell = m.cell
	current.moved = m.moved
	current.charge = m.charge
	current.facing = m.facing
	faced = -9.0
	ap = m.ap
	clear_selection()
	rebuild()
	sound(preload("res://ui_select.wav"),-8)

func use_item(c):
	var id = using
	using = ""
	memo = []
	supplies.use(current,id,c)
	clear_selection()
	rebuild()
	check_end()

func use_spell(c):
	if phase!="ready" or c not in magic.cells(current,spell) or not magic.can(current):
		return
	magic.cast(current,spell,c,dicing)

func use_art(c):
	if phase!="ready":
		return
	var stand = arts.cells(current).get(c,ZERO)
	if stand==ZERO:
		return
	if stand!=current.cell:
		var walk = paths[stand]
		clear_selection()
		art_cell = c
		move_to(walk)
		return
	arts.use(current,c)

var walk_cycles = 0
var gaze = [] # which way the walker looks on each step

func move_to(steps):
	trap = null
	var met = arts.ambush(current,steps)
	if met:
		steps = steps.slice(0,met[0]+1)
		trap = met[1]
	var snag = run.siege.trip(current,steps)
	if snag>=0:
		steps = steps.slice(0,snag+1)
		target = null
		ram = ZERO
		art_cell = ZERO
		if trap and snag<met[0]:
			trap = null
	memo.append({cell=current.cell,ap=ap,moved=current.moved,charge=current.charge,facing=current.facing,marks=run.marked.size()})
	current.moved = true
	if gallop(current,steps):
		current.charge = true
	path = [current.cell]+steps
	walk_cycles = GIANT.stride_count(self,current.art,steps.size(),pace()*steps.size(),speed)
	ambience.last_step = -1
	gaze = LIMBS.looks(path.map(func(c):return ground_at(c).x),current.facing,PITCH.x)
	phase = "walk"
	elapsed = 0
	ap -= spent[steps.back()]
	if trap:
		memo = []

# ---- shielding: whoever is struck in melee may raise his shield. Twice the dice, but no blow in return.
var settled = false

func shield_call():
	if settled:
		settled = false
		return false
	var b = target
	if b.guard or b.down or b.bound or b.hp<=0 or not RULES.bears(b) or current.bow and RULES.distance(current.cell,b.cell)>1:
		return false
	size_up(current,b,current.cell)
	if b.evil or hands_off(b) or not run.state.get("shield",true) or not run.lessons.open("guard"):
		if wants_shield(b,current):
			raise(b)
		return false
	ask = {u=b,by=current}
	phase = "shield"
	elapsed = 0
	field.look((pos(current.cell)+pos(b.cell))/2)
	return true

# Chance that the attacker wins the duel, with the shield down and up.
func shield_odds(b,a):
	var ridden = a.charge and b.mm<=32
	var down = RULES.chance(a,b,0,0,0,false,ridden)
	b.guard = true
	var up = RULES.chance(a,b,0,0,0,false,ridden)
	b.guard = false
	return [down,up]

func wants_shield(b,a):
	var p = shield_odds(b,a)
	var harm = RULES.blows(a,b,a.charge and b.mm<=32)*RULES.bite(a,b,false,false)
	var answer_ = (1-p[0])*RULES.blows(b,a,false)*RULES.bite(b,a,false,false)
	var saved = p[0]*harm-p[1]*harm
	return saved*(1.7 if p[0]*harm>=b.hp*.45 or b.hero and b.hp<=1 else 1.0)>answer_*(1.4 if a.hp<=1 else 1.0)

func raise(b):
	b.guard = true
	b.raised = true
	b.brace = false
	say(b,"방패",BLUE)
	foley.play("rattle",-17)

func strike():
	if current.evil:
		marching = false # contact
	if shield_call():
		return
	run.feuds.meet(current,target)
	var extra = 0
	var faction = int(current.evil)
	if can_deploy_side() and (current.serial==0 or current.leader or current.art==1) and not support_used[faction]:
		support_used[faction] = true
		extra = 1
	memo = []
	field.look((pos(current.cell)+pos(target.cell))/2)
	size_up(current,target,current.cell)
	current.sly = false
	result = RULES.open(current,target,extra,roster[team[faction]].f)
	result.step = "duel"
	result.seen = false
	# The rules update cells at contact. Keep the blow on its original mark.
	result.launch = pos(current.cell)
	result.impact = pos(target.cell)
	result.assist = []
	if current.flank and not result.ranged:
		var mate = pincer(current,target,current.cell)
		if mate:
			result.assist.append(mate.serial)
	if not result.ranged:
		for lead in [current,target]:
			if not lead.backed:continue
			for helper in units:
				if helper==lead or helper.hp<=0 or helper.down or helper.evil!=lead.evil:continue
				if RULES.distance(helper.cell,lead.cell)!=1:continue
				if "spear" in helper.traits or "pike" in helper.traits or helper.weapon in ["spear","pike","spear_shield"]:
					result.assist.append(helper.serial)
					break
	turn_to(current,pos(current.cell).x,pos(target.cell).x)
	if not target.down:
		turn_to(target,pos(target.cell).x,pos(current.cell).x)
	ap -= 3
	if not result.ranged and current.charge and "mounted" in current.traits:
		feats.add(current,"ride")
	if not result.ranged and RULES.ridden(current,target):
		say(current,"카발리 차지",GOLD)
		foley.cavalry(current)
	settle_dice()

# The dice are on the table. Whoever loses by little may spend Might, then the
# other may answer; the wound dice get the same chance. Only then the blow lands.
func settle_dice(keep=false):
	while true:
		var who = null
		var n = 99
		if result.step=="duel":
			who = target if result.wins else current
			n = 99 if result.ranged and result.wins else RULES.gap(result)
		else:
			var victim = target if result.wins else current
			who = current if result.wins else target
			if result.hits==0 or result.hits+1==victim.hp:
				n = result.short
		if keep or n>who.m:
			keep = false
			if result.step=="wound":
				break
			result.step = "wound"
			var by = current if result.wins else target
			var at = target if result.wins else current
			var rush = result.wins and not result.ranged and RULES.charged(current,target)
			if (result.wins or not result.ranged) and steeds.choose(by,at,result.ranged,rush):
				result.charge = rush
				steeds.strike(by,at,result)
			else:
				RULES.strike_out(current,target,result)
		elif not who.evil and not hands_off(who) and run.state.get("might",true) and run.lessons.open("hero"):
			ask = {u=who,n=n}
			phase = "might"
			elapsed = 0
			return
		elif worth_might(who,n):
			spend(who,n)
		else:
			keep = true
	RULES.finish(current,target,result)
	phase = "strike"
	elapsed = 0
	swung = false
	if result.ranged:
		foley.wind_up(current)

func worth_might(u,n):
	var foe = target if u==current else current
	var last = u.m==n and u.hp>1
	if result.step=="wound":
		return n==1 and (result.hits+1>=foe.hp or randf()<(.3 if last else .55))
	return n==1 and randf()<(.6 if last else .85) or n==2 and (u.hp<=1 or u.leader) and randf()<.6

func spend(u,n):
	profile.pay(u,n)
	say(u,"권능 -%d"%n,GOLD)
	glow.at_unit(glow.MIGHT,u,.9)
	if result.step=="wound":
		result.hits += 1
		result.short = 99
		result.spent += n
	else:
		RULES.lift(result,n)

func answer(yes):
	if phase=="shield":
		if yes:
			raise(ask.u)
		ask = {}
		settled = true
		strike()
		return
	if phase=="dare":
		deeds.reply(ask.by,ask.u,yes)
		ask = {}
		phase = "ready"
		elapsed = -.4
		rebuild()
		return
	if phase!="might":
		return
	result.seen = true
	if yes:
		spend(ask.u,ask.n)
		sound(preload("res://war_horn.wav"),-9)
	ask = {}
	settle_dice(not yes)

var recent_sound = {}
var next_horn = 0.0
const UI_CLIPS = ["coin.wav","deny.wav","forge.wav","gate.wav","page.wav","reward_select.wav","tap.wav","ui_confirm.wav","ui_select.wav"]

func mix_level(channel):
	if not run.state.get("sound",true):return 0
	if channel=="mix_horn" and not mix_level("mix_battle"):return 0
	return clampi(int(run.state.get(channel,2)),0,2)

func mix_gain(channel):
	var db = [-60.0,-9.0,0.0][mix_level(channel)]
	if channel=="mix_horn":
		db += [-60.0,-9.0,0.0][mix_level("mix_battle")]
	return db-(7 if run.state.get("quiet",false) else 0)

# Oldest within the lowest priority goes first. A boot cannot cut off
# a hit or cue. Keep this pool separate from the weather and score.
func free_voice(priority):
	var candidate = null
	var lowest = priority+1
	for v in voices:
		if not v.playing:return v
		var rank = v.get_meta("rank",1)
		if rank<lowest:
			lowest = rank
			candidate = v
	return candidate

func refresh_levels():
	for v in voices:
		if not v.playing:continue
		var channel = v.get_meta("channel","mix_battle")
		if not mix_level(channel):v.stop()
		else:v.volume_db = v.get_meta("level",-12.0)+mix_gain(channel)
	if not mix_level("mix_battle"):foley.waiting.clear()

func sound(stream,loud=0.0,pitch=1.0,priority=1):
	var file = stream.resource_path.get_file()
	var horn = file=="war_horn.wav" or file.begins_with("horn_")
	var channel = "mix_horn" if horn else ("mix_ui" if file in UI_CLIPS else "mix_battle")
	if "watch_audio/" in stream.resource_path or file.get_basename() in foley.BEYOND:channel = "mix_world"
	if not mix_level(channel):return
	# Suppress repeats without interrupting an audible tail. A new preview
	# may start sooner than a field call, but never on top of one.
	if horn:
		if clock<next_horn and run.screen!="settings":return
		for v in voices:
			if v.playing and v.get_meta("channel","")=="mix_horn":return
	var now = Time.get_ticks_msec()
	if not horn and now-recent_sound.get(stream,-500)<(42 if priority==3 else 85):return
	if channel=="mix_ui":priority = 0
	# Preserve a call or end-of-battle fanfare during a crowded charge.
	elif horn or file in ["victory.wav","defeat.wav"]:priority = 4
	var voice = free_voice(priority)
	if not voice:return
	if horn:
		next_horn = clock+(4.0 if foley.fast() else 2.6)
		loud = minf(loud,-7.0)
	else:recent_sound[stream] = now
	voices.erase(voice)
	voices.append(voice)
	var level = loud + 2.0 # a voice in the middle of the field loses 6 dB to either side
	if channel!="mix_ui" and not horn:
		level += 2.5
	if channel=="mix_ui":
		level -= 4
	elif file in ["war_horn.wav","cavalry_charge.wav","victory.wav","defeat.wav"]:
		level -= 6
	elif "skill_audio/" in stream.resource_path:
		level -= 4
	if priority==3:
		# A mass attack should read as one heavy contact, not a burst of clicks.
		level -= minf(8,4*voices.filter(func(v):return v.playing and v.get_meta("rank",1)==3).size())
		foley.duck = .18
	# Fast combat selects fewer cues. Let their natural release play out.
	if foley.fast() and "skill_audio/" in stream.resource_path:level -= 2
	voice.set_meta("level",level)
	voice.set_meta("channel",channel)
	voice.set_meta("rank",priority)
	voice.stream = stream
	voice.volume_db = level+mix_gain(channel)
	voice.pitch_scale = pitch if horn else pitch*(1.0+.018*sin(clock*37.0))
	var wide = get_viewport_rect().size
	voice.global_position = wide*Vector2(.5+(heard/16.0-.5)*.62 if heard>=0 and channel!="mix_ui" and not horn else .5,.5)
	voice.play()

var tune = ""

# The browser plays music outside Godot: decoded once, mixed with whatever the phone is playing.
func music(name):
	var volume = int(run.state.get("music",2))
	if name+str(volume)==tune or not OS.has_feature("web"):
		return
	tune = name+str(volume)
	JavaScriptBridge.eval("window.bandMusic&&bandMusic('%s',%d)"%[name,volume])

func pick_tune():
	if not run.state.get("music",2) or ambience.local_score(self):
		return ""
	return warband_score()

func warband_score():
	if showcase_index >= 0 and showcase_index < SHOWCASE.size():
		match roster.get(SHOWCASE[showcase_index],{}).get("faction",""):
			"elf","rivendell","lothlorien","mirkwood","doriath": return "05-silver"
			"dwarf","erebor","iron_hills": return "06-basalt"
			"rohan": return "02-riders"
			"mordor","isengard","moria","angmar": return "03-iron"
		return "01-embers"
	if run.screen in ["","deploy","pause","log","sheet"]:
		if outcome:
			return "04-ashes"
		# Moria shares its hall with Erebor. Keep the same cue before the Balrog arrives.
		if run.trial>=0:
			var scenario = run.TRIALS.LIST[run.trial] if run.trial<run.TRIALS.LIST.size() else run.sagas.now()
			if scenario and scenario.has("score"):
				return scenario.score
		if run.active and run.job and run.job.get("boss") in ["balrog","gothmog_balrog"]:
			return "10-khazad-dum"
		# Use the active map, including story, skirmish, siege and boss versions.
		var arena = run.job.get("map","") if run.active and run.job else land.arena_id
		if arena in ["helms_deep","hornburg"]:return "08-refuge"
		# Use the stage number, not a random roll on every frame or a live unit count.
		# The middle fight of each five-stage chapter keeps the regional theme.
		if run.active and run.job and run.job.has("n"):
			match int(run.job.n)%5:
				1,4: return "08-refuge"
				2,0: return "10-khazad-dum"
		if run.trial>=0:
			match arena:
				"amon_sul","dale","lothlorien","erebor": return "08-refuge"
				"black_gate","gondolin","isengard","mirkwood": return "10-khazad-dum"
		if run.trial>=0 and land.arena_id in ["barad_dur","pelennor"]:
			return "07-muster"
		if run.trial>=0 or (run.active and run.boss):
			return "03-iron"
		if run.active and run.job:
			match run.job.map:
				"erebor","erebor_hall","dale": return "06-basalt"
				"lothlorien","mirkwood","gondolin": return "05-silver"
				"pelennor": return "07-muster"
				_: return "03-iron"
		if run.faction==0:
			return "07-muster"
		if run.faction>=0:
			return "02-riders" if run.faction<=1 else "03-iron"
	match run.screen:
		"title","settings": return "08-refuge"
		"new","hire","camp","member","bonds","gear","council","oaths","relics","plays", \
		"map","route","stop","perk","signets": return "09-bag-end"
		"online":
			if online.phase!="battle":return "09-bag-end"
			return "08-refuge" if online.rules.arena==2 else "10-khazad-dum"
		"reward","finale","over","rally": return "04-ashes"
		"trial_menu","saga_menu": return "03-iron"
	return "01-embers"

func note(text):
	message = text
	timer = 2.15

func halted(): return outcome!="" or run.screen=="deploy"

func check_end():
	if run.siege.on:
		run.siege.check()
		return
	if run.active:
		run.check()
		return
	if run.sagas.now():
		if not outcome:
			run.sagas.check()
	elif units.all(func(u): return u.hp<=0 or not u.evil):
		outcome = "승리"
	elif units.all(func(u): return u.hp<=0 or u.evil):
		outcome = "패배"
	if outcome and run.trial>=0:
		run.record_trial()

# Worth of striking a target from here: expected wounds and kills against what comes back.
func appraise(u):
	var shoot = current.bow and RULES.distance(current.cell,u.cell)>1
	size_up(current,u,current.cell)
	current.high = 0
	current.flank = 0
	var win = RULES.chance(current,u,0,0,0,shoot,RULES.charged(current,u))
	var rush = not shoot and RULES.charged(current,u)
	var bite = RULES.bite(current,u,shoot,rush)*maxi(1,profile.top("blow",current,u,shoot))
	var swings = float(RULES.shots(current) if shoot else RULES.blows(current,u,rush))
	var dealt = win*minf(u.hp,swings*bite)
	var kill = win*(1-pow(1-minf(bite,1),swings)) if u.hp<=1 else (win*pow(minf(bite,1),u.hp) if swings>=u.hp else 0.0)
	var back = 0.0
	if not shoot and not u.guard and not u.down:
		var sting = RULES.bite(u,current,false,false)
		back = (1-win)*minf(current.hp,u.a*sting)
	var rank = 1.6 if u.hero or u.leader else 1.0
	if steeds.rides(u): # a rider can be brought down even where his armour holds
		dealt = maxf(dealt,win*steeds.odds(current,u,shoot,rush)*(.8 if u.hero else .4))
	return {value=(dealt*5+kill*9)*rank-back*(5 if current.hero else 3),win=win,bite=bite}

# Sets the target `current` would rather go for and returns the walk that brings him there.
func single_out(order,nerve,foes):
	var best = INF
	var best_path = []
	target = null
	# What a tile is worth whoever is struck from it: worked out once, not again for every enemy.
	var stands = []
	var siege = run.siege.on
	var ours = not current.evil
	# Break a tie between attack positions. Don't abandon a guard assignment,
	# step into a telegraphed hit, or waste an attack to get to the litter.
	var aid = run.RESCUE.mark(run) if ours and order=="free" and not run.aims.task else null
	for c in paths:
		var score = spent[c]*.7+run.aims.lure(c,current)+7*int(omens.hot(c))
		if siege and ours:
			score += run.siege.risk(c,current,nerve)
		if c in land.fires:
			score += 12
		if run.active and ours:
			if c in run.warning:
				score += 70 if current.hp<2 else 14
			if run.boss:
				score += run.lords.lure(c,current)
		var free = spent[c]+3<=ap
		if aid and c==aid.at and free and c not in run.warning and c not in land.fires and not omens.hot(c):
			score -= 3 if aid.rank>=1000 else 1
		stands.append([c,c.x-(c.y-(c.y&1))/2,c.y,reach_at(c),score+(0 if free else 10),free,siege and run.siege.high(c),2*int(c in land.woods),c in land.hills])
	for u in units:
		if u.hp<=0 or u.evil==current.evil or deeds.barred(current,u):
			continue
		var prize = u.hp*0.4
		if run.active and run.job.mission=="commander" and u.leader and not current.evil:
			prize -= 26 if current.bow else 10
		if run.sagas.now() and u.id in run.sagas.now().lose:
			prize -= 2
		prize += run.aims.prize(u)+70*int(run.lords.sealed(u))
		match order:
			"weak": prize += u.hp*4+u.d
			"strong": prize -= 12*int(u.hero)+8*int(u.mm>=50)+u.f
			"hold": prize += 60*int(RULES.distance(current.cell,u.cell)>current.reach+3)
		var near = RULES.distance(current.cell,u.cell)<=reach_at(ZERO)+ap-3 or RULES.distance(current.cell,u.cell)<=current.reach
		var worth = appraise(u) if near else null
		var q = u.cell.x-(u.cell.y-(u.cell.y&1))/2
		var y = u.cell.y
		var commanded = run.aims.order_bonus(current,u)
		var low = siege and not run.siege.high(u.cell)
		var flat = u.cell not in land.hills
		for e in stands:
			var a = e[1]-q
			var b = e[2]-y
			var d = maxi(absi(a),maxi(absi(b),absi(a+b)))
			var far = e[3]
			var score = e[4]+prize+maxi(0,d-far)*20
			if low and e[6]:
				score -= 4
			if e[5] and worth and d<=far:
				var c = e[0]
				score -= worth.value
				# Prioritise a legal attack, never chase an unreachable mark
				# or trade a safe tile for a lethal boss telegraph.
				if commanded and c not in run.warning and c not in land.fires and not omens.hot(c) and (d==1 or sees(c,u)):
					score -= commanded
				if d==1:
					# A stand that closes the ring doubles every blow.
					if not u.caught and exits(u.cell,c,current).is_empty():
						score -= 9*worth.win*worth.bite*current.a
					if pincer(current,u,c):
						score -= 5*worth.bite+2*(1-worth.win)
				elif d>1:
					for v in foes:
						if RULES.distance(c,v.cell)<=2:
							score += 5
				score -= e[7]+2.5*int(e[8] and flat)
			if score<best and d>1 and d<=far and not sees(e[0],u):
				score += 40
			if score<best:
				best = score
				target = u
				best_path = paths[e[0]]
	return best_path

# In reach once he stands there, with points left for the blow.
func at_hand(stand):
	return target and (spent[stand]+3<=ap and RULES.distance(stand,target.cell)<=reach_at(stand) and (RULES.distance(stand,target.cell)<2 or sees(stand,target)))

func decide():
	if marching and not current.evil:
		march_on()
		return
	if magic.think(current):
		return
	if run.siege.on and current.evil and not current.bound:
		var way = run.siege.dash(current)
		if way:
			target = null
			move_to(way)
			return
	if run.sagas.now() and not current.moved:
		var way = run.sagas.steer(current)
		if way:
			target = null
			move_to(way)
			return
	run.aims.brief(current)
	var errand = run.aims.steer(current)
	if errand:
		target = null
		move_to(errand)
		return
	art_cell = ZERO
	var foes = units.filter(func(v):return v.hp>0 and v.evil!=current.evil)
	var keen = valor.can_act(current) and (not current.evil or cycle>1) and deeds.taste(current,"own")>=0
	var order = run.order(current) if run.active and not current.evil else "free"
	var nerve = run.siege.nerve() if run.siege.on and not current.evil else 0
	var best_path = single_out(order,nerve,foes)
	var stand = best_path.back() if best_path else current.cell
	var ready = at_hand(stand)
	var goal = target.cell if target else current.cell
	if not ready and run.siege.on:
		target = null
		if current.evil:
			var way = run.siege.advance(current)
			best_path = way[0]
			var stop = best_path.back() if best_path else current.cell
			if way[1]!=ZERO and spent[stop]+3<=ap and not current.bound:
				ram = way[1]
				if not best_path:
					var c = ram
					ram = ZERO
					run.siege.batter(current,c)
					return
		else:
			best_path = run.siege.post(current)
	elif not ready:
		if order=="hold":
			goal = current.cell
		elif order=="guard":
			var lords = units.filter(func(v):return v.hp>0 and v.hero and not v.evil and v!=current)
			if lords:
				lords.sort_custom(func(a,b):return RULES.distance(a.cell,current.cell)<RULES.distance(b.cell,current.cell))
				goal = lords[0].cell
		elif run.aims.goal(current)!=ZERO:
			goal = run.aims.goal(current)
		# Walk around obstacles instead of toward them.
		var way = land.field(goal,current)
		var near = way.get(current.cell,999)
		best_path = []
		var wary = current.evil and mass()
		var steady_ = near+(lonely(current.cell) if wary else 0.0)
		for c in paths:
			var d = way.get(c,999)+4*int(omens.hot(c))+((70 if current.hp<2 else 3) if run.active and c in run.warning and not current.evil else 0)
			if wary:
				# No one walks alone into reach of several blades: the line closes up first.
				d += lonely(c)
				if d<steady_:
					steady_ = d
					best_path = paths[c]
			elif d<near:
				near = d
				best_path = paths[c]
		if wary:
			current.held = 0 if best_path else current.held+1
		target = null
	if not current.evil and feats.think(current):
		target = null
		elapsed = -.7
		return
	if keen:
		var helps = current.act.select.split(":")[0] in ["ally","foe"]
		if helps or target:
			var list = valor.subjects(current)
			if list and (not helps or list.size()>=mini(1 if deeds.taste(current,"own")>0 else 2,int(current.act.limit))):
				# Let the commander finish the gesture before continuing.
				# Re-evaluate movement and targets with the act's new stats.
				use_feat()
				elapsed = -.24
				return
	if deeds.favour(current,target if ready else null,not best_path.is_empty()):
		elapsed = -.3
		return
	# A weapon art when it promises more than the plain blow.
	var blow = appraise(target).value if ready else 0.0
	if ready:blow += .25*run.aims.order_bonus(current,target)
	var art = arts.best(current,blow) if order!="hold" or ready else {cell=ZERO}
	if art.cell!=ZERO:
		target = null
		if art.stand!=current.cell:
			var walk = paths[art.stand]
			art_cell = art.cell
			move_to(walk)
		else:
			arts.use(current,art.cell)
		return
	if not current.evil and cries.think(current):
		elapsed = -.5
		return
	if ready and deeds.think(current,target,not best_path.is_empty()):
		elapsed = -.3
		return
	deeds.plan(current)
	if best_path.size()>0:
		move_to(best_path)
	elif target:
		strike()
	else:
		if not arts.take_aim(current):
			current.guard = ap>=2 and not current.bound
		next_turn()

# ---- the enemy advances as a line. Two rounds of waiting are enough, and nobody waits while arrows fall.
func mass():
	if run.siege.on or run.sagas.now() or current.bow or current.held>=2 or run.active and run.job.mission in ["survive","hold","rescue","breakthrough"]:
		return false
	return units.filter(func(v):return v.hp>0 and not v.evil and v.bow).size()<=3

func lonely(c):
	var blades = 0
	var mates = 0
	for v in units:
		if v.hp<=0 or v==current:
			continue
		var d = RULES.distance(v.cell,c)
		if v.evil:
			mates += int(d<=2)
		elif not v.down and d<=maxi(2,int(v.budget)-3+1):
			blades += 1
	return 1.3*maxi(0,blades-1-mates)

func can_zoom():
	if raiding():return false
	return run.screen in ["","deploy"] and not outcome and side<0 and showcase_index<0

func update_view():
	hud.measure(field.orient(get_viewport_rect().size))
	hud.transform = field.layout
	transform = field.layout if showcase_index>=0 else field.layout*jolt()*field.camera

# Shake and punch move only the battlefield. The HUD and touch mapping stay put.
func jolt():
	var offset = (kick*cos((clock-kick_at)*46)*1.25+Vector2(sin(clock*91),cos(clock*77))*.4)*shake
	var zoom = 1.0+.045*punch*punch
	return Transform2D(0,Vector2.ONE*zoom,0,offset.round()+punch_at*(1-zoom))

func settle(delta):
	shake = 0.0 if shake<.4 else shake*exp(-delta*11)
	punch = maxf(0,punch-delta*3.2)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and field:
		field.cancel()

const HIT = 0.56
const PACE = 0.19

var rushing = false

func playable():
	return phase=="ready" and not current.evil and not hands_off() and not outcome

# Everything is left to the machine, or just this one fighter for the turn he is taking.
func hands_off(u=null):
	return auto or (u==null or is_same(u,current)) and bool(current.get("auto",false))

# ---- the advance: one order for all who are still too far off to strike.
# Each walks up on his own when his turn comes, without spending Might, Will or spirit, until somebody has an enemy in reach.
var marching = false
var march_key = ""
var march_free = false

func reaches(u=current):
	var was = route
	var near = units.any(func(v):return v.hp>0 and v.evil and not deeds.barred(u,v) and cost_to(v)+3<=ap)
	route = was
	return near

func can_march():
	if not playable() or run.siege.on or target or focus!=ZERO:
		return false
	var key = "%d/%d/%d/%s"%[cycle,index,ap,current.cell]
	if key!=march_key:
		march_key = key
		march_free = ap>=2 and not current.bound and units.any(func(v):return v.hp>0 and v.evil) and not reaches() and not march_way().is_empty()
	return march_free

func march():
	marching = true
	current.auto = true
	clear_selection()
	elapsed = 0

# As near as he can come without standing where an enemy could strike him next. No such step: the player takes over.
func march_way():
	run.aims.brief(current)
	var goal = run.aims.goal(current) if run.active else ZERO
	if goal==ZERO:
		var near = null
		for v in units:
			if v.hp>0 and v.evil and (not near or RULES.distance(v.cell,current.cell)<RULES.distance(near.cell,current.cell)):
				near = v
		goal = near.cell
	var peril = {}
	for v in units:
		if v.hp>0 and v.evil:
			peril.merge(strike_zone(v))
	var way = land.field(goal,current)
	var least = way.get(current.cell,999)
	var best = []
	for c in paths:
		if way.get(c,999)<least and c not in peril and c not in land.fires and not omens.hot(c) and not (run.active and c in run.warning):
			least = way.get(c,999)
			best = paths[c]
	return best

func march_on():
	var best = march_way()
	if best:
		target = null
		move_to(best)
	else:
		halt()

func halt():
	if marching:
		marching = false
		if not current.evil and not auto:
			current.auto = false

# All he has slain, earlier battles included.
func slain(u):
	var before = int(u.member.get("kills",0)) if u.get("member") is Dictionary else 0
	return before+(0 if u.get("settled",false) else int(u.get("kills",0)))

# One turn only: at once if it is his, otherwise when it comes.
func entrust(u):
	u.auto = not u.get("auto",false)
	if is_same(u,current) and phase=="ready":
		clear_selection()
		elapsed = 0
	sound(preload("res://ui_select.wav"),-8)

# Lost health stays pale for a moment, then drains.
func tick_bars(delta):
	for u in units:
		if u.trail>u.hp:
			u.trail = maxf(u.hp,u.trail-delta*(0.0 if clock-u.hit_at<.4 else 3.5))
		else:
			u.trail = u.hp

# Nobody waits long for a walk he has no part in.
func pace(): return stride_time()*(.62 if marching and not current.evil else (.74 if current.evil and not run.siege.on else 1.0))

func stride_time():
	if GIANT.flies(self,current.art):
		# Even a one-cell hop needs time to take off and settle.
		return maxf(.18,.62/maxi(1,path.size()-1))
	if current.id==GIANT.WATCHER:return .23
	if heavy(current.art):return .244
	if mounted(current.art):return .145 if current.charge else .17
	if current.kit in ["wolf","spider"]:return .166
	return PACE

# ---- how often each layer is painted
# Painting is what costs time on a phone. A layer that stands still is painted less often; the camera moves the layers
# whole, so scrolling and shaking stay smooth whatever is decided here.
var painted = {hud=-9.0,ground=-9.0,units=-9.0} # when each was painted last
var scene_was = []
var beat = 0
var touched = 0 # how many events have come in
var stirred = 0.0 # the last time a finger did something, or the picture changed altogether

func repaint():
	var scene = [run.screen,phase,current.serial if current else -1,outcome,side,showcase_index,focus,run.siege.wave]
	var fresh = scene!=scene_was
	scene_was = scene
	if fresh and run.screen: stirred = clock
	var menu = run.screen!="" and run.screen!="deploy" or showcase_index>=0 or side>=0
	var lively = hud.touch!=null or clock-stirred<.8 or clock-hud.wiped<2.6 or outcome!="" or run.screen=="online"
	if menu and clock-hud.menu.road.began<4.2:
		lively = true # an act is opening
	var calm = phase=="ready" and not lively and floats.is_empty() and dice.live.is_empty() and freeze<=0 and glow.live.is_empty() and glow.rings.is_empty() and not run.scenes.playing() and glow.blink<=0
	# Counted in frames, so that a slow phone gains as much as a fast one; after a long gap everything is due.
	beat += 1
	var due = func(layer,every,turn):return fresh or clock-painted[layer]>.13 or beat%every==turn
	if lively or due.call("hud",3 if menu else 2,0):
		painted.hud = clock
		hud.queue_redraw()
	if due.call("ground",2,1): # never in the same frame as the HUD
		painted.ground = clock
		ground.queue_redraw()
	if not calm or due.call("units",2,1):
		painted.units = clock
		queue_redraw()

func _process(delta):
	heard = float(current.cell.x) if current and phase=="walk" else -1.0
	if raiding():
		clock+=delta
		update_view()
		foley.update(delta)
		music(pick_tune())
		raid.step(self,delta*speed)
		hud.queue_redraw()
		return
	if arrival.id:
		music(pick_tune())
		arrival.step(self,delta)
		return
	if run.screen=="online":online.tick(delta)
	ambience.update(self,delta)
	foley.update(delta)
	clock += delta
	settle(delta)
	glow.settle(delta)
	field.glide(delta)
	director.step(delta)
	tick_bars(delta)
	update_view()
	repaint()
	if threat_line and phase=="ready":
		count_threat()
	if phase=="ready" and not outcome and not run.screen and not current.evil and not hands_off():
		guess()
	flash.queue_redraw()
	music(pick_tune())
	if auto and run.siege.on and run.screen=="deploy" and run.siege.wave>1 and clock-run.siege.since>.8:
		run.siege.steward()
		run.fight()
		return
	if run.screen or outcome or side>=0 or showcase_index>=0:
		return
	timer -= delta
	if clock-faced>.1:
		faced = clock
		face_foes()
	if field.held>.45 and not field.dragged and playable():
		var who = occupant(cell_at(field.board_point(field.start)))
		if who and not hud.covers(field.start):
			field.dragged = true
			field.ordering = false
			hud.touch = null
			hud.back = ""
			hud.sheet = who
			run.screen = "sheet"
			return
	# Holding the screen hurries the enemy along.
	rushing = field.held>.28 and field.down() and not playable()
	var step = delta*speed*(.32 if drag>0 else (4.0 if rushing else 1.0))
	if elapsed<CONTACT and ((phase=="strike" and result.ranged and current.get("javelin",false)) or (phase=="art" and arts.sentry and arts.sentry.get("javelin",false))):
		step = JAVELIN.advance(delta,step,elapsed,LOOSE,CONTACT)
	drag -= delta
	var held = minf(freeze,delta*speed*(4.0 if rushing else 1.0))
	freeze -= held
	elapsed += step*(1.0-held/(delta*speed*(4.0 if rushing else 1.0))) if delta>0 else 0.0
	match phase:
		"ready":
			if (current.evil or hands_off()) and elapsed>(.16 if marching else (.3 if current.evil else .47)):
				decide()
			elif fuse>0 and not current.evil and not field.down():
				fuse -= delta*speed
				if fuse<=0:
					next_turn()
		"walk":
			if elapsed>=pace()*(path.size()-1):
				current.cell = path.back()
				if gaze:
					current.facing = gaze.back()
				faced = -9.0
				if not "flying" in current.traits:
					for c in path.slice(1):
						if c in land.fires:
							memo = []
							arts.scorch(current)
				if current.hp<=0:
					check_end()
					if not halted():
						next_turn()
					return
				if run.siege.on and current.evil:
					if current.cell in run.siege.works and run.siege.trip(current,[current.cell])==0:
						run.siege.spring(current)
						return
					if current.cell.x==0:
						run.siege.plunder(current)
						check_end()
						if not halted():
							next_turn()
						return
					if ram!=ZERO:
						var c = ram
						ram = ZERO
						run.siege.batter(current,c)
						return
				if trap:
					arts.meet(trap,current)
					trap = null
					art_cell = ZERO
					return
				if art_cell!=ZERO:
					var c = art_cell
					art_cell = ZERO
					rebuild()
					if arts.cells(current).get(c,ZERO)==current.cell:
						arts.use(current,c)
						return
				if run.active:
					run.depot.trigger(current)
					run.sites.visit(current)
					run.realms.visit(current)
					run.check()
					if current.hp<=0 or (target and target.hp<=0):
						if not halted():next_turn()
						return
					if memo and memo.back().marks!=run.marked.size():
						memo = [] # a captured point cannot be handed back
					if halted():
						return
				elif run.sagas.now():
					check_end()
					if halted():
						return
				if target:
					strike()
				elif hands_off() or current.evil:
					arts.take_aim(current)
					next_turn()
				else:
					# A last step can still be taken back for a moment.
					fuse = 1.4 if ap==0 and not feat_ready(current) else 0.0
					phase = "ready"
					clear_selection()
					rebuild()
		"dare":
			if hands_off(ask.u):
				answer(ask.u.f>=ask.by.f-1)
		"might":
			if hands_off(ask.u):
				answer(worth_might(ask.u,ask.n))
		"shield":
			if hands_off(ask.u):
				answer(wants_shield(ask.u,ask.by))
		"art":
			arts.settle(elapsed)
			if elapsed>.62:
				arts.sentry = null
				check_end()
				if halted():
					return
				if current.hp<=0 or arts.over or ap<=0:
					next_turn()
				else:
					phase = "ready"
					clear_selection()
					rebuild()
		"strike":
			if not swung and elapsed>=(release_time(current) if result.ranged else CONTACT-CUES.lead(current.id)):
				swung = true
				if result.ranged:
					foley.release(current)
				else:
					foley.swing(current)
			if elapsed>=CONTACT:
				contact()
		"hit":
			if elapsed>HIT:
				if target.raised:
					target.raised = false
					target.guard = false
				check_end()
				if halted():
					return
				var won = target.hp<=0 and not result.counter
				var shots = result.ranged and current.volley>0
				if won and current.chain>0:
					deeds.hasten(units.filter(func(u):return u.serial in result.assist))
				if current.hp>0 and (current.again>0 or shots or won and current.chain>0 and not current.spree):
					if shots and current.again<=0:
						current.volley -= 1
					elif current.again>0:
						current.again -= 1
					else:
						current.spree = true
						say(current,"추가 공격",GOLD)
					ap = maxi(ap,maxi(3+int(won)*2,int(current.get("surge",0))))
					current.surge = 0
					phase = "ready"
					clear_selection()
					rebuild()
				elif not outcome and run.plays.slip(current):
					phase = "ready"
					clear_selection()
					rebuild()
				else:
					next_turn()

# One place where a blow lands: wounds, hit stop, shake, sound and the report.
func contact():
	phase = "hit"
	elapsed = 0
	var striker = target if result.counter else current
	var victim = current if result.counter else target
	heard = float(victim.cell.x)
	var big = STRIKES.heavy(striker) or current.charge
	victim.hp = maxi(0,victim.hp-result.damage)
	victim.hit_at = clock
	victim.push = pos(striker.cell).direction_to(pos(victim.cell))
	# Capture the contact point before shove() changes the board cell.
	victim.recoil = Vector2.ZERO
	if result.counter and not result.ranged:
		victim.recoil = (pos(striker.cell)-pos(victim.cell))*attack_step(victim,CONTACT)
	var dead = victim.hp==0
	if dead:
		striker.kills += 1
		arts.stir(striker.evil,1+int("reap" in striker.perks))
		victim.died = clock
		run.RESCUE.fallen(run,victim)
		foley.expect_landing(victim)
		valor.undo(victim)
		deeds.ended(striker,victim)
		legion.fall(victim)
		if striker.hunt or RULES.marked(striker,victim,"killMight"):
			striker.m = mini(striker.m+1,int(striker.m0))
			say(striker,"권능 +1",GOLD)
		run.feuds.ended(striker,victim)
		if run.active:
			run.felled(striker,victim,result)
	if run.active:
		run.plays.held(striker,victim,result)
	if result.damage and not result.ranged:
		if RULES.marked(striker,victim,"leech"):
			striker.hp = mini(int(striker.w),striker.hp+1)
			say(striker,"+1",GREEN)
		if RULES.marked(striker,victim,"leechWill"):
			striker.will += 1
	if current.charge and not result.ranged and not result.counter:
		glow.at_unit(glow.RUSH,current,1.15)
	if result.missed and result.ranged and not current.get("javelin",false) and not current.toss and not STRIKES.breath(current):
		glow.scar(target.cell,"arrow")
	if dead and striker.hero and not result.ranged:
		glow.at_cell(glow.FINISH,victim.cell,1.3 if big else 1.0)
		glow.flash(Color("fff0c0"),.16)
	if result.damage and big:
		glow.scar(victim.cell,"crack")
	if stamp in ["smash","pin"] and not result.counter and not result.missed and not dead:
		if stamp=="pin" or victim.mm>=60 or "mounted" in victim.traits:
			victim.stun = true
			victim.brace = false
			say(victim,"기절" if stamp=="smash" else "제압",RED)
		else:
			topple(victim)
	stamp = ""
	arts.calm_down(current)
	for t in result.tells:
		say(t[0],t[1],GOLD)
	for t in result.throws:
		dice.cast(t[0],t[1],t[2],t[3],t[4])
	if result.throws: # time to see how they fall
		elapsed -= .3
	if result.rose:
		rise(target)
		say(target,"기립",GOLD)
	if result.charge and RULES.ridden(current,victim):
		glow.scar(victim.cell,"crack")
		glow.at_unit(glow.QUAKE,victim,1.2)
		punch = 1.0
		punch_at = field.camera*pos(victim.cell)
		topple(victim)
	if result.get("steed",false) and result.hits>0 and victim.hp>0 and "mounted" in victim.traits:
		steeds.unhorse(victim,striker)
	if not result.missed:
		profile.won(striker,victim,result)
		feats.struck(striker,victim,result)
	if dead:
		profile.fell(victim)
	elif result.damage:
		profile.hurt(victim)
	victim.slide = {}
	if not result.ranged and not dead:
		striker.won += 1
		victim.lost += 1
		# The loser gives ground unless he braces, is far larger, or has nowhere to go.
		if not victim.guard and not victim.down and victim.hold<=0 and not profile.stands(victim) and (victim.mm<50 or striker.mm>=50 or current.charge):
			if not shove(victim,striker,1+int(RULES.marked(striker,victim,"push")>0)) and victim.caught:
				say(victim,"포위",RED)
		if victim.riposte>0 and RULES.pierces(RULES.wound(victim.riposte,striker.d)):
			hurt(striker,victim,1)
	history.push_front("%s > %s   %s"%[current.name,target.name,result.log])
	history = history.slice(0,10)
	if result.block:
		arts.stir(target.evil) # a blow turned aside lifts the whole side
	struck_at = clock
	freeze = STRIKES.stop(result,victim,big,striker.mm)
	kick_at = clock
	# How far the dead are thrown: by the weight of the blow against the weight of the man.
	victim.fling = 1.0+.55*int(big)+.7*int(current.charge and striker==current)+.35*mini(result.damage-1,3)+.6*int(striker.mm>=60 and victim.mm<50)
	if result.damage and (big or striker.mm>=50) and not result.ranged:
		tremor = {at=clock,from=pos(victim.cell),cell=victim.cell,size=1.6 if striker.mm>=60 else 1.0}
	flash_until = clock+.065 if run.state.get("flash",true) else -1.0
	if run.state.get("shake",true):
		shake = STRIKES.quake(result,victim,big)
		kick = victim.push
		if dead or result.damage>1:
			punch = 1.0
			punch_at = field.camera*pos(victim.cell)
			if striker==current and not current.evil or victim.leader:
				Input.vibrate_handheld(48 if dead and big else 30)
		elif result.damage or result.block:
			Input.vibrate_handheld(14)
	if dead and not units.any(func(u):return u.hp>0 and u.evil==victim.evil and (u.leader or not victim.leader)):
		drag = .75
	elif dead and (victim.hero or victim.mm>=60):
		drag = .34
	if current.id==GIANT.WATCHER:
		sound(ambience.SPLASH,-2)
	foley.blow(striker,victim,result,big,dead)
	note("%s\n%s"%[result.verb,"처치" if dead else ("피해 %d"%result.damage if result.damage else "피해 없음")])

func label(text,x,y,size=24,color=PALE,width=0):
	draw_string(FONT,Vector2(x,y),str(text),HORIZONTAL_ALIGNMENT_CENTER if width else HORIZONTAL_ALIGNMENT_LEFT,width if width else -1,size,color)

func panel(rect,edge=Color("685d4b"),fill=INK):
	draw_rect(rect,fill)
	draw_rect(rect,Color(edge,.86),false,1.5)

func choose(i):
	side = i
	page = 0
	choices.clear()
	for id in roster:
		if roster[id].side==units[side].side and id!=units[side].id:
			choices.append(id)

func hex(c,tint,alpha,border,width=1.0):
	ground.hex(pos(c),tint,alpha,border,width)

var view_box = Rect2() # how the map picture lies on the board
var view_shade = Color.WHITE
var view_picture

func paint_ground(on):
	var picture = run.map if run.active or run.faction>=0 else MAPS[arena]
	var wide = maxf(hud.R-hud.L,(hud.B-hud.T)*picture.get_width()/picture.get_height())
	wide /= minf(field.magnification,1.0)
	var tall = wide*picture.get_height()/picture.get_width()
	var shade = Color(.87,.89,.96) if (run.active or run.faction>=0) and picture!=run.COURT else Color(.70,.72,.78)
	if run.trial>=0:
		shade = Color(.79,.81,.88)
	var box = Rect2(640-wide/2,360-tall/2,wide,tall)
	view_box = box
	view_shade = shade
	view_picture = picture
	on.draw_texture_rect(picture,box,false,shade)
	on.draw_texture_rect(glow.DARK,box.intersection(field.camera.affine_inverse()*Rect2(hud.L,hud.T,hud.R-hud.L,hud.B-hud.T)),false)

var grid = []
var grid_key = []

func paint_tiles():
	var key = [land.blocks.size(),land.hills.size(),run.siege.on,run.siege.wave,int(clock),cells.size()]
	if key!=grid_key: # where the bare tiles lie, worked out once a second
		grid_key = key
		grid.clear()
		for c in cells:
			if c not in land.blocks:
				grid.append(Rect2(pos(c)-ground.SIZE/2,ground.SIZE))
	ground.lattice(grid,Color(PALE,.075))
	if run.active:
		if run.marked and run.job.mission in ["hold","rescue","escort"]:
			var state = run.control(true)
			var rim = BLUE if state.change>0 else (RED if state.theirs else GOLD)
			for c in RULES.neighbours(run.marked[0]):
				if c in cells and c not in land.blocks:
					hex(c,rim,.12,.64,1.5)
		for c in run.marked:
			hex(c,GOLD,.22,.84,2)
		for c in run.warning:
			if c in cells:
				hex(c,RED,.42,.96,3)
	if run.siege.on:
		run.siege.paint()
	if run.screen in ["","deploy"] and (run.active or run.faction>=0):
		var who = inspect if inspect else current
		var lord = legion.lead(who)
		if lord:
			for u in [lord]+legion.band(lord):
				if u!=current:
					hex(u.cell,GOLD if not u.evil else RED,.05,.62 if u==lord else .4,2 if u==lord else 1.5)
	if run.active and run.screen in ["deploy",""] and not outcome:
		preload("res://bonds.gd").links(self,inspect if inspect else current)
	if run.screen=="deploy" and not run.siege.placing:
		for c in cells:
			if c.x<=run.edge() and c!=run.cart and c not in land.blocks:
				hex(c,BLUE,.08,.36)
	if hud.deed=="epic" and phase=="ready" and feats.known(current): # whom the great deed will reach
		var tale = feats.info(current.id)
		for u in feats.targets(current):
			hex(u.cell,RED if u.evil else GREEN,.3+.08*sin(clock*5),.9,2)
		if tale[3]=="dash":
			for c in feats.lane(current,tale[4])[0]:
				hex(c,GOLD,.22,.7,1.5)
	if run.screen!="deploy" and phase == "ready" and not current.evil and not hands_off():
		for c in paths:
			var tint = GREEN if spent[c]<=ap-3 else PALE
			var loud = 2.4
			hex(c,tint,(.035 if tint==GREEN else .008)*loud,.055*loud)
		for c in danger:
			if c not in land.blocks:
				hex(c,RED,.085,.16)
		if show_threat:
			for c in threat:
				if c not in land.blocks:
					hex(c,RED,.14+.05*mini(threat[c],5),.16)
		paint_plans()
		for c in route:
			hex(c,GOLD,0.13,0.5,2)
		if using or spell:
			paint_aim()
		if arting:
			var open = arts.cells(current)
			for c in open:
				hex(c,GOLD,.24 if c==focus else .10,1 if c==focus else .7,3 if c==focus else 2)
				if c==focus and open[c]!=current.cell:
					hex(open[c],GOLD,.14,.7,2)
		for u in units:
			if u.hp>0 and u.evil and RULES.distance(u.cell,current.cell)<=reach_at(current.cell) and ap>=3 and sees(current.cell,u):
				hex(u.cell,RED,.30 if intent==1 else .12,1 if intent==1 else .62,3 if intent==1 else 2)
		if target:
			hex(target.cell,RED,.2,1,3)
	if run.active and run.screen=="":
		for c in run.arrivals():
			hex(c,RED,.10+.06*sin(clock*4),.55,2)
	omens.ground()
	if run.active:
		run.sites.ground()
		run.realms.ground()
		run.scenes.ground()
		run.hosts.ground()
		run.shade.ground()
		run.lords.ground()
		run.RESCUE.ground(run)
		var priority = run.aims.priority()
		if priority:hex(priority.cell,Color("ffad40"),.28+.08*sin(clock*5),1,3)
	if run.sagas.now() and run.screen=="":
		for w in run.sagas.coming():
			for c in run.sagas.doors(w):
				hex(c,RED if w[1] else BLUE,.12+.06*sin(clock*4),.6,2)
		if run.sagas.now().win[0]=="reach":
			for y in BOARD.y:
				if Vector2i(16,y) not in land.blocks:
					hex(Vector2i(16,y),GREEN,.10+.05*sin(clock*3),.45,2)
	if phase!="walk":
		hex(current.cell,GOLD,.1+.045*sin(clock*4),.88,2)
		var near_to_heart = run.fellows.partner(current)
		if near_to_heart and near_to_heart.hp>0:
			hex(near_to_heart.cell,GREEN,.05,.6,2)
	if run.screen=="deploy" and dragging and focus in cells:
		hex(focus,GOLD if focus.x<=run.edge() and focus not in land.blocks else RED,.35,1,3)

func cart_travel():
	return clampf((clock-run.cart_departed)*clampf(speed,1,2)/.65,0,1)

func cart_path():
	if run.screen or outcome or cart_travel()<1:return
	var f = run.control(true)
	for i in range(1,f.change+1):
		var tile = run.cart+Vector2i(i,0)
		var p = pos(tile)+Vector2(-PITCH.x*.37 if occupant(tile) else 0,18)
		var tint = BLUE if f.preview else GOLD
		for j in 2 if i==f.change else 1:
			var at = (p+Vector2(-6+j*10,0)).round()
			for k in range(-3,4):
				draw_rect(Rect2(at+Vector2(-abs(k)*2,k*2),Vector2(6,3)),Color("181715"))
				draw_rect(Rect2(at+Vector2(1-abs(k)*2,k*2),Vector2(4,2)),tint)

func draw_prop(c):
	var p = pos(c)
	var tint = Color.WHITE
	if run.job.mission=="escort":
		var t = cart_travel()
		if t<1:
			var along = smoothstep(0,1,t)
			p = pos(run.cart_from).lerp(p,along)
			p.y -= roundf(absf(sin(along*PI*6))*3)
			for i in 4:
				var age = fposmod(t*3+i*.25,1)
				draw_rect(Rect2((p+Vector2(-22-age*24,14-age*age*12)).round(),Vector2(5,3)),Color(GOLD,.5*(1-age)*sin(PI*t)))
		if occupant(c):
			p += Vector2(-32,-10)*smoothstep(.72,1,t)
			tint.a = 1-.23*smoothstep(.72,1,t)
	elif occupant(c):return
	ellipse(p+Vector2(0,12),34,.34)
	draw_texture_rect_region(run.PROP_SHEET,Rect2((p-Vector2(48,86)).round(),Vector2(96,112)),Rect2(run.PROPS[run.job.mission]*96,0,96,112),tint)

func paint_board():
	glow.ground()
	glow.draw(false)

	var stands = run.marked if run.active and run.job.mission in run.PROPS else []
	var ranks = []
	for y in BOARD.y:
		ranks.append([])
	for u in units:
		if u.hp>0 or clock-u.died<FALL:
			var row = u.cell.y
			if u==current and phase=="walk":
				row = path[clampi(roundi(LIMBS.stride(minf(elapsed/pace(),path.size()-1.0),path.size()-1.0)),0,path.size()-1)].y
			ranks[row].append(u)
	for y in BOARD.y:
		land.draw(self,y,false)
		for c in stands:
			if c.y==y:draw_prop(c)
		if run.active:
			run.sites.draw(y)
			run.realms.draw(y)
		for u in ranks[y]:
			actor(u)
		land.draw(self,y,true)
	# Wings, trees and large bodies can span multiple ranks. Keep every
	# life bar and the current turn marker legible on top of that layer.
	for row in ranks:
		for u in row:
			if u.hp>0:
				actor_status(u)
	if run.active and run.job.mission=="escort":cart_path()
	if playable() and route and not run.screen:
		draw_route()
	if (arting or spell) and focus!=ZERO and phase=="ready":
		draw_push()
	if run.screen=="":
		if run.active:
			var nine=run.job.get("nine",false)
			var north=nine and run.pending.size()<=run.RING.THIRD.size()
			for c in run.arrivals():entry_arrows(c,Vector2.DOWN if north else Vector2.RIGHT if nine else Vector2.LEFT)
		elif run.sagas.now() and run.sagas.now().get("nine",false):
			for wave in run.sagas.coming():
				var north=wave[0]==run.sagas.now().waves[1][0]
				for c in run.sagas.doors(wave):entry_arrows(c,Vector2.DOWN if north else Vector2.RIGHT)
	if run.siege.on:
		run.siege.draw_marks()
	glow.draw(true)
	omens.air()
	if run.active:
		run.scenes.air()
	if phase in ["strike","hit"]:
		combat_fx()
	elif phase=="art" and arts.arrow:
		var sentry = arts.arrow[0]
		var mark = arts.arrow[1]
		projectile(sentry,pos(sentry.cell)-Vector2(0,height(sentry)*.52),pos(mark.cell)-Vector2(0,height(mark)*.52),elapsed,sentry.shot_miss)
	var view = field.camera.affine_inverse()*Rect2(hud.L,hud.T,hud.R-hud.L,hud.B-hud.T)
	land.draw_sky(self,view)
	glow.air(view)
	draw_floats()
	dice.paint(self)

# Item targets, and the tiles a thrown or shared one covers.
func paint_aim():
	if spell:
		var open = magic.cells(current,spell)
		var bad = magic.LIST[spell][3]=="foe"
		for c in open:
			hex(c,RED if bad else BLUE,.16,.7,2)
		if focus in open:
			hex(focus,RED if bad else BLUE,.36,1,2)
			if focus==current.cell:
				for c in disc(focus,int(magic.LIST[spell][2])):
					if c not in land.blocks:
						hex(c,BLUE,.14,.4,1)
		return
	var area = supplies.cells(current,using)
	var foe = supplies.ITEMS[using][2] in ["foe","tile"]
	for c in area:
		hex(c,RED if foe else GREEN,.16,.7,2)
	if focus in area:
		for c in supplies.area(current,using,focus):
			if c not in land.blocks:
				hex(c,RED if foe else GREEN,.34,1,2)

# Where a push would send its target, and what waits there.
func draw_push():
	var v = occupant(focus)
	if spell:
		var t = magic.outlook(current,spell,v) if v and v!=current else []
		if t:
			push_arrow(pos(focus),pos(t[3]) if t.size()>3 else (pos(t[0].back()) if t[0] else pos(focus)),RED if t[1] in ["fall","hit","fire","drop"] else GOLD)
		return
	var stand = arts.cells(current).get(focus,ZERO)
	if stand==ZERO:
		return
	var t = arts.outlook(current,focus,stand)
	if not t or t[1]=="firm":
		return
	var end = pos(t[3]) if t.size()>3 else (pos(t[0].back()) if t[0] else pos(focus))
	push_arrow(pos(focus),end,RED if t[1] in ["fall","hit","fire","drop"] else GOLD)
	var word = arts.WORDS.get(t[1],"")
	if word:
		outlined(word,end+Vector2(0,-26+sin(clock*6)*2),RED)

func push_arrow(a,b,tint):
	if a.distance_to(b)<4:
		return
	var dir = a.direction_to(b)
	var wing = dir.orthogonal()
	var tip = b-dir*4
	for k in [[9,Color(.06,.04,.02)],[5,tint]]:
		draw_line(a+dir*14,tip-dir*12,k[1],k[0])
		var r = k[0]*.5
		draw_colored_polygon(PackedVector2Array([tip+dir*(4+r),tip-dir*(13+r*.4)+wing*(9+r),tip-dir*(13+r*.4)-wing*(9+r)]),k[1])

func outlined(text,at,tint):
	draw_string_outline(FONT,at-Vector2(60,0),text,HORIZONTAL_ALIGNMENT_CENTER,120,20,7,Color("0b0906e6"))
	draw_string(FONT,at-Vector2(60,0),text,HORIZONTAL_ALIGNMENT_CENTER,120,20,tint)

# The planned walk: a moving dashed arrow and the fighter waiting at its end.
func draw_route():
	var line = [pos(current.cell)]
	for c in route:
		line.append(pos(c))
	var full = 0.0
	for i in line.size()-1:
		full += line[i].distance_to(line[i+1])
	for layer in 2:
		var gone = 0.0
		for i in line.size()-1:
			var a = line[i]
			var b = line[i+1]
			var n = int(a.distance_to(b)/7)
			for k in n:
				var at = a.lerp(b,float(k)/n)
				var along = gone+7*k
				if along<16 or along>full-14:
					continue
				var lit = fposmod(along-clock*64,28)<17
				if layer==0:
					draw_rect(Rect2((at/2).round()*2-Vector2(5,5),Vector2(10,10)),Color(.06,.04,.02,.85))
				else:
					draw_rect(Rect2((at/2).round()*2-Vector2(3,3),Vector2(6,6)),GOLD if lit else Color("8a6a35"))
			gone += a.distance_to(b)
	# Who is waiting for the walker, and where.
	var met = arts.ambush(current,route)
	if met:
		var spot = pos(route[met[0]])
		var tone = Color("ff6a4a")
		if fmod(clock,.6)<.42:
			pixel_streak(pos(met[1].cell)-Vector2(0,height(met[1])*.5),spot-Vector2(0,20),Color(tone,.55),2)
		hex(route[met[0]],tone,.22,1,3)
		outlined("경계 사격" if met[1].watch else "창벽",spot+Vector2(0,-34+sin(clock*6)*2),tone)
	var last = line[-1]
	var dir = line[-2].direction_to(last)
	var side_way = dir.orthogonal()
	if target:
		return
	var tip = last-dir*2
	draw_colored_polygon(PackedVector2Array([tip+dir*8,tip-dir*14+side_way*14,tip-dir*14-side_way*14]),Color(.06,.04,.02))
	draw_colored_polygon(PackedVector2Array([tip+dir*4,tip-dir*11+side_way*10,tip-dir*11-side_way*10]),GOLD)
	body(self,current,waiting_pose(current),last,1 if dir.x>=0 else -1,Color(1,1,1,.42))

# A single timing track drives anticipation, contact and recovery. The damage
# roll remains in _process so a skipped render frame never skips a hit.
const CONTACT = 0.39
const LOOSE = .20

func release_time(u):
	return .16 if STRIKES.breath(u) else LOOSE

const FALL = 0.95
var TRAIL = [Color("b2c9e5"), Color("f89343"), Color("cfd3d9"), Color("cfbc9e"),
	Color("cf9f78"), Color("d0ab79"), Color("d38261"), Color("f4d895"), Color("ffe3a0"),
	Color("d39152"),Color("fe6842"),Color("cea772"),Color("ffbd81"),
	Color("d6c8ab"),Color("8ae5ff"),Color("87dca7"),Color("efc76f"),Color("95d1a6"),Color("e38b69")]

func pixel_streak(a:Vector2, b:Vector2, color:Color, width=2, on=self):
	var steps = maxi(1,ceili(a.distance_to(b)*.5))
	for i in steps+1:
		var p = a.lerp(b,float(i)/steps)
		on.draw_rect(Rect2((p*.5).round()*2,Vector2.ONE*width),color)

func combat_fx():
	var src = result.get("launch",pos(current.cell))-Vector2(0,height(current)*.52)
	var dst = result.get("impact",pos(target.cell))-Vector2(0,height(target)*.52)
	# Glare and arcs run their course through hit stop: what is held is the body, not the light in front of it.
	var life = maxf(elapsed,(clock-struck_at)*speed*.8)
	var t = elapsed if phase=="strike" else CONTACT+(elapsed if result.ranged else life)
	var row = STRIKES.style(current)
	var big = STRIKES.heavy(current) or current.charge
	if current.id==GIANT.WATCHER:
		GIANT.breach(self,result.get("impact",pos(target.cell)),t)
	elif result.ranged:
		projectile(current,src,dst,t,result.missed)
	elif not result.counter:
		STRIKES.swing(self,src,dst,t,row,big,current.mm)
	elif t<CONTACT:
		STRIKES.swing(self,src,src.lerp(dst,.8),t,row,big,current.mm)
	if phase!="hit":
		return
	var victim = current if result.counter else target
	var striker = target if result.counter else current
	var hit = src if result.counter and not result.block else dst
	var from = dst if hit==src else src
	if result.counter and result.damage:
		STRIKES.swing(self,dst,src,CONTACT-.05+life,STRIKES.style(striker),STRIKES.heavy(striker),striker.mm)
	STRIKES.landed(self,hit,victim,from,life,result,big)
	STRIKES.force(self,hit,result.get("impact",pos(target.cell)) if hit==dst else result.get("launch",pos(current.cell)),victim,elapsed,result,big,striker.mm)
	if result.block:
		STRIKES.turned(self,dst,1 if src.x>dst.x else -1,elapsed)
	if result.damage and big:
		FX.shock(self,hit+Vector2(0,height(victim)*.52),life/.43)
	var text = "-%d"%result.damage if result.damage else ("낙마" if result.get("steed",false) and result.hits>0 else "빗나감" if result.missed else ("방패 막기" if result.block and RULES.bears(target) else "막음"))
	var strong = victim.hp<=0 or result.damage>1
	STRIKES.number(self,text,hit,elapsed,(GOLD if victim.hp<=0 else RED) if result.damage else PALE,strong)

# Arrows leave a streak, stick where they land and fly past on a miss.
# Jaw opening in attack cell 2, relative to the atlas foot point.
const MOUTH = {
	"smaug": Vector2(59,-44),
	"glaurung": Vector2(56,-34),
	"ancalagon": Vector2(54,-53)
}

func projectile(u,src,dst,t,missed):
	var dir = src.direction_to(dst)
	if STRIKES.breath(u):
		var jaw = MOUTH.get(u.id,Vector2(45,-42))
		var mouth = u.seen.at+jaw*Vector2(u.seen.face,1)*size_of(u)
		STRIKES.fire(self,mouth,dst,t)
	elif u.get("javelin",false):
		var tall = HEIGHTS[u.art]*size_of(u)
		var hand = JAVELIN.hand(u.id,u.seen.at,u.seen.face,tall)
		JAVELIN.flight(self,self,u.id,hand,dst,t,missed,tall)
	elif u.toss:
		var large = u.pull>1
		var k = (t-LOOSE)/(CONTACT-LOOSE)
		if k<0 or k>=1:return
		var start = src+dir*height(u)*.29
		var end = dst+dir*44+Vector2(0,26) if missed else dst
		var p = (start.lerp(end,k)-Vector2(0,(34 if large else 20)*4*k*(1-k))).round()
		var r = 8 if large else 3
		pixel_streak(p-dir*22,p-dir*r,Color(PALE,.36),2)
		STRIKES.stone(self,p,large,k)
	elif u.id in CUES.ARROW_TIP:
		# Recoil moves the archer, never an arrow already in flight.
		shot(CUES.arrow_origin(u.id,pos(u.cell),u.seen.face,size_of(u)),dst,t,false,missed)
	else:
		shot(src+dir*minf(28,src.distance_to(dst)*.25),dst,t,false,missed)

func shot(src,dst,t,magic,missed=false,on=self):
	if magic:
		FX.spell(self,src,dst,t)
		return
	var dir = src.direction_to(dst)
	var end = dst+dir*46+Vector2(0,30) if missed else dst
	var k = clampf((t-LOOSE)/(CONTACT-LOOSE),0,1.25 if missed else 1.0)
	if t<LOOSE or t>CONTACT+.42:
		return
	var p = src.lerp(end,minf(k,1))
	var angle = src.direction_to(end)
	var fade = 1-smoothstep(CONTACT+.2,CONTACT+.42,t)
	if k<1:
		pixel_streak(p-angle*64,p-angle*26,Color(PALE,.28),1,on)
		pixel_streak(p-angle*44,p-angle*22,Color(PALE,.55),1,on)
	pixel_streak(p-angle*22,p,Color(Color("3a2a1c"),fade),3,on)
	pixel_streak(p-angle*21,p-angle*2,Color(Color("cfa56c"),fade),1,on)
	pixel_streak(p-angle*4,p+angle*3,Color(Color("e9f3ff"),fade),3,on)
	for side in [-1,1]:
		pixel_streak(p-angle*24+angle.orthogonal()*side*4,p-angle*18,Color(PALE,fade),2,on)

func fx_color(art):
	return PALE if art<0 else TRAIL[art]

# The gallery plays the same swing on an empty stage.
func swing_fx(src,dst,t,art,ranged):
	var id = SHOWCASE[art]
	if id==GIANT.WATCHER:
		GIANT.breach(self,dst+Vector2(-20,20),t)
		return
	if ranged:
		if STRIKES.breath(roster[id]):
			STRIKES.fire(self,src+Vector2(0,HEIGHTS[art]*.5)+MOUTH.get(id,Vector2(45,-42)),dst,t)
		elif id in CUES.ARROW_TIP:
			shot(CUES.arrow_origin(id,src+Vector2(0,HEIGHTS[art]*.5),1,1.0),dst,t,false)
		else:
			shot(src,dst,t,art==14)
		return
	var u = roster[id].duplicate()
	u.id = id
	u.evil = u.side=="evil"
	u.kit = companies.kit(art)
	STRIKES.swing(self,src,dst,t,STRIKES.style(u),STRIKES.heavy(u),u.mm)

func sheet(art):
	return BAND if art<ORIGINAL.size() else companies.page(art)

func region(art,frame):
	if art>=companies.first:
		var row = companies.rows[art-companies.first]
		if row.has("frames"):
			frame=row.frames[frame]
	return Rect2(Vector2(frame,companies.local_row(art))*FRAME,FRAME)

func mounted(art):
	return art in [MOUNTED,11,15] or companies.kit(art) in companies.RIDERS

# At normal camera distance some fighters already occupy 2–3 atlas cells.
# The dedicated 3x flight renderer has its own artwork and registration.
func large_detail(art):
	return SHOWCASE[art] not in GIANT.FELL and (heavy(art) or GIANT.scale_for(self,art)>=1.5) and SHOWCASE[art] in sheets.details

func heavy(art):
	return art in [12,13] or companies.kit(art) in companies.HEAVY

# The ranger artwork has warm, ochre midtones. Keep the Black Gate armour separate.
const COSTUME_TONES = {
	"aragorn": Color(.85,.93,1.085),
	"aragorn_mounted": Color(.94,.98,1.035),
}

const LIMBS = preload("res://limbs.gd")
var saddle = preload("res://mounted_idle.gd").new()
var bend = LIMBS.REST # how the figure drawn next is bent, see limbs.gd

func pose(art, frame, center, face, tint, zoom=1, turn=0.0, breath=0, on=self, shooting=false,spear_pose=-1,idle_index=-1,duel_view=false,livery=0):
	var id = SHOWCASE[art]
	var alternate = RANKS.painted(id,livery) and spear_pose<0
	var waiting = idle_index>=0 and frame==0 and not shooting and spear_pose<0
	if livery:
		tint *= RANKS.CUTS[livery][3]
		if waiting:frame = RANKS.waiting(id,livery)
	tint *= COSTUME_TONES.get(SHOWCASE[art],Color.WHITE)
	# The block cel is a moving parry, often mid-gallop. Both sustained
	# stances need the same grounded hoof contacts, including thrown spears.
	var braced = idle_index>=0 and frame==4 and mounted(art)
	if braced and (spear_pose>=0 or not saddle.painted_guard(SHOWCASE[art],companies.kit(art))):
		frame = 0
		if spear_pose==JAVELIN.BLOCK:spear_pose = JAVELIN.READY
	zoom *= GIANT.even(SHOWCASE[art],frame)
	var ride = Vector3.ZERO
	var origin = center.round()
	if idle_index>=0 and frame in [0,4] and mounted(art):
		ride = saddle.motion(clock,idle_index,art,companies.kit(art),braced)
	var form = Transform2D(0.0,Vector2(face,1)*zoom,0.0,Vector2.ZERO)
	if breath or bend!=LIMBS.REST:
		# Pivot at the feet, never split the weapon at waist level.
		var weight = (.48 if mounted(art) or heavy(art) else 1.0)*float(breath!=0)
		var lean = sin(breath)*.027*weight+bend[0]
		var rise = (1.0+sin(breath+.93)*.019*weight)*bend[1]
		form = Transform2D(Vector2(face*bend[3],0)*zoom,Vector2(face*lean,rise)*zoom,Vector2.ZERO)
	if livery:
		form = form*RANKS.stance(livery,waiting,mounted(art))
	form = Transform2D(turn+bend[2],origin)*form
	on.draw_set_transform_matrix(form)
	if spear_pose>=0:
		JAVELIN.draw(on,SHOWCASE[art],HEIGHTS[art],spear_pose,tint,saddle,ride,braced)
		on.draw_set_transform(Vector2.ZERO)
		return
	if SHOWCASE[art]=="uruk_sapper" and (showcase_index<0 or pose_idx<0):
		STRIKES.embers(on,frame,clock,tint)
	# Large flyers use the same registration on the field and in the gallery.
	# Cell 10 is the glide between wing beats, outside the ten public poses.
	if SHOWCASE[art] in GIANT.FELL:
		var cell = GIANT.FELL_CELL
		var offset = Vector2(frame%4, floori(frame/4.0))*cell
		var texture = GIANT.flight_texture(SHOWCASE[art],on,zoom)
		if SHOWCASE[art] in GIANT.RIDERS:
			GIANT.seated(SHOWCASE[art],on,texture,frame,tint,duel_view,clock)
			if SHOWCASE[art]==GIANT.TYRANT and (showcase_index<0 or pose_idx<0) and not (arrival.id and arrival.still):
				GIANT.burn(on,clock+arrival.elapsed if arrival.id else clock,GIANT.SEAT.stance(frame),tint,GIANT.SEAT.DUEL if duel_view else GIANT.SEAT.FIELD)
		else:
			on.draw_texture_rect_region(texture,Rect2(-FOOT,FRAME),Rect2(offset,cell),tint)
		on.draw_set_transform(Vector2.ZERO)
		return
	# Choose the same water beat before selecting either resolution.
	if SHOWCASE[art]==GIANT.WATCHER and (showcase_index<0 or pose_idx<0):
		frame = GIANT.wave(clock,frame)
	var detail = sheets.strip("rank_"+id) if alternate else (sheets.strip(coat) if coat else null)
	if alternate and ride!=Vector3.ZERO:
		# The new riders carry level lances across the neck. Let the chest
		# rise with the seat without bending the shaft on a separate nod.
		ride = Vector3(ride.x,0,0)
	if detail == null:
		detail = DETAILED_POSES.get(SHOWCASE[art])
	if detail == null and (large_detail(art) or (zoom>1.0 if showcase_index>=0 else field.magnification>1.05)):
		if not (shooting and SHOWCASE[art] in BOW_POSES):
			detail = sheets.closeup(SHOWCASE[art])
	if detail != null:
		var cell_size = FRAME * 2
		var source = Rect2(Vector2(frame * cell_size.x, 0), cell_size)
		saddle.draw(on,detail,Rect2(-FOOT,FRAME),source,tint,ride,SHOWCASE[art],companies.kit(art),braced,false,alternate)
		if ride!=Vector3.ZERO and SHOWCASE[art] in SHIELDS.IDS:
			on.draw_set_transform_matrix(form*saddle.seat(SHOWCASE[art],companies.kit(art),braced,ride.x))
		rider_shields.draw(self,on,art,frame,tint,detail)
		on.draw_set_transform(Vector2.ZERO)
		return
	if frame==9:
		if signals.has_fall(art):
			signals.draw(on,art,tint,true)
			rider_shields.draw(self,on,art,frame,tint)
			on.draw_set_transform(Vector2.ZERO)
			return
		frame = 4 if SHOWCASE[art]==GIANT.WATCHER else 3
	if frame==8:
		if signals.has_pose(art):
			signals.draw(on,art,tint)
			rider_shields.draw(self,on,art,frame,tint)
			on.draw_set_transform(Vector2.ZERO)
			return
		frame = 2 if SHOWCASE[art]==GIANT.WATCHER else 5
	# The regular atlas contains the melee cycle for archers with two weapons.
	if shooting and SHOWCASE[art] in BOW_POSES and frame in BOW_COLUMNS:
		var col = BOW_COLUMNS[frame]
		on.draw_texture_rect_region(BOW_POSES[SHOWCASE[art]],Rect2(-FOOT,FRAME),Rect2(Vector2(col*FRAME.x,0),FRAME),tint)
		on.draw_set_transform(Vector2.ZERO)
		return
	var cell = region(art,frame).position
	var atlas = sheet(art)
	saddle.draw(on,atlas,Rect2(-FOOT,FRAME),Rect2(cell,FRAME),tint,ride,SHOWCASE[art],companies.kit(art),braced,false)
	if ride!=Vector3.ZERO and SHOWCASE[art] in SHIELDS.IDS:
		on.draw_set_transform_matrix(form*saddle.seat(SHOWCASE[art],companies.kit(art),braced,ride.x))
	rider_shields.draw(self,on,art,frame,tint)
	on.draw_set_transform(Vector2.ZERO)

var coat = "" # the strip of the horse under the fighter now drawn, if it is not the painted one
func body(on,u,frame,at,face,tint,turn=0.0,breath=0,shooting=false,idle_index=-1):
	coat = u.get("coat","")
	var spear_pose = -1
	if u.get("javelin",false):
		var cast_time = -1.0
		if shooting:
			if phase=="ready":cast_time = .13 # hold the spear until a shot is committed
			else:cast_time = elapsed+(CONTACT if phase=="hit" else 0.0)
		spear_pose = JAVELIN.pose_index(frame,cast_time)
	pose(u.art,frame,at,face,tint,size_of(u),turn,breath,on,shooting,spear_pose,idle_index,false,int(u.get("livery",0)))
	coat = ""

# Hold the anticipation on a heavy weapon. Contact still lands on the
# same simulation tick for every weapon, independent of playback speed.
func attack_frame(art,t,ranged):
	var id = SHOWCASE[art]
	if ranged and art!=14:
		if id=="uruk_scout_archer":
			return 5 if t<LOOSE else (2 if t<LOOSE+.15 else (6 if t<.58 else 0))
		if id in CUES.ARROW_TIP:
			# Show the nocked arrow until release. The next cel has an empty string.
			return 5 if t<.095 else (2 if t<=LOOSE else (6 if t<.49 else 0))
		if STRIKES.breath(roster[SHOWCASE[art]]):
			return 5 if t<.16 else (2 if t<.52 else (6 if t<.72 else 0))
		return 5 if t<.13 else (2 if t<LOOSE+.04 else (6 if t<.46 else 0))
	if STRIKES.close_weapon(roster[id]):
		return CUES.close_frame(id,t,7 if art<ORIGINAL.size() else 1,mounted(art))
	if id in CUES.BEATS:return CUES.frame(id,t)
	# A short cut, a two-handed chop and a low torch plant have distinct recoveries.
	match id:
		"uruk_scout": return 5 if t<.24 else (2 if t<.45 else (6 if t<.60 else 0))
		"uruk_berserker2": return 5 if t<.33 else (2 if t<.46 else (6 if t<.77 else 0))
		"uruk_sapper": return 5 if t<.30 else (2 if t<.56 else (6 if t<.72 else 0))
	if art>=ORIGINAL.size():
		return GIANT.attack(art,t,self)
	if heavy(art):
		return 5 if t<.31 else (2 if t<.47 else (6 if t<.74 else 0))
	if art in [11,15] or companies.kit(art) in companies.RIDERS or companies.kit(art) in companies.POLES:
		return 5 if t<.23 else (2 if t<.50 else (6 if t<.64 else 0))
	if art==14:
		return 5 if t<.17 else (2 if t<.55 else (6 if t<.68 else 0))
	return SWING[clampi(int(t*20),0,15)]

func lunge(t):
	return .19*smoothstep(.24,.38,t)-.19*smoothstep(.50,.75,t)-.13*sin(PI*clampf(t/.26,0,1))

# Limit the motion of the whole body. The painted attack already extends
# a lance, snout or club far beyond the feet. Keep the board cell as pivot.
func attack_step(u,t):
	if STRIKES.close_weapon(u):return CUES.close_travel(t,mounted(u.art),u.charge)
	if u.id in CUES.BEATS:return CUES.travel(u.id,t,u.charge)
	if u.id==GIANT.WATCHER:return .32*lunge(t)
	if u.kit in ["wyvern","mammoth","dragon","cart"]:
		return .24*lunge(t)-.19*smoothstep(0,.22,t)*(1-smoothstep(.51,.81,t))
	if mounted(u.art):
		var reach = .065 if STRIKES.style(u) in [STRIKES.SPEAR,STRIKES.LANCE] else .115
		# Carry momentum into the charge without reversing at the end of the run.
		if u.charge:
			return reach*smoothstep(.02,.38,t)*(1-smoothstep(.49,.78,t))
		return lunge(t)*.6
	if heavy(u.art) or u.mm>=50:return lunge(t)*.5
	return lunge(t)

func size_of(u): return GIANT.scale_for(self,u.art)*u.get("size",1.0)

func height(u):
	return roundi(HEIGHTS[u.art]*size_of(u))

func taking_aim(u):
	return u==current and phase=="ready" and target and u.bow and RULES.distance(u.cell,target.cell)>1

func waiting_pose(u):
	if taking_aim(u) and (u.get("javelin",false) or not mounted(u.art) or u.id in BOW_POSES):return 5
	return 0

func actor(u):
	var center = pos(u.cell)
	var face = u.facing
	var frame = 4 if u.guard else 0
	var shadow = center
	var tint = Color.WHITE
	var turn = 0.0
	var breath = 0
	var idle = false
	var way = {kind="still"}
	var victim = null
	if phase=="hit":
		victim = current if result.counter else target
	if u.hp<=0:
		if u.fled:
			run_away(u,center)
		else:
			collapse(u,center)
		return
	if u==current and phase=="walk":
		var step = minf(LIMBS.stride(elapsed/pace(),path.size()-1.0),path.size()-1.001)
		var stride_at = GIANT.route_step(self,u.art,step,path.size()-1,walk_cycles)
		way = {kind="walk",step=stride_at,part=step/(path.size()-1.0)}
		var a = pos(path[int(step)])
		var b = pos(path[int(step)+1])
		shadow = a.lerp(b,fmod(step,1))
		face = gaze[mini(int(step),gaze.size()-1)] if gaze else (1 if b.x>a.x else -1)
		center = shadow-Vector2(0,GIANT.route_lift(self,u.art,step,path.size()-1,stride_at))
		if u.id==GIANT.WATCHER:
			GIANT.eddy(self,shadow,78,clock*8,.83)
		elif not GIANT.flies(self,u.art):
			FX.walk(self,shadow,face,GIANT.footfall(self,u.art,stride_at),u.mm>=40)
		if u.charge and not GIANT.flies(self,u.art):
			for j in 5:
				var y = -14-j*13
				var x = -face*(44+(j*29)%23+fmod(clock*240+j*37,26))
				pixel_streak(center+Vector2(x,y),center+Vector2(x-face*(18+j%3*7),y),Color(PALE,.34),1)
		frame = GIANT.travel_frame(self,u.art,stride_at,way.part)
		center += GIANT.travel_offset(self,u.art,frame,face,size_of(u),shadow.y-center.y)
	elif u==arts.sentry and phase=="art":
		face = int(signf(u.shot_to.x-center.x)) if u.shot_to.x!=center.x else face
		frame = attack_frame(u.art,elapsed,true)
	elif phase=="art" and (u==current and arts.info(u)[3]=="foe" and not arts.sentry or u==current and u.skill in ["sweep","barge","quake"] or clock-u.get("lunge_at",-9.0)<.6):
		var t = (elapsed if u==current else clock-u.lunge_at)+.22
		way = {kind="blow",t=t,far=false}
		frame = attack_frame(u.art,t,false)
		if not u.slide:
			center = center.lerp(arts.at,lunge(t)*.9)
	elif u==current and phase in ["strike","hit"]:
		var t = elapsed if phase=="strike" else elapsed+CONTACT
		frame = attack_frame(u.art,t,result.ranged)
		way = {kind="blow",t=t,far=result.ranged}
		if not result.ranged:
			center = center.lerp(result.get("impact",pos(target.cell)),attack_step(u,t))
			shadow.x = center.x
		else:
			if not u.get("javelin",false):center.x -= face*4*smoothstep(.17,.22,t)*(1-smoothstep(.22,.45,t))
	else:
		idle = true
		way = {kind="rest"}
	var order_age = clock-u.order_at
	var giving_order = order_age>=0 and order_age<.86 and (phase in ["ready","art"] or u!=current and u!=target)
	if giving_order:
		frame = signals.frame(self,u.art,order_age)
		idle = false
		breath = 0
	if phase=="hit" and result.counter and u==target and not u.guard and not result.rose and elapsed<.38:
		if pos(current.cell).x!=center.x:face = 1 if pos(current.cell).x>center.x else -1
		frame = attack_frame(u.art,CONTACT+elapsed*.76,false) if STRIKES.close_weapon(u) else (2 if elapsed<.22 else 6)
		breath = 0
		var reach = clampf(attack_step(u,.38),.045,.19)
		center = center.lerp(result.get("launch",pos(current.cell)),reach*sin(PI*elapsed/.38))
		shadow = center
	if phase in ["strike","hit"] and u==target and u.guard and not result.ranged:
		# Steps into the blow behind the shield, then is driven back half a pace by it.
		var from = result.get("launch",pos(current.cell))
		var t = elapsed if phase=="strike" else elapsed+CONTACT
		if from.x!=center.x:face = 1 if from.x>center.x else -1
		frame = 4
		idle = false
		breath = 0
		center += center.direction_to(from)*(11*smoothstep(.04,.2,t)*(1-smoothstep(CONTACT-.02,CONTACT+.05,t))-(12*smoothstep(0,.09,t-CONTACT)*(1-smoothstep(.09,.38,t-CONTACT)) if result.block else 0.0))
		shadow = center
		if result.block and phase=="hit" and elapsed<.07:
			tint = Color(1.35,1.4,1.5)
	if phase in ["strike","hit"] and u.serial in result.get("assist",[]):
		var t = elapsed if phase=="strike" else elapsed+CONTACT
		var aim = result.impact if u.evil==current.evil else result.launch
		if aim.x!=center.x:face = 1 if aim.x>center.x else -1
		frame = attack_frame(u.art,t,false) if STRIKES.close_weapon(u) else (5 if t<.25 else (2 if t<.48 else (6 if t<.61 else frame)))
		center += center.direction_to(aim)*12*sin(PI*clampf((t-.16)/.45,0,1))
		idle = false
		breath = 0
	# Whoever was pushed, thrown or leapt slides to his new tile.
	if tremor and u!=victim and u!=current and idle and not GIANT.flies(self,u.art) and clock-tremor.at<.5:
		var d = RULES.distance(u.cell,tremor.cell)
		var k = (clock-tremor.at-.04*d)/.17
		if d<=2 and k>0 and k<1:
			center.y -= (7-2*d)*tremor.size*sin(PI*k)*(.4 if u.mm>=50 else 1.0)
	if u.slide and u!=victim and clock-u.slide.at<u.slide.get("span",.3):
		var k = smoothstep(0,u.slide.get("span",.3)-.02,clock-u.slide.at)
		center = u.slide.from.lerp(center,k)-Vector2(0,sin(PI*k)*(34 if u==current or current.skill=="hurl" else 4))
		shadow = u.slide.from.lerp(shadow,k)
		if u!=current:
			frame = 3
	if u==victim and not result.missed and elapsed<.42:
		# Hold the point of contact through hit stop, then transfer weight.
		# A countered attacker is already part way into the defender's tile.
		var origin = u.slide.from if u.slide else pos(u.cell)
		if result.counter:
			center = pos(u.cell)+u.recoil*(1-smoothstep(0,.22,elapsed))
		if u.slide:
			var k = smoothstep(0,.32,elapsed)
			center = (origin+u.recoil).lerp(pos(u.cell),k)+u.push*6*sin(PI*k)
		elif not (u.guard and result.block):
			var far = (15.0 if result.damage else 6.0)*(.35 if u.mm>=50 else 1.0)
			center += u.push*far*smoothstep(0,.09,elapsed)*(1-smoothstep(.11,.41,elapsed))
		shadow = center
		if freeze>0 and result.damage: # shudders on the blade while time stands still
			center.x += (3.0 if u.mm<50 else 2.0)*(1 if int(clock*45)%2 else -1)
		breath = 0
		way = {kind="struck",t=elapsed,hard=result.damage>0}
		frame = 3 if result.damage else (4 if u.guard or result.block else 0)
		if result.damage:
			tint = Color(1.5,.78,.70).lerp(Color.WHITE,smoothstep(.08,.36,elapsed))
	# Knocked off his feet: thrown clear, down flat, and later up again by way of one knee.
	var fallen = false
	if u.down:
		var age = clock-u.down_at
		var k = clampf(age/.3,0,1) if age>=0 else 1.0
		fallen = k>=1
		frame = 9 if k>.8 else 3
		if frame==9 and u.landing_cue:
			foley.landed(u)
		idle = false
		breath = 0
		center += Vector2(u.push.x*16,0)*sin(PI*k)-Vector2(0,24*sin(PI*k))
	elif clock-u.rise_at<.44 and clock>=u.rise_at:
		var age = clock-u.rise_at
		frame = 9 if age<.1 else (3 if age<.27 else 4)
		idle = false
		breath = 0
	# The field is won: arms up, one after the other.
	if outcome and not u.fled and not u.down and u.evil==(outcome!="승리") and idle:
		var joy = LIMBS.cheer(self,u)
		center.y -= joy[0]
		if joy[1]:
			frame = 8
			breath = 0
	# Resolve recovery from strikes, orders and assists here as well.
	if frame==0:
		frame = waiting_pose(u)
	# The imported base is a rules stat. Ground shadows also take the
	# visible body into account (a tiny crouched body, a long mount).
	var radius = clampf(u.mm*.82,23,83)
	if u.id=="gollum":
		radius=16
	elif mounted(u.art):
		radius=maxf(34,radius)
	elif heavy(u.art):
		radius=maxf(radius,height(u)*.33)
	var flying = GIANT.flies(self,u.art)
	if GIANT.hovers(self,u.art) and not u.down:
		# Keep the same hover baseline through takeoff, landing and recovery.
		var hover = LIMBS.hover(clock,u.serial)
		if u==current and phase in ["strike","hit"] and not result.ranged:
			var t = elapsed if phase=="strike" else elapsed+CONTACT
			hover *= 1-smoothstep(.15,CONTACT,t)*(1-smoothstep(.48,.76,t))
		center.y -= hover
	var lift = clampf((shadow.y-center.y)/90.0,0,1) if flying else 0.0
	ellipse(shadow,radius*(1-.26*lift),.53-.28*lift)
	if u.id==GIANT.WATCHER:
		GIANT.eddy(self,shadow,114+sin(clock*4)*6,clock*7,.7)
	if u==current and (u.chain>0 or u.van>0 or u.foe>=0) and phase in ["ready","walk","strike"]:
		glow.aura(u,shadow)
	if way.kind=="rest" and (not idle or u.down or frame not in [0,4]):way = {kind="still"}
	var form = LIMBS.flex(self,u,face,way)
	u.seen = {frame=frame,at=center,shadow=shadow,face=face,turn=turn,bend=form}
	if u!=current and u!=target and u!=inspect and (mounted(u.art) or heavy(u.art) or size_of(u)>1.24):
		tint.a = foreground_alpha(u,center)
	# A sentry can be shooting while someone else owns the turn.
	var shooting = not giving_order and not u.down and (
		(u==current and phase in ["strike","hit"] and result.ranged)
		or (phase=="art" and u==arts.sentry)
		or (frame==5 and taking_aim(u)))
	bend = form
	body(self,u,frame,center,face,tint,turn,breath,shooting,u.serial if way.kind=="rest" else -1)
	bend = LIMBS.REST
	if fallen and clock-u.down_at<.8:
		STRIKES.frame(self,STRIKES.FALL,int((clock-u.down_at-.3)/.05),shadow-Vector2(0,26),0,1,.87)
	if giving_order:
		signals.accent(self,u.art,center,face,height(u),order_age)

# Compare the foreground body with the marked fighter's torso. Draw order
# follows board rows, so fighters behind this one already have a live anchor.
func foreground_alpha(u,center):
	var h = height(u)
	var half = clampf(companies.width(u.art)*size_of(u)*.32,h*.28,h*.72)
	var cover = 0.0
	for marked in [current,target,inspect]:
		if not marked or marked==u or marked.hp<=0:
			continue
		var foot = marked.seen.at if marked.get("seen") else pos(marked.cell)
		var d = center-foot
		if d.y<=0:continue
		var depth = d.y+height(marked)*.48
		var overlap = (1-smoothstep(half*.5,half+14,absf(d.x)))*(1-smoothstep(h*.81,h*1.1,depth))
		cover = maxf(cover,overlap*smoothstep(0,18,d.y))
	# A whole tower or wing can cover both participants at once.
	return 1.0-lerpf(.54,.82,smoothstep(105,195,h))*cover

func actor_status(u):
	var shadow = u.seen.shadow
	var center = u.seen.at
	if u.leader:
		hud_bar(Rect2(shadow.x-18,shadow.y+17,36,3),1,1,GOLD)
	var colour = RED if u.evil else BLUE
	var bar = Rect2(shadow.x-23,shadow.y+6,46,8)
	hud_bar(bar,u.hp,u.w,colour,u.trail)
	if not u.evil and u.rank>0 and not u.hero: # how far he has come
		for k in int(u.rank):
			var c = Vector2(roundf(shadow.x+(k-(u.rank-1)*.5)*9),shadow.y+19)
			draw_rect(Rect2(c-Vector2(4,3),Vector2(8,6)),Color("0c0b0a"))
			draw_rect(Rect2(c-Vector2(3,2),Vector2(6,4)),Color("ffcb54") if u.rank>=5 else (Color("e9e2cf") if u.rank>=3 else Color("c98b52")))
	if u.get("crossed",false):
		var p = (bar.position+Vector2(-17,0)).round()
		for i in 5:
			var strip = Rect2(p+Vector2((2-absi(2-i))*2,2*i),Vector2(7,2))
			draw_rect(strip.grow(2),Color("101824"))
		for i in 5:
			draw_rect(Rect2(p+Vector2((2-absi(2-i))*2,2*i),Vector2(7,2)),GOLD)
	if u.evil and profile.notable(u): # worth striking first, or last
		var c = Vector2(bar.end.x+11,bar.get_center().y)
		for k in [[9,Color.BLACK],[7,Color("ff9a3c")],[3,Color("fff0c8")]]:
			draw_colored_polygon([c+Vector2(-k[0],0),c+Vector2(0,-k[0]),c+Vector2(k[0],0),c+Vector2(0,k[0])],k[1])
	if u==target and loss>0 and phase=="ready":
		# Wounds the shown attack is expected to deal.
		var w = (bar.size.x-(u.w-1)*2)/u.w
		for j in range(maxi(0,u.hp-loss),u.hp):
			draw_rect(Rect2(bar.position.x+j*(w+2),bar.position.y,w,bar.size.y),Color("fff3d0") if fmod(clock,.5)<.25 else Color("7a2f22"))
	if u.evil and run.active and auto and u.hp>0 and u.serial==int(run.job.get("priority",-1)) and run.aims.priority():
		var x = roundf(shadow.x)
		var y = roundf(center.y-height(u)-35+sin(clock*4)*2)
		for i in 4:
			draw_rect(Rect2(x-14+i*3,y+i*3,28-i*6,6),Color("30171a"))
			draw_rect(Rect2(x-11+i*3,y+i*3+1,22-i*6,3),Color("ffcf61"))
	if run.lords.sealed(u):
		label("굳건",shadow.x-41,center.y-height(u)-5,18,Color.BLACK,84)
		label("굳건",shadow.x-42,center.y-height(u)-7,18,BLUE,84)
	elif u.get("open",false):
		var gap = "방어 -%d"%int(u.get("gap",2))
		label(gap,shadow.x-51,center.y-height(u)-5,18,Color.BLACK,104)
		label(gap,shadow.x-52,center.y-height(u)-7,18,GOLD,104)
	if u.guard:
		draw_texture_rect_region(hud.ACTIONS,Rect2(shadow.x+20,shadow.y-6,24,24),Rect2(48,0,24,24))
	if u.brace:
		draw_texture_rect_region(arts.SHEET,Rect2(shadow.x+20,shadow.y-6,24,24),Rect2(24,0,24,24))
	if u.watch:
		draw_texture_rect_region(hud.MINI,Rect2(shadow.x+19,shadow.y-6,28,28),Rect2(hud.MARK.find("eye")*14,0,14,14))
	if u.stun:
		for j in 3:
			var a = clock*4+j*TAU/3
			draw_rect(Rect2((Vector2(center.x,center.y-height(u)-4)+Vector2(cos(a)*13,sin(a)*4)-Vector2(2,2)).round(),Vector2(5,5)),GOLD)
	if u==current and phase=="ready":
		var v = center-Vector2(0,(height(u)+6)+sin(clock*4)*2)
		draw_colored_polygon(PackedVector2Array([v+Vector2(-7,-9),v+Vector2(7,-9),v]),GOLD)

func ellipse(at,wide,alpha):
	draw_set_transform(at,0,Vector2(1,.32))
	draw_circle(Vector2.ZERO,wide,Color(0,0,0,alpha))
	draw_set_transform(Vector2.ZERO)

# A broken fighter turns and leaves the field.
func run_away(u,ground):
	var age = clock-u.died
	var way = 1 if u.evil else -1
	var at = ground+Vector2(way*150*age*age+way*40*age,-2*absf(sin(age*22)))
	var fade = 1-smoothstep(.5,FALL,age)
	ellipse(at,24,.4*fade)
	var frame=GIANT.walk_frame(self,u.art,age*4.8)
	if u.id in GIANT.EAGLE_LIFT:
		at.y+=GIANT.flight_offset(self,u.art,frame)*size_of(u)-65
	body(self,u,frame,at,way,Color(1,1,1,1 if fade>.5 or int(age*24)%2 else .2))

# The sprite on the first beat is the drawn recoil. Knees and mounts
# settle on the second beat. Only the position moves between drawings.
func collapse(u,ground):
	var age = clock-u.died
	if freeze>0 and u in [target,current]:
		age=0.0
		u.died=clock
	var face=-1 if u.push.x>0 else (1 if u.push.x<0 else u.facing)
	var giant=heavy(u.art) or u.mm>=60
	if u.fell:
		var k = clampf((age-.16)/.5,0,1)
		var drop = u.slide.get("from",ground).lerp(ground,smoothstep(0,.18,age))+Vector2(0,30*k*k)
		if k<1:
			coat = u.get("coat","")
			pose(u.art,3,drop,face,Color(1-k*.8,1-k*.8,1-k*.75,1-smoothstep(.55,1,k)),size_of(u)*(1-.45*k),face*k*1.1,0,self,false,JAVELIN.HIT if u.get("javelin",false) else -1,-1,false,int(u.get("livery",0)))
			coat = ""
		u.seen={frame=3,at=drop,shadow=drop,face=face,turn=0.0}
		return
	var flying=GIANT.flies(self,u.art)
	var far=1.0 if giant or flying else u.fling
	var stop=.38 if giant or flying else .245+.05*(far-1)
	var impact=clampf(age/stop,0,1)
	var frame=3 if impact<1 else 9
	var volume=1-smoothstep(.57,FALL,age)
	var weight=size_of(u)
	# Thrown, dropped, and a last slide through the dust.
	var skid=clampf((age-stop)/.2,0,1)
	var shadow=ground+u.recoil*(1-smoothstep(0,stop,age))+u.push*(9 if giant else 22*far)*(1-pow(1-impact,2))+u.push*(0 if giant else 7*(far-1))*(1-pow(1-skid,2))
	var at=shadow-Vector2(0,(4 if giant else 8*far*far)*sin(PI*impact)+(5*(far-1)*sin(PI*skid) if far>1.4 else 0.0))
	if flying:
		at.y-=32*(1-impact)
	if u.id==GIANT.WATCHER:
		at=ground
	if frame==9 and u.landing_cue:
		foley.landed(u)
	u.seen={frame=frame,at=at,face=face,turn=0.0,bend=LIMBS.falling(self,u,impact,maxf(0,age-stop))}
	var tint=Color(.88,.81,.8,volume)
	if u.id==GIANT.WATCHER:
		GIANT.sink(self,u.art,ground,face,age,tint)
		return
	ellipse(shadow,(34 if mounted(u.art) else 24)*weight,.4*volume)
	bend = LIMBS.falling(self,u,impact,maxf(0,age-stop))
	body(self,u,frame,at,face,tint)
	bend = LIMBS.REST
	if impact>=1:
		if u.kit in ["wraith","firelord","wyvern"] or "witchking" in u.id:
			GIANT.ash(self,shadow,height(u),u.kit=="firelord",age-stop,volume)
		else:
			STRIKES.frame(self,STRIKES.FALL,int((age-stop)/.05),shadow-Vector2(0,26),0,1,1.4 if giant else .87)

func hud_bar(r,hp,most,color,trail=0.0,on=self):
	on.draw_rect(r.grow(2),Color("080c12"))
	on.draw_rect(Rect2(r.position+Vector2(-2,r.size.y+2),Vector2(r.size.x+4,2)),Color(0,0,0,.42))
	var w = (r.size.x-(most-1)*2)/most
	for j in int(most):
		var segment = Rect2(r.position.x+j*(w+2),r.position.y,w,r.size.y)
		on.draw_rect(segment,color if j<hp else Color("48363a"))
		if j<hp and r.size.y>=5:
			on.draw_rect(Rect2(segment.position,Vector2(w,1)),color.lightened(.55))
			on.draw_rect(Rect2(segment.position+Vector2(0,r.size.y-2),Vector2(w,2)),color.darkened(.34))
		if j>=hp and trail>j:
			on.draw_rect(Rect2(r.position.x+j*(w+2),r.position.y,w*minf(1,trail-j),r.size.y),Color("ffe9c4"))

func _draw():
	if raiding():return
	if run.screen and run.screen not in ["deploy","pause","sheet","log"]:
		return
	if showcase_index>=0:
		draw_stage()
		return
	paint_board()

func confirm():
	if run.active and int(run.state.cleared)==0:
		run.state.led = int(run.state.get("led",0))+1
	if target:
		if cost_to(target)+3>ap:
			note("행동점 부족")
			return
		if route.is_empty():
			strike()
		else:
			move_to(route)
	elif focus!=ZERO:
		move_to(route)

func select_unit(u):
	if u==target:
		confirm()
		return
	clear_selection()
	inspect = u
	if u.evil:
		target = u
		danger = strike_zone(u)
		cost_to(u)

func _input(event):
	if raiding() and event is InputEventKey:
		if event.pressed and not event.echo and not outcome:
			if event.keycode==KEY_ESCAPE:
				if run.screen=="deploy":raid.tap(self,raid.View.MENU.get_center())
				else:raid.paused=not raid.paused
			elif event.keycode in [KEY_SPACE,KEY_ENTER]:raid.tap(self,raid.View.GO.get_center())
		return
	if arrival.id:
		if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventKey and event.pressed and event.keycode in [KEY_SPACE,KEY_ESCAPE,KEY_ENTER]):
			arrival.finish(self)
		return
	if run.screen=="online" and event is InputEventKey:
		online.key(event)
		return
	if event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey:
		ambience.unlocked = true
	stirred = clock
	touched += 1
	field.input(event,self,can_zoom())

func tap(p):
	if raiding() and not outcome:
		raid.tap(self,p)
		return
	if marching and not run.screen:
		halt()
		return
	if can_zoom() and field.button(p,hud.R):
		return
	if run.screen=="sheet":
		hud.press_sheet(p)
		return
	if run.screen:
		hud.menu.press(p)
		return
	if showcase_index>=0:
		stage_input(p)
		return
	if outcome:
		if run.ended>clock:
			run.ended = clock # enough cheering
			return
		if hud.fated():
			hud.fate_on()
			return
		if run.active:
			for i in 2:
				if hud.result_button(i).grow(6).has_point(p):
					run.after_battle(i==0)
			return
		if hud.result_button(0).merge(hud.result_button(1)).grow(6).has_point(p):
			if hud.result_button(1).grow(6).has_point(p):
				run.camp()
			elif run.faction>=0:
				run.screen = run.lobby()
			else:
				arena = 1-arena
				reset()
		return
	if side >= 0:
		if p.y < 160:
			if p.x>1000:
				side = -1
			elif p.x<650:
				choose(int(p.x>=360))
		elif p.y>603:
			page = clampi(page+int(p.x>800)-int(p.x<480),0,ceili(choices.size()/12.0)-1)
		elif Rect2(60,170,1170,432).has_point(p):
			var k = page*12+int((p.y-170)/108)*3+int((p.x-60)/390)
			if k<choices.size():
				team[side] = choices[k]
				side = -1
		return
	if hud.press(p):return
	if run.aims.commandable():
		if not hud.covers(p):run.aims.signal_foe(pick_fighter(field.board_point(p)))
		return
	if phase!="ready" or current.evil or hands_off():
		return
	p = field.board_point(p)
	var nearest = cell_at(p)
	if arting:
		var open = arts.cells(current)
		if nearest not in open:
			for u in units: # a tap on the body counts for its tile
				if u.hp>0 and u.cell in open and Rect2(pos(u.cell)-Vector2(22,height(u)),Vector2(44,height(u))).has_point(p):
					nearest = u.cell
		if nearest==focus and focus in open:
			use_art(focus)
		elif nearest in open:
			focus = nearest
			sound(preload("res://ui_select.wav"),-10)
		else:
			clear_selection()
		return
	if spell:
		var open = magic.cells(current,spell)
		if nearest not in open:
			for u in units:
				if u.hp>0 and u.cell in open and Rect2(pos(u.cell)-Vector2(22,height(u)),Vector2(44,height(u))).has_point(p):
					nearest = u.cell
		if nearest==focus and focus in open:
			use_spell(focus)
		elif nearest in open:
			focus = nearest
			sound(preload("res://ui_select.wav"),-10)
		else:
			clear_selection()
		return
	if using:
		if nearest==focus and focus in supplies.cells(current,using):
			use_item(focus)
		elif nearest in supplies.cells(current,using):
			focus = nearest
			sound(preload("res://ui_select.wav"),-10)
		else:
			using = ""
			clear_selection()
		return
	var picked = pick_fighter(p)
	if picked:
		select_unit(picked)
	elif nearest==focus and focus!=ZERO:
		confirm()
	else:
		clear_selection()
		if nearest in paths:
			focus = nearest
			route = paths[nearest]
		else:
			note("막힌 지형" if nearest in land.blocks else "이동 불가")

func pick_fighter(p):
	var nearest = cell_at(p)
	var picked = occupant(nearest)
	if not picked and nearest!=focus and (nearest==ZERO or pos(nearest).distance_to(p)>13):
		for u in units:
			var extent = Vector2(32,height(u)) if mounted(u.art) or height(u)>80 else Vector2(18,60)
			if u.hp>0 and Rect2(pos(u.cell)-extent,Vector2(extent.x*2,extent.y+2)).has_point(p):
				picked = u
	return picked

# Normalized hex coordinates keep touch selection aligned with the sloped edges.
func cell_at(point):
	for c in cells:
		var d = (point-pos(c)).abs()/PITCH
		if d.x<=0.5 and d.y+d.x*2.0/3.0<=2.0/3.0:
			return c
	return ZERO

# The inspection stage uses the same atlas, attack timeline and effects as combat.
const STRIP = Rect2(160,552,960,142)
const SLOT = 80
const PER_PAGE = 12
const PREVIOUS = Rect2(30,573,82,88)
const NEXT = Rect2(1168,573,82,88)
const BACK_GROUP = Rect2(58,32,64,64)
const NEXT_GROUP = Rect2(304,32,64,64)
var group = "original"
var section = 0
var directory = false
const GROUP_TITLE = Rect2(126,32,174,64)
const CLOSE = Rect2(1070,32,153,64)

func group_rect(i):
	return Rect2(42+(i%6)*200,114+int(i/6)*81,193,74)

func group_page(n):
	var ids = companies.groups[group]
	section = posmod(n,ceili(ids.size()/float(PER_PAGE)))
	showcase_index = ids[section*PER_PAGE]

func switch_group(direction):
	var i = companies.factions.find(group)
	group = companies.factions[posmod(i+direction,companies.factions.size())]
	group_page(0)

func gallery_slots():
	return companies.groups[group].slice(section*PER_PAGE,(section+1)*PER_PAGE)

func slot_box(i):
	return Rect2(STRIP.position.x+i*SLOT,STRIP.position.y,SLOT,STRIP.size.y)

const LEADERS = Rect2(208,548,864,156)
const LEADER_SLOT = 288
var picking_commander = false
var showcase_index = -1
var showcase_start = 0.0
var gallery_home = false
var gallery_return = "camp"
var pose_idx = -1
var compare = false
var style_pair = false
const POSES = [0,1,7,4,5,2,6,3,8,9]
const CAPTIONS = ["대기","이동 I","이동 II","방어","준비","타격","회수","피격","특수 동작","전투 불능"]
const TOOLS = Rect2(895,460,328,64)
const PAIR = Rect2(58,460,234,64)
const SPECIAL = Rect2(304,460,150,64)
var special_only = false
var stage_state = "" # what the fighter on the stage is doing, for the frame around him (gallery.gd)

func open_stage(art,picking,home=false):
	sheets.priority.clear()
	directory = false
	special_only = false
	gallery_home = home
	if home:
		gallery_return = run.screen
		run.screen = ""
	group = "original" if art<ORIGINAL.size() else roster[SHOWCASE[art]].faction
	section = int(companies.groups[group].find(art)/float(PER_PAGE))
	pose_idx = -1
	compare = false
	style_pair = false
	picking_commander = picking
	showcase_index = art
	showcase_start = clock

func ride_box(i):
	return Rect2(58,120+i*60,150,54)

func stage_input(p):
	if not directory and not picking_commander and SHOWCASE[showcase_index] in run.RIDES:
		for i in run.RIDES.size():
			if ride_box(i).has_point(p):
				var home = gallery_home
				var saved_pose = pose_idx
				var paired = compare
				var style = style_pair
				open_stage(SHOWCASE.find(run.RIDES[i]),false)
				gallery_home = home
				pose_idx = saved_pose
				compare = paired
				style_pair = style
				return
	if directory:
		if CLOSE.has_point(p):
			directory = false
		for i in companies.factions.size():
			if group_rect(i).has_point(p):
				group = companies.factions[i]
				group_page(0)
				directory = false
				break
	elif CLOSE.has_point(p):
		showcase_index = -1
		if gallery_home:
			gallery_home = false
			run.screen = gallery_return
	elif TOOLS.has_point(p):
		special_only = false
		var action = int((p.x-TOOLS.position.x)/(TOOLS.size.x/3.0))
		if action==1:
			pose_idx = -1 if pose_idx>=0 else 0
		else:
			pose_idx = posmod(maxi(0,pose_idx)+action-1,POSES.size())
	elif SPECIAL.has_point(p):
		special_only = not special_only
		pose_idx = -1
	elif not picking_commander and hud.GALLERY.PROFILE.has_point(p):
		hud.show_profile(SHOWCASE[showcase_index])
		return
	elif PAIR.has_point(p):
		compare = not compare
		if compare and pose_idx<0 and not special_only:
			pose_idx = 0
	elif can_deploy() and showcase_index in COMMANDERS and DEPLOY.has_point(p):
		deploy(showcase_index)
	elif picking_commander:
		if LEADERS.has_point(p):
			showcase_index = COMMANDERS[int((p.x-LEADERS.position.x)/LEADER_SLOT)]
	elif PREVIOUS.has_point(p):
		group_page(section-1)
	elif NEXT.has_point(p):
		group_page(section+1)
	elif GROUP_TITLE.has_point(p):
		directory = true
	elif BACK_GROUP.has_point(p):
		switch_group(-1)
	elif NEXT_GROUP.has_point(p):
		switch_group(1)
	else:
		var slots = gallery_slots()
		for i in slots.size():
			if slot_box(i).has_point(p):
				showcase_index = slots[i]
				break
	showcase_start = clock

func draw_stage():
	var art = showcase_index
	var unit = roster[SHOWCASE[art]]
	var bow = unit.shootRange>0 or art==14
	var actual = GIANT.scale_for(self,art)
	var flies = GIANT.flies(self,art)
	var headroom = 267.0 if flies else 307.0
	if not compare:
		headroom+=31.0
	var extent = GIANT.display_height(self,art)
	if signals.has_pose(art):
		extent = maxf(extent,signals.top(art))
	var zoom = minf(4.0,floorf(headroom/extent))
	zoom = maxf(2.0,zoom)
	# A tall lance must not cost an entire zoom step in the gallery.
	if mounted(art):zoom = minf(3.0*actual,headroom/extent)
	var loop = fmod(clock-showcase_start,5.65)
	var order_time = fmod(clock-showcase_start,1.72) if special_only else loop-4.52
	var screen = Rect2(hud.L,hud.T,hud.R-hud.L,hud.B-hud.T)
	draw_texture_rect_region(MAPS[arena],screen,Rect2(264,200,960,960*screen.size.y/screen.size.x),Color(.57,.63,.76))
	draw_rect(screen,Color("0b101a55"))
	stage_state = ""
	if directory:
		return
	# Start the motion only once the selected rider or fighter can be drawn.
	# This request is independent of the upcoming battle's "needed" queue.
	if art>=companies.first:
		var page = "page%d"%floori(float(art-companies.first)/companies.PAGE_ROWS)
		if not sheets.ready_for(page):
			sheets.ask([page],true)
			showcase_start = clock
			return
	var t = loop-1.75
	var distance = GIANT.stride(self,art)*GIANT.preview_strides(self,art)
	var travel = clampf(PITCH.x*distance*zoom/actual,266,412)
	var start_x = 787-travel
	var v = Vector2(start_x,455)
	var frame = 0
	var state = "대기"
	if loop>=.64 and loop<1.75:
		state = "이동"
		var progress = (loop-.64)/1.11
		var step = GIANT.route_step(self,art,progress*distance,distance) if GIANT.grounded_flyer(self,art) else progress*distance
		frame = GIANT.travel_frame(self,art,step,progress)
		var rise = GIANT.float_height(self,art,progress*distance,distance)
		var lift = minf(rise*.64,53) if flies else rise*zoom
		v.y -= lift
		v += GIANT.travel_offset(self,art,frame,1,zoom,lift)
		v.x += travel*progress
	elif t>=0 and t<.80:
		state = "마법" if art==14 else ("화염 숨결" if STRIKES.breath(unit) else ("사격" if bow else "공격"))
		frame = attack_frame(art,t,bow)
		v.x += travel if bow else travel+lunge(t)*360
	elif loop>=2.55 and loop<3.23:
		state = "방어"
		frame = 4
		v.x += travel
	elif loop>=3.23 and loop<3.56:
		state = "피격"
		frame = 3
		v.x += travel-50*smoothstep(3.23,3.48,loop)
	elif loop>=3.56 and loop<4.02:
		state = "전투 불능"
		frame = 9
		v.x += travel-50
	elif loop>=4.02:
		v.x += (travel-50)*(1-smoothstep(4.02,4.47,loop))
		frame = 4 if loop<4.18 else (7 if loop<4.39 else 0)
	if order_time>=0 or special_only:
		state = "특수 동작"
		v = Vector2(640 if special_only else start_x,455)
		frame = signals.frame(self,art,order_time)
	if pose_idx>=0:
		frame = POSES[pose_idx]
		state = "%s   %d/%d"%[CAPTIONS[pose_idx],pose_idx+1,POSES.size()]
		v = Vector2(640,455)
	var water = SHOWCASE[art]==GIANT.WATCHER
	if SHOWCASE[art] in GIANT.FELL:
		zoom = minf(3.0,headroom/extent)
	if water:
		zoom = minf(zoom,3.0)
	if compare:
		var ref = MOUNTED if mounted(art) or companies.kit(art)=="wyvern" else 7
		if art==ref:
			ref = 7 if art==MOUNTED else MOUNTED
		if style_pair:
			ref = SHOWCASE.find("dain" if SHOWCASE[art]=="dain_boar" else "dain_boar")
		var ref_height=maxf(GIANT.display_height(self,ref),signals.top(ref))
		zoom = minf(zoom,minf(3.0,312.0/ref_height)*actual)
		v.x=854+clampf(v.x-640,-30,30)
		var ref_pos = Vector2(v.x-452,455 if flies else v.y)
		draw_set_transform(Vector2(ref_pos.x,455),0,Vector2(1,.18))
		draw_circle(Vector2.ZERO,96,Color("000000ad"))
		draw_set_transform(Vector2.ZERO)
		var ref_frame = 1 if frame==GIANT.GLIDE else frame
		pose(ref,ref_frame,ref_pos,1,Color.WHITE,zoom/actual)
		label(roster[SHOWCASE[ref]].name,252,146,21,GOLD,300)
		label(unit.name,707,146,hud.fit(unit.name,300,21),PALE,300)
	draw_set_transform(Vector2(v.x,455),0,Vector2(1,.18))
	var above = clampf((455-v.y)/53,0,1) if flies else 0.0
	draw_circle(Vector2.ZERO,(111 if art==MOUNTED else 102)*(1.0-above*.48),Color(0,0,0,.68-above*.34))
	draw_set_transform(Vector2.ZERO)
	var shooting = bow and pose_idx<0 and not special_only and order_time<0 and t>=0 and t<1.48
	pose(art,frame,v,1,Color.WHITE,zoom,0,0,self,shooting,-1,0 if pose_idx<0 and state in ["대기","방어"] else -1)
	if pose_idx<0 and order_time>=0:
		base = Transform2D(0,Vector2(zoom,zoom),0,v)
		draw_set_transform_matrix(base)
		signals.accent(self,art,Vector2.ZERO,1,HEIGHTS[art],order_time)
		base = Transform2D.IDENTITY
		draw_set_transform_matrix(base)
	if not special_only and pose_idx<0 and t>=0 and t<(.8 if SHOWCASE[art]==GIANT.WATCHER else .56):
		base = Transform2D(0,Vector2(zoom,zoom),0,Vector2(v.x,v.y-HEIGHTS[art]*zoom*.50))
		draw_set_transform_matrix(base)
		swing_fx(Vector2.ZERO,Vector2(140 if bow else 69,0),t,art,bow)
		base = Transform2D.IDENTITY
		draw_set_transform_matrix(base)
	stage_state = state

func entry_arrows(c,direction):
	var p=pos(c)+direction*sin(clock*5)*3
	var across=direction.orthogonal()*10
	for k in 2:
		var tip=p+direction*(6-k*11)
		var base=tip-direction*9
		draw_colored_polygon(PackedVector2Array([base+across,base+across-direction*5,tip-direction*5,base-across-direction*5,base-across,tip]),RED)
