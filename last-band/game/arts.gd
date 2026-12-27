extends RefCounted
# Weapon arts: every fighter has one, chosen by what he carries. Paid with action points and, for the strong ones,
# with the side's shared spirit. Pushes use one routine for the preview and for the blow, so what is shown is what happens.
const SHEET = preload("res://arts.png")
const RULES = preload("res://rules.gd")
# id -> [name, action points, spirit, aim, range, text, does the turn end]
const LIST = {
	"bash":["방패 밀치기",3,0,"foe",1,"1칸 밀침",false],
	"brace":["창벽",2,0,"self",0,"접근하는 적 선제 타격  ·  정지",true],
	"sweep":["휩쓸기",4,1,"self",0,"인접한 적 전원 타격",true],
	"smash":["강타",4,1,"foe",1,"공격  ·  명중 시 프론",true],
	"flurry":["연속 베기",3,2,"foe",1,"공격 2회",true],
	"slip":["은밀",1,0,"self",0,"교전 이탈 무료  ·  다음 공격 협공",false],
	"pin":["제압 사격",4,1,"foe",9,"사격  ·  명중 시 행동점 -3",true],
	"charge":["카발리 차지",3,0,"foe",1,"달려들어 공격  ·  결투 주사위 +1  ·  승리 시 프론 · 타격 2배",true],
	"hurl":["내던지기",3,1,"foe",1,"2칸 던짐  ·  프론",false],
	"blast":["충격파",3,1,"foe",4,"2칸 밀침  ·  프론",false],
	"cheer":["고무",3,1,"self",2,"주변 2칸 아군 다음 행동점 +2",true],
	"leap":["도약",4,1,"foe",3,"3칸 도약 공격  ·  협공 판정",true],
	"barge":["밀어붙이기",3,1,"self",0,"인접한 적 전원 2칸 밀침  ·  프론",false],
	"rend":["찢기",3,1,"foe",1,"공격  ·  방어 대신 힘으로 부상 판정  ·  부상 +1",true]
}
const SHORT = {"bash":"밀치기","flurry":"연격","pin":"제압","hurl":"던지기","charge":"차지"} # button names
const ORDER = ["bash","brace","sweep","smash","flurry","slip","pin","charge","hurl","blast","cheer","leap","barge","rend"]
const POWERS = ["hurl","barge","rend"] # what a troll or a giant chooses from
const MOST = 6 # spirit a side can hold
const ACROSS = [1,0,5,4,3,2] # opposite direction in RULES.neighbours
var g
var over = false # does the turn end after the art being shown
var at = Vector2.ZERO # where the blow points

func pick(u):
	var w = u.weapon
	if "banner" in u.traits or w in ["banner","drum"]:
		return "cheer"
	if u.kit in ["wolf","spider","eagle","bat"] or w in ["claws","talons","bite"] or "flying" in u.traits and u.mm<60:
		return "leap"
	if u.mm>=60 and not "mounted" in u.traits:
		return "hurl"
	if w=="staff":
		return "blast"
	if u.shootRange>0:
		return "pin"
	if "mounted" in u.traits:
		return "charge"
	if w in ["sword_shield","shield","various"]:
		return "bash"
	if w in ["spear","spear_shield","pike","lance","glaive","pitchfork"]:
		return "brace"
	if w in ["twohanded","axe"]:
		return "sweep"
	if w in ["mace","club","hammer","mattock","cleaver"]:
		return "smash"
	if w in ["dagger","whip","none","","umbrella","bomb"]:
		return "slip"
	return "flurry"

func ready(u):
	u.skill = pick(u)
	u.spent_power = ""
	u.powers = POWERS if u.skill=="hurl" else [u.skill]
	u.brace = false
	u.sly = false
	u.stun = false
	u.high = 0
	u.flank = 0
	u.wall = 0
	u.lit = 0
	u.waited = false
	u.fell = false
	u.perks = []

func info(u): return LIST[u.skill]
func price(u): return maxi(1,info(u)[1]-int("craft" in u.perks))
func spirit(u): return info(u)[2]
func can(u): return not u.bound and g.ap>=price(u) and g.spirit[int(u.evil)]>=spirit(u)

func stir(evil,n=1):
	g.spirit[int(evil)] = clampi(g.spirit[int(evil)]+n,0,MOST)

# ---- pushes
func way(from,to):
	var round = RULES.neighbours(from)
	if to in round:
		return round.find(to)
	var line = g.pos(from).direction_to(g.pos(to))
	var best = 0
	for k in 6:
		if g.pos(from).direction_to(g.pos(round[k])).dot(line)>g.pos(from).direction_to(g.pos(round[best])).dot(line):
			best = k
	return best

func firm(v): return v.hold>0 or v.id==g.GIANT.WATCHER

# Where a pushed fighter goes: [tiles crossed, how it ends, who is struck]
func throw(v,k,steps,leaving=null):
	var road = []
	var c = v.cell
	for i in steps:
		var n = RULES.neighbours(c)[k]
		if n.x<0 or n.y<0 or n.x>=g.BOARD.x or n.y>=g.BOARD.y:
			return [road,"edge",null]
		if n in g.land.pits:
			return [road,"" if "flying" in v.traits else "fall",null,n]
		var who = g.occupant(n)
		if who==leaving:
			who = null
		var wall = g.run.siege.on and (g.run.siege.solid(n) or g.run.siege.walls.get(n,"") in ["wall","gate"] and not g.run.siege.high(c))
		if n in g.land.blocks or who or wall:
			return [road,"hit",who,n]
		road.append(n)
		if g.run.siege.high(c) and not g.run.siege.high(n) and not "flying" in v.traits:
			return [road,"drop",null]
		c = n
		if n in g.land.fires and not "flying" in v.traits:
			return [road,"fire",null]
	return [road,"",null]

func dies(v): return not v.hero and v.mm<60 and not v.get("stout",0)

const WORDS = {"fall":"추락","hit":"충돌","fire":"화상","drop":"추락","edge":"","":""}

func push(v,by,k,steps):
	if firm(v):
		g.say(v,"밀림 면역",g.PALE)
		return false
	if g.profile.stands(v):
		return false
	var t = throw(v,k,steps)
	var start = g.pos(v.cell)
	if t[0]:
		v.cell = t[0].back()
	v.slide = {from=start,at=g.clock}
	v.push = start.direction_to(g.pos(RULES.neighbours(v.cell)[k]))
	v.brace = false
	match t[1]:
		"fall":
			g.say(v,"추락",g.RED)
			stir(by.evil)
			if dies(v):
				v.cell = t[3]
				v.fell = true
				g.hurt(v,by,v.hp)
				g.sound(preload("res://death_02.wav"),-3)
			else:
				g.hurt(v,by,mini(2,v.hp))
		"hit":
			stir(by.evil)
			g.glow.at_unit(g.glow.QUAKE,v,.9)
			g.supplies.strike(v,by,5)
			if t[2] and t[2].hp>0:
				g.supplies.strike(t[2],by,5)
		"drop":
			g.say(v,"추락",g.RED)
			stir(by.evil)
			g.glow.at_unit(g.glow.QUAKE,v,.9)
			g.hurt(v,by,1)
		"fire": scorch(v,by)
	return true

func scorch(v,by=null):
	if v.hp<=0 or "flying" in v.traits:
		return
	g.say(v,"화상",g.RED)
	g.glow.at_unit(g.glow.FLARE,v,.8)
	g.supplies.strike(v,by if by else v,4)

# ---- choosing a target; a fighter may walk up first
func stands(u,v):
	var far = 1 if info(u)[4]==1 else (int(u.reach) if u.skill=="pin" else info(u)[4])
	var out = []
	for c in g.paths:
		if g.spent[c]+price(u)<=g.ap and fits(u,v,c,far):
			out.append(c)
	return out

func fits(u,v,c,far):
	var d = RULES.distance(c,v.cell)
	if d>far:
		return false
	match u.skill:
		"bash": return v.mm<60 or u.mm>=60
		"hurl": return v.mm<50
		"blast": return v.mm<60 and (d<2 or g.sees(c,v))
		"pin": return d>1 and g.sees(c,v)
		"leap": return d>1 and landing(u,v)!=g.ZERO
		"charge": return v.mm<=32 and (u.charge if c==u.cell else g.gallop(u,g.paths[c]))
	return true

func landing(u,v):
	var best = g.ZERO
	for n in RULES.neighbours(v.cell):
		if n in g.cells and n not in g.land.blocks and n not in g.land.fires and (not g.occupant(n) or n==u.cell):
			if best==g.ZERO or RULES.distance(n,u.cell)<RULES.distance(best,u.cell):
				best = n
	return best

# Tiles to tap: own tile for a stance, otherwise enemies within a walk.
func cells(u):
	var out = {}
	if not can(u):
		return out
	if info(u)[3]=="self":
		if u.skill not in ["sweep","barge"] or around(u,u.cell):
			out[u.cell] = u.cell
		return out
	for v in g.units:
		if v.hp>0 and v.evil!=u.evil and not g.deeds.barred(u,v):
			var list = stands(u,v)
			if list:
				list.sort_custom(func(a,b):return g.spent[a]<g.spent[b])
				out[v.cell] = list[0]
	return out

func around(u,c):
	return g.units.filter(func(v):return v.hp>0 and v.evil!=u.evil and RULES.distance(v.cell,c)==1)

func steps(u): return 2 if u.skill in ["hurl","blast"] else 1

# What the push will do, for the forecast and the arrow on the board.
func outlook(u,c,stand):
	var v = g.occupant(c)
	if not v or u.skill not in ["bash","hurl","blast"]:
		return []
	if firm(v):
		return [[],"firm",null]
	return throw(v,way(stand,v.cell),steps(u),u if stand!=u.cell else null)

# ---- one contest without a counterblow
func brawl(a,b,blows):
	g.size_up(a,b,a.cell)
	if randf()>=RULES.chance(a,b,0,0,0,false):
		g.say(b,"막음",g.PALE)
		return 0
	var n = 0
	for i in blows*(1+int(b.down)):
		n += int(randf()<RULES.bite(a,b,false,false))
	for i in mini(n,int(b.t)):
		b.t -= 1
		n -= int(randi_range(1,6)>=4)
	if b.get("stout",0):
		n = mini(n,b.stout)
	if n:
		g.hurt(b,a,n)
	else:
		g.say(b,"막음",g.PALE)
	return n

func use(u,c):
	var v = g.occupant(c)
	var id = u.skill
	g.memo = []
	g.ap -= price(u)
	stir(u.evil,-spirit(u))
	at = g.pos(c)
	u.spent_power = id
	g.foley.skill("art_"+id,-5 if id in ["bash","blast","barge","brace","cheer"] else -3)
	if v and v!=u:
		u.facing = 1 if at.x>g.pos(u.cell).x else -1
	over = info(u)[6]
	if id!="charge":
		g.say(u,info(u)[0],g.GOLD)
	# Blows with their own animation run through the ordinary strike.
	if id in ["smash","flurry","pin","leap","charge","rend"]:
		u.rip = id=="rend"
		if id=="leap":
			var to = landing(u,v)
			u.slide = {from=g.pos(u.cell),at=g.clock}
			u.cell = to
			u.sly = true
			g.sound(preload("res://wingbeat.wav") if "flying" in u.traits else preload("res://push.wav"),-3)
		elif id=="flurry":
			u.again += 1
		g.stamp = id
		g.target = v
		g.ap += 3
		g.strike()
		return
	g.phase = "art"
	g.elapsed = 0
	g.route = []
	var F = g.glow
	var loud = 5.0
	match id:
		"bash","hurl","blast":
			var k = way(u.cell,v.cell)
			F.at_unit(F.RUSH if id!="blast" else F.WARD,v,1.1)
			g.sound(preload("res://push.wav"),-3)
			if id!="blast":
				g.sound(preload("res://sword_shield.wav") if id=="bash" else preload("res://monster_hit.wav"),-3)
			if id=="blast":
				g.foley.call_once("sorcery",-5,1.6)
			if id=="hurl":
				loud = 9.0
			if push(v,u,k,steps(u)) and id!="bash" and not v.fell:
				g.topple(v,true)
		"sweep":
			F.at_unit(F.RUSH,u,1.7)
			g.sound(preload("res://axe_hit.wav"))
			loud = 7.0
			for w in around(u,u.cell):
				brawl(u,w,int(u.a))
		"barge":
			F.at_unit(F.QUAKE,u,1.9)
			F.scar(u.cell,"crack")
			g.sound(preload("res://monster_hit.wav"))
			g.foley.play("crush",1,.86)
			loud = 11.0
			g.tremor = {at=g.clock,from=g.pos(u.cell),cell=u.cell,size=1.8}
			var near_ = around(u,u.cell)
			# The far ones first, so that nobody is stopped by a man who is about to fly himself.
			near_.sort_custom(func(a,b):return throw(a,way(u.cell,a.cell),2)[0].size()>throw(b,way(u.cell,b.cell),2)[0].size())
			for w in near_:
				if w.hp>0 and push(w,u,way(u.cell,w.cell),2) and not w.fell:
					g.topple(w,true)
		"brace":
			u.brace = true
			g.foley.call_once("shieldwall",-6,2.0)
			u.order_at = g.clock
			loud = 0
			F.at_unit(F.WARD,u)
			g.sound(preload("res://spear_thrust.wav"),-4)
		"slip":
			u.sly = true
			loud = 0
			F.at_unit(F.SMOKE,u)
		"cheer":
			u.cheered = g.cycle
			u.order_at = g.clock
			loud = 0
			g.foley.horn(u,-7)
			for w in g.circle(u,2):
				if w!=u:
					w.rally += 2
					w.shaken = false
					F.at_unit(F.BLESS,w)
					g.say(w,"행동점 +2",g.GREEN)
	g.history.push_front("%s   %s%s"%[u.name,info(u)[0],"  >  "+v.name if v and v!=u else ""])
	g.history = g.history.slice(0,9)
	if loud and g.run.state.get("shake",true):
		g.shake = loud
		g.kick = g.pos(u.cell).direction_to(at)
	g.clear_picks()

# ---- the watch: an archer keeps his arrow for whoever comes into range
const WATCH = 3 # action points
var sentry = null
var released = false
var arrow = [] # [archer, mark, wounds] while the shaft is in the air

func can_watch(u): return u.bow and not u.bound and g.ap>=WATCH

func take_aim(u):
	if not can_watch(u) or not g.units.any(func(v):return v.hp>0 and v.evil!=u.evil and not v.bow):
		return false
	u.watch = true
	return true

func loose(archer,u):
	archer.watch = false
	at = g.pos(u.cell)
	over = false
	archer.facing = 1 if at.x>g.pos(archer.cell).x else -1
	g.phase = "art"
	g.elapsed = 0
	g.target = null
	sentry = archer
	released = false
	archer.shot_to = at
	g.say(archer,"경계 사격",g.GOLD)
	g.foley.wind_up(archer)
	g.size_up(archer,u,archer.cell)
	var n = 0
	archer.shot_miss = randf()>=RULES.chance(archer,u,0,0,0,true)
	if not archer.shot_miss:
		n = int(randf()<RULES.bite(archer,u,true,false))
		if n and u.t>0:
			u.t -= 1
			n -= int(randi_range(1,6)>=4)
	arrow = [archer,u,n]

# The arrow lands while the scene is still running.
func settle(elapsed):
	if not arrow:return
	if not released and elapsed>=g.release_time(arrow[0]):
		released = true
		g.foley.release(arrow[0])
	if elapsed<g.CONTACT:
		return
	var archer = arrow[0]
	var u = arrow[1]
	var n = arrow[2]
	arrow = []
	g.foley.blow(archer,u,{missed=archer.shot_miss,ranged=true,damage=n},false,false)
	if archer.shot_miss:
		g.say(u,"빗나감",g.PALE)
		if not archer.toss and not g.STRIKES.breath(archer):g.glow.scar(u.cell,"arrow")
		return
	if n:
		g.hurt(u,archer,n)
		g.shake = 4.0 if g.run.state.get("shake",true) else 0.0
		g.kick = u.push
		g.kick_at = g.clock
		if u.hp<=0:
			g.foley.later(.25,"land",-8)
	else:
		g.say(u,"막음",g.PALE)

# A braced spearman strikes whoever steps in front of him.
func meet(spear,u):
	if spear.watch:
		loose(spear,u)
		return
	spear.brace = false
	at = g.pos(spear.cell)
	over = false
	spear.facing = 1 if g.pos(u.cell).x>at.x else -1
	g.phase = "art"
	g.elapsed = 0
	g.target = null
	spear.lunge_at = g.clock
	g.say(spear,"창벽",g.GOLD)
	g.glow.at_unit(g.glow.RUSH,u,.9)
	g.sound(preload("res://spear_thrust.wav"))
	brawl(spear,u,int(spear.a)+1)

# First step of a route that a braced spear or a watching archer covers.
func ambush(u,steps_taken):
	var last = u.cell
	for i in steps_taken.size():
		for v in g.units:
			if v.hp>0 and v.brace and v.evil!=u.evil and RULES.distance(v.cell,steps_taken[i])==1 and RULES.distance(v.cell,last)>1:
				return [i,v]
			if v.hp>0 and v.watch and v.evil!=u.evil and RULES.distance(v.cell,steps_taken[i]) in range(2,int(v.reach)+1) and g.land.sight(v.cell,steps_taken[i]) and not g.profile.veiled(u,v.cell):
				return [i,v]
		last = steps_taken[i]
	return []

# ---- the computer's use of arts: worth in the same unit as battle.appraise()
func best(u,rival):
	if u.powers.size()<2:
		return weigh(u,rival)
	var top = {value=rival,cell=g.ZERO}
	var chosen = u.skill
	for id in u.powers:
		u.skill = id
		var e = weigh(u,rival)
		e.value -= 9*int(u.spent_power==id) # a beast does not do the same thing twice running
		if e.cell!=g.ZERO and e.value>top.value:
			top = e
			chosen = id
	u.skill = chosen
	return top

func weigh(u,rival):
	var out = {value=rival,cell=g.ZERO}
	if not can(u):
		return out
	var id = u.skill
	var foes = g.units.filter(func(v):return v.hp>0 and v.evil!=u.evil and not g.deeds.barred(u,v))
	match id:
		"brace":
			# Opposing spear lines must periodically close instead of bracing forever.
			if g.cycle % 3 == 0:
				return out
			# Nobody lowers a spear behind a wall while the enemy stands outside.
			if not u.evil and g.run.siege.on and u.cell.x<g.run.siege.LINE and foes.all(func(v):return v.cell.x>g.run.siege.LINE):
				return out
			if rival<=0 and foes.any(func(v):return not v.bow and RULES.distance(v.cell,u.cell) in range(2,7)):
				out = {value=1.0,cell=u.cell,stand=u.cell}
			return out
		"cheer":
			var n = g.circle(u,2).size()-1
			# Our own captains go with their men: no cheering twice running, nor with the enemy out of reach.
			if not u.evil and (g.cycle-int(u.get("cheered",-9))<2 or not foes.any(func(v):return RULES.distance(v.cell,u.cell)<=6)):
				return out
			if n*1.7>maxf(rival,1.5):
				out = {value=n*1.7,cell=u.cell,stand=u.cell}
			return out
		"slip": return out
		"barge":
			for c in g.paths:
				if g.spent[c]+price(u)<=g.ap and c not in g.land.fires:
					var sum = -.35*g.spent[c]
					var near_ = around(u,c)
					for v in near_:
						if firm(v):
							continue
						var t = throw(v,way(c,v.cell),2,u if c!=u.cell else null)
						sum += 3.6*(1.6 if v.hero else 1.0)+({"fall":11.0 if dies(v) else 7.0,"drop":4.0,"hit":2.6,"fire":3.0}.get(t[1],0.0))
					if near_.size()>1 and sum>out.value+.8:
						out = {value=sum,cell=c,stand=c}
			return out
		"sweep":
			for c in g.paths:
				if g.spent[c]+price(u)<=g.ap and c not in g.land.fires:
					var near = around(u,c)
					if near.size()>1:
						var sum = 0.0
						for v in near:
							var e = g.appraise(v)
							sum += e.win*e.bite*u.a*4.0+e.win*2*int(v.hp<=1)
						if sum>out.value:
							out = {value=sum,cell=c,stand=c}
			return out
	for v in foes:
		var list = stands(u,v)
		if not list:
			continue
		var rank = 1.6 if v.hero or v.leader else 1.0
		var rode = u.charge
		u.charge = rode or id=="charge"
		var e = g.appraise(v)
		u.charge = rode
		for c in list:
			var worth = -.35*g.spent[c]-6*int(c in g.land.fires)
			match id:
				"bash","hurl","blast":
					var t = throw(v,way(c,v.cell),steps(u),u if c!=u.cell else null)
					worth += .4
					if firm(v):
						worth -= 9
					elif t[1]=="fall":
						worth += (13 if dies(v) else 8)*rank
					elif t[1]=="drop":
						worth += (9 if v.hp<2 else 4.5)*rank
					elif t[1]=="hit":
						worth += 3.4*rank+(0 if not t[2] else (3.0 if t[2].evil!=u.evil else -4.0))
					elif t[1]=="fire":
						worth += 3.5*rank
				"smash": worth += e.value+2.4*rank
				"flurry": worth += e.value*1.7
				"pin": worth += e.value+2.2*rank
				"leap": worth += e.value+2.5
				"rend":
					u.rip = true
					worth += g.appraise(v).value+.6
					u.rip = false
				"charge": worth += e.value+2.2
			if worth>out.value+.8:
				out = {value=worth,cell=v.cell,stand=c}
	return out
