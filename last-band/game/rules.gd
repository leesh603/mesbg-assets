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
	return clampi(int(a.shootValue)+int(b.cover or b.veil>0)+int(a.foul)+int(b.high>0)-int(a.high>0),2,6)

static func charged(a,b):
	return a.charge and b.mm<=32 and not b.guard

# Extra duel dice from charging, rank, support and hero acts.
static func dice(a,b,extra,lead):
	return int(a.a)+extra+int(lead and charged(a,b))+int(a.rank>=1)+int(a.reroll>0)+a.backed+int(a.high)+int(a.flank)

static func scared(a,b):
	return "terror" in b.traits and not "terror" in a.traits and a.calm<=0 and a.courage<5

static func skill(a,b):
	return a.f+a.tie-int(scared(a,b))-int(a.shaken)

static func marked(a,b,key):
	return a.mark.get(key,0) if a.mark and b.serial in a.mark.foes else 0

static func bane(a,b):
	var cut = a.bane.get("any",0)
	if "monster" in b.traits or b.mm>=60:
		cut += a.bane.get("monster",0)
	if b.faction in ["mordor","moria","gundabad","isengard","angmar"]:
		cut += a.bane.get("orc",0)
	return cut

static func threshold_for(a,b,shoot,charge):
	var base = wound((5 if a.caster else a.pull) if shoot else a.s,b.d+int(b.guard and shoot))
	if shoot:
		if a.first_shot and "arrow" in a.relics and ("monster" in b.traits or b.mm>=60):
			base-=2
		base -= marked(a,b,"shotBonus")
		if marked(a,b,"shotCap"):
			base = mini(base,marked(a,b,"shotCap"))
	else:
		if a.hero and a.first_strike and "narsil" in a.relics:
			base-=1
		if charge and "eohere_horn" in a.relics:
			base-=1
		if marked(a,b,"spectral"):
			base = wound(a.s,b.courage)
		base -= marked(a,b,"woundBonus")
		if marked(a,b,"cap"):
			base = mini(base,marked(a,b,"cap"))
		if b.caught and "durin_axe" in a.relics:
			base -= 1
	return clampi(base-bane(a,b)+b.tough,2,6)

static func ward(u):
	return "nenya" in u.relics and not u.ward_used

# A surrounded fighter cannot give ground and takes twice the blows.
static func blows(striker,victim,charge):
	return (int(striker.a)+int(charge)*(1+int("ram" in striker.perks))+int(striker.flank)*(1+int("pincer" in striker.perks)))*(2 if victim.caught else 1)

static func keen(a,b,ranged):
	return marked(a,b,"shotReroll" if ranged else "reroll")>0

static func attack(a,b,boost,extra,ally_f):
	var ranged = a.bow and distance(a.cell,b.cell)>1
	var need = aim(a,b) if ranged else 0
	var left = mini(6,best_roll(int(a.a) if ranged else dice(a,b,extra,true))+int(boost))
	if ranged and left<need and a.aimed>0:
		left = mini(6,best_roll(a.a)+int(boost))
	var right = need if ranged else best_roll(b.a*(2 if b.guard else 1)+int(b.rank>=1)+int(b.reroll>0)+b.backed+int(b.high))
	var fight = max(skill(a,b),ally_f) if extra else skill(a,b)
	var wins = left>=need if ranged else left>right
	if not ranged and left==right:
		wins = fight>skill(b,a) if fight!=skill(b,a) else randi_range(0,1)==1
	var striker = a if wins else b
	var victim = b if wins else a
	var damage = 0
	var charge = wins and not ranged and charged(a,b)
	var threshold = threshold_for(striker,victim,ranged,charge)
	if ranged:
		a.first_shot = false
	elif wins or not b.guard:
		striker.first_strike = false
	var spare = int(striker.edge)
	if wins or (not ranged and not b.guard):
		for i in (int(striker.a) if ranged else blows(striker,victim,charge)):
			var hit = randi_range(1,6)>=threshold
			if not hit and (keen(striker,victim,ranged) or ranged and a.rank>=3 and not a.moved):
				hit = randi_range(1,6)>=threshold
			elif not hit and spare>0:
				spare -= 1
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
	if victim.get("stout",0):
		damage = mini(damage,victim.stout)
	var head = "사격 %d / %d+"%[left,need] if ranged else "결투 %d 대 %d"%[left,right]
	var verb = "빗나감" if ranged and not wins else ("반격" if not wins and not b.guard else "공격")
	if b.guard and not wins and not ranged:
		verb = "방어"
	if wins and ranged and a.caster:
		verb = "마법"
	elif charge:
		verb = "돌진"
	if victim.caught and not ranged and (wins or not b.guard):
		verb = "포위"
	if prevented:
		verb = "운명 방어"
	return {need=need,ranged=ranged,counter=not wins and not ranged,damage=damage,
		left=left,right=right,verb=verb,missed=ranged and not wins,
		log="%s   ·   %s   ·   부상 %d+   ·   피해 %d"%[head,verb,threshold,damage]}

# P(max die = k) follows from subtracting two consecutive cumulative probabilities.
static func chance(a,b,boost,extra,ally_f,ranged,charge=false):
	if ranged:
		var miss = pow((aim(a,b)-1.0-int(boost))/6,a.a+extra)
		return 1.0-miss*(miss if a.aimed>0 else 1.0)
	var n = int(a.a)+extra+int(a.rank>=1)+int(charge)+int(a.reroll>0)+a.backed+int(a.high)+int(a.flank)
	var defence = b.a*(2 if b.guard else 1)+int(b.rank>=1)+int(b.reroll>0)+b.backed+int(b.high)
	var fight = max(skill(a,b),ally_f) if extra else skill(a,b)
	var tie = 0.5 if fight==skill(b,a) else float(fight>skill(b,a))
	var p = 0.0
	for k in range(1,7):
		var mass = pow(k/6.0,n)-pow((k-1)/6.0,n)
		var high = mini(k+int(boost),6)
		var below = pow((high-1)/6.0,defence)
		p += mass*(below+tie*(pow(high/6.0,defence)-below))
	return p
