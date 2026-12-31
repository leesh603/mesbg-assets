extends SceneTree
# Wounds stay between battles, the fallen stay dead, and what brings either back.
func _init():
	call_deferred("go")

func go():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	var r = g.run
	r.file = "user://check-scars.json"
	r.fresh()
	r.refresh()
	r.state.draft = false
	r.state.sound = false
	for id in ["aragorn","warrior_minas_tirith","gondor_archer","boromir"]:r.enlist(id)
	var J = r.journey
	var A = r.state.army
	for m in A:m.field = true
	A[3].field = false
	A[3].scar = 2
	A[3].full = 3
	var fight = func(win):
		for n in r.state.road.cols[int(r.state.road.col)]:n.mission = "annihilation"
		r.refresh()
		r.start()
		r.fight()
	fight.call(true)
	var hero = g.units.filter(func(u):return not u.evil and u.id=="aragorn")[0]
	assert(hero.hp==hero.w and hero.w>=3)
	hero.hp = 1
	var fallen = g.units.filter(func(u):return not u.evil and u.id=="gondor_archer")[0]
	fallen.hp = 0
	r.finish(true)
	assert(A[0].scar==hero.w-1 and not A[0].hurt and A[0].full==hero.w)
	assert(A.size()==3 and A[1].scar==0) # the archer is dead
	assert(r.state.graves.size()==1 and r.state.graves[0].id=="gondor_archer")
	assert(r.notes.any(func(n):return n[0].begins_with("전사")))
	assert(A[2].id=="boromir" and A[2].scar==1) # rested with the baggage
	assert(J.injured().size()==2)
	assert(r.heal_cost()==2*int(hero.w-1)+2)
	# he goes into the next battle as he is, and the page is kept
	var kept = JSON.parse_string(FileAccess.get_file_as_string(r.file))
	assert(int(kept.army[0].scar)==hero.w-1)
	r.state.loot = []
	r.camp()
	fight.call(true)
	hero = g.units.filter(func(u):return not u.evil and u.id=="aragorn")[0]
	assert(hero.hp==1)
	# paying: all of it, or as far as the gold goes
	r.state.gold = 2*int(hero.w-1)
	r.camp()
	r.heal_all()
	assert(A[0].scar==0 and A[2].scar==1 and r.state.gold==0)
	# automatic muster prefers the whole
	A[0].full = 3
	var whole = r.worth(A[0])
	A[0].scar = 2
	assert(r.worth(A[0])<whole)
	# rest and a fallen chapter lord heal everybody
	J.cure(99)
	assert(J.injured().is_empty())
	# the easy level gives one wound back
	r.state.difficulty = "easy"
	fight.call(true)
	hero = g.units.filter(func(u):return not u.evil and u.id=="aragorn")[0]
	hero.hp = hero.w-2
	r.finish(true)
	assert(A[0].scar==1)
	# a save from before the change
	for m in A:
		m.erase("scar")
		m.erase("full")
	r.state.erase("graves")
	J.setup(r)
	r.refresh()
	assert(r.state.graves==[])
	r.camp()
	var strike = func(id):
		for u in g.units:
			if not u.evil and u.id==id:u.hp = 0
	# a bandage and the two relics keep a man
	r.state.difficulty = "normal"
	fight.call(true)
	for u in g.units:
		if u.id=="warrior_minas_tirith":u.safe = true
	strike.call("warrior_minas_tirith")
	r.finish(true)
	assert(A.size()==3 and not A[1].hurt and A[1].scar==int(A[1].full)-1)
	J.cure(99)
	r.state.relics = ["elessar"]
	fight.call(true)
	strike.call("warrior_minas_tirith")
	strike.call("aragorn")
	r.finish(true)
	assert(A.size()==2 and A[0].id=="aragorn" and r.state.graves.size()==1) # the dearest first, one a chapter
	r.state.relics = ["miruvor"]
	var back = 0
	for n in 24:
		J.cure(99)
		fight.call(true)
		strike.call("aragorn")
		r.finish(true)
		if A.size()==2:back += 1
		else:
			assert(J.raise_dead()=="아라곤" or J.raise_dead()!="")
			while not A.any(func(m):return m.id=="aragorn"):J.raise_dead()
		A.sort_custom(func(a,b):return a.id<b.id)
		while A.size()>2:A.pop_back()
	assert(back>4 and back<20)
	r.state.relics = []
	# bringing them home: from the road and from the spoils
	r.state.graves = []
	J.bury(A[1])
	assert(A.size()==1 and r.state.graves.size()==1)
	var T = J.TALES
	var rites = range(T.LIST.size()).filter(func(i):return T.raises(i))
	assert(rites.size()==4)
	var met = 0
	for n in 200:
		if J.draw_tale() in rites:met += 1
	assert(met>50 and met<130)
	assert(J.happen(["raise",2])!="대상 없음")
	assert(A.size()==2 and A[1].hurt and r.state.graves.is_empty())
	assert(J.happen(["raise",1])=="대상 없음")
	for n in 200:
		assert(J.draw_tale() not in rites)
	J.bury(A[1])
	assert(J.describe({kind="raise",n=1})[0]=="전사자 귀환")
	J.grant({kind="raise",n=1})
	assert(A.size()==2)
	J.cure(99)
	A[1].field = true
	r.state.bought = 8
	# leaving the field costs a flag, the living come home
	r.state.morale = 3
	fight.call(true)
	strike.call(A[1].id)
	r.withdraw()
	assert(g.outcome=="패배" and A.size()==1 and r.state.morale==2)
	r.after_battle(false)
	assert(r.screen=="camp")
	# another kind of battle abandons a field that waits
	J.raise_dead()
	J.cure(99)
	A[1].field = true
	r.state.morale = 3
	fight.call(true)
	strike.call(A[1].id)
	g.suspend.on = true
	g.suspend.file = "user://check-scars.save"
	g.suspend.last = -9.0
	r.screen = ""
	g.suspend.keep()
	assert(g.suspend.waiting())
	r.skirmish(0,2)
	assert(A.size()==1 and r.state.morale==2 and not g.suspend.waiting())
	r.faction = -1
	r.camp()
	# An ordinary defeat, separate from the chapter retreat and its relief column.
	for rich in [true,false]:
		r.state.morale = 2
		fight.call(true)
		for u in g.units:
			if not u.evil:u.hp = 0
		r.state.gold = 400 if rich else 20
		r.finish(false)
		r.state.gold = 400 if rich else 20
		assert(A.is_empty())
		r.after_battle(false)
		if rich:
			assert(r.screen!="over" and r.state.draft)
			r.state.draft = false
			r.enlist("aragorn")
			A[0].field = true
			r.camp()
		else:
			assert(r.front.tries()>0 and r.screen=="rally")
			r.camp()
			assert(r.screen=="rally" and r.can_rally())
			r.state.beaten = int(r.state.get("beaten",0))+r.front.tries()
			r.camp()
			assert(r.screen=="over" and not r.can_rally())
	print("PASS wounds stay, the fallen are dead, relics, road and spoils bring them back, retreat and the last man")
	quit()
