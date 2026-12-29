extends RefCounted
# Pick one legal order for the local side. The host still checks and rolls it.
const Rules = preload("res://versus_rules.gd")
const R = Rules.R

# Reverse distance to any live enemy prevents walking back and forth at
# an impassable crag. Ignore other figures here, never in the legal orders.
static func approach(s,side):
	var queue = []
	var distance = {}
	for b in s.units:
		if b.hp and b.side!=side:
			queue.append(int(b.cell))
			distance[int(b.cell)] = 0
	for c in queue:
		for n in R.neighbours(Rules.xy(c)):
			if n.x<0 or n.y<0 or n.x>=Rules.COLS or n.y>=Rules.ROWS:continue
			var cell = n.y*Rules.COLS+n.x
			if cell in distance or cell in Rules.field(s).walls:continue
			distance[cell] = distance[c]+1
			queue.append(cell)
	return distance

# Use the same eligible sets as manual orders, including support and denial.
static func ability(r,s,i):
	var a = s.units[i]
	var book = r.book(a)
	if not book:return {}
	var game = r.campaign
	var u = game.prepare(r,s,i)
	var best = {}
	var top = 0.0
	for slot in book:
		var choices = game.options(slot)
		if not choices:continue
		if slot=="act":
			return {"actor":i,"kind":"act","to":choices.keys()[0],"score":210}
		for cell in choices:
			var v = game.occupant(r.xy(cell))
			var score = 0.0
			match slot:
				"bind":score = 3+v.a+int(v.hero)*2
				"command","blast":
					var result = game.magic.outlook(u,slot,v)
					score = (5 if slot=="blast" else 1)+3*int(result[1] in ["hit","fire"])
				"flood":score = 4*game.circle(v,1).size()
				"wrath":score = 3*game.valor.foes(u,3).size()
				"light","fury":score = game.circle(u,3).size()*1.3
				"heal":score = 10 if v.hp==1 else 7
				"will":score = 2 if v.spells and v.will<v.will0 else 0
				"dread":score = 1.5 if v.courage>2 else 0
				"curse","sap":score = 2*minf(4,v.t if slot=="curse" else v.will)
				"wither":score = 2 if v.s>2 else 0
				_:score = 6+int(v.hp==1)*3
			var dice = 2 if u.will>=3 and book[slot].difficulty>=4 else 1
			score *= game.odds(slot,v.cell,dice)
			if score>top:
				top = score
				best = {"actor":i,"kind":"cast","spell":slot,"to":cell,"dice":dice,"score":(201 if game.ap>=5 else 111)+score}
	return best

static func choose(rules,s,side):
	if s.turn!=side or s.winner!=-1:return {}
	var path = approach(s,side)
	var best = {}
	var value = -INF
	for i in s.units.size():
		if not Rules.ready(s,i):continue
		var a = s.units[i]
		var u = rules.profile(a)
		var actions = rules.options(s,i)
		if Rules.campaign_mode(s):
			var plan = ability(rules,s,i)
			if plan and plan.score>value:
				value = plan.score
				best = plan
		for slot in ([] if Rules.campaign_mode(s) else Rules.Powers.SLOTS):
			var choices = rules.targets(s,i,slot)
			if not choices:continue
			var power = rules.book(a)[slot]
			for dest in choices:
				var j = Rules.at(s,dest)
				var b = s.units[j]
				var priority = 0.0
				match power.aim:
					"heal":priority = 202 if b.hp==1 else 199
					"ally","foe":
						if b.get("status",""):continue
						priority = 101+minf(5,rules.profile(b).a)+int(not b.used)
						if j==i:priority -= 4
					_:
						var d = rules.forecast(s,i,j,slot)
						priority = 200.04+d.damage*(1.6 if b.hp==1 else 1.0)-d.risk*(1.3 if a.hp==1 else .65)+.08*int(not b.used)
				if priority>value:
					value = priority
					best = {"actor":i,"kind":slot,"to":dest}
		if best.is_empty():best = {"actor":i,"kind":"guard","to":0}
		for cell in actions:
			if actions[cell]=="hit":
				var j = Rules.at(s,cell)
				var foe = s.units[j]
				var d = rules.forecast(s,i,j)
				var gain = d.damage*(1.6 if foe.hp==1 else 1.0)
				var risk = d.risk*(1.3 if a.hp==1 else .65)
				var priority = 200+gain-risk+.08*int(not foe.used)
				if priority>value:
					value = priority
					best = {"actor":i,"kind":"hit","to":cell}
				continue
			var score = -INF
			for b in s.units:
				if not b.hp or b.side==side:continue
				var distance = R.distance(Rules.xy(cell),Rules.xy(b.cell))
				var ranged = Rules.reach(u)>1
				var shot = ranged and distance>1
				var strength = 3+u.get("pull",0) if shot else u.s
				var foe = rules.profile(b)
				var chance = R.share(R.wound(strength,foe.d+int(b.guard)))
				var weight = chance*10 + 4.0/(b.hp+b.fate*.5)
				if not shot:weight += (u.f-foe.f)*.45+(u.a-foe.a)
				if distance<=Rules.reach(u) and rules.sight(s,cell,b.cell):
					# Archers keep their distance. Riders seek an unmounted target.
					var bonus = distance if shot else (2 if "mounted" in u.traits and "mounted" not in foe.traits else 0)
					score = maxf(score,100+weight+bonus)
				else:
					var steps = distance if "flying" in u.traits else path.get(cell,distance)
					score = maxf(score,weight-10*steps)
			if cell in Rules.field(s).trees:score += 1.5
			if score>value:
				value = score
				best = {"actor":i,"kind":actions[cell],"to":cell}
	return best

# Start with a faction, then add allies where the budget or the unit pool
# calls for them. Always pass the same roster and item checks as a human.
static func company(rules,side):
	var factions = [["gondor","rohan","elf","dwarf","rivendell"],["mordor","isengard","gundabad","angmar","moria"]]
	var home = factions[side].pick_random()
	var pool = []
	for id in rules.roster:
		var u = rules.roster[id]
		if u.side==Rules.SIDES[side] and u.price<=rules.budget:pool.append(id)
	var ids = []
	var gear = []
	var left = rules.budget
	var aim = mini(Rules.LIMIT,3+int(rules.budget/100))
	var ranged = false
	for i in Rules.LIMIT:
		var pick = ""
		var best = -INF
		var target = left/float(maxi(1,aim-i))
		if i==0:target *= 1.85
		for id in pool:
			var u = rules.roster[id]
			if u.price>left or not rules.valid(ids+[id],side):continue
			var score = randf()*.36-absf(u.price-target)/target
			if u.faction==home:score += .52
			if i==0 and u.hero:score += .38
			if i>0 and not ranged and Rules.reach(u)>1:score += .32
			if score>best:
				pick = id
				best = score
		if not pick:break
		pool.erase(pick)
		ids.append(pick)
		gear.append("")
		left -= int(rules.roster[pick].price)
		ranged = ranged or Rules.reach(rules.roster[pick])>1
		if left<20:break
	for i in ids.size():
		var choices = ["arrowhead","guardian_feather","plate","pike","whetstone","ranger_boots"]
		for item in choices:
			if rules.price(item)>left or not rules.fits(ids[i],item):continue
			gear[i] = item
			left -= rules.price(item)
			break
	return {"ids":ids,"gear":gear}
