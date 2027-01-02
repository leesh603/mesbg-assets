extends RefCounted
# Doctrines: when the right men take the field and a key is at hand (one of some relics, or the standard),
# the band fights in another way. None of them is a plain +1. At most two at a time, the first ones that fit.
# What holds for a battle is kept in r.job.plays, so that losses do not break it and a kept battle knows it.
const RULES = preload("res://rules.gd")
const MOST = 2
# id: [name, picture of rulebook.gd, whom he counts, how many, how that reads, relics that open it, standard that opens it, what it does]
const LIST = {
	"eored":["에오레드","a:charge","horse",4,"기병",["horseshoe","eohere_horn","warbanner","valaroma","mearas_bridle"],"horse","돌격 처치 시 행동점 6 회복  ·  라운드 1회"],
	"volley":["화살비","d:shoot","bow",4,"궁수",["quiver","bard_string","arrow","elven_feather","amon_hen"],"bow","라운드 시작 시 일제 사격"],
	"phalanx":["방패벽","g:shield","shield",5,"방패병",["mithril","durin_axe","durin_crown","gaffer_spade","mazarbul"],"wall","옆 칸 방패병 있으면 피해 차단 시 적 넘어짐"],
	"ring":["포위망","s:bind","foot",8,"보병",["feast_cup","banner","horn","narsil","helm_horn"],"hired","아군 둘 이상 붙은 적 처치 시 인접 적 공포"],
	"council":["백색 회의","s:light","caster",2,"마법사",["narya","nenya","vilya","broken_staff","fireworks","palantir"],"","라운드 첫 마법 의지 소모 없음"],
	"khazad":["카자드 아이메누","d:strength","dwarf",5,"드워프",["durin_axe","thrain_key","thror_ring","mazarbul","durin_crown"],"","쓰러질 때 최후의 일격"],
	"ghosts":["숲의 유령","d:move","elf",4,"요정",["leaf_crown","cloak","luthien_cloak","elven_feather","phial"],"","공격 뒤 행동점 2로 이동"],
	"pact":["어둠의 계약","g:eye","any",1,"출전",["darkpact","morgul_shard","iron_crown","one_ring"],"","처치마다 힘 +1  ·  최대 +3"],
	"few":["마지막 동맹","m:morale","few",6,"출전",["second_breakfast","lembas","miruvor","red_book","ent_draught"],"few","라운드마다 전원 행동점 +2"],
	"kings":["왕들의 귀환","g:crown","hero",3,"영웅",["elessar","sceptre","crown_west","narsil","silmaril"],"crown","영웅 처치 시 3칸 내 아군 다음 행동점 +2"]
}
const PACT = 2 # so many of the dark things are needed
var r

func fits(kind,id):
	var u = r.g.roster[id] if r.g.roster.has(id) else {traits=[],mm=25,hero=false,faction="",weapon=""}
	match kind:
		"horse": return "mounted" in u.traits
		"bow": return u.get("shootRange",0)>0
		"shield":
			var kit = r.g.companies.kit(r.g.SHOWCASE.find(id))
			return "shield" in u.weapon or kit in RULES.SHIELDS and u.mm<50 and u.weapon not in ["bow","crossbow","staff"]
		"foot": return "mounted" not in u.traits and u.get("shootRange",0)<=0 and u.mm<50
		"caster": return u.hero and r.g.magic.BOOK.has(id)
		"dwarf": return u.faction in ["dwarf","erebor","iron_hills"]
		"elf": return u.faction in RULES.ELVES
		"hero": return u.hero
	return true

func men(id):
	var kind = LIST[id][2]
	return r.state.army.filter(func(m):return m.field and fits(kind,m.id)).size()

func manned(id):
	var n = men(id)
	return n in range(4,LIST[id][3]+1) if id=="few" else n>=LIST[id][3]

func keys(id): return LIST[id][5].filter(func(e):return e in r.state.relics).size()
func keyed(id): return keys(id)>=(PACT if id=="pact" else 1) or LIST[id][6]!="" and r.state.get("banner","")==LIST[id][6]

# Those that stand with the band as it is now.
func standing(): return LIST.keys().filter(func(id):return manned(id) and keyed(id)).slice(0,MOST)
func names(list=standing()): return "  ·  ".join(list.map(func(id):return LIST[id][0]))

# Relics that would open a doctrine the men are ready for come up a little more often.
func lure(pool):
	var out = []
	for id in LIST:
		if manned(id) and not keyed(id):
			out.append_array(LIST[id][5].filter(func(e):return e in pool and e not in r.hoard.CURSED))
	return out

# ---- in battle
func begin(): r.job.plays = standing()
func on(id): return r.active and id in r.job.get("plays",[])
func ours(): return r.g.units.filter(func(u):return u.hp>0 and not u.evil)
func foes(): return r.g.units.filter(func(u):return u.hp>0 and u.evil)
func dwarf(u): return fits("dwarf",u.id)

func turn():
	if not r.active or not r.job.get("plays",[]):
		return
	var g = r.g
	if on("few"):
		for u in ours():
			u.rally += 2
	if on("volley"):
		rain()

# All archers loose together at whom most of them can see.
func rain():
	var g = r.g
	var bows = ours().filter(func(u):return u.bow and not u.down and u.bound==0)
	var best = null
	var who = []
	for v in foes():
		if r.lords.sealed(v):
			continue
		var seen = bows.filter(func(u):return RULES.distance(u.cell,v.cell)<=int(u.reach) and g.land.sight(u.cell,v.cell))
		if seen.size()>who.size() or seen.size()==who.size() and best and v.hp<best.hp:
			best = v
			who = seen
	if not best or who.size()<2:
		return
	g.say(best,"화살비",g.GOLD)
	g.sound(preload("res://arrow_release.wav"),-3)
	for i in ceili(who.size()/2.0):
		if best.hp>0:
			g.glow.scar(best.cell,"arrow")
			g.supplies.strike(best,who[i],3)

func felled(killer,victim,res):
	var g = r.g
	if killer.evil:
		if on("khazad") and not victim.evil and dwarf(victim) and not res.get("ranged",false) and killer.hp>0:
			g.say(victim,"최후의 일격",g.GOLD)
			g.supplies.strike(killer,victim,int(victim.s)+1)
		return
	if on("eored") and killer.charge and is_same(killer,g.current) and not res.get("ranged",false) and int(killer.get("surged",-1))!=g.cycle:
		killer.surged = g.cycle
		killer.again += 1
		killer.surge = 6
		g.say(killer,"에오레드",g.GOLD)
	if on("ring") and ours().filter(func(u):return RULES.distance(u.cell,victim.cell)==1).size()>=2:
		for u in foes():
			if RULES.distance(u.cell,victim.cell)==1 and u.calm<=0 and not u.shaken:
				u.shaken = true
				g.say(u,"공포",g.RED)
	if on("pact") and int(killer.get("dark",0))<3:
		killer.dark = int(killer.get("dark",0))+1
		killer.s += 1
		g.say(killer,"힘 +1",g.GOLD)
	if on("kings") and killer.hero:
		for u in ours():
			if not is_same(u,killer) and RULES.distance(u.cell,killer.cell)<=3:
				u.rally += 2
				g.say(u,"다음 행동점 +2",g.GREEN)

# A blow that did nothing to a wall of shields throws the striker down.
func held(striker,victim,res):
	if not on("phalanx") or not striker.evil or victim.evil or victim.hp<=0 or res.get("ranged",false) or int(res.damage)>0 or not RULES.bears(victim):
		return
	if ours().any(func(u):return not is_same(u,victim) and RULES.bears(u) and RULES.distance(u.cell,victim.cell)==1):
		r.g.topple(striker)

# After his own blow: a few steps more for the elves. True when he keeps the turn.
func slip(u):
	if not on("ghosts") or u.evil or u.hp<=0 or u.bound>0 or r.g.hands_off(u) or int(u.get("slipped",-1))==r.g.cycle or not fits("elf",u.id):
		return false
	u.slipped = r.g.cycle
	r.g.ap = 2
	return true

func free_spell(u):
	if not on("council") or u.evil or int(u.get("counsel",-1))==r.g.cycle:
		return false
	u.counsel = r.g.cycle
	r.g.say(u,"의지 보존",r.g.GOLD)
	return true

# ---- the page
func page(m):
	var h = m.h
	var now = standing()
	var order = now+LIST.keys().filter(func(id):return id not in now and (manned(id) or keyed(id)))+LIST.keys().filter(func(id):return not manned(id) and not keyed(id))
	r.chronicle.book.r = r
	m.text("인원과 열쇠를 함께 갖추면 발동  ·  최대 %d"%MOST,34,128,20,m.TEXT)
	for i in order.size():
		var id = order[i]
		var e = LIST[id]
		var lit = id in now
		var box = Rect2(26+i%2*617,146+int(i/2)*110,611,103)
		h.plate(box,m.GOLD if lit else m.LINE,Color("3a2a14f5") if lit else Color("0f1417f0"))
		r.chronicle.book.picture(m,e[1],Rect2(box.position+Vector2(10,12),Vector2(78,78)))
		var x = box.position.x+102
		m.text(e[0],x,box.position.y+31,23,m.GOLD if lit else m.TEXT)
		m.text(e[7],x,box.position.y+59,h.fit(e[7],496,20),m.TEAL if lit else m.TEXT)
		var n = men(id)
		var ok = manned(id)
		m.text("%s %d / %d%s"%[e[4],n,e[3]," 이하" if id=="few" else ""],x,box.position.y+89,19,h.GREEN if ok else m.GRAY)
		var at = box.end.x-14
		for k in range(e[5].size()-1,-1,-1):
			at -= 40
			h.draw_texture_rect(m.texture("res://relics/relic_%s.png"%e[5][k]),Rect2(at,box.position.y+63,38,38),false,Color.WHITE if e[5][k] in r.state.relics else Color(.30,.29,.32))
		if e[6]:
			at -= 32
			r.oaths.draw(h,e[6],Vector2(at,box.position.y+66),1.2,Color.WHITE if r.state.get("banner","")==e[6] else Color(.35,.35,.38))
		m.text("열쇠%s"%(" %d"%PACT if id=="pact" else ""),at-76,box.position.y+89,19,h.GREEN if keyed(id) else m.GRAY,70,HORIZONTAL_ALIGNMENT_RIGHT)
