extends SceneTree
# Another horse, another look: every strip there and cut like its painting, buying, changing and leaving a named horse,
# the coat on the field, after an evolution and in a battle taken up again.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	var r = g.run; r.file = "user://steeds.json"
	r.fresh(); r.state.sound = false; r.state.draft = false; r.state.gold = 9999; r.refresh()
	var d = r.depot
	var n = 0
	for id in d.coats:
		assert("mounted" in g.roster[id].traits,str(id))
		for steed in d.coats[id]:
			var name = "coat_%s_%s"%[id,d.coats[id][steed]]
			if steed not in ["1","2"]: assert(d.coat({steed=steed,id=id} if steed else {id=id})==name)
			var img = load("res://field/%s.png"%name).get_image()
			assert(img.get_size()==Vector2i(3200,240),str(name))
			var plain = load(("res://details/%s.png" if ResourceLoader.exists("res://details/%s.png"%id) else "res://%s.png")%id).get_image()
			var other = 0
			for y in range(0,240,3):
				for x in range(0,3200,3):
					var a = img.get_pixel(x,y); var b = plain.get_pixel(x,y)
					assert(absf(a.a-b.a)<.02,str(name))
					other += int(a.a>.5 and (absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b))>.12)
			assert(other>2500 and other<14000,"%s %d"%[name,other])
			n += 1
	# every steed that can be bought can be seen: painted or in a strip of its own, and never the look of the plain horse
	for key in d.db.steeds:
		for id in g.roster:
			if "mounted" in g.roster[id].traits and d.named({id=id},key):
				assert(d.coat({id=id,steed=key})!=d.coat({id=id}),str(id)+" "+str(key))
	# ordinary riders: three in a band have three horses, and each keeps his when a comrade falls
	for i in 6: r.enlist("rohan_rider")
	var look = r.state.army.map(func(m):return d.coat(m))
	assert(look.slice(0,3)==["","coat_rohan_rider_chestnut","coat_rohan_rider_grey"] and look.count("")==2,str(look))
	r.state.army.remove_at(0); look.remove_at(0)
	assert(r.state.army.map(func(m):return d.coat(m))==look)
	r.state.army.clear()
	# buying, changing, leaving
	r.state.stable = {horse=1}
	for id in ["aragorn","theoden","eomer"]: r.enlist(id)
	var a = r.state.army[0]; var t = r.state.army[1]; var e = r.state.army[2]
	assert(a.id=="aragorn" and d.coat(a)=="")
	d.purchase_steed(a,"brego")
	assert(a.id=="aragorn_mounted" and a.steed=="brego" and d.coat(a)=="" and r.state.stable.horse==1 and r.state.gold==9999-260)
	assert(d.coat(t)=="") # his white one is the painting
	d.purchase_steed(t,"brego"); assert(not t.has("steed")) # there is only one
	d.change_steed(t,"brego")
	assert(t.steed=="brego" and d.coat(t)=="coat_theoden_brego" and not a.has("steed"))
	assert(a.id=="aragorn_mounted" and d.coat(a)=="coat_aragorn_mounted_dun" and r.state.stable.horse==1) # one given back, one taken
	d.purchase_steed(e,"firefoot"); assert(e.steed=="firefoot" and d.coat(e)=="coat_eomer_firefoot")
	d.purchase_steed(e,"hasufel"); assert(e.steed=="hasufel" and r.state.steeds==["firefoot"] and r.company.owned("firefoot"))
	d.change_steed(e,"firefoot"); assert(e.steed=="firefoot" and r.state.steeds==["hasufel"])
	d.change_steed(e,"brego"); assert(e.steed=="brego" and not t.has("steed") and "firefoot" in r.state.steeds and "hasufel" in r.state.steeds and d.coat(t)=="")
	r.state.stable.horse = 0
	d.change_steed(e,"brego"); assert(not e.has("steed") and e.id=="eomer_foot" and "brego" in r.state.steeds)
	d.change_steed(a,"brego"); assert(a.steed=="brego")
	r.save(); r.state = JSON.parse_string(FileAccess.get_file_as_string(r.file)); r.refresh()
	assert(r.company.owned("hasufel") and r.state.army[0].steed=="brego")
	# on the field
	a = r.state.army[0]; t = r.state.army[1]
	d = r.depot
	d.change_steed(t,"hasufel")
	r.journey.generate(); r.camp(); r.start()
	var on = g.units.filter(func(u):return u.id=="theoden")[0]
	assert(on.coat=="coat_theoden_hasufel" and g.sheets.strip(on.coat)!=null)
	r.fight()
	g.suspend.on = true; g.suspend.file = "user://steeds.dat"; g.auto = true; g.suspend.last = -9.0
	for i in 900:
		g._process(.3)
		if g.suspend.last>0: break
	assert(g.suspend.waiting()); g.suspend.resume()
	assert(g.units.filter(func(u):return u.id=="theoden")[0].coat=="coat_theoden_hasufel")
	var king = g.units.filter(func(u):return u.id=="aragorn_mounted")[0]
	var km = r.state.army.filter(func(m):return m.id=="aragorn_mounted")[0]
	r.state.relics.append("narsil"); km.path = {lords=["war_troll","saruman"],with={}}; r.depot.evolve(km)
	king = {id=km.id,coat=r.depot.coat(km)}
	assert(king.id=="aragorn_blackgate_mounted" and king.coat=="coat_aragorn_blackgate_mounted_brego",str(king.id)+str(king.coat))
	g.suspend.clear()
	print("PASS steeds: %d strips, bought, changed, left, evolved, taken up again"%n)
	quit()
