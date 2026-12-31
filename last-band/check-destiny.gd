extends SceneTree
# The roads of the heroes: what is asked can be done, what is given is worn, the grey one comes back white.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false); seed(3)
	var r = g.run; var D = r.destiny; r.file = "user://destiny.json"
	var fresh = func(ids):
		r.active = false; r.state = {}; r.fresh(); r.state.sound = false; r.state.shake = false; r.state.might = false; r.state.draft = false; r.state.lessons = false; r.state.bought = 9; r.state.cleared = 7; r.refresh()
		for id in ids: r.enlist(id)
		r.refresh()
	fresh.call([])
	var M = g.hud.menu; M.h = g.hud; M.g = g; M.r = r; M.s = r.state
	var fams = {}
	for id in g.roster: fams[r.family(id)] = id
	for key in D.LIST:
		var e = D.LIST[key]; assert(fams.has(key),key)
		for entry in e.need:
			for c in entry:
				match c[0]:
					"own": assert(c[1].any(func(id):return r.data.relics.has(id) or r.company.GEAR.has(id)),key)
					"with": assert(fams.has(c[1]) or g.roster.values().any(func(u):return u.faction==c[1]),key)
					"beat","lost": for id in c[1]: assert(fams.has(id) or r.lords.LORDS.has(id),key+id)
		if e.to=="gift":
			for one in str(e.mods.get("rule","")).split(" ",false): assert(g.profile.RULES.has(one),key+one)
			for k in e.mods: assert(k=="rule" or k in r.company.WORDS,key+k)
	# every road can be walked to its end, the words fit the page, and the gift shows on the field
	for key in D.LIST:
		var id = {"gandalf":"gandalf","dain":"dain"}.get(key,"")
		if not id: id = g.roster.keys().filter(func(i):return r.family(i)==key and i not in r.recruits.EVOLVED)[0]
		fresh.call([id,"mt_spear"]); M.s = r.state
		var m = r.state.army[0]; var e = D.road(m); assert(e and not D.done(m) and not D.ready(m),key)
		for l in D.lines(m): assert(g.hud.span(l[0],18)<=276,key+l[0])
		assert(D.lines(m).size()<=3)
		var plain = M.sheet(m)
		m.path = {lords=[],with={}}; m.battles = 9; m.tale = {}
		for entry in e.need:
			var c = entry[0]
			match c[0]:
				"own": if r.data.relics.has(c[1][0]): r.state.relics.append(c[1][0])
				else: m.gear = [c[1][0]]
				"lord": m.path.lords = ["saruman","azog","smaug"]
				"beat": m.path.lords = [c[1][0]]
				"with": m.path.with[c[1]] = c[2]
				"tale": m.tale[c[1]] = c[2]
				"lost": r.state.lost = [c[1][0]]
		assert(D.ready(m),key)
		r.refresh()
		match e.to:
			"return": assert(m.id==id)
			"form": assert(m.id!=id and D.done(m),key)
			"gift":
				assert(m.call==e.name and D.done(m),key); m.gear = []; r.state.relics = []; var now = M.sheet(m)
				for k in e.mods: if k in ["f","s","a","w","m","will","courage","d"]: assert(int(now[k])>=int(plain[k])+e.mods[k],key+k)
		var said = r.notes.size(); r.refresh(); assert(r.notes.size()==said,"told twice")
	# companions and lords are counted after a battle
	fresh.call(["legolas","gimli","merry","eomer_foot","mt_spear"]); r.journey.generate(); r.camp(); r.start(); r.fight(); r.job.boss = "azog"; D.march(true)
	var by = func(id):return r.state.army.filter(func(m):return m.id==id)[0]
	assert(by.call("legolas").path.with=={gimli=1} and by.call("gimli").path.with.legolas==1 and by.call("merry").path.with.rohan==1 and by.call("eomer_foot").path.lords==["azog"])
	# the grey one falls in the very battle in which he slays his monster
	fresh.call(["gandalf","mt_spear"]); r.journey.generate(); r.camp(); r.start(); r.fight()
	var u = g.units.filter(func(v):return v.id=="gandalf")[0]; var m = u.member
	r.journey.bury(m) if false else null
	assert(not D.returns(m)); u.tale = {monster=1}; r.journey.bury(m)
	assert(m not in r.state.army and r.state.graves.is_empty() and r.state.away.size()==1 and not r.recruits.eligible("gandalf") and "gandalf" not in r.state.get("lost",[]))
	r.active = false; r.state.cleared += 1; r.stories.returned(); assert(r.state.away.size()==1); r.state.cleared += 2; r.stories.returned(); assert(r.state.army.any(func(x):return x.id=="gandalf_white") and r.state.away.is_empty())
	# without a monster he is only dead
	fresh.call(["gandalf","mt_spear"]); r.journey.bury(r.state.army[0]); assert(r.state.graves.size()==1 and r.state.away.is_empty())
	# Beorn changes when he bleeds, once, and keeps his place
	fresh.call(["beorn","mt_spear"]); r.journey.generate(); r.camp(); r.start(); r.fight(); u = g.units.filter(func(v):return v.id=="beorn")[0]
	var foe = g.units.filter(func(v):return v.evil)[0]; var w = u.w; var serial = u.serial; g.hurt(u,foe,1)
	if u.id=="beorn": g.hurt(u,foe,int(u.hp)-int(w/2.0))
	assert(u.id=="beorn_bear" and u.serial==serial and u.w==w and u.hp>=1 and u.has("member") and not u.evil and u.name.begins_with("베오른"))
	for i in 40: g._process(.1)
	assert(u.member.id=="beorn")
	print("PASS destiny: %d roads"%D.LIST.size()); quit()
