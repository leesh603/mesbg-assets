extends SceneTree

func _initialize(): call_deferred("check")

func check():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var r = g.run
	r.file = "user://qa-companions.json"
	var market = r.recruits
	var names = {}
	var bands = 0
	for n in 240:
		r.fresh()
		r.refresh()
		seed(713+n*211)
		var flag = ["free","wall","horse","bow","few","crown"][n%6]
		r.state.banner = flag
		market.open()
		var shop = r.state.market_units
		var ids = shop.ids
		assert(ids.size()==6 and ids.all(market.eligible))
		assert(g.roster[ids[0]].faction!=g.roster[ids[1]].faction)
		var ranks = ids.slice(2)
		assert(ranks.all(func(id):return g.roster[id].role in ["infantry","cavalry"]))
		assert(ranks.any(func(id):return market.role(g.roster[id])=="bow"))
		assert(ranks.any(func(id):return market.role(g.roster[id]) in ["foot","pole"]))
		if flag in ["horse","bow"]:
			assert(ranks.filter(func(id):return market.role(g.roster[id])==flag).size()>=2)
		for lord in ids.slice(0,2):
			names[lord] = true
			market.adjust(lord,1)
			assert(market.selected_captain()==lord)
			market.advise()
			assert(shop.qty.has(lord) and shop.qty.size()>1,str(shop))
			assert(market.total(shop.qty,"price")<=r.state.gold and market.total(shop.qty,"points")<=r.limit_points())
			assert(not market.preview().reserve)
			market.advise()
			assert(not shop.qty)
			bands += 1
	print("PASS ",bands," captain-led drafts with ",names.size()," distinct heroes across six standards")
	quit()
