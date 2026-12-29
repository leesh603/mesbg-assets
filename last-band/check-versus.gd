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
