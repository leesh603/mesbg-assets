extends SceneTree

func _initialize():
	call_deferred("verify")

func verify():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	var r=g.run
	r.file="user://test-quartermaster.json"
	r.fresh()
	r.state.draft=false
	r.state.sound=false
	r.state.gold=5000
	for id in ["aragorn","pippin","gandalf","rohan_spear","glorfindel_foot","dol_amroth_knight","galadhrim_knight","elf_knight","elven_lancer","elrond"]:r.enlist(id)
	r.camp()
	var d=r.depot
	var s=r.state
	var a=s.army[0]
	var soldier=s.army[3]
	a.drills=["f"]
	a.gear=["plate"]
	d.switch_mount(a,"aragorn_mounted")
	assert(a.id=="aragorn" and s.gold==5000)
	d.buy("horse")
	d.switch_mount(a,"aragorn_mounted")
	assert(a.id=="aragorn_mounted" and s.stable.horse==0)
	a.kills=99
	d.evolve(a)
	assert(a.id=="aragorn_mounted")
	a.kills=100
	d.evolve(a)
	assert(a.id=="aragorn_blackgate_mounted" and a.gear==["plate"] and a.drills==["f"] and r.owns("aragorn"))
	d.switch_mount(a,"aragorn_blackgate")
	assert(s.stable.horse==1)
	s.army[1].kills=100
	s.army[2].kills=100
	d.purchase_steed(s.army[2],"shadowfax")
	r.refresh()
	assert(s.army[1].id=="pippin_citadel" and s.army[2].id=="gandalf_white_mounted")
	assert(s.army[2].steed=="shadowfax")
	var cost=s.gold
	d.promote(soldier,"rohan_rider")
	assert(s.gold==cost)
	soldier.battles=12
	soldier.xp=120
	var pt=d.points(soldier)
	var fee=d.quote(soldier,"rohan_rider").fee
	d.promote(soldier,"rohan_rider")
	assert(soldier.id=="rohan_rider" and d.points(soldier)==pt and s.gold==cost-fee and s.stable.horse==0)
	var swan=s.army[5]
	var riders=[
		[s.army[6],"galadhrim_knight","galadhrim_warrior"],
		[s.army[7],"elf_knight","elf_swordshield"],
		[s.army[8],"elven_lancer","elf_spear"]
	]
	for i in s.army.size():s.army[i].field=i in [3,5,6,7,8]
	d.purchase("allies",0)
	d.purchase("devices",0)
	for n in s.road.cols[int(s.road.col)]:
		n.mission="annihilation"
	r.refresh()
	r.start()
	assert(g.units.filter(func(u):return u.get("guest",false)).size()==2)
	r.fight()
	assert(not s.support and not s.devices)
	var enemy=r.alive(true)[0]
	enemy.cell=Vector2i(8,4)
	d.trigger(enemy)
	assert(not d.traps and enemy.hp<enemy.w)
	for u in g.units:
		if not u.evil and not u.get("guest",false):u.hp=0
	r.finish(false)
	assert(soldier.id=="rohan_spear" and soldier.lost_mount=="rohan_rider")
	assert(swan.id=="dol_amroth_knight_foot" and swan.lost_mount=="dol_amroth_knight")
	for pair in riders:
		var rider=pair[0]
		assert(rider.id==pair[2] and rider.lost_mount==pair[1])
		d.buy("horse")
		d.promote(rider,pair[1])
		assert(rider.id==pair[1] and not rider.has("lost_mount"))
	d.buy("horse")
	d.promote(swan,"dol_amroth_knight")
	assert(swan.id=="dol_amroth_knight" and not swan.has("lost_mount"))
	d.buy("horse")
	cost=s.gold
	d.promote(soldier,"rohan_rider")
	assert(s.gold==cost-30 and soldier.id=="rohan_rider")
	s.stash=["rohan_saddle"]
	r.company.equip(a,"rohan_saddle")
	assert(not a.has("tack"))
	d.switch_mount(a,"aragorn_blackgate_mounted")
	d.buy("horse")
	d.switch_mount(a,"aragorn_blackgate_mounted")
	r.company.equip(a,"rohan_saddle")
	assert(a.tack=="rohan_saddle" and a.gear==["plate"])
	r.company.strip(a,"rohan_saddle")
	cost=s.gold
	r.company.sell("rohan_saddle")
	r.company.buyback("rohan_saddle",a)
	assert(s.gold==cost and a.tack=="rohan_saddle")
	r.camp()
	var elrond=s.army[9]
	d.buy("horse")
	d.switch_mount(elrond,"elrond_mounted")
	assert(elrond.id=="elrond_mounted")
	d.switch_mount(elrond,"elrond")
	assert(elrond.id=="elrond")
	# The Iron Hills rider keeps the same soldier and must remount a goat.
	r.enlist("goat_rider")
	var goat = s.army.back()
	for m in s.army:m.field=(m==goat)
	r.refresh()
	r.start()
	r.fight()
	var mounted = g.units.filter(func(u):return u.id=="goat_rider" and not u.evil)
	assert(mounted.size()==1)
	mounted[0].hp=0
	r.finish(false)
	assert(goat.id=="ironhills_spearshield" and goat.lost_mount=="goat_rider")
	assert(d.quote(goat,"goat_rider").kind=="goat")
	d.buy("goat")
	d.promote(goat,"goat_rider")
	assert(goat.id=="goat_rider" and not goat.has("lost_mount"))
	r.camp()
	s.army[2].kills=99
	s.army[2].id="gandalf_mounted"
	# Isolate the wizard scenario from the riders above and their points.
	for i in s.army.size():s.army[i].field=(i==2)
	assert(r.points()<=r.limit_points())
	r.start()
	var wizard=g.units.filter(func(u):return u.id=="gandalf_mounted")[0]
	wizard.hp=1
	wizard.m=0
	wizard.kills=1
	var defence=wizard.d
	d.on_kill(wizard)
	assert(wizard.id=="gandalf_white_mounted" and wizard.hp==1 and wizard.m==0 and wizard.d==defence+1)
	print("PASS hero evolution, riding, promotion, support, devices and remount")
	quit()
