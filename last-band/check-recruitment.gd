extends SceneTree

func _initialize():
	call_deferred("verify")

func verify():
	seed(627)
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	var r=g.run
	r.file="user://test-recruits.json"
	r.state={}
	r.fresh()
	r.camp()
	assert(r.screen=="hire" and r.state.gold==600 and r.state.army.is_empty())
	var market=r.recruits
	for i in 24:
		market.roll()
		var ids=r.state.market_units.ids
		assert(ids.size()==6 and ids[0]!=ids[1])
		for j in 6:
			assert(g.roster[ids[j]].hero==(j<2))
			assert(market.eligible(ids[j]))
	g.hud.menu.r=r
	g.hud.menu.handle("reroll_units",null)
	assert(r.state.gold==590 and market.cost()==15)
	var cards=r.state.market_units.ids.duplicate()
	market.adjust(cards[0],1)
	market.adjust(cards[1],1)
	assert(not r.state.market_units.qty.has(cards[0]))
	var troop=cards.slice(2).filter(func(id):return not g.roster[id].unique and g.roster[id].price<120)[0]
	market.adjust(troop,1)
	market.adjust(troop,1)
	r.state={}
	r.setup(g)
	r.camp()
	assert(r.state.market_units.ids==cards and r.state.market_units.qty[troop]==2)
	market.confirm()
	assert(r.state.army.size()==3 and r.state.army[0].id==cards[1])
	assert(r.state.gold==590-g.roster[cards[1]].price-2*g.roster[troop].price)
	assert(r.screen=="camp" and not r.state.draft)
	r.state.cleared=1
	market.open()
	assert(r.state.market_units.ids.size()==6 and market.cost()==10)
	assert(not market.eligible(cards[1]))
	print("PASS draft, reroll, quantity, resume, price and refresh")
	quit()
