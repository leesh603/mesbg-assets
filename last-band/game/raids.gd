extends RefCounted
# What comes out of the dark between two stops, whichever way was chosen. Once for every step of the road the dice decide whether
# the band is fallen upon. Most of it ends in a battle of its own, outside the count of the expedition; some of it is only the road.
# s.raid = {id, seed, col, state:"met"|"roll"|"fight", die:[n,need], hard, said}
const ODDS = {"easy":.17,"normal":.25,"hard":.3,"despair":.34}
# id -> name, what is told, [first, last stage], weight, task, sky, whose ways, the roll that slips away, who helps with it
const LIST = {
	"riders":["검은 기수의 습격","말발굽 소리가 멎고, 누군가 냄새를 맡는다.",[2,19],3.0,"survive","dark","mordor",5,"shire"],
	"wings":["하늘의 그림자","구름이 아닌 것이 달을 가리고 지나간다.",[20,69],3.0,"survive","dark","mordor",5,"elf"],
	"wargs":["와르그 떼","어둠 속에서 눈동자가 둘씩 켜진다.",[0,69],2.4,"annihilation","dark","wolves",4,"ranger"],
	"wights":["고분의 한기","안개 너머에서 차가운 손이 노래한다.",[3,69],1.0,"annihilation","fog","",4,"maiar"],
	"uruks":["우루크하이 추격대","쇠발굽 같은 발소리가 쉬지 않고 가까워진다.",[3,24],1.3,"annihilation","","isengard",4,"rohan"],
	"drums":["깊은 곳의 북소리","바닥이 울린다. 저들이 오고 있다.",[6,69],1.2,"breakthrough","dark","goblins",5,"dwarf"],
	"spiders":["거미 골짜기","나무 사이의 실이 팽팽하게 당겨진다.",[8,69],1.0,"annihilation","dark","spiders",4,"elf"],
	"trolls":["트롤의 모닥불","냄비가 끓고 있다. 새벽까지는 아직 멀다.",[9,69],1.2,"survive","dark","",4,"shire"],
	"corsairs":["움바르의 해적","강 위로 검은 돛이 소리 없이 미끄러진다.",[10,69],.9,"annihilation","fog","umbar",4,"gondor"],
	"flame":["심연의 불꽃","북소리가 멎고, 고블린들이 먼저 달아난다.",[24,69],.5,"breakthrough","dark","goblins",5,"maiar"]
}
# only the road: name, what is told, stages, weight, the dare [words, roll, won, lost], the way round [words, cost]
const ROADS = {
	"snow":["카라드라스의 눈보라","산이 길을 내주지 않는다.",[4,69],.7,["눈길 돌파",4,[["xp",6]],[["hurt",2]]],["우회",[["gold",-25]]]],
	"crows":["크레바인의 눈","새 떼가 머리 위를 두 번 돈다.",[3,69],.7,["은신",4,[["shade",-1]],[["foe","f"]]],["급행군",[["hurt",1]]]],
	"stone":["팔란티르의 시선","눈을 감아도 눈이 보인다.",[10,69],.7,["버팀",5,[["shade",-2],["xp",6]],[["shade",2]]],["굴복",[["shade",1],["gold",40]]]],
	"marsh":["죽음늪의 불빛","물 아래에서 얼굴들이 촛불을 들고 있다.",[10,69],.6,["불빛 추적",4,[["gold",70]],[["hurt",2]]],["눈 감고 통과",[["shade",1]]]],
	"hunger":["빈 배낭","남은 빵을 세는 소리가 들린다.",[2,69],.6,["사냥",4,[["cure",2]],[["foe","s"]]],["양식 구입",[["gold",-30]]]]
}
const WORDS = {"f":"다음 전투 적 결투 +1","s":"다음 전투 적 힘 +1"}
const MOST = 2 # in one chapter
# measured in whole battles: how much of its worth each kind may bring
const BITE = {"riders":1.25,"wings":.9,"wargs":.5,"wights":1.1,"uruks":1.3,"drums":.95,"spiders":.48,"trolls":.58,"corsairs":1.2,"flame":.75}
var r
var s

func setup(run):
	r = run
	s = run.state

func stage(): return mini(r.threat(int(s.cleared)),69)
func raid(): return s.get("raid",{})
func here(): return not raid().is_empty() and int(raid().seed)==int(s.road.seed) and int(raid().col)==int(s.road.col)
func met(): return here() and raid().state!="fight"
func fighting(): return here() and raid().state=="fight"
func fight_of(id): return LIST.has(id)
func info(): return LIST.get(raid().id,ROADS.get(raid().id,[]))

func chance():
	return ODDS.get(s.difficulty,.22)+[-.05,0.0,.07,.14][r.shade.tier()]

# Asked at every step, answered once.
func falls():
	if s.get("draft",false) or s.cleared>=r.front.last() or int(s.road.col)==6 or stage()==0:
		return false
	var road = s.road
	if not road.has("raided"):
		road.raided = []
		road.raids = 0
	if int(road.col) in road.raided.map(func(c):return int(c)):
		return false
	road.raided.append(int(road.col))
	if int(road.raids)>=MOST or randf()>=chance():
		r.save()
		return false
	road.raids = int(road.raids)+1
	s.raid = {id=draw(),seed=int(road.seed),col=int(road.col),state="met"}
	r.save()
	return true

func draw():
	var at = stage()
	var bag = []
	var sum = 0.0
	for book in [LIST,ROADS]:
		for id in book:
			if at<book[id][2][0] or at>book[id][2][1] or id==s.get("raid_was",""):
				continue
			var w = float(book[id][3])
			if id in ["riders","wings"]:
				w += r.shade.tier()+2.0*int("one_ring" in s.relics)
			sum += w
			bag.append([id,sum])
	if not bag: # so early that only the last raid would fit: the same again
		return s.get("raid_was","wargs")
	var roll = randf()*sum
	for e in bag:
		if roll<e[1]:
			s.raid_was = e[0]
			return e[0]
	return bag[-1][0]

# Nothing goes on before this is answered: true when the way is barred.
func bars():
	if met() or not fighting() and falls():
		r.screen = "raid"
		r.g.foley.play({"riders":"screech","wings":"screech","wargs":"howl","drums":"drums","flame":"quake","trolls":"quake","wights":"ghosts","uruks":"host","corsairs":"gust","spiders":"creak","snow":"gust","crows":"dread","stone":"dread","marsh":"ghosts","hunger":"creak"}.get(raid().id,"dread"),-2)
		r.g.foley.next_beat = 1.4
		r.g.omens.jolt(6.0)
		return true
	return false

# ---- the host: who leads, who follows
func crew(id,at):
	var many = func(who,n):return range(n).map(func(i):return who)
	match id:
		"riders": return [many.call("nazgul_mounted",1+int(at>=8)+int(at>=14)),["orc_tracker","wild_warg"]]
		"wings": return [many.call("nazgul_fellbeast",1+int(at>=35)+int(at>=55)),["orc_tracker","warg_rider_bow","warg_rider"]]
		"wargs": return [["warg_chieftain"] if at>=12 else [],["wild_warg","warg"]+(["wild_warg_alpha","warg_rider"] if at>=5 else [])+(["werewolf"] if at>=40 else [])]
		"wights": return [many.call("barrow_wight",1+mini(4,at/8)),["barrow_wight"] if at>=10 else ["orc_tracker"]]
		"uruks": return [["uruk_captain"] if at>=7 else [],["uruk_scout","uruk_scout_archer"]+(["uruk_berserker"] if at>=8 else [])]
		"drums": return [["cave_troll"] if at>=8 else [],["moria_goblin","goblin_spear","goblin_bow"]]
		"spiders": return [["spider_queen"] if at>=20 else [],["mirkwood_spider"]]
		"trolls": return [many.call("stone_troll",1+int(at>=16)+int(at>=30)),["hill_troll","cave_troll"] if at>=14 else ["orc_sword"]]
		"corsairs": return [["corsair_captain"],["corsair_umbra","corsair_crossbowman"]+(["corsair_bosun"] if at>=25 else [])]
		"flame": return [["balrog"],["moria_goblin","goblin_spear"]]
	return [[],["wild_warg"]]

func job():
	var j = r.journey
	var at = stage()
	var e = LIST[raid().id]
	var out = r.stage_at(mini(int(s.cleared),r.full_length()-1)).duplicate()
	var dice = RandomNumberGenerator.new() # the same host however often it is looked at
	dice.seed = hash([raid().seed,raid().col,raid().id])
	out.boss = null
	out.bossAll = null
	out.raid = raid().id
	out.raid_name = e[0]
	out.mission = e[4]
	out.modifier = e[5] if e[5] else out.modifier
	if out.modifier in r.g.land.HORDES:
		out.modifier = "dark"
	if out.map in ["helms_deep","hornburg","minas_tirith"]: # not before the gate of a fortress
		out.map = "amon_sul"
	out.twist = "raid/%d/%d"%[int(raid().seed),int(raid().col)]
	out.elite = false
	out.rival = null
	out.folk = e[6]
	out.reward = roundi((60+1.8*at)*r.EDGE[s.difficulty].pay)
	var goal = j.target(at)*.7*BITE.get(raid().id,1.0)*(1.15 if raid().get("hard",false) else 1.0)*(1+.3*mini(2,int(s.get("tour",0))))
	var who = crew(raid().id,at)
	var ids = who[0].filter(func(id):return r.g.roster.has(id))
	while ids.size()>1 and j.worth(ids)>goal:
		ids.pop_back()
	var men = who[1].filter(func(id):return r.g.roster.has(id) and j.cost(id)>0)
	var most = mini(14,7+at/6) if raid().id=="wargs" else mini(20,9+at/4)
	while men and ids.size()<most and (j.worth(ids)<goal-4 or ids.size()<3):
		var id = men[dice.randi()%men.size()]
		if j.worth(ids)+j.cost(id)>goal+12 and ids.size()>=3:
			id = men.reduce(func(a,b):return a if j.cost(a)<=j.cost(b) else b)
			if j.worth(ids)+j.cost(id)>goal+12:
				break
		ids.append(id)
	out.ids = ids
	out.mettle = clampi(roundi((goal/maxf(1,j.worth(ids))-1)/.17),0,1 if raid().id in ["wargs","spiders","trolls"] else 4) if at>=8 else 0 # beasts are worth more than they cost
	if not raid().has("goal"):
		raid().goal = r.company.goals(out).pick_random()
	out.goal = raid().goal
	return out

func over():
	s.raid = {}

func won(last):
	var dark = raid().id in ["riders","wings","flame"]
	over()
	r.journey.settle_injuries()
	r.stories.returned()
	r.oaths.won(last)
	if dark:
		r.shade.shift(-1)
	r.notes.append(["습격 격퇴  %s"%last.raid_name,true])
	s.loot = r.journey.spoils(dark)

# ---- what can be done about it
func toll(): return 25+stage()
func helper(): # somebody who knows how to slip away
	var k = LIST[raid().id][8]
	for m in s.army:
		var u = r.g.roster[m.id]
		if m.field and u.hero and (k in u.faction or k=="elf" and u.faction in r.g.RULES.ELVES or k=="ranger" and ("ranger" in m.id or r.family(m.id) in ["aragorn","halbarad","arathorn","faramir","madril","damrod"]) or k=="gondor" and u.faction in ["gondor","dol_amroth"]):
			return m
	return null
func need(): return LIST[raid().id][7]-int(helper()!=null)

# [words, [what it brings, is it bad], does a die decide, can it be taken]
func choices():
	var id = raid().id
	if fight_of(id):
		return [["맞섬",[["전투",true],["승리 시 전리품",false]],0,true],["탈출",[["%d+ 성공"%need(),false],["실패 시 적 증원",true]],need(),true],["짐 버림",[["금화 -%d"%toll(),true]],0,s.gold>=toll()]]
	var e = ROADS[id]
	return [[e[4][0],[["%d+ 성공"%e[4][1],false]]+e[4][2].map(func(x):return [say(x),false])+[["실패  "+"  ·  ".join(e[4][3].map(say)),true]],e[4][1],true],
		[e[5][0],e[5][1].map(func(x):return [say(x),x[1] is String or x[0]=="hurt" or x[0]=="gold" and x[1]<0 or x[0]=="shade" and x[1]>0]),0,not e[5][1].any(func(x):return x[0]=="gold" and x[1]<0 and s.gold<-x[1])]]

func say(x):
	match x[0]:
		"gold": return "금화 %+d"%x[1]
		"hurt": return "부상 %d명"%x[1]
		"cure": return "부상 회복 %d명"%x[1]
		"xp": return "전원 XP +%d"%x[1]
		"shade": return "그림자 %+d"%x[1]
		"foe": return WORDS[x[1]]
	return ""

func suffer(list):
	var told = []
	for x in list:
		match x[0]:
			"gold","hurt","cure": told.append(r.journey.happen(x))
			"xp":
				r.journey.grant({kind="xp",n=x[1]})
				told.append(say(x))
			"shade":
				r.shade.shift(x[1])
				told.append(say(x))
			"foe":
				s.next.append({side="evil",stat=x[1],n=1})
				told.append(say(x))
	return "  ·  ".join(told)

func choose(i):
	var c = choices()
	if raid().state!="met" or i>=c.size() or not c[i][3]:
		return false
	var mine = raid()
	if c[i][2]:
		var n = randi_range(1,6)
		mine.state = "roll"
		mine.die = [n,c[i][2]]
		if fight_of(mine.id):
			mine.said = "추격 회피" if n>=c[i][2] else "포위  ·  적 증원"
			mine.hard = n<c[i][2]
		else:
			mine.said = suffer(ROADS[mine.id][4][2 if n>=c[i][2] else 3])
	elif fight_of(mine.id):
		if i==0:
			mine.state = "fight"
			r.save()
			r.refresh()
			r.start()
			return true
		s.gold -= toll()
		mine.state = "roll"
		mine.said = "금화 -%d"%toll()
	else:
		mine.state = "roll"
		mine.said = suffer(ROADS[mine.id][5][1])
	r.save()
	return true

func proceed():
	var mine = raid()
	if mine.state!="roll":
		return
	if fight_of(mine.id) and mine.get("hard",false):
		mine.state = "fight"
		r.save()
		r.refresh()
		r.start()
		return
	over()
	r.save()
	r.refresh()
	r.open_map()

# ---- the page
func page(road):
	var m = road.m
	var h = road.h
	var g = r.g
	var mine = raid()
	var e = info()
	var beat = .5+.5*sin(g.clock*2.2)
	h.draw_rect(Rect2(h.L,h.T,h.R-h.L,h.B-h.T),Color("0a0608"))
	var art = r.battlefield(r.stage_at(mini(int(s.cleared),r.full_length()-1)).map)
	if art:
		var wide = h.R-h.L
		h.draw_texture_rect(art,Rect2(h.L,h.T-40,wide,wide*art.get_height()/art.get_width()),false,Color(.30,.20,.24))
	h.draw_texture_rect(g.glow.DARK,Rect2(h.L,h.T,h.R-h.L,h.B-h.T),false)
	h.draw_rect(Rect2(h.L,h.T,h.R-h.L,400-h.T),Color(.45,.03,.02,.10+.07*beat))
	# those who came
	if fight_of(mine.id):
		var who = crew(mine.id,stage())
		var line = (who[0]+who[1]+who[1]).slice(0,5)
		var order = [2,1,3,0,4]
		for k in range(line.size()-1,-1,-1):
			var x = 640+(order[k]-2)*205
			var big = 2.5 if k==0 else 1.9
			m.stand(line[k],Vector2(x,392-absi(order[k]-2)*10),big if int(g.roster[line[k]].mm)<60 else big*.95,Rect2(x-170,60,340,345),false,"",Color(.62,.5,.55).lerp(Color.WHITE,.55 if k==0 else .15))
	else:
		var band = s.army.filter(func(w):return w.field).slice(0,5)
		for k in range(band.size()-1,-1,-1):
			var at = [2,1,3,0,4][k]
			var x = 640+(at-2)*190
			m.stand(band[k].id,Vector2(x,392-absi(at-2)*9),2.1 if k==0 else 1.75,Rect2(x-120,70,240,335),false,r.depot.appearance(band[k]),Color(.55,.55,.66).lerp(Color.WHITE,.45 if k==0 else .1))
		if mine.id=="snow":
			for k in 70:
				var t = fposmod(k*.137+g.clock*(.10+.05*(k%3)),1.0)
				h.draw_rect(Rect2(h.L+fposmod(k*173.3-t*420,h.R-h.L),h.T+t*(396-h.T),3+k%2*2,3+k%2*2),Color(.9,.95,1,.75))
	h.draw_rect(Rect2(h.L,396,h.R-h.L,h.B-396),Color("0b090bf2"))
	h.draw_rect(Rect2(h.L,396,h.R-h.L,3),Color("8c2a16"))
	h.royal(e[0],0,74,44,Color("ff8a5c"),1280)
	m.text(e[1],0,440,22,Color("d9cdb8"),1280)
	if mine.state=="roll":
		var t = g.clock-road.cast_at
		if mine.has("die"):
			var won = int(mine.die[0])>=int(mine.die[1])
			if t<g.dice.FALL+.75:
				if t>=g.dice.FALL and not road.fell:
					road.fell = true
					g.foley.play("seal",-5)
				h.royal("%d+"%int(mine.die[1]),430,560,34,GOLD_,120)
				g.dice.great(h,Vector2(640,556),96,road.lead_people(),int(mine.die[0]),t,won)
				m.buttons.append([Rect2(h.L,h.T,h.R-h.L,h.B-h.T),"land",null])
				return
			g.dice.face(h,Rect2(606,462,68,68),road.lead_people(),int(mine.die[0]))
			h.royal("성공" if won else "실패",690,508,28,Color("8fd08a") if won else Color("ff7a5c"),120,HORIZONTAL_ALIGNMENT_LEFT)
		m.text(mine.said,0,574,24,GOLD_,1280)
		m.button(Rect2(470,602,340,80),"출전 배치" if mine.get("hard",false) else "계속","raid_on",null,true)
		return
	var c = choices()
	var wide = 372.0 if c.size()==3 else 480.0
	for i in c.size():
		var box = Rect2(640-(wide*c.size()+18*(c.size()-1))/2+i*(wide+18),466,wide,222)
		h.plate(box,Color("8c2a16") if i==0 and fight_of(mine.id) else m.LINE,Color("171213"))
		h.royal(c[i][0],box.position.x,box.position.y+42,28,GOLD_,wide)
		if i==1 and fight_of(mine.id) and helper():
			var name = r.company.called(helper()).split("(")[0]
			m.text(name+"  -1",box.position.x+12,box.position.y+72,18,Color("8fd6ea"),wide-24)
		var y = box.position.y+(98 if i==1 and fight_of(mine.id) and helper() else 80)
		for row in c[i][1]:
			m.text(row[0],box.position.x+12,y,h.fit(row[0],wide-24,20),Color("ff8a6a") if row[1] else m.TEAL,wide-24)
			y += 25
		m.button(Rect2(box.position.x+14,box.end.y-70,wide-28,58),"선택","raid",i,i==0,c[i][3])

const GOLD_ = Color("f3c767")
