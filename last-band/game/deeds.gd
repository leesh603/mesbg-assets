extends RefCounted
# Heroic actions. Every hero knows the universal ones; the rest stand on his profile (profile.gd).
# Each costs a point of Might and can be declared once per turn. The hero's own act (valor.gd) stands beside them.
const LIST = {
	"move":["영웅적 이동","다음 라운드 전투단과 선행동"],
	"charge":["영웅적 돌격","행동점 +1  ·  결투 주사위 +1  ·  전투단 연속 돌격"],
	"combat":["영웅적 전투","처치 시 이동 · 재공격  ·  협공 아군 연속 행동"],
	"shoot":["영웅적 사격","사격 2회  ·  전투단 궁수 연속 행동"],
	"march":["영웅적 행군","행동점 +1  ·  전투단 다음 행동점 +2"],
	"strike":["영웅적 일격","결투 수치 +D3  ·  최대 10"],
	"defence":["영웅적 방어","다음 차례까지 피격 부상 6+"],
	"strength":["영웅적 힘","힘 2배  ·  최대 10"],
	"challenge":["영웅적 도전","적 영웅 3칸  ·  공격 · 부상 +1  ·  거절 시 봉쇄"],
	"resolve":["영웅적 결의","전투단 마법 저항 +1  ·  용기 판정 자동 통과"],
	"accuracy":["영웅적 조준","전투단 엄폐 무시  ·  명중 재굴림"],
	"channel":["영웅적 집중","다음 마법 시전 6 고정"]
}
const ALL = ["move","charge","combat"]
var g

func ready(u):
	u.done = {}
	u.foe = -1 # sworn single combat
	u.dared = -1 # whom he challenged
	u.until = 0
	u.bulwark = 0
	u.van = 0 # called a heroic move
	u.shielded = 0 # extra die against magic
	u.menu = ALL+(["shoot"] if u.shootRange>0 else [])+g.profile.acts(u) if u.hero else []

# The nearest enemy hero of his own standing or above.
func rival(u):
	var best = null
	for v in g.units:
		if v.hp>0 and v.evil!=u.evil and v.hero and v.foe<0 and v.cowed<0 and g.RULES.distance(v.cell,u.cell)<=3 and g.legion.tier(v)[0]>=g.legion.tier(u)[0]:
			if v==g.target:
				return v
			if not best or g.RULES.distance(v.cell,u.cell)<g.RULES.distance(best.cell,u.cell):
				best = v
	return best

func cost(u): return g.profile.tax(u)

func silenced(u): return u.cowed>=0 and alive(u.cowed)

func can(u,id):
	if u.m<cost(u) or u.done.has(id) or id not in u.menu or silenced(u):
		return false
	match id:
		"challenge": return u.foe<0 and rival(u)!=null
		"shoot": return u.bow and not g.valor.engaged(u)
		"combat": return u.chain==0
		"accuracy": return u.bow or g.legion.heed(u).any(func(v):return v.bow)
		"channel": return u.spells and u.casts==0
	return true

func why(u,id):
	return "도전 거절" if silenced(u) else ("사용 완료" if u.done.has(id) else ("권능 부족" if u.m<cost(u) else ("발동 중" if id=="combat" and u.chain>0 else "대상 없음")))

# Companions who have yet to act this round follow at once.
func hasten(list):
	var next = 1
	for v in list:
		var i = g.units.find(v)
		if v.hp>0 and i>g.index:
			g.units.remove_at(i)
			g.units.insert(g.index+next,v)
			next += 1
	return next-1

func perform(u,id,free=false):
	if not free:
		var whip = g.profile.best("whip",u) if u.hooks else 0
		if whip and randi_range(1,6)>=whip:
			g.say(u,"권능 무료",g.GOLD)
		else:
			g.profile.pay(u,cost(u))
	u.done[id] = true
	if "feats" in g: g.feats.add(u,"deed")
	g.memo = []
	var V = g.valor
	match id:
		"move":
			u.van = 1
			g.say(u,"선행동",g.GREEN)
		"charge":
			u.rush = 1
			if u==g.current:
				g.ap += 1
			var line = g.legion.heed(u).filter(func(v):return not v.bow or v.toss)
			line.sort_custom(func(a,b):return g.RULES.distance(a.cell,u.cell)<g.RULES.distance(b.cell,u.cell))
			for v in line:
				v.rush = 1
				g.glow.at_unit(g.glow.RUSH,v)
				g.say(v,"돌격",g.GREEN)
			hasten(line)
			g.sound(preload("res://cavalry_charge.wav") if "mounted" in u.traits else preload("res://war_horn.wav"),-8)
		"combat": V.lend(u,u,"chain",1)
		"strike":
			var n = mini(randi_range(1,3),maxi(0,10-int(u.f)))
			V.lend(u,u,"f",n)
			g.say(u,"결투 +%d"%n,g.GREEN)
		"defence":
			V.lend(u,u,"bulwark",1)
			g.glow.at_unit(g.glow.WARD,u)
		"strength":
			var n = mini(int(u.s),10-int(u.s))
			V.lend(u,u,"s",n)
			g.say(u,"힘 +%d"%n,g.GREEN)
		"march":
			if u==g.current:
				g.ap += 1
			for v in g.legion.heed(u):
				v.rally += 2
				g.glow.at_unit(g.glow.BLESS,v)
				g.say(v,"행동점 +2",g.GREEN)
		"shoot":
			u.again += 1
			hasten(g.legion.heed(u).filter(func(v):return v.bow and not v.toss))
		"accuracy":
			for v in [u]+g.legion.heed(u):
				if v.bow:
					V.lend(u,v,"sure",1)
					V.lend(u,v,"aimed",1)
					g.say(v,"조준",g.GREEN)
		"resolve":
			for v in [u]+g.legion.heed(u):
				V.lend(u,v,"shielded",1)
				V.lend(u,v,"calm",1)
				g.glow.at_unit(g.glow.WARD,v)
		"channel":
			u.focus = 1
			g.say(u,"집중",g.BLUE)
		"challenge": dare(u,rival(u))
	g.glow.burn(u,.9)
	g.show_cutin(u,LIST[id][0],"deed_"+id)
	answer_back(u,id)
	if u==g.current and g.phase=="ready":
		g.rebuild()

# Masters of battle echo what an enemy hero declares near them.
func answer_back(u,id):
	for v in g.units:
		if v.hp>0 and v.evil!=u.evil and v.hooks.has("master") and g.RULES.distance(u.cell,v.cell)<=5 and id in ["strike","defence","strength","march","resolve","accuracy","move"]:
			if randi_range(1,6)>=int(v.hooks.master[0][1]) and not v.done.has("echo"):
				v.done["echo"] = true
				g.say(v,"전투의 대가",g.GOLD)
				var had = v.hooks
				v.hooks = {}
				perform(v,id,true)
				v.hooks = had

# ---- the challenge
func dare(u,v):
	if not v.evil and not g.hands_off(v) and g.run.state.get("might",true) and g.run.lessons.open("hero"):
		g.ask = {u=v,by=u,dare=true}
		g.phase = "dare"
		g.elapsed = 0
		return
	reply(u,v,v.f>=u.f-1 or v.hp>=u.hp and randf()<.4)

func reply(u,v,yes):
	if yes:
		u.foe = v.serial
		v.foe = u.serial
		u.dared = v.serial
		u.until = g.cycle+2
		v.until = g.cycle+2
		g.say(v,"수락",g.GOLD)
		g.glow.at_unit(g.glow.MIGHT,v)
	else:
		v.cowed = u.serial
		g.say(v,"도전 거절",g.RED)
		g.glow.at_unit(g.glow.DREAD,v)

func alive(serial):
	return g.units.any(func(v):return v.serial==serial and v.hp>0)

# Single combat: nobody else may strike either of the two.
func barred(a,b):
	if a.foe>=0 and a.foe!=b.serial and alive(a.foe):
		return true
	return b.foe>=0 and b.foe!=a.serial and alive(b.foe)

func ended(winner,loser):
	if winner.dared==loser.serial and winner.m<winner.m0:
		winner.m += 1
		g.say(winner,"권능 +1",g.GOLD)
	if loser.foe==winner.serial:
		winner.foe = -1
		winner.dared = -1

# With enemies about to come within reach, a lord may call his guard forward.
func plan(u):
	if u.hero and u.evil and u.m>=2 and can(u,"move") and g.circle(u,3).size()>=3 and g.valor.foes(u,5) and randf()<.15*bold(u):
		perform(u,"move")

# ---- what the player wants of his heroes when the battle runs by itself: 1 preferred, 0 as they see fit, -1 never
func taste(u,id): return 0 if u.evil else int(g.run.state.get("heroic",{}).get(id,0))

func willing(u,id): return taste(u,id)>=0 and can(u,id)

# Might kept back for the dice.
func spare(u): return 1 if u.evil else [2,1,0][clampi(int(g.run.state.get("thrift",1)),0,2)]

const FIRST = ["resolve","move","march","charge","accuracy","shoot","challenge","strike","strength","combat","defence"]

# A preferred action is called as soon as it does any good.
func favour(u,target,walks):
	if not u.hero or u.evil or u.m<spare(u)+cost(u) and u.gift<1:
		return false
	for id in FIRST:
		if taste(u,id)>0 and can(u,id) and apt(u,id,target,walks):
			perform(u,id)
			return true
	return false

func apt(u,id,target,walks):
	match id:
		"resolve": return g.units.any(func(v):return v.hp>0 and v.evil!=u.evil and v.spells and v.will>0 and g.RULES.distance(v.cell,u.cell)<=8)
		"move": return not u.van and g.circle(u,3).size()>=2 and not g.valor.foes(u,6).is_empty()
		"march": return not target and not g.legion.heed(u).is_empty() and g.valor.foes(u,4).is_empty()
	if not target:
		return false
	var shoot = u.bow and g.RULES.distance(u.cell,target.cell)>1 and not walks
	match id:
		"charge": return walks and not u.bow
		"accuracy","shoot": return shoot and u.again==0
	if shoot:
		return false
	match id:
		"challenge": return not walks and target==rival(u) and u.f>=target.f-1
		"strike": return g.RULES.skill(u,target)<g.RULES.skill(target,u)+2
		"strength": return g.RULES.threshold_for(u,target,false,false)>=4
		"combat": return target.hp<=2
		"defence": return u.hp<=ceili(u.w/2.0) or g.arts.around(u,u.cell).size()>1
	return false

# Enemy heroes grow bolder with the level. In automatic play ours stay as they are.
func bold(u): return g.run.EDGE[g.run.state.difficulty].bold if u.evil and g.run.active else 1.0

# The computer keeps a point for the dice and spends the rest where it tells.
func think(u,target,walks):
	if not u.hero or u.m<spare(u)+cost(u) and u.gift<1 or not target:
		return false
	var shoot = u.bow and g.RULES.distance(u.cell,target.cell)>1 and not walks
	if walks:
		if willing(u,"charge") and g.legion.heed(u).filter(func(v):return g.units.find(v)>g.index and not v.bow).size()>=2 and randf()<.4*bold(u):
			perform(u,"charge")
			return true
		return false
	if shoot:
		for id in ["shoot","accuracy"]:
			if willing(u,id) and u.again==0 and randf()<.35*bold(u):
				perform(u,id)
				return true
		return false
	if willing(u,"challenge") and target.hero and target==rival(u) and u.f>=target.f and randf()<.35*bold(u):
		perform(u,"challenge")
		return true
	if willing(u,"strike") and g.RULES.skill(target,u)>=g.RULES.skill(u,target) and target.f>=4 and randf()<.6*bold(u):
		perform(u,"strike")
		return true
	if willing(u,"strength") and g.RULES.threshold_for(u,target,false,false)>=5 and randf()<.45*bold(u):
		perform(u,"strength")
		return true
	if willing(u,"combat") and target.hp<=1 and randf()<.45*bold(u):
		perform(u,"combat")
		return true
	if willing(u,"defence") and u.hp<=1 and g.arts.around(u,u.cell).size()>1 and randf()<.6*bold(u):
		perform(u,"defence")
		return true
	return false
