extends SceneTree

func _initialize():
	call_deferred("verify")

func verify():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var r=g.run
	r.file="user://test-trials.json"
	r.fresh()
	r.refresh()
	r.state.sound=false
	var before=JSON.stringify(r.state.army)
	var gold=r.state.gold
	var records=[]
	# A menu opened on the title and an inspection opened in combat both
	# return to their own origin, without resetting the current battle.
	g.open_stage(7,false,true)
	g.stage_input(g.CLOSE.get_center())
	assert(r.screen=="title")
	r.screen="trial_menu"
	await process_frame
	await process_frame
	for i in r.TRIALS.LIST.size():
		var test=r.TRIALS.LIST[i]
		var turns=[]
		for n in 6:
			seed(711+i*100+n)
			r.skirmish(0,2,i)
			assert(r.trial==i and not r.active and r.screen=="deploy")
			assert(g.units.size()==test.enemy.size()+test.army.size())
			assert(g.units.all(func(u):return not u.token and u.cell not in g.land.blocks))
			assert(g.units[1].id==test.enemy[0] and g.units[1].leader)
			if n==0:
				await process_frame
			r.fight()
			g.auto=true
			for tick in 4500:
				g._process(.5)
				if g.outcome:
					break
			assert(g.outcome!="" and g.cycle<120)
			turns.append(g.cycle if g.outcome=="승리" else -g.cycle)
			if n==0:
				await process_frame
			assert(r.ended>g.clock) # the victors cheer first; a tap cuts it short
			g.tap(Vector2(640,300))
			g.tap(g.hud.result_button(0).get_center())
			assert(r.screen=="trial_menu")
		var victories=turns.filter(func(v):return v>0)
		assert(r.state.get("records",{}).get(test.name,0)==(victories.min() if victories else 0))
		assert(JSON.stringify(r.state.army)==before and r.state.gold==gold and r.state.cleared==0)
		records.append(turns)
		print(test.name," ",turns)
	r.camp()
	assert(r.trial==-1)
	print("PASS ",records.size()*6," trial battles, bests and campaign isolation")
	quit()
