extends RefCounted
# What outlives one expedition: honours, totals, the battle of the day, the end of the road and the round after it.
var r
var s

# id -> [name, condition, counter, needed]
const HONOURS = {
	"first":["첫 승전","전투 1승","win",1], "act":["개척자","1막 돌파","act",1], "half":["먼 길","7막 돌파","act",7], "done":["원정 완수","모르고스 격파","done",1],
	"hard":["불굴","어려움 이상 완수","hard",1], "again":["끝없는 길","2회차 완수","done",2], "clean":["무손실 부대","무손실 승리 10회","clean",10], "steady":["철벽","패배 없이 막 돌파","steady",1],
	"kill":["백전노장","적 500 처치","kills",500], "hero":["대장 사냥","적 영웅 30 처치","hero",30], "monster":["괴수 사냥","괴수 30 처치","monster",30], "shot":["명사수","사격 100 처치","shot",100],
	"trap":["포위망","포위 50 처치","trap",50], "charge":["돌격대","돌진 50 처치","charge",50], "relic":["수집가","유물 15개","relic",15], "gold":["군자금","금화 2000 보유","gold",2000],
	"trial":["시련의 끝","시련 6종 정복","trial",6], "day":["개근","오늘의 전투 7일 승리","day",7]
}
const BADGE = {"first":"m:battle","act":"p:3","half":"g:foot","done":"g:crown","hard":"m:elite","again":"g:round","clean":"g:shield","steady":"g:keep","kill":"g:skull","hero":"m:boss","monster":"u:war_troll","shot":"d:accuracy",
	"trap":"s:bind","charge":"a:charge","relic":"r:1","gold":"m:gold","trial":"u:balrog","day":"g:rain"}
const PURSE = 20 # gold each honour adds to a new expedition

func setup(run):
	r = run
	s = run.state
	if not s.has("legacy"):
		s.legacy = {won={},count={},day={}}
	if not s.has("tour"):
		s.tour = 0
	if not s.has("tally"):
		s.tally = {fights=0,won=0,kills=0,rounds=0,lost=0}
	for m in s.army:
		if not m.has("kills"):
			m.kills = 0

# A new expedition keeps the honours, the records and the player's settings.
func carry(old):
	for key in ["legacy","records","sound","music","mix_ui","mix_world","mix_battle","mix_horn","flash","might","shield","heroic","thrift","auto_start","lessons","camera","shake","speed","difficulty","goal"]:
		if old.has(key):
			s[key] = old[key]
	s.gold += PURSE*s.legacy.won.size()

func add(key,n=1):
	s.legacy.count[key] = int(s.legacy.count.get(key,0))+int(n)

func top(key,n):
	s.legacy.count[key] = maxi(int(s.legacy.count.get(key,0)),int(n))

func has(id):
	return s.legacy.won.has(id)

# After every battle. Returns the names of new honours.
func battle(won):
	var g = r.g
	var t = r.company.tally
	if r.active:
		for key in ["kills","hero","monster","shot","trap","charge"]:
			add(key,t[key])
		s.tally.fights += 1
		s.tally.won += int(won)
		s.tally.kills += t.kills
		s.tally.rounds += g.cycle
		for u in g.units:
			if not u.evil and not u.get("guest",false):
				u.member.kills = int(u.member.get("kills",0))+u.kills
				u.settled = true
				var before = r.perks.title(u.member)
				if not u.member.has("tale"):
					u.member.tale = {}
				for key in u.get("tale",{}):
					u.member.tale[key] = int(u.member.tale.get(key,0))+int(u.tale[key])
				var now = r.perks.title(u.member)
				if now!=before and (u.hp>0 or u.member in s.army):
					r.notes.append(["%s  칭호  %s"%[u.name,r.perks.LIST[now][0]],true])
				s.tally.lost += int(u.hp<=0)
	if won:
		add("win")
		if g.units.all(func(u):return u.evil or u.hp>0):
			add("clean")
	return review()

func review():
	var fresh = []
	top("relic",s.relics.size())
	top("gold",s.gold)
	top("trial",r.TRIALS.LIST.filter(func(t):return s.get("records",{}).has(t.name)).size())
	top("day",s.legacy.day.values().filter(func(v):return int(v)>0).size())
	for id in HONOURS:
		var h = HONOURS[id]
		if not has(id) and int(s.legacy.count.get(h[2],0))>=h[3]:
			s.legacy.won[id] = true
			fresh.append(h[0])
	return fresh

func act_cleared():
	top("act",int(s.cleared)/5)
	if int(s.get("slips",0))==0:
		top("steady",1)
	s.slips = 0
	if s.cleared>=r.full_length():
		add("done")
		if r.LEVELS.find(s.difficulty)>=2:
			top("hard",1)

# ---- another round with the same band against a harder enemy
func again():
	r.beacons.reset(s)
	r.SIGNS.reset(s)
	s.erase("shade")
	r.shade.setup(r)
	s.tour += 1
	s.cleared = 0
	s.morale = r.journey.MORALE
	s.grit = 0
	s.paged = 0
	s.beaten = 0
	s.loot = []
	s.stop = {}
	s.tally = {fights=0,won=0,kills=0,rounds=0,lost=0}
	for m in s.army:
		m.hurt = false
		m.scar = 0
	r.journey.generate()
	r.camp()

func label():
	return "%d회차  "%(int(s.tour)+1) if s.tour else ""

# ---- the battle of the day: the same two bands for everyone on that date
func today():
	var d = Time.get_date_dict_from_system()
	return "%d-%02d-%02d"%[d.year,d.month,d.day]

const FIELDS = ["pelennor","helms_deep","weathertop","mirkwood","isengard","dale","lothlorien","minas_morgul","gorgoroth","erebor","dol_guldur","gondolin"]

# Factions with a leader and enough ranks to field a band.
var homes = []

func houses():
	if not homes:
		var g = r.g
		for f in g.companies.FACTIONS:
			var all = g.SHOWCASE.filter(func(id):return g.roster[id].faction==f and g.roster[id].points>0 and g.roster[id].mm<100)
			if all.filter(func(id):return not g.roster[id].hero).size()>=3 and all.any(func(id):return g.roster[id].hero and g.roster[id].points<=160):
				homes.append(f)
	return homes

# A match between two chosen factions of equal worth.
func match_up(a,b,worth,seeds):
	var dice = RandomNumberGenerator.new()
	var most = clampi(worth/75,6,10)
	dice.seed = seeds[0]
	var one = band(dice,"",worth,most,a)
	dice.seed = seeds[1]
	var two = band(dice,"",worth,most,b)
	var names = r.g.companies.FACTIONS
	return {name="%s  VS  %s"%[names[a],names[b]],date="%d/%d"%seeds,map=battlefields()[int(seeds[0]+seeds[1])%battlefields().size()],
		weather=["clear","clear","rain","fog","snow","gale"][int(seeds[1])%6],goal="",army=one,enemy=two}

func battlefields():
	return FIELDS.filter(func(f):return r.GROUNDS.has(f))

var day_plan = {}

func daily(date=""):
	if not date:
		date = today()
	if day_plan.get("date","")==date:
		return day_plan
	var dice = RandomNumberGenerator.new()
	dice.seed = hash(date)
	var fields = battlefields()
	var out = {name="오늘의 전투",date=date,map=fields[dice.randi()%fields.size()],weather=["clear","clear","rain","fog","snow","gale"][dice.randi()%6],goal=""}
	var worth = dice.randi_range(9,16)*50
	out.army = band(dice,"good",worth,8)
	out.enemy = band(dice,"evil",int(worth*1.05),10)
	day_plan = out
	return out

func band(dice,side,worth,most,home=""):
	var g = r.g
	var homes = {}
	for id in g.SHOWCASE:
		var u = g.roster[id]
		if (u.faction==home if home else u.side==side) and u.points>0 and u.mm<100 and u.points<=worth*.55:
			homes.get_or_add(u.faction,[]).append(id)
	var names = homes.keys().filter(func(f):return homes[f].filter(func(id):return not g.roster[id].hero).size()>=3 and homes[f].any(func(id):return g.roster[id].hero))
	names.sort()
	if home:
		names = [home]
	var pool = homes[names[dice.randi()%names.size()]]
	var chiefs = pool.filter(func(id):return g.roster[id].hero and g.roster[id].points>=mini(60,int(worth*.12)))
	if not chiefs:
		chiefs = pool.filter(func(id):return g.roster[id].hero)
	var troops = pool.filter(func(id):return not g.roster[id].hero)
	var out = [chiefs[dice.randi()%chiefs.size()]]
	var left = worth-g.roster[out[0]].points
	while out.size()<most:
		# Spend evenly: aim for what each empty place can still afford.
		var share = left/float(most-out.size())
		var hero = chiefs.filter(func(id):return id not in out and g.roster[id].points<=left*.6)
		if hero and share>32 and out.size()<4:
			out.append(hero[dice.randi()%hero.size()])
		else:
			var fit = troops.filter(func(id):return g.roster[id].points<=maxf(left,8))
			if not fit:
				break
			fit.sort_custom(func(a,b):return absf(g.roster[a].points-share)<absf(g.roster[b].points-share))
			out.append(fit[dice.randi()%mini(4,fit.size())])
		left -= g.roster[out[-1]].points
	# Trade places until the band is worth what it should be.
	for step in 6:
		var best = absf(left)
		var trade = []
		for i in range(1,out.size()):
			for id in pool:
				var rest = left+g.roster[out[i]].points-g.roster[id].points
				if rest>=-5 and absf(rest)<best-4 and not (g.roster[id].hero and id in out):
					best = absf(rest)
					trade = [i,id,rest]
		if not trade:
			break
		out[trade[0]] = trade[1]
		left = trade[2]
	return out

func record_day(won):
	if won:
		var old = int(s.legacy.day.get(today(),0))
		s.legacy.day[today()] = r.g.cycle if old==0 else mini(old,r.g.cycle)
		# Keep a season of dates; the count survives in the tally.
		while s.legacy.day.size()>120:
			s.legacy.day.erase(s.legacy.day.keys()[0])

# ---- screens
var book = preload("res://rulebook.gd").new()

func rules(m):
	book.r = r
	book.draw(m)

func honours(m):
	var h = m.h
	m.text("%d / %d"%[s.legacy.won.size(),HONOURS.size()],38,142,24,m.TEAL)
	m.button(Rect2(232,100,220,52),"전사자  %d"%s.graves.size(),"graves")
	m.text("새 원정 금화 +%d"%(PURSE*s.legacy.won.size()),700,142,20,m.GOLD,548,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in HONOURS.size():
		var id = HONOURS.keys()[i]
		var e = HONOURS[id]
		var on = has(id)
		var box = Rect2(32+(i%3)*408,162+int(i/3)*88,400,80)
		var n = mini(int(s.legacy.count.get(e[2],0)),e[3])
		h.plate(box,m.GOLD if on else m.LINE,Color("2d2412f0") if on else m.INK)
		book.r = r
		book.picture(m,BADGE[id],Rect2(box.position+Vector2(8,8),Vector2(64,64)))
		if not on:
			h.draw_rect(Rect2(box.position+Vector2(10,10),Vector2(60,60)),Color(.03,.04,.05,.42))
		m.text(e[0],box.position.x+84,box.position.y+32,21,m.GOLD if on else m.TEXT)
		m.text(e[1],box.position.x+84,box.position.y+57,19,m.TEXT if on else m.GRAY)
		if not on:
			m.text("%d / %d"%[n,e[3]],box.position.x+240,box.position.y+32,19,m.GRAY,144,HORIZONTAL_ALIGNMENT_RIGHT)
			h.draw_rect(Rect2(box.position+Vector2(84,66),Vector2(300,4)),Color("0a0d0f"))
			h.draw_rect(Rect2(box.position+Vector2(84,66),Vector2(300.0*n/e[3],4)),m.TEAL)

# ---- those who did not come back
var leaf = 0

func graves(m):
	var h = m.h
	var g = r.g
	var all = s.graves.duplicate()
	all.reverse()
	leaf = clampi(leaf,0,maxi(0,(all.size()-1)/8))
	m.text("%d명"%all.size(),38,142,24,m.TEAL)
	if not all:
		m.text("전사자 없음",240,400,26,m.GRAY,800)
		return
	for i in mini(8,all.size()-leaf*8):
		var u = all[leaf*8+i]
		var box = Rect2(32+(i%4)*306,162+int(i/4)*254,298,246)
		h.plate(box,m.LINE,m.INK)
		h.draw_rect(Rect2(box.position+Vector2(8,8),Vector2(112,230)),Color("0b0e12"))
		m.stand(u.id,box.position+Vector2(64,176),1.35,Rect2(box.position+Vector2(8,8),Vector2(112,190)),true,r.depot.appearance(u),Color.WHITE,m.JAVELIN.active(u))
		var x = box.position.x+130
		var y = box.position.y
		var name = g.roster[u.id].name
		if u.get("call",""):
			m.text(u.call,x,y+30,h.fit(u.call,160,22),m.GOLD)
			m.text(name,x,y+50,h.fit(name,160,18),m.GRAY)
		else:
			m.text(name,x,y+38,h.fit(name,160,21),m.GOLD)
		var named = r.perks.title_name(u)
		if named:
			m.text(named,x,y+72,h.fit(named,160,19),m.TEAL)
		h.glyph("skull",Vector2(x-4,y+86))
		m.text(int(u.get("kills",0)),x+28,y+110,23,m.TEXT)
		m.text("%d전"%int(u.battles),x+80,y+109,20,m.GRAY)
		m.text("%d막  %d전째"%[int(u.get("fell",0))/5+1,int(u.get("fell",0))+1],x,y+148,19,m.GRAY)
		if u.get("by",""):
			m.text("처치한 적",x,y+184,19,m.GRAY)
			m.text(u.by,x,y+210,h.fit(u.by,160,20),h.RED)
	if all.size()>8:
		for k in ceili(all.size()/8.0):
			m.button(Rect2(1010+k*78-(ceili(all.size()/8.0)-3)*78,100,70,50),str(k+1),"grave_page",k,k==leaf)

# The whole expedition weighed as one battle is: how far, how surely and at what price.
func rank(over):
	var t = s.tally
	var way = float(s.cleared)/maxf(1,r.front.last())
	var sure = float(t.won)/maxf(1,t.fights)
	var price = clampf(float(t.lost)/maxf(1,t.fights*2.0),0,1)
	var score = 50*way+30*sure+20*(1-price)
	return "S" if score>=90 and not over else ("A" if score>=74 else ("B" if score>=50 else "C"))

func finale(m,over=false):
	var h = m.h
	var g = r.g
	var view = Rect2(h.L,h.T,h.R-h.L,h.B-h.T)
	var recalling = m.recalled!="%d/%d"%[int(s.cleared),int(s.tally.fights)]
	m.road.tie(m)
	m.road.vistas.draw("field" if over else "dawn",.0 if recalling else .38) # the last field, or the way home
	if m.recalled!="%d/%d"%[int(s.cleared),int(s.tally.fights)]:
		r.memory.draw(m,over)
		return
	h.royal("원정 종료" if over else "원정 완수",240,116,56,h.RED if over else m.GOLD,800)
	if int(s.tally.fights)>0:
		h.award("RANK",130,112,48,190,m.GOLD)
		h.seal_of(Vector2(284,96),rank(over),1.0)
	h.herald.divider(h,Vector2(640,146),250)
	h.royal("%s%s%s"%[label(),r.TITLES[r.LEVELS.find(s.difficulty)],"  ·  "+r.oaths.title() if r.oaths.title() else ""],240,184,22,m.TEXT,800)
	var line = s.graves+s.army if over else s.army.duplicate()
	line.sort_custom(func(a,b):return int(a.get("kills",0))>int(b.get("kills",0)))
	var n = mini(line.size(),8)
	for i in n:
		var x = 640+(i-(n-1)*.5)*146
		var c = Vector2(x,372+4*sin(g.clock*1.3+i))
		h.draw_set_transform(Vector2(x,436),0,Vector2(1,.2))
		h.draw_circle(Vector2.ZERO,50,Color(0,0,0,.5))
		h.draw_set_transform(Vector2.ZERO)
		m.stand(line[i].id,c+Vector2(0,64),1.6,Rect2(c-Vector2(70,86),Vector2(140,160)),false,r.depot.appearance(line[i]),Color.WHITE,m.JAVELIN.active(line[i]))
		h.outlined(r.company.called(line[i]),x-70,474,h.fit(r.company.called(line[i]),138,20),m.GOLD if i==0 else m.TEXT,140)
		var named = r.perks.title_name(line[i])
		h.outlined("%s%d 처치"%[named+"  " if named else "",int(line[i].get("kills",0))],x-72,499,h.fit("%s%d 처치"%[named+"  " if named else "",int(line[i].get("kills",0))],144,20),m.TEAL,144)
	h.plate(Rect2(190,522,900,66),m.LINE,m.INK)
	var t = s.tally
	for i in 4:
		m.text(["전투","승리","처치","전사"][i],220+i*220,563,20,m.GRAY)
		m.text(int([t.fights,t.won,t.kills,t.lost][i]),280+i*220,565,27,m.GOLD)
	m.button(Rect2(h.R-196,h.T+16,180,60),"연대기","annals")
	if over:
		h.outlined("%d / %d전"%[int(s.cleared),r.front.last()],240,216,22,m.GRAY,800)
		m.button(Rect2(330,612,360,78),"새 원정","new",null,true)
	else:
		var more = r.front.further()
		if more:
			m.button(Rect2(170,612,360,78),"%s까지 진군"%more[2],"march_on",null,true)
			m.button(Rect2(546,612,220,78),"%d회차"%(int(s.tour)+2),"again")
			m.button(Rect2(782,612,196,78),"메인 메뉴","title")
			return
		m.button(Rect2(330,612,360,78),"%d회차 원정"%(int(s.tour)+2),"again",null,true)
	m.button(Rect2(714,612,236,78),"메인 메뉴","title")
