extends SceneTree
# The ten doctrines: when they stand, and that each of them really does what its line says.
func _initialize(): call_deferred("go")
var g
var r
func field(ids,relics,banner=""):
	r.state = {}; r.fresh(); r.refresh(); r.state.sound=false; r.state.draft=false; r.state.goal=70; r.state.bought=30; r.state.gold=99999; r.state.banner=banner; r.state.cleared=6
	for id in ids: r.enlist(id)
	for m in r.state.army: m.field = true; m.quirk=""; m.build=""; m.mark=""
	r.state.relics = relics
	r.journey.generate(); r.refresh()
	for col in r.state.road.cols:
		for n in col: n.sky="clear"; if n.kind in ["battle","elite"]: n.mission="annihilation"
	r.refresh(); r.camp(); r.start(); r.fight()
	return r.job.plays
func mine(id): return g.units.filter(func(u):return not u.evil and u.id==id)
func foes(): return g.units.filter(func(u):return u.evil and u.hp>0)
func kill(by,v,ranged=false):
	r.plays.felled(by,v,{ranged=ranged,damage=1})
func go():
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	r = g.run; r.file = "user://plays.json"; seed(8)
	var P = r.plays
	for id in P.LIST:
		for k in P.LIST[id][5]: assert(r.data.relics.has(k),k)
	assert(field(["aragorn","rohan_rider","rohan_rider","rohan_rider"],["horseshoe"])==[] )
	assert(field(["aragorn","rohan_rider","rohan_rider","rohan_rider","rohan_rider"],[])==[])
	assert(field(["aragorn","rohan_rider","rohan_rider","rohan_rider","rohan_rider"],[],"horse")==["eored"])
	assert(field(["aragorn","rohan_rider","rohan_rider","rohan_rider","rohan_rider"],["horseshoe"])==["eored"])
	var h = mine("rohan_rider")[0]; g.current = h; h.charge = true
	kill(h,foes()[0]); assert(h.again==1 and h.surge==6); kill(h,foes()[0]); assert(h.again==1)
	# archers
	assert(field(["aragorn","gondor_archer","gondor_archer","gondor_archer","gondor_archer"],["quiver"])[0]=="volley")
	var v = foes()[0]
	for u in g.units: u.cell = Vector2i(14,g.units.find(u)%11) if u.evil else Vector2i(1,g.units.find(u)%11)
	v.cell = Vector2i(5,5); v.d = 1; v.hp = 9; v.w = 9; v.t = 0; v.tough = 0
	var y = 3
	for u in mine("gondor_archer"): u.cell = Vector2i(3,y); y += 1
	g.land.blocks = {}; g.land.woods = {}; g.land.hills = {}
	var was = v.hp
	for i in 6: P.turn()
	assert(v.hp<was)
	# shields
	assert(field(["aragorn","mt_swordshield","mt_swordshield","mt_swordshield","mt_swordshield","mt_swordshield"],["mithril"])[0]=="phalanx")
	var a = mine("mt_swordshield"); a[0].cell = Vector2i(5,5); a[1].cell = Vector2i(5,6); v = foes()[0]; v.mm = 25; v.traits = v.traits.filter(func(t):return t!="mounted"); v.down = false
	P.held(v,a[0],{ranged=false,damage=1}); assert(not v.down)
	P.held(v,a[0],{ranged=false,damage=0}); assert(v.down or g.arts.firm(v) or g.profile.stands(v))
	# ring
	assert("ring" in field(["aragorn","mt_spear","mt_spear","mt_spear","mt_spear","mt_spear","mt_spear","mt_spear"],["feast_cup"]))
	a = mine("mt_spear"); var f = foes()
	for u in g.units: u.cell = Vector2i(16 if u.evil else 0,g.units.find(u)%11)
	f[0].cell = Vector2i(8,5); f[1].cell = Vector2i(9,5); f[1].calm = 0; f[1].shaken = false; a[0].cell = Vector2i(7,5)
	kill(a[0],f[0]); assert(not f[1].shaken)
	a[1].cell = g.RULES.neighbours(Vector2i(8,5)).filter(func(c):return not g.occupant(c))[0]
	kill(a[0],f[0]); assert(f[1].shaken)
	# wizards
	var wise = g.magic.BOOK.keys().filter(func(id):return g.roster.has(id) and not g.roster[id].evil if g.roster.has(id) and g.roster[id].has("evil") else g.roster.has(id) and g.roster[id].hero).slice(0,2)
	assert("council" in field(["aragorn"]+wise,["narya"]))
	var w = mine(wise[0])[0]; var will = w.will
	g.profile.pay_will(w,1); assert(w.will==will); g.profile.pay_will(w,1); assert(w.will==will-1)
	# dwarves
	assert("khazad" in field(["aragorn"]+g.roster.keys().filter(func(id):return g.roster[id].faction=="dwarf" and not g.roster[id].hero).slice(0,5),["thror_ring"]))
	var d = g.units.filter(func(u):return not u.evil and u.faction=="dwarf")[0]; v = foes()[0]; v.hp = 9; v.w = 9; v.d = 1; v.t = 0; v.tough = 0; v.will = 0
	for i in 8: P.felled(v,d,{ranged=false})
	assert(v.hp<9)
	# elves
	assert("ghosts" in field(["aragorn"]+g.roster.keys().filter(func(id):return g.roster[id].faction in g.RULES.ELVES and not g.roster[id].hero).slice(0,4),["cloak"]))
	d = g.units.filter(func(u):return not u.evil and u.faction in g.RULES.ELVES)[0]; g.current = d; g.ap = 0
	assert(P.slip(d) and g.ap==2 and not P.slip(d))
	# the dark
	assert(field(["aragorn","mt_spear"],["one_ring"])==[] and field(["aragorn","mt_spear"],["one_ring","iron_crown"])==["pact"])
	d = mine("mt_spear")[0]; var s = d.s
	for i in 5: kill(d,foes()[0])
	assert(d.s==s+3)
	# few
	assert(field(["aragorn","mt_spear","mt_spear","mt_spear"],[],"few")==["few"])
	d = mine("mt_spear")[0]; was = d.rally; P.turn(); assert(d.rally==was+2)
	assert(field(["aragorn","mt_spear","mt_spear","mt_spear","mt_spear","mt_spear","mt_spear"],[],"few")==[])
	# kings, and never more than two
	assert("kings" in field(["aragorn","legolas","gimli","mt_spear"],["elessar"]))
	a = mine("aragorn")[0]; d = mine("mt_spear")[0]; d.cell = a.cell+Vector2i(1,0); was = d.rally; kill(a,foes()[0]); assert(d.rally==was+2)
	assert(field(["aragorn","legolas","gimli","mt_spear"],["elessar","one_ring","iron_crown","lembas"]).size()==2)
	# outside the expedition they are silent
	r.active = false; assert(not P.on("kings")); P.turn()
	# and a battle with them plays through
	field(["aragorn","rohan_rider","rohan_rider","rohan_rider","rohan_rider","gondor_archer","gondor_archer","gondor_archer","gondor_archer"],["horseshoe","quiver"]); g.auto = true
	for i in 6000:
		g._process(.2)
		if g.outcome: break
	assert(g.outcome!="")
	print("PASS plays")
	quit()
