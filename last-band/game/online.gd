extends RefCounted
const Rules = preload("res://versus_rules.gd")
const UI = preload("res://versus_view.gd")
const MODE = "warband-1"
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
var code = ""
var typed = ""
var token = ""
var saved = {}
var host = false
var side = 0
var message = ""
var band = []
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
	phase = "lobby"
	message = ""
	typed = ""
	saved = {}
	pending = ""
	side = 0
	state = {}
	band = []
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

func tick(dt):
	age += dt
	delay -= dt
	if sent:waiting += dt
	if pending or stopped or phase=="lobby" or delay>0:return
	if dirty:
		send("sync","/"+code+"/state",HTTPClient.METHOD_PUT,{"token":token,"seq":state.rev,"state":state})
	elif state and state.winner!=-1:return
	elif outgoing and not sent:
		send("cmd","/"+code+"/cmd",HTTPClient.METHOD_POST,{"token":token,"cmd":outgoing})
	elif host and state:
		send("orders","/"+code+"/cmds?token="+token+"&since="+str(cursor))
	else:
		send("room","/"+code+"?token="+token+"&since="+str(int(state.get("rev",0))))

func finish(result,status,_headers,body):
	request.queue_free()
	request = null
	var op = pending
	pending = ""
	delay = .72 if state else 1.25
	var data = JSON.parse_string(body.get_string_from_utf8()) if status==200 else null
	if result!=HTTPRequest.RESULT_SUCCESS or not data is Dictionary:
		delay = 2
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
		"cmd":
			sent = true
			waiting = 0.0
			delay = .3
		"orders":
			for item in data.cmds:
				cursor = int(item.n)
				if rules.order(state,1-side,item.cmd):
					publish()
					break
	if dirty or (outgoing and not sent):delay = 0

func compatible(settings):
	if settings is Dictionary and settings.get("mode")==MODE and settings.get("gold")==Rules.GOLD and Rules.integer(settings.get("host_side"),2):return true
	message = "이 버전의 대전 방이 아닙니다"
	stopped = phase!="lobby"
	return false

func receive_room(data):
	if not compatible(data.settings):return
	joined = data.guest
	if data.get("state")!=null:
		if not rules.snapshot(data.state) or data.state.rev!=data.seq:
			message = "대전 데이터 오류"
			stopped = true
			return
		state = data.state
		outgoing = {}
		sent = false
		changed()
		return
	if state:
		if sent and waiting>8:message = "방장 응답 대기 · 방장이 접속해야 진행됩니다"
		return
	var mine = data.hostBand if host else data.guestBand
	var other = data.guestBand if host else data.hostBand
	rival = other is Dictionary and rules.valid(other.get("ids"),1-side)
	if phase=="loading":
		phase = "draft"
		filter(0)
	if mine is Dictionary and rules.valid(mine.get("ids"),side):
		band = mine.ids
		ready = true
	if other!=null and not rival:message = "상대 편성 오류"
	if host and ready and rival:
		state = rules.start(band if not side else other.ids,other.ids if not side else band)
		publish()

func publish():
	dirty = true
	delay = 0
	changed()

func changed():
	if phase!="battle":
		load_art(state.units.map(func(a):return a.id))
		g.sound(preload("res://war_horn.wav"),-12)
	elif state.event.kind=="move":g.sound(preload("res://boot.wav"),-10)
	elif state.event.kind=="hit":
		g.sound(preload("res://arrow_release.wav") if state.event.shot else preload("res://sword_armor.wav"),-8)
	phase = "battle"
	resign = false
	age = 0
	select(int(state.locked) if state.turn==side else -1)

func select(i):
	selected = i
	confirm = -1
	actions = rules.options(state,i) if state.turn==side else {}

func enabled():
	return not stopped and not outgoing and not dirty and state.winner==-1 and age>.36

func command(kind,dest=0):
	if not enabled() or (kind=="giveup" and not resign):return
	var c = {"kind":kind,"rev":state.rev,"actor":selected,"to":dest}
	if host:
		if rules.order(state,side,c):publish()
	else:
		outgoing = c
		delay = 0

func cell(n):
	if resign or not enabled():return
	if n in actions:
		if confirm==n:command(actions[n],n)
		else:confirm = n
		return
	var i = Rules.at(state,n)
	if state.locked==-1 or state.turn!=side:
		select(i)
	else:confirm = -1

func load_art(ids):
	g.sheets.ask(g.companies.names(ids,g,false),true)

func filter(n):
	category = n
	pool = []
	houses = [""]
	for id in g.roster:
		var u = g.roster[id]
		if u.side!=Rules.SIDES[side] or u.price>Rules.GOLD:continue
		if u.faction not in houses:houses.append(u.faction)
		if house and u.faction!=house:continue
		if n==1 and not u.hero:continue
		if n==2 and u.hero:continue
		if n==3 and Rules.reach(u)==1:continue
		if n==4 and not ("mounted" in u.traits or "flying" in u.traits):continue
		pool.append(id)
	turn_page(0)

func turn_page(n):
	page = posmod(n,maxi(1,ceili(pool.size()/6.0)))
	load_art(pool.slice(page*6,page*6+6))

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
			"resign":resign = not resign
			"giveup":command("giveup")
			"guard":
				if Rules.ready(state,selected) and state.turn==side:command("guard")
		return
	if stopped or pending in ["join","create","band"]:return
	if phase=="lobby":
		message = ""
		match keyname:
			"side":side = val
			"key":typed = clean(typed+val)
			"erase":typed = typed.left(-1)
			"create":send("create","",HTTPClient.METHOD_POST,{"settings":{"mode":MODE,"gold":Rules.GOLD,"host_side":side}})
			"resume","join":
				code = saved.code if keyname=="resume" else typed
				if code.length()==6:
					send("join","/"+code+"/join",HTTPClient.METHOD_POST,{"token":saved.token if saved.get("code")==code else ""})
	elif phase=="draft" and not ready:
		match keyname:
			"houses":choosing = not choosing
			"house":
				house = val
				choosing = false
				filter(0)
			"filter":filter(val)
			"page":turn_page(page+val)
			"add":
				if rules.valid(band+[val],side):band.append(val)
			"remove":band.remove_at(val)
			"clear":band = []
			"sample":band = SAMPLE[side].duplicate()
			"ready":
				if rules.valid(band,side):
					if pending=="room":
						request.cancel_request()
						request.queue_free()
						pending = ""
					send("band","/"+code+"/band",HTTPClient.METHOD_POST,{"token":token,"band":{"ids":band}})

func draw(menu):
	view.draw(menu,self)
