extends SceneTree
# Who may carry what and why not, exchanges that lose nothing, and a preview that tells the truth.
func _initialize(): call_deferred("go")
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	var r = g.run; r.file = "user://gear.json"; seed(4); r.state = {}; r.fresh(); r.state.sound = false; r.state.draft = false; r.state.bought = 9; r.state.cleared = 12; r.state.gold = 5000; r.refresh()
	for id in ["aragorn","beorn_bear","beorn","huan","mt_spear","ent","legolas"]: r.enlist(id)
	var c = r.company; var M = g.hud.menu; M.h = g.hud; M.g = g; M.r = r; M.s = r.state
	var told = {}
	for k in c.KINDS:
		for id in c.KINDS[k].split(" "):
			assert(id in c.GEAR and id not in told,id); told[id] = k
	for id in c.GEAR: assert(id in told,id)
	var man = func(id): return r.state.army.filter(func(m):return m.id==id)[0]
	for id in c.GEAR:
		for m in r.state.army: assert(c.fits(id,m)==(c.bar(id,m)==""),id)
		assert(not c.fits(id,man.call("ent")))
		for w in ["beorn_bear","huan"]:
			if c.fits(id,man.call(w)): assert(c.kind(id)=="장신구",id)
	for w in ["beorn_bear","huan"]: assert(c.fits("beorn_token",man.call(w)) and c.fits("gondolin_charm",man.call(w)) and not c.fits("plate",man.call(w)) and not c.fits("whetstone",man.call(w)))
	assert(c.fits("plate",man.call("beorn")) and c.bar("anduril",man.call("beorn"))=="아라곤 전용" and c.bar("mithril_helm",man.call("mt_spear"))=="영웅만" and c.bar("yew_bow",man.call("aragorn"))=="궁수만")
	# exchange in the place asked for; nothing is lost
	r.state.stash = ["plate","whetstone","mithril_helm","oath_stone","beorn_token"]
	var a = man.call("aragorn")
	c.equip(a,"plate"); c.equip(a,"whetstone"); c.equip(a,"mithril_helm"); assert(a.gear==["plate","whetstone"])
	c.equip(a,"mithril_helm",1); assert(a.gear==["plate","mithril_helm"] and "whetstone" in r.state.stash and "mithril_helm" not in r.state.stash)
	var s = man.call("mt_spear"); c.equip(s,"whetstone"); assert(s.gear==["whetstone"])
	c.equip(man.call("beorn_bear"),"mithril_helm"); c.equip(man.call("beorn_bear"),"beorn_token"); assert(man.call("beorn_bear").gear==["beorn_token"])
	assert(r.state.stash.size()+a.gear.size()+s.gear.size()+1==5)
	# the preview says what wearing it brings, and he takes it into battle
	var b = man.call("beorn_bear"); var then = M.sheet(b,["beorn_token","oath_stone"]); c.equip(b,"oath_stone"); var now = M.sheet(b)
	for e in M.SHEET: assert(then[e[1]]==now[e[1]],e[1])
	assert(M.sheet(b).s==M.sheet(b,[]).s+1 and b.gear==["beorn_token","oath_stone"])
	r.journey.generate(); r.refresh(); r.camp(); r.start()
	var u = g.units.filter(func(v):return v.id=="beorn_bear" and not v.evil)[0]
	assert(u.s>=now.s and "bearheart" in str(u.hooks)+str(u.get("rules",""))+str(u),"not carried")
	print("PASS gear: %d pieces, %d kinds"%[told.size(),c.KINDS.size()])
	quit()
