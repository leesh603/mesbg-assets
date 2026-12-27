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
	var base = wound(a.pull+a.lit if shoot else a.s,b.d+int(b.guard and shoot)+b.wall)
	if shoot:
		if a.first_shot and "arrow" in a.relics and ("monster" in b.traits or b.mm>=60):
			base-=2
		base -= marked(a,b,"shotBonus")
		if marked(a,b,"shotCap"):
			base = mini(base,marked(a,b,"shotCap"))
	else:
		base -= heavy(a)+int(charge and a.weapon=="lance")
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
	if b.bulwark:
		return 6
	return clampi(base-bane(a,b)+b.tough,2,6)

static func ward(u):
	return "nenya" in u.relics and not u.ward_used

# Whoever is surrounded or ridden down takes twice the blows.
static func blows(striker,victim,charge):
	if striker.bound:
		return 0
	return (int(striker.a)+int(charge)*int("ram" in striker.perks)+int(striker.flank)*(1+int("pincer" in striker.perks)))*(2 if victim.caught or charge else 1)

static func keen(a,b,ranged):
	return marked(a,b,"shotReroll" if ranged else "reroll")>0

const ELVES = ["rivendell","elf","lothlorien","mirkwood","doriath"]

# Two-handed weapons strike harder and parry worse; elven blades decide even duels.
static func heavy(u): return int(u.weapon in ["twohanded","mattock"])
static func elven(u): return u.faction in ELVES and u.weapon in ["sword","twohanded","sword_shield","glaive","spear","dagger"]

static func pool(a,b,extra=0,lead=true):
	if a.bound:
		return 1
	return dice(a,b,extra,lead)+a.standard

static func parry(b):
	if b.bound:
		return 1
	return b.a*(2 if b.guard else 1)+int(b.rank>=1)+int(b.reroll>0)+b.backed+int(b.high)+b.standard

# Chance that an even duel falls to a.
static func even(a,b,fight):
	if fight!=skill(b,a):
		return float(fight>skill(b,a))
	if elven(a)!=elven(b):
		return 2/3.0 if elven(a) else 1/3.0
	return .5

# ---- a duel in steps, so that Might can still turn it after the dice are seen
static func open(a,b,extra=0,ally_f=0):
	var r = {ranged=a.bow and distance(a.cell,b.cell)>1,need=0,right=0,lean=true,damage=0,hits=0,short=99,spent=0}
	if r.ranged:
		r.need = aim(a,b)
		r.left = best_roll(int(a.a)+extra)
		if r.left<r.need and a.aimed>0:
			r.left = maxi(r.left,best_roll(a.a))
		r.right = r.need
	else:
		r.left = maxi(1,best_roll(pool(a,b,extra))-heavy(a))
		r.right = maxi(1,best_roll(parry(b))-heavy(b))
		r.lean = randf()<even(a,b,maxi(skill(a,b),ally_f) if extra else skill(a,b))
	return judge(r)

static func judge(r):
	r.wins = r.left>=r.need if r.ranged else r.left>r.right or r.left==r.right and r.lean
	r.counter = not r.wins and not r.ranged
	r.missed = r.ranged and not r.wins
	return r

# Might the loser needs to win after all; 99 when no amount helps.
static func gap(r):
	var n = 99
	if r.ranged:
		n = r.need-r.left if not r.wins else 99
	elif r.wins:
		n = r.left-r.right+int(r.lean)
		return n if r.right+n<=6 else 99
	else:
		n = r.right-r.left+int(not r.lean)
	return n if r.left+n<=6 else 99

static func lift(r,n):
	if r.wins:
		r.right += n
	else:
		r.left += n
	r.spent += n
	return judge(r)

static func sides(a,b,r): return [a,b] if r.wins else [b,a]

static func strike_out(a,b,r):
	var striker = a if r.wins else b
	var victim = b if r.wins else a
	r.charge = r.wins and not r.ranged and charged(a,b)
	r.threshold = threshold_for(striker,victim,r.ranged,r.charge)
	if r.ranged:
		a.first_shot = false
	elif r.wins or not b.guard:
		striker.first_strike = false
	r.hits = 0
	r.short = 99
	var spare = int(striker.edge)
	if not striker.bound and (r.wins or (not r.ranged and not b.guard)):
		for i in (int(striker.a) if r.ranged else blows(striker,victim,r.charge)):
			var roll = randi_range(1,6)
			if roll<r.threshold and (keen(striker,victim,r.ranged) or r.ranged and a.rank>=3 and not a.moved):
				roll = randi_range(1,6)
			elif roll<r.threshold and spare>0:
				spare -= 1
				roll = randi_range(1,6)
			if roll>=r.threshold:
				r.hits += 1
			else:
				r.short = mini(r.short,r.threshold-roll)
	return r

static func finish(a,b,r):
	var victim = b if r.wins else a
	var damage = r.hits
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
	r.damage = damage
	var head = "사격 %d / %d+"%[r.left,r.need] if r.ranged else "결투 %d 대 %d"%[r.left,r.right]
	r.verb = "빗나감" if r.missed else ("반격" if not r.wins and not b.guard else "공격")
	if b.guard and not r.wins and not r.ranged:
		r.verb = "방어"
	if r.charge:
		r.verb = "돌진"
	if victim.caught and not r.ranged and (r.wins or not b.guard):
		r.verb = "포위"
	if prevented:
		r.verb = "운명 방어"
	r.log = "%s%s   ·   %s   ·   부상 %d+   ·   피해 %d"%[head,"   ·   위력 %d"%r.spent if r.spent else "",r.verb,r.threshold,damage]
	return r

static func attack(a,b,boost,extra,ally_f):
	var r = open(a,b,extra,ally_f)
	if boost and not r.wins and gap(r)<=int(boost):
		lift(r,gap(r))
	return finish(a,b,strike_out(a,b,r))

static func odds_of(n,k): return pow(k/6.0,n)-pow((k-1)/6.0,n)

# Every pair of highest dice, weighed. boost is Might the attacker is ready to add.
static func chance(a,b,boost,extra,ally_f,ranged,charge=false):
	if ranged:
		var miss = pow(clampf((aim(a,b)-1.0-int(boost))/6,0,1),a.a+extra)
		return 1.0-miss*(miss if a.aimed>0 else 1.0)
	var n = 1 if a.bound else int(a.a)+extra+int(a.rank>=1)+int(charge)+int(a.reroll>0)+a.backed+int(a.high)+int(a.flank)+a.standard
	var m = parry(b)
	var tie = even(a,b,maxi(skill(a,b),ally_f) if extra else skill(a,b))
	var p = 0.0
	for k in range(1,7):
		var mine = mini(6,maxi(1,k-heavy(a))+int(boost))
		for j in range(1,7):
			var his = maxi(1,j-heavy(b))
			p += odds_of(n,k)*odds_of(m,j)*(1.0 if mine>his else (tie if mine==his else 0.0))
	return p
