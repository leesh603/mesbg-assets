extends RefCounted
# The road between battles: a branching map per chapter, spoils, stops, morale and injuries.
# Chapters are five stages of the campaign table: battle, battle, stop, battle, battle, stop, boss.
const BATTLES = [0,1,3,4,6]
const STOPS = ["rest","trade","event"]
const NAMES = {"battle":"전투","elite":"정예","boss":"결전","rest":"야영","trade":"상인","event":"사건"}
const MARKS = {"battle":0,"elite":1,"boss":2,"rest":3,"trade":4,"event":5,"gold":6,"heal":7,"morale":8,"drill":9,"xp":9,"gear":9,"item":4}
const MORALE = 3
const SKIES = ["clear","clear","clear","rain","gale","fog","snow","mud","dark"]
const STATS = {f="결투",s="힘",d="방어",a="공격",w="상처",courage="용기",m="위력",will="의지",t="운명"}
const TALES = preload("res://tales.gd")
var r
var s

func setup(run):
	r = run
	s = run.state
	if s.get("music") is bool:
		s.music = 2 if s.music else 0
	for key in [["morale",MORALE],["loot",[]],["stop",{}],["shake",true],["music",2],["retreats",0],["grit",0]]:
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
	# Rivals still waiting on an abandoned road return to the pool first.
	var old = s.get("road")
	if old is Dictionary:
		for c in range(int(old.col),old.cols.size()):
			for n in old.cols[c]:
				if n.get("rival"):
					s.rivals.append(n.rival)
	s.road = road
	post_rivals()

func post_rivals():
	var road = s.road
	for e in s.rivals.duplicate():
		var spots = []
		for c in range(int(road.col),6):
			if c not in [2,5]:
				for n in road.cols[c]:
					if n.kind=="battle" and not n.get("rival"):
						spots.append(n)
		if not spots or road.cols.any(func(col):return col.any(func(n):return n.get("rival"))):
			return
		spots.pick_random().rival = e
		s.rivals.erase(e)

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
	out.reward = roundi((66+2.2*stage)*r.EDGE[s.difficulty].pay)
	if at_stop() or s.cleared>=70:
		return out
	var here = node()
	out.mission = here.mission
	out.modifier = here.sky
	out.twist = "%d/%d"%[int(way.seed),way.cols[int(way.col)].find(here)]
	out.elite = here.kind=="elite"
	out.rival = here.get("rival")
	if out.elite:
		out.reward = roundi(out.reward*1.5)
	if not here.has("goal"):
		here.goal = r.company.goals(out).pick_random()
	out.goal = here.goal
	if s.get("tour",0):
		out.reward = roundi(out.reward*1.25)
	raise(out,stage)
	return out

# ---- the host: worth so much, led by captains, with better men the further the road goes
# What a band is usually allowed at a stage, and what the host is worth against it.
const ROOM = [[0,300],[5,450],[10,550],[20,650],[40,800],[70,1000]]
const WEIGHT = [[0,.85],[4,1.25],[8,1.75],[20,1.6],[40,1.34],[70,1.2]]
const ODD = ["gollum","morgul_rat","crebain_swarm","bat_swarm","goblin_scribe","bill_ferny","great_beast_gorgoroth","watcher_in_the_water","mumakil","balrog"]

static func along(table,at):
	for i in range(1,table.size()):
		if at<=table[i][0]:
			return lerpf(table[i-1][1],table[i][1],inverse_lerp(table[i-1][0],table[i][0],at))
	return float(table.back()[1])

func cost(id): return int(r.g.roster[id].points)

func worth(ids): return ids.reduce(func(sum,id):return sum+cost(id),0)

# A band that buys itself more room meets more of the enemy, but only half as many.
func target(stage):
	var room = along(ROOM,stage)
	room += .5*maxf(0,r.limit_points()-room)
	return room*along(WEIGHT,stage)*float(r.EDGE[s.difficulty].host)*(1-.1*int(s.grit))

func raise(out,stage):
	var lords = out.bossAll.duplicate() if out.bossAll else ([out.boss] if out.boss else []) # some ride in threes
	var way = s.road
	var dice = RandomNumberGenerator.new() # the same road always shows the same host
	dice.seed = hash([stage,int(way.seed) if way.has("seed") else 0,out.get("twist","")])
	var goal = target(stage)*(1.25 if out.get("elite",false) else 1.0)*(1+.3*mini(2,int(s.get("tour",0))))
	if lords:
		goal *= .55
	var ids = out.ids.filter(func(id):return id not in lords)
	var most = mini(22,11+stage/2)+int(out.get("elite",false))*2
	most += {"easy":-2,"normal":0,"hard":2,"despair":5}[s.difficulty]
	# Too many of them, or worth too much for this level: the cheapest or the dearest stay at home.
	while ids.size()>most:
		ids.erase(ids.reduce(func(a,b):return a if cost(a)<=cost(b) else b))
	while worth(ids)>goal*1.1 and ids.size()>4:
		ids.erase(ids.reduce(func(a,b):return a if cost(a)>=cost(b) else b))
	var count = {}
	for id in ids:
		var f = r.g.roster[id].faction
		count[f] = count.get(f,0)+1
	var kin = count.keys()
	kin.sort_custom(func(a,b):return count[a]>count[b])
	kin = kin.slice(0,2)
	var all = r.g.roster.keys().filter(func(id):return r.g.roster[id].side=="evil" and r.g.roster[id].faction in kin and id not in ODD and cost(id)>0)
	# Captains first: they bring Might and heroic actions.
	var captains = all.filter(func(id):return r.g.roster[id].hero and int(r.g.roster[id].mm)<60 and id not in lords)
	var led = ids.filter(func(id):return r.g.roster[id].hero).size()
	for n in range(led,(1 if goal>=110 else 0)+int(goal>=360)+int(goal>=850)):
		var fit = captains.filter(func(id):return id not in ids and cost(id)<=maxf(48,goal*.22))
		if not fit:
			break
		fit.sort_custom(func(a,b):return cost(a)>cost(b))
		ids.append(fit[dice.randi()%mini(4,fit.size())])
	# Then soldiers, and better ones in place of the poorest once the ranks are full.
	var finest = 15 if stage<4 else (46 if stage<8 else 100)
	var men = all.filter(func(id):return not r.g.roster[id].hero and cost(id)<=finest)
	for turn in 160:
		var gap = goal-worth(ids)
		if gap<4 or not men:
			break
		var out_ = ""
		if ids.size()>=most:
			var plain = ids.filter(func(id):return not r.g.roster[id].hero)
			if not plain:
				break
			out_ = plain.reduce(func(a,b):return a if cost(a)<=cost(b) else b)
		var floor_ = cost(out_) if out_ else 0
		var big = ids.filter(func(id):return int(r.g.roster[id].mm)>=50).size()
		var fit = men.filter(func(id):return cost(id)>floor_ and cost(id)-floor_<=gap+4 and (cost(id)<=22 or big<1+stage/14+{"hard":1,"despair":2}.get(s.difficulty,0)))
		if not fit:
			break
		if out_:
			ids.erase(out_)
		ids.append(fit[dice.randi()%fit.size()])
	# Whoever leads stands among the first.
	ids.sort_custom(func(a,b):return int(r.g.roster[a].hero)*100+dice_of(a)>int(r.g.roster[b].hero)*100+dice_of(b))
	out.ids = lords+ids

func dice_of(id): return hash(id+str(int(s.road.seed) if s.road.has("seed") else 0))%97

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
		s.grit = 0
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
	else:
		post_rivals()

func lost():
	settle_injuries()
	s.morale = int(s.morale)-1
	if s.morale<=0:
		s.cleared = chapter()*5
		s.morale = MORALE
		s.retreats += 1
		s.grit = mini(3,int(s.grit)+1) # lasts until the chapter boss falls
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
		if not u.evil and u.hp<=0 and not u.get("guest",false) and not u.safe:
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
	var others = ["gold","troop","drill","gear","item"]
	if rich and s.cleared>=5:
		var prize = r.company.find(true)
		if prize:
			bag.append({kind="gear",id=prize})
	if injured():
		others.append("heal")
	if s.morale<MORALE:
		others.append("morale")
	if find and not rich and randf()<.4:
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
		"item":
			var kinds = r.g.supplies.ITEMS.keys()
			kinds.shuffle()
			return {kind=kind,ids=kinds.slice(0,2)}
		"gear":
			var id = r.company.find(false)
			return {kind=kind,id=id} if id else null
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
		"item": return ["보급품","  ·  ".join(item.ids.map(func(id):return r.g.supplies.ITEMS[id][0]))]
		"gear": return [r.company.label(item.id),r.company.effect(item.id)]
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
		"gear": s.stash.append(item.id)
		"item":
			for id in item.ids:
				if not r.g.supplies.gain(id):
					s.gold += 15 # a full bag turns the rest into coin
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
# What the merchant has. Relics are won in battle or found on the road, never sold.
func stall():
	var out = []
	var ware = r.company.find(s.cleared>=10 and randf()<.4)
	if ware:
		out.append({kind="gear",id=ware,cost=int(r.company.price(ware)*.7)})
	out.append({kind="troop",id=recruit(),cost=12})
	var lesson = offer("drill")
	lesson.cost = 45
	out.append(lesson)
	var pack = offer("item")
	pack.cost = 30
	if out.size()>3 or randf()<.5:
		out[-1] = pack
	out.append({kind="room",cost=int((45+25*s.bought)*.7)})
	return out

func enter():
	var kind = node().kind
	var stop = {kind=kind,done=[],text=""}
	match kind:
		"rest": stop.offers = [{kind="heal",n=1},{kind="xp",n=6},{kind="morale",n=1}]
		"trade":
			stop.offers = stall()
		"event": stop.event = draw_tale()
	s.stop = stop
	advance()
	r.save()

# Events do not repeat until every one has been seen.
func draw_tale():
	if s.log.size()>=TALES.LIST.size():
		s.log = []
	var seen = s.log.map(func(v):return int(v))
	var pick = range(TALES.LIST.size()).filter(func(i):return i not in seen).pick_random()
	s.log.append(pick)
	return pick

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
	var act = TALES.LIST[int(stop.event)][2+i]
	if s.gold<act[1]:
		r.alert = "금화 부족"
		return
	stop.done.append(i)
	s.gold -= act[1]
	var notes = []
	var good = randf()<act[3]
	for e in act[2] if good else act[4]:
		var note = happen(e)
		if note:
			notes.append(note)
	stop.text = "\n".join(notes) if notes else ("변화 없음" if good else "빈손")
	r.save()

func happen(e):
	match e[0]:
		"gold":
			s.gold = maxi(0,s.gold+e[1])
			return "금화 %+d"%e[1]
		"hurt":
			var names = []
			for k in e[1]:
				names.append(wound())
			return "  ·  ".join(names)
		"cure":
			var n = mini(injured().size(),e[1])
			cure(e[1])
			return "부상 %d명 회복"%n if n else "부상자 없음"
		"xp":
			grant({kind="xp",n=e[1]})
			return "전원 XP +%d"%e[1]
		"morale":
			grant({kind="morale",n=e[1]})
			return "군기 %+d"%e[1]
		"relic":
			var id = relic()
			if not id:
				s.gold += 40
				return "금화 +40"
			grant({kind="relic",id=id})
			return r.data.relics[id].name+" 획득"
		"gear":
			var id = r.company.find(bool(e[1]))
			if not id:
				id = r.company.find(not e[1])
			if not id:
				s.gold += 40
				return "금화 +40"
			s.stash.append(id)
			return r.company.label(id)+" 획득"
		"troop":
			var id = recruit()
			r.enlist(id)
			return r.g.roster[id].name+" 합류"
		"stat":
			var pool = s.army.filter(func(m):return e[1]!="hero" or r.g.roster[m.id].hero)
			if not pool:
				return "대상 없음"
			var m = pool.pick_random()
			m.drills.append(e[2])
			return "%s  ·  %s %+d"%[r.g.roster[m.id].name,TALES.NAMES[e[2]],e[3]]
		"next":
			s.next.append({side=e[1],stat=e[2],n=e[3]})
			return TALES.word(e)
	return ""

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
