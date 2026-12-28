extends SceneTree
# The newer relics, their sets, gear with rules of its own and the newer supplies, each tried in a real battle.
var g
var r
func _initialize(): call_deferred("go")

# A small expedition battle with the given relics, stood up and begun.
func field(relics,men=["aragorn","legolas","rohan_rider","warrior_minas_tirith"],foes=[],gear={}):
	for i in 30:
		var out = stand(relics,men,foes,gear)
		if not r.siege.on:
			return out

func stand(relics,men=["aragorn","legolas","rohan_rider","warrior_minas_tirith"],foes=[],gear={}):
	r.fresh()
	r.state.sound = false
	r.state.shake = false
	r.state.draft = false
	r.state.army = []
	for i in men.size():
		r.enlist(men[i])
		var m = r.state.army[-1]
		m.field = true
		m.quirk = ""
		m.build = ""
		m.gear = gear.get(men[i],[]).duplicate()
	r.state.relics = relics
	r.refresh()
	r.state.road.scheme = ""
	r.camp()
	r.start()
	r.fight()
	g.omen = {past=true}
	return g.units.filter(func(u):return not u.evil)

func who(id): return g.units[g.units.find_custom(func(u):return u.id==id)]
func foes(): return g.units.filter(func(u):return u.evil and u.hp>0)

func go():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	r = g.run
	r.file = "user://check-hoard.json"
	var H = r.hoard
	var S = load("res://hoard.gd")
	field([])
	# every treasure has a name, a text and a picture; every set is made of real relics
	for id in r.data.relics:
		assert(r.effect(id) and r.data.relics[id].name and ResourceLoader.exists("res://relics/relic_%s.png"%id),id)
	for id in g.supplies.ITEMS:
		assert(ResourceLoader.exists("res://items/%s.png"%id),id)
	for key in S.SETS:
		assert(S.SETS[key][1].all(func(id):return r.data.relics.has(id)) and S.SETS[key][1].size()>=S.SETS[key][2])
	for id in S.COMMON:
		assert(r.company.GEAR.has(id),id)
	var plain = {}
	for u in g.units:
		if not u.evil: plain[u.id] = u.duplicate()
	var bare = foes().map(func(u):return [u.id,int(u.d)])
	# numbers on the field
	field(["dragon_gold","amon_hen","druedain_drum","nauglamir","morgul_shard"])
	assert(who("aragorn").courage==plain.aragorn.courage-2 and who("aragorn").d==plain.aragorn.d+1 and who("aragorn").will==maxi(0,plain.aragorn.will-1))
	var far = who("legolas").reach # rain and fog shorten it as well
	assert(who("legolas").farther==3 and who("warrior_minas_tirith").hooks.has("wood"))
	g.cycle = 2
	H.turn()
	assert(who("legolas").reach==far-3)
	# sets
	field(["narya","nenya","vilya"])
	assert(H.whole("rings") and who("aragorn").m==plain.aragorn.m+1 and who("warrior_minas_tirith").m==plain.warrior_minas_tirith.m)
	field(["durin_axe","mazarbul","thrain_key"])
	assert(H.whole("durin") and who("warrior_minas_tirith").d==plain.warrior_minas_tirith.d+1)
	field(["durin_axe","mazarbul"])
	assert(not H.whole("durin") and who("warrior_minas_tirith").d==plain.warrior_minas_tirith.d)
	# the first round: webs and sleep
	field(["shelob_silk","luthien_cloak"])
	assert(foes().all(func(u):return u.stun) and foes().filter(func(u):return u.bound==1).size()==mini(3,foes().filter(func(u):return not u.leader and u.mm<60).size()))
	# the second and third
	field(["fireworks","helm_horn","beacon","one_ring"])
	var n = g.units.size()
	g.cycle = 2
	H.turn()
	assert(g.units.size()==n)
	g.cycle = 3
	who("aragorn").m = 0
	H.turn()
	assert(g.units.filter(func(u):return u.id=="rohan_rider" and u.get("guest",false)).size()==2)
	assert(g.units.filter(func(u):return u.id=="nazgul_mounted" and u.evil and u.cell.x==16).size()==1)
	assert(foes().any(func(u):return u.shaken) and who("aragorn").m==1)
	# killing
	field(["troll_purse","bard_string","valaroma"])
	var gold = r.state.gold
	var v = foes()[0]
	v.hero = true
	H.felled(who("legolas"),v,{ranged=true})
	assert(r.state.gold==gold+8 and who("legolas").rally==3)
	var rider = who("rohan_rider")
	g.current = rider
	rider.charge = true
	H.felled(rider,v,{})
	H.felled(rider,v,{})
	assert(rider.again==1)
	# the dead of Erech rise the round after the first man falls, once
	field(["erech_stone"])
	var fallen = who("warrior_minas_tirith")
	fallen.hp = 0
	r.felled(foes()[0],fallen,{})
	g.cycle = 2
	H.turn()
	H.turn()
	assert(g.units.filter(func(u):return u.id=="dead_soldier").size()==2)
	# holding on
	field(["barahir"],["aragorn","legolas","warrior_minas_tirith"],[],{"warrior_minas_tirith":["gondolin_charm"]})
	for u in g.units: u.t = 0
	var by = foes()[0]
	g.hurt(who("aragorn"),by,99)
	assert(who("aragorn").get("clung",false) and who("legolas").get("clung",false) and not who("warrior_minas_tirith").get("clung",false))
	# the blow that would have killed leaves him as he stood
	var man = who("warrior_minas_tirith")
	var before = man.hp
	assert(g.profile.cling(man,9)==before-1 and g.profile.cling(man,9)==9)
	# the armoury
	var kit = {"iron_boots":"stand","woses_belt":"wood","thief_pouch":"loot","warg_fang":"zest","red_arrow":"eager","orc_draught":"edge","spider_venom":"slow",
		"khazad_shield":"bash","mumak_lance":"force","galvorn":"save","gondolin_charm":"cling"}
	for id in kit:
		field([],["aragorn","warrior_minas_tirith"],[],{"warrior_minas_tirith":[id]})
		var u = who("warrior_minas_tirith")
		assert(r.company.fits(id,u.member) and u.hooks.has(kit[id]),id)
		if id=="red_arrow":
			assert(u.rally==3)
		if id=="orc_draught":
			assert(g.profile.sum("edge",u,foes()[0])==0)
			u.w = 2
			assert(g.profile.sum("edge",u,foes()[0])==1)
		if id=="spider_venom":
			var e = foes()[0]
			e.stun = false
			g.profile.won(u,e,{ranged=false,damage=1})
			assert(e.stun)
		if id=="khazad_shield":
			var e = foes().filter(func(x):return x.mm<50 and "mounted" not in x.traits)[0]
			g.profile.won(u,e,{ranged=false,damage=0,block=true})
			assert(e.down)
		if id=="thief_pouch":
			var had = r.state.gold
			var e = foes()[0]
			e.hp = 0
			g.profile.won(u,e,{ranged=false,damage=1})
			assert(r.state.gold==had+4)
	for id in S.GEAR:
		assert(r.company.effect(id) and r.state.army.is_empty()==false)
	assert(not r.company.fits("aranruth",{id="warrior_minas_tirith"}) and r.company.fits("aranruth",{id="aragorn"}) and r.company.fits("hadhafang",{id="legolas"}))
	# prices, pay, the road
	field([])
	var ware = r.company.price("plate")
	var wage = r.pay()
	r.state.relics = ["thrain_key","thror_ring","dragon_gold"]
	r.state.gold = 200
	assert(r.company.price("plate")==ceili(ware*.75) and r.company.worth("plate")==ware and r.pay()==wage+25+20)
	r.state.relics = ["pipeweed"]
	r.state.stop = {kind="rest",done=[],text="",offers=[{kind="xp",n=6},{kind="morale",n=1},{kind="gold",n=5}]}
	r.journey.buy(0)
	assert(not r.journey.spent())
	r.journey.buy(1)
	assert(r.journey.spent())
	for i in 300:
		assert(r.journey.relic(true) not in S.CURSED)
	r.state.relics = ["mathom","ent_draught","white_sapling"]
	r.state.bag = {}
	r.state.next = []
	r.state.army[0].scar = 2
	H.won()
	assert(g.supplies.total()==1 and int(r.state.army[0].scar)==1 and r.state.next.size()==1)
	# captains carry gear and leave it to the victor
	field([])
	var chief = foes()[0]
	chief.hero = true
	r.state.cleared = 12
	for i in 60:
		if not chief.has("trophy"):
			H.arm(chief)
	assert(chief.has("trophy") and not r.company.owned(chief.trophy))
	chief.hp = 0
	r.notes = []
	H.won()
	assert(r.state.stash.count(chief.trophy)==1 and r.notes.size()==1)
	H.won()
	assert(r.state.stash.count(chief.trophy)==1)
	r.state.cleared = 0
	# whole battles with everything at once run to their end
	var wins = 0
	for k in 6:
		field(S.RELICS.keys()+["narya","nenya","vilya","horseshoe","narsil"],["aragorn","legolas","rohan_rider","warrior_minas_tirith","gimli"],[],
			{"aragorn":["aranruth","beorn_token"],"gimli":["dramborleg","healer_satchel"],"legolas":["numenor_bow","hadhafang"],"rohan_rider":["eored_spurs"],"warrior_minas_tirith":["mumak_lance"]})
		g.auto = true
		for i in 6000:
			g._process(.4)
			if g.outcome:
				break
		assert(g.outcome!="")
		wins += int(g.outcome=="승리")
	print("PASS hoard: %d relics, %d sets, %d gear, %d supplies, soldiers' gear, cursed gifts, %d of 6 battles won"%[r.data.relics.size(),S.SETS.size(),r.company.GEAR.size(),g.supplies.ITEMS.size(),wins])
	quit()
