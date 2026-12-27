extends SceneTree
# Preferences for the automatic battle: never means never, preferred means oftener, the enemy pays no heed.
var g
func _init():
	call_deferred("go")

# How often each side calls each action over a few automatic battles.
func count(will,thrift):
	var out = [{},{}]
	g.run.state.heroic = will
	g.run.state.thrift = thrift
	for n in 10:
		seed(n*13+5)
		g.run.skirmish([0,0,1,1,0][n%5],2+n%2,108)
		g.run.fight()
		g.auto = true
		var seen = {}
		for step in 5000:
			g._process(.4)
			if g.outcome:break
			for u in g.units:
				for id in u.done:
					var key = "%d/%s/%d"%[u.serial,id,g.cycle]
					if not seen.has(key):
						seen[key] = true
						out[int(u.evil)][id] = out[int(u.evil)].get(id,0)+1
		assert(g.outcome)
	return out

func go():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	var r = g.run
	r.file = "user://check-orders.json"
	r.fresh()
	r.refresh()
	r.state.sound = false
	var D = g.deeds
	var plain = count({},1)
	print("plain ",plain)
	var none = {}
	for id in D.LIST:none[id] = -1
	var never = count(none,1)
	print("never ",never)
	assert(never[0].is_empty())
	var more = 0
	for id in ["strike","charge","combat","defence","move"]:
		var c = count({id:1},2)
		print(id," ",plain[0].get(id,0)," -> ",c[0].get(id,0))
		assert(c[0].get(id,0)>=plain[0].get(id,0))
		more += int(c[0].get(id,0)>plain[0].get(id,0))
	assert(more>=4)
	# the screen: three states, reset, back to where it was opened
	r.fresh()
	r.refresh()
	r.state.heroic = {}
	var menu = g.hud.menu
	menu.r = r
	menu.g = g
	menu.s = r.state
	menu.h = g.hud
	for from in ["settings","pause"]:
		r.screen = from
		menu.handle("auto",null)
		assert(r.screen=="auto" and menu.auto_from==from)
		for want in [1,-1,0]:
			menu.handle("heroic","strike")
			assert(int(r.state.heroic.get("strike",0))==want)
		menu.handle("thrift",2)
		menu.handle("heroic","move")
		assert(D.taste({evil=false},"move")==1 and D.taste({evil=true},"move")==0 and D.spare({evil=false})==0 and D.spare({evil=true})==1)
		menu.handle("heroic_reset",null)
		assert(r.state.heroic.is_empty() and r.state.thrift==1)
		menu.handle(menu.auto_from,null)
		assert(r.screen==from)
	# kept through saving and a new expedition
	menu.handle("heroic","strike")
	var kept = JSON.parse_string(FileAccess.get_file_as_string(r.file))
	assert(int(kept.heroic.strike)==1)
	r.fresh()
	assert(int(r.state.heroic.get("strike",0))==1)
	print("PASS automatic orders: never, preferred, thrift, both menus, saved")
	quit()
