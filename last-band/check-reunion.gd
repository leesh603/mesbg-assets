extends SceneTree

func _initialize():call_deferred("go")

func frame(g,label=""):
	for i in 12:
		g.clock += .13
		g.queue_redraw()
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
	var args = OS.get_cmdline_user_args()
	if label and args:root.get_texture().get_image().save_png(args[0]+"/"+label+".png")

func press(g,action,number):
	var hits = g.hud.menu.buttons.filter(func(b):return b[1]==action and (b[2][1] if action=="seek" else b[2])==number)
	assert(hits)
	g.tap(hits[0][0].get_center())

func go():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var r = g.run
	r.file = "user://qa-reunion.json"
	g.suspend.file = "user://qa-reunion.dat"
	g.suspend.on = false
	seed(440)
	r.fresh()
	r.state.merge({sound=false,music=0,draft=false,goal=70,cleared=10},true)
	r.refresh()
	var j = r.journey
	var s = r.state
	r.enlist("gondor_archer")
	var friend = s.army[0]
	for i in 24:
		r.enlist(["mt_spear","mt_swordshield","gondor_archer","rohan_rider","dwarf_guardian","elf_bow","mt_spear","aragorn"][mini(i,7) if i<8 else i%7])
		var m = s.army.back()
		m.battles = i+1
		if i==22:
			m.call = "백색 탑의 파수꾼"
			r.fellows.bind(friend,m)
			friend.lost = "떠난 전우"
			friend.grief = 2
		j.bury(m)
	s.loot = [{kind="gold",n=31},{kind="troop",id="gondor_archer"},{kind="raise",n=1}]
	s.signets.deal = "d"
	s.signets.bonus = 35
	var captain = j.dearest()
	assert(j.returning(s.loot[2])==captain)
	assert(r.slain("aragorn"))
	r.screen = "reward"
	var wanted = s.graves[22].no
	var old_gold = s.gold
	assert(not j.seek(0,wanted) and not j.seek(2,9999) and not j.seek(-1,wanted))
	await frame(g)
	while s.graves.find(j.returning(s.loot[2]))/6<3:
		var next = s.graves.find(j.returning(s.loot[2]))/6*6+6
		press(g,"seek",s.graves[next].no)
		assert(j.returning(s.loot[2])==s.graves[next])
		await frame(g)
	press(g,"seek",wanted)
	await frame(g,"homecoming")
	assert(s.gold==old_gold and s.army.size()==1 and s.loot.size()==3)
	r.state = JSON.parse_string(FileAccess.get_file_as_string(r.file))
	r.refresh()
	s = r.state
	r.screen = "reward"
	assert(int(j.returning(s.loot[2]).no)==wanted)
	await frame(g)
	press(g,"take",2)
	assert(s.gold==old_gold and not s.loot and s.graves.size()==23 and s.army.size()==2)
	var back = s.army.back()
	assert(back.hurt and back.call=="백색 탑의 파수꾼" and back.battles==23)
	assert(r.fellows.mate(back)==s.army[0] and not s.army[0].has("grief"))
	assert(not j.take(2) and not j.seek(2,wanted))
	assert(r.slain("aragorn"))
	var hero = s.graves.filter(func(u):return u.id=="aragorn")[0]
	s.loot = [{kind="raise",n=1,missing=9999}]
	r.screen = "reward"
	assert(not j.take(0))
	assert(j.seek(0,hero.no) and j.take(0))
	assert(not r.slain("aragorn") and r.owns("aragorn"))
	assert(s.army.size()==3 and s.annals.any(func(event):return event.t=="백색 탑의 파수꾼 귀환"))
	print("PASS choosing one of 24, save and resume, namesake, comrades, annals, hero family and no double claim")
	g.free()
	quit()
