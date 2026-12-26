extends Node
## headless soak: plays whole auto battles and reports who wins and any stalls
func _ready() -> void:
	var main = load("res://main.tscn").instantiate(); main.name="Main"; get_tree().root.add_child.call_deferred(main); await get_tree().create_timer(.3).timeout
	var wins := [0,0]; var rounds := 0
	for i in 12:
		seed(i); await main.start_battle(); var b = main.battle; if i%2: b.alt()
		await get_tree().create_timer(.4).timeout; b.auto=true; b.next(); b.speed=8; Engine.time_scale=8; var t := Time.get_ticks_msec()
		while b.phase!="end": 
			await get_tree().process_frame
			if Time.get_ticks_msec()-t>60000: print("STALL ",b.phase," round ",b.round_," left ",b.live(0).size()," ",b.live(1).size()); break
		wins[0 if b.live(0).size() else 1]+=1; rounds+=b.round_; print("game ",i," rounds ",b.round_," good ",b.live(0).size()," evil ",b.live(1).size())
	var fs: Array = main.battle.us.map(func(u): return u.f); var a := Time.get_ticks_usec(); for k in 200: for f in fs: f.step(.016)
	print("PROC ms per frame, 13 units: ",(Time.get_ticks_usec()-a)/200000.0)
	print("wins ",wins," avg rounds ",rounds/8.0); get_tree().quit()
