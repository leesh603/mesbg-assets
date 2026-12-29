extends RefCounted
# Pick one legal order for the local side. The host still checks and rolls it.
const Rules = preload("res://versus_rules.gd")
const R = Rules.R

static func choose(rules,s,side):
	if s.turn!=side or s.winner!=-1:return {}
	var best = {}
	var value = -INF
	for i in s.units.size():
		if not Rules.ready(s,i):continue
		var a = s.units[i]
		var u = rules.profile(a)
		var actions = rules.options(s,i)
		if best.is_empty():best = {"actor":i,"kind":"guard","to":0}
		for cell in actions:
			var attack = actions[cell]=="hit"
			var score = -INF
			for b in s.units:
				if not b.hp or b.side==side:continue
				if attack and b.cell!=cell:continue
				var distance = R.distance(Rules.xy(cell),Rules.xy(b.cell))
				var ranged = Rules.reach(u)>1
				var shot = ranged and (R.distance(Rules.xy(a.cell),Rules.xy(b.cell))>1 if attack else distance>1)
				var strength = 3+u.get("pull",0) if shot else u.s
				var foe = rules.profile(b)
				var chance = R.share(R.wound(strength,foe.d+int(b.guard)))
				var weight = chance*10 + 4.0/(b.hp+b.fate*.5)
				if not shot:weight += (u.f-foe.f)*.45+(u.a-foe.a)
				if attack:
					score = 200+weight
				elif distance<=Rules.reach(u):
					# Archers keep their distance. Riders seek an unmounted target.
					var bonus = distance if shot else (2 if "mounted" in u.traits and "mounted" not in foe.traits else 0)
					score = maxf(score,100+weight+bonus)
				else:
					score = maxf(score,weight-10*(distance-Rules.reach(u)))
			if score>value:
				value = score
				best = {"actor":i,"kind":actions[cell],"to":cell}
	return best
