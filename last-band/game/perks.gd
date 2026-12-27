extends RefCounted
# Specialties: one of three offered each time a fighter proves himself. What he has shapes how he is used.
# id -> [name, text, plain bonuses (company.add), who may take it]
const LIST = {
	"vigor":["강골","상처 +1",{w=1},""], "nimble":["경보","이동 +1",{budget=1},""], "nerve":["담력","용기 +2",{courage=2},""], "luck":["천운","운명 +1",{t=1},""],
	"duel":["검술","결투 +1",{f=1},""], "guard":["철벽","방어 +1",{d=1},""], "might":["투지","위력 +1",{m=1},"hero"], "sage":["명상","의지 +1",{will=1},"hero"],
	"free":["유연","교전 이탈 무료",{},"foot"], "craft":["숙련","기술 행동점 -1",{},""], "pincer":["협공수","협공 타격 +1",{},"melee"], "hill":["산악병","고지 비용 1  ·  고지 주사위 +1",{},""],
	"zeal":["고취","전투 시작 기세 +1",{},""], "reap":["수확","처치 시 기세 +1",{},""], "hunter":["괴수 사냥","괴수 부상 +1",{monster=1},""], "orcbane":["오크 사냥","오크 부상 +1",{orc=1},""],
	"stand":["버팀목","밀림 면역",{hold=1},"melee"], "tough":["질긴 가죽","피격 부상 -1",{tough=1},"melee"], "eye":["명사수","명중 +1",{shootValue=-1},"bow"], "far":["장거리","사거리 +1",{reach=1},"bow"],
	"ram":["충격 돌진","차지 타격 +1",{},"mounted"]
}
var r

func fits(id,u):
	match LIST[id][3]:
		"hero": return u.hero
		"foot": return not "mounted" in u.traits and not "flying" in u.traits
		"melee": return u.shootRange<=0
		"bow": return u.shootRange>0
		"mounted": return "mounted" in u.traits
	return true

# Ordinary fighters choose at each rank, heroes after 2, 6, 14 and 26 battles.
func earned(m):
	if r.g.roster[m.id].hero:
		return [2,6,14,26].filter(func(n):return int(m.battles)>=n).size()
	return r.rank_of(m)

func owed(m): return earned(m)-m.get("perks",[]).size()

func waiting():
	for i in r.state.army.size():
		if owed(r.state.army[i])>0:
			return i
	return -1

# The three on offer stay the same until one is taken.
func offer(m):
	if not m.has("perks"):
		m.perks = []
	var u = r.g.roster[m.id]
	if m.get("choice",[]).size()<3 or m.choice.any(func(id):return id in m.perks or not fits(id,u)):
		var pool = LIST.keys().filter(func(id):return id not in m.perks and fits(id,u))
		pool.shuffle()
		m.choice = pool.slice(0,3)
	return m.choice

func take(m,id):
	if id in offer(m) and owed(m)>0:
		m.perks.append(id)
		m.choice = []
		r.save()

func apply(u,m):
	for id in m.get("perks",[]):
		if LIST.has(id):
			u.perks.append(id)
			r.company.add(u,LIST[id][2])
