extends RefCounted
# Named heroic actions, one point of Might each, once per turn. The hero's own act (valor.gd) stands beside them.
# id -> [name, text]
const LIST = {
	"combat":["영웅의 전투","처치 시 추가 공격"],
	"strike":["영웅의 강타","결투 수치 +D6  ·  최대 10"],
	"defence":["영웅의 수비","다음 차례까지 피격 부상 6+"],
	"strength":["영웅의 힘","힘 +D3"],
	"challenge":["영웅의 도전","인접한 적 영웅과 2라운드 일대일  ·  승자 위력 +D3"],
	"march":["영웅의 행군","행동점 +1  ·  주변 3칸 아군 행동점 +2"],
	"shoot":["영웅의 사격","사격 2회"],
	"move":["영웅의 이동","다음 라운드 주변 3칸 아군 3명과 선행동"],
	"resolve":["영웅의 결의","주변 3칸 아군 마법 저항 +1"]
}
var g

func ready(u):
	u.done = {}
	u.foe = -1 # sworn single combat
	u.until = 0
	u.bulwark = 0
	u.van = 0 # called a heroic move
	u.shielded = 0 # extra die against magic
	u.menu = menu(u) if u.hero else []

func menu(u):
	var out = ["move","combat"]
	if u.shootRange>0:
		out.append("shoot")
	if u.f>=5:
		out.append("strike")
	if u.d>=6 or "shield" in u.weapon or u.f<4:
		out.append("defence")
	if u.f>=6:
		out.append("challenge")
	if u.a>=3 or u.weapon in ["twohanded","axe","mace"]:
		out.append("strength")
	if "mounted" in u.traits or u.weapon in ["banner","horn"] or u.f<5:
		out.append("march")
	if u.will>=3:
		out.append("resolve")
	return out.slice(0,6)

func rival(u):
	for v in g.units:
		if v.hp>0 and v.evil!=u.evil and v.hero and v.foe<0 and g.RULES.distance(v.cell,u.cell)==1:
			return v
	return null

func can(u,id):
	if u.m<1 or u.done.has(id) or id not in u.menu:
		return false
	match id:
		"challenge": return u.foe<0 and rival(u)!=null
		"shoot": return u.bow
		"combat": return u.chain==0
	return true

func why(u,id):
	return "사용 완료" if u.done.has(id) else ("위력 부족" if u.m<1 else "대상 없음")

func perform(u,id):
	u.m -= 1
	u.done[id] = true
	g.memo = []
	var V = g.valor
	match id:
		"combat": V.lend(u,u,"chain",1)
		"strike":
			var n = mini(randi_range(1,6),maxi(0,10-int(u.f)))
			V.lend(u,u,"f",n)
			g.say(u,"결투 +%d"%n,g.GREEN)
		"defence":
			V.lend(u,u,"bulwark",1)
			g.glow.at_unit(g.glow.WARD,u)
		"strength":
			var n = randi_range(1,3)
			V.lend(u,u,"s",n)
			g.say(u,"힘 +%d"%n,g.GREEN)
		"march":
			g.ap += 1
			for v in g.circle(u,3):
				if v!=u:
					v.rally += 2
					g.glow.at_unit(g.glow.BLESS,v)
					g.say(v,"행동점 +2",g.GREEN)
		"shoot": u.again += 1
		"move":
			u.van = 1
			g.say(u,"선행동",g.GREEN)
		"resolve":
			for v in g.circle(u,3):
				V.lend(u,v,"shielded",1)
				g.glow.at_unit(g.glow.WARD,v)
		"challenge":
			var v = rival(u)
			u.foe = v.serial
			v.foe = u.serial
			u.until = g.cycle+2
			v.until = g.cycle+2
			g.say(v,"일대일",g.RED)
			g.glow.at_unit(g.glow.MIGHT,v)
	g.glow.burn(u,.9)
	g.show_cutin(u,LIST[id][0])
	g.rebuild()

func alive(serial):
	return g.units.any(func(v):return v.serial==serial and v.hp>0)

# Single combat: nobody else may strike either of the two.
func barred(a,b):
	if a.foe>=0 and a.foe!=b.serial and alive(a.foe):
		return true
	return b.foe>=0 and b.foe!=a.serial and alive(b.foe)

func ended(winner,loser):
	if loser.foe==winner.serial:
		var n = randi_range(1,3)
		winner.m = mini(int(winner.m0)+3,winner.m+n)
		winner.foe = -1
		g.say(winner,"위력 +%d"%n,g.GOLD)

# With enemies about to come within reach, a lord may call his guard forward.
func plan(u):
	if u.hero and u.evil and u.m>=2 and can(u,"move") and g.circle(u,3).size()>=3 and g.valor.foes(u,5) and randf()<.18:
		perform(u,"move")

# The computer keeps a point for the dice and spends the rest where it tells.
func think(u,target):
	if not u.hero or u.m<2 or not target:
		return false
	var shoot = u.bow and g.RULES.distance(u.cell,target.cell)>1
	if shoot:
		if can(u,"shoot") and u.again==0 and randf()<.4:
			perform(u,"shoot")
			return true
		return false
	if can(u,"challenge") and target.hero and target==rival(u) and u.f>=target.f and randf()<.3:
		perform(u,"challenge")
		return true
	if can(u,"strike") and target.f>=u.f and target.f>=5 and randf()<.6:
		perform(u,"strike")
		return true
	if can(u,"combat") and target.hp<=1 and u.chain==0 and randf()<.45:
		perform(u,"combat")
		return true
	if can(u,"defence") and u.hp<=1 and g.arts.around(u,u.cell).size()>1 and randf()<.6:
		perform(u,"defence")
		return true
	return false
