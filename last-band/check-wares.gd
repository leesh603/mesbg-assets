extends SceneTree
# Things of renown: each has a rule or an art of its own, every art does what its card says, and the fallen are not for hire.
func _initialize(): call_deferred("go")
var g
func duel(mine,theirs,gear="",there=Vector2i(8,5)):
	g.reset(); g.land.clear(); g.units.clear()
	var a = g.make_unit(mine,Vector2i(7,5)); a.evil = false
	if gear: g.run.company.add(a,g.run.company.GEAR[gear][0])
	var b = g.make_unit(theirs,there); b.evil = true
	g.make_unit("moria_goblin",Vector2i(15,1)).evil = true
	g.make_unit("gondor_archer",Vector2i(1,9)).evil = false
	g.prepare(); g.spirit = [6,6]
	return [a,b]
func use(u,id,c):
	u.skill = id; g.ap = 12; g.rebuild()
	assert(g.arts.cells(u).has(c),id+" has no mark")
	g.arts.use(u,c)
	for i in 400:
		g._process(.05)
		if g.phase=="ready" or g.outcome: break
func go():
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false); seed(12)
	var r = g.run; var c = r.company; var A = g.arts; var L = g.valor.lore.costs
	r.file = "user://wares.json"; r.state = {}; r.fresh(); r.state.sound = false; r.state.shake = false; r.state.might = false
	var own = 0; var M = g.hud.menu; M.h = g.hud; M.g = g; M.r = r; M.s = r.state
	for id in c.GEAR:
		var e = c.GEAR[id][0]
		assert(c.effect(id)!="",id)
		for one in str(e.get("rule","")).split(" ",false): assert(g.profile.RULES.has(one),id)
		if e.has("art"): assert(A.LIST.has(e.art),id); assert(A.LIST[e.art][0] in c.effect(id),id)
		assert(M.lines(c.effect(id),428,19).size()<3 and M.lines(c.effect(id),254,18).size()<4,"card too full: "+id)
		if c.rarity(id)>=2:
			own += 1
			assert(e.has("rule") or e.has("art"),"plain numbers only: "+id)
	for id in A.LENT: assert(c.GEAR.values().any(func(e):return e[0].get("art","")==id),"nobody lends "+id)
	# every lent art can be used and leaves nothing behind
	var bearer = {"feint":["elrond","hadhafang"],"pierce":["aragorn","dramborleg"],"stun":["radagast","brown_staff"],"seven":["aragorn","ringil"],"quake":["aragorn","grond_eq"],"horn":["boromir","horn_gondor"],"light":["frodo","galadriel_phial"],"foresee":["aragorn","palantir"],"fatal":["bard","black_arrow"]}
	for id in bearer:
		var p = duel(bearer[id][0],"orc_sword",bearer[id][1],Vector2i(10,5) if id=="fatal" else Vector2i(8,5))
		assert(id in p[0].powers and p[0].powers.size()>1,str([id,p[0].powers]))
		if id=="fatal": p[0].bow = true
		p[1].hp = 9; p[1].w = 9; p[0].hp = 9
		use(p[0],id,p[1].cell if A.LIST[id][3]=="foe" else p[0].cell)
		assert(p[0].trick=="" and p[0].thrust==0,str([id,g.phase,p[0].trick]))
		p[0].skill = id; p[0].bound = 0; g.ap = 9
		assert(A.can(p[0])==(id not in A.ONCE),id+" once")
	# the horn frightens soldiers, never captains
	var heard = 0
	for i in 40:
		var p = duel("boromir","orc_sword","horn_gondor")
		use(p[0],"horn",p[0].cell); heard += int(p[1].stun or p[1].shaken)
		p = duel("boromir","orc_captain","horn_gondor"); use(p[0],"horn",p[0].cell); assert(not p[1].shaken)
	assert(heard>4 and heard<40,str(heard))
	# starlight binds spiders and shades, only frightens others
	var p = duel("frodo","mirkwood_spider","galadriel_phial"); use(p[0],"light",p[0].cell); assert(p[1].bound and p[1].shaken)
	p = duel("frodo","orc_sword","galadriel_phial"); use(p[0],"light",p[0].cell); assert(not p[1].bound and p[1].shaken)
	# who looked into the stone goes first
	for i in 30:
		duel("aragorn","orc_sword","palantir"); g.units[0].foresee = g.cycle; g.cycle += 1; g.line_up(); assert(g.lead==0 and g.toss[0]==6)
	# blades against those they were made for
	var R = g.RULES
	var tally = func(mine,theirs,gear,n):
		var sum = 0
		for i in n:
			var q = duel(mine,theirs,gear); q[1].hp = 40
			var s = R.open(q[0],q[1]); s.wins = true; s.counter = false; sum += R.strike_out(q[0],q[1],s).hits
		return sum/float(n)
	assert(tally.call("thorin","orc_sword","orcrist",300)>tally.call("thorin","orc_sword","",300)*1.6)
	assert(tally.call("eomer_foot","orc_sword","guthwine",300)>tally.call("eomer_foot","orc_sword","",300))
	p = duel("thorin","orc_sword","orcrist"); assert(R.scared(p[1],p[0])); p = duel("thorin","easterling_swordshield","orcrist"); assert(R.scared(p[1],p[0])==(p[1].kin=="orc" and p[1].courage<5))
	p = duel("merry","nazgul_sword","barrow_blade"); var need = R.threshold_for(p[0],p[1],false,false); p = duel("merry","nazgul_sword"); assert(need<R.threshold_for(p[0],p[1],false,false))
	p = duel("aragorn","orc_sword","oath_stone"); p[0].moved = false; var still = g.profile.armour(p[0]); p[0].moved = true; assert(still==g.profile.armour(p[0])+2)
	p = duel("hurin_thalion","orc_sword","dragon_helm"); assert("terror" in p[0].traits and "terror" not in g.roster.hurin_thalion.traits)
	p = duel("aragorn","orc_sword","war_horn"); var mate = g.make_unit("gondor_archer",Vector2i(6,5)); mate.evil = false; g.profile.stale = true; assert(g.profile.nerve(mate)==int(mate.courage)+1)
	# the enemy knows how to use them too
	var used = {}
	for k in 30:
		for id in ["angmar_mace","grond_eq","brown_staff","dramborleg","ringil","horn_gondor"]:
			p = duel("warrior_minas_tirith","orc_captain",id if false else ""); c.add(p[1],c.GEAR[id][0]); var q = g.make_unit("gondor_archer",Vector2i(9,5)); q.evil = false; g.make_unit("mt_spear",Vector2i(8,4)).evil = false; g.make_unit("mt_spear",Vector2i(7,4)).evil = false; g.make_unit("mt_spear",Vector2i(8,6)).evil = false
			g.index = g.units.find(p[1]); g.current = p[1]; g.ap = 9; g.rebuild(); var e = A.best(p[1],0.0)
			if e.cell!=g.ZERO: used[p[1].skill] = used.get(p[1].skill,0)+1
	assert(used.has("sweep") and used.has("quake") and used.has("seven"),str(used))
	# the fallen are not for hire
	r.state = {}; r.fresh(); r.state.sound = false; r.state.draft = false; r.state.cleared = 12; r.state.gold = 9000; r.refresh()
	r.enlist("aragorn"); r.enlist("mt_spear"); r.enlist("gimli")
	assert(r.recruits.eligible("legolas"))
	for id in ["gimli","mt_spear"]: r.journey.bury(r.state.army.filter(func(m):return m.id==id)[0])
	assert(not r.recruits.eligible("gimli") and r.recruits.eligible("mt_spear"))
	r.state.graves.clear(); assert(not r.recruits.eligible("gimli")) # though his grave is no longer listed
	for i in 40: r.recruits.roll(); assert("gimli" not in r.state.market_units.ids)
	assert(r.stories.word(["join","gimli"])=="금화 +60")
	r.journey.bury(r.state.army[0]); for id in g.roster: if r.family(id)=="aragorn": assert(not r.recruits.eligible(id),id)
	r.journey.raise_dead(); assert(r.state.army[0].id=="aragorn" and "aragorn" not in r.state.lost and not r.slain("aragorn"))
	r.state.army.clear(); assert(r.recruits.eligible("aragorn"))
	print("PASS wares: %d of renown, horn %d/40, enemy uses %s"%[own,heard,used])
	quit()
