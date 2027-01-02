extends RefCounted
# What ties a chapter together.
# The lord at its end has a scheme that weighs on every battle until one of his picked hosts is beaten.
# Every battle won leaves a gain for the last one. The band chooses its road when a chapter begins.

# mission -> [name, what it does (%d = size), size]. A picked host counts twice.
const GAINS = {
	"scouting":["선제","첫 라운드 행동점 +%d",2], "purge":["증원 차단","적 전열 -%d명",2], "hold":["거점","아군 전원 결투 +%d",1],
	"rescue":["동맹","병사 %d명 합세",3], "escort":["보급","전원 치료  ·  소모품 %d",2], "breakthrough":["틈새","적 대장 상처 -%d",2],
	"survive":["불굴","영웅 운명 +%d",1], "commander":["지휘 붕괴","적 영웅 -%d  ·  적장 약화",1], "annihilation":["공포","적 병사 결투 -%d",1],
	"defense":["철벽","아군 전원 방어 +%d",1]
}
const SHORT = {"annihilation":"전멸","hold":"거점","purge":"소굴","survive":"생존","commander":"적장","breakthrough":"돌파","rescue":"구출","escort":"호송","scouting":"정찰","defense":"요새"}
const SCHEMES = {
	"levy":["총동원령","적 병사 +2"], "iron":["강철 대장간","적 영웅 방어 +1"], "hatred":["증오의 맹세","적 영웅 권능 +1  ·  의지 +1"],
	"terror":["공포의 그림자","아군 용기 -1"], "haste":["강행군","적 첫 라운드 행동점 +1"], "dark":["어둠의 장막","아군 사거리 -1"],
	"plunder":["초토화","승리 금화 -25%"]
}
# Whose scheme it is, chapter by chapter. The first chapter has none.
const PLOTS = ["","iron","terror","hatred","levy","haste","plunder","dark","plunder","haste","dark","iron","terror","hatred"]
# id -> [name, what it gives, stops of the two rest columns, lanes held by picked hosts, skies]
const ROUTES = {
	"road":["왕의 대로","승리 금화 +20%",["rest","trade","event"],1,["clear","clear","rain","gale"]],
	"pass":["고갯길","승리마다 출전 병력 XP +3",["rest","event","rest"],2,["snow","gale","fog","clear"]],
	"wood":["숲길","승리마다 부상 1명 회복",["event","rest","event"],1,["fog","rain","dark","clear"]],
	"river":["강변길","승리마다 소모품 +1",["trade","event","trade"],1,["rain","mud","fog","clear"]],
	"ruin":["폐허길","유물 전리품 2배",["event","trade","rest"],2,["dark","fog","gale","clear"]]
}
const LENGTHS = [[20,"반지전쟁","4막"],[40,"사우론","8막"],[70,"모르고스","14막"]]
var r

# How often a band may be beaten back to the start of a chapter before the expedition is over. Two more for every four chapters.
const TRIES = {"easy":6,"normal":4,"hard":3,"despair":2}
func tries(): return TRIES[r.state.difficulty]+2*(int(r.state.cleared)/20)-int(r.state.get("beaten",0))+r.oaths.tries()

func road(): return r.state.get("road",{})
func last(): return int(r.state.get("goal",r.full_length()))

# ---- the lord's scheme
func plot(): return road().get("scheme","") if not road().get("foiled",false) else ""
func active(id): return r.active and plot()==id

# ---- the road of a chapter
func choose_from(): return road().get("choices",[])
func waiting(): return not choose_from().is_empty() and not road().get("route","")
func route(): return road().get("route","")

func take(id):
	if waiting() and id in choose_from():
		r.journey.generate(id)
		r.refresh()
		var troop = guides()
		if troop:
			r.annals.add(ROUTES[id][0]+"의 길잡이",troop.label+"  ·  첫 승리까지 동행","road",[troop.id])

# During a chapter retreat, the chosen road determines who guides the
# battered company back to its first victory. No free persistent recruits.
const GUIDES = {
	"road":["rohan_rider","goat_rider","numenorean_knight","elven_lancer"],
	"pass":["mt_spearshield","ironhills_spearshield","numenorean_spearman","gondolin_guard"],
	"wood":["galadhrim_bow","mirkwood_ranger","elf_bow","nargothrond_ranger"],
	"river":["ithilien_ranger","dale_guard","numenorean_archer","falathrim_archer"],
	"ruin":["ranger_north","ironhills_crossbow","numenorean_warrior","doriath_warrior"]
}

func guides(way=""):
	var s = r.state
	if not way:way = route()
	if way not in GUIDES or not s.get("grit",0) or int(road().col)!=0 or s.get("spent",false):return {}
	var act = r.journey.chapter()
	var era = 0 if act<4 else 1 if act<7 else 2 if act==7 else 3
	var id = GUIDES[way][era]
	var unit = r.g.roster[id]
	var purse = 36+act*3+12*mini(int(s.grit),3)
	var count = clampi(roundi(purse*{"easy":1.2,"normal":1.0,"hard":.72,"despair":.5}[s.difficulty]/unit.points),1,6)
	return {id=id,n=count,label="%s %d명"%[unit.name,count]}

func escort():
	var troop = guides()
	if not troop or not r.active:return
	var arrivals = r.beacons.guests(troop.id,troop.n)
	for u in arrivals:u.guide = true

# ---- gains
func gains():
	var out = {}
	for e in road().get("gains",[]):
		out[e[0]] = int(out.get(e[0],0))+int(e[1])
	return out

func text(mission,n): return GAINS[mission][1]%(GAINS[mission][2]*n) if GAINS.has(mission) else ""

func lines():
	var all = gains()
	return all.keys().map(func(k):return text(k,all[k]))

func size(mission): return int(gains().get(mission,0))*GAINS[mission][2] if r.active and r.job.boss else 0

# After a battle on the road, before the band moves on.
func won(job):
	var way = road()
	var picked = job.get("elite",false)
	if not job.boss:
		if not way.has("gains"):
			way.gains = []
		way.gains.append([job.mission,2 if picked else 1])
		r.notes.append(["결전 효과  %s"%text(job.mission,2 if picked else 1),true])
	if picked and plot():
		way.foiled = true
		r.notes.append(["계략 격파  %s"%SCHEMES[way.scheme][0],true])
	match route():
		"pass": r.journey.grant({kind="xp",n=3})
		"wood": r.journey.cure(1)
		"river": supply(1)

func supply(n):
	for i in n:
		var kinds = r.g.supplies.ITEMS.keys()
		if not r.g.supplies.gain(kinds.pick_random()):
			r.state.gold += 8

# The last stretch: the wagons arrive before the great battle.
func arrive():
	var n = int(gains().get("escort",0))
	if n:
		r.journey.cure(99)
		supply(n*GAINS.escort[2])

func pay(): return r.oaths.pay()*(1.2 if route()=="road" else 1.0)*(.75 if plot()=="plunder" else 1.0)

# ---- the enemy host, so that the road shows what will really stand there
func host(ids,lords,dice):
	var g = r.g
	var men = func():return ids.filter(func(id):return not g.roster[id].hero and id not in lords)
	if plot()=="levy" and men.call():
		for i in 2:
			ids.append(men.call()[dice.randi()%men.call().size()])
	if not lords:
		return
	var all = gains()
	for i in int(all.get("commander",0)):
		var chiefs = ids.filter(func(id):return g.roster[id].hero and id not in lords)
		if chiefs:
			ids.erase(chiefs.reduce(func(a,b):return a if g.roster[a].points>=g.roster[b].points else b))

# How many of the enemy can stand in the line at once.
func line(): return maxi(4,r.FRONT.size()+wider()-size("purge"))+6*int(r.hosts.horde()) # goblins come all at once

# On the Ring's road ever more of them stand in the field at once.
func wider(): return roundi(5*smoothstep(9,27,int(r.state.cleared))) if r.expanded() and r.state.difficulty!="easy" else 0

# ---- fighters as they take the field
func enemy(u):
	if not r.active:
		return
	if not u.hero:
		u.f = maxi(1,int(u.f)-size("annihilation"))
	else:
		u.d += int(active("iron"))
		if active("hatred"):
			u.m += 1
			u.will += 1

func friend(u):
	u.courage -= int(active("terror"))
	if u.bow and active("dark"):
		u.reach = maxi(2,int(u.reach)-1)
	if u.hero:
		u.t += size("survive")
	u.d += size("defense")
	u.f += size("hold")

# The first round, once the fight is on.
func strike_first():
	for u in r.g.units:
		u.rally += int(active("haste"))+r.oaths.rush() if u.evil else size("scouting")

# Whoever was set free or saw the breach. Called once everybody stands in his place.
func open():
	escort()
	var g = r.g
	if not r.job.boss:
		return
	if r.boss:
		r.boss.d = maxi(4,int(r.boss.d)-size("commander"))
	if r.boss and size("breakthrough"):
		r.boss.w = maxi(3,int(r.boss.w)-size("breakthrough"))
		r.boss.hp = r.boss.w
	var dice = RandomNumberGenerator.new()
	dice.seed = hash([road().get("seed",0),"allies"])
	var pool = g.SHOWCASE.filter(func(id):
		var u = g.roster[id]
		return u.side=="good" and not u.hero and u.role!="civil" and u.mm<50 and u.points>=8 and u.points<=13+r.journey.chapter())
	for i in size("rescue"):
		for c in r.ALLY+g.cells.filter(func(c):return c.x<=5 and c not in r.ALLY and c not in r.marked and c!=r.cart):
			if not g.occupant(c) and c not in g.land.blocks:
				var u = g.make_unit(pool[dice.randi()%pool.size()],c)
				u.evil = false
				u.facing = 1
				u.guest = true
				u.member = {tactic="free"}
				r.strength[0] += 1
				break

# ---- what the last chapter brought
func note(win):
	var act = r.state.get("act",{fights=0,won=0,kills=0,fell=[],gold=0})
	act.fights += 1
	act.won += int(win)
	act.kills += int(r.company.tally.get("kills",0))
	act.gold += int(r.last_reward)
	for u in r.g.units:
		if not u.evil and u.has("member") and u.hp<=0 and r.state.graves.any(func(m):return is_same(m,u.member)):
			act.fell.append(u.id)
	r.state.act = act

func turn_page():
	r.annals.add("%d막   %s"%[r.journey.chapter()+1,r.stage_at(r.journey.chapter()*5+4).title],"","act",[r.stage_at(r.journey.chapter()*5+4).boss])
	r.state.recap = r.state.get("act",{fights=0,won=0,kills=0,fell=[],gold=0})
	r.state.recap.chapter = r.journey.chapter()
	r.state.act = {fights=0,won=0,kills=0,fell=[],gold=0}

# A finished short expedition may march on with the same band.
func further():
	for e in (r.RING.LENGTHS if r.expanded() else LENGTHS):
		if e[0]>last():
			return e
	return []

func march_on():
	var e = further()
	if e:
		r.state.goal = e[0]
		r.journey.generate()
		r.state.stop = {}
		r.camp()
