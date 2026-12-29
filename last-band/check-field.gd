extends SceneTree
const Net = preload("res://online.gd")
const Rules = Net.Rules
var r = Rules.new()

func _initialize():
	seed(2412)
	r.roster = JSON.parse_string(FileAccess.get_file_as_string("res://roster.json"))
	r.budget = 2000
	terrain()
	powers()
	record()
	full_games()
	quit()

func order(s,i,kind,to):
	return r.order(s,s.turn,{"rev":s.rev,"actor":i,"kind":kind,"to":to})

func terrain():
	r.arena = 0
	var old = r.start(["aragorn"],["saruman"])
	assert(r.snapshot(old) and not old.has("arena"))
	assert(not order(old,0,"act",34))
	for map in range(1,Rules.MAPS.size()):
		r.arena = map
		var s = r.start(Net.SAMPLE[0],Net.SAMPLE[1])
		assert(r.snapshot(s))
		var board = Rules.field(s)
		var land = Rules.Terrain.new()
		land.size = Vector2i(Rules.COLS,Rules.ROWS)
		for c in board.walls:
			assert(Rules.at(s,c)<0 and c not in board.trees)
			land.blocks[Rules.xy(c)] = 0
		assert(land.connected([Vector2i.ZERO]))
		for a in Rules.SIZE:
			for b in Rules.SIZE:
				assert(r.sight(s,a,b)==r.sight(s,b,a))
	r.arena = 1
	var s = r.start(["legolas"],["orc_sword"])
	s.turn = 0
	s.units[0].cell = 14
	s.units[1].cell = 16
	assert(not r.sight(s,14,16) and 16 not in r.options(s,0))
	assert(not order(s,0,"hit",16) and not order(s,0,"act",16))
	assert(not order(s,0,"move",15))
	s.units[0].cell = 22
	s.units[1].cell = 24
	var covered = r.forecast(s,0,1)
	s.units[1].cell = 25
	assert(covered.cover and covered.damage<r.forecast(s,0,1).damage)
	s.units[1].id = "witchking_fellbeast"
	s.units[1].cell = 14
	s.turn = 1
	var path = {}
	var actions = r.options(s,1,path)
	assert(15 not in actions and Rules.route(path,16)==[14,15,16])
	assert(order(s,1,"move",16) and s.locked==1)
	print("PASS old room, three connected maps, reciprocal LOS, movement, cover and flight")

func powers():
	var counts = {"act":0,"cast":0}
	var unique = {}
	var effects = {}
	for id in r.roster:
		var u = r.roster[id]
		var side = Rules.SIDES.find(u.side)
		var good = [id,"aragorn" if u.unique!="aragorn" else "gimli"] if side==0 else ["aragorn"]
		var evil = [id,"gothmog" if u.unique!="gothmog" else "witchking_foot"] if side==1 else ["gothmog"]
		var s = r.start(good,evil)
		assert(s,id)
		var i = side
		var j = 0 if side else 2
		s.turn = side
		var a = s.units[i]
		var book = r.book(a)
		assert(book.has("act")==u.hero,id)
		for slot in book:
			var d = book[slot]
			a.cell = 37
			var b = s.units[i+1]
			b.cell = 36
			b.hp = 1
			b.fate = 0
			if d.effect=="aim":b.id = "orc_archer" if side else "gondor_archer"
			s.units[j].cell = 38 if d.aim=="melee" else 40
			var options = r.targets(s,i,slot)
			assert(options.size()>0,id+" "+slot+" "+d.effect)
			var dest = options.keys()[0]
			var t = s.duplicate(true)
			assert(not order(t,i,slot,75))
			assert(order(t,i,slot,dest),id)
			assert(r.snapshot(JSON.parse_string(JSON.stringify(t))),id)
			assert(t.units[i][slot] and t.units[i].used)
			t.units[i].used = false
			t.turn = side
			assert(not order(t,i,slot,dest))
			t.event.power = "unknown"
			assert(not r.snapshot(t))
			counts[slot]+=1
			effects[d.effect]=true
			if slot=="act" and d.key:unique[d.key]=true
	print("PASS ",counts,", ",unique.size()," campaign deeds, ",effects.size()," effects across the roster")

func record():
	var s = r.start(["elrond","aragorn"],["orc_sword"])
	s.turn = 0
	s.units[1].hp -= 1
	assert(order(s,0,"act",11))
	assert(s.units[0].record[2]==1 and s.units[1].hp==r.roster.aragorn.w)
	var t = r.start(["aragorn"],["orc_sword"])
	t.turn = 0
	assert(order(t,0,"act",34) and t.units[0].status=="command")
	assert(r.profile(t.units[0]).a==r.roster.aragorn.a+1)
	assert(order(t,1,"guard",0) and order(t,0,"move",36))
	assert(t.units[0].status=="command" and order(t,0,"guard",0) and t.units[0].status=="")
	var bad = t.duplicate(true)
	bad.units[0].record = [-1,0,0,0]
	assert(not r.snapshot(bad))
	print("PASS healing, status expiry after move plus order, malformed stats")

func full_games():
	var counters = 0
	var casts = 0
	for map in range(1,Rules.MAPS.size()):
		r.arena = map
		for match_id in 2:
			var s = r.start(Net.SAMPLE[0],Net.SAMPLE[1])
			while s.winner==-1:
				var c = Net.AUTO.choose(r,s,s.turn)
				assert(order(s,c.actor,c.kind,c.to))
				if c.kind=="cast":casts+=1
				var e = s.event
				if e.loss and e.actor==e.victim:counters+=1
				s = JSON.parse_string(JSON.stringify(s))
				assert(r.snapshot(s) and s.rev<700)
				var loss = [0,0]
				var kills = [0,0]
				for a in s.units:
					var side = int(a.side)
					loss[side] += int(r.roster[a.id].w-a.hp+a.record[2])
					loss[1-side] -= int(a.record[0])
					kills[side] += int(a.hp==0)
					kills[1-side] -= int(a.record[1])
				assert(loss==[0,0] and kills==[0,0])
	assert(counters and casts)
	print("PASS six matches with per-action score checks, ",casts," spells and ",counters," damaging counters")
