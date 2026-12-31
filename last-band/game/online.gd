extends RefCounted
const Rules = preload("res://versus_rules.gd")
const UI = preload("res://versus_view.gd")
const MODE = "warband-4"
const AUTO = preload("res://versus_auto.gd")
const KEYS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const SAMPLE = [
	["aragorn","boromir","legolas","gimli","theoden","gondor_archer","mt_spear","rohan_rider"],
	["witchking_fellbeast","gothmog","saruman","nazgul_sword","orc_captain","orc_archer","uruk_berserker","orc_sword"]
]
var api = "https://lwb-server.justzeon.workers.dev"
var file = "user://versus.json"
var g
var rules = Rules.new()
var view = UI.new()
var phase = "lobby"
var practice = false
var player = 0
var other_band = {}
var preview = {}
var slot = ""
var choosing_spell = false
var dice = 1
var resources = {}
var unavailable = {}
var report = true
var tile = -1
var code = ""
var typed = ""
var token = ""
var saved = {}
var host = false
var side = 0
var message = ""
var band = []
var equipment = []
var shop = -1
var forms = {}
var automatic = false
var auto_delay = 0.0
var speed = 1
var speed_pending = false
var speed_ack = 0
var speed_request = 0
var recent = []
var playback = []
var fx = preload("res://versus_fx.gd").new()
var legacy = false
var pool = []
var page = 0
var category = 0
var choosing = false
var houses = []
var house = ""
var ready = false
var joined = false
var rival = false
var state = {}
var selected = -1
var actions = {}
var parents = {}
var confirm = -1
var resign = false
var age = 0.0
var delay = 0.0
var cursor = 0
var request
var pending = ""
var dirty = false
var outgoing = {}
var sent = false
var waiting = 0.0
var stopped = false

func leave():
	if is_instance_valid(request):
		request.cancel_request()
		request.queue_free()
	request = null
	g.run.screen = "title"

func open(prefill=""):
	leave()
	g.run.screen = "online"
	rules.roster = g.roster
	rules.campaign.roster = g.roster
	phase = "lobby"
	practice = false
	other_band = {}
	host = false
	message = ""
	typed = ""
	saved = {}
	pending = ""
	side = 0
	state = {}
	band = []
	equipment = []
	shop = -1
	legacy = false
	automatic = false
	speed = 1
	speed_pending = false
	speed_ack = 0
	speed_request = 0
	playback.clear()
	recent.clear()
	rules.budget = Rules.GOLD
	rules.arena = 1
	rules.full = true
	house = ""
	choosing = false
	code = ""
	token = ""
	ready = false
	joined = false
	rival = false
	dirty = false
	outgoing = {}
	sent = false
	cursor = 0
	resign = false
	stopped = false
	delay = 0
	if FileAccess.file_exists(file):
		var data = JSON.parse_string(FileAccess.get_file_as_string(file))
		if data is Dictionary and data.get("code") is String and data.get("token") is String and data.token.length()==24 and clean(data.code)==data.code and data.code.length()==6:
			saved = data
	typed = clean(prefill)
	load_art(["aragorn","witchking_foot"])

func clean(value):
	var result = ""
	for ch in value.to_upper():
		if ch in KEYS:result += ch
		if result.length()==6:break
	return result

func key(event):
	if phase!="lobby" or not event.pressed or pending:return
	if event.keycode==KEY_BACKSPACE:press("erase")
	elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]:press("join")
	elif event.unicode>0:typed = clean(typed+String.chr(event.unicode))

func send(op,path,method=HTTPClient.METHOD_GET,data={}):
	if pending or stopped:return
	request = HTTPRequest.new()
	request.timeout = 8
	g.add_child(request)
	pending = op
	request.request_completed.connect(finish,CONNECT_ONE_SHOT)
	var get_only = method==HTTPClient.METHOD_GET
	var headers = PackedStringArray([] if get_only else ["Content-Type: application/json"])
	var err = request.request(api+"/room"+path,headers,method,"" if get_only else JSON.stringify(data))
	if err!=OK:finish(-1,0,[],PackedByteArray())

# In practice the two editable bands swap places in the same shop. Keep the
# local player's seat separate from the side currently being edited.
func practice_draft():
	practice = true
	player = side
	other_band = AUTO.company(rules,1-side)
	phase = "draft"
	filter(0)

func swap_bands():
	var current = {"ids":band,"gear":equipment}
	band = other_band.ids
	equipment = other_band.gear
	other_band = current
	side = 1-side
	shop = -1
	choosing = false
	house = ""
	filter(0)

func practice_start():
	if side!=player or not rules.valid(band,side,equipment):return
	if not rules.valid(other_band.ids,1-side,other_band.gear):return
	var teams = [{"ids":band,"gear":equipment},other_band]
	if side==1:teams.reverse()
	state = rules.start(teams[0].ids,teams[1].ids,teams[0].gear,teams[1].gear)
	phase = "draft"
	automatic = false
	shop = -1
	changed()

func think(dt):
	var cpu = practice and state.turn!=side
	if resign or not enabled() or (not cpu and (not automatic or state.turn!=side)):return
	auto_delay -= dt
	if auto_delay>0:return
	var plan = AUTO.choose(rules,state,state.turn)
	if cpu and plan:
		plan.rev = state.rev
		if rules.order(state,state.turn,plan):changed()
	elif plan:
		select(plan.actor)
		command(plan.kind,plan.to,plan)

# Room pace travels separately from command revisions. Changing speed must
# never consume an activation or invalidate a move already on the wire.
func cycle_speed():
	if stopped or state.winner!=-1:return
	speed = speed%3+1
	if practice:return
	speed_pending = true
	delay = 0

func settings():
	var version = (MODE if rules.full else "warband-3") if rules.arena else ("warband-1" if legacy else "warband-2")
	return {"mode":version,"gold":rules.budget,"host_side":side,"arena":rules.arena,"speed":speed,"ack":speed_ack}

func send_speed():
	speed_pending = false
	if host:
		send("pace","/"+code+"/settings",HTTPClient.METHOD_POST,{"token":token,"settings":settings()})
	else:
		send("pace","/"+code+"/cmd",HTTPClient.METHOD_POST,{"token":token,"cmd":{"kind":"pace","speed":speed}})

func tick(dt):
	var elapsed = dt*speed
	# Even a slow mobile frame at 3x must show contact before the recoil.
	if phase=="battle" and fx.kind in ["hit","power"] and age<fx.contact:
		elapsed = minf(elapsed,fx.contact-age)
		if fx.kind=="hit" and fx.result.ranged and not fx.spell and fx.source.get("javelin",false):
			elapsed = rules.JAVELIN.advance(dt,elapsed,age,g.LOOSE,fx.contact)
	age += elapsed
	if phase=="battle":
		fx.advance(self)
		if playback and age>=fx.duration:
			state = playback.pop_front()
			changed()
	delay -= dt
	if sent:waiting += dt
	if phase=="battle" and not pending and not message:think(elapsed)
	if practice or pending or stopped or phase=="lobby" or delay>0:return
	if dirty:
		var wire = state.duplicate()
		wire.recent = recent.slice(0,-1)
		send("sync","/"+code+"/state",HTTPClient.METHOD_PUT,{"token":token,"seq":state.rev,"state":wire})
	elif state and state.winner!=-1:return
	elif speed_pending:send_speed()
	elif playback:return
	elif outgoing and not sent:
		send("cmd","/"+code+"/cmd",HTTPClient.METHOD_POST,{"token":token,"cmd":outgoing})
	elif host and state:
		if age<fx.duration:return
		send("orders","/"+code+"/cmds?token="+token+"&since="+str(cursor))
	else:
		send("room","/"+code+"?token="+token+"&since="+str(int(state.get("rev",0))))

func finish(result,status,_headers,body):
	request.queue_free()
	request = null
	var op = pending
	pending = ""
	delay = .52/speed if state else 1.25
	var data = JSON.parse_string(body.get_string_from_utf8()) if status==200 else null
	if result!=HTTPRequest.RESULT_SUCCESS or not data is Dictionary:
		delay = 2
		if op=="pace":speed_pending = true
		message = "서버 연결 실패 · 다시 시도하세요" if phase=="lobby" or op=="band" else "연결 확인 중 · 자동 재시도"
		if status in [403,404,409]:
			message = {403:"접속을 거부했습니다",404:"방 코드 확인 필요 · 만료 또는 없는 방",409:"이미 두 명이 참가한 방입니다"}[status]
			stopped = phase!="lobby"
		return
	message = ""
	match op:
		"create","join":
			host = data.role=="host"
			if op=="create":code = data.code
			else:
				if not compatible(data.settings):return
				side = int(data.settings.host_side) if host else 1-int(data.settings.host_side)
			token = data.token
			saved = {"code":code,"token":token}
			var f = FileAccess.open(file,FileAccess.WRITE)
			if f:f.store_string(JSON.stringify(saved))
			phase = "loading"
			delay = 0
		"band":
			ready = true
			delay = 0
		"room":receive_room(data)
		"sync":
			dirty = false
			delay = 0
		"pace":
			if not host:speed_request = int(data.n)
			delay = 0
		"cmd":
			sent = true
			waiting = 0.0
			delay = .3/speed
		"orders":
			for item in data.cmds:
				cursor = int(item.n)
				if item.cmd is Dictionary and item.cmd.get("kind")=="pace":
					if cursor>speed_ack and Rules.integer(item.cmd.get("speed"),4) and item.cmd.speed>0:
						speed_ack = cursor
						speed = int(item.cmd.speed)
						speed_pending = true
					continue
				if rules.order(state,1-side,item.cmd):
					publish()
					break
	if dirty or speed_pending or (outgoing and not sent):delay = 0

func compatible(settings):
	if settings is Dictionary and Rules.integer(settings.get("host_side"),2):
		legacy = settings.get("mode")=="warband-1" and settings.get("gold")==Rules.GOLD
		var version = settings.get("mode")
		var map_id = settings.get("arena",1) if version in [MODE,"warband-3"] else 0
		var valid_map = Rules.integer(map_id,Rules.MAPS.size()) and map_id>0
		if legacy or ((version=="warband-2" or (version in [MODE,"warband-3"] and valid_map)) and Rules.valid_budget(settings.get("gold"))):
			rules.full = version==MODE
			rules.arena = int(map_id)
			rules.budget = int(settings.gold)
			return true
	message = "이 버전의 대전 방이 아닙니다"
	stopped = phase!="lobby"
	return false

func valid_band(data,team):
	if not data is Dictionary:return false
	var gear = data.get("gear",[])
	return (not legacy or gear==[]) and rules.valid(data.get("ids"),team,gear)

func receive_room(data):
	if not compatible(data.settings):return
	joined = data.guest
	var ack = data.settings.get("ack",0)
	var pace = data.settings.get("speed",1)
	if Rules.integer(ack,10000000) and ack>=speed_request and not speed_pending and Rules.integer(pace,4) and pace>0:
		speed_ack = int(ack)
		speed = int(pace)
	if data.get("state")!=null:
		if not rules.snapshot(data.state) or data.state.rev!=data.seq or data.state.get("arena",0)!=rules.arena:
			message = "대전 데이터 오류"
			stopped = true
			return
		# Replay consecutive actions missed between two polls. Never replay
		# an old battle on reconnect or allow input on an intermediate frame.
		var history = data.state.get("recent",[])
		data.state.erase("recent")
		if state and history is Array:
			var next_rev = state.rev+1
			for prior in history.slice(-5):
				if rules.snapshot(prior) and prior.get("arena",0)==rules.arena and prior.rev==next_rev and prior.rev<data.seq:
					playback.append(prior)
					next_rev += 1
			if next_rev!=data.seq:playback.clear()
		outgoing = {}
		sent = false
		if not state:
			state = data.state
			changed()
			if host:recent.append(state.duplicate(true))
		else:
			playback.append(data.state)
		return
	if state:
		if sent and waiting>8:message = "방장 응답 대기 · 방장이 접속해야 진행됩니다"
		return
	var mine = data.hostBand if host else data.guestBand
	var other = data.guestBand if host else data.hostBand
	rival = valid_band(other,1-side)
	if phase=="loading":
		phase = "draft"
		filter(0)
	if valid_band(mine,side):
		band = mine.ids
		equipment = mine.get("gear",[])
		while equipment.size()<band.size():equipment.append("")
		shop = -1
		ready = true
	if other!=null and not rival:message = "상대 편성 오류"
	if host and ready and rival:
		var good = other if side else mine
		var evil = mine if side else other
		state = rules.start(good.ids,evil.ids,good.get("gear",[]),evil.get("gear",[]))
		publish()

func publish():
	recent.append(state.duplicate(true))
	if recent.size()>6:recent.pop_front()
	dirty = true
	delay = 0
	changed()

func changed():
	if phase!="battle":
		load_art(state.units.map(func(a):return a.id))
		g.sound(preload("res://war_horn.wav"),-12)
	age = 0
	fx.begin(self,phase=="battle")
	phase = "battle"
	auto_delay = .26
	if state.winner!=-1:
		automatic = false
		report = true
	resign = false
	select(int(state.locked) if state.turn==side else -1)

func select(i):
	slot = ""
	choosing_spell = false
	resources = {}
	unavailable = {}
	tile = -1
	selected = i
	confirm = -1
	parents = {}
	actions = rules.options(state,i,parents) if state.turn==side else {}

	if Rules.campaign_mode(state) and Rules.ready(state,i):
		var u = rules.campaign.prepare(rules,state,i)
		resources = {"m":int(u.m),"will":int(u.will),"ap":rules.campaign.ap}
		for key in rules.book(state.units[i]):
			var why = rules.campaign.reason(key)
			if not why and not rules.campaign.options(key):
				why = "발동 조건 미충족" if key=="act" else "대상 없음"
			unavailable[key] = why

func enabled():
	return not stopped and not outgoing and not dirty and not playback and state.winner==-1 and age>=fx.duration

func command(kind,dest=0,plan={}):
	if not enabled() or (kind=="giveup" and not resign):return
	var c = {"kind":kind,"rev":state.rev,"actor":selected,"to":dest}
	if kind=="cast" and Rules.campaign_mode(state):
		c.spell = plan.get("spell",slot)
		c.dice = plan.get("dice",dice)
	if practice:
		if rules.order(state,side,c):changed()
	elif host:
		if rules.order(state,side,c):publish()
	else:
		confirm = -1
		outgoing = c
		delay = 0

func choose_power(key):
	if not enabled() or automatic or resign or not Rules.ready(state,selected):return
	var a = state.units[selected]
	if not state.get("arena",0):return
	if Rules.campaign_mode(state):
		if key=="cast":
			if rules.book(a).size()<=int(rules.book(a).has("act")):return
			select(selected)
			choosing_spell = true
			actions = {}
			return
		if not rules.book(a).has(key):return
		choosing_spell = false
		dice = clampi(resources.will,1,2)
	elif key not in rules.book(a) or a[key]:return
	if slot==key:
		select(selected)
		return
	slot = key
	confirm = -1
	tile = -1
	actions = rules.targets(state,selected,slot)
	if Rules.campaign_mode(state):
		for c in actions:actions[c] = "act" if key=="act" else "cast"
		if actions and (key=="act" or rules.book(a)[key].aim=="self"):cell(actions.keys()[0])

func cast_chance():
	rules.campaign.prepare(rules,state,selected)
	return roundi(100*rules.campaign.odds(slot,Rules.xy(confirm),dice))

func cell(n):
	if resign or automatic or choosing_spell or not enabled():return
	tile = n
	if n in actions:
		if confirm==n:command(actions[n],n)
		else:
			confirm = n
			if slot and Rules.campaign_mode(state):
				preview = {"support":true}
				if slot!="act":preview.chance = cast_chance()
			elif slot and rules.book(state.units[selected])[slot].aim in ["ally","foe","heal"]:
				preview = {"support":true}
			elif actions[n]!="move":
				preview = rules.forecast(state,selected,Rules.at(state,n),slot)
			else:
				var after = state.duplicate(true)
				after.units[selected].cell = n
				after.locked = selected
				if Rules.campaign_mode(state):
					after = state.duplicate(true)
					rules.order(after,side,{"actor":selected,"kind":"move","rev":after.rev,"to":n})
				preview = {"targets":rules.options(after,selected).keys(),"path":Rules.route(parents,n)}
		return
	if slot:
		confirm = -1
		return
	var i = Rules.at(state,n)
	if i<0:
		confirm = -1
		return
	if state.locked==-1 or state.turn!=side:
		select(i)
	else:confirm = -1

func load_art(ids):
	g.sheets.ask(g.companies.names(ids,g,false),true)

func filter(n):
	category = n
	pool = []
	forms = {}
	houses = [""]
	for id in g.roster:
		var u = g.roster[id]
		if u.side!=Rules.SIDES[side] or u.price>rules.budget:continue
		if u.faction not in houses:houses.append(u.faction)
		if house and u.faction!=house:continue
		if n==1 and not u.hero:continue
		if n==2 and u.hero:continue
		if n==3 and Rules.reach(u)==1:continue
		if n==4 and not ("mounted" in u.traits or "flying" in u.traits):continue
		if u.unique:
			if not forms.has(u.unique):
				forms[u.unique] = []
				pool.append(id)
			forms[u.unique].append(id)
			if id in band:pool[pool.find(forms[u.unique][0])] = id
		else:pool.append(id)
	turn_page(0)

func turn_page(n):
	page = posmod(n,maxi(1,ceili(pool.size()/6.0)))
	load_art(pool.slice(page*6,page*6+6))

func change_form(idx):
	var id = pool[idx]
	var group = forms[g.roster[id].unique]
	var next = group[(group.find(id)+1)%group.size()]
	pool[idx] = next
	load_art([next])

func member(id):
	var key = g.roster[id].unique
	if key:
		for i in band.size():
			if g.roster[band[i]].unique==key:return i
	return -1

func can_hire(id):
	var index = member(id)
	if index<0:return rules.valid(band+[id],side,equipment+[""])
	if band[index]==id:return false
	var swapped = band.duplicate()
	swapped[index] = id
	return rules.valid(swapped,side,equipment)

func hire(id):
	if not can_hire(id):return
	var index = member(id)
	if index>=0:
		band[index] = id
	else:
		band.append(id)
		equipment.append("")

func can_equip(item):
	if legacy or shop<0 or shop>=band.size():return false
	var next = equipment.duplicate()
	next[shop] = item
	return rules.valid(band,side,next)

func press(arg):
	var keyname = arg[0] if arg is Array else arg
	var val = arg[1] if arg is Array else null
	if keyname=="exit":
		leave()
		return
	if keyname=="back":
		open()
		return
	if phase=="battle":
		match keyname:
			"cell":cell(val)
			"act","cast":choose_power(keyname)
			"spell":
				if choosing_spell:choose_power(val)
			"dice":
				if slot and slot!="act" and resources:
					dice = clampi(dice+val,1,mini(4,resources.will))
					if confirm>=0:preview.chance = cast_chance()
			"report":
				if state.winner!=-1:report = not report
			"cancel":
				if slot or choosing_spell:select(selected)
				else:confirm = -1
			"confirm":
				if confirm>=0:cell(confirm)
			"again","edit":
				if not practice or state.winner==-1:return
				if keyname=="again":practice_start()
				else:
					phase = "draft"
					state = {}
					filter(0)
			"speed":cycle_speed()
			"auto":
				if not stopped and not resign and state.winner==-1:
					automatic = not automatic
					auto_delay = .6
					select(selected)
			"resign":
				automatic = false
				resign = not resign
			"giveup":command("giveup")
			"guard":
				if not automatic and not resign and Rules.ready(state,selected) and state.turn==side:command("guard")
		return
	if stopped or pending in ["join","create","band"]:return
	if phase=="lobby":
		message = ""
		match keyname:
			"side":side = val
			"arena":rules.arena = 1+posmod(rules.arena-1+val,Rules.MAPS.size()-1)
			"budget":rules.budget = clampi(rules.budget+val*Rules.STEP,Rules.MIN_GOLD,Rules.MAX_GOLD)
			"key":typed = clean(typed+val)
			"erase":typed = typed.left(-1)
			"practice":practice_draft()
			"create":send("create","",HTTPClient.METHOD_POST,{"settings":settings()})
			"resume","join":
				code = saved.code if keyname=="resume" else typed
				if code.length()==6:
					send("join","/"+code+"/join",HTTPClient.METHOD_POST,{"token":saved.token if saved.get("code")==code else ""})
	elif phase=="draft" and not ready:
		match keyname:
			"swap":
				if practice:swap_bands()
			"houses":choosing = not choosing
			"house":
				house = val
				choosing = false
				filter(0)
			"filter":filter(val)
			"page":turn_page(page+val)
			"form":change_form(val)
			"add":hire(val)
			"shop":
				choosing = false
				shop = val
			"equip":
				if can_equip(val):equipment[shop] = val
			"remove":
				band.remove_at(val)
				equipment.remove_at(val)
				shop = -1
			"clear","sample":
				shop = -1
				band = []
				equipment = []
				if keyname=="sample":
					if practice:
						var draft = AUTO.company(rules,side)
						band = draft.ids
						equipment = draft.gear
						filter(category)
					else:
						for id in SAMPLE[side]:hire(id)
			"ready":
				if practice:
					if side!=player:swap_bands()
					else:practice_start()
					return
				if rules.valid(band,side,equipment):
					shop = -1
					if pending=="room":
						request.cancel_request()
						request.queue_free()
						pending = ""
					send("band","/"+code+"/band",HTTPClient.METHOD_POST,{"token":token,"band":{"ids":band,"gear":[] if legacy else equipment}})

func draw(menu):
	view.draw(menu,self)
