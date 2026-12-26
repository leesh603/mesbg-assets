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

# Cover and foul weather each make a shot one harder.
static func aim(a,b):
	return clampi(int(a.shootValue)+int(b.cover)+int(a.foul),2,6)

static func charged(a,b):
	return a.charge and b.mm<=32 and not b.guard

static func threshold_for(a,b,shoot,charge):
	var base = wound((5 if a.caster else 3) if shoot else a.s,b.d+int(b.guard and shoot))
	if shoot:
		if a.first_shot and "arrow" in a.relics and ("monster" in b.traits or b.mm>=60):
			base-=2
	else:
		if a.hero and a.first_strike and "narsil" in a.relics:
			base-=1
		if charge and "eohere_horn" in a.relics:
			base-=1
	return maxi(2,base)

static func ward(u):
	return "nenya" in u.relics and not u.ward_used

static func attack(a,b,boost,extra,ally_f):
	var ranged = a.bow and distance(a.cell,b.cell)>1
	var need = aim(a,b) if ranged else 0
	var left = mini(6,best_roll(a.a+int(not ranged and charged(a,b))+extra+int(not ranged and a.rank>=1))+int(boost))
	var right = need if ranged else best_roll(b.a*(2 if b.guard else 1)+int(b.rank>=1))
	var fight = max(a.f,ally_f) if extra else a.f
	var wins = left>=need if ranged else left>right
	if not ranged and left==right:
		wins = fight>b.f if fight!=b.f else randi_range(0,1)==1
	var striker = a if wins else b
	var victim = b if wins else a
	var damage = 0
	var threshold = threshold_for(striker,victim,ranged,wins and charged(a,b))
	if ranged:
		a.first_shot = false
	elif wins or not b.guard:
		striker.first_strike = false
	if wins or (not ranged and not b.guard):
		for i in int(striker.a)+int(wins and not ranged and charged(a,b)):
			var hit = randi_range(1,6)>=threshold
			if not hit and ranged and a.rank>=3 and not a.moved:
				hit = randi_range(1,6)>=threshold
			damage+=int(hit)
	var prevented = 0
	if damage>0 and ward(victim):
		victim.ward_used = true
		prevented = int(randi_range(1,6)>=5)
	for i in mini(damage-prevented,victim.t):
		victim.t-=1
		if randi_range(1,6)>=4:
			prevented+=1
	damage-=prevented
	var head = "사격 %d / %d+"%[left,need] if ranged else "결투 %d 대 %d"%[left,right]
	var verb = "빗나감" if ranged and not wins else ("반격" if not wins and not b.guard else "공격")
	if b.guard and not wins and not ranged:
		verb = "방어"
	if wins and ranged and a.caster:
		verb = "마법"
	elif wins and not ranged and charged(a,b):
		verb = "돌진"
	if prevented:
		verb = "운명 방어"
	return {need=need,ranged=ranged,counter=not wins and not ranged,damage=damage,
		left=left,right=right,verb=verb,missed=ranged and not wins,
		log="%s   ·   %s   ·   부상 %d+   ·   피해 %d"%[head,verb,threshold,damage]}

# P(max die = k) follows from subtracting two consecutive cumulative probabilities.
static func chance(a,b,boost,extra,ally_f,ranged,charge=false):
	var dice = a.a + extra
	if ranged:
		return 1.0-pow((aim(a,b)-1.0-int(boost))/6,dice)
	dice+=int(a.rank>=1)+int(charge)
	var defence = b.a*(2 if b.guard else 1)+int(b.rank>=1)
	var fight = max(a.f,ally_f) if extra else a.f
	var tie = 0.5 if fight==b.f else float(fight>b.f)
	var p = 0.0
	for k in range(1,7):
		var mass = pow(k/6.0,dice)-pow((k-1)/6.0,dice)
		var high = mini(k+int(boost),6)
		var below = pow((high-1)/6.0,defence)
		p += mass*(below+tie*(pow(high/6.0,defence)-below))
	return p
