extends RefCounted
# What a band sets out under: one standard, with something good and something bad about it, and up to three vows.
# Standards are earned by what earlier expeditions did (`legacy.count`), vows are free to take and pay after every lord.
const SHEET = preload("res://banners.png") # python3 banners.py: standards above, seals below
const CELL = Vector2(24,28)
const MOST = 3

# id -> name, what it gives (one or two lines), what it takes, counter and number that open it, and how that reads.
const BANNERS = {
	"free":{name="자유민",good=["소모품 2"],bad="",need=[]},
	"wall":{name="방패벽",good=["보병 방어 +1"],bad="보병 이동 -1",need=[],want="foot"},
	"horse":{name="기마대",good=["기병 힘 +1  ·  군마 1","영입 후보 기병 2"],bad="보병 용기 -1",need=["charge",15,"돌진 처치"],want="horse"},
	"bow":{name="장궁대",good=["사거리 +1","영입 후보 궁수 2"],bad="궁수 방어 -1",need=["shot",20,"사격 처치"],want="bow"},
	"few":{name="소수 정예",good=["병사 결투 +1  ·  상처 +1"],bad="출전 최대 8명",need=["act",1,"결전 승리"]},
	"hired":{name="용병단",good=["시작 금화 +200","승리 금화 +15%"],bad="전원 용기 -1",need=["win",20,"전투 승리"]},
	"seek":{name="보물 사냥꾼",good=["시작 유물 1","유물 전리품 2배"],bad="출전 한도 -50",need=["relic",5,"유물 보유"]},
	"crown":{name="영웅의 길",good=["영웅 권능 +1  ·  운명 +1"],bad="병사 결투 -1",need=["hero",10,"적 영웅 처치"]}
}
const VOWS = {
	"host":["대군","적 병력 +15%"], "iron":["철갑","적 병사 방어 +1"], "wrath":["군주의 분노","적장 상처 +3"], "purse":["빈 주머니","승리 금화 -20%"],
	"doom":["가혹한 운명","아군 영웅 운명 -1"], "swift":["급습","적 첫 라운드 행동점 +2"], "last":["마지막 희망","재도전 -2"], "star":["어두운 별","적 영웅 권능 · 의지 +1"]
}
const COIN = 40 # for every vow, when a lord falls
const LEARN = 4
var r
var s
var flag = "free" # chosen for the next expedition
var vows = []

func setup(run):
	r = run
	if is_same(s,run.state):
		return
	s = run.state
	if s.get("banner","") and open(s.banner):
		flag = s.banner
		vows = s.get("vows",[]).duplicate()

func under(id): return s.get("banner","")==id
func bound(id): return id in s.get("vows",[])
func count(): return s.get("vows",[]).size()

func done(id):
	var need = BANNERS[id].need
	return mini(int(s.legacy.count.get(need[0],0)),need[1]) if need else 0
func open(id):
	var need = BANNERS[id].need
	return need.is_empty() or done(id)>=need[1]

func swear(id):
	if id in vows:
		vows.erase(id)
	elif vows.size()<MOST:
		vows.append(id)
	else:
		r.alert = "맹세 최대 %d"%MOST

# A new expedition begins. The state is fresh, nobody hired yet.
func begin():
	s = r.state
	s.banner = flag if open(flag) else "free"
	s.vows = vows.duplicate()
	match s.banner:
		"free": r.front.supply(2)
		"hired": s.gold += 200
		"horse": s.stable.horse = int(s.stable.get("horse",0))+1
		"seek":
			var find = r.journey.relic(true)
			if find:
				s.relics.append(find)
	r.annals.add("%s의 기치"%BANNERS[s.banner].name,"맹세  "+"  ·  ".join(s.vows.map(func(v):return VOWS[v][0])) if s.vows else "","road",[],"b:%d"%BANNERS.keys().find(s.banner))

# ---- what it does
const MANY = 40 # no rule of war, only what the ground on our side can hold
func seats(): return 8 if under("few") else MANY
func room(): return -50 if under("seek") else 0
func pay(): return (1.15 if under("hired") else 1.0)*(.8 if bound("purse") else 1.0)
func host(): return 1.15 if bound("host") else 1.0
func tries(): return -2*int(bound("last"))
func want(): return BANNERS[s.banner].get("want","") if s.get("banner","") else ""

# In a battle of the expedition, or for the numbers of the member page.
func friend(u,sheet=false):
	if not r.active and not sheet:
		return
	var foot = not u.hero and "mounted" not in u.traits
	match s.get("banner",""):
		"wall":
			if foot: r.company.add(u,{d=1,budget=-1})
		"horse":
			if "mounted" in u.traits: r.company.add(u,{s=1})
			elif foot: r.company.add(u,{courage=-1})
		"bow":
			if u.bow: r.company.add(u,{reach=1,d=-1})
		"few":
			if not u.hero: r.company.add(u,{f=1,w=1})
		"hired": r.company.add(u,{courage=-1})
		"crown": r.company.add(u,{m=1,t=1} if u.hero else {f=-1})
	if u.hero and bound("doom"):
		u.t = maxi(0,int(u.t)-1)

func enemy(u):
	if not r.active:
		return
	if u.hero:
		if bound("star"):
			u.m += 1
			u.will += 1
	elif bound("iron"):
		u.d += 1

func lord(): return 3*int(bound("wrath"))
func rush(): return 2*int(r.active and bound("swift"))

# A battle on the road is won.
func won(job):
	var n = count()
	if job.boss and n:
		s.gold += COIN*n
		r.journey.grant({kind="xp",n=LEARN*n})
		r.notes.append(["맹세  금화 +%d  ·  XP +%d"%[COIN*n,LEARN*n],true])
		if n>=MOST:
			var find = r.journey.relic(true)
			if find:
				s.relics.append(find)
				r.notes.append(["맹세  유물  %s"%r.data.relics[find].name,true])
	if not s.get("banner",""):
		return
	var level = r.LEVELS.find(s.difficulty)
	var worth = int(s.cleared)*(4+2*level+n)
	s.legacy.banners = s.legacy.get("banners",{})
	if worth>int(s.legacy.banners.get(s.banner,[0])[0]):
		s.legacy.banners[s.banner] = [worth,level,n,int(s.cleared)]

func best(id):
	var e = s.legacy.get("banners",{}).get(id,[])
	return "%s  %d전%s"%[r.TITLES[int(e[1])],int(e[3]),"  ·  맹세 %d"%int(e[2]) if int(e[2]) else ""] if e else ""

func title():
	if not s.get("banner",""):
		return ""
	return BANNERS[s.banner].name+("  ·  맹세 %d"%count() if count() else "")

# ---- drawing
func draw(h,id,at,k,tint=Color.WHITE):
	var low = id in VOWS
	var i = (VOWS if low else BANNERS).keys().find(id)
	h.draw_texture_rect_region(SHEET,Rect2(at.round(),CELL*k),Rect2(Vector2(i,int(low))*CELL,CELL),tint)

# From the page of a new expedition everything can be chosen, from the camp it is only read.
func page(m,choose):
	var h = m.h
	var now = flag if choose else s.get("banner","")
	var sworn = vows if choose else s.get("vows",[])
	for i in BANNERS.size():
		var id = BANNERS.keys()[i]
		var e = BANNERS[id]
		var box = Rect2(24+i%4*310,98+int(i/4)*160,302,152)
		var on = open(id)
		var lit = now==id
		if choose and on:
			m.buttons.append([box,"banner",id])
		h.plate(box,m.GOLD if lit else m.LINE,Color("3a2a14f5") if lit else Color("0d1216"))
		var give = 3 if choose and on and h.sunk(box) else 0
		draw(h,id,box.position+Vector2(12,18+give),3,Color.WHITE if on else Color(.2,.2,.22))
		var x = box.position.x+94
		var y = box.position.y+34+give
		m.text(e.name,x,y,23,m.GOLD if lit else (m.TEXT if on else m.GRAY))
		if not on:
			m.text("%s %d"%[e.need[2],e.need[1]],x,y+34,19,m.GRAY)
			m.text("%d / %d"%[done(id),e.need[1]],x,y+62,20,m.TEAL)
			h.draw_rect(Rect2(x,y+74,190,5),Color("0a0d0f"))
			h.draw_rect(Rect2(x,y+74,190.0*done(id)/e.need[1],5),m.TEAL)
			continue
		y += 28
		for line in e.good:
			for part in m.lines(line,200,18):
				m.text(part,x,y,18,m.TEAL)
				y += 24
		if e.bad:
			m.text(e.bad,x,y,18,h.RED)
		if best(id):
			m.text(best(id),box.position.x+12,box.end.y-10,18,m.GRAY)
	m.text("맹세  %d / %d"%[sworn.size(),MOST],28,446,22,m.GOLD)
	m.text("맹세마다 결전 금화 +%d  ·  XP +%d     맹세 %d개  결전 유물 +1"%[COIN,LEARN,MOST],220,446,19,m.TEXT,1034,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in VOWS.size():
		var id = VOWS.keys()[i]
		var box = Rect2(24+i%4*310,460+int(i/4)*82,302,75)
		var lit = id in sworn
		if choose:
			m.buttons.append([box,"vow",id])
		h.plate(box,h.RED if lit else m.LINE,Color("35140ff5") if lit else Color("0d1216"))
		var give = 3 if choose and h.sunk(box) else 0
		draw(h,id,box.position+Vector2(12,10+give),2,Color.WHITE if lit else Color(.7,.7,.74))
		m.text(VOWS[id][0],box.position.x+72,box.position.y+30+give,21,m.GOLD if lit else m.TEXT)
		m.text(VOWS[id][1],box.position.x+72,box.position.y+57+give,18,h.RED if lit else m.GRAY)
	m.button(Rect2(470,628,340,72),"결정" if choose else "닫기","new" if choose else "camp",null,true)
