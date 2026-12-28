extends RefCounted
# One-use items from the original's store, usable in the middle of a turn for two action points.
# name, price, who it is used on, range, text
const PRICE_AP = 2
const LIMIT = 8
const ITEMS = {
	"salve":["치유 연고",20,"ally",1,"상처 1 회복"],
	"bandage":["전장 붕대",15,"ally",1,"이번 전투 전사 방지"],
	"athelas_leaf":["아쓸라스 잎",45,"ally",2,"상처 1 회복  ·  공포 면역"],
	"lembas":["렘바스",60,"ally",1,"상처 전부 회복"],
	"cram":["크람",20,"self",0,"행동점 +2"],
	"miruvor":["미루보르",40,"self",0,"행동점 +4"],
	"old_toby":["늙은 토비",25,"ally",2,"의지 +1  ·  공포 면역"],
	"ent_water":["엔트의 샘물",35,"ally",1,"힘 +2"],
	"dark_berry":["머크우드 열매",25,"ally",1,"결투 +2"],
	"king_oath":["왕의 서약인장",45,"hero",2,"위력 +1"],
	"beorn_mead":["베오른 벌꿀술",45,"circle",2,"주변 아군 결투 +1  ·  공포 면역"],
	"anduin_mist":["안두인 안개병",35,"circle",2,"주변 아군 피사격 명중 -1"],
	"elven_rope":["엘프 밧줄",30,"foe",4,"행동점 -3  ·  공격 -1"],
	"hithlain_hook":["히슬라인 갈고리",35,"empty",4,"4칸 도약"],
	"net":["가시 그물",30,"foe",3,"프론"],
	"dorwinion":["도르위니온주",55,"foe",3,"1턴 수면"],
	"harad_dart":["하라드 독침",35,"foe",5,"힘 5 타격"],
	"firecracker":["간달프의 폭죽",40,"tile",4,"주변 1칸 공포  ·  행동점 -3"],
	"master_flame":["에레보르 화염병",55,"tile",4,"주변 1칸 힘 4 타격"]
}
var g

func bag():
	return g.run.state.get("bag",{})

func total():
	var n = 0
	for id in bag():
		n += int(bag()[id])
	return n

func gain(id,n=1):
	if total()+n>LIMIT:
		return false
	bag()[id] = int(bag().get(id,0))+n
	return true

func held():
	return ITEMS.keys().filter(func(id):return bag().get(id,0)>0)

func cells(u,id):
	var item = ITEMS[id]
	var out = {}
	for c in g.cells:
		if g.RULES.distance(c,u.cell)>item[3]:
			continue
		var who = g.occupant(c)
		match item[2]:
			"self","circle":
				if c==u.cell:
					out[c] = true
			"ally","hero":
				if who and who.evil==u.evil and (item[2]=="ally" or who.hero) and (id not in ["salve","lembas"] or who.hp<who.w):
					out[c] = true
			"foe":
				if who and who.evil!=u.evil and g.land.sight(u.cell,c) and works(id,who):
					out[c] = true
			"empty":
				if not who and c not in g.land.blocks and c not in g.land.fires and not (g.run.siege.on and g.run.siege.solid(c)):
					out[c] = true
			"tile":
				if c not in g.land.blocks and g.land.sight(u.cell,c):
					out[c] = true
	return out

# Great beasts and lords neither trip nor nod off.
func works(id,v):
	match id:
		"net": return not v.down and v.mm<60 and "mounted" not in v.traits and "flying" not in v.traits
		"dorwinion": return v.mm<60 and not v.leader and not is_same(v,g.run.boss) and v.bound==0
	return true

func price(id): return g.run.company.ask(ITEMS[id][1])

func area(u,id,c):
	match ITEMS[id][2]:
		"circle": return g.cells.filter(func(q):return g.RULES.distance(q,u.cell)<=ITEMS[id][3])
		"tile": return [c]+g.RULES.neighbours(c).filter(func(q):return q in g.cells)
	return [c]

func use(u,id,c):
	var v = g.occupant(c)
	var F = g.glow
	bag()[id] = int(bag()[id])-1
	g.ap -= PRICE_AP
	match id:
		"salve","athelas_leaf","lembas":
			var n = mini(int(v.w)-v.hp,9 if id=="lembas" else 1)
			v.hp += n
			if id=="athelas_leaf":
				v.shaken = false
				g.valor.lend(u,v,"calm",1)
			F.at_unit(F.HEAL,v,1.15)
			g.say(v,"+%d"%n if n else "회복 완료",g.GREEN)
		"bandage":
			v.safe = true
			F.at_unit(F.HEAL,v)
			g.say(v,"전사 방지",g.GREEN)
		"miruvor":
			g.ap += 4
			F.at_unit(F.BLESS,u)
			g.say(u,"행동점 +4",g.GREEN)
		"cram":
			g.ap += 2
			F.at_unit(F.HEAL,u)
			g.say(u,"행동점 +2",g.GREEN)
		"old_toby":
			v.will += 1
			v.shaken = false
			g.valor.lend(u,v,"calm",1)
			F.at_unit(F.SMOKE,v,.9)
			g.say(v,"의지 +1",g.GREEN)
		"ent_water":
			g.valor.lend(u,v,"s",2)
			F.at_unit(F.BLESS,v)
			g.say(v,"힘 +2",g.GREEN)
		"hithlain_hook":
			u.slide = {from=g.pos(u.cell),at=g.clock}
			u.cell = c
			u.moved = true
			F.at_cell(F.SMOKE,c,.9)
		"net":
			F.at_unit(F.SNARE,v)
			g.topple(v,true)
		"dorwinion":
			v.bound = 1
			F.at_unit(F.SMOKE,v)
			g.say(v,"수면",g.GOLD)
		"firecracker":
			F.at_cell(F.BLAST,c,1.4)
			F.flash(Color("ffd070"),.25)
			for q in area(u,id,c):
				var w = g.occupant(q)
				if w and w.evil!=u.evil and w.calm<=0:
					w.shaken = true
					g.say(w,"공포",g.RED)
		"dark_berry":
			g.valor.lend(u,v,"f",2)
			F.burn(v,.9)
			g.say(v,"결투 +2",g.GREEN)
		"king_oath":
			v.m += 1
			F.at_unit(F.BLESS,v)
			g.say(v,"위력 +1",g.GOLD)
		"beorn_mead","anduin_mist":
			for w in g.circle(u,2):
				if id=="beorn_mead":
					g.valor.lend(u,w,"f",1)
					g.valor.lend(u,w,"calm",1)
					F.at_unit(F.BLESS,w)
				else:
					g.valor.lend(u,w,"veil",1)
					F.at_unit(F.SMOKE,w,1.2)
				g.say(w,"결투 +1" if id=="beorn_mead" else "은폐",g.GREEN)
		"elven_rope":
			v.shaken = true
			g.valor.lend(u,v,"a",-1 if v.a>1 else 0)
			F.at_unit(F.SNARE,v)
			g.say(v,"속박",g.RED)
		"harad_dart":
			F.at_unit(F.FLARE,v,.8)
			strike(v,u,5)
		"master_flame":
			F.at_cell(F.BLAST,c,1.9)
			F.scar(c,"scorch")
			if c not in g.land.hills and c not in g.land.woods:
				g.land.fires[c] = true
			F.flash(Color("ff9a3a"),.28)
			for q in area(u,id,c):
				var w = g.occupant(q)
				if w and w.evil!=u.evil:
					strike(w,u,4)
	var loud = id in ["harad_dart","master_flame","firecracker"]
	g.sound(preload("res://arrow_impact.wav") if id=="harad_dart" else (preload("res://axe_hit.wav") if id in ["master_flame","firecracker"] else (preload("res://heal.wav") if id in ["salve","athelas_leaf","lembas","bandage","cram","old_toby"] else preload("res://cast.wav"))))
	if loud and g.run.state.get("shake",true):
		g.shake = 8.0 if id=="master_flame" else 3.0
		g.kick = Vector2.DOWN
	g.run.save()

func strike(v,u,s):
	if g.RULES.pierces(clampi(g.RULES.wound(s,v.d)+v.tough,2,g.RULES.WORST)):
		g.hurt(v,u,1)
	else:
		g.say(v,"막음",g.PALE)
