extends SceneTree
# Names, tales in parts, companions, riddles, feuds, sites on the field and the book of the expedition.
var g
var r
func _initialize(): call_deferred("go")

func fresh(men):
	r.fresh()
	r.state.sound = false
	r.state.draft = false
	r.state.army = []
	for id in men:
		r.enlist(id)
		r.state.army[-1].field = true
	r.refresh()

func go():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	r = g.run
	r.file = "user://check-tales.json"
	var T = r.stories
	var J = r.journey
	# ---- names
	fresh(["aragorn","warrior_minas_tirith","warrior_minas_tirith","rohan_rider","dwarf_guardian","galadhrim_warrior","hobbit_shirriff","great_eagle"])
	var calls = r.state.army.map(func(m):return m.call)
	assert(calls[0]=="" and calls[7]=="" and calls[1] and calls[1]!=calls[2] and calls[3] in r.company.CALLINGS.NAMES.rohan and calls[4] in r.company.CALLINGS.NAMES.dwarf)
	var heroes = g.roster.values().filter(func(u):return u.hero).map(func(u):return u.name.split("(")[0])
	for p in r.company.CALLINGS.NAMES:
		var list = r.company.CALLINGS.NAMES[p]
		for i in list.size():
			assert(list.find(list[i])==i,list[i])
	r.state.army[7].field = false
	r.camp(); r.start()
	assert(g.units.filter(func(u):return not u.evil).any(func(u):return u.name==calls[1]))
	# ---- every tale can be told to its end, whatever is chosen
	assert(T.LIST.size()>=12 and T.THIRD.size()==J.TALES.LIST.size())
	for e in J.TALES.LIST:
		assert(T.THIRD.has(e[0]),e[0])
	var count = 0
	for id in T.LIST:
		for run in 6:
			fresh(["aragorn","gandalf","legolas","gimli","eomer","samwise","radagast","luthien","beleg","faramir","warrior_minas_tirith","hobbit_shirriff"])
			r.state.gold = 200
			r.state.tale = {id=id,part=0}
			var parts = T.LIST[id].parts.size()
			for k in parts:
				var stop = {kind="event",done=[],text=""}
				assert(T.draw(stop) and stop.tale==[id,k])
				r.state.stop = stop
				var acts = T.scene(stop)[2]
				for a in acts:
					assert(T.rows(a).size()>0)
					assert(a.get("t",""))
				var open = range(acts.size()).filter(func(i):return T.open(acts[i]))
				assert(open)
				T.choose(open[(run+k)%open.size()])
				while stop.has("riddle"):
					var q = T.riddle()
					assert(q[1].size()==3)
					T.answer(randi()%3 if run%2 else stop.riddle.turns[int(stop.riddle.at)][1].find(1))
				assert(stop.done and stop.text)
				count += 1
				J.leave()
			assert(r.state.tale.is_empty() and r.state.annals.size()>=parts)
	# ---- riddles: one answer each, none twice, and all of it fits the scroll and its three buttons
	var H = g.hud
	var road = H.menu.road
	H.menu.h = H; road.h = H
	var asked = {}
	var replies = {}
	for bank in [T.RIDDLES,T.DOOR,T.TROLL]:
		for q in bank:
			assert(q.size()==4 and not asked.has(q[0]),q[0])
			asked[q[0]] = true
			for i in range(1,4):
				assert(q[i] and q.slice(1).count(q[i])==1,q[0])
			assert(road.lines(q[0],25,692).size()<=3,q[0])
	for q in T.RIDDLES:
		assert(not replies.has(q[1]),q[1])
		replies[q[1]] = true
		for i in range(1,4):
			assert(H.royal_size(H.RING,q[i],22,220)>=24,q[i])
	# all of them are heard before one returns, over several expeditions and through a save
	fresh(["aragorn"])
	r.state.legacy.erase("riddles")
	var heard = []
	while heard.size()+3<=T.RIDDLES.size():
		r.state.stop = {}
		T.ask(r.state.stop,["riddle",3,[],[]])
		for turn in r.state.stop.riddle.turns:
			assert(int(turn[0]) not in heard)
			heard.append(int(turn[0]))
		r.fresh(); r.refresh()
		r.state = JSON.parse_string(JSON.stringify(r.state)); r.refresh()
	for k in 3: # past the end a new round begins
		r.state.stop = {}
		T.ask(r.state.stop,["riddle",3,[],[]])
		var last = r.state.stop.riddle.turns.map(func(v):return int(v[0]))
		assert(last.size()==3 and last.all(func(v):return last.count(v)==1))
		if k==0: assert(range(T.RIDDLES.size()).all(func(v):return v in heard or v in last))
	# ---- a companion opens the third way, his absence shuts it
	fresh(["aragorn","warrior_minas_tirith"])
	r.state.stop = {kind="event",done=[],text="",event=1}
	T.choose(2)
	assert(r.state.stop.done.is_empty() and r.alert)
	r.alert = ""
	r.enlist("gimli")
	T.choose(2)
	assert(r.state.stop.done==[2])
	# an earlier choice weighs on a later one
	r.state.flags = {smeagol="friend"}
	assert(T.odds(T.LIST.smeagol.parts[2].acts[0])==1.0)
	r.state.flags = {smeagol="bound"}
	assert(is_equal_approx(T.odds(T.LIST.smeagol.parts[2].acts[0]),.3))
	# ---- the wizard falls and comes back in white
	fresh(["aragorn","gandalf"])
	T.happen(["fall","gandalf","gandalf_white",3])
	assert(r.state.army.size()==1 and r.state.away.size()==1)
	r.state.cleared = 2
	T.returned()
	assert(r.state.army.size()==1)
	r.state.cleared = 3
	T.returned()
	assert(r.state.army[1].id=="gandalf_white" and r.state.away.is_empty())
	# ---- guests come to the next battle and only to that one
	fresh(["eowyn","merry","warrior_minas_tirith","theoden"])
	T.happen(["ally","rohan_rider",2])
	T.happen(["foe","mirkwood_spider",2])
	assert("mirkwood_spider" in r.hoard.visitors())
	r.camp(); r.start()
	while r.siege.on:
		J.generate()
		r.camp(); r.start()
	r.fight()
	assert(g.units.filter(func(u):return u.id=="rohan_rider" and u.get("guest",false)).size()==2 and g.units.filter(func(u):return u.id=="mirkwood_spider" and u.evil).size()>=2)
	assert(r.feuds.voice.text)
	# ---- old enemies
	var lady = g.units[g.units.find_custom(func(u):return u.id=="eowyn")]
	var king = g.make_unit("witchking_foot",Vector2i(9,5))
	king.evil = true
	r.feuds.meet(lady,king)
	assert("feud:witchking" in lady.rules and g.cutin.text=="숙명의 대결" and g.profile.sum("fight",lady,king)>=1 and g.profile.sum("fight",lady,g.units.filter(func(u):return u.evil)[0])==0)
	var spirit = g.spirit[0]
	r.feuds.meet(lady,king)
	assert(g.spirit[0]==spirit)
	r.feuds.ended(lady,king)
	assert(r.state.annals.back().k=="duel")
	for key in r.feuds.PAIRS:
		assert(r.feuds.rule(key)[1])
	# ---- things on the field
	var S = r.sites
	var man = g.units[g.units.find_custom(func(u):return u.id=="warrior_minas_tirith")]
	for k in S.KINDS:
		r.job.sites = [{k=k,x=man.cell.x,y=man.cell.y,gone=false}]
		man.hp = int(man.w)
		var had = [r.state.gold,g.supplies.total(),man.s,g.units.size()]
		S.visit(man)
		assert(r.job.sites[0].gone and S.at(man.cell)==null)
		match k:
			"vault": assert(r.state.gold>had[0])
			"cache": assert(g.supplies.total()>had[1] or r.state.gold>had[0])
			"rune": assert(man.s==had[2]+1)
			"cocoon": assert(g.units.size()==had[3]+1 or r.state.gold>had[0])
	var saved = g.units.filter(func(u):return u.get("saved",false))
	var before = r.state.army.size()
	S.won()
	assert(r.state.army.size()==before+saved.filter(func(u):return u.hp>0).size(),str(saved.map(func(u):return [u.id,u.hp]))+str([before,r.state.army.size()]))
	for i in 40:
		S.lay()
		for e in r.job.sites:
			assert(not g.occupant(S.cell(e)) and S.cell(e) in g.cells and S.cell(e) not in g.land.blocks)
	# ---- the book
	r.state.annals = []
	for i in 200:
		r.annals.add("전투  ·  승리","","win")
	assert(r.state.annals.size()==r.annals.MOST and r.annals.pages()>5)
	# ---- a road played by the machine meets tales, names its dead and writes it all down
	print("PASS tales: %d tales told in %d scenes, %d third ways, %d riddles, %d feuds, %d sites, names for %d peoples"%[T.LIST.size(),count,T.THIRD.size(),T.RIDDLES.size(),r.feuds.PAIRS.size(),S.KINDS.size(),r.company.CALLINGS.NAMES.size()])
	quit()
