extends RefCounted
# Armies as the tabletop game builds them: heroes lead warbands, one people on the field earns its army rule,
# and a warband falls apart when its captain does.
const RULES = preload("res://rules.gd")
const TIERS = [[150,"전설",5],[100,"용맹",4],[60,"불굴",3],[0,"소영웅",2]]
const FAR = 3 # tiles a captain's voice carries
var g

func ready(u):
	u.captain = -1

func tier(u):
	for t in TIERS:
		if u.points>=t[0]:
			return t
	return TIERS[-1]

func side(evil): return g.units.filter(func(u):return u.hp>0 and u.evil==evil)

func lead(u): # the captain of a follower, or the hero himself
	if u.hero:
		return u
	for v in g.units:
		if v.serial==u.captain and v.hp>0:
			return v
	return null

func band(hero): return g.units.filter(func(u):return u.hp>0 and u.captain==hero.serial and u.evil==hero.evil)

func room(evil):
	var n = 0
	for u in side(evil):
		n += tier(u)[2] if u.hero else -1
	return n

# Everyone without a living captain joins one: his own people first, then the nearest with room.
func form(evil):
	var all = side(evil)
	var lords = all.filter(func(u):return u.hero)
	if not lords:
		return
	var free = {}
	for u in lords:
		free[u.serial] = tier(u)[2]-band(u).size()
	for own in [true,false]:
		for u in all:
			if u.hero or lead(u):
				continue
			var best = null
			for v in lords:
				if free[v.serial]>0 and (not own or v.faction==u.faction):
					if not best or RULES.distance(v.cell,u.cell)<RULES.distance(best.cell,u.cell):
						best = v
			if best:
				u.captain = best.serial
				free[best.serial] -= 1

# Whom a captain's order reaches: his warband within earshot, or anyone near when he leads nobody.
func heed(hero):
	var mine = band(hero).filter(func(u):return RULES.distance(u.cell,hero.cell)<=maxi(6,g.profile.top("voice",hero)+3))
	return mine if mine else g.circle(hero,FAR).filter(func(u):return u!=hero)

# The captain is down. His people test their courage on the spot.
func fall(hero):
	g.run.fellows.fell(hero)
	if not hero.hero and not hero.leader:
		return
	var mine = band(hero)
	if not mine:
		return
	g.say(hero,"전투단 와해",g.RED if not hero.evil else g.GOLD)
	for u in mine:
		u.captain = -1
		if u.leader or g.valor.steady(u):
			continue
		if u.evil:
			flee(u)
		else:
			u.shaken = true
			g.say(u,"동요",g.RED)
	if not g.run.siege.on:
		form(hero.evil)

func flee(u):
	u.hp = 0
	u.fled = true
	u.died = g.clock
	g.valor.undo(u)
	g.say(u,"도주",g.PALE)

# ---- army rules: four or more of one people
func rule(evil):
	var count = {}
	for u in g.units:
		if u.evil==evil and u.hp>0:
			count[u.faction] = count.get(u.faction,0)+1
	var best = ""
	for f in count:
		if count[f]>=4 and (best=="" or count[f]>count[best]):
			best = f
	return best

func words(evil):
	var f = rule(evil)
	if not f:
		return ""
	var t = g.run.company.TIES.get(f,g.run.company.TIE)
	return "%s   %s"%[t[0],t[1]]

func bless(u,f):
	var t = g.run.company.TIES.get(f,g.run.company.TIE)
	if u.faction==f and (t.size()<4 or t[3]=="bow" and u.bow or t[3] in u.traits):
		g.run.company.add(u,t[2])
		u.hp = maxi(u.hp,mini(int(u.w),u.hp+int(t[2].get("w",0))))

# Called once when a battle opens. The expedition blesses its own side while dressing it.
func muster():
	for evil in [false,true]:
		form(evil)
		var f = rule(evil)
		if f and (evil or not g.run.active):
			for u in side(evil):
				bless(u,f)
