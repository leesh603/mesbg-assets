extends RefCounted
# What outlives one expedition: honours, totals, the battle of the day, the end of the road and the round after it.
var r
var s

# id -> [name, condition, counter, needed]
const HONOURS = {
	"first":["첫 승전","전투 1승","win",1], "act":["개척자","1막 돌파","act",1], "half":["반환점","7막 돌파","act",7], "done":["원정 완수","70전 돌파","done",1],
	"hard":["불굴","어려움 이상 완수","hard",1], "again":["끝없는 길","2회차 완수","done",2], "clean":["무손실 부대","무손실 승리 10회","clean",10], "steady":["철벽","패배 없이 막 돌파","steady",1],
	"kill":["백전노장","적 500 처치","kills",500], "hero":["대장 사냥","적 영웅 30 처치","hero",30], "monster":["괴수 사냥","괴수 30 처치","monster",30], "shot":["명사수","사격 100 처치","shot",100],
	"trap":["포위망","포위 50 처치","trap",50], "charge":["돌격대","돌진 50 처치","charge",50], "relic":["수집가","유물 15개","relic",15], "gold":["군자금","금화 2000 보유","gold",2000],
	"trial":["시련의 끝","시련 6종 정복","trial",6], "day":["개근","오늘의 전투 7일 승리","day",7]
}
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
	for key in ["legacy","records","sound","music","might","shield","heroic","thrift","shake","speed","difficulty","goal"]:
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
	if s.cleared>=70:
		add("done")
		if r.LEVELS.find(s.difficulty)>=2:
			top("hard",1)

# ---- another round with the same band against a harder enemy
func again():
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
const RULES_PAGE = [
	[["결투","공격 수만큼 주사위  ·  최고값 비교"],["동률","결투 수치 높은 쪽  ·  같으면 요정 무기 유리"],["힘 · 방어","아래 부상 굴림표"],["공격","결투 주사위 · 타격 횟수"],["사격","명중 굴림  →  부상 굴림"],
	["위력","굴림 뒤 눈 +1  ·  결투 · 명중 · 부상"],["의지","마법 주사위  ·  마법 저항"],["운명","피해 1당 4+ 로 막음"],["용기","5 미만  ·  공포 유발 적에게 결투 -1"]],
	[["방어 · 방패","결투 주사위 2배  ·  반격 없음  ·  막으면 기세 +1"],["협공","적 반대편에 아군  ·  주사위 · 타격 +1"],["포위","퇴로 없는 적 타격 2배"],["창 지원","인접 창병  ·  결투 주사위 +1"],["카발리 차지","평지 2칸 돌격  ·  주사위 +1  ·  승리 시 프론 · 2배"],["프론","반격 불가 · 피격 타격 2배  ·  기립 행동점 2"],
	["교전 이탈","적 옆 칸에서 나갈 때 행동점 +2"],["주도권","라운드마다 주사위  ·  높은 쪽 선행동"],["붕괴","절반 전사  ·  적 도주 · 아군 동요"],["상처 · 전사","상처는 다음 전투까지 유지  ·  쓰러지면 전사"]],
	[["고지","행동점 2  ·  결투 주사위 +1  ·  사격 명중 +1"],["구덩이","밀리면 추락  ·  병사 즉사 · 영웅과 괴수 피해 2"],["불길","진입 · 차례 시작 시 화상"],["수풀","행동점 2  ·  피사격 명중 -1"],["바위 · 폐허","통행 · 시야 차단"],
	["충돌","밀려서 부딪히면 양쪽 피해"],["증원","붉은 표식 칸에 등장  ·  점거 시 차단"],["기세","처치 · 추락 · 충돌 +1  ·  라운드마다 +1"],["특기","병사 숙련 상승 · 영웅 2, 6, 14, 26전"]]
]

const FORT_PAGE = [["성채","적이 도달하면 내구 감소  ·  0이면 패배"],["성문","아군만 통과  ·  파괴 시 개방"],["성벽","방어 +1 · 엄폐  ·  적은 행동점 5로 등반"],["보급","처치 · 웨이브 종료 시 획득"],["정비","웨이브 사이  ·  시설 · 병력 · 수리"],
	["전투단","영웅 1명과 병사  ·  영웅 행동 공유"],["와해","대장 전사 시 용기 판정  ·  실패 시 도주 · 동요"],["군단 규칙","같은 세력 4명 이상  ·  적에게도 적용"],["장치","발리스타 · 연노 옆 칸에 아군 필요"]]

func rules(m):
	var h = m.h
	for k in 6:
		m.button(Rect2(32+k*154,106,148,50),["기본","기술 · 지형","영웅 · 마법","요새 · 전투단","원정","적장 · 지역"][k],"rulepage",k,m.rule_page==k)
	if m.rule_page==5:
		var L = r.lords
		h.sheet_of(Rect2(32,170,640,518).grow(4))
		for i in L.LORDS.size():
			var id = L.LORDS.keys()[i]
			var e = L.LORDS[id]
			var y = 204+i*35.4
			var name = m.g.roster[id].name.split("(")[0]
			m.text(name,48,y,h.fit(name,164,20),m.GOLD)
			m.text(" · ".join(e.moves),204,y,19,h.RED)
			m.text(e.weak.replace("  ·  "," · "),396,y,h.fit(e.weak.replace("  ·  "," · "),264,19),m.TEXT,268,HORIZONTAL_ALIGNMENT_LEFT)
		var R = r.realms
		var seen = {}
		for map in R.LANDS:
			var e = R.LANDS[map]
			if not seen.has(e[0]):
				seen[e[0]] = R.KINDS[e[1]][0]
		table(m,Rect2(688,170,560,416),seen.keys().map(func(k):return [k,seen[k]]),200)
		table(m,Rect2(688,596,560,92),[["빈틈","공격 직후 방어 감소  ·  전원 회피 시 증가"],["굳건","상처 1/3마다 한 라운드 피해 차단"]],110)
		return
	if m.rule_page==4:
		var F = r.front
		m.text("결전 효과   정예 승리 2배",32,184,20,m.TEAL)
		m.text("군주의 계략   정예 격파 시 해제",648,184,20,m.TEAL)
		table(m,Rect2(32,204,600,484),F.GAINS.keys().map(func(k):return [r.TASKS[k],F.text(k,1)]),180)
		var rows = F.SCHEMES.values().duplicate()
		rows.append(["전우","나란히 2전 생존  ·  3칸 내 결투 +1"])
		rows.append(["생사의 전우","4전  ·  인접 시 치명상 1회 무효"])
		rows.append(["비탄 · 복수","전우 전사  ·  용기 -1 · 부상 1 재굴림"])
		rows.append(["재도전","군기 0  →  막 처음으로  ·  재정비 지원"])
		rows.append(["원정 종료","재도전 소진 · 부대 전멸"])
		rows.append(["유물 세트","구성 유물 수집 시 추가 효과"])
		rows.append(["병사 장비","전 병력용 장비 1개"])
		rows.append(["장비 노획","장비를 든 적 영웅 처치"])
		table(m,Rect2(648,204,600,484),rows,180)
		return
	if m.rule_page==3:
		table(m,Rect2(32,170,600,392),FORT_PAGE,132)
		var S = r.siege
		h.sheet_of(Rect2(648,170,600,518).grow(4))
		for i in S.ORDER.size():
			var e = S.KINDS[S.ORDER[i]]
			var y = 176+i*72
			h.draw_texture_rect_region(S.WORKS,Rect2(664,y,64,64),Rect2(i*72,0,72,72))
			m.text(e[0],744,y+28,21,m.GOLD)
			m.text("보급 %d"%e[1],648,y+28,20,m.TEAL,580,HORIZONTAL_ALIGNMENT_RIGHT)
			m.text(e[4],744,y+55,h.fit(e[4],486,20),m.TEXT)
		h.sheet_of(Rect2(32,572,600,116).grow(4))
		var tiers = m.g.legion.TIERS
		for i in 4:
			m.text(tiers[i][1],54+i*142,612,21,m.GOLD)
			m.text("병사 %d명"%tiers[i][2],54+i*142,650,20,m.TEXT)
		return
	if m.rule_page==2:
		m.text("영웅적 행동   위력 1",970,126,18,m.GRAY)
		m.text("마법   행동점 2 · 교전 중 불가",970,150,18,m.GRAY)
		var D = m.g.deeds.LIST
		table(m,Rect2(32,170,560,518),D.keys().map(func(id):return D[id]),150)
		var M = m.g.magic.LIST
		h.sheet_of(Rect2(608,170,640,518).grow(4))
		for i in M.size():
			var e = M.values()[i]
			var y = 200+i*28.6
			m.text(e[0],626,y,19,m.GOLD)
			m.text("%d+"%e[1],790,y,19,h.WILL)
			m.text(e[4],838,y,h.fit(e[4],396,19),m.TEXT)
		return
	if m.rule_page==1:
		table(m,Rect2(32,170,600,392),RULES_PAGE[2],136)
		h.sheet_of(Rect2(648,170,600,518).grow(4))
		var A = m.g.arts
		for i in A.ORDER.size():
			var e = A.LIST[A.ORDER[i]]
			var y = 170+i*36.4
			h.draw_texture_rect_region(A.SHEET,Rect2(662,y+1,34,34),Rect2(i*24,0,24,24))
			m.text(e[0],706,y+25,20,m.GOLD)
			m.text(h.close(e[5],306,19),828,y+25,h.fit(h.close(e[5],306,19),306,19),m.TEXT)
			for n in e[1]+e[2]:
				h.gem(Vector2(1160+n*14,y+19),7,h.GREEN if n<e[1] else Color("ff9b4a"))
		h.sheet_of(Rect2(32,572,600,116).grow(4))
		h.gem(Vector2(60,612),9,h.GREEN)
		m.text("행동점",80,619,20,m.TEXT)
		h.gem(Vector2(210,612),9,Color("ff9b4a"))
		m.text("기세   아군 공용  ·  최대 %d"%A.MOST,230,619,20,m.TEXT)
		m.text("기술은 무기에 따라 결정",54,660,20,m.GRAY)
		return
	for side in 2:
		table(m,Rect2(32+side*616,170,600,392),RULES_PAGE[side],142)
	h.sheet_of(Rect2(32,572,1216,116).grow(4))
	m.text("부상 굴림",54,612,21,m.GOLD)
	m.text("힘 - 방어",54,658,20,m.GRAY)
	for i in 5:
		var x = 190+i*208
		h.draw_rect(Rect2(x,582,2,94),Color(m.LINE,.5))
		m.text(["+2 이상","0 ~ +1","-1 ~ -2","-3 ~ -4","-5 이하"][i],x+14,610,20,m.GRAY)
		if i<4:
			for k in 6:
				var on = k+1>=[3,4,5,6][i]
				h.die(Rect2(x+14+k*30,628,26,26),k+1,on,m.TEAL if on else Color("33383a"))
	h.die(Rect2(1036,628,26,26),6,true,m.TEAL)
	m.text("이후 4+ ~ 6+",1072,648,20,m.TEXT)

func table(m,box,rows,indent):
	m.h.sheet_of(box.grow(4))
	for i in rows.size():
		var y = box.position.y+38+i*minf(41,(box.size.y-54)/(rows.size()-1))
		m.text(rows[i][0],box.position.x+22,y,m.h.fit(rows[i][0],indent-30,20),m.GOLD)
		var told = m.h.close(rows[i][1],box.size.x-indent-18,20)
		m.text(told,box.position.x+indent,y,m.h.fit(told,box.size.x-indent-18,20),m.TEXT)
		if i:
			m.h.draw_rect(Rect2(box.position.x+20,y-27,box.size.x-40,1),Color(m.LINE,.35))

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
		h.gem(box.position+Vector2(36,40),18,m.GOLD if on else Color("3a3d3c"),on)
		m.text(e[0],box.position.x+68,box.position.y+32,21,m.GOLD if on else m.TEXT)
		m.text(e[1],box.position.x+68,box.position.y+57,19,m.TEXT if on else m.GRAY)
		if not on:
			m.text("%d / %d"%[n,e[3]],box.position.x+240,box.position.y+32,19,m.GRAY,144,HORIZONTAL_ALIGNMENT_RIGHT)
			h.draw_rect(Rect2(box.position+Vector2(68,66),Vector2(316,4)),Color("0a0d0f"))
			h.draw_rect(Rect2(box.position+Vector2(68,66),Vector2(316.0*n/e[3],4)),m.TEAL)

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
		m.stand(u.id,box.position+Vector2(64,176),1.35,Rect2(box.position+Vector2(8,8),Vector2(112,190)),true,r.depot.coat(u))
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

func finale(m,over=false):
	var h = m.h
	var g = r.g
	var view = Rect2(h.L,h.T,h.R-h.L,h.B-h.T)
	h.draw_texture_rect(h.herald.SKY,view,false,Color(.72,.72,.80))
	for i in 12:
		h.draw_rect(Rect2(h.L,h.B-330+i*14,view.size.x,330-i*14),Color(.02,.02,.05,.10))
	h.herald.motes(h,view,g.clock,false,70)
	h.outlined("원정 종료" if over else "원정 완수",240,118,58,h.RED if over else m.GOLD,800)
	h.herald.divider(h,Vector2(640,146),250)
	h.outlined("%s%s%s"%[label(),r.TITLES[r.LEVELS.find(s.difficulty)],"  ·  "+r.oaths.title() if r.oaths.title() else ""],240,184,22,m.TEXT,800)
	var line = s.graves+s.army if over else s.army.duplicate()
	line.sort_custom(func(a,b):return int(a.get("kills",0))>int(b.get("kills",0)))
	var n = mini(line.size(),8)
	for i in n:
		var x = 640+(i-(n-1)*.5)*146
		var c = Vector2(x,372+4*sin(g.clock*1.3+i))
		h.draw_set_transform(Vector2(x,436),0,Vector2(1,.2))
		h.draw_circle(Vector2.ZERO,50,Color(0,0,0,.5))
		h.draw_set_transform(Vector2.ZERO)
		m.stand(line[i].id,c+Vector2(0,64),1.6,Rect2(c-Vector2(70,86),Vector2(140,160)),false,r.depot.coat(line[i]))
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
