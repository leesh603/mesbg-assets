extends SceneTree

# Render the contact frame for every profile, including gallery-only effects.
func _initialize():
	call_deferred("verify")

func verify():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.reset()
	var drawn = [0]
	game.draw.connect(func():drawn[0]+=1)
	for i in game.SHOWCASE.size():
		game.open_stage(i,false)
		game.clock = game.showcase_start + 1.75 + game.CONTACT
		game.compare = true
		game.queue_redraw()
		var previous = drawn[0]
		await process_frame
		while drawn[0]==previous:
			await process_frame
		assert(game.base==Transform2D.IDENTITY)
	print("PASS ", game.SHOWCASE.size(), " gallery contact frames")
	quit()
