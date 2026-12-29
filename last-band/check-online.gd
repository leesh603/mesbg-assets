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
		v.press(["shop",0])
		v.press(["equip","plate"])
		v.press(["equip",""])
		assert(v.equipment[0]=="")
		v.press(["equip","guardian_feather"])
		v.press(["equip","plate"])
		assert(v.equipment[0]=="plate")
		v.press("ready")
	await until(func():return guest.state and host.state and not host.dirty,"start")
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
		v.press("guard")
		await until(func():return guest.state.locked==-1 and host.state.locked==-1 and not host.dirty,"guard")
	for v in clients:
		v.leave()
		v.open()
		v.press("resume")
	await until(func():return host.state and guest.state and guest.enabled(),"resume")
	assert(host.state.rev==5 and guest.state.rev==5)
	for v in clients:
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
	guest.press("resign")
	guest.press("giveup")
	await until(func():return host.state.winner==1 and guest.state.winner==1,"surrender")
	print("PASS two clients: reversed sides, join, lock, moves, guards, both reconnect, 700 gold, gear, forms, auto on/off, guest resignation")
	for v in clients:
		v.leave()
		v.g.free()
	quit()
