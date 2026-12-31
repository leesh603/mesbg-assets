extends RefCounted
# A deployment tool. Never changes unit order, stats, or the saved positions
# until the normal start-battle action. Coordinates are odd-row offset hexes.
const NAMES = ["방패벽","쐐기진","분산진"]
const HELP = ["방패병 전열  ·  창병과 궁수는 후방","중앙 돌파  ·  기병과 영웅이 선봉","간격 확보  ·  광역 마법과 포격에 대비"]
var original = []
var selected = -1

func clear():
	original = []
	selected = -1

func suggest(r):
	if r.job.mission in ["scouting","purge"] or r.job.modifier=="rain":return 2
	if r.job.mission in ["breakthrough","commander"]:return 1
	return 0

func ranker(u,k):
	if u.bow and not u.hero:return 3
	if k==1:
		if "mounted" in u.traits or u.hero:return 0
		return 3 if u.bow or "banner" in u.traits else 2
	if "shield" in u.weapon or u.guard or "shield" in u.traits:return 0
	if u.bow or "banner" in u.traits:return 3
	if "spear" in u.traits or "pike" in u.traits:return 2
	return 1

func score(g,u,kind,cell,placed):
	var rank = ranker(u,kind)
	var y = absi(cell.y-5)
	var x = cell.x+.5*(cell.y%2)
	var front = 5.35
	if kind==1:front -= y*.64
	var ideal = front-[0,.25,1.2,2.8][rank]
	var cost = absf(ideal-x)*4+y*(1.15 if kind==1 else .6)
	var top = g.pos(cell).y-g.height(u)
	if top<96 or top<268 and g.pos(cell).x<387:cost += 80
	if cell in g.land.hills and u.bow:cost -= 3
	if cell in g.land.woods and u.bow:cost -= 1.5
	if kind==0 and g.run.job.mission=="escort" and placed.size()<2:
		cost += g.RULES.distance(cell,g.run.cart)*8
	for other in placed:
		if g.RULES.distance(cell,other)==1:
			cost += 16 if kind==2 else 1.0
			if absf(g.pos(other).x-g.pos(cell).x)<45:cost += 5 if u.mm>=40 or g.height(u)>105 else 2
	return cost

func arrange(r,kind):
	if r.screen!="deploy" or not r.active or r.siege.on or kind< -1 or kind>=NAMES.size():return false
	var g = r.g
	var allies = r.alive(false)
	var group = allies.filter(func(u):return not u.get("guest",false))
	if not group:return false
	if kind==-1:
		if original.size()!=allies.size():return false
		for i in allies.size():allies[i].cell = original[i]
		clear()
	else:
		var pool = g.cells.filter(func(c):return c.x<=r.edge() and c!=r.cart and c not in g.land.blocks and c not in g.land.pits and c not in g.land.fires and not r.sites.at(c))
		for u in g.units:
			if u.evil or u.get("guest",false):pool.erase(u.cell)
		if pool.size()<group.size():
			r.alert = "배치 공간 부족"
			return false
		if not original:original = allies.map(func(u):return u.cell)
		group.sort_custom(func(a,b):
			var left = ranker(a,kind)*100-a.d*4-int(a.hero)
			var right = ranker(b,kind)*100-b.d*4-int(b.hero)
			return left<right if left!=right else a.serial<b.serial)
		var placed = []
		for u in group:
			var best = INF
			var dest = g.ZERO
			for cell in pool:
				var cost = score(g,u,kind,cell,placed)
				if cost<best:
					best = cost
					dest = cell
			pool.erase(dest)
			placed.append(dest)
			u.cell = dest
		selected = kind
	g.profile.stale = true
	g.rebuild()
	g.face_foes()
	g.foley.play("rattle",-14,.92)
	for u in group:g.glow.at_cell(g.glow.RUSH,u.cell,.5,.025*absi(u.cell.y-5),Color(g.BLUE,.62))
	g.ground.queue_redraw()
	g.queue_redraw()
	return true

func draw(m):
	var h = m.h
	var x = 372
	var y = h.B-109
	var w = (h.R-354-x)/4.0
	var hint = suggest(m.r)
	var label = HELP[selected] if selected>=0 else "추천  "+NAMES[hint]+"   ·   직접 끌어서 변경 가능"
	m.text(label,x+4,y+24,h.fit(label,w*4-8,20),m.TEAL if selected>=0 else m.GOLD)
	for i in 4:
		var box = Rect2(x+i*w,y+32,w-6,66)
		m.button(box,NAMES[i] if i<3 else "원위치","form",i if i<3 else -1,selected==i,i<3 or not original.is_empty())
		if i==hint:h.stud(box.position+Vector2(11,10),2)
