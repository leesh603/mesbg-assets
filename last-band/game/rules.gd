extends RefCounted
static var book # profile.gd: what each fighter's special rules add

# Odd rows are displaced half a hex east.
static func neighbours(c):
	var dx = c.y%2
	return [c+Vector2i.LEFT,c+Vector2i.RIGHT,c+Vector2i(dx,-1),c+Vector2i(dx-1,-1),c+Vector2i(dx,1),c+Vector2i(dx-1,1)]

static func axial(c):
	return Vector2i(c.x-(c.y>>1),c.y)

static func distance(a,b):
	var y = a.y-b.y # asked thousands of times in a turn, so written out
	var x = a.x-(a.y>>1)-b.x+(b.y>>1)
	return maxi(absi(x),maxi(absi(y),absi(x+y)))

static var thrown = [] # every die of the last throw, for the table

static func best_roll(n):
	var high = 0
	thrown = []
	for i in int(n):
		thrown.append(randi_range(1,6))
		high = maxi(high,thrown[-1])
	return high

# What a blow has to roll. Above 6 it takes a six and then a second roll: 7 is 6/4+, 8 is 6/5+, 9 is 6/6.
const WORST = 9
static func wound(s,d):
	return clampi(4+ceili((d-s)/2.0),3,WORST)

static func pierces(n,first=0):
	var roll = first if first else randi_range(1,6)
	return roll>=n if n<=6 else roll==6 and randi_range(1,6)>=n-3

static func share(n): return (7.0-n)/6 if n<=6 else (10.0-n)/36
static func label(n): return "%d+"%n if n<=6 else "6/%d+"%(n-3)

# Throw a single spear. The rider keeps all attacks in a melee.
static func shots(a):return 1 if a.get("javelin",false) else int(a.a)

# Cover and foul weather each make a shot one harder.
static func aim(a,b):
	if a.get("trick","")=="fatal":return 2
	var open_ = a.sure>0 or book.has(a,"sure")
	return clampi(int(a.shootValue)+(0 if open_ else int(b.cover or b.veil>0))-book.sum("hit",a,b,true)+book.sum("shade",b)+int(a.foul)+int(b.high>0)-int(a.high>0),2,6)

# Who carries a shield: written on the profile or painted on the figure.
const SHIELDS = ["shield","round","shieldLord","greenSpear"]
static func bears(u): return "shield" in u.weapon or u.kit in SHIELDS and u.mm<50 and not u.weapon in ["bow","crossbow","staff"]

static func charged(a,b):
	return a.charge and b.mm<=32

# Horse and rider bear a man down unless he is as strong as a troll, or mounted himself.
static func ridden(a,b): return charged(a,b) and "mounted" in a.traits and b.s<6 and not "mounted" in b.traits

# Extra duel dice from charging, rank, support and hero acts.
static func dice(a,b,extra,lead):
	return int(a.a)+extra+int(lead and charged(a,b))+craft(a,b)+int(lead and a.rush>0)+int(a.rank>=1)+int(a.reroll>0)+a.backed+int(a.high)+int(a.flank)

static func scared(a,b):
	return ("terror" in b.traits or book.hooks("awe",b,a)) and not "terror" in a.traits and a.calm<=0 and book.nerve(a)<5 and not book.has(a,"calm")

# Extra duel dice his own rules and his companions lend him, less what the enemy takes away.
static func craft(a,b): return book.sum("die",a,b)+book.sum("edge",a,b)+int(a.dared==b.serial)-book.sum("cramp",b,a)-int(b.get("trick","")=="feint")

static func skill(a,b):
	var n = a.f+a.tie-int(scared(a,b))-int(a.shaken)+book.sum("fight",a,b)-book.sum("daze",b,a)
	return maxi(n,int(b.f)) if book.has(a,"match") else n

static func marked(a,b,key):
	return a.mark.get(key,0) if a.mark and b.serial in a.mark.foes else 0

static func bane(a,b):
	var cut = a.bane.get("any",0)
	if "monster" in b.traits or b.mm>=60:
		cut += a.bane.get("monster",0)
	if b.faction in ["mordor","moria","gundabad","isengard","angmar"]:
		cut += a.bane.get("orc",0)
	if a.bane.get("man",0) and book.race(b)=="man":
		cut += a.bane.man
	return cut

static func threshold_for(a,b,shoot,charge):
	var base = wound(a.pull+a.lit if shoot else a.s+book.sum("force",a,b)+a.get("thrust",0),b.d-b.get("thrust",0)+2*int(b.caught and "mazarbul" in b.relics)+int(b.guard and shoot)*(1+int(bears(b)))+b.wall+book.armour(b)-int(shoot)*int(b.get("soft",0)))
	if shoot:
		if a.first_shot and "arrow" in a.relics and ("monster" in b.traits or b.mm>=60):
			base-=2
		base -= marked(a,b,"shotBonus")
		if marked(a,b,"shotCap"):
			base = mini(base,marked(a,b,"shotCap"))
	else:
		if not book.has(b,"tight"):
			if a.rip: # the brutal power: strength against strength
				base = mini(base,wound(a.s,b.s))
			elif book.hooks("rend",a,b): # a monster's common blow only bites deeper
				base = wound(a.s+book.sum("force",a,b),b.d-2+b.wall+book.armour(b))
		if book.hooks("spectral",a,b):
			base = mini(base,wound(a.s,maxi(2,book.nerve(b))))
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
	base -= book.sum("wound",a,b,shoot)+int(not shoot and a.dared==b.serial)
	var cap = book.best("cap",a,b,shoot)
	if cap:
		base = mini(base,cap)
	if b.bulwark or book.hooks("shell",b,a):
		return 6
	return clampi(base-bane(a,b)+b.tough,2,WORST)

static func ward(u):
	return "nenya" in u.relics and not u.ward_used

# Whoever is surrounded, prone or ridden down takes twice the blows.
static func blows(striker,victim,charge):
	if striker.bound:
		return 0
	return maxi(1,int(striker.a)+book.sum("edge",striker,victim)+book.sum("swing",striker,victim)+int(striker.dared==victim.serial)+int(charge)*int("ram" in striker.perks)+int(striker.flank)*(1+int("pincer" in striker.perks)))*(2 if victim.caught or victim.down or charge else 1)

static func keen(a,b,ranged):
	return marked(a,b,"shotReroll" if ranged else "reroll")>0

const ELVES = ["rivendell","elf","lothlorien","mirkwood","doriath"]

# Two-handed weapons strike harder and parry worse; elven blades decide even duels.
static func heavy(u): return int(u.weapon in ["twohanded","mattock"])
static func clumsy(u): return heavy(u)*int(not book.has(u,"burly"))
static func elven(u): return u.faction in ELVES and u.weapon in ["sword","twohanded","sword_shield","glaive","spear","dagger"]

static func pool(a,b,extra=0,lead=true):
	if a.bound:
		return 1
	return maxi(1,dice(a,b,extra,lead)+a.standard)

static func parry(b,a):
	if b.bound:
		return 1
	return maxi(1,b.a*(2 if b.guard else 1)+int(b.rank>=1)+int(b.reroll>0)+b.backed+int(b.high)+b.standard+craft(b,a))

# Chance that an even duel falls to a.
static func even(a,b,fight):
	if book.has(a,"tie")!=book.has(b,"tie"):
		return float(book.has(a,"tie"))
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
		r.left = best_roll(shots(a)+extra)
		if r.left<r.need and a.aimed>0:
			r.left = maxi(r.left,best_roll(shots(a)))
		r.right = r.need
	else:
		r.left = maxi(1,best_roll(pool(a,b,extra))-clumsy(a))
		r.right = maxi(1,best_roll(parry(b,a))-clumsy(b))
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
	elif r.wins or not b.guard and not b.down:
		striker.first_strike = false
	r.hits = 0
	r.short = 99
	var need = r.threshold
	var again = maxi(2 if keen(striker,victim,r.ranged) or r.ranged and a.rank>=3 and not a.moved else 0,book.top("again",striker,victim,r.ranged))
	var blow = maxi(1,book.top("blow",striker,victim,r.ranged))
	var six = maxi(blow,book.top("six",striker,victim,r.ranged))
	if striker.get("trick","")=="feint":
		again = maxi(again,1)
	elif striker.get("trick","")=="fatal":
		blow = maxi(blow,3)
		six = maxi(six,blow)
	var cleft = book.hooks("cleft",striker,victim).size()>0 and not r.ranged
	var chain = book.hooks("chain6",striker,victim).size()>0 and not r.ranged
	var spare = int(striker.edge)
	if not striker.bound and (r.wins or (not r.ranged and not b.guard and not b.down)):
		for i in (shots(striker) if r.ranged else blows(striker,victim,r.charge)):
			var roll = randi_range(1,6)
			var through = pierces(need,roll)
			if not through and (again==2 or again==1 and roll==1):
				roll = randi_range(1,6)
				through = pierces(need,roll)
			elif not through and spare>0:
				spare -= 1
				roll = randi_range(1,6)
				through = pierces(need,roll)
			if through:
				r.hits += maxi(six if roll==6 else blow,randi_range(1,3) if cleft else 0)
				while chain and roll==6: # Guthwine bites again as long as sixes fall
					roll = randi_range(1,6)
					r.hits += int(pierces(need,roll))
			elif need<=6: # no single point of Might opens the heaviest armour
				r.short = mini(r.short,need-roll)
	return r

# Chance that one strike wounds, rerolls included.
static func bite(a,b,shoot,charge):
	var p = share(threshold_for(a,b,shoot,charge))
	var again = 2 if keen(a,b,shoot) else book.top("again",a,b,shoot)
	return 1-(1-p)*(1-p) if again==2 else (p+p/6 if again==1 else p)

static func finish(a,b,r):
	var striker = a if r.wins else b
	var victim = b if r.wins else a
	var damage = 0 if r.get("steed",false) else r.hits # the blow went into the horse
	var prevented = 0
	r.tells = [] # [unit, word] for every rule that shows
	r.throws = [] # [unit, dice, need, word, won] for every die that decided something
	if damage>0 and not r.ranged and book.has(striker,"morgul") and not striker.stabbed:
		striker.stabbed = true
		damage += 2
		r.tells.append([striker,"모르굴 검"])
	if damage>0 and ward(victim):
		victim.ward_used = true
		var stop = randi_range(1,6)
		prevented = int(stop>=5)
		if prevented: # the common ones are shown only when they tell
			r.throws.append([victim,[stop],5,"수호",true])
	var dice_left = int(victim.t)+(maxi(0,int(victim.will)-1) if book.has(victim,"soulfate") else 0)
	var fates = []
	var spared = prevented
	for i in mini(damage-prevented,dice_left):
		if victim.t>0:
			victim.t-=1
		else:
			victim.will-=1
		fates.append(randi_range(1,6))
		if fates[-1]<4 and book.has(victim,"fate"):
			fates[-1] = randi_range(1,6)
		if fates[-1]>=4:
			prevented+=1
	if fates:
		r.throws.append([victim,fates,4,"운명",prevented>spared])
	damage-=prevented
	var hide = book.best("save",victim,striker,r.ranged)
	if hide and damage>0:
		var kept = 0
		var held = []
		for i in damage:
			held.append(randi_range(1,6))
			kept += int(held[-1]>=hide)
		if kept:
			r.throws.append([victim,held,hide,"인내",true])
		if kept:
			damage -= kept
			r.tells.append([victim,"피해 무시"])
	if damage>0 and book.hooks("slay",striker,victim) and not victim.get("stout",0):
		damage = maxi(damage,int(victim.hp))
	if victim.get("stout",0):
		damage = mini(damage,victim.stout)
	# A lord cannot be cut through a whole mood in one round.
	if victim.has("floor") and damage>victim.hp-victim.floor:
		damage = maxi(0,victim.hp-victim.floor)
		if damage<1:
			r.tells.append([victim,"굳건"])
	var ring = randi_range(1,6) if damage>=victim.hp and book.has(victim,"ring") and not victim.saved else 0
	if ring:
		r.throws.append([victim,[ring],2,"절대반지",ring>=2])
	if ring>=2:
		victim.saved = true
		damage = int(victim.hp)-1
		r.tells.append([victim,"절대반지"])
	if damage>=victim.hp and (book.has(victim,"cling") or book.g.run.fellows.ward(victim)):
		var left = book.cling(victim,damage)
		if left<damage:
			damage = left
			r.tells.append([victim,"버팀"])
	r.damage = damage
	var head = "사격 %d / %d+"%[r.left,r.need] if r.ranged else "결투 %d 대 %d"%[r.left,r.right]
	r.verb = "빗나감" if r.missed else ("반격" if not r.wins and not b.guard else "공격")
	r.block = b.guard and not r.wins and not r.ranged
	if r.block:
		r.verb = "방패 막기" if bears(b) else "방어"
	r.rose = b.down and not r.wins and not r.ranged # a prone man who wins gets up instead of striking
	if r.rose:
		r.verb = "기립"
	if r.charge:
		r.verb = "카발리 차지" if ridden(a,b) else "돌진"
	if victim.caught and not r.ranged and (r.wins or not b.guard) and not r.charge and not r.rose:
		r.verb = "포위"
	if prevented:
		r.verb = "운명 방어"
	r.log = "%s%s   ·   %s   ·   부상 %s   ·   피해 %d"%[head,"   ·   권능 %d"%r.spent if r.spent else "",r.verb,label(r.threshold),damage]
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
		var miss = pow(clampf((aim(a,b)-1.0-int(boost))/6,0,1),shots(a)+extra)
		return 1.0-miss*(miss if a.aimed>0 else 1.0)
	var n = 1 if a.bound else maxi(1,int(a.a)+extra+int(a.rank>=1)+int(charge)+int(a.reroll>0)+a.backed+int(a.high)+int(a.flank)+a.standard+craft(a,b)+int(a.rush>0))
	var m = parry(b,a)
	var tie = even(a,b,maxi(skill(a,b),ally_f) if extra else skill(a,b))
	var p = 0.0
	for k in range(1,7):
		var mine = mini(6,maxi(1,k-clumsy(a))+int(boost))
		for j in range(1,7):
			var his = maxi(1,j-clumsy(b))
			p += odds_of(n,k)*odds_of(m,j)*(1.0 if mine>his else (tie if mine==his else 0.0))
	return p
