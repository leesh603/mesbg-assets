extends SceneTree

# Force a full draw both at impact and in the middle of the special pose.
# The gallery uses transforms and texture caches shared by the battlefield.
func _initialize():
	call_deferred("verify")

func verify():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	assert(not game.open_link("?unit=unknown"))
	assert(game.open_link("?unit=glorfindel_mounted&pose=special&compare=1"))
	assert(game.showcase_index==8 and game.special_only and game.compare)
	game.stage_input(game.CLOSE.get_center())
	assert(game.run.screen=="title")
	game.reset()
	var drawn = [0]
	game.draw.connect(func():drawn[0]+=1)
	var available = 0
	var fallen = 0
	for i in game.SHOWCASE.size():
		game.open_stage(i,false)
		assert(not game.special_only)
		game.compare = true
		for stage in [0,1,2]:
			if stage==1:
				game.clock=game.showcase_start+3.78
				if game.signals.has_fall(i):
					fallen+=1
			elif stage==2:
				game.stage_input(game.SPECIAL.get_center())
				assert(game.special_only and game.pose_idx==-1)
				game.clock = game.showcase_start + .44
				if game.signals.has_pose(i):
					available+=1
			else:
				game.clock = game.showcase_start + 1.75 + game.CONTACT
			game.queue_redraw()
			var previous = drawn[0]
			await process_frame
			while drawn[0]==previous:
				await process_frame
			assert(game.base==Transform2D.IDENTITY)
			assert(game.signals.cache.size()<=game.signals.MOST)
			assert(game.companies.cache.size()<=game.companies.MAX_RESIDENT*2)
		game.stage_input(game.TOOLS.get_center())
		assert(not game.special_only and game.pose_idx==0)
		for idx in range(1,11):
			game.stage_input(game.TOOLS.get_center()+Vector2(104,0))
			assert(game.pose_idx==idx%10)
		game.stage_input(game.TOOLS.get_center()-Vector2(104,0))
		assert(game.POSES[game.pose_idx]==9)
	assert(available==game.SHOWCASE.size() and fallen==available)
	print("PASS ",game.SHOWCASE.size()," gallery contact + special frames, ",available," command drawings, ",fallen," defeat drawings, 10-pose controls, cache bounds")
	quit()
