extends RefCounted

# Odd rows are displaced half a hex east.
static func neighbours(c):
	var dx = c.y%2
	return [c+Vector2i.LEFT,c+Vector2i.RIGHT,c+Vector2i(dx,-1),c+Vector2i(dx-1,-1),c+Vector2i(dx,1),c+Vector2i(dx-1,1)]

static func axial(c):
	return Vector2i(c.x-(c.y>>1),c.y)

static func distance(a,b):
	var v = axial(a)-axial(b)
	return maxi(absi(v.x),maxi(absi(v.y),absi(v.x+v.y)))

static func best_roll(n):
	var high = 0
	for i in int(n):
		high = maxi(high,randi_range(1,6))
	return high

static func wound(s,d):
	return clampi(4+ceili((d-s)/2.0),3,6)

static func attack(a,b,boost,extra,ally_f):
	var ranged = a.bow and distance(a.cell,b.cell)>1
	var left = mini(6,best_roll(a.a+extra)+int(boost))
	var right = 4 if ranged else best_roll(b.a*(2 if b.guard else 1))
	var fight = max(a.f,ally_f) if extra else a.f
	var wins = left>=4 if ranged else left>right
	if not ranged and left==right:
		wins = fight>b.f if fight!=b.f else randi_range(0,1)==1
	var striker = a if wins else b
	var victim = b if wins else a
	var damage = 0
	var threshold = wound(3 if ranged else striker.s,victim.d+int(victim.guard and ranged))
	if wins or (not ranged and not b.guard):
		for i in int(striker.a):
			damage += int(randi_range(1,6)>=threshold)
	var head = "사격 %d / 4+"%left if ranged else "결투 %d 대 %d"%[left,right]
	var verb = "빗나감" if ranged and not wins else ("반격" if not wins and not b.guard else "공격")
	if b.guard and not wins and not ranged:
		verb = "방어"
	return {ranged=ranged,counter=not wins and not ranged,damage=damage,
		left=left,right=right,verb=verb,missed=ranged and not wins,
		log="%s   ·   %s   ·   부상 %d+   ·   피해 %d"%[head,verb,threshold,damage]}

# P(max die = k) follows from subtracting two consecutive cumulative probabilities.
static func chance(a,b,boost,extra,ally_f,ranged):
	var dice = a.a + extra
	if ranged:
		return 1.0-pow((3.0-int(boost))/6,dice)
	var defence = b.a*(2 if b.guard else 1)
	var fight = max(a.f,ally_f) if extra else a.f
	var tie = 0.5 if fight==b.f else float(fight>b.f)
	var p = 0.0
	for k in range(1,7):
		var mass = pow(k/6.0,dice)-pow((k-1)/6.0,dice)
		var high = mini(k+int(boost),6)
		var below = pow((high-1)/6.0,defence)
		p += mass*(below+tie*(pow(high/6.0,defence)-below))
	return p
