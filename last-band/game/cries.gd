extends RefCounted
# The cry of a people. Once in a battle a captain with three of his own beside him in the host may raise it.
# It costs spirit and no action points; every people answers in its own way.
const RULES = preload("res://rules.gd")
const PRICE = 2 # spirit
const NEED = 4 # of one people, himself among them
const KIN = {"gondor":"gondor","dol_amroth":"gondor","numenor":"gondor","rohan":"rohan","dwarf":"dwarf","iron_hills":"dwarf","shire":"shire","arnor":"arnor","dead":"dead","ent":"ent","fangorn":"ent",
	"rivendell":"elf","elf":"elf","lothlorien":"elf","mirkwood":"elf","doriath":"elf"}
const LIST = {
	"gondor":["곤도르를 위하여","곤도르 전원 방어 +2  ·  용기 판정 통과  ·  다음 차례까지"],
	"rohan":["에오를의 후예여","로한 전원 다음 행동점 +3  ·  결투 주사위 +1"],
	"elf":["별빛의 화살","요정 궁수 전원 즉시 사격  ·  힘 3"],
	"dwarf":["바루크 카자드","드워프 인접 적 전원 4+ 넘어짐"],
	"shire":["샤이어여 깨어나라","호빗 전원 운명 +1  ·  가까운 적에게 돌팔매 힘 2"],
	"arnor":["북방의 별","아르노르 전원 부상 1회 재굴림  ·  다음 행동점 +1"],
	"dead":["맹세를 지켜라","망자 3칸 내 적 용기 판정  ·  실패 시 공포"],
	"ent":["엔트의 행진","엔트 전원 다음 행동점 +3  ·  힘 +1"],
	"men":["횃불을 들어라","동족 전원 다음 행동점 +2"],
	"dark":["채찍을 들어라","악의 세력 전원 다음 행동점 +3"]
}
var g

func people(u): return KIN.get(u.faction,"dark" if g.roster[u.id].side!="good" else "men")
func band(u):
	var k = people(u)
	return g.units.filter(func(v):return v.hp>0 and v.evil==u.evil and people(v)==k)
func info(u): return LIST[people(u)]

# Shown to a captain who has his people with him; raised once.
func known(u): return g.run.active and u.hero and not u.evil and (used() or band(u).size()>=NEED)
func used(): return g.run.job.get("cried",false)
func can(u): return known(u) and not used() and g.spirit[0]>=PRICE and not u.bound and g.phase=="ready"
func why(u): return "사용 완료" if used() else "기세 부족"

func shots(u): # who may loose, and at whom
	var out = []
	for v in band(u):
		if v.bow and not v.down and v.bound==0:
			var seen = g.units.filter(func(w):return w.hp>0 and w.evil!=v.evil and RULES.distance(v.cell,w.cell)<=int(v.reach) and g.land.sight(v.cell,w.cell) and not g.run.lords.sealed(w))
			if seen:
				out.append([v,seen.reduce(func(a,b):return a if a.hp*10+RULES.distance(a.cell,v.cell)<=b.hp*10+RULES.distance(b.cell,v.cell) else b)])
	return out

func touched(u): # how many it will move, for the forecast
	match people(u):
		"elf": return shots(u).size()
		"dwarf": return near(u,1).filter(func(w):return w.mm<60).size()
		"dead": return near(u,3).size()
	return band(u).size()

func near(u,far): return g.units.filter(func(w):return w.hp>0 and w.evil!=u.evil and band(u).any(func(v):return RULES.distance(v.cell,w.cell)<=far))

func raise(u):
	if not can(u):
		return false
	var mine = band(u)
	var k = people(u)
	g.run.job.cried = true
	g.arts.stir(false,-PRICE)
	g.memo = []
	g.glow.burn(u,1.1)
	for v in mine:
		g.glow.at_unit(g.glow.BLESS,v)
	match k:
		"gondor":
			for v in mine:
				g.valor.lend(u,v,"d",2)
				g.valor.lend(u,v,"calm",1)
				v.shaken = false
		"rohan":
			for v in mine:
				gain(u,v,3)
				v.rush = 1
		"elf":
			g.sound(preload("res://arrow_release.wav"),-3)
			for e in shots(u):
				if e[1].hp>0:
					g.glow.scar(e[1].cell,"arrow")
					g.supplies.strike(e[1],e[0],3)
		"dwarf":
			for w in near(u,1):
				g.glow.at_unit(g.glow.QUAKE,w,.8)
				if randi_range(1,6)>=4:
					g.topple(w)
			g.omens.jolt(5.0)
		"shire":
			for v in mine:
				v.t += 1
				var foes = g.units.filter(func(w):return w.hp>0 and w.evil!=v.evil and RULES.distance(v.cell,w.cell)<=4 and not g.run.lords.sealed(w))
				if foes:
					foes.sort_custom(func(a,b):return RULES.distance(v.cell,a.cell)<RULES.distance(v.cell,b.cell))
					g.supplies.strike(foes[0],v,2)
		"arnor":
			for v in mine:
				v.edge = maxi(1,int(v.edge))
				gain(u,v,1)
		"dead":
			for w in near(u,3):
				if not g.valor.steady(w):
					w.shaken = true
					g.say(w,"공포",g.RED)
		"ent":
			for v in mine:
				g.valor.lend(u,v,"s",1)
				gain(u,v,3)
		_:
			for v in mine:
				gain(u,v,3 if k=="dark" else 2)
	g.history.push_front("%s   함성   %s"%[u.name,LIST[k][0]])
	g.history = g.history.slice(0,10)
	g.show_cutin(u,LIST[k][0])
	g.profile.stale = true
	g.check_end()
	if u==g.current and g.phase=="ready" and not g.outcome:
		g.rebuild()
	return true

# He who calls feels it at once, the others when their turn comes.
func gain(u,v,n):
	if v==u and u==g.current:
		g.ap += n
	else:
		v.rally += n
	g.say(v,"행동점 +%d"%n,g.GREEN)

# Automatic play raises it when the lines have met.
func think(u):
	if not can(u):
		return false
	var met = g.units.any(func(v):return v.hp>0 and not v.evil and g.valor.engaged(v)) or people(u) in ["rohan","ent","men","dark"] and g.units.any(func(w):return w.hp>0 and w.evil and RULES.distance(u.cell,w.cell)<=6)
	return met and touched(u)>=3 and raise(u)
