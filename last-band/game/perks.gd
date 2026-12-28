extends RefCounted
# Specialties: one of three offered each time a fighter proves himself. What he has shapes how he is used.
# id -> [name, text, plain bonuses (company.add), who may take it]
const LIST = {
	"vigor":["강골","상처 +1",{w=1},""], "nimble":["경보","이동 +1",{budget=1},""], "nerve":["담력","용기 +2",{courage=2},""], "luck":["천운","운명 +1",{t=1},""],
	"duel":["검술","결투 +1",{f=1},""], "guard":["철벽","방어 +1",{d=1},""], "might":["투지","위력 +1",{m=1},"hero"], "sage":["명상","의지 +1",{will=1},"hero"],
	"free":["유연","교전 이탈 무료",{},"foot"], "craft":["숙련","기술 행동점 -1",{},""], "pincer":["협공수","협공 타격 +1",{},"melee"], "hill":["산악병","고지 비용 1  ·  고지 주사위 +1",{},""],
	"zeal":["고취","전투 시작 기세 +1",{},""], "reap":["수확","처치 시 기세 +1",{},""], "hunter":["괴수 사냥","괴수 부상 +1",{monster=1},""], "orcbane":["오크 사냥","오크 부상 +1",{orc=1},""],
	"stand":["버팀목","밀림 면역",{hold=1},"melee"], "tough":["질긴 가죽","피격 부상 -1",{tough=1},"melee"], "eye":["명사수","명중 +1",{shootValue=-1},"bow"], "far":["장거리","사거리 +1",{reach=1},"bow"],
	"ram":["충격 돌진","차지 타격 +1",{},"mounted"],
	# Names a fighter makes for himself, see NAMES. Never on offer.
	"orc1":["오크 사냥꾼","오크 부상 +1",{orc=1},"title"], "orc2":["오크 학살자","오크 부상 +1  ·  결투 +1",{orc=1,f=1},"title"],
	"man1":["변절자 사냥꾼","인간 부상 +1",{man=1},"title"], "man2":["군단 파괴자","인간 부상 +1  ·  결투 +1",{man=1,f=1},"title"],
	"monster1":["괴수 사냥꾼","괴수 부상 +1",{monster=1},"title"], "monster2":["괴수의 재앙","괴수 부상 +1  ·  피격 부상 -1",{monster=1,tough=1},"title"],
	"hero1":["대장 사냥꾼","용기 +2",{courage=2},"title"], "hero2":["왕들의 파멸자","용기 +2  ·  부상 1회 재굴림",{courage=2,edge=1},"title"],
	"shot1":["명궁","명중 재굴림",{aimed=1},"title"], "shot2":["신궁","명중 재굴림  ·  사격 힘 +1",{aimed=1,pull=1},"title"],
	"charge1":["선봉","결투 +1",{f=1},"title"], "charge2":["돌격대장","결투 +1  ·  힘 +1",{f=1,s=1},"title"]
}
# What he has slain -> how many for the first and for the second name. Rarer deeds come first.
const NAMES = {"hero":[4,10],"monster":[4,10],"charge":[8,20],"shot":[12,35],"orc":[12,35],"man":[12,35]}
var r

func fits(id,u):
	match LIST[id][3]:
		"hero": return u.hero
		"foot": return not "mounted" in u.traits and not "flying" in u.traits
		"melee": return u.shootRange<=0
		"bow": return u.shootRange>0
		"mounted": return "mounted" in u.traits
		"title": return false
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

# The greater name counts, then the rarer deed. Only one is worn.
func title(m):
	var first = ""
	for key in NAMES:
		var n = int(m.get("tale",{}).get(key,0))
		if n>=NAMES[key][1]:
			return key+"2"
		if n>=NAMES[key][0] and not first:
			first = key+"1"
	return first

func title_name(m): return LIST[title(m)][0] if title(m) else ""

# The closest name still to be won: [name, slain, needed]
func ahead(m):
	var best = []
	var most = 0.0
	for key in NAMES:
		var n = int(m.get("tale",{}).get(key,0))
		for k in 2:
			if n<NAMES[key][k]:
				if n/float(NAMES[key][k])>most:
					most = n/float(NAMES[key][k])
					best = [LIST[key+str(k+1)][0],n,NAMES[key][k]]
				break
	return best

func apply(u,m):
	for id in ([title(m)] if title(m) else [])+m.get("perks",[]):
		if LIST.has(id):
			u.perks.append(id)
			r.company.add(u,LIST[id][2])
