extends SceneTree
# Integration test against an isolated local instance of lwb-worker. Never
# write test rooms to the public service. Pass the local port after --.
var clients = []
func _initialize():call_deferred("go")

func until(condition,label):
	for i in 800:
		if condition.call():return
		for v in clients:
			if v.g.run.screen=="online":v.tick(.15)
		await create_timer(.01).timeout
	for v in clients:print(label,": ",v.phase," ",v.pending," ",v.message)
	quit(1)
	await process_frame

func go():
	var args = OS.get_cmdline_user_args()
	if not args or not args[0].is_valid_int():
		print("Run with -- PORT for a local lwb-worker")
		quit(2)
		return
	for i in 2:
		var g = load("res://main.tscn").instantiate()
		root.add_child(g)
		g.set_process(false)
		var v = g.online
		v.api = "http://127.0.0.1:"+args[0]
		v.file = "user://test-versus-%d.json"%i
		v.open()
		clients.append(v)
	var host = clients[0]
	var guest = clients[1]
	host.press(["side",1])
	host.press(["budget",1])
	host.press(["arena",1])
	host.press("create")
	await until(func():return host.phase=="draft","create")
	guest.typed = host.code
	guest.press("join")
	await until(func():return guest.phase=="draft" and host.joined,"join")
	assert(guest.side==0 and host.side==1)
	for v in clients:
		assert(v.rules.budget==700)
		if v==guest:
			assert(v.pool[0]=="glorfindel_mounted" and "glorfindel_foot" not in v.pool)
			v.press(["add",v.pool[0]])
			v.press(["form",0])
			v.press(["add",v.pool[0]])
			assert(v.band==["glorfindel_foot"])
		for faction in v.houses.duplicate():
			v.press(["house",faction])
			assert(v.pool.size()>0)
			for id in v.pool:assert(not faction or v.rules.roster[id].faction==faction)
		v.press("sample")
		if v==guest:
			v.band[0] = "legolas"
			v.band[2] = "aragorn"
		v.press(["shop",0])
		v.press(["equip","plate"])
		v.press(["equip",""])
		assert(v.equipment[0]=="")
		v.press(["equip","guardian_feather"])
		v.press(["equip","plate"])
		assert(v.equipment[0]=="plate")
		v.press("ready")
	await until(func():return guest.state and host.state and not host.dirty,"start")
	var initial_turn = host.state.turn
	host.press("speed")
	await until(func():return guest.speed==2,"host pace")
	guest.press("speed")
	await until(func():return host.speed==3 and guest.speed_ack>0 and guest.speed==3,"guest pace")
	for v in clients:assert(v.state.rev==1 and v.state.turn==initial_turn)
	for n in 2:
		await until(func():return guest.enabled() and host.enabled(),"turn")
		var v = host if host.state.turn==1 else guest
		var i = 8 if v.side else 0
		var dest = 40 if v.side else 36
		v.cell(v.state.units[i].cell)
		v.cell(dest)
		v.cell(dest)
		await until(func():return host.state.locked==i and guest.state.locked==i and guest.enabled() and host.enabled(),"move")
		assert(guest.state.units[i].cell==dest)
		var slot = "sap" if v.side else "act"
		if v.side:
			v.press("cast")
			assert(v.choosing_spell and v.rules.book(v.state.units[i]).size()==6)
			v.press(["spell",slot])
			v.cell(host.state.units[0].cell)
			assert(v.preview.chance>0)
			v.press(["dice",-1])
			assert(v.dice==1)
		else:v.press("act")
		assert(v.slot==slot and v.confirm>=0)
		v.press("confirm")
		await until(func():return guest.state.event.get("power")==slot and host.state.event.get("power")==slot and host.enabled() and guest.enabled(),"ability")
		for client in clients:
			assert(client.state.locked==i and client.state.units[i].uses==1)
			if v.side:assert(client.state.event.dice==1)
			else:assert(client.state.units[i].again==2)
		v.press("guard")
		await until(func():return guest.state.locked==-1 and host.state.locked==-1 and not host.dirty,"end turn")
	for v in clients:
		v.leave()
		v.open()
		v.press("resume")
	await until(func():return host.state and guest.state and guest.enabled(),"resume")
	assert(host.state.rev==7 and guest.state.rev==7)
	for v in clients:
		assert(v.speed==3 and v.rules.arena==2 and v.state.arena==2)
		assert(v.state.units[0].act and v.state.units[8].cast)
		assert(v.state.units[0].mods.aimed==1 and v.state.units[0].m==2)
		assert(v.state.units[8].record==host.state.units[8].record)
		assert(v.rules.budget==700 and v.state.units[0].gear=="plate" and v.state.units[8].gear=="plate")
		v.press("auto")
	await until(func():return host.state.rev>=11 and guest.state.rev>=11,"both auto")
	for v in clients:v.press("auto")
	await until(func():return host.enabled() and guest.enabled() and host.state.rev==guest.state.rev,"manual")
	var rev = host.state.rev
	for i in 20:
		for v in clients:v.tick(.1)
		await create_timer(.01).timeout
	assert(host.state.rev==rev and guest.state.rev==rev)
	host.press("speed")
	await until(func():return guest.speed==1 and guest.enabled(),"normal pace")
	assert(host.state.rev==rev and guest.state.rev==rev)
	guest.press("resign")
	guest.press("giveup")
	await until(func():return host.state.winner==1 and guest.state.winner==1,"surrender")
	check_playback(guest)
	print("PASS two clients: reversed sides, join, lock, moves, arena, spell and deed, both reconnect, 700 gold, gear, forms, shared 1/2/3x, auto on/off, guest resignation")
	for v in clients:
		v.leave()
		v.g.free()
	quit()

# A single poll can span an entire move and attack. Reproduce that packet
# without a live timer or an extra request to the Worker.
func check_playback(v):
	v.open()
	v.delay = 100
	v.state = v.rules.start(v.SAMPLE[0],v.SAMPLE[1])
	v.state.turn = 0
	v.state.units[8].cell = 38
	v.changed()
	var move = v.state.duplicate(true)
	assert(v.rules.order(move,0,{"kind":"move","actor":0,"to":37,"rev":1}))
	assert(move.event.path.front()==move.event.from and move.event.path.back()==37)
	var hit = move.duplicate(true)
	assert(v.rules.order(hit,0,{"kind":"hit","actor":0,"to":38,"rev":2}))
	hit.units[8].hp = 0
	hit.event.victim = 8
	hit.event.loss = move.units[8].hp
	hit.recent = [move]
	var packet = {"guest":true,"settings":{"mode":v.MODE,"gold":600,"host_side":1,"speed":3},"seq":3,"state":hit}
	v.receive_room(JSON.parse_string(JSON.stringify(packet)))
	assert(v.playback.size()==2 and not v.enabled())
	v.tick(.11)
	assert(v.state.rev==2 and v.fx.kind=="move")
	v.tick(.1)
	assert(is_equal_approx(v.age,.3) and not v.enabled())
	v.tick(.4)
	assert(v.state.rev==3 and v.fx.kind=="hit" and v.fx.shown_hp(v,8)==hit.event.loss)
	v.tick(.5)
	assert(v.fx.shown_hp(v,8)==0 and v.fx.remaining(v,8)>0 and not v.enabled())
	v.tick(.5)
	assert(v.enabled() and v.fx.remaining(v,8)==0)
	hit.event.target = 999
	assert(not v.rules.snapshot(hit))
	move.event.path.append(-1)
	assert(not v.rules.snapshot(move))
	print("PASS batched move and attack, 3x timing, impact, HP, malformed event rejection")
