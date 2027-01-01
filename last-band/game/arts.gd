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
	"smash":["강타",4,1,"foe",1,"공격  ·  명중 시 넘어짐",true],
	"flurry":["연속 베기",3,2,"foe",1,"공격 2회",true],
	"slip":["은밀",1,0,"self",0,"교전 이탈 무료  ·  다음 공격 협공",false],
	"pin":["제압 사격",4,1,"foe",9,"사격  ·  명중 시 행동점 -3",true],
	"charge":["카발리 차지",3,0,"foe",1,"주사위 +1  ·  승리 시 넘어짐 · 타격 2배",true],
	"hurl":["내던지기",3,1,"foe",1,"2칸 던짐  ·  넘어짐",false],
	"blast":["충격파",3,1,"foe",4,"2칸 밀침  ·  넘어짐",false],
	"cheer":["고무",3,1,"self",2,"주변 2칸 아군 다음 행동점 +2",true],
	"leap":["도약",4,1,"foe",3,"3칸 도약 공격  ·  협공 판정",true],
	"barge":["밀어붙이기",3,1,"self",0,"인접한 적 전원 2칸 밀침  ·  넘어짐",false],
	"rend":["찢기",3,1,"foe",1,"공격  ·  방어 대신 힘으로 부상 판정",true],
	# lent by things of renown
	"feint":["페인트",4,1,"foe",1,"상대 결투 주사위 -1  ·  부상 1 재굴림",true],
	"pierce":["꿰뚫기",4,1,"foe",1,"힘 +1~3  ·  패배 시 방어 같은 수 감소",true],
	"stun":["기절시키기",3,1,"foe",1,"결투 승리 후 4+  ·  1턴 마비",true],
	"seven":["일곱 상처",4,3,"foe",1,"공격 3회",true],
	"quake":["대지 강타",4,2,"self",0,"인접한 적 전원 힘 6 타격  ·  넘어짐",true],
	"fatal":["마지막 화살",4,0,"foe",9,"명중 2+  ·  피해 3  ·  전투당 1회",true],
	"horn":["곤도르의 뿔",2,0,"self",4,"주변 4칸 용기 판정  ·  공포 · 행동점 -3  ·  전투당 1회",false],
	"light":["별빛",2,0,"self",3,"주변 3칸 적 공포  ·  거미 · 망령 마비  ·  전투당 1회",false],
	"foresee":["천리안",2,0,"self",0,"다음 라운드 주도권  ·  전투당 1회",false]
}
const ONCE = ["fatal","horn","light","foresee"] # once in a battle
const LENT = ["feint","pierce","stun","seven","quake","fatal","horn","light","foresee"] # never a fighter's own
const VOICE = {"feint":"slip","pierce":"rend","stun":"smash","seven":"flurry","quake":"barge","fatal":"pin","light":"blast","foresee":"brace"}
const SHORT = {"bash":"밀치기","flurry":"연격","pin":"제압","hurl":"던지기","charge":"차지","stun":"기절","seven":"일곱 상처","quake":"강타","fatal":"화살","horn":"뿔피리"} # button names
const ORDER = ["bash","brace","sweep","smash","flurry","slip","pin","charge","hurl","blast","cheer","leap","barge","rend","feint","pierce","stun","seven","quake","fatal","horn","light","foresee"]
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
	u.used = {}
	u.trick = "" # the special strike of the blow being dealt
	u.thrust = 0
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
func used_up(u): return u.skill in ONCE and u.get("used",{}).has(u.skill)
func lend(u,id): # what he carries teaches him one art more
	if u.has("powers") and id not in u.powers:
		u.powers = u.powers+[id]
func calm_down(u):
	u.trick = ""
	u.thrust = 0
func can(u): return not u.bound and not used_up(u) and g.ap>=price(u) and g.spirit[int(u.evil)]>=spirit(u)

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
		if g.land.drops(n):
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
				g.foley.call_once("sweep",-14,.3)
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
	var far = 1 if info(u)[4]==1 else (int(u.reach) if u.skill in ["pin","fatal"] else info(u)[4])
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
		"stun": return v.mm<60 and not v.bound
		"pin","fatal": return u.bow and d>1 and g.sees(c,v)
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
		if u.skill not in ["sweep","barge","quake","horn","light"] or reached(u,u.cell):
			out[u.cell] = u.cell
		return out
	for v in g.units:
		if v.hp>0 and v.evil!=u.evil and not g.deeds.barred(u,v):
			var list = stands(u,v)
			if list:
				list.sort_custom(func(a,b):return g.spent[a]<g.spent[b])
				out[v.cell] = list[0]
	return out

# Whom a stance would touch from there.
func reached(u,c):
	if u.skill in ["horn","light"]:
		return g.units.filter(func(v):return v.hp>0 and v.evil!=u.evil and RULES.distance(v.cell,c)<=info(u)[4])
	return around(u,c)

const SPIDERS = ["shelob","mirkwood_spider","spider_queen","ungoliant"]
func dark(v): return g.valor.test(v,v,"wraith") or SPIDERS.any(func(id):return g.valor.kin(v,id))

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
	u.used = u.get("used",{})
	u.used[id] = true
	calm_down(u)
	g.foley.skill("art_"+VOICE.get(id,id),-5 if id in ["bash","blast","barge","brace","cheer","quake","light","foresee"] else -3)
	if v and v!=u:
		u.facing = 1 if at.x>g.pos(u.cell).x else -1
	over = info(u)[6]
	if id!="charge":
		g.say(u,info(u)[0],g.GOLD)
	# Blows with their own animation run through the ordinary strike.
	if id in ["smash","flurry","pin","leap","charge","rend","feint","pierce","seven","fatal"]:
		u.trick = id
		if id=="pierce":
			u.thrust = randi_range(1,3)
			g.dice.cast(u,[u.thrust*2],1,"힘 +%d"%u.thrust,true)
		u.rip = id=="rend"
		if id=="leap":
			var to = landing(u,v)
			u.slide = {from=g.pos(u.cell),at=g.clock}
			u.cell = to
			u.sly = true
			if "flying" in u.traits:
				g.sound(preload("res://wingbeat.wav"),-10)
			else:
				g.foley.play("soil",-12,.88)
		elif id=="flurry":
			u.again += 1
		elif id=="seven":
			u.again += 2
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
			# Keep the art's own voice clear of a second full-volume hit.
			match id:
				"bash": g.foley.play("wood",-10,.87)
				"blast": g.foley.call_once("sorcery",-11,1.6)
				"hurl":
					g.foley.play("sweep",-11,.72)
					loud = 9.0
			if push(v,u,k,steps(u)) and id!="bash" and not v.fell:
				g.topple(v,true)
		"sweep":
			F.at_unit(F.RUSH,u,1.7)
			g.foley.play("sweep",-11,.82)
			loud = 7.0
			for w in around(u,u.cell):
				brawl(u,w,int(u.a))
		"barge":
			F.at_cell(F.QUAKE,u.cell,1.65,0,Color(1,1,1,.8))
			F.scar(u.cell,"crack")
			g.foley.play("stomp",-9,.82)
			loud = 11.0
			g.tremor = {at=g.clock,from=g.pos(u.cell),cell=u.cell,size=1.8}
			var near_ = around(u,u.cell)
			# The far ones first, so that nobody is stopped by a man who is about to fly himself.
			near_.sort_custom(func(a,b):return throw(a,way(u.cell,a.cell),2)[0].size()>throw(b,way(u.cell,b.cell),2)[0].size())
			for w in near_:
				if w.hp>0 and push(w,u,way(u.cell,w.cell),2) and not w.fell:
					g.topple(w,true)
		"quake":
			F.at_cell(F.QUAKE,u.cell,1.9,0,Color(1,1,1,.85))
			F.scar(u.cell,"crack")
			g.foley.play("stomp",-8,.7)
			loud = 13.0
			g.tremor = {at=g.clock,from=g.pos(u.cell),cell=u.cell,size=2.0}
			for w in around(u,u.cell):
				g.supplies.strike(w,u,6)
				if w.hp>0:
					g.topple(w)
		"stun":
			g.size_up(u,v,u.cell)
			var won = randf()<RULES.chance(u,v,0,0,0,false)
			var die = randi_range(1,6)
			if won:
				g.dice.cast(u,[die],4,"기절",die>=4)
			if won and die>=4:
				v.bound = 1
				v.guard = false
				v.brace = false
				g.glow.at_unit(g.glow.QUAKE,v,.8)
				g.say(v,"기절",g.RED)
				g.foley.play("wood",-7,.7)
			else:
				g.say(v,"막음",g.PALE)
		"horn","light","foresee":
			loud = 0
			u.order_at = g.clock
			match id:
				"foresee":
					u.foresee = g.cycle
					F.at_unit(F.WARD,u,1.2)
				"horn":
					g.foley.horn(u,-4)
					F.at_unit(F.BLESS,u,1.6)
					for w in reached(u,u.cell):
						if not g.valor.steady(w):
							w.shaken = true
							w.stun = true
							g.say(w,"공포",g.RED)
				"light":
					F.at_unit(F.BLESS,u,2.2)
					F.flash(Color("e6f4ff"),.22)
					for w in reached(u,u.cell):
						if dark(w) and w.mm<100:
							w.bound = 1
							g.say(w,"마비",g.PALE)
						if w.calm<=0:
							w.shaken = true
							g.say(w,"공포",g.RED)
		"brace":
			u.brace = true
			g.foley.call_once("shieldwall",-11,2.0)
			u.order_at = g.clock
			loud = 0
			F.at_unit(F.WARD,u)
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
	g.history = g.history.slice(0,10)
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
		if not archer.get("javelin",false) and not archer.toss and not g.STRIKES.breath(archer):g.glow.scar(u.cell,"arrow")
		return
	if n:
		g.hurt(u,archer,n)
		g.shake = 4.0 if g.run.state.get("shake",true) else 0.0
		g.kick = u.push
		g.kick_at = g.clock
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
	g.foley.play("lance",-10)
	var wounds = brawl(spear,u,int(spear.a)+1)
	if wounds:
		g.foley.play("iron" if u.d>=6 else "pierce",-6)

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
		"foresee":
			if g.ap>=price(u)+3 and foes.any(func(v):return RULES.distance(v.cell,u.cell)<=5):
				out = {value=rival+.6,cell=u.cell,stand=u.cell}
			return out
		"horn","light":
			var sum = 0.0
			for v in reached(u,u.cell):
				if not v.shaken and (id=="light" and v.calm<=0 or not v.hero and v.calm<=0):
					sum += 1.5
				if id=="light" and dark(v) and v.mm<100:
					sum += 4.0
			if sum>maxf(rival,3.5):
				out = {value=sum,cell=u.cell,stand=u.cell}
			return out
		"quake":
			for c in g.paths:
				if g.spent[c]+price(u)<=g.ap and c not in g.land.fires:
					var hit = around(u,c)
					var sum = -.35*g.spent[c]
					for v in hit:
						sum += (4.2 if v.mm<60 else 2.0)+2*int(v.hp<=1)
					if hit.size()>1 and sum>out.value:
						out = {value=sum,cell=c,stand=c}
			return out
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
				"seven": worth += e.value*2.2
				"feint": worth += e.value+.9
				"pierce": worth += e.value+(1.5 if v.d>=6 else .5)
				"stun": worth += e.win*(1.8+1.6*rank+.8*int(v.a>1))
				"fatal": worth += e.value+(5.0*rank if v.hero or v.leader or v.mm>=60 else -3.0)
				"pin": worth += e.value+2.2*rank
				"leap": worth += e.value+2.5
				"rend":
					u.rip = true
					worth += g.appraise(v).value+.6
					u.rip = false
				"charge": worth += e.value+2.2
			if g.run.active and g.auto and g.run.job.has("priority") and worth>0 and c not in g.run.warning and c not in g.land.fires and not g.omens.hot(c):
				worth += .25*g.run.aims.order_bonus(u,v)
			if worth>out.value+.8:
				out = {value=worth,cell=v.cell,stand=c}
	return out
