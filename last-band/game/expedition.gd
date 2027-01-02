extends RefCounted

# Save the camp, never a half-resolved action. Re-entry restarts the encounter.
const DRILLS = {f="fight",s="strength",d="defence",a="attacks",w="wounds"}
const LEVELS = ["easy","normal","hard","despair"]
# What sets the levels apart beyond the stage tables: worth of the host, how early its veterans come, wounds of its lords, Fate of the heroes,
# what a victory pays and how readily enemy heroes spend their Might.
const VAULT = preload("res://vault.gd")
const EDGE = {"easy":{mend=1,host=.58,tier=-1,lord=-1,fate=1,pay=1.1,bold=.8},"normal":{host=.88,tier=0,lord=0,fate=0,pay=1.0,bold=1.3},"hard":{host=.95,tier=1,lord=0,fate=0,pay=.95,bold=1.7},"despair":{host=.94,tier=2,lord=1,fate=0,pay=.95,bold=2.2}}
const TITLES = ["쉬움","보통","어려움","절망"]
const TASKS = {
	"defense":"요새 방어", "annihilation":"적 전멸", "hold":"거점 점령",
	"purge":"소굴 파괴", "survive":"7라운드 생존", "commander":"적장 처치",
	"breakthrough":"방어선 돌파","rescue":"포로 구출","escort":"수레 호송","scouting":"정찰"
}
const GOALS = {
	"defense":"3웨이브 방어  ·  성채 사수", "annihilation":"모든 적 처치", "hold":"거점 우세 3회",
	"purge":"고블린 소굴 2곳 파괴", "survive":"7라운드까지 생존", "commander":"적장 전원 처치",
	"breakthrough":"동쪽 끝 도달 후 생존  ·  절반", "rescue":"포로 확보 후 3라운드", "escort": "수레 호위로 동진  ·  2명 3칸", "scouting":"정찰 지점 4곳 방문"
}
# What stands on a marked tile: column of props.png (pack-scenery.cjs), 96x112 with the tile centre at (48,86).
const PROPS = {"hold":0,"purge":1,"rescue":2,"scouting":3,"escort":4}
const PROP_SHEET = preload("res://props.png")
const FACTIONS = [
	{name="곤도르",support="boromir",map="black_gate",army=["imrahil","warrior_minas_tirith","gondor_archer","mt_spear","ithilien_ranger","gondor_knight"]},
	{name="로한",support="eomer",map="helms_deep",army=["theoden","rohan_rider","rohan_swordshield","rohan_archer","rohan_spear","rohan_redshield"]},
	{name="모르도르",support="gothmog",map="minas_morgul",army=["witchking_foot_mace","orc_sword","orc_archer","warg_rider","morannon_orc","orc_captain"]},
	{name="아이센가드",support="lurtz",map="orthanc",army=["saruman","uruk_berserker","uruk_swordshield","uruk_crossbow","uruk_pike","warg"]}
]
const TRIALS = preload("res://trials.gd")
const COURT = preload("res://court.png")
var trial = -1
var sagas = preload("res://sagas.gd").new()
var formations = preload("res://formations.gd").new()
var aims = preload("res://aims.gd").new()
var front = preload("res://front.gd").new()
var siege = preload("res://siege.gd").new()
var custom = {} # chosen faction battle
var faction = -1
var opponent = 2
var depot = preload("res://quartermaster.gd").new()
var recruits = preload("res://recruitment.gd").new()

var MAX_ARMY: int: # how many may take the field
	get: return oaths.seats() if oaths.r else oaths.MANY
const EFFECTS = {
	"arrow":"괴수 첫 사격 부상 +2", "horseshoe":"기병 이동 +1",
	"eohere_horn":"돌진 부상 +1","narsil":"영웅 첫 근접 부상 +1",
	"elven_feather":"궁수 명중 +1","numenor_map":"승전 금화 +10",
	"narya":"라운드마다 1명 회복","nenya":"라운드 첫 피해 방어 5+",
	"lembas":"승전 후 부상 1명 회복","quiver":"궁수 사거리 +1","cloak":"궁수 상시 엄폐",
	"banner":"곤도르 병사 방어 +1","eagle_feather":"전원 이동 +1","horn":"첫 라운드 영웅 행동 무료",
	"phial":"어둠 · 안개 · 일식 무효","mithril":"영웅 상처 +1",
	"second_breakfast":"출전 운명 +1","crown_west":"전원 용기 +1","warbanner":"영웅 부상 1회 재굴림","durin_axe":"포위 부상 +1",
	"vilya":"라운드마다 의지 1 회복","silmaril":"영웅 권능 · 의지 · 운명 +1","palantir":"승전 금화 +10  ·  적 명중 -1",
	"elessar":"막마다 첫 전사자 생환","miruvor":"영웅 전사 시 4+ 생환",
	"cart":"3전마다 큰 독수리 지원","darkpact":"악의 세력 영입"
}
const ALLY = [Vector2i(5,5),Vector2i(4,2),Vector2i(3,7),Vector2i(5,8),Vector2i(3,4),Vector2i(1,6),
	Vector2i(2,1),Vector2i(1,9),Vector2i(4,10),Vector2i(1,3),Vector2i(5,0),Vector2i(0,5)]
const FRONT = [Vector2i(10,5),Vector2i(11,2),Vector2i(10,8),Vector2i(14,4),Vector2i(13,7),
	Vector2i(14,1),Vector2i(14,9),Vector2i(12,4),Vector2i(12,9),Vector2i(15,6)]
var data = JSON.parse_string(FileAccess.get_file_as_string("res://campaign.json"))
var file = "user://warband-v1.json"
var state = {}
var active = false
var screen = "camp"
var alert = ""
var journey = preload("res://journey.gd").new()
var company = preload("res://company.gd").new()
var hoard = preload("res://hoard.gd").new()
var stories = preload("res://stories.gd").new()
var annals = preload("res://annals.gd").new()
var feuds = preload("res://feuds.gd").new()
const RESCUE = preload("res://rescue.gd")
var beacons = preload("res://beacons.gd").new()
var sites = preload("res://sites.gd").new()
var lords = preload("res://lords.gd").new()
var realms = preload("res://realms.gd").new()
var scenes = preload("res://scenes.gd").new()
var hosts = preload("res://hosts.gd").new()
var destiny = preload("res://destiny.gd").new()
var shade = preload("res://shade.gd").new()
var raids = preload("res://raids.gd").new()
var fates = [] # great throws of the reckoning, shown one by one before it
var dead_now = [] # [name, how, id] of those a battle has cost
var chronicle = preload("res://chronicle.gd").new()
var oaths = preload("res://oaths.gd").new()
var fellows = preload("res://fellows.gd").new()
var plays = preload("res://plays.gd").new()
var lessons = preload("res://lessons.gd").new()
var memory = preload("res://memory.gd").new()
var perks = preload("res://perks.gd").new()
var later = false # specialties put off until after the next battle
var goal_met = false
var mark = "" # how well the last battle went: S A B C
var prize = 0 # gold for it
const PRIZE = {"S":15,"A":8,"B":3,"C":0}
var notes = []
var strength = [0,0]
var rage = 0
var curtain = -9.0 # opening banner
var retreat = false
const REJOICE = 1.15 # the field is left to the victors this long before the reckoning
var ended = -1.0 # when the reckoning opens
var g
var map
var job
var allies = []
var pending = []
var marked = []
var progress = 0
var rescued = false
var cart = Vector2i(2,5)
var cart_from = cart
var cart_departed = -10.0
var last_reward = 0
var warning = []
var boss

func setup(game):
	screen = "title"
	g = game
	aims.setup(self)
	front.r = self
	if FileAccess.file_exists(file):
		var old = JSON.parse_string(FileAccess.get_file_as_string(file))
		if old is Dictionary and old.get("version")==1 and old.get("army") is Array and (old.army.size()>0 or old.get("draft",false) or old.get("graves",[]).size()>0) and old.get("difficulty") in LEVELS and int(old.get("cleared",-1)) in range(91 if old.get("ring_road",false) else 71):
			if old.army.all(func(u):return u is Dictionary and u.get("id") in g.roster):
				state = old
	if not state:
		fresh(true)
	elif state.get("draft",false) and not state.army and state.cleared==0 and not expanded():
		state.ring_road=true
		state.goal={20:40,40:60,70:90}.get(int(state.get("goal",20)),40)
		state.erase("road")
	if not state.has("relics"):
		state.relics = []
	for member in state.army:
		if not member.has("drills"):
			member.drills=[]
		if not member.has("hurt"):
			member.hurt=false
		if not member.has("scar"):
			member.scar=0
	g.speed = int(state.speed)
	refresh()

const RING=preload("res://ring_road.gd")
func expanded():return state.get("ring_road",false)
func full_length():return 90 if expanded() else 70
func stage_at(index):
	var source=data.stages[state.difficulty]
	return RING.stage(source,index) if expanded() else source[index]
# Additional battles grant more recruits and loot. Preserve the original
# late-game troop progression and the original ten chapters after the Gate.
func threat(index):
	if not expanded():return index
	return int(index/2) if index<40 else index-20

# How hardened the enemy is. The story keeps the slow count above; what a band has gathered after so many battles does not.
func pace(index):
	if not expanded():return index
	if index<10:return int(index/2)
	return int(lerpf(5,48,(index-10)/29.0) if index<40 else lerpf(48,72,(index-40)/49.0))

func fresh(ring=false):
	var before = state
	state = {version=1,army=[],relics=[],gold=data.gold,cleared=0,bought=0,difficulty="normal",sound=true,speed=1}
	state.draft = true
	chronicle.setup(self)
	chronicle.carry(before)
	state.ring_road=ring
	if ring:state.goal=40
	elif int(state.get("goal",70)) not in [20,40,70]:state.goal=70

const SIGNS = preload("res://signets.gd")

func refresh():
	if not state.has("signets"):SIGNS.reset(state)
	depot.setup(self)
	recruits.setup(self)
	company.setup(self)
	hoard.setup(self)
	journey.setup(self)
	stories.setup(self)
	annals.setup(self)
	feuds.setup(self)
	sites.setup(self)
	beacons.setup(self)
	lords.setup(self)
	realms.setup(self)
	scenes.setup(self)
	hosts.setup(self)
	destiny.setup(self)
	shade.setup(self)
	raids.setup(self)
	chronicle.setup(self)
	oaths.setup(self)
	fellows.setup(self)
	plays.r = self
	lessons.r = self
	memory.r = self
	sagas.r = self
	siege.r = self
	siege.g = g
	perks.r = self
	for m in state.army:
		depot.evolve(m)
	job = journey.job()
	map = battlefield(job.map)

func open_map():
	refresh()
	if state.get("spent",false):
		screen = "over"
		return
	screen = "finale" if state.cleared>=front.last() else "raid" if raids.met() and not state.loot else ("reward" if state.loot else ("perk" if perks.waiting()>=0 and not later else ("stop" if state.stop else ("route" if front.waiting() else "map"))))

func effect(id): return EFFECTS.get(id,hoard.effect(id))

func pay():
	return shade.gold(int(job.reward)+10*int("numenor_map" in state.relics)+10*int("palantir" in state.relics)+hoard.pay())

# Buttons under the result: left goes on, right returns to camp.
func after_battle(onward):
	var win = g.outcome=="승리"
	if active and (state.army.is_empty() or state.get("spent",false)):
		active = false
		fold()
		return
	if not win and field_count()==0:
		onward = false
	if state.cleared>=front.last() and win:
		active = false
		open_map()
	elif not onward:
		camp()
	elif win or retreat:
		active = false
		open_map()
	else:
		refresh()
		start()

func save():
	state.speed = g.speed
	if not VAULT.write(file,JSON.stringify(state)):
		alert = "저장 실패"

# Every battlefield, all seen from the front and a little above. Regions of one kind share a picture.
const GROUNDS = {
	"amon_sul":"court","gondolin":"court","mirkwood":"forest","black_gate":"gate","isengard":"gate",
	"angband":"grounds/basalt","gorgoroth":"grounds/basalt","barad_dur":"grounds/basalt",
	"helms_deep":"grounds/keep","hornburg":"grounds/keep","erebor":"grounds/keep",
	"minas_morgul":"grounds/crypt","orthanc":"grounds/crypt","dol_guldur":"grounds/crypt",
	"dale":"grounds/meadow","pelennor":"grounds/meadow","lothlorien":"grounds/autumn","erebor_hall":"grounds/vault"
}

# The shape of the ground of a battle on the road, known before it is chosen.
func plan_of(job):
	return "" if job.mission=="defense" or int(state.cleared)==0 else g.land.shape(job.map,"%s/%d/%s/%d"%[job.mission,job.n,job.get("twist",""),int(state.road.get("seed",0))])

func ground(arena):
	return "res://%s.png"%GROUNDS.get(arena,"grounds/meadow")

# Load only the active one. Boss trials have their own scenes.
func battlefield(arena):
	return COURT if GROUNDS.get(arena,"")=="court" else load(ground(arena))

func skirmish(player,enemy,challenge=-1):
	trial = challenge
	ended = -1
	fates = []
	faction = player
	opponent = enemy
	active = false
	g.suspend.desert()
	screen = "deploy"
	cart = g.ZERO
	var test = TRIALS.entry(self,trial) if trial>=0 else {}
	var arena = test.map if test else FACTIONS[player].map
	var sky = test.weather if test else ["clear","clear","rain","fog","snow"].pick_random()
	map = TRIALS.ground(trial) if test and trial<TRIALS.LIST.size() else battlefield(arena)
	var army = test.army if test else FACTIONS[player].army
	var rivals = test.enemy if test else FACTIONS[enemy].army
	g.team = [army[0],rivals[0]] if test else [FACTIONS[player].support, FACTIONS[enemy].support]
	var front = FRONT.duplicate()
	# Leave the air above the rider clear of the second health bar.
	if rivals[0]==g.GIANT.TYRANT:
		front[1] = Vector2i(12,1)
	g.land.build(hash(test.get("date",str(trial))) if trial>=TRIALS.LIST.size() and trial<sagas.FIRST else (890+trial if test else randi()),arena,ALLY+front,sky)
	g.units.clear()
	for i in maxi(army.size(),rivals.size()):
		for side in 2:
			var ids = rivals if side else army
			if i>=ids.size():
				continue
			var u = g.make_unit(ids[i],front[i] if side else ALLY[i])
			u.evil = side==1
			u.facing = -1 if u.evil else 1
			u.leader = i==0 and u.evil
			company.shape_any(u)
	if trial>=sagas.FIRST:
		sagas.settle_in()
	g.prepare()
	g.expect(g.units.map(func(u):return u.id)+(sagas.now().get("waves",[]).reduce(func(all,w):return all+w[2],[]) if trial>=sagas.FIRST else []))

# The page this battle was chosen from.
func lobby():
	return "fort_menu" if trial>=siege.FIRST else "saga_menu" if trial>=sagas.FIRST else ("factions" if trial>TRIALS.LIST.size() or trial<0 else "trial_menu")

func record_trial():
	g.suspend.clear()
	ended = g.clock+REJOICE
	mark = judge()
	prize = 0
	var won = g.outcome=="승리"
	g.sound(preload("res://victory.wav") if won else preload("res://defeat.wav"),-4)
	notes = []
	if trial>=siege.FIRST:
		state.legacy.forts = state.legacy.get("forts",{})
		state.legacy.forts[siege.fort.name] = maxi(siege.best(siege.fort.name),siege.wave-1)
		notes.append(["%d웨이브 방어   ·   최고 %d"%[siege.wave-1,siege.best(siege.fort.name)],won])
	elif trial>=sagas.FIRST:
		if won:
			sagas.record()
	elif won and trial>TRIALS.LIST.size():
		pass
	elif won and trial==TRIALS.LIST.size():
		chronicle.record_day(true)
	elif won:
		if not state.has("records"):
			state.records={}
		var key = TRIALS.LIST[trial].name
		state.records[key] = mini(g.cycle,int(state.records.get(key,g.cycle)))
	for name in chronicle.battle(won):
		notes.append(["업적   "+name,true])
	save()

func camp():
	g.suspend.clear()
	if state.get("spent",false):
		fold()
		return
	if state.army.is_empty() and not state.get("draft",false) and state.get("graves",[]):
		fold()
		return
	trial = -1
	faction = -1
	screen = "camp"
	g.showcase_index = -1
	g.side = -1
	g.auto = false
	active = false
	refresh()
	if state.get("draft",false):
		recruits.open()
		return
	save()
	g.sheets.ask(g.companies.names(state.army.map(func(m):return m.id)+job.ids+hoard.visitors()+lords.visitors(),g,false))

func limit_points():
	return int(data.limit+state.bought*data.step)+oaths.room()

func points():
	var total = 0
	for u in state.army:
		if u.field:
			total += depot.points(u)
	return total

func field_count():
	return state.army.filter(func(u):return u.field).size()

func family(id):
	for root in depot.db.evolution:
		var e=depot.db.evolution[root]
		if id==e.foot or id==e.get("mounted"):return root
	return {"dain_boar":"dain","azog_warg_rider":"azog"}.get(id,g.roster[id].unique)

func owns(id,except=-1):
	var key = family(id)
	for i in state.army.size():
		if i!=except and key and key==family(state.army[i].id):
			return true
	return false

# Whoever bears one of these rings may lead the servants of the dark.
func dark(): return "darkpact" in state.relics or "one_ring" in state.relics

# A hero who fell on this expedition is not for hire again, in any of his forms.
func slain(id):
	if not g.roster[id].hero:
		return false
	var key = family(id)
	return key in state.get("lost",[]) or state.get("graves",[]).any(func(m):return family(m.id)==key) or state.get("away",[]).any(func(a):return family(a.m.id)==key)

func enlist(id):
	var field = points()+g.roster[id].points<=limit_points() and field_count()<MAX_ARMY
	var drill = 0
	for r in data.reinforcements:
		if state.cleared>=r.cleared:
			drill = int(r.rank)
	state.army.append({id=id,field=field,xp=0,battles=0,drills=[],drill=drill,hurt=false,scar=0,x=-1,y=-1})
	company.r = self
	company.dress(state.army.back())
	fellows.r = self
	fellows.s = state
	fellows.number(state.army.back())

func drill_cost(member):
	return 60+member.drills.size()*40

func train(member,stat):
	if stat not in DRILLS or member.drills.count(stat)>=data.caps[DRILLS[stat]]:
		return
	var cost = drill_cost(member)
	if state.cleared==0:
		return
	if state.gold<cost:
		alert = "금화 부족"
		return
	state.gold-=cost
	member.drills.append(stat)
	save()

func expand():
	var cost = 45+25*state.bought
	if state.gold<cost:
		alert = "금화 부족"
		return
	state.gold-=cost
	state.bought+=1
	save()

func toggle(i):
	var u = state.army[i]
	if u.field and field_count()==1:
		alert = "최소 1명 출전"
	elif not u.field and (points()+depot.points(u)>limit_points() or field_count()>=MAX_ARMY):
		alert = "출전 한도 초과"
	else:
		u.field = not u.field
		u.x = -1
		save()

# ---- the band picks itself: most strength for the points, whole men before wounded, bonds and a mixed line
var picked = {} # what stood before, and what was chosen, so one more tap takes it back

func worth(m):
	var u = g.roster[m.id]
	var v = depot.points(m)+6.0+rank_of(m)*5+m.drills.size()*5+float(m.battles)*.2
	return v*(.6 if m.hurt else 1.0)*(1-.45*journey.scars(m)/maxf(1,float(m.get("full",1))))

# Two to four archers, a spear behind the line, one banner, and four of a people for their bond.
static func shape(bows,spears,flags):
	return 7*mini(bows,2)-6*maxi(0,bows-4)+4*mini(spears,2)+10*mini(flags,1)-12*maxi(0,flags-1)

static func bonded(n): return 4.0*n if n>=4 else 0.0

# [worth, points, bow, spear, banner, people]
func card_of(m):
	var u = g.roster[m.id]
	return [worth(m),depot.points(m),int(u.shootRange>0),int("spear" in u.traits or "pike" in u.traits),int("banner" in u.traits or u.weapon=="banner"),u.faction]

func band_worth(list):
	var sum = [0.0,0,0,0,0]
	var folk = {}
	for m in list:
		var c = card_of(m)
		for k in 5:
			sum[k] += c[k]
		folk[c[5]] = folk.get(c[5],0)+1
	var bond = 0.0
	for f in folk:
		bond += bonded(folk[f])
	return sum[0]+shape(sum[2],sum[3],sum[4])+bond

func captain():
	var now = state.army.filter(func(m):return m.field)
	if now and not now[0].hurt:
		return now[0]
	var fit = state.army.filter(func(m):return not m.hurt and depot.points(m)<=limit_points())
	if not fit:
		return now[0] if now else state.army[0]
	fit.sort_custom(func(a,b):return worth(a)+200*int(g.roster[a.id].hero)>worth(b)+200*int(g.roster[b.id].hero))
	return fit[0]

# Two recruits of a kind are equal but not the same man.
func among(m,list):
	return list.any(func(x):return is_same(x,m))

# Sought twice, from the captain alone and from the band as it stands, so the answer is never the weaker one.
func best_band():
	var first = captain()
	var fresh_ = improve([first])
	var now = state.army.filter(func(m):return m.field and not is_same(m,first))
	now.push_front(first)
	if now.size()>MAX_ARMY or now.reduce(func(sum,m):return sum+depot.points(m),0)>limit_points():
		return fresh_
	now = improve(now)
	return now if band_worth(now)>=band_worth(fresh_) else fresh_

func improve(start):
	var top = limit_points()
	var men = start+state.army.filter(func(m):return not among(m,start))
	var cards = men.map(card_of)
	var inside = range(start.size())
	var out = range(start.size(),men.size())
	var sum = [0,0,0] # archers, spears, banners
	var cost = 0
	var folk = {}
	var join = func(i,sign):
		for k in 3:
			sum[k] += sign*cards[i][k+2]
		folk[cards[i][5]] = folk.get(cards[i][5],0)+sign
	for i in inside:
		join.call(i,1)
		cost += cards[i][1]
	# What taking some in and sending one away would change.
	var gain = func(ins,gone):
		var v = 0.0
		var s = sum.duplicate()
		var moved = {}
		for i in ins:
			var c = cards[i]
			v += c[0]
			for k in 3:
				s[k] += c[k+2]
			moved[c[5]] = moved.get(c[5],0)+1
		if gone:
			var c = cards[gone]
			v -= c[0]
			for k in 3:
				s[k] -= c[k+2]
			moved[c[5]] = moved.get(c[5],0)-1
		for f in moved:
			var n = folk.get(f,0)
			v += bonded(n+moved[f])-bonded(n)
		return v+shape(s[0],s[1],s[2])-shape(sum[0],sum[1],sum[2])
	# Every addition or exchange that makes the band better, the best one first, until none does.
	for turn in 80:
		var most = .01
		var pick = []
		for i in out:
			var full = inside.size()>=MAX_ARMY
			for gone in inside: # the captain's own place stands for "nobody leaves"
				if gone==0 and full or cost+cards[i][1]-(cards[gone][1] if gone else 0)>top:
					continue
				var v = gain.call([i],gone)
				if v>most:
					most = v
					pick = [[i],gone]
		if not pick and inside.size()<MAX_ARMY:
			# One dear fighter may give way to two cheaper ones.
			for gone in inside.slice(1):
				var room = top-cost+cards[gone][1]
				var free = out.filter(func(i):return cards[i][1]<=room)
				for a in free.size():
					for b in range(a+1,free.size()):
						if cards[free[a]][1]+cards[free[b]][1]<=room:
							var v = gain.call([free[a],free[b]],gone)
							if v>most:
								most = v
								pick = [[free[a],free[b]],gone]
		if not pick:
			break
		for i in pick[0]:
			join.call(i,1)
			cost += cards[i][1]
			inside.append(i)
			out.erase(i)
		if pick[1]:
			join.call(pick[1],-1)
			cost -= cards[pick[1]][1]
			inside.erase(pick[1])
			out.append(pick[1])
	return inside.map(func(i):return men[i])

func can_undo_pick():
	return not picked.is_empty() and picked.army.size()==state.army.size() and range(state.army.size()).all(func(i):return state.army[i]==picked.army[i] and state.army[i].field==(state.army[i] in picked.now))

func auto_pick():
	if state.army.is_empty(): # nobody left to choose from
		return
	if can_undo_pick():
		for m in state.army:
			m.field = among(m,picked.was)
		state.army.assign(picked.order)
		picked = {}
		save()
		return
	var was = state.army.filter(func(m):return m.field)
	var order = state.army.duplicate()
	var now = best_band()
	if now.size()==was.size() and is_same(was[0],now[0]) and was.all(func(m):return among(m,now)):
		alert = "최적 편성"
		return
	for m in state.army:
		if among(m,now)!=m.field:
			m.x = -1
		m.field = among(m,now)
	# The first in line commands.
	var lead = state.army.find_custom(func(m):return m.field)
	if not is_same(state.army[lead],now[0]):
		state.army.remove_at(state.army.find_custom(func(m):return is_same(m,now[0])))
		state.army.insert(lead,now[0])
	picked = {was=was,now=now,order=order,army=state.army.duplicate()}
	save()

func rank_of(member):
	if g.roster[member.id].hero:
		return 0
	var rank = int(member.drill)
	for v in data.veterancy:
		if member.xp>=v.xp and member.battles>=v.battles:
			rank = maxi(rank,v.rank)
	return rank

# What he still needs for the next step: [name, experience, needed, battles, needed]. Nothing at the top.
func climb(member):
	var rank = rank_of(member)
	if g.roster[member.id].hero or rank>=data.veterancy.size():
		return []
	var v = data.veterancy[rank]
	return [v.name,int(member.xp),int(v.xp),int(member.battles),int(v.battles)]
# How far along he is, 0 to 1.
func climbed(member):
	var e = climb(member)
	if not e:
		return 1.0
	var v = data.veterancy[rank_of(member)-1] if rank_of(member) else {xp=0,battles=0}
	return clampf(minf((e[1]-v.xp)/maxf(1,e[2]-v.xp),(e[3]-v.battles)/maxf(1,e[4]-v.battles)),0,1)

func can_promote(member):
	var e = depot.promotion(member)
	return not e.is_empty() and member.xp>=e.xp and member.battles>=e.battles

const RIDES = ["witchking_foot","witchking_foot_mace","witchking_mounted","witchking_mounted_sheet","witchking_fellbeast"]
const RIDE_NAMES = ["도보","투구","기마","화염 기마","펠비스트"]

func remount(i,id):
	depot.switch_mount(state.army[i],id)

func change(i,id):
	depot.promote(state.army[i],id)

func enemy_line():
	var line = job.ids.duplicate()
	var leaders = job.bossAll if job.boss else []
	if job.mission=="commander" and not leaders:
		# Every captain of the host has to fall.
		leaders = job.ids.filter(func(id):return g.roster[id].hero)
		if not leaders:
			leaders = ["uruk_captain" if job.n>8 else "orc_captain"]
	for id in leaders:
		line.erase(id)
	line = leaders+line
	return {ids=line,leaders=leaders}

func stagger_wings():
	return job.boss=="mouth_of_sauron" and state.difficulty in ["easy","normal"] and job.bossAll.size()>3

func start():
	formations.clear()
	trial = -1
	if state.cleared>=front.last() or not field_count():
		return
	if points()>limit_points():
		alert = "편성 한도 초과"
		return
	if journey.at_stop() and not raids.fighting():
		journey.advance()
	state.stop = {}
	refresh()
	g.suspend.clear()
	retreat = false
	active = true
	plays.begin()
	faction = -1
	g.team = ["boromir","orc_captain"]
	screen = "deploy"
	progress = 0
	rescued = false
	last_reward = 0
	cart = Vector2i(2,5)
	cart_departed = -10.0
	marked = []
	warning = []
	blast = {}
	boss = null
	rage = 0
	goal_met = false
	notes = []
	company.open()
	match job.mission:
		"hold": marked = [Vector2i(8,5)]
		"rescue": marked = [Vector2i(11,5)]
		"purge": marked = [Vector2i(12,2),Vector2i(12,8)]
		"scouting": marked = [Vector2i(8,1),Vector2i(9,9),Vector2i(13,5),Vector2i(15,8)]
		"escort": marked = [cart]
		"breakthrough":
			for y in g.BOARD.y:
				marked.append(Vector2i(16,y))
	var walled = job.mission=="defense"
	var keep = ALLY+FRONT+marked
	if walled:
		keep += siege.ground_of()
	for y in g.BOARD.y:
		keep.append(Vector2i(16,y))
	if job.mission=="escort":
		for x in range(2,17):
			keep.append(Vector2i(x,5))
	g.land.build("%s/%d/%s"%[job.mission,job.n,job.get("twist","")],job.map,keep,"clear" if "phial" in state.relics and job.modifier in ["fog","dark","eclipse"] else job.modifier,"" if walled else plan_of(job))
	if walled:
		siege.fort = null
		siege.gate_max = 12
		siege.supply = 8+journey.chapter()
		siege.raise(job.map)
		siege.stock = {}
		for kind in state.devices:
			var k = "oil" if kind=="barrel" else kind
			siege.stock[k] = siege.stock.get(k,0)+1
	allies = state.army.filter(func(u):return u.field)
	var occupied = []
	var cells = []
	var more = g.cells.filter(func(c):return c.x<=5 and c not in ALLY and c not in g.land.blocks and c not in g.land.pits and c not in g.land.fires and c not in marked and c!=cart) # beyond the first twelve
	var shy = func(c):return absi(c.x-3)*2+absi(c.y-6)+30*int(g.pos(c).y<340 and g.pos(c).x<460) # not where the words stand
	more.sort_custom(func(a,b):return shy.call(a)<shy.call(b))
	for m in allies:
		var c = Vector2i(m.x,m.y)
		if c not in g.cells or c.x>5 or c in occupied or c==cart or c in g.land.blocks:
			c = g.ZERO
		else:
			occupied.append(c)
		cells.append(c)
	for i in allies.size():
		if cells[i]==g.ZERO:
			for c in ALLY+more:
				if c not in occupied and c not in g.land.blocks and c not in g.land.pits:
					cells[i]=c
					occupied.append(c)
					break
	var roster = enemy_line()
	var leaders = roster.leaders
	pending = roster.ids
	var rival = job.get("rival")
	if rival:
		pending.insert(mini(1+leaders.size(),pending.size()),"rival")
	strength = [allies.size(),pending.size()]
	if walled:
		siege.waves = siege.split(pending)
		pending = []
	g.units.clear()
	var opening = 3 if job.get("nine",false) else front.line()
	var extra = g.cells.filter(func(c):return c.x>=11 and c.x<=15 and c not in FRONT and c not in g.land.blocks and c not in g.land.pits and c not in g.land.fires and c not in marked)
	extra.sort_custom(func(a,b):return hash([a.x,a.y,job.n])<hash([b.x,b.y,job.n])) # spread, and the same each time
	var rows = FRONT+extra
	# The Mouth, the troll and a single wing lead. Other riders arrive
	# separately on the next two rounds. Preserve the full enemy queue.
	var wings = stagger_wings()
	if wings:opening = mini(opening,3)
	job.wings = wings
	job.waiting_chiefs = maxi(0,leaders.size()-opening)
	for i in maxi(allies.size(),mini(opening,pending.size())):
		if i<allies.size():
			field_member(allies[i],cells[i])
		if i<opening and pending:
			var enemy = muster(rows[i])
			enemy.leader = i<leaders.size()
			if i==0 and job.boss:
				boss = enemy
				# Eighteen wounds outlast any squad of twelve on this small board.
				# Lesser lords hold out longer, and no single blow ends the fight.
				boss.w = clampi(int(boss.w),5+journey.chapter()/(2 if expanded() and state.difficulty!="easy" else 3),11 if state.cleared>=full_length()-1 else maxi(9,5+journey.chapter()/2 if expanded() else 9))+4*mini(2,int(state.tour))+EDGE[state.difficulty].lord+oaths.lord()+int(lords.table(job.boss).get("wounds",0))
				# His wounds were measured against twelve. Whoever brings more has to strike more often.
				if expanded() and state.difficulty!="easy" and state.cleared<40 and not job.get("nine",false):
					boss.w = maxi(4,int(boss.w)+clampi((allies.size()-12)/2,0,6)-roundi(4*journey.worn()))
				boss.stout = 3
				if boss.d>=8:
					boss.d -= 1
				boss.a = mini(5,int(boss.a))+2*mini(2,int(state.tour))
				boss.d += mini(2,int(state.tour))
				boss.hp = boss.w
	# Captains with a price on their heads stand behind their men and do not fall to one blow.
	if job.mission=="commander" and not job.boss:
		var rear = [Vector2i(15,6),Vector2i(14,4),Vector2i(14,9)]
		for u in g.units.filter(func(v):return v.evil and v.leader):
			u.w += 2
			u.hp = int(u.w)
			for c in rear:
				var other = g.occupant(c)
				if c in g.cells and c not in g.land.blocks and (not other or not other.leader):
					if other:
						other.cell = u.cell
					u.cell = c
					rear.erase(c)
					break
	# Lords on foot command from behind their line.
	if boss and boss.mm<60:
		for c in [Vector2i(14,4),Vector2i(13,7),Vector2i(12,4)]:
			var guard = g.occupant(c)
			if guard and not guard.leader:
				guard.cell = boss.cell
				boss.cell = c
				break
	headroom()
	if "cart" in state.relics and int(state.cleared)%3==2:
		for c in ALLY:
			if not g.occupant(c) and c not in g.land.blocks:
				var eagle = g.make_unit("great_eagle" if "great_eagle" in g.roster else "gwaihir",c)
				eagle.evil = false
				eagle.guest = true
				eagle.member = {tactic="free"}
				break
	beacons.deploy()
	front.open()
	lords.ready()
	sites.lay()
	realms.lay()
	scenes.lay()
	hosts.lay()
	depot.deploy()
	if walled:
		siege.arrange(g.units.duplicate())
	g.prepare()
	g.feats.open()
	if walled:
		siege.prepare()
	g.spirit[0] += g.units.filter(func(u):return "zeal" in u.perks).size()
	var evolving = ["beorn_bear"] if allies.any(func(m):return m.id in ["beorn","grimbeorn"]) else [] # who may change on the field
	evolving += g.units.filter(func(u):return not u.evil and g.steeds.rides(u)).map(func(u):return g.steeds.foot(u.id)) # or be thrown
	g.expect(g.units.map(func(u):return u.id)+job.ids+evolving)
	save()

# Whoever would stand with his head under the turn strip changes places with a smaller one further down.
func headroom():
	var tall = func(u):return g.HEIGHTS[u.art]*g.size_of(u) if u.art>=0 else 0.0
	var over = func(u,c):return g.pos(c).y-tall.call(u)<96
	for u in g.units.filter(func(v):return v.evil and v.hp>0):
		if not over.call(u,u.cell):
			continue
		var below = g.units.filter(func(v):return v.evil and v.cell.y>u.cell.y and not over.call(u,v.cell) and not over.call(v,u.cell) and tall.call(v)<150)
		below.sort_custom(func(a,b):return a.cell.y>b.cell.y)
		if below:
			var c = u.cell
			u.cell = below[0].cell
			below[0].cell = c

# The last column the player may set his fighters on.
func edge(): return siege.LINE if siege.on else 5

# A stronghold held for as many waves as it stands.
func hold_fort(i):
	g.suspend.desert()
	var e = siege.FORTS[i]
	trial = siege.FIRST+i
	faction = 0
	active = false
	ended = -1
	fates = []
	notes = []
	cart = g.ZERO
	pending = []
	map = battlefield(e.map)
	g.team = [e.army[0],e.foe.boss[0]]
	g.land.build("fort"+e.name,e.map,siege.ground_of(),e.weather)
	siege.fort = e
	siege.gate_max = 14
	siege.supply = 12
	siege.stock = {}
	siege.waves = []
	siege.raise(e.map)
	g.units.clear()
	for id in e.army:
		var u = g.make_unit(id,g.ZERO)
		u.evil = false
		u.facing = 1
		company.shape_any(u)
	siege.arrange(g.units.duplicate())
	g.prepare()
	siege.prepare()

# One of the band takes the field with everything he has earned and carries.
func field_member(m,c):
	var u = g.make_unit(m.id,c)
	u.member = m
	company.dress(m)
	if m.has("livery") and g.RANKS.eligible(m.id,u):
		u.livery = posmod(int(m.livery),g.RANKS.CUTS.size())
	u.name = company.called(m)
	m.erase("auto") # older saves kept a lasting switch
	u.evil = false
	u.facing = 1
	u.rank = rank_of(u.member)
	for stat in u.member.drills:
		u[stat]+=1
	u.relics = state.relics
	company.outfit(u,u.member)
	perks.apply(u,u.member)
	company.bind(u,allies)
	u.coat = depot.appearance(u.member,u.id)
	if u.coat:
		g.sheets.ask([u.coat])
	company.add(u,{f=int(state.grit),courage=int(state.grit),d=int(state.grit>1)})
	if "crown_west" in state.relics:
		u.courage += 1
	if u.hero:
		u.t += EDGE[state.difficulty].fate
	if "second_breakfast" in state.relics:
		u.t += 1
	if "warbanner" in state.relics and u.hero:
		u.edge += 1
	if "silmaril" in state.relics and u.hero:
		u.m += 1
		u.will += 1
		u.t += 1
	for b in state.next:
		if b.side=="good":
			company.add(u,{b.stat:int(b.n)})
	if u.member.hurt:
		u.f = maxi(1,u.f-1)
	if "banner" in state.relics and "gondor" in u.faction and not u.hero:
		u.d += 1
	if "mithril" in state.relics and u.hero:
		u.w += 1
	if active:
		SIGNS.friend(g,state,u)
		shade.friend(u)
	hoard.friend(u)
	front.friend(u)
	oaths.friend(u)
	fellows.friend(u,m)
	u.hp = int(u.w)
	if "eagle_feather" in state.relics:
		u.budget += 1
	if "quiver" in state.relics and u.bow:
		u.reach += 1
	if "horseshoe" in state.relics and "mounted" in u.traits:
		u.budget+=1
	if u.bow and "elven_feather" in state.relics:
		u.shootValue = maxi(2,u.shootValue-1)
	if u.rank>=2:
		u.d+=1
		u.f+=1
	if u.rank>=3:
		u.w+=1
		u.hp+=1
		u.a+=int(not u.bow or u.get("javelin",false))
	if u.rank>=4:
		u.s+=1
		u.t+=1
	if u.rank>=5:
		u.f+=1
		u.w+=1
		u.hp+=1
		u.calm+=1
	u.hp = maxi(1,int(u.w)-int(m.get("scar",0))) # he comes as he left the last field
	g.valor.caps(u)
	return u

const DOORS = [5,1,9,3,7,0,10,2,8,4,6]

# Where the next wave will step onto the field. A tile somebody stands on stays shut.
func arrivals():
	var out = []
	var room = front.line()-alive(true).size()
	if job.get("nine",false):
		# Count the queue, not living foes or elapsed rounds. A delayed
		# western company must finish before anyone enters from the north.
		var north=pending.size()<=RING.THIRD.size()
		var count=pending.size() if north else pending.size()-RING.THIRD.size()
		return RING.flank(g,north,mini(room,count))
	if job.get("wings",false) and job.get("waiting_chiefs",0)>0:room = mini(room,1)
	for y in DOORS:
		if out.size()>=mini(room,pending.size()):
			break
		if not g.occupant(Vector2i(16,y)):
			out.append(Vector2i(16,y))
	return out

# The next enemy in line, or a returning rival.
func muster(c):
	var id = pending.pop_front()
	var e = job.get("rival") if id=="rival" else null
	var u = g.make_unit(e.id if e else id,c)
	u.evil = true
	u.facing = -1
	company.shape_any(u)
	# Veterans fill the ranks as the road goes on.
	var tier = maxi(0,pace(int(state.cleared))/(9 if expanded() and state.difficulty!="easy" else 11)+mini(EDGE[state.difficulty].tier,1+int(state.cleared)/4))
	var tour = mini(3,int(state.tour))
	if not u.hero and u.mm<60:
		u.f += int(tier>=1)+int(tier>=3)+2*tour
		u.courage += int(tier>=2)
		u.d += int(tier>=2)+tour
		u.s += int(tier>=4)+tour
		# Ours are drilled along the way; so are theirs.
		u.w += int(tier>=2)+int(tier>=5)+tour
		u.a += int(tier>=3)+int(tier>=6)+tour
		u.hp = int(u.w)
		var grit = int(job.get("mettle",0)) if u.points<=40 else 0
		if grit:
			u.f += int(grit>=1)
			u.d += int(grit>=2)
			u.w += int(grit>=3)
			u.a += int(grit>=4)
			u.s += int(grit>=5)
			u.hp = int(u.w)
	elif u.hero:
		u.m = maxi(int(u.m),1)+int(tier>=2) # no captain comes without a point of Might
		u.f += int(tier>=4)+tour
		u.d += tour
		u.a += tour
		u.w += int(tier>=2)+int(tier>=5)+2*tour
		u.hp = int(u.w)
		g.valor.caps(u)
	elif tour:
		u.f += tour
		u.w += 2*tour
		u.hp = int(u.w)
	if job.get("nine",false):u.name="나즈굴"
	if job.get("nine",false) and pending.size()<RING.NINE.size()-1:
		# Dawn breaks their hold on the hill. Use one-wound shadows on
		# the first journey rather than nine full hero profiles at stage 5.
		u.w=1+tour
		u.hp=u.w
		u.a=1+tour
		u.f=4+tour
		u.d=4+tour
		u.m=0
		u.t=0
	if e:
		company.toughen(u,e)
	if "palantir" in state.relics:
		u.foul += int(u.bow)
	for b in state.next:
		if b.side=="evil":
			company.add(u,{b.stat:int(b.n)})
	hoard.enemy(u)
	front.enemy(u)
	if job.has("host"):
		hosts.dress([u])
	if active:
		shade.foe(u)
	oaths.enemy(u)
	if active and state.signets.burden in SIGNS.FOES:
		u[state.signets.burden] += 1
	return u

func order(u):
	return u.member.get("tactic","free") if u.has("member") else "free"

func broken(evil):
	if siege.on:
		return siege.broken(evil)
	var left = alive(evil).size()+(pending.size() if evil else 0)
	return left*(3 if evil else 2)<=strength[int(evil)]

func felled(killer,victim,res):
	company.felled(killer,victim,res)
	fellows.felled(killer,victim)
	hoard.felled(killer,victim,res)
	g.feats.felled(killer,victim)
	plays.felled(killer,victim,res)
	if victim.evil and victim.hero and not killer.evil and company.escape(victim,killer):
		victim.fled = true
		g.say(victim,"도주",g.GOLD)
	elif victim.has("rival") and victim.evil:
		notes.append(["숙적 처치  +%d 금화"%(25*int(victim.rival.level)),true])

# Dropping a fighter on another during deployment trades their places.
func swap(u,c):
	if c not in g.cells or c.x>edge() or c==cart or c in g.land.blocks or c==u.cell or siege.on and (siege.works.has(c) or siege.toll(c,u)>9 if c in siege.walls else siege.works.has(c)):
		return
	var other = g.occupant(c)
	if other:
		if other.evil:
			return
		other.cell = u.cell
	formations.selected = -1
	u.cell = c
	g.sound(preload("res://base_contact.wav"),-6)

func place(c):
	if c not in g.cells or c.x>edge() or c==cart or c in g.land.blocks or siege.on and siege.works.has(c):
		return
	var unit = g.occupant(c)
	if unit:
		g.current = unit
	elif not siege.on or c not in siege.walls or siege.toll(c,g.current)<9:
		g.current.cell = c
		formations.selected = -1

func starts_auto():
	var mode = int(state.get("auto_start",0))
	return active and (mode==2 or mode==1 and not job.get("boss") and not job.get("elite",false))

func fight():
	# Apply once on deployment. A manual override survives later siege waves.
	if active and not g.raiding() and (not siege.on or siege.wave==1) and int(state.get("auto_start",0))!=0:
		g.auto = starts_auto()
	if siege.on:
		if active and siege.wave==1:
			depot.begin()
			depot.traps = []
		siege.march()
		save()
		return
	g.omens.lots(true)
	if active:depot.begin()
	for u in g.units:
		if active and not u.evil:
			u.member.x = u.cell.x
			u.member.y = u.cell.y
	g.index = 0
	screen = ""
	if g.raiding():
		g.raid.launch(g)
		save()
		return
	front.strike_first()
	if active and boss:
		lords.threaten(alive(false))
	hoard.open()
	company.eager()
	stories.arrive()
	feuds.open()
	g.begin()
	g.foley.muster()
	curtain = g.clock
	if active and boss and g.is_processing():
		g.arrival.start(g)
	save()

func finish(win,withdrew=false):
	if g.outcome:
		return
	g.suspend.clear()
	later = false
	if siege.on:
		for kind in siege.stock:
			for i in siege.stock[kind]:
				state.devices.append(kind)
	g.outcome = "승리" if win else "패배"
	ended = g.clock+(REJOICE if win else .45)
	mark = judge() if win else ""
	prize = 0
	g.sound(preload("res://victory.wav") if win else preload("res://defeat.wav"),-4)
	dead_now = []
	fates = []
	if active:
		state.watch.escort = ""
		toll(not win and not withdrew)
		fellows.settle()
	if win:
		var xp = data.experience
		for u in g.units:
			if u.evil or u.get("guest",false):
				continue
			var stood = rank_of(u.member)
			u.member.battles+=1
			u.member.xp+=xp.participation+2*int("red_book" in state.relics)+(xp.survival if u.hp>0 else 0)+mini(u.kills*xp.kill,xp.killCapPerBattle)
			if "banner" in state.signets.held:u.member.xp += 2
			if u.hp>0 and rank_of(u.member)>stood:
				notes.push_front(["%s  %s 진급"%[company.called(u.member),data.veterancy[rank_of(u.member)-1].name],true])
				if not g.foley.waiting.any(func(w):return w[1]=="promote"):
					g.foley.later(1.9,"promote",-6)
		last_reward = pay()
		if "coin" in state.signets.held:last_reward += 15
		goal_met = job.get("goal","") and company.met(job.goal)
		if goal_met:
			last_reward += company.GOALS[job.goal][1]
		mark = judge()
		prize = PRIZE[mark]
		last_reward += prize
		state.gold+=last_reward
		for n in company.reflect():
			notes.append(["%s  %s"%[n[0].name,n[1]],n[2]])
		state.next = []
		state.guests = []
		for u in g.units:
			if u.evil and u.hp>0 and u.has("rival"):
				company.fled.append(u.rival)
		state.rivals.append_array(company.fled)
		journey.won()
		hoard.won()
		sites.won()
		beacons.won()
		if job.boss:
			chronicle.act_cleared()
	else:
		state.slips = int(state.get("slips",0))+1
		if active: # what the army sends to fill the gaps
			last_reward = int(pay()*.4)
			state.gold += last_reward
		retreat = journey.lost()
	if active:
		annals.battle(win,dead_now)
		front.note(win)
	if active:
		destiny.march(win)
	for name in chronicle.battle(win):
		notes.push_front(["업적   "+name,true])
	for u in g.units:
		if u.evil or u.get("guest",false):continue
		var m=u.member
		if active and not among(m,state.army):continue
		depot.evolve(m)
		if u.hp<=0 and not u.fled and m.id in depot.db.mounts and not g.roster[m.id].hero:
			m.entry_points=depot.points(m)
			u.safe = true
			m.lost_mount=m.id
			m.id=depot.db.mounts[m.id].foot
			m.x=-1
			notes.append([g.roster[m.id].name+" 낙마",false])
	save()

# Who is still standing, how soon it was over, whether the captain and the heroes live and the extra task was done.
const LAST = 7 # rounds to hold out
const PATIENT = ["hold","rescue","survive","escort"]

# Whoever lies on the field is dead. A rider loses his horse instead, a bandage or a relic may keep a man.
# Only a defeated force has a rear guard. One rescue per stage and tour,
# including when the road is replayed after losing the chapter.
func rescue_key():
	return "%d/%d"%[int(state.get("tour",0)),int(state.cleared)]

const SAVED = {"easy":.5,"normal":.4,"hard":.3,"despair":.2}
func rescue_limit():
	if rescue_key() in state.get("evacuated",[]):return 0
	var few = {"easy":4,"normal":3}.get(state.difficulty,0)
	# Three out of twelve were a quarter of the band. On the Ring's road it grows to twenty and more.
	return maxi(few,int(field_count()*SAVED[state.difficulty])) if expanded() else few

func toll(defeated=false):
	var fallen = g.units.filter(func(u):return not u.evil and u.hp<=0 and not u.fled and not u.get("guest",false) and u.has("member") and among(u.member,state.army))
	fallen.sort_custom(func(a,b):return worth(a.member)>worth(b.member))
	var dead = []
	var evacuated = []
	var capacity = rescue_limit() if defeated and fallen.size()>=4 and not alive(false) else 0
	for u in fallen:
		var m = u.member
		if u.safe or m.id in depot.db.mounts and not g.roster[m.id].hero:
			continue
		if "elessar" in state.relics and int(state.get("elessar",-1))!=int(state.cleared)/5:
			state.elessar = int(state.cleared)/5
			u.safe = true
			notes.append(["%s  생환  ·  엘렛사르"%u.name,true])
			continue
		var luck = randi_range(1,6) if u.hero and "miruvor" in state.relics else 0
		if luck:
			fates.append({id=m.id,name=company.called(m).split("(")[0],coat=u.get("coat",""),people=u.faction,need=4,roll=luck,won=luck>=4,word="미루보르"})
		if luck>=4:
			u.safe = true
			notes.append(["%s  생환  ·  미루보르"%u.name,true])
			continue
		if evacuated.size()<capacity:
			u.safe = true
			m.hurt = true
			evacuated.append(u.name.split("(")[0])
			continue
		m.full = int(u.w)
		m.by = str(u.get("slayer",""))
		dead.append(u.name)
		dead_now.append([company.called(m).split("(")[0],(g.roster[m.id].name+".  " if m.get("call","") else "")+("%s에게 쓰러지다."%m.by if m.by else "돌아오지 못하다.")+("  처치 %d"%int(m.get("kills",0)) if int(m.get("kills",0)) else ""),m.id])
		journey.bury(m)
	if evacuated:
		if not state.has("evacuated"):state.evacuated = []
		state.evacuated.append(rescue_key())
		# Let a shattered band replace its losses even if this stop sold out.
		state.erase("market_units")
		notes.push_front(["야전 구조  %d명  ·  야영지에서 치료"%evacuated.size(),true])
		annals.add("야전 구조",", ".join(evacuated)+" 생환","loss",[])
	if dead:
		var count = {}
		for n in dead:
			count[n] = count.get(n,0)+1
		notes.append(["전사   "+"  ·  ".join(count.keys().map(func(n):return n+(" ×%d"%count[n] if count[n]>1 else ""))),false])

# Leaving the field: the living come home, the fallen do not.
func withdraw():
	if active and not g.outcome:
		finish(false,true)

# Nobody left. With coin enough a new band is raised, otherwise the road ends here.
const LEVY = 120

# If the last company is gone, a chapter retry is still worth something.
# Existing solvent bands can keep their place and hire normally.
func can_rally():
	return not state.army and state.get("graves",[]).size()>0 and not state.get("spent",false) and state.gold<LEVY and front.tries()>0 and not state.get("draft",false)

func muster_terms():
	var n = journey.chapter()
	var line = mini(9,5+n) if state.difficulty in ["easy","normal"] else 4+n/4
	return [maxi(line,journey.reserve()),90+30*n,110+mini(90,n*10)]

func rally(plan):
	if screen!="rally" or not can_rally() or plan not in ["line","captain"]:return false
	var terms = muster_terms()
	# Retreat exactly once through the usual path (chapter reset, grit, costs).
	state.morale = 1
	notes = []
	journey.lose_flag(plan)
	state.erase("market_units")
	state.draft = plan=="captain"
	var words = "예비병 %d명 합류"%terms[0] if plan=="line" else "새 대장의 군자금 +%d금"%terms[2]
	annals.add("다시 세운 깃발",words+"  ·  남은 재도전 %d회"%front.tries())
	camp()
	save()
	return true

func fold():
	if state.gold>=LEVY and not state.get("spent",false):
		state.draft = true
		state.erase("market_units")
		alert = "부대 전멸"
		camp()
	else:
		active = false
		g.suspend.clear()
		screen = "rally" if can_rally() else "over"

func judge():
	var men = g.units.filter(func(u):return not u.evil and not u.get("guest",false))
	if not men:
		return "C"
	var score = 45.0*men.filter(func(u):return u.hp>0).size()/men.size()
	score += 15 if men.all(func(u):return u.hp>0 or not u.hero and not u.leader) else 0
	var slow = siege.on or sagas.now() or active and job.get("mission","") in PATIENT
	score += 25 if slow else clampi(25-5*(g.cycle-5),0,25)
	score += 15 if not active or not job.get("goal","") or company.met(job.goal) else 0
	return "S" if score>=90 else ("A" if score>=74 else ("B" if score>=54 else "C"))

func heal_cost():
	return journey.injured().reduce(func(sum,m):return sum+journey.bill(m),0)

func heal_all():
	# Short of gold, the worst wounded come first and the rest wait.
	var done = 0
	var list = journey.injured()
	list.sort_custom(func(a,b):return int(a.field)*100+journey.bill(a)>int(b.field)*100+journey.bill(b))
	for m in list:
		if state.gold>=journey.bill(m):
			state.gold -= journey.bill(m)
			m.hurt = false
			m.scar = 0
			done += 1
	if not done:
		alert = "금화 부족"
		return
	save()

func alive(evil):
	return g.units.filter(func(u):return u.hp>0 and u.evil==evil)

func near(group,c):
	return group.reduce(func(n,u):return n+(maxi(1,g.profile.top("mass",u)) if g.RULES.distance(u.cell,c)<=1 else 0),0)

# Only eleven hexes form the eastern edge. Big parties must be able to
# relieve the first rank and run a second wave through the same gap.
func crossed(line):
	return line.filter(func(u):return u.get("crossed",false) or u.cell.x==g.BOARD.x-1).size()

func quota(line):
	return mini(ceili(strength[0]*.5),line.size())

func cross(line):
	for u in line:
		if u.cell.x!=g.BOARD.x-1 or u.get("crossed",false):continue
		u.crossed = true
		g.memo.clear()
		g.say(u,"돌파",g.GOLD)
		g.glow.at_cell(g.glow.BLESS,u.cell,.64)
	if crossed(line)>=quota(line):finish(true)

func check():
	if siege.on:
		siege.check()
		return
	var good = alive(false)
	var bad = alive(true)
	if not good:
		finish(false)
	elif not pending and not bad:
		finish(true)
	elif job.mission=="commander" and not job.get("waiting_chiefs",0) and not bad.any(func(u):return u.leader):
		finish(true)
	elif job.mission in ["scouting","purge"]:
		for u in good:
			marked.erase(u.cell)
		if not marked:
			finish(true)
	elif boss and boss.hp>0 and boss.w>=3 and rage<2 and boss.hp*3<=boss.w*(2-rage):
		lords.rage()
	elif job.mission=="breakthrough":
		cross(good)

# Project a move without changing occupancy, orders or the saved battle.
func control(preview=false):
	var c = marked[0]
	var ours = near(alive(false),c)
	var theirs = near(alive(true),c)
	var moving = preview and screen=="" and g.playable() and not g.target and not g.route.is_empty()
	if moving:
		var entering = int(g.RULES.distance(g.route.back(),c)<=1)-int(g.RULES.distance(g.current.cell,c)<=1)
		ours += entering*maxi(1,g.profile.top("mass",g.current))
	var change = 0
	match job.mission:
		"escort":
			if ours and not theirs:change = mini(16-cart.x,3 if ours>1 else 2)
		"hold": change = 1 if ours>theirs else -mini(progress,1)
		"rescue": change = int(rescued or (ours>0 and theirs==0))
	return {ours=ours,theirs=theirs,change=change,preview=moving}

func signal_progress(delta):
	var tile = marked[0]
	var label = "거점 +1" if delta>0 else "거점 -1"
	if job.mission=="rescue":label = "엄호 +1" if rescued else "포로 구출"
	g.floats.append({unit=null,cell=tile,text=label,color=g.BLUE if delta>0 else g.RED,at=g.clock,row=0})
	g.glow.at_cell(g.glow.BLESS if delta>0 else g.glow.SMOKE,tile,.82)
	g.foley.play("seal" if delta>0 else "rattle",-14,1.10 if delta>0 else .76)

func round_end():
	check()
	if g.halted():
		return
	if active:beacons.expire()
	fellows.round_end()
	var good = alive(false)
	match job.mission:
		"hold","rescue":
			var delta = control().change
			progress += delta
			if delta:signal_progress(delta)
			if job.mission=="rescue" and delta:rescued = true
			if progress>=3:
				finish(true)
		"survive":
			if g.cycle>=LAST:
				finish(true)
		"escort":
			var advance = control().change
			if advance:
				cart_from = cart
				cart_departed = g.clock
				g.foley.play("wood",-19,.74)
				g.foley.later(.21/clampf(g.speed,1,2),"soil",-16,.78)
				cart.x += advance
				marked = [cart]
				if cart.x>=16:
					finish(true)
	if g.outcome:
		return
	var patient = good[0]
	for u in good:
		u.ward_used = false
		if u.w-u.hp>patient.w-patient.hp:
			patient=u
	if "vilya" in state.relics:
		for u in good:
			if u.hero and u.will<u.will0:
				u.will += 1
	if "narya" in state.relics and patient.hp<patient.w:
		patient.hp+=1
	if siege.on:
		siege.round_end()
		return
	realms.round_end()
	if boss and boss.hp>0:
		lords.round()
		if g.outcome:
			return
	# Reinforcements replace losses. Append only at round boundaries.
	var encircling=job.get("nine",false)
	var north=encircling and pending.size()<=RING.THIRD.size()
	var entrances=arrivals()
	# Every tile of the eastern edge is ours and nobody is left to drive us off: the line is broken. Else the last reserve never
	# comes in, those behind never get out, and forty men stand at the gate for ever.
	if job.mission=="breakthrough" and pending and not entrances and not alive(true):
		finish(true)
		return
	if encircling and entrances:g.foley.play("screech",-13)
	for c in entrances:
		var foe = muster(c)
		if encircling:
			foe.facing=1 if c.x<8 else -1
			g.glow.at_cell(g.glow.SMOKE,c,1.2)
			if c==entrances[0]:g.say(foe,"북쪽 증원" if north else "서쪽 증원",g.RED)
		if job.get("waiting_chiefs",0)>0:
			foe.leader = true
			job.waiting_chiefs -= 1
			if job.get("wings",false):
				g.say(foe,"나즈굴 증원",g.RED)
				g.foley.play("screech",-13)
				g.glow.at_cell(g.glow.SMOKE,c,1.2)

var blast = {} # the last attack of a lord

func goal():
	match job.mission:
		"commander":
			var left = alive(true).filter(func(u):return u.leader).size()+int(job.get("waiting_chiefs",0))
			if job.get("nine",false):return "아홉 나즈굴   %d / 9 격퇴"%clampi(9-left,0,9)
			return "적장 %d명  ·  증원 %d"%[left-job.waiting_chiefs,job.waiting_chiefs] if job.get("waiting_chiefs",0) else "적장 %d명 남음"%left
		"hold","rescue": return "%s  %d/3"%[TASKS[job.mission],progress]
		"scouting": return "정찰  %d/4"%(4-marked.size())
		"purge": return "소굴 파괴  %d/2"%(2-marked.size())
		"defense": return siege.goal()
		"escort": return "수레 호송  %d/16"%maxi(0,cart.x)
		"breakthrough":
			var line = alive(false)
			return "돌파 생존  %d/%d"%[crossed(line),quota(line)]
		"survive": return "생존  %d/%d"%[g.cycle,LAST]
	return TASKS[job.mission]
