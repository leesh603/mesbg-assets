extends RefCounted

# A signet is kept for this expedition only. The reward and its terms are
# rolled when the battle is won, never when a screen opens or a save loads.
const STEPS = [1,4,8,13,19,26,34,43,53,64]
const HOUSES = {
	"horse":["황금 들판","기병 결투 +1","efb355"],
	"star":["북방의 별","영웅 운명 +1","8fc5fb"],
	"oak":["참나무 방패","보병 결투 +1","94d397"],
	"fire":["꺼지지 않는 불","승리 시 추가 치료 1명","f08d6d"]
}
# Display name, family, existing item icon, single effect.
const BOOK = {
	"wind":["들판의 바람","horse","eored_spurs","기병 행동력 +1"],
	"lance":["창끝의 맹세","horse","rohan_lance","기병 힘 +1"],
	"saddle":["강철 안장","horse","rohan_saddle","기병 방어 +1"],
	"captain":["서부의 혈통","star","dunedain_star","영웅 권능 +1"],
	"watch":["별빛의 가호","star","galadriel_phial","영웅 의지 +1"],
	"hunt":["매의 눈","star","lorien_arrow","궁수 사거리 +1"],
	"wall":["방패의 벽","oak","gondor_shield","보병 방어 +1"],
	"arrow":["활시위의 노래","oak","galadhrim_quiver","궁수 명중 기준 1 감소"],
	"steel":["벼린 검날","oak","whetstone","근접 보병 힘 +1"],
	"coin":["난쟁이 금고","fire","thief_pouch","승리 시 금화 +15"],
	"herb":["왕의 풀","fire","healer_satchel","승리 시 치료 1명"],
	"banner":["모닥불 이야기","fire","war_pennant","출전병 승리 경험치 +2"]
}
const FOES = {"d":"방어","f":"결투","s":"힘"}
const FEE = 25

static func reset(s):
	s.signets = {held=[],claimed=[],offers=[],changed=false,deal="",bonus=0,burden=""}

static func pool(s):
	return BOOK.keys().filter(func(id):return id not in s.signets.held and id not in s.signets.offers)

static func draw(s):
	var deck = pool(s)
	deck.shuffle()
	s.signets.offers = deck.slice(0,3)

static func won(s):
	var v = s.signets
	var stage = int(s.cleared)
	v.offers = []
	v.changed = false
	v.bonus = 30+5*mini(8,stage/5)
	v.deal = FOES.keys().pick_random()
	if stage in STEPS and stage not in v.claimed:
		v.claimed.append(stage)
		draw(s)

static func redraw(s):
	var v = s.signets
	if not s.loot or not v.offers or v.changed or s.gold<FEE or pool(s).size()<3:
		return false
	s.gold -= FEE
	v.changed = true
	draw(s)
	return true

static func keep(s,id):
	var v = s.signets
	if not s.loot or id not in v.offers or id in v.held:return false
	v.held.append(id)
	v.offers = []
	return true

static func bargain(s):
	var v = s.signets
	if not s.loot or v.offers or v.burden or v.deal not in FOES:return false
	s.gold += int(v.bonus)
	v.burden = v.deal
	v.deal = ""
	return true

static func count(s,house):
	var n = 0
	for id in s.signets.held:
		if BOOK[id][1]==house:n+=1
	return n

static func friend(g,s,u):
	var have = s.signets.held
	if not have:return
	var riding = g.mounted(u.art)
	var foot = not riding and u.mm<50 and u.role not in ["beast","monster"]
	if riding:
		u.budget += int("wind" in have)
		u.s += int("lance" in have)
		u.d += int("saddle" in have)
		u.f += int(count(s,"horse")>=2)
	if foot:
		u.d += int("wall" in have)
		u.s += int("steel" in have and not u.bow)
		u.f += int(count(s,"oak")>=2)
	if u.bow:
		u.reach += int("hunt" in have)
		if "arrow" in have:u.shootValue = maxi(2,int(u.shootValue)-1)
	if u.hero:
		u.m += int("captain" in have)
		u.will += int("watch" in have)
		u.t += int(count(s,"star")>=2)
