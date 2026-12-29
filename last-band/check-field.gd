extends SceneTree
const Net = preload("res://online.gd")
const Rules = Net.Rules
var r = Rules.new()

func _initialize():
	seed(2412)
	r.roster = JSON.parse_string(FileAccess.get_file_as_string("res://roster.json"))
	r.budget = 2000
	terrain()
	r.full = false
	legacy_powers()
	record()
	r.full = true
	spellbooks()
	campaign_orders()
	all_deeds()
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

func legacy_powers():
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
	print("PASS warband-3 compatibility ",counts,", ",unique.size()," campaign deeds, ",effects.size()," effects across the roster")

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
				c.rev = s.rev
				assert(r.order(s,s.turn,c))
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

func spellbooks():
	var spells = {}
	var casters = 0
	var total = 0
	var acts = {}
	var campaign = Rules.Campaign.Valor.new()
	var magic = Rules.Campaign.Magic.new()
	for id in r.roster:
		var u = r.roster[id].duplicate()
		u.id = id
		magic.ready(u)
		campaign.ready(u)
		var side = Rules.SIDES.find(u.side)
		var good = [id,"gandalf" if u.unique!="gandalf" else "aragorn"] if not side else ["aragorn"]
		var evil = [id,"gothmog" if u.unique!="gothmog" else "witchking_foot"] if side else ["witchking_foot"]
		var s = r.start(good,evil)
		assert(s,id)
		var i = side
		s.turn = side
		var a = s.units[i]
		a.cell = 36
		var friend = s.units[i+1]
		friend.hp -= 1
		friend.cell = 35
		var foe = s.units[0 if side else 2]
		foe.cell = 38
		var book = r.book(a)
		if u.hero:
			assert(book.act.title==u.act.name and book.act.text==campaign.describe(u.act))
			acts[book.act.key] = true
		var list = book.keys()
		list.erase("act")
		assert(list==u.spells,id)
		if list:casters += 1
		for spell in list:
			var cells = r.targets(s,i,spell)
			assert(cells,id+" "+spell)
			var c = {"actor":i,"kind":"cast","spell":spell,"rev":s.rev,"to":cells.keys()[0],"dice":1}
			var t = s.duplicate(true)
			assert(r.order(t,side,c),id)
			assert(t.locked==i and t.units[i].cast and t.units[i].uses==1)
			assert(r.snapshot(JSON.parse_string(JSON.stringify(t))),id+" "+spell)
			c.rev = t.rev
			assert(not r.order(t,side,c))
			if not spells.has(spell):
				var success = t
				for attempt in 80:
					if success.event.success:break
					success = s.duplicate(true)
					assert(cast(success,i,spell,c.to,1))
				assert(success.event.success and r.snapshot(success),spell)
				var recipient = success.units[success.event.target]
				match spell:
					"bind":assert(recipient.bound and not recipient.guard)
					"chill","banish":assert(recipient.hp==foe.hp-1)
					"curse":assert(recipient.fate==0)
					"sap":assert(recipient.will==0)
					"heal":assert(recipient.hp==friend.hp+1 and success.units[i].record[2]==1)
					"will":assert(recipient.will==friend.will+1)
					"dread":assert(recipient.dread in [1,2,3])
					"wither":assert(recipient.weakness==1)
					"flame":assert(recipient.cell in success.fires)
					"command":assert(recipient.cell!=foe.cell)
					"light","fury":
						var field = "veil" if spell=="light" else "tough"
						assert(success.units[i].mods[field] and success.units[i+1].mods[field])
				spells[spell] = true
			total += 1
	assert(spells.size()==magic.LIST.size())
	print("PASS full campaign books, ",acts.size()," acts incl. fallback, ",casters," casters, ",spells.size()," spells, ",total," casts")

func cast(s,i,id,c,dice):
	return r.order(s,s.turn,{"actor":i,"kind":"cast","spell":id,"rev":s.rev,"to":c,"dice":dice})

func campaign_orders():
	var s = r.start(["aragorn"],["witchking_foot"])
	s.turn = 1
	s.units[1].cell = 35
	assert(not r.targets(s,1,"dart"))
	assert(order(s,1,"act",34))
	assert(s.units[0].will==2 and s.units[1].will==19)
	assert(s.units[1].mark.woundBonus==1 and s.locked==1)
	var resumed = JSON.parse_string(JSON.stringify(s))
	assert(r.snapshot(resumed) and r.matchup(resumed,1,0).need==Rules.R.wound(r.roster.witchking_foot.s,r.roster.aragorn.d)-1)
	assert(not order(s,1,"act",34) and order(s,1,"guard",0))
	assert(order(s,0,"guard",0) and order(s,1,"act",34))
	assert(s.units[1].uses==2 and s.units[0].will==1)
	s = r.start(["legolas"],["witchking_foot"])
	s.turn = 0
	s.units[1].cell = 38
	assert(order(s,0,"act",38))
	assert(s.units[0].again==2 and s.units[0].m==2 and r.matchup(s,0,1).aim_again)
	for shot in 3:
		assert(order(s,0,"hit",38))
		assert(s.locked==(0 if shot<2 else -1))
	s = r.start(["gandalf","legolas","aragorn"],["witchking_foot"])
	s.turn = 0
	s.units[3].cell = 38
	var before = s.duplicate(true)
	assert(not cast(s,0,"dart",38,1) and not cast(s,0,"bind",38,5) and not cast(s,0,"bind",38,0))
	assert(not cast(s,0,"act",38,1) and not cast(s,0,"will",34,1) and before==s)
	assert(order(s,0,"act",34))
	assert(s.units[1].mods.d==2 and s.units[2].mods.calm==1)
	assert(cast(s,0,"will",11,1))
	assert(not cast(s,0,"blast",38,1) and not order(s,1,"guard",0))
	assert(order(s,0,"guard",0))
	assert(order(s,3,"guard",0) and order(s,1,"guard",0) and order(s,2,"guard",0))
	assert(order(s,3,"guard",0))
	assert(s.units[1].mods.d==2)
	assert(order(s,0,"move",35))
	assert(not s.units[1].mods and not s.units[0].act and not s.units[0].cast and s.units[0].uses==2)
	assert(r.snapshot(JSON.parse_string(JSON.stringify(s))))
	print("PASS Black Crown drain and mark, Legolas three orders, group buff expiry, illegal spells, one act plus one cast, next-round refresh")

# Exercise the complete action language on controlled fixtures. Give each
# profile its required trigger, resource and target traits, independent of the
# real roster's availability. Normal eligibility is tested separately above.
func fixture_terms(v,text):
	for key in text.get_slice("|",0).split("&"):
		if key.begins_with("id="):v.unique = key.substr(3)
		if key.begins_with("tag="):v.traits.append(key.substr(4))
		if key.begins_with("f="):v.faction = key.substr(2)
		match key:
			"hero":v.hero = true
			"troop":v.hero = false
			"mounted":v.traits.append("mounted")
			"foot":v.traits.erase("mounted"); v.traits.erase("flying")
			"fear":v.shaken = true
			"shoot":v.bow = true
			"shield":v.weapon = "shield"
			"spear":v.traits.append("spear")
			"terror":v.traits.append("terror")
			"monster":v.traits.append("monster")
			"elite":v.f = 6
			"stronger":v.s = 15
			"light":v.d = 4
			"armoured":v.d = 7
			"wounded","hurt":v.w = 3; v.hp = 1
			"moved":v.moved = true
			"charged":v.charge = true
			"missingMight":v.m0 = v.m+1
			"missingWill":v.will0 = v.will+1
			"hasWill":v.will = 2
			"hasMight":v.m = 2

func all_deeds():
	var count = 0
	var game = r.campaign
	for id in r.roster:
		var data = r.roster[id]
		if not data.hero:continue
		var side = Rules.SIDES.find(data.side)
		var ally = "orc_sword" if side else "mt_spear"
		var enemies = ["mt_spear","gondor_archer"] if side else ["orc_sword","orc_archer"]
		var s = r.start(enemies if side else [id,ally],[id,ally] if side else enemies)
		var i = side*2
		s.turn = side
		var u = game.prepare(r,s,i)
		var friend = game.units[i+1]
		var enemy = game.units[2-i]
		var other = game.units[3-i]
		u.cell = Vector2i(4,3)
		friend.cell = Vector2i(4,2)
		enemy.cell = Vector2i(5,3)
		other.cell = Vector2i(5,2)
		for unit in game.units:unit.traits = unit.traits.duplicate()
		var act = u.act
		u.m = maxi(u.m,int(act.cost))
		u.will = maxi(u.will,int(act.cost))
		var who = act.select.get_slice(":",0)
		var candidate = friend if who=="ally" else (u if who=="self" else enemy)
		fixture_terms(candidate,act.select.get_slice(":",1))
		if act.when.begins_with("near:"):fixture_terms(friend,act.when.substr(5))
		else:fixture_terms(u,act.when.get_slice(";",0))
		if "alone" in act.when:friend.cell = Vector2i(0,0)
		if "alone" in act.select:other.cell = Vector2i(10,0)
		if "free" in act.select:friend.cell = Vector2i(2,2)
		if "free" in act.when:
			enemy.cell = Vector2i(7,3)
			other.cell = Vector2i(8,3)
		if "crowded" in act.select:enemy.cell = Vector2i(3,2)
		if "engaged" in act.select and who=="ally":enemy.cell = Vector2i(3,2)
		var choices = game.options("act")
		assert(choices,id+" "+act.when+" "+act.select)
		var e = {"actor":i}
		game.perform("act",Rules.xy(choices.keys()[0]),1,e)
		assert(not u.feat and e.power=="act",id)
		count += 1
	assert(count==293)
	print("PASS ",count," hero profiles with controlled activation conditions")
