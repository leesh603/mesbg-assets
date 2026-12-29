extends SceneTree
# Comrades: how they come together, what it is worth, the blow taken for the other, grief, revenge, the way back.
func _initialize(): call_deferred("go")
var g
var r
func unit(m):
	for u in g.units:
		if is_same(u.get("member"),m): return u
func field():
	for m in r.state.army: m.field = true
	r.camp(); r.start()
	for col in r.state.road.cols:
		for n in col: n.sky = "clear"
	r.fight()
func side_by_side(a,b): # two rounds beside each other, everybody else far from them and each other
	var free = g.cells.filter(func(c):return not g.occupant(c) and c not in g.land.blocks)
	unit(a).cell = Vector2i(2,5); unit(b).cell = Vector2i(3,5)
	for u in g.units:
		if not u.evil and not is_same(u.get("member"),a) and not is_same(u.get("member"),b): u.hero = true # not counted
	r.fellows.round_end(); r.fellows.round_end()
func go():
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	r = g.run; r.file = "user://fellows.json"; seed(5)
	r.fresh(); r.refresh(); r.state.sound = false; r.state.draft = false; r.state.goal = 70; r.state.bought = 4
	for id in ["aragorn","mt_spear","mt_spear","mt_swordshield","gondor_archer"]: r.enlist(id)
	for m in r.state.army: m.quirk = ""; m.build = ""
	var F = r.fellows
	var a = r.state.army[1]; var b = r.state.army[2]
	assert(r.state.army.map(func(m):return m.no)==[1,2,3,4,5])
	for i in 2:
		r.journey.generate(); r.refresh(); field(); side_by_side(a,b)
		F.settle()
		assert(a.has("fellow")==(i==1),"battle %d"%i)
	assert(is_same(F.mate(a),b) and is_same(F.mate(b),a) and F.word(a)[1] and not r.state.army[3].has("fellow"))
	# three tiles apart they are worth one more in the duel
	r.journey.generate(); r.refresh(); field()
	var u = unit(a); var v = unit(b)
	u.cell = Vector2i(2,5); v.cell = Vector2i(5,5); g.valor.close_ties(); assert(u.tie==1 and v.tie==1)
	v.cell = Vector2i(9,5); g.valor.close_ties(); assert(u.tie==0)
	# not yet ready to die for him
	v.cell = Vector2i(3,5); assert(F.ward(u)==null)
	a.shared = 5; b.shared = 5
	assert(F.ward(u)!=null); v.cell = Vector2i(4,5); assert(F.ward(u)==null); v.cell = Vector2i(3,5)
	var foe = g.units.filter(func(x):return x.evil)[0]
	u.hp = 1; g.hurt(u,foe,3); assert(u.hp==0 or u.hp==1); assert(u.clung)
	u.hp = 1
	# he falls, the other rages
	var blows = v.a
	g.hurt(u,foe,9)
	assert(u.hp==0 and v.a==blows+1 and v.calm==1 and u.slain_by==foe.faction)
	r.dead_now = []; u.safe = false; r.toll(); F.settle()
	assert(b.lost and b.grief==3 and b.avenge==foe.faction and not F.word(b)[1])
	# grief weighs, the score stands
	r.state = JSON.parse_string(JSON.stringify(r.state)); r.refresh()
	b = r.state.army[1]; assert(int(b.no)==3)
	r.journey.generate(); r.refresh(); field(); v = unit(b)
	assert("avenge:"+b.avenge in v.rules)
	var plain = g.roster[b.id].courage
	assert(v.courage<=maxi(1,plain-1)+4)
	assert(g.profile.info("avenge:"+b.avenge)[0]=="복수")
	for i in 3: F.felled(v,{evil=true,faction=b.avenge})
	assert(not b.has("avenge") and b.mark=="fierce" and not b.has("fellow"))
	# brought back from the dead he finds his comrade again
	b.fellow = 2; b.lost = "x"; b.grief = 2; b.avenge = "mordor"
	assert(r.state.graves.size()==1); r.journey.raise_dead(); r.refresh()
	assert(not b.has("lost") and is_same(F.mate(b),r.state.army.back()))
	# a night by the fire binds two who have nobody, and eases the grief first
	for m in r.state.army: F.forget(m); m.field = true
	var night = F.night(); assert(night.kind=="fire")
	r.journey.describe(night); r.journey.grant(JSON.parse_string(JSON.stringify(night)))
	var one = F.find(int(night.a),r.state.army)
	assert(int(F.mate(one).no)==int(night.b) and F.night().get("a",-1)!=night.a)
	one.grief = 2; one.lost = "x"; one.avenge = ""; assert(F.night().kind=="wake")
	r.journey.grant({kind="wake"}); assert(not one.has("grief") and F.night().get("kind","")!="wake")
	assert(r.state.annals.back().f.size()==2)
	r.active = false; assert(F.ward(v)==null)
	print("PASS fellows")
	# how often it happens on the road
	quit()
