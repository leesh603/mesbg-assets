extends RefCounted
# The lord at the end of a chapter. Each has his own attacks, taken in turn, each told a round ahead with its own answer,
# and two changes of mood at two thirds and at one third of his wounds.
# What must survive a resumed battle lies in r.job.lord: {turn, kind, who, cells, wall}.
const LORDS = {
	"war_troll":{moves=["강타","돌진"],weak="돌진이 바위에 막히면 기절",rage=[["사슬이 끊어지다",[["budget",1]]],["광란",[["a",1],["quake",2]]]]},
	"saruman":{moves=["낙뢰","목소리"],weak="영웅이 붙으면 목소리 중단",rage=[["팔란티르의 시선",[["foul"]]],["오르상크의 불",[["fire",3],["adds",1]]]]},
	"witchking_fellbeast":{moves=["강하","비명"],later=["강타","비명"],from=2,wounds=2,weak="비명은 영웅 3칸 이내 안전",rage=[["앙그마르의 왕관",[["a",1],["dread"]]],["펠비스트 격추",[["become","witchking_foot_mace"],["s",3],["a",1],["rule","cleave"]]]]},
	"mouth_of_sauron":{moves=["낙뢰","조롱"],weak="기세 3 이상이면 조롱 무효",rage=[["검은 문이 열리다",[["call",["war_troll"]]]],["사자의 분노",[["a",1],["adds",1]]]]},
	"goblin_king":{moves=["강타","소집"],weak="붉은 칸 점유 시 소집 차단",wounds=3,rage=[["다리가 무너지다",[["quake",4],["adds",2],["s",1]]],["왕의 노래",[["song"],["adds",4],["a",1]]]]},
	"azog":{moves=["돌진","처형"],weak="처형 대상 곁에 아군 2명",rage=[["흰 와르그",[["become","azog_warg_rider"],["adds",1]]],["더럽히는 자",[["a",1],["s",1]]]]},
	"smaug":{moves=["화염","꼬리","강하"],later=["화염","강하","화염","꼬리"],weak="격노하면 사격에 방어 -3",wounds=2,sear=2,rage=[["비늘 사이의 틈",[["soft",3],["fire",5],["budget",1]]],["산이 불타다",[["quake",3],["fire",5],["a",1],["s",1]]]]},
	"sauron":{moves=["파동","눈길","소집"],weak="눈길은 바위 뒤에서 무효",rage=[["아홉의 부름",[["call",["nazgul_sword","nazgul_mace"]]]],["반지의 형상",[["a",1],["dread"]]]]},
	"glaurung":{moves=["화염","눈길"],weak="눈길은 바위 뒤에서 무효",rage=[["검은 피",[["acid"],["a",1]]],["황금 벌레의 광기",[["fire",5],["adds",1]]]]},
	"carcharoth":{moves=["강하","비명"],weak="불타는 동안 스스로 상처",rage=[["뱃속의 실마릴",[["burn"],["a",1]]],["붉은 아귀",[["budget",2],["adds",1]]]]},
	"ungoliant":{moves=["독무","거미줄"],weak="굶주리면 스스로 상처",rage=[["빛을 삼키다",[["foul"],["call",["mirkwood_spider","mirkwood_spider"]]]],["끝없는 허기",[["hunger"],["a",1]]]]},
	"gothmog_balrog":{moves=["채찍","화염","강타"],weak="채찍은 바위 뒤로 닿지 않음",rage=[["불의 날개",[["dread"],["fire",5]]],["발로그의 왕",[["a",1],["adds",1]]]]},
	"ancalagon":{moves=["화염","강하","꼬리"],weak="사격에 방어 -1  ·  죽을 때 추락",soft=1,rage=[["용들의 하늘",[["call",["cave_drake","cave_drake"]]]],["산을 가리는 날개",[["a",1],["quake",3]]]]},
	"morgoth":{moves=["파동","그론드","비명"],weak="그론드를 모두 피하면 방어 -4",rage=[["강철 왕관",[["dread"],["adds",1]]],["절뚝이는 왕",[["budget",-2],["a",1],["quake",3]]]]}
}
const RING_LORDS = {
	"nazgul_sword":{moves=["비명","눈길"],weak="영웅 곁에서 비명 저항  ·  바위 뒤로 엄폐",rage=[["검은 칼날",[["s",1]]],["새벽의 첫빛",[["soft",2]]]]},
	"balrog":{moves=["채찍","화염"],later=["강타","채찍","화염"],weak="바위 뒤에서 채찍을 피해라",rage=[["두린의 재앙",[["fire",2]]],["무너지는 다리",[["quake",2],["soft",2]]]]},
	"lurtz":{moves=["처형","돌진"],weak="표적 곁에 아군 둘을 모아 처형 저지",rage=[["흰 손의 추격",[["budget",1]]],["최후의 화살",[["a",1]]]]},
	"shelob":{moves=["거미줄","독무"],later=["거미줄","강하"],weak="거미줄에서 벗어나 급습에 대비",rage=[["어둠 속의 매복",[["budget",2]]],["별빛에 물러서다",[["soft",2]]]]}
}
const PLAIN = {moves=["강타"],weak="",rage=[["격노",[["a",1],["adds",1]]],["격노",[["a",1],["adds",1]]]]}
# kind: [how to answer it, does it mark tiles to leave]
const KINDS = {
	"강타":["붉은 칸 이탈",true],"낙뢰":["붉은 칸 이탈",true],"화염":["붉은 칸 이탈",true],"파동":["붉은 칸 이탈",true],"급습":["붉은 칸 이탈",true],"독무":["붉은 칸 이탈",true],
	"돌진":["직선 이탈",true],"강하":["붉은 칸 이탈",true],"꼬리":["정면만 안전",true],"채찍":["직선 이탈  ·  바위 뒤 안전",true],"그론드":["붉은 칸 이탈",true],"거미줄":["붉은 칸 이탈  ·  마비",true],
	"소집":["붉은 칸 점유 시 차단",false],"비명":["병사  ·  영웅 3칸 이내 안전",false],"눈길":["보라색 대상  ·  바위 뒤 안전",false],"목소리":["적장 곁에 영웅 1명",false],"조롱":["기세 3 이상",false],"처형":["보라색 대상 곁에 아군 2명",false]
}
const VIOLET = Color("b884ff")
var r
var g

func setup(run):
	r = run
	g = run.g

func table(id):
	if id=="witchking_foot":return RING_LORDS["nazgul_sword"] # suspended games from the first Ring build
	if id in RING_LORDS:return RING_LORDS[id]
	for key in LORDS:
		if id==key:
			return LORDS[key]
	return PLAIN

func book(): return table(r.job.boss) if r.job.get("boss") else PLAIN
func plan():
	if not r.job.has("lord"):
		r.job.lord = {turn=0,kind="",who=-1,cells=[],wall=false}
	return r.job.lord
func kind(): return plan().kind if r.boss else ""
func hint(): return KINDS[kind()][0] if kind() else ""
func moves(): return book().later if r.rage>=int(book().get("from",1)) and book().has("later") else book().moves
func next(): return moves()[int(plan().turn)%moves().size()]
func men(): return r.alive(false)
func target():
	var who = int(plan().who)
	for u in g.units:
		if u.serial==who and u.hp>0:
			return u
	return null

func ready(): # he takes the field
	if r.boss:
		r.job.lord = {turn=0,kind="",who=-1,cells=[],wall=false}
		r.boss.soft = int(book().get("soft",0))
		r.boss.gap = 0
		gate()

# He holds at two thirds and at one third of his wounds until the round is out: no lord falls before both his moods have shown.
func gate():
	var b = r.boss
	var first = r.journey.chapter()==0 and not int(r.state.tour) # the first of them holds only once
	b.floor = [int(b.w*(1 if first else 2)/3.0),0 if first else int(b.w/3.0),0][mini(int(r.rage),2)] if b.w>=3 else 0
func sealed(u): return u.has("floor") and u.floor>0 and u.hp<=u.floor

# ---- once a round
func round():
	var b = r.boss
	# An enraged lord telegraphs again immediately. His previous opening
	# must still last for the players' turn and must never stack.
	if b.get("open",false):
		b.open = false
		b.d += int(b.get("gap",2))
	gate()
	burdens(b)
	if g.outcome or b.hp<=0:
		return
	if plan().kind:
		release()
		if g.outcome:
			return
	# He draws breath between attacks only while he is calm.
	if not r.blast or g.clock-r.blast.at>1 or r.rage>0:
		threaten(men())

func burdens(b):
	if b.get("burning",false):
		for c in g.RULES.neighbours(b.cell):
			if c in g.cells and c not in g.land.blocks and c not in g.land.hills and c not in g.land.woods and not g.occupant(c) and randf()<.34:
				g.land.fires[c] = true
		if b.hp>1:
			b.hp -= 1
			g.glow.burn(b,1.2)
			g.say(b,"-1  불타는 중",g.GOLD)
	if b.get("hunger",false):
		if int(b.kills)==int(b.get("fed",-1)) and b.hp>1:
			b.hp -= 1
			g.say(b,"-1  허기",g.GOLD)
		b.fed = int(b.kills)

func line_to(from,to,far,stops):
	var out = []
	var at = from
	var ray = g.pos(from).direction_to(g.pos(to))
	var wall = false
	for i in far:
		var ways = g.RULES.neighbours(at)
		ways.sort_custom(func(a,b):return absf((g.pos(a)-g.pos(from)).cross(ray))-.4*(g.pos(a)-g.pos(at)).dot(ray)<absf((g.pos(b)-g.pos(from)).cross(ray))-.4*(g.pos(b)-g.pos(at)).dot(ray))
		at = ways[0]
		if at not in g.cells:
			break
		if at in g.land.blocks and (stops=="all" or int(g.land.blocks[at])>=0):
			wall = true
			break
		out.append(at)
	return [out,wall]

func threaten(good):
	if not good:
		return
	var b = r.boss
	good.sort_custom(func(x,y):return g.RULES.distance(x.cell,b.cell)<g.RULES.distance(y.cell,b.cell))
	var p = plan()
	p.kind = next()
	p.turn = int(p.turn)+1
	p.who = -1
	p.wall = false
	var close = good[0].cell
	var far = good.back().cell
	var clear = good.filter(func(u):return g.land.sight(b.cell,u.cell))
	var area = {}
	var ring = func(c,n):
		for q in g.cells:
			if g.RULES.distance(q,c)<=n:
				area[q] = true
	match p.kind:
		"낙뢰":
			good.shuffle()
			for u in good.slice(0,3 if r.journey.chapter()<2 else 4):
				area[u.cell] = true
		"화염":
			var a = g.pos(b.cell)
			var ray = a.direction_to(g.pos(close))
			for c in g.cells:
				var v = g.pos(c)-a
				var ahead = v.dot(ray)
				if ahead>20 and ahead<430 and absf(v.cross(ray))<26+ahead*.12:
					area[c] = true
		"파동":
			for c in g.cells:
				if g.RULES.distance(c,b.cell)==1+g.cycle/2%2: # inner ring, then outer ring
					area[c] = true
		"급습","강하": ring.call(far,1)
		"독무","거미줄":
			ring.call(close,1)
			ring.call(far,1)
		"돌진":
			var way = line_to(b.cell,(clear[clear.size()/2] if clear else good[0]).cell,7,"all")
			for c in way[0]:
				area[c] = true
			p.wall = way[1]
		"채찍":
			for c in line_to(b.cell,clear.back().cell if clear else far,9,"tall")[0]:
				area[c] = true
		"꼬리":
			var mid = good.reduce(func(sum,u):return sum+g.pos(u.cell),Vector2.ZERO)/good.size()
			var ray = g.pos(b.cell).direction_to(mid)
			for c in g.cells:
				var d = g.RULES.distance(c,b.cell)
				if d>0 and d<=2 and g.pos(b.cell).direction_to(g.pos(c)).dot(ray)<.55:
					area[c] = true
		"소집":
			var spots = g.cells.filter(func(c):return g.RULES.distance(c,b.cell) in [2,3] and c not in g.land.blocks and c not in g.land.fires and not g.occupant(c))
			spots.shuffle()
			for c in spots.slice(0,3):
				area[c] = true
		"눈길":
			var seen = good.filter(func(u):return u.hero and g.land.sight(b.cell,u.cell))
			if not seen:
				seen = good.filter(func(u):return g.land.sight(b.cell,u.cell))
			p.who = int((seen if seen else good).reduce(func(x,y):return x if x.points>=y.points else y).serial)
		"목소리":
			var ears = good.filter(func(u):return u.hero)
			p.who = int((ears if ears else good).pick_random().serial)
		"처형":
			var lone = good.filter(func(u):return good.filter(func(v):return v!=u and g.RULES.distance(v.cell,u.cell)==1).size()<2)
			p.who = int((lone if lone else good).reduce(func(x,y):return x if x.hp*10+g.RULES.distance(x.cell,b.cell)<=y.hp*10+g.RULES.distance(y.cell,b.cell) else y).serial)
		"비명","조롱": pass
		_: ring.call(close,1)
	var tiles = area.keys().filter(func(c):return c in g.cells and c not in g.land.blocks and c!=b.cell)
	p.cells = tiles.map(func(c):return [c.x,c.y])
	r.warning = tiles if KINDS.get(p.kind,["",true])[1] else []
	g.show_cutin(b,p.kind,g.foley.boss_key(p.kind,true))

# Automatic play answers what is coming: the lower, the better the tile.
func lure(c,u):
	var D = g.RULES
	match kind():
		"비명": return 0 if u.hero or not men().any(func(h):return h.hero and D.distance(h.cell,c)<=3) else -5
		"소집": return -9*int(c in cells())
		"처형":
			var v = target()
			return -8*int(v!=null and v!=u and D.distance(v.cell,c)==1)
		"목소리": return -7*int(u.hero and D.distance(c,r.boss.cell)==1)
		"눈길":
			var v = target()
			return 9*int(v!=null and is_same(v,u) and g.land.sight(r.boss.cell,c))
	return 0

func cells(): return plan().cells.map(func(c):return Vector2i(int(c[0]),int(c[1])))

# Who stands to suffer from an attack that marks people and not ground.
# Preview without moving a fighter, rolling dice or changing the sight map.
func place(v,mover,at):
	return at if is_same(v,mover) else v.cell

func marked(mover=null,at=Vector2i.ZERO):
	match kind():
		"비명":
			var crew = men()
			var lead = crew.filter(func(u):return u.hero)
			return crew.filter(func(u):return not u.hero and u.calm<=0 and not lead.any(func(h):return g.RULES.distance(place(h,mover,at),place(u,mover,at))<=3))
		"눈길":
			var u = target()
			return [u] if u and g.land.sight(r.boss.cell,place(u,mover,at)) else []
		"목소리":
			var u = target()
			return [u] if u and not men().any(func(v):return v.hero and g.RULES.distance(place(v,mover,at),r.boss.cell)==1) else []
		"처형":
			var u = target()
			return [u] if u and men().filter(func(v):return v!=u and g.RULES.distance(place(v,mover,at),place(u,mover,at))==1).size()<2 else []
	return []

func risk(mover=null,at=Vector2i.ZERO):
	match kind():
		"소집":
			var n = 0
			for c in cells():
				if mover and c==at:continue
				if not g.occupant(c) or mover and mover.cell==c:n+=1
			return n
		"조롱":return maxi(0,3-g.spirit[0])
	if r.warning:
		return men().filter(func(u):return place(u,mover,at) in r.warning).size()
	return marked(mover,at).size()

# Only offer paths that improve the situation. Do not transfer a new
# threat to a different ally to save one, or run through flames to get there.
func shelter(u):
	var before = risk()
	if not before or kind()=="조롱":return g.ZERO
	var original = marked()
	var best = g.ZERO
	var top = INF
	for c in g.paths:
		if c==u.cell or c in r.warning or c in g.land.pits or g.omens.hot(c):continue
		if g.paths[c].any(func(q):return q in g.land.fires):continue
		var left = risk(u,c)
		if left>=before:continue
		if kind()=="비명" and marked(u,c).any(func(v):return v not in original):continue
		var d = left*100+g.spent[c]*3+int(c not in g.land.woods)
		if d<top:
			top = d
			best = c
	return best

func preview():
	var c = shelter(g.current)
	if c==g.ZERO:
		g.note("이 전투원에게는 대응할 수 있는 이동 경로가 없습니다")
		return
	g.clear_selection()
	g.focus = c
	g.route = g.paths[c]
	g.field.look((g.pos(g.current.cell)+g.pos(c))*.5)
	g.sound(preload("res://ui_select.wav"),-16)

func strike_at(u,n=1):
	g.hurt(u,r.boss,n)

func land_near(b,c):
	var free = [c]+g.RULES.neighbours(c)
	for q in free:
		if q in g.cells and q not in g.land.blocks and (not g.occupant(q) or is_same(g.occupant(q),b)):
			b.slide = {from=g.pos(b.cell),at=g.clock}
			b.cell = q
			return true
	return false

func release():
	var b = r.boss
	var p = plan()
	var k = p.kind
	var F = g.glow
	var tiles = cells()
	var struck = marked()
	var hits = 0
	if tiles:
		g.director.cue(g.pos(centre(tiles)),1.22,.8)
	elif struck:
		g.director.cue(g.pos(struck[0].cell),1.3,.8)
	r.blast = {cells=tiles.duplicate(),at=g.clock,kind=k}
	var row = {"낙뢰":F.BOLT,"파동":F.QUAKE,"화염":F.BLAST,"독무":F.VENOM,"급습":F.DREAD,"강하":F.DREAD,"거미줄":F.SNARE,"채찍":F.BLAST,"소집":F.SMOKE}.get(k,F.QUAKE)
	for i in tiles.size():
		F.at_cell(row,tiles[i],1.15,(i%5)*.045)
		if i%2==0 and row in [F.BLAST,F.BOLT,F.QUAKE]:
			F.scar(tiles[i],"scorch" if row in [F.BLAST,F.BOLT] else "crack")
	F.flash({"낙뢰":Color("bfe6ff"),"화염":Color("ff8a2a"),"채찍":Color("ff8a2a"),"독무":Color("7fbf3a"),"비명":Color("2a3050"),"눈길":Color("ffb030")}.get(k,Color("fff0d8")),.34)
	match k:
		"소집":
			for c in tiles:
				var who = g.occupant(c)
				if who:
					if not who.evil:
						g.say(who,"소집 차단",g.GREEN)
						hits -= 1
					continue
				r.pending.push_front(crew())
				r.muster(c)
				r.strength[1] += 1
		"비명":
			g.foley.play("screech",-3)
			for u in struck:
				u.shaken = true
				g.say(u,"공포",g.RED)
				hits += 1
		"눈길":
			for u in struck:
				u.bound = 1
				u.m = maxi(0,int(u.m)-1)
				F.at_unit(F.SNARE,u)
				g.say(u,"사로잡힘",g.RED)
				hits += 1
		"목소리":
			for u in struck:
				if u.will>0:
					u.will -= 1
					g.say(u,"의지로 저항",g.GREEN)
				else:
					u.bound = 1
					F.at_unit(F.SNARE,u)
					g.say(u,"현혹",g.RED)
					hits += 1
		"조롱": # words weigh on those who have no heart left
			if g.spirit[0]<3:
				g.spirit[0] = 0
				hits = 1
				for u in men():
					g.say(u,"사기 저하",g.RED)
		"처형":
			for u in struck:
				land_near(b,u.cell)
				F.at_unit(F.FINISH,u,1.2)
				strike_at(u,2)
				hits += 1
		_:
			for u in g.units.duplicate():
				if u.hp<=0 or u.evil or u.cell not in tiles:
					continue
				hits += 1
				if k=="거미줄":
					u.bound = 1
					g.say(u,"마비",g.RED)
					continue
				strike_at(u,int(book().get("sear",1)) if k=="화염" and r.rage>0 else 1)
				if u.hp<=0:
					continue
				match k:
					"독무":
						u.rally = -2
						g.say(u,"이동 -2",g.RED)
					"낙뢰":
						if not u.calm and not g.dice.courage(u,u.courage):
							u.shaken = true
					"화염","채찍": pass
					"꼬리": g.shove(u,b,2)
					_: g.shove(u,b)
			if k=="화염" and book().has("sear"): # the ground goes on burning
				var bare = tiles.filter(func(c):return not g.occupant(c) and c not in g.land.woods and c not in g.land.hills and c not in r.marked and c!=r.cart)
				bare.shuffle()
				for c in bare.slice(0,4):
					g.land.fires[c] = true
			match k:
				"돌진":
					for i in range(tiles.size()-1,-1,-1):
						if not g.occupant(tiles[i]):
							b.slide = {from=g.pos(b.cell),at=g.clock}
							b.cell = tiles[i]
							break
					if p.wall:
						b.stun = true
						hits = 0
						g.say(b,"기절",g.GOLD)
				"강하":
					if tiles:
						land_near(b,centre(tiles))
				"채찍": drag(b,tiles)
				"그론드": pit(centre(tiles)) if tiles else null
	r.warning = []
	p.kind = ""
	p.cells = []
	# Give the company one round to exploit a miss, even when the next attack is already telegraphed.
	if not b.get("open",false):
		b.open = true
		b.gap = 2 if hits>0 else (4 if k=="그론드" else 3)
		b.d -= b.gap
		if hits<=0:
			g.say(b,"허점  방어 -%d"%b.gap,g.GREEN)
			g.arts.stir(false,1)
	if r.state.get("shake",true):
		g.shake = 11.0 if tiles else 5.0
		g.kick = Vector2.DOWN
	g.foley.skill(g.foley.boss_key(k,false),-1)
	g.sound(preload("res://push.wav"),-5)
	r.check()

func centre(tiles):
	var mid = tiles.reduce(func(sum,c):return sum+Vector2(c),Vector2.ZERO)/tiles.size()
	return tiles.reduce(func(a,b):return a if Vector2(a).distance_squared_to(mid)<=Vector2(b).distance_squared_to(mid) else b)

# The last one on the line is dragged to his feet.
func drag(b,tiles):
	for i in range(tiles.size()-1,-1,-1):
		var u = g.occupant(tiles[i])
		if u and not u.evil and u.hp>0 and u.mm<60:
			for c in g.RULES.neighbours(b.cell):
				if c in g.cells and c not in g.land.blocks and not g.occupant(c):
					u.slide = {from=g.pos(u.cell),at=g.clock}
					u.cell = c
					g.topple(u,true)
					return
			return

func pit(c):
	if c in g.land.blocks or g.occupant(c) or c in r.marked:
		return
	g.land.blocks[c] = -1
	if g.land.connected([men()[0].cell if men() else c]):
		g.land.pits[c] = true
		g.land.hills.erase(c)
		g.land.fires.erase(c)
		g.land.woods.erase(c)
		g.glow.at_cell(g.glow.QUAKE,c,1.2)
	else:
		g.land.blocks.erase(c)

func crew():
	var list = r.job.ids.filter(func(id):return id!=r.job.boss and not g.roster[id].hero and int(g.roster[id].mm)<60)
	return list.pick_random() if list else "orc_sword"

# ---- a change of mood
func rage():
	var b = r.boss
	var e = book().rage[mini(int(r.rage),1)]
	r.rage += 1
	b.shaken = false
	for act in e[1]:
		change(b,act)
	g.show_cutin(b,e[0])
	g.cutin.stage = r.rage
	g.cutin.detail = g.arrival.change_text(e[1])
	g.director.cue(g.pos(b.cell)-Vector2(0,g.height(b)*.45),1.5,1.1)
	g.glow.burn(b,1.6)
	g.glow.at_unit(g.glow.QUAKE,b,1.4)
	g.glow.flash(Color("ff3a1a"),.3)
	g.shake = 9.0 if r.state.get("shake",true) else 0.0

func change(b,act):
	match act[0]:
		"a","s","budget","soft":
			b[act[0]] = int(b.get(act[0],0))+int(act[1])
			g.say(b,{"a":"공격 %+d","s":"힘 %+d","budget":"이동 %+d","soft":"사격 방어 -%d"}[act[0]]%act[1],g.RED if int(act[1])>0 and act[0]!="soft" else g.GREEN)
		"adds":
			for i in int(act[1]):
				r.pending.append(crew())
		"call":
			var doors = r.DOORS.map(func(y):return Vector2i(16,y)).filter(func(c):return c in g.cells and c not in g.land.blocks and not g.occupant(c))
			for i in mini(doors.size(),act[1].size()):
				if g.roster.has(act[1][i]):
					r.pending.push_front(act[1][i])
					r.muster(doors[i])
					r.strength[1] += 1
					g.glow.at_cell(g.glow.SMOKE,doors[i],1.3)
		"rule": g.profile.grant(b,act[1])
		"song": # down, down to his town: every goblin fights the better for it
			for u in g.units:
				if u.hp>0 and u.evil and u.faction=="moria" and u!=b:
					u.f += 1
					u.rally += 2
					u.shaken = false
					g.glow.at_unit(g.glow.BLESS,u)
		"foul":
			for u in men():
				u.foul += 1
			g.glow.flash(Color("05060c"),.8)
		"dread": g.omens.shaken(false)
		"acid":
			b.riposte = maxi(int(b.get("riposte",0)),5)
		"burn": b.burning = true
		"hunger":
			b.hunger = true
			b.fed = int(b.kills)
		"fire","quake":
			var spots = g.cells.filter(func(c):return c.x>2 and c.x<15 and c not in g.land.blocks and c not in g.land.woods and c not in g.land.hills and not g.occupant(c) and c not in r.marked)
			spots.shuffle()
			for c in spots.slice(0,int(act[1])):
				if act[0]=="quake":
					pit(c)
				else:
					g.land.fires[c] = true
					g.glow.at_cell(g.glow.BLAST,c,.9)
		"become": become(b,act[1])

# He goes on in another shape: on foot, or in the saddle.
func become(b,id):
	if not g.roster.has(id):
		return
	var v = g.make_unit(id,b.cell)
	g.units.pop_back() # it was only the pattern
	var keep = ["serial","cell","hp","w","evil","leader","facing","kills","bound","stun","open","gap","a","stout","soft","floor","member","seen","serial","hit_at","died"]
	for key in v:
		if key not in keep:
			b[key] = v[key]
	if b.get("open",false):
		b.d -= int(b.get("gap",2))
	g.sheets.ask(g.companies.names([id],g,false),true)
	g.profile.stale = true
	g.glow.at_unit(g.glow.SMOKE,b,1.6)

# The greatest of dragons falls on whoever stands beneath.
func fell(v):
	if v.id=="ancalagon" and is_same(v,r.boss):
		g.say(v,"추락",g.RED)
		for u in g.units.duplicate():
			if u.hp>0 and u!=v and g.RULES.distance(u.cell,v.cell)<=2:
				g.hurt(u,v,1)
		for c in g.cells:
			if g.RULES.distance(c,v.cell)<=2:
				g.glow.scar(c,"crack")
		g.shake = 16.0 if r.state.get("shake",true) else 0.0

# What may be needed later is fetched early.
func visitors():
	var out = []
	if r.job.get("boss"):
		for e in book().rage:
			for act in e[1]:
				if act[0]=="become": out.append(act[1])
				if act[0]=="call": out.append_array(act[1])
	return out.filter(func(id):return g.roster.has(id))

# The HUD and release use the same victim tests. Count unoccupied summon
# spaces separately: walking onto one prevents a reinforcement.
func response():
	var n = risk()
	match kind():
		"소집":return "증원 %d칸"%n if n else "차단 성공"
		"조롱":return "기세 %d / 3"%g.spirit[0] if n else "대응 완료"
	return "위험 %d명"%n if n else "대응 완료"

func ground():
	if not r.boss or r.boss.hp<=0:
		return
	if kind()=="소집":
		for c in cells():
			g.hex(c,Color("ff6a4a"),.16+.08*sin(g.clock*5),.9,3)
	# Whoever he has chosen turns green once the answer is given.
	var struck = marked()
	var moving = g.current if g.route and g.phase=="ready" and not g.current.evil and not g.hands_off() else null
	var at = g.route.back() if moving else g.ZERO
	if moving:
		var future = marked(moving,at)
		if risk(moving,at)<risk():g.hex(at,g.GREEN,.2,.98,3)
		for u in struck:
			if u not in future:g.hex(place(u,moving,at),g.GREEN,.24,.9,2)
		struck = future
	var who = target()
	if who and who not in struck:
		g.hex(place(who,moving,at),g.GREEN,.30,.96,3)
	for u in struck:
		g.hex(place(u,moving,at),VIOLET,.42+.12*sin(g.clock*5),.96,3)
