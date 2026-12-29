extends RefCounted
# Compatibility only for existing warband-3 rooms. New rooms use versus_campaign.gd.
# A power replaces the attack. Each slot is spent separately, even on a miss.
const Magic = preload("res://magic.gd")
const SLOTS = ["act","cast"]
const STATUS = {
	"":"", "ward":"수호 · 방어 +2", "march":"진군 · 이동 +1, 방어 +1",
	"command":"지휘 · 공격 +1, 방어 +1", "fury":"격노 · 공격 +1, 힘 +1",
	"veil":"빛 · 적 사격 -2", "aim":"조준 · 명중 +1", "dread":"공포 · 결투 -1, 공격 -1",
	"bind":"속박 · 이동 -1, 공격 -1", "weak":"쇠약 · 이동 -1, 힘 -1"
}
# Target class, description, maximum range. Shot deeds use weapon range.
const EFFECTS = {
	"duel":["melee","근접 · 공격 주사위 +1",1],
	"axe":["melee","근접 · 공격 주사위 +2",1],
	"sunder":["melee","근접 · 부상 굴림 +1",1],
	"slayer":["melee","공격 +1 · 패배 시 반격 1회로 제한",1],
	"crown":["melee","부상 굴림 +1 · 적 운명 무시",1],
	"horn":["melee","공격 +1 · 상대 공격 주사위 -1",1],
	"breaker":["melee","근접 · 부상 목표치 최대 4+",1],
	"hammer":["melee","근접 · 부상 목표치 최대 3+",1],
	"volley":["shot","명중 +1 · 명중 시 부상 굴림 2회",0],
	"triple":["shot","명중 +1 · 명중 시 부상 굴림 3회",0],
	"pierce":["shot","명중 +1 · 사격 힘 +2",0],
	"heal":["heal","부상당한 아군 체력 1 회복",5],
	"command":["ally","아군 공격 +1 · 방어 +1",3],
	"fury":["ally","아군 공격 +1 · 힘 +1",3],
	"march":["ally","아군 이동 +1 · 방어 +1",4],
	"ward":["ally","아군 방어 +2",4],
	"veil":["ally","아군을 향한 사격 명중 -2",4],
	"aim":["ally","아군 사격 명중 +1",4],
	"dread":["foe","적 결투 -1 · 공격 -1",4],
	"bind":["foe","적 이동 -1 · 공격 -1",5],
	"weak":["foe","적 이동 -1 · 힘 -1",5],
	"blast":["bolt","힘 6 · 방어 태세 무시",6],
	"dart":["bolt","힘 9 · 운명 허용",6],
	"flame":["bolt","힘 5 · 부상 굴림 2회",5],
	"flood":["bolt","힘 4 · 부상 굴림 3회",5],
	"chill":["bolt","시전 성공 시 피해 1 · 운명 허용",5]
}
const SPECIAL = {
	"aragorn":"command","glorfindel":"slayer","boromir":"horn","gimli":"axe",
	"theoden":"march","legolas":"triple","witchking":"crown","gandalf":"ward",
	"galadriel":"veil","saruman":"bind","imrahil":"fury","gothmog":"command",
	"sauron":"breaker","elrond":"heal","eomer":"sunder"
}
const SPELLS = ["blast","dart","flame","flood","chill","heal","light","wrath","fury","bind","wither","dread","curse","command"]
var lore = JSON.parse_string(FileAccess.get_file_as_string("res://lore.json"))
var magic = Magic.new()
var cache = {}

func deed(key,entry,u):
	if SPECIAL.has(key):return SPECIAL[key]
	var actions = " ".join(entry.actions)
	match entry.select.get_slice(":",0):
		"ally":
			if ".heal" in actions:return "heal"
			if ".aim" in actions:return "aim"
			if ".move" in actions:return "march"
			if ".strength" in actions or ".attacks" in actions:return "fury"
			if ".veil" in actions:return "veil"
			return "command" if ".reroll" in actions or ".rally" in actions else "ward"
		"foe":return "bind" if ".slow" in actions else "dread"
		"self":return "ward" if ".guard" in actions else "duel"
		"shot":
			if u.shootRange>0 and u.shootValue>0:return "volley" if ".volley" in actions else "pierce"
	if ".woundBonus" in actions:return "sunder"
	if ".cap.3" in actions:return "hammer"
	if ".cap.4" in actions:return "breaker"
	if ".protect" in actions:return "slayer"
	return "duel"

func describe(key,title,effect):
	var row = EFFECTS[effect]
	return {"key":key,"title":title,"effect":effect,"aim":row[0],"text":row[1],"reach":row[2]}

func book(id,u):
	if cache.has(id):return cache[id]
	var slots = {}
	if u.hero:
		var key = lore.heroes.get(id,"")
		if key:
			var entry = lore.acts[key]
			slots.act = describe(key,entry.name,deed(key,entry,u))
		else:
			slots.act = describe("","영웅의 전투","duel")
	var caster = {"id":id,"will":u.will}
	magic.ready(caster)
	for spell in SPELLS:
		if spell not in caster.spells:continue
		var effect = {"light":"veil","wrath":"weak","wither":"weak","curse":"dread","command":"bind"}.get(spell,spell)
		slots.cast = describe(spell,Magic.LIST[spell][0],effect)
		if slots.cast.aim=="bolt":
			slots.cast.difficulty = int(Magic.LIST[spell][1])
			slots.cast.text = "시전 %d+ · "%slots.cast.difficulty+slots.cast.text
		break
	cache[id] = slots
	return slots

static func modify(u,status):
	match status:
		"command":
			u.a += 1
			u.d += 1
		"fury":
			u.a += 1
			u.s += 1
		"ward":u.d += 2
		"march":
			u.budget = u.get("budget",0)+1
			u.d += 1
		"dread":
			u.a = maxi(1,u.a-1)
			u.f = maxi(1,u.f-1)
		"bind","weak":
			u.budget = u.get("budget",0)-1
			if status=="bind":u.a = maxi(1,u.a-1)
			else:u.s = maxi(1,u.s-1)
