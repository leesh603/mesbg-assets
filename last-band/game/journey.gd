extends RefCounted
# The road between battles: a branching map per chapter, spoils, stops, morale and injuries.
# Chapters are five stages of the campaign table: battle, battle, stop, battle, battle, stop, boss.
const BATTLES = [0,1,3,4,6]
const STOPS = ["rest","trade","event"]
const NAMES = {"battle":"전투","elite":"정예","boss":"결전","rest":"야영","trade":"상인","event":"사건"}
const MARKS = {"battle":0,"elite":1,"boss":2,"rest":3,"trade":4,"event":5,"gold":6,"heal":7,"morale":8,"drill":9,"xp":9,"gear":9,"item":4,"raise":7}
const MORALE = 3
const SKIES = ["clear","clear","clear","rain","gale","fog","snow","mud","dark"]
const STATS = {f="결투",s="힘",d="방어",a="공격",w="상처",courage="용기",m="권능",will="의지",t="운명"}
const TALES = preload("res://tales.gd")
var r
var s

func setup(run):
	r = run
	s = run.state
	if s.get("music") is bool:
		s.music = 2 if s.music else 0
	for key in [["morale",MORALE],["loot",[]],["stop",{}],["shake",true],["music",2],["retreats",0],["grit",0],["graves",[]]]:
		if not s.has(key[0]):
			s[key[0]] = key[1]
	sync()

func chapter():
	return mini(int(s.cleared)/5,r.full_length()/5-1)

func fought(col):
	return BATTLES.filter(func(c):return c<col).size()

# Regenerate whenever the saved map does not belong to the current progress.
func sync():
	var road = s.get("road")
	if road is Dictionary and int(road.chapter)==chapter() and fought(int(road.col))==int(s.cleared)%5 and s.cleared<r.front.last():
		return
	generate()

# `way` is the road the band has chosen. Without it the common one is laid and the choice stays open.
func generate(way=""):
	var F = r.front
	var held = s.get("road")
	var plan = F.ROUTES[way if way else "road"]
	var road = {chapter=chapter(),route=way,choices=[],scheme=r.RING.ACTS[chapter()][6] if r.expanded() and chapter()<8 else F.PLOTS[r.threat(chapter()*5)/5],foiled=false,gains=[],col=BATTLES[int(s.cleared)%5],lane=-1,pick=-1,trail=[],seed=randi()%100000,cols=[]}
	if way: # the same chapter, only laid out anew
		road.choices = held.choices
	elif chapter()>0 and int(road.col)==0 and s.cleared<F.last():
		var all = F.ROUTES.keys()
		all.shuffle()
		road.choices = all.slice(0,3)
		if int(s.get("paged",0))!=chapter():
			s.paged = chapter()
			F.turn_page()
	for i in road.col: # a save made before this map existed has no recorded path
		road.trail.append(-1)
	var elite = randi_range(1,3)
	for col in 7:
		var lanes = []
		var n = 1 if col==6 else 3
		var stops = plan[2].duplicate()
		stops.shuffle()
		var tasks = r.TASKS.keys()
		tasks.shuffle()
		var own = randi()%3
		var table = r.stage_at(chapter()*5+fought(col))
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
				var strong = col>0 and (i==(elite+col)%3 or plan[3]>1 and col>1 and i==(elite+col+1)%3) and (col!=1 or chapter()>0)
				lanes.append({kind="elite" if strong else "battle",mission=table.mission if i==own else tasks[i],
					sky=table.modifier if i==own else (plan[4] if way else SKIES).pick_random(),links=links})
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
	if r.raids.r and r.raids.fighting():
		return r.raids.job()
	var way = s.road
	var stage = mini(chapter()*5+int(s.cleared)%5,r.full_length()-1)
	var out = r.stage_at(stage).duplicate()
	out.reward = roundi((95+2.6*stage)*r.EDGE[s.difficulty].pay*r.front.pay())
	if at_stop() or s.cleared>=r.front.last():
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
	if out.get("nine",false):
		out.folk="angmar"
	else:
		raise(out,r.threat(stage))
	return out

# ---- the host: worth so much, led by captains, with better men the further the road goes
# What a band is usually allowed at a stage, and what the host is worth against it.
const ROOM = [[0,300],[5,450],[10,550],[20,650],[40,800],[70,1000]]
const WEIGHT = [[0,.5],[4,.62],[8,.85],[20,1.35],[40,1.8],[70,2.1]]
# The Ring's road counts its first forty battles at half the old pace: what a band gathers on the way asks for more than that.
const CLIMB = [[0,1.0],[10,1.05],[15,1.2],[25,1.42],[39,1.65],[45,1.6],[60,1.4],[89,1.25]]
# What each level asks on top, measured over whole roads: a band of twenty hardly lost a battle before the spiders of the
# seventh act, who are strong enough as they come. Past the Black Gate nothing has been measured, so it stays as it was.
const LIFT = {"normal":[[5,1.0],[18,1.35],[29,1.35],[31,1.18],[39,1.28],[41,1.0]],
	"hard":[[8,1.0],[20,1.2],[29,1.2],[31,1.1],[39,1.2],[41,1.12]],"despair":[[8,1.0],[20,1.12],[29,1.12],[31,1.05],[39,1.12]]}
const PLENTY = [[0,1.0],[20,.98],[30,.82],[45,.68],[70,.6]]
const ODD = ["gollum","morgul_rat","crebain_swarm","bat_swarm","goblin_scribe","bill_ferny","great_beast_gorgoroth","watcher_in_the_water","mumakil","balrog"]

# Who may lead a host, and when. Great lords have battles of their own and never turn up as somebody's captain.
const LORDS = ["annatar","arpharazon","sauron_wolf","saruman","necromancer","goblin_king","carcharoth","witchking_foot","witchking_foot_mace","witchking_mounted","witchking_mounted_sheet","mouth_of_sauron","azog","azog_foot","azog_warg_rider"]
const WAR_OF_RING = ["shagrat","gorbag","grishnakh","guritz","guritz_mounted","gothmog","ugluk","lurtz","mauhur","snaga","vrasku","sharku","kardush","targsh","ufthak","grima","orc_shaman","zagdush","durburz","suladan"]
const ANGMAR = ["nazgul_mace","nazgul_sword","nazgul_sword_2","nazgul_mounted","betrayer","dark_marshal","dwimmerlaik","khamul","shadow_lord","tainted","undying","betrayer_mounted","dark_marshal_mounted","dwimmerlaik_mounted","khamul_mounted","shadow_lord_mounted","tainted_mounted","undying_mounted"]
const OLD_ENEMY = ["golfimbul","bolg","bolg_mounted","fimbul","yazneg","narzug"]
const DEAREST = [[5,55],[10,75],[15,100],[20,130]] # before this stage nobody dearer leads

func in_tale(id,stage):
	if id in LORDS:
		return false
	for d in DEAREST:
		if stage<d[0] and cost(id)>d[1]:
			return false
	# Chapters 1-4 are the War of the Ring, 5-8 the years of the Lonely Mountain, the rest the First Age.
	var age = 0 if stage<20 else (1 if stage<40 else 2)
	if id in WAR_OF_RING:
		return age==0 and (id!="grima" or stage>=5)
	if id in OLD_ENEMY:
		return age==1
	if id in ANGMAR:
		return age==1 or age==0 and stage>=10
	return true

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
	# Treasure draws a bigger host, up to a fifth more.
	var lure = 1+minf(.2,.015*s.relics.size())*int(s.difficulty!="easy")
	var host = float(r.EDGE[s.difficulty].host)
	if s.difficulty=="despair": # the first stages leave time to gather a band, the later ones none
		host += .12*clampf((stage-8)/12.0,0,1)-.06*clampf((8-stage)/8.0,0,1)
	if r.expanded() and s.difficulty!="easy":
		host *= along(CLIMB,int(s.cleared))*along(LIFT[s.difficulty],int(s.cleared))
	return room*along(WEIGHT,stage)*host*(1-.1*int(s.grit))*lure*r.oaths.host()*(1-worn())

# Whoever beat the band has paid for it too. On the Ring's road the same host comes back with that much less until it is
# beaten or the act begins anew: else the survivors of a rout meet an untouched enemy twice more, and both flags are lost for show.
const SCARRED = {"easy":.8,"normal":.8,"hard":.7,"despair":.6}
func bout(): return r.rescue_key()+("/"+str(r.raids.raid().id) if r.raids.r and r.raids.fighting() else "")
func worn(): return float(s.dent.part) if s.get("dent",{}) and s.dent.at==bout() else 0.0
func wear():
	var left = r.g.units.filter(func(u):return u.evil and u.hp>0 and not u.get("guest",false)).map(func(u):return u.id)+r.pending
	if r.siege.on:
		for wave in r.siege.waves:left += wave
	var part = SCARRED[s.difficulty]*clampf(1-worth(left.filter(func(id):return r.g.roster.has(id)))/maxf(1,worth(r.job.ids)),0,1)
	s.dent = {at=bout(),part=minf(.6,1-(1-worn())*(1-part))}
	if s.dent.part>=.05:
		r.notes.push_front(["적 전력 손실  ·  재도전 시 적 -%d%%"%roundi(100*s.dent.part),true])

func raise(out,stage):
	var lords = out.bossAll.duplicate() if out.bossAll else ([out.boss] if out.boss else []) # some ride in threes
	var way = s.road
	var dice = RandomNumberGenerator.new() # the same road always shows the same host
	dice.seed = hash([stage,int(way.seed) if way.has("seed") else 0,out.get("twist","")])
	var goal = target(stage)*(1.25 if out.get("elite",false) else 1.0)*(1+.3*mini(2,int(s.get("tour",0))))
	if lords:
		goal *= .5 if stage<5 else (.68 if stage>=20 else (.85 if r.expanded() and s.difficulty!="easy" else .6)) # a lord is a fight of his own, and what the chapter has gained takes some of it away again
	# Five named opponents already cost 700 points at the Black Gate.
	# Preserve their identities and budget the supporting line separately.
	if out.boss=="mouth_of_sauron" and s.difficulty in ["easy","normal"]:
		goal *= .58
	var who = r.hosts.theme(out,stage,dice)
	out.folk = who[0][0]
	var goblins = out.folk=="goblins"
	var finest = 15 if stage<4 else (46 if stage<8 else 100)
	var ids = r.hosts.sort(out.ids.filter(func(id):return id not in lords and r.hosts.due_in(id,stage)),who,dice,finest,stage)
	var most = r.hosts.swarm(who)+mini(22,11+stage/2)+int(out.get("elite",false))*2
	most += {"easy":-2,"normal":0,"hard":2,"despair":3}[s.difficulty]
	if r.expanded():
		most += roundi(4*smoothstep(10,18,int(s.cleared)))
		if chapter()==2: # the scouts of Isengard are cheap: only numbers make them worth what the act asks for
			most += 6
	most = mini(most,30)
	# Ease the late ordinary road without changing named encounters or elites.
	if s.difficulty=="normal" and not lords and not out.get("elite",false):
		# Reinforcement slots grow faster than cash for a depleted band.
		# Ease the middle chapters without scaling enemies to the selected roster.
		var middle = smoothstep(4,15,stage)*(1-smoothstep(29,45,stage))
		goal *= 1.0-.15*middle
		most -= roundi(2*middle)
		var relief = smoothstep(30.0,60.0,float(stage))
		goal *= 1.0-.14*relief
		most -= roundi(2*relief+3*smoothstep(49.0,66.0,float(stage)))
	# Too many of them, or worth too much for this level: the cheapest or the dearest stay at home.
	while ids.size()>most:
		ids.erase(ids.reduce(func(a,b):return a if cost(a)<=cost(b) else b))
	while worth(ids)>goal*1.1 and ids.size()>4:
		ids.erase(ids.reduce(func(a,b):return a if cost(a)>=cost(b) else b))
	var all = r.hosts.folk(who[0]).filter(func(id):return r.hosts.due_in(id,stage) and id not in ODD and cost(id)>0)
	var others = r.hosts.folk(who[1]).filter(func(id):return r.hosts.due_in(id,stage) and id not in ODD and cost(id)>0 and id not in all)
	# Captains first: they bring Might and heroic actions.
	var leaders = all+others
	for f in ([] if stage<20 else (["gundabad","dol_guldur"] if stage<40 else ["angband"])): # the masters of that age lend their own
		if true:
			leaders += r.g.roster.keys().filter(func(id):return r.g.roster[id].side=="evil" and r.g.roster[id].faction==f and id not in ODD and cost(id)>0)
	# Cheap goblins fill the line long before they are worth what the stage asks for: in Moria their own chiefs make up for it.
	var moria = ["zagdush","durburz"] if goblins and r.expanded() and chapter()==1 else []
	var captains = leaders.filter(func(id):return r.g.roster[id].hero and int(r.g.roster[id].mm)<60 and id not in lords and (in_tale(id,stage) or id in moria or goblins and stage>=10 and id in r.hosts.PACKS.goblins))
	var led = ids.filter(func(id):return r.g.roster[id].hero).size()
	for n in range(led,(1 if goal>=110 else 0)+int(goal>=360)+int(goal>=850)):
		var fit = captains.filter(func(id):return id not in ids and cost(id)<=(76.0 if moria else maxf(48,goal*.22)) and not ids.any(func(o):return r.g.roster[id].unique and r.g.roster[o].unique==r.g.roster[id].unique))
		var kin = fit.filter(func(id):return id in all) # a people is led by its own while it has captains left
		if kin:
			fit = kin
		if not fit:
			break
		fit.sort_custom(func(a,b):return cost(a)>cost(b))
		ids.append(fit[dice.randi()%mini(4,fit.size())])
	# Then soldiers, and better ones in place of the poorest once the ranks are full.
	var men = all.filter(func(id):return not r.g.roster[id].hero and cost(id)<=finest)
	var guests = others.filter(func(id):return not r.g.roster[id].hero and cost(id)<=finest)
	for turn in 160:
		var gap = goal-worth(ids)
		if gap<4 or not men:
			break
		var out_ = ""
		if ids.size()>=most:
			var plain = ids.filter(func(id):return not r.g.roster[id].hero)
			if goblins and gap<40: # they fill the field with bodies, not with better men
				break
			if not plain:
				break
			out_ = plain.reduce(func(a,b):return a if cost(a)<=cost(b) else b)
		var floor_ = cost(out_) if out_ else 0
		var big = ids.filter(func(id):return int(r.g.roster[id].mm)>=50).size()
		var spare = int(ids.size()*.4)-ids.filter(func(id):return id in others).size() # guests stay the smaller part
		var fit = (men+(guests if spare>0 else [])).filter(func(id):return (cost(id)<=22 or ids.count(id)<2) and cost(id)>floor_ and cost(id)-floor_<=gap+4 and (cost(id)<=22 or big<1+stage/14+{"hard":1,"despair":2}.get(s.difficulty,0)))
		if goblins and out_:
			fit = fit.filter(func(id):return cost(id)>40)
		var rare = fit.filter(func(id):return ids.count(id)<2+ids.size()/6)
		if rare or out_:
			fit = rare
		if not fit:
			break
		if out_:
			ids.erase(out_)
		ids.append(fit[dice.randi()%fit.size()])
	# One people cannot always fill the measure. What it lacks in worth it makes up in mettle.
	var due = goal*along(PLENTY,stage)*(1.0+.35*int(out.boss=="goblin_king") if goblins else 1.0)
	out.mettle = clampi(roundi((due/maxf(1,worth(ids))-1)/.17),0,5) if stage>=(10 if s.difficulty=="easy" else (5 if r.expanded() else 8)) else 0
	r.front.host(ids,lords,dice)
	if out.get("elite",false):
		var ills = r.hosts.BLIGHTS.keys()
		if ids.filter(func(id):return r.g.roster[id].hero).size()<2:
			ills.erase("twins")
		out.blight = ills[dice.randi()%ills.size()]
	# Whoever leads stands among the first.
	ids.sort_custom(func(a,b):return int(r.g.roster[a].hero)*100+dice_of(a)>int(r.g.roster[b].hero)*100+dice_of(b))
	out.ids = lords+ids

func dice_of(id): return hash(id+str(int(s.road.seed) if s.road.has("seed") else 0))%97

func advance():
	var road = s.road
	var lane = int(road.pick) if int(road.pick) in open() else open()[0]
	r.annals.pass_days(1 if at_stop() else 2)
	road.trail.append(lane)
	road.lane = lane
	road.pick = -1
	road.col = int(road.col)+1
	if int(road.col)==6:
		r.front.arrive()

# ---- result of a battle
func won():
	var last = r.job
	if last.has("raid"):
		r.raids.won(last)
		return
	s.cleared += 1
	s.signets.burden = ""
	s.dent = {}
	settle_injuries()
	cure(int("herb" in s.signets.held)+int(r.SIGNS.count(s,"fire")>=2))
	r.front.won(last)
	r.shade.won(last)
	r.oaths.won(last)
	if last.boss:
		s.morale = mini(MORALE,int(s.morale)+1)
		s.grit = 0
		cure(99)
	elif "lembas" in s.relics:
		cure(1)
	r.stories.returned()
	if s.cleared>=r.front.last():
		s.loot = []
		return
	r.SIGNS.won(s)
	s.loot = spoils(last.get("elite",false) or last.boss!=null)
	# After a lord or a picked host a lost companion may be found alive.
	if s.graves and (last.boss or last.get("elite",false) and randf()<.6):
		s.loot[-1] = {kind="raise",n=1,missing=int(dearest().no)}
	advance()
	if int(s.road.col)>6:
		generate()
	else:
		post_rivals()

func lost():
	settle_injuries()
	if r.expanded():wear()
	return lose_flag()

func lose_flag(remuster=""):
	r.shade.lost()
	s.signets.burden = ""
	s.morale = int(s.morale)-1
	if s.morale<=0:
		s.cleared = chapter()*5
		s.morale = MORALE
		s.retreats += 1
		s.beaten = int(s.get("beaten",0))+1
		s.spent = r.front.tries()<0
		s.grit = mini(3,int(s.grit)+1) # lasts until the chapter boss falls
		s.loot = []
		s.stop = {}
		s.dent = {}
		r.notes = r.notes.filter(func(n):return not str(n[0]).begins_with("적 전력 손실"))
		cure(99)
		# Beaten back to the start of the chapter: money and men to try again, or the same fight is lost for ever.
		var aid = 90+30*chapter()
		s.gold += aid
		r.notes.append(["재정비 지원  금화 +%d"%aid,true])
		var muster = s.difficulty in ["easy","normal"] and not s.spent
		var amount = 2+chapter()/2 if s.army else 0
		# Re-form a depleted line on chapter retreat, never on an ordinary retry.
		if r.expanded():
			muster = not s.spent
		if muster:amount = maxi(amount,mini(9,5+chapter())-s.army.size())
		if muster:amount = maxi(amount,reserve())
		if remuster=="line":
			muster = true
			amount = r.muster_terms()[0]
		elif remuster=="captain":
			amount = 0
			s.gold += r.muster_terms()[2]
		var joined = 0
		for i in amount:
			if s.army.size()>=24:break
			var id = relief(i) if muster else recruit()
			if id:
				r.enlist(id)
				joined += 1
		if joined:r.notes.append(["지원군 %d명 합류"%joined,true])
		if not s.spent:
			r.notes.append(["남은 재도전 %d회"%r.front.tries(),false])
		generate()
		return true
	return false

# Wounds stay. `scar` is what a fighter still lacks, `full` what he has when whole, `hurt` that he was struck down.
func settle_injuries():
	var mend = int(r.EDGE[s.difficulty].get("mend",0))
	for m in s.army:
		if not m.field: # whoever stays with the baggage recovers
			m.hurt = false
			m.scar = maxi(0,scars(m)-1)
	for u in r.g.units:
		if u.evil or u.get("guest",false) or not u.has("member") or not u.member.has("xp"):
			continue
		var m = u.member
		m.full = int(u.w)
		if u.hp<=0 and not u.fled:
			m.hurt = m.get("hurt",false) or not u.safe or u.get("borne",false)
			m.scar = maxi(0,int(u.w)-1)
		else:
			m.scar = maxi(0,int(u.w)-int(u.hp)-mend)

# ---- the dead. Whoever is struck down is gone for good; his gear comes back to the store.
# Only a relic, an event on the road or the spoils of a great battle bring one home.
func bury(m):
	s.army.remove_at(s.army.find_custom(func(x):return is_same(x,m)))
	for id in m.get("gear",[]):
		s.stash.append(id)
	m.gear = []
	if r.destiny.returns(m):
		return
	m.fell = int(s.cleared)
	m.by = str(m.get("by",""))
	s.graves.append(m)
	if r.g.roster[m.id].hero: # the list of graves is cut short, this one never
		s.lost = s.get("lost",[])+[r.family(m.id)]
	if s.graves.size()>24:
		s.graves.remove_at(0)

func dearest():
	var list = s.graves.duplicate()
	list.sort_custom(func(a,b):return r.worth(a)>r.worth(b))
	return list[0] if list else null

# Keep the roll number on the offer. Names, art and even ranks may be
# identical for two soldiers; old offers without a number retain their pick.
func returning(item):
	if not item.has("missing"):return dearest()
	return r.fellows.find(int(item.missing),s.graves)

func seek(i,number):
	if r.screen!="reward" or not s.signets.offers.is_empty() or r.beacons.watch():return false
	if i<0 or i>=s.loot.size() or s.loot[i].kind!="raise":return false
	var target = r.fellows.find(int(number),s.graves)
	if not target or r.owns(target.id):return false
	s.loot[i].missing = int(number)
	r.save()
	return true

func raise_dead(item={}):
	var m = returning(item)
	if not m:
		return ""
	s.graves.remove_at(s.graves.find_custom(func(x):return is_same(x,m)))
	if s.has("lost"):
		s.lost.erase(r.family(m.id))
	m.hurt = true
	m.scar = maxi(0,int(m.get("full",r.g.roster[m.id].w))-1)
	m.x = -1
	s.army.append(m)
	m.field = false
	m.field = r.field_count()<r.MAX_ARMY and r.points()+r.depot.points(m)<=r.limit_points()
	# A survivor no longer needs to avenge someone who has returned.
	r.fellows.setup(r)
	var person = r.company.called(m)
	var friend = r.fellows.mate(m)
	var story = "%d전 만에 부상으로 귀환"%maxi(1,int(s.cleared)-int(m.get("fell",s.cleared)))
	if friend:story = r.company.called(friend)+" 곁으로 돌아오다"
	r.annals.add(person+" 귀환",story,"hero",[m.id,friend.id] if friend else [m.id])
	return person

func scars(m): return int(m.get("scar",0))

func injured():
	return s.army.filter(func(m):return m.get("hurt",false) or scars(m)>0)

func bill(m): return 6*int(m.get("hurt",false))+2*scars(m)

# The worst first.
func cure(n):
	var list = injured()
	list.sort_custom(func(a,b):return bill(a)>bill(b))
	for m in list.slice(0,n):
		m.hurt = false
		m.scar = 0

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
	if find and not rich and randf()<(.8 if r.front.route()=="ruin" else .4)*(2 if r.oaths.under("seek") else 1):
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
			if not s.army:
				return {kind="xp",n=4}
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

func treasures(at,blind=false):
	return r.data.relics.keys().filter(func(id):return id not in s.relics and r.data.relics[id].unlock<=at and not (blind and id in r.hoard.CURSED))

func relic(blind=false):
	return r.hoard.seek(treasures(s.cleared,blind))

# Spoils are rolled after the stage counter advances. Drawing the map
# must never advance those dice, even on a 120 Hz display.
func prize_label(kind):
	if s.cleared+1>=r.front.last():return "원정 결산"
	if kind in ["elite","boss"] and treasures(s.cleared+1):return "전리품  유물 확정"
	return "전리품  3택 1"

# The Ring's road outgrew the dozen those nine reserves were meant for: twenty take the field there in the later acts.
# A band beaten back to the start of an act is brought up to this much of its room, or the act is lost before it begins.
const RALLY = {"easy":.8,"normal":.7,"hard":.6,"despair":.5}
var levy = [-1,0.0] # act, what one of its reserves is worth: the page that offers them asks at every frame
func reserve():
	if not r.expanded():return 0
	if levy[0]!=chapter():
		var each = range(4).map(relief_pool).filter(func(list):return not list.is_empty()).map(func(list):return worth(list)/float(list.size()))
		levy = [chapter(),each.reduce(func(a,b):return a+b)/each.size() if each else 0.0]
	var gap = r.limit_points()*RALLY[s.difficulty]-s.army.reduce(func(sum,m):return sum+r.depot.points(m),0)
	return clampi(ceili(gap/levy[1]),0,24-s.army.size()) if levy[1]>0 else 0

func relief(index):
	var pool = relief_pool(index)
	return pool.pick_random() if pool else recruit()

func relief_pool(index):
	var pool = r.g.SHOWCASE.filter(func(id):
		var u = r.g.roster[id]
		return u.side=="good" and not u.hero and not u.unique and u.recruitable and u.role!="civil" and not u.elder and not r.depot.gate(id) and u.mm<=40 and u.points<=18+mini(20,chapter()*4))
	var role = ["foot","bow","pole","horse"][index%4]
	var fit = pool.filter(func(id):return r.recruits.role(r.g.roster[id])==role)
	if not fit:fit = pool
	fit.sort_custom(func(a,b):return cost(a)>cost(b))
	return fit.slice(0,4)

func recruit():
	var pool = r.g.SHOWCASE.filter(func(id):
		var u = r.g.roster[id]
		return u.side=="good" and not u.hero and u.role!="civil" and u.price<=20+chapter()*4)
	return pool.pick_random() if pool else ""

func describe(item):
	match item.kind:
		"gold": return ["금화","+%d"%int(item.n)]
		"relic": return [r.data.relics[item.id].name,r.effect(item.id)]
		"troop": return [r.g.roster[item.id].name,"합류  ·  %d pt"%r.g.roster[item.id].points]
		"drill": return [r.g.roster[s.army[int(item.who)].id].name,STATS[item.stat]+" +1"]
		"item": return ["보급품","  ·  ".join(item.ids.map(func(id):return r.g.supplies.ITEMS[id][0]))]
		"gear": return [r.company.label(item.id),r.company.effect(item.id)]
		"heal": return ["치료","부상 전원 회복"]
		"raise":
			var who = returning(item)
			return ["전사자 귀환",r.company.called(who) if who else "대상 없음"]
		"morale": return ["군기 회복","군기 +1"]
		"fire": return ["모닥불","  ·  ".join([item.a,item.b].map(func(n):
			var m = r.fellows.find(int(n),s.army)
			return r.company.called(m) if m else "-"))]
		"wake": return ["추모","비탄 해소  ·  XP +4"]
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
		"raise": raise_dead(item)
		"fire":
			var pair = [item.a,item.b].map(func(n):return r.fellows.find(int(n),s.army))
			if pair[0] and pair[1]:
				r.fellows.bind(pair[0],pair[1])
		"wake": r.fellows.console()
		"morale": s.morale = clampi(int(s.morale)+int(item.n),1,MORALE)
		"xp":
			for m in s.army:
				if m.field:
					m.xp += int(item.n)
		"room": s.bought += 1

func take(i):
	if i<0 or i>=s.loot.size():return false
	if s.loot[i].kind=="raise":
		var who = returning(s.loot[i])
		if not who or r.owns(who.id):return false
	grant(s.loot[i])
	s.loot = []
	r.save()
	return true

# ---- stops
# What the merchant has. Relics are won in battle or found on the road, never sold.
func stall():
	var out = []
	var ware = r.company.find(s.cleared>=10 and randf()<.4)
	if ware:
		out.append({kind="gear",id=ware,cost=int(r.company.worth(ware)*.7)})
	out.append({kind="troop",id=recruit(),cost=12})
	var lesson = offer("drill")
	lesson.cost = 45
	out.append(lesson)
	var pack = offer("item")
	pack.cost = 30
	if out.size()>3 or randf()<.5:
		out[-1] = pack
	out.append({kind="room",cost=int((45+25*s.bought)*.7)})
	for e in out:
		e.cost = r.company.ask(e.cost)
	return out

func enter():
	var kind = node().kind
	var stop = {kind=kind,done=[],text=""}
	match kind:
		"rest": 
			stop.offers = [{kind="heal",n=1},{kind="xp",n=6},{kind="morale",n=1}]
			var night = r.fellows.night()
			if night:
				stop.offers.append(night)
		"trade":
			stop.offers = stall()
		"event":
			if not r.stories.draw(stop):
				stop.event = draw_tale()
	s.stop = stop
	advance()
	r.save()

# Events do not repeat until every one has been seen.
func draw_tale():
	var rites = range(TALES.LIST.size()).filter(func(i):return TALES.raises(i))
	if s.graves and randf()<.45:
		return rites.pick_random()
	if s.log.size()>=TALES.LIST.size()-rites.size():
		s.log = []
	var seen = s.log.map(func(v):return int(v))
	var pick = range(TALES.LIST.size()).filter(func(i):return i not in seen and i not in rites).pick_random()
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
	return s.stop.kind!="trade" and s.stop.done.size()>=(2 if s.stop.kind=="rest" and "pipeweed" in s.relics else 1)

func choose(i): r.stories.choose(i)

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
		"raise":
			var names = []
			for k in e[1]:
				if s.graves:
					names.append(raise_dead())
			return "  ·  ".join(names)+" 귀환" if names else "대상 없음"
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
			var id = relic(true)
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
			return r.company.full(s.army.back())+" 합류"
		"stat":
			var pool = s.army.filter(func(m):return e[1]!="hero" or r.g.roster[m.id].hero)
			if not pool:
				return "대상 없음"
			var m = pool.pick_random()
			m.drills.append(e[2])
			return "%s  ·  %s %+d"%[r.company.called(m),TALES.NAMES[e[2]],e[3]]
		"next":
			s.next.append({side=e[1],stat=e[2],n=e[3]})
			return TALES.word(e)
	return ""

func wound():
	var fit = s.army.filter(func(m):return m.field and not m.get("hurt",false) and not is_same(m,s.army[0]))
	if not fit:
		return "피해 없음"
	var m = fit.pick_random()
	m.hurt = true
	return r.company.called(m)+" 부상"

func leave():
	s.stop = {}
	r.refresh()
	r.save()
