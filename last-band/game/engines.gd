extends RefCounted
# What the shape of the ground lets a fighter do: cut a bridge, let the rocks go, bring down a wall, raise the banner, wake the lights.
# They stand on the field as sites do. Both sides can use them, once; rocks and walls ask nobody whose side he is on.
const KINDS = { # name, text, column of sites.png, the shapes it belongs to
	"winch":["다리 밧줄","다리 하나 붕괴  ·  위에 있으면 추락",8,["river","rift"]],
	"rocks":["바위 더미","낙석  ·  가운데로 3줄 강타",9,["pass"]],
	"wall":["금 간 벽","벽 붕괴  ·  둘레 피해  ·  길 열림",10,["town"]],
	"cairn":["언덕의 깃발","전원 공포 해제  ·  다음 행동점 +2",11,["crown"]],
	"wisps":["도깨비불","물가의 적 전원 속박",12,["marsh"]]
}
var r
var g

func lay():
	var land = g.land
	var out = []
	var fit = func(c):return c in g.cells and c not in land.blocks and c not in land.fires and c not in land.spans and c not in r.marked and c!=r.cart and not g.occupant(c)
	match land.plan:
		"river","rift":
			for side in [-1,1]:
				var spots = g.cells.filter(func(c):
					var near = g.RULES.neighbours(c)
					return fit.call(c) and c.x>=5 and c.x<=12 and near.any(func(n):return n in land.river) and not near.any(func(n):return n in land.spans) and side_of(c)==side)
				if spots: out.append(["winch",spots.pick_random()])
		"pass":
			for x in [6,10]:
				var spots = range(3,8).map(func(y):return Vector2i(x,y)).filter(fit)
				if spots: out.append(["rocks",spots.pick_random()])
		"town":
			var spots = g.cells.filter(func(c):return fit.call(c) and c.x>=5 and c.x<=12 and g.RULES.neighbours(c).filter(func(n):return land.blocks.get(n,-1)>=0).size()>=2)
			spots.shuffle()
			for c in spots:
				if out.size()<2 and out.all(func(e):return g.RULES.distance(e[1],c)>3): out.append(["wall",c])
		"crown":
			var spots = g.cells.filter(func(c):return fit.call(c) and g.RULES.distance(c,Vector2i(8,5))<=1)
			if spots: out.append(["cairn",Vector2i(8,5) if Vector2i(8,5) in spots else spots[0]])
		"marsh":
			var spots = g.cells.filter(func(c):return fit.call(c) and c.x>=5 and c.x<=12 and g.RULES.neighbours(c).any(func(n):return n in land.river))
			spots.shuffle()
			for c in spots:
				if out.size()<2 and out.all(func(e):return g.RULES.distance(e[1],c)>4): out.append(["wisps",c])
	return out.map(func(e):return {k=e[0],x=e[1].x,y=e[1].y,gone=false})

# Left of the water or right of it.
func side_of(c):
	for q in g.land.river.keys()+g.land.spans.keys():
		if q.y==c.y:
			return -1 if c.x<q.x else 1
	return 0

func alive(evil=null): return g.units.filter(func(v):return v.hp>0 and (evil==null or v.evil==evil))

# The tiles it would strike if this side used it now.
func zone(e,evil):
	var c = Vector2i(int(e.x),int(e.y))
	var land = g.land
	match e.k:
		"winch":
			var ways = land.spans.keys()
			if ways.size()<2: # the last one always stands
				return []
			var worth = func(s):
				var v = g.occupant(s)
				return (0 if not v or "flying" in v.traits else (100 if v.evil!=evil else -100))-g.RULES.distance(s,c)
			ways.sort_custom(func(a,b):return worth.call(a)>worth.call(b))
			for s in ways:
				if joined(s):
					return [s]
			return []
		"rocks":
			var dir = 1 if c.x<8 else -1
			return g.cells.filter(func(q):return absi(q.y-c.y)<=1 and (q.x-c.x)*dir in range(1,6) and q not in land.blocks)
		"wall":
			var falls = stones(c)
			return g.cells.filter(func(q):return q!=c and falls.any(func(b):return g.RULES.distance(b,q)<=1))
		"wisps": return alive(not evil).filter(func(v):return g.RULES.neighbours(v.cell).any(func(n):return n in land.river)).map(func(v):return v.cell)
	return []

# Whether everyone can still reach everyone once that bridge is gone.
func joined(gone):
	var open = g.cells.filter(func(q):return q not in g.land.blocks and q!=gone)
	var seen = {open[0]:true}
	var line = [open[0]]
	while line:
		for n in g.RULES.neighbours(line.pop_back()):
			if n in open and n not in seen:
				seen[n] = true
				line.append(n)
	return alive().all(func(v):return v.cell in seen or v.cell==gone) and range(11).any(func(y):return Vector2i(16,y) in seen) and range(11).any(func(y):return Vector2i(0,y) in seen)

func stones(c): return g.RULES.neighbours(c).filter(func(n):return g.land.blocks.get(n,-1)>=0).slice(0,2)

# What it is worth to a side right now, in men struck.
func worth(e,u):
	if e.k=="cairn":
		return 2 if g.cycle>1 else 0
	var hit = zone(e,u.evil)
	var n = 0
	for v in alive():
		if v.cell in hit and v!=u:
			n += 1 if v.evil!=u.evil else -1
	return n

func use(e,u):
	var hit = zone(e,u.evil)
	var F = g.glow
	var land = g.land
	var tone = g.RED if u.evil else g.GOLD
	match e.k:
		"winch":
			if not hit:
				return ""
			var s = hit[0]
			var v = g.occupant(s)
			land.spans.erase(s)
			land.blocks[s] = -1
			land.river[s] = true
			g.foley.call_once("sweep",-8,.2)
			F.at_cell(F.SMOKE,s,1.3)
			if v and "flying" not in v.traits:
				g.say(v,"추락",g.RED)
				if g.arts.dies(v):
					v.fell = true
					v.slide = {from=g.pos(s),at=g.clock}
					g.hurt(v,u,v.hp)
				else:
					g.hurt(v,u,mini(2,v.hp))
			if v and v.hp>0: # he climbs out at the nearest bank
				var bank = g.cells.filter(func(q):return q not in land.blocks and not g.occupant(q))
				bank.sort_custom(func(a,b):return g.RULES.distance(a,s)<g.RULES.distance(b,s))
				v.cell = bank[0]
			g.say(u,"다리 붕괴",tone)
			return "다리 붕괴"
		"rocks","wall":
			if e.k=="wall":
				for b in stones(Vector2i(int(e.x),int(e.y))):
					land.blocks.erase(b)
					F.at_cell(F.SMOKE,b,1.4)
			for q in hit:
				if e.k=="rocks": F.at_cell(F.SMOKE,q,.8)
			g.sound(preload("res://breach.wav"),-3)
			g.shake = maxf(g.shake,7)
			for v in alive():
				if v.cell in hit and v!=u:
					F.at_unit(F.QUAKE,v,1.0)
					g.supplies.strike(v,u,6)
					if v.hp>0 and e.k=="rocks":
						g.topple(v)
			g.say(u,"낙석" if e.k=="rocks" else "벽 붕괴",tone)
			return "낙석" if e.k=="rocks" else "벽 붕괴"
		"cairn":
			for v in alive(u.evil):
				v.shaken = false
				v.rally += 2
				F.at_unit(F.BLESS,v,.8)
			g.foley.horn(u,-4.0)
			g.say(u,"다음 행동점 +2",tone)
			return "다음 행동점 +2"
		"wisps":
			for v in alive(not u.evil):
				if v.cell in hit:
					v.bound = maxi(1,int(v.bound))
					F.at_unit(F.SNARE,v,1.0)
					g.say(v,"속박",g.RED)
			g.say(u,"도깨비불",tone)
			return "적 %d명 속박"%hit.size()
	return ""
