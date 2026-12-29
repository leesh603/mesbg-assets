extends SceneTree
const Net = preload("res://online.gd")
const Rules = preload("res://versus_rules.gd")
var rules = Rules.new()

func _initialize():
	seed(579)
	rules.roster = JSON.parse_string(FileAccess.get_file_as_string("res://roster.json"))
	assert(not rules.valid([],0))
	assert(not rules.valid(["glorfindel_mounted","glorfindel_foot"],0))
	assert(not rules.valid(["sauron","morgoth"],1))
	assert(not rules.valid(["aragorn"],1))
	assert(not rules.valid(["not-a-unit"],0))
	assert(not rules.valid(["orc_archer",{}],1))
	var ids = []
	ids.resize(9)
	ids.fill("mt_spear")
	assert(not rules.valid(ids,0))
	for id in rules.roster:
		var u = rules.roster[id]
		if u.price>Rules.GOLD:continue
		var side = Rules.SIDES.find(u.side)
		assert(rules.valid([id],side))
		var s = rules.start([id] if not side else ["aragorn"],[id] if side else ["gothmog"])
		assert(rules.snapshot(s))
		s.turn = side
		assert(rules.options(s,side).size()>0)
	var st = rules.start(["gondor_archer"],["orc_sword"])
	st.turn = 0
	var cmd = {"rev":1,"actor":0,"kind":"move","to":37}
	for bad in [null,{},{"rev":1,"kind":"hit","actor":null}, {"rev":1,"kind":"hit","actor":1,"to":34}, {"rev":1,"kind":"hit","actor":0,"to":42}, {"rev":1,"kind":"move","actor":0,"to":-1}]:
		assert(not rules.order(st,0,bad))
	assert(not rules.order(st,1,cmd))
	assert(rules.order(st,0,cmd))
	assert(not rules.order(st,0,cmd))
	assert(st.locked==0 and st.turn==0)
	cmd.rev = 2
	assert(not rules.order(st,0,cmd))
	assert(rules.order(st,0,{"rev":2,"actor":0,"kind":"hit","to":42}))
	assert(st.event.shot)
	assert(not rules.snapshot({"units":[]}))
	check_equipment()
	check_auto()
	var blows = 0
	var kills = 0
	for game in 12:
		var s = rules.start(Net.SAMPLE[0],Net.SAMPLE[1])
		while s.winner==-1:
			s = JSON.parse_string(JSON.stringify(s))
			assert(rules.snapshot(s))
			var i = 0
			while not Rules.ready(s,i):i+=1
			var a = s.units[i]
			var options = rules.options(s,i)
			var dest = options.find_key("hit")
			if dest==null and s.locked==-1:
				var best = 999
				for cell in options:
					for b in s.units:
						if b.hp and b.side!=a.side:
							var d = Rules.R.distance(Rules.xy(cell),Rules.xy(b.cell))
							if d<best:
								best = d
								dest = cell
			var kind = options.get(dest,"guard")
			if kind=="hit":blows+=1
			assert(rules.order(s,s.turn,{"rev":s.rev,"actor":i,"kind":kind,"to":dest if dest!=null else 0}))
			assert(s.rev<700)
		assert(rules.snapshot(s))
		if s.round<Rules.LAST:kills+=1
	assert(blows>100 and kills>0)
	print("PASS versus: roster, illegal commands, reconnect snapshots, 12 matches, ",blows," attacks, ",kills," eliminations")
	quit()

func check_equipment():
	for n in [-200,0,350,600.1,99999,"600",null]:assert(not Rules.valid_budget(n))
	for n in [200,600,700.0,2000]:assert(Rules.valid_budget(n))
	rules.budget = 200
	assert(not rules.valid(["aragorn","gondor_archer"],0,["guardian_feather",""]))
	assert(not rules.valid(["aragorn"],0,["plate","pike"]))
	assert(not rules.valid(["aragorn"],0,["bogus"]))
	assert(not rules.valid(["mt_spear"],0,["arrowhead"]))
	assert(not rules.valid(["mt_spear"],0,[{}]))
	assert(rules.valid(["aragorn"],0,["guardian_feather"]))
	for item in Rules.ITEMS:
		var s = rules.start(["gondor_archer"],["orc_sword"],[item],["plate"])
		assert(rules.snapshot(JSON.parse_string(JSON.stringify(s))))
		var a = s.units[0]
		var u = rules.profile(a)
		var base = rules.roster[a.id]
		match item:
			"pike":assert(u.s==base.s+1)
			"whetstone":assert(u.f==base.f+1)
			"plate":assert(u.d==base.d+1)
			"guardian_feather":assert(a.fate==base.t+1)
			"ranger_boots":assert(Rules.speed(u)==Rules.speed(base)+1)
			"arrowhead":assert(u.pull==1)
		a.gear = "bad"
		assert(not rules.snapshot(s))
	rules.budget = Rules.GOLD

func check_auto():
	for game in 4:
		var s = rules.start(Net.SAMPLE[0],Net.SAMPLE[1])
		while s.winner==-1:
			var side = s.turn
			assert(Net.AUTO.choose(rules,s,1-side).is_empty())
			var c = Net.AUTO.choose(rules,s,side)
			assert(c.kind!="giveup")
			c.rev = s.rev
			assert(rules.order(s,side,c))
			assert(s.rev<700 and rules.snapshot(s))
		assert(Net.AUTO.choose(rules,s,s.turn).is_empty())
	print("PASS equipment, budgets and four full auto battles")
