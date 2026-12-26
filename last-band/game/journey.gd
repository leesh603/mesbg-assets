extends RefCounted
# The road between battles: a branching map per chapter, spoils, stops, morale and injuries.
# Chapters are five stages of the campaign table: battle, battle, stop, battle, battle, stop, boss.
const BATTLES = [0,1,3,4,6]
const STOPS = ["rest","trade","event"]
const NAMES = {"battle":"전투","elite":"정예","boss":"결전","rest":"야영","trade":"상인","event":"사건"}
const MARKS = {"battle":0,"elite":1,"boss":2,"rest":3,"trade":4,"event":5,"gold":6,"heal":7,"morale":8,"drill":9,"xp":9}
const MORALE = 3
const SKIES = ["clear","clear","clear","rain","gale","fog","snow","mud","dark"]
const STATS = {f="전투",s="힘",d="방어",a="공격",w="상처"}
# title, then [choice, detail, chance, good, bad]; an effect is [kind, amount]
const EVENTS = [
	["버려진 수레",["수색","60%  금화 +45  /  실패 부상",.6,["gold",45],["hurt",1]],["지나침","변화 없음",1,["none",0],[]]],
	["옛 무덤",["도굴","50%  유물  /  실패 군기 -1",.5,["relic",0],["morale",-1]],["참배","군기 +1",1,["morale",1],[]]],
	["패잔병",["합류","병사 1명",1,["troop",0],[]],["보급 차출","금화 +25",1,["gold",25],[]]],
	["험한 지름길",["강행","금화 +50  ·  부상 1명",1,["risk",50],[]],["우회","변화 없음",1,["none",0],[]]],
	["떠돌이 치료사",["치료","금화 -10  ·  전원 회복",1,["cure",-10],[]],["거절","변화 없음",1,["none",0],[]]],
	["병사들의 노름판",["판돈 20금","50%  금화 +60  /  실패 손실",.5,["gold",60],["none",0]],["해산","전원 XP +2",1,["xp",2],[]]],
	["꺼진 봉화대",["점화","군기 +1",1,["morale",1],[]],["물자 회수","금화 +30",1,["gold",30],[]]],
	["숲속 대장간",["무기 손질","금화 -25  ·  1명 전투 +1",1,["forge",-25],[]],["고철 판매","금화 +20",1,["gold",20],[]]],
	["오크 정찰대",["추격","70%  XP +6  /  실패 부상",.7,["xp",6],["hurt",1]],["은신","변화 없음",1,["none",0],[]]],
	["무너진 병기고",["발굴","40%  유물  /  실패 없음",.4,["relic",0],["none",0]],["야간 훈련","전원 XP +4",1,["xp",4],[]]]
]
var r
var s

func setup(run):
	r = run
	s = run.state
	for key in [["morale",MORALE],["loot",[]],["stop",{}],["shake",true],["retreats",0]]:
		if not s.has(key[0]):
			s[key[0]] = key[1]
	sync()

func chapter():
	return mini(int(s.cleared)/5,13)

func fought(col):
	return BATTLES.filter(func(c):return c<col).size()

# Regenerate whenever the saved map does not belong to the current progress.
func sync():
	var road = s.get("road")
	if road is Dictionary and int(road.chapter)==chapter() and fought(int(road.col))==int(s.cleared)%5 and s.cleared<70:
		return
	generate()

func generate():
	var road = {chapter=chapter(),col=BATTLES[int(s.cleared)%5],lane=-1,pick=-1,trail=[],seed=randi()%100000,cols=[]}
	for i in road.col: # a save made before this map existed has no recorded path
		road.trail.append(-1)
	var elite = randi_range(1,3)
	for col in 7:
		var lanes = []
		var n = 1 if col==6 else 3
		var stops = STOPS.duplicate()
		stops.shuffle()
		var tasks = r.TASKS.keys()
		tasks.shuffle()
		var own = randi()%3
		var table = r.data.stages[s.difficulty][chapter()*5+fought(col)]
		tasks.erase(table.mission)
		for i in n:
			var links = []
			if col==5:
				links = [0]
			elif col<5:
				links = [i]
				if randf()<.62:
					links.append(i+1 if i==0 or (i==1 and randf()<.5) else i-1)
			if col in [2,5]:
				lanes.append({kind=stops[i],links=links})
			elif col==6:
				lanes.append({kind="boss",mission="commander",sky=table.modifier,links=[]})
			else:
				var strong = col>0 and i==(elite+col)%3 and (col!=1 or chapter()>0)
				lanes.append({kind="elite" if strong else "battle",mission=table.mission if i==own else tasks[i],
					sky=table.modifier if i==own else SKIES.pick_random(),links=links})
		road.cols.append(lanes)
	s.road = road

func node(lane=-1):
	var road = s.road
	var i = int(road.pick) if lane<0 else lane
	return road.cols[int(road.col)][i if i in open() else open()[0]]

func open():
	var road = s.road
	var here = road.cols[int(road.col)]
	if int(road.lane)<0 or int(road.col)==0:
		return range(here.size())
	var out = []
	for v in road.cols[int(road.col)-1][int(road.lane)].links:
		if int(v)<here.size():
			out.append(int(v))
	return out if out else range(here.size())

func pick(lane):
	if lane in open():
		s.road.pick = lane
		r.refresh()

func at_stop():
	return int(s.road.col) in [2,5]

# The stage table supplies enemies and pay. The chosen road decides task, weather and strength.
func job():
	var way = s.road
	var stage = mini(chapter()*5+int(s.cleared)%5,69)
	var out = r.data.stages[s.difficulty][stage].duplicate()
	if at_stop() or s.cleared>=70:
		return out
	var here = node()
	out.mission = here.mission
	out.modifier = here.sky
	out.twist = "%d/%d"%[int(way.seed),way.cols[int(way.col)].find(here)]
	out.elite = here.kind=="elite"
	if out.elite:
		var more = out.ids.duplicate()
		more.shuffle()
		out.ids = out.ids+more.slice(0,maxi(2,roundi(out.ids.size()*.25)))
		out.reward = roundi(out.reward*1.5)
	return out

func advance():
	var road = s.road
	var lane = int(road.pick) if int(road.pick) in open() else open()[0]
	road.trail.append(lane)
	road.lane = lane
	road.pick = -1
	road.col = int(road.col)+1

# ---- result of a battle
func won():
	var last = r.job
	s.cleared += 1
	settle_injuries()
	if last.boss:
		s.morale = mini(MORALE,int(s.morale)+1)
		for m in s.army:
			m.hurt = false
	elif "lembas" in s.relics:
		cure(1)
	if s.cleared>=70:
		s.loot = []
		return
	s.loot = spoils(last.get("elite",false) or last.boss!=null)
	advance()
	if int(s.road.col)>6:
		generate()

func lost():
	settle_injuries()
	s.morale = int(s.morale)-1
	if s.morale<=0:
		s.cleared = chapter()*5
		s.morale = MORALE
		s.retreats += 1
		s.loot = []
		s.stop = {}
		for m in s.army:
			m.hurt = false
		generate()
		return true
	return false

func settle_injuries():
	for m in s.army:
		if not m.field:
			m.hurt = false
	for u in r.g.units:
		if not u.evil and u.hp<=0:
			u.member.hurt = true

func injured():
	return s.army.filter(func(m):return m.get("hurt",false))

func cure(n):
	for m in injured().slice(0,n):
		m.hurt = false

# ---- three spoils, take one
func spoils(rich):
	var bag = []
	var find = relic()
	if rich and find:
		bag.append({kind="relic",id=find})
	var others = ["gold","troop","drill"]
	if injured():
		others.append("heal")
	if s.morale<MORALE:
		others.append("morale")
	if find and not rich and randf()<.3:
		others.append("relic")
	others.shuffle()
	for kind in others:
		if bag.size()==3:
			break
		var item = offer(kind,find)
		if item:
			bag.append(item)
	return bag

func offer(kind,find=""):
	match kind:
		"gold": return {kind=kind,n=25+chapter()*8+randi_range(0,3)*5}
		"troop":
			var id = recruit()
			return {kind=kind,id=id} if id else null
		"drill":
			var member = randi()%s.army.size()
			var open_stats = r.DRILLS.keys().filter(func(k):return k not in s.army[member].drills)
			return {kind=kind,who=member,stat=open_stats.pick_random()} if open_stats else {kind="xp",n=4}
		"relic": return {kind=kind,id=find} if find else null
	return {kind=kind,n=1}

func relic():
	var pool = r.data.relics.keys().filter(func(id):return id not in s.relics and r.data.relics[id].unlock<=s.cleared)
	return pool.pick_random() if pool else ""

func recruit():
	var pool = r.g.SHOWCASE.filter(func(id):
		var u = r.g.roster[id]
		return u.side=="good" and not u.hero and u.role!="civil" and u.price<=20+chapter()*4)
	return pool.pick_random() if pool else ""

func describe(item):
	match item.kind:
		"gold": return ["금화","+%d"%int(item.n)]
		"relic": return [r.data.relics[item.id].name,r.EFFECTS[item.id]]
		"troop": return [r.g.roster[item.id].name,"합류  ·  %d pt"%r.g.roster[item.id].points]
		"drill": return [r.g.roster[s.army[int(item.who)].id].name,STATS[item.stat]+" +1"]
		"heal": return ["치료","부상 전원 회복"]
		"morale": return ["군기 회복","군기 +1"]
		"xp": return ["야간 훈련","출전 병력 XP +%d"%int(item.n)]
		"room": return ["보급로","편성 한도 +50 pt"]
	return ["",""]

func grant(item):
	match item.kind:
		"gold": s.gold = maxi(0,s.gold+int(item.n))
		"relic":
			if item.id not in s.relics:
				s.relics.append(item.id)
		"troop": r.enlist(item.id)
		"drill": s.army[int(item.who)].drills.append(item.stat)
		"heal": cure(99)
		"morale": s.morale = clampi(int(s.morale)+int(item.n),1,MORALE)
		"xp":
			for m in s.army:
				if m.field:
					m.xp += int(item.n)
		"room": s.bought += 1

func take(i):
	grant(s.loot[i])
	s.loot = []
	r.save()

# ---- stops
func enter():
	var kind = node().kind
	var stop = {kind=kind,done=[],text=""}
	match kind:
		"rest": stop.offers = [{kind="heal",n=1},{kind="xp",n=6},{kind="morale",n=1}]
		"trade":
			stop.offers = []
			var find = relic()
			if find:
				stop.offers.append({kind="relic",id=find,cost=int(r.PRICES[int(r.data.relics[find].rarity)]*.7)})
			stop.offers.append({kind="troop",id=recruit(),cost=12})
			var lesson = offer("drill")
			lesson.cost = 25
			stop.offers.append(lesson)
			stop.offers.append({kind="room",cost=int((45+25*s.bought)*.7)})
		"event": stop.event = randi()%EVENTS.size()
	s.stop = stop
	advance()
	r.save()

func buy(i):
	var stop = s.stop
	var item = stop.offers[i]
	if i in used():
		return
	if stop.kind=="trade":
		if s.gold<item.cost:
			r.alert = "금화 부족"
			return
		s.gold -= item.cost
	stop.done.append(i)
	grant(item)
	r.save()

func used():
	return s.stop.done.map(func(v):return int(v))

func spent():
	return s.stop.kind!="trade" and not s.stop.done.is_empty()

func choose(i):
	var stop = s.stop
	if not stop.done.is_empty():
		return
	var act = EVENTS[int(stop.event)][1+i]
	var good = randf()<act[2]
	var effect = act[3] if good else act[4]
	var n = effect[1]
	var stake = 20 if "판돈" in act[0] else (-n if effect[0] in ["cure","forge"] else 0)
	if s.gold<stake:
		r.alert = "금화 부족"
		return
	stop.done.append(i)
	s.gold -= stake
	match effect[0]:
		"none": stop.text = "변화 없음" if good else "빈손"
		"gold":
			s.gold += n
			stop.text = "금화 +%d"%n
		"morale":
			grant({kind="morale",n=n})
			stop.text = "군기 %+d"%n
		"hurt","risk":
			if effect[0]=="risk":
				s.gold += n
			stop.text = wound()+("  ·  금화 +%d"%n if effect[0]=="risk" else "")
		"cure":
			cure(99)
			stop.text = "부상 회복"
		"xp":
			grant({kind="xp",n=n})
			stop.text = "XP +%d"%n
		"troop":
			var id = recruit()
			r.enlist(id)
			stop.text = r.g.roster[id].name+" 합류"
		"relic":
			var id = relic()
			if id:
				grant({kind="relic",id=id})
				stop.text = r.data.relics[id].name+" 획득"
			else:
				s.gold += 40
				stop.text = "금화 +40"
		"forge":
			var fit = s.army.filter(func(m):return "f" not in m.drills)
			if fit:
				var m = fit.pick_random()
				m.drills.append("f")
				stop.text = r.g.roster[m.id].name+"  ·  전투 +1"
			else:
				s.gold += stake
				stop.text = "대상 없음"
	r.save()

func wound():
	var fit = s.army.filter(func(m):return m.field and not m.get("hurt",false) and m!=s.army[0])
	if not fit:
		return "피해 없음"
	var m = fit.pick_random()
	m.hurt = true
	return r.g.roster[m.id].name+" 부상"

func leave():
	s.stop = {}
	r.refresh()
	r.save()
