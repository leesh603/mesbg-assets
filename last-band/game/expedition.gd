extends RefCounted

# Save the camp, never a half-resolved action. Re-entry restarts the encounter.
const DRILLS = {f="fight",s="strength",d="defence",a="attacks",w="wounds"}
const PRICES = [60,100,180,300]
const LEVELS = ["easy","normal","hard","despair"]
const TITLES = ["쉬움","보통","어려움","절망"]
const TASKS = {
	"defense":"방어선 사수", "annihilation":"적 전멸", "hold":"거점 점령",
	"purge":"소굴 파괴", "survive":"5라운드 생존", "commander":"적장 처치",
	"breakthrough":"방어선 돌파","rescue":"포로 구출","escort":"수레 호송","scouting":"정찰"
}
const GOALS = {
	"defense":"적 2명 진입 전 섬멸", "annihilation":"모든 적 처치", "hold":"거점 우세 3회",
	"purge":"고블린 소굴 2곳 파괴", "survive":"5라운드까지 생존", "commander":"적장 전원 처치",
	"breakthrough":"동쪽 끝에 아군 2명", "rescue":"포로 확보 후 3라운드", "escort":"수레 인접 호위로 동진", "scouting":"정찰 지점 3곳 방문"
}
const PROPS = {
	"defense":preload("res://expedition/terr_barricade.webp"),
	"hold":preload("res://expedition/terr_brazier.webp"),
	"purge":preload("res://expedition/terr_orc_camp.webp"),
	"rescue":preload("res://expedition/terr_cage.webp"),
	"scouting":preload("res://expedition/terr_map_table.webp"),
	"escort":preload("res://expedition/terr_cart.webp")
}
const FACTIONS = [
	{name="곤도르",support="boromir",map="black_gate",army=["imrahil","warrior_minas_tirith","gondor_archer","warrior_minas_tirith","gondor_archer","warrior_minas_tirith"]},
	{name="로한",support="eomer",map="helms_deep",army=["theoden_foot","rohan_rider","rohan_swordshield","rohan_swordshield","rohan_rider","rohan_rider"]},
	{name="모르도르",support="gothmog",map="minas_morgul",army=["witchking_foot_mace","orc_sword","orc_archer","warg_rider","orc_sword","orc_captain"]},
	{name="아이센가드",support="lurtz",map="orthanc",army=["saruman","uruk_berserker","uruk_swordshield","uruk_berserker","uruk_swordshield","uruk_swordshield"]}
]
var faction = -1
var opponent = 2
const LEADERS = ["glorfindel_foot","glorfindel_mounted","imrahil","theoden_foot","aragorn","boromir","legolas","gimli","gandalf"]
const MAX_ARMY = 12
const ALLY = [Vector2i(5,5),Vector2i(4,2),Vector2i(3,7),Vector2i(5,8),Vector2i(3,4),Vector2i(1,6),
	Vector2i(2,1),Vector2i(1,9),Vector2i(4,10),Vector2i(1,3),Vector2i(5,0),Vector2i(0,5)]
const FRONT = [Vector2i(10,5),Vector2i(11,2),Vector2i(10,8),Vector2i(14,4),Vector2i(13,7),
	Vector2i(14,1),Vector2i(14,9),Vector2i(12,4),Vector2i(12,9),Vector2i(15,6)]
var data = JSON.parse_string(FileAccess.get_file_as_string("res://campaign.json"))
var file = "user://warband-v1.json"
var state = {}
var active = false
var screen = "camp"
var alert = ""
var g
var map
var job
var allies = []
var pending = []
var marked = []
var progress = 0
var rescued = false
var cart = Vector2i(2,5)
var last_reward = 0
var warning = []
var boss

func setup(game):
	screen = "camp"
	g = game
	if FileAccess.file_exists(file):
		var old = JSON.parse_string(FileAccess.get_file_as_string(file))
		if old is Dictionary and old.get("version")==1 and old.get("army") is Array and old.army.size()>0 and old.get("difficulty") in LEVELS and int(old.get("cleared",-1)) in range(71):
			if old.army.all(func(u):return u is Dictionary and u.get("id") in g.roster):
				state = old
	if not state:
		fresh()
	if not state.has("relics"):
		state.relics = []
	for member in state.army:
		if not member.has("drills"):
			member.drills=[]
	g.speed = int(state.speed)
	refresh()

func fresh():
	state = {version=1,army=[],relics=[],gold=data.gold,cleared=0,bought=0,difficulty="normal",sound=true,speed=1}
	for id in [LEADERS[0],"warrior_minas_tirith","gondor_archer","warrior_minas_tirith","gondor_archer"]:
		enlist(id)

func refresh():
	job = data.stages[state.difficulty][mini(state.cleared,69)]
	map = load("res://expedition/%s.jpg"%job.map)

func save():
	state.speed = g.speed
	var f = FileAccess.open(file+".tmp",FileAccess.WRITE)
	if not f:
		alert = "저장 실패"
		return
	f.store_string(JSON.stringify(state))
	f.close()
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(file+".tmp"),ProjectSettings.globalize_path(file))!=OK:
		alert = "저장 실패"

func skirmish(player,enemy):
	faction = player
	opponent = enemy
	active = false
	screen = "deploy"
	map = load("res://expedition/%s.jpg"%FACTIONS[player].map)
	cart = g.ZERO
	var army = FACTIONS[player].army
	var rivals = FACTIONS[enemy].army
	g.team = [FACTIONS[player].support, FACTIONS[enemy].support]
	g.units.clear()
	for i in maxi(army.size(),rivals.size()):
		for side in 2:
			var ids = rivals if side else army
			if i>=ids.size():
				continue
			var u = g.make_unit(ids[i],FRONT[i] if side else ALLY[i])
			u.evil = side==1
			u.facing = -1 if u.evil else 1
			u.leader = i==0 and u.evil
	g.prepare()

func camp():
	faction = -1
	screen = "camp"
	g.showcase_index = -1
	g.side = -1
	g.auto = false
	active = false
	refresh()
	save()

func limit_points():
	return int(data.limit+state.bought*data.step)

func points():
	var total = 0
	for u in state.army:
		if u.field:
			total += int(g.roster[u.id].points)
	return total

func field_count():
	return state.army.filter(func(u):return u.field).size()

func owns(id,except=-1):
	var key = g.roster[id].unique
	for i in state.army.size():
		if i!=except and key and key==g.roster[state.army[i].id].unique:
			return true
	return false

func enlist(id):
	var field = points()+g.roster[id].points<=limit_points() and field_count()<MAX_ARMY
	var drill = 0
	for r in data.reinforcements:
		if state.cleared>=r.cleared:
			drill = int(r.rank)
	state.army.append({id=id,field=field,xp=0,battles=0,drills=[],drill=drill,x=-1,y=-1})

func hire(id):
	var u = g.roster[id]
	if u.side!="good" or owns(id) or state.gold<u.price:
		alert = "보유 중" if owns(id) else "금화 부족"
		return
	state.gold -= u.price
	enlist(id)
	alert = "출전 합류" if state.army.back().field else "예비대 합류"
	save()

func unlock(id):
	var item = data.relics[id]
	var cost = PRICES[int(item.rarity)]
	if id in state.relics or item.unlock>state.cleared or state.gold<cost:
		return
	state.relics.append(id)
	state.gold-=cost
	save()

func drill_cost(member):
	return 40+member.drills.size()*25

func train(member,stat):
	if stat not in DRILLS or member.drills.count(stat)>=data.caps[DRILLS[stat]]:
		return
	var cost = drill_cost(member)
	if state.cleared==0:
		return
	if state.gold<cost:
		alert = "금화 부족"
		return
	state.gold-=cost
	member.drills.append(stat)
	save()

func expand():
	var cost = 45+25*state.bought
	if state.gold<cost:
		alert = "금화 부족"
		return
	state.gold-=cost
	state.bought+=1
	save()

func toggle(i):
	var u = state.army[i]
	if u.field and field_count()==1:
		alert = "최소 1명 출전"
	elif not u.field and (points()+g.roster[u.id].points>limit_points() or field_count()>=MAX_ARMY):
		alert = "출전 한도 초과"
	else:
		u.field = not u.field
		u.x = -1
		save()

func rank_of(member):
	if g.roster[member.id].hero:
		return 0
	var rank = int(member.drill)
	for v in data.veterancy:
		if member.xp>=v.xp and member.battles>=v.battles:
			rank = maxi(rank,v.rank)
	return rank

func can_promote(member):
	var e = data.promotions.get(member.id)
	return e!=null and member.xp>=e.xp and member.battles>=e.battles

func change(i,id):
	var member = state.army[i]
	if owns(id,i):
		alert = "보유 중"
		return
	if member.field and points()-g.roster[member.id].points+g.roster[id].points>limit_points():
		alert = "포인트 초과"
		return
	if not (i==0 and state.cleared==0 and id in LEADERS) and not (can_promote(member) and id in data.promotions[member.id].targets):
		return
	member.id = id
	screen = "camp"
	save()

func start():
	if state.cleared>=70 or not field_count() or points()>limit_points():
		return
	active = true
	faction = -1
	g.team = ["boromir","orc_captain"]
	screen = "deploy"
	progress = 0
	rescued = false
	last_reward = 0
	cart = Vector2i(2,5)
	marked = []
	warning = []
	boss = null
	match job.mission:
		"defense": marked = [Vector2i(2,5)]
		"hold": marked = [Vector2i(8,5)]
		"rescue": marked = [Vector2i(11,5)]
		"purge": marked = [Vector2i(12,2),Vector2i(12,8)]
		"scouting": marked = [Vector2i(7,2),Vector2i(8,9),Vector2i(13,5)]
		"escort": marked = [cart]
		"breakthrough":
			for y in g.BOARD.y:
				marked.append(Vector2i(16,y))
	allies = state.army.filter(func(u):return u.field)
	var occupied = []
	var cells = []
	for m in allies:
		var c = Vector2i(m.x,m.y)
		if c not in g.cells or c.x>5 or c in occupied or c==cart:
			c = g.ZERO
		else:
			occupied.append(c)
		cells.append(c)
	for i in allies.size():
		if cells[i]==g.ZERO:
			for c in ALLY:
				if c not in occupied:
					cells[i]=c
					occupied.append(c)
					break
	pending = job.ids.duplicate()
	var leaders = job.bossAll if job.boss else []
	if job.mission=="commander" and not leaders:
		leaders = ["uruk_captain" if job.n>8 else "orc_captain"]
	for id in leaders:
		pending.erase(id)
	pending = leaders+pending
	g.units.clear()
	for i in maxi(allies.size(),mini(FRONT.size(),pending.size())):
		if i<allies.size():
			var u = g.make_unit(allies[i].id,cells[i])
			u.member = allies[i]
			u.rank = rank_of(u.member)
			for stat in u.member.drills:
				u[stat]+=1
			u.relics = state.relics
			u.hp = int(u.w)
			if "horseshoe" in state.relics and "mounted" in u.traits:
				u.budget+=1
			if u.bow and not u.caster and "elven_feather" in state.relics:
				u.shootValue = maxi(2,u.shootValue-1)
			if u.rank>=2:
				u.d+=1
				u.f+=1
			if u.rank>=3:
				u.w+=1
				u.hp+=1
				u.a+=int(not u.bow)
		if i<FRONT.size() and pending:
			var enemy = g.make_unit(pending.pop_front(),FRONT[i])
			enemy.leader = i<leaders.size()
			if i==0 and job.boss:
				boss = enemy
	g.prepare()
	save()

func place(c):
	if c not in g.cells or c.x>5 or c==cart:
		return
	var unit = g.occupant(c)
	if unit:
		g.current = unit
	else:
		g.current.cell = c

func fight():
	for u in g.units:
		if active and not u.evil:
			u.member.x = u.cell.x
			u.member.y = u.cell.y
	g.index = 0
	g.begin()
	screen = ""
	save()

func finish(win):
	if g.outcome:
		return
	g.outcome = "승리" if win else "패배"
	if win:
		var xp = data.experience
		for u in g.units:
			if u.evil:
				continue
			u.member.battles+=1
			u.member.xp+=xp.participation+(xp.survival if u.hp>0 else 0)+mini(u.kills*xp.kill,xp.killCapPerBattle)
		last_reward = int(job.reward)+10*int("numenor_map" in state.relics)
		state.gold+=last_reward
		state.cleared+=1
		save()

func alive(evil):
	return g.units.filter(func(u):return u.hp>0 and u.evil==evil)

func near(group,c):
	return group.filter(func(u):return g.RULES.distance(u.cell,c)<=1).size()

func check():
	var good = alive(false)
	var bad = alive(true)
	if not good:
		finish(false)
	elif not pending and not bad:
		finish(true)
	elif job.mission=="commander" and not bad.any(func(u):return u.leader):
		finish(true)
	elif job.mission in ["scouting","purge"]:
		for u in good:
			marked.erase(u.cell)
		if not marked:
			finish(true)
	elif job.mission=="breakthrough" and good.filter(func(u):return u.cell.x>=16).size()>=mini(2,good.size()):
		finish(true)

func round_end():
	check()
	if g.outcome:
		return
	var good = alive(false)
	var bad = alive(true)
	match job.mission:
		"defense":
			if near(bad,marked[0])>=2:
				finish(false)
		"hold","rescue":
			var friends = near(good,marked[0])
			var enemies = near(bad,marked[0])
			if job.mission=="hold":
				progress = maxi(0,progress+(1 if friends>enemies else -1))
			else:
				rescued = rescued or (friends>0 and enemies==0)
				progress+=int(rescued)
			if progress>=3:
				finish(true)
		"survive":
			if g.cycle>=5:
				finish(true)
		"escort":
			if near(good,cart)>0 and not near(bad,cart):
				cart.x+=2
				marked = [cart]
				if cart.x>=16:
					finish(true)
	if g.outcome:
		return
	var patient = good[0]
	for u in good:
		u.ward_used = false
		if u.w-u.hp>patient.w-patient.hp:
			patient=u
	if "narya" in state.relics and patient.hp<patient.w:
		patient.hp+=1
	if boss and boss.hp>0:
		if warning:
			for u in good:
				if u.cell in warning:
					u.hp = maxi(0,u.hp-1)
			warning.clear()
			check()
			if g.outcome:
				return
		else:
			var c = good[0].cell
			warning = [c]+g.RULES.neighbours(c)
	# Reinforcements replace losses. Append only at round boundaries.
	for y in [5,1,9,3,7,0,10,2,8,4,6]:
		if not pending or alive(true).size()>=FRONT.size():
			break
		var c = Vector2i(16,y)
		if not g.occupant(c):
			g.make_unit(pending.pop_front(),c)

func goal():
	match job.mission:
		"hold","rescue": return "%s  %d/3"%[TASKS[job.mission],progress]
		"scouting": return "정찰  %d/3"%(3-marked.size())
		"purge": return "소굴 파괴  %d/2"%(2-marked.size())
		"defense": return "방어선  %d/2"%near(alive(true),marked[0])
		"survive": return "생존  %d/5"%g.cycle
	return TASKS[job.mission]
