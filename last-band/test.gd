extends SceneTree

func _initialize():
	call_deferred("verify")

func verify():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	assert(game.roster.size() == 268)
	assert(game.winner(6,5,1,8) == 0)
	assert(game.winner(6,6,5,8) == 1)
	seed(123)
	for n in 50:
		game.reset()
		for i in 100:
			var action = i % 4
			game.resolve(action if action != 2 or game.might else 0)
			if game.blocked:
				assert(game.damage == 0)
			game._process(0.5)
			game._process(0.6)
			assert(game.hp.min() >= 0 and game.might >= 0)
			if game.outcome:
				break
		assert(game.outcome and game.hp.min()==0)
	game.audio.stop()
	game.queue_free()
	await create_timer(0.5).timeout
	print("PASS 50 duels")
	quit()
