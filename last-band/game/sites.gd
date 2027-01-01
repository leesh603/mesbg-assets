extends RefCounted
# Old things standing on the field: whoever ends a walk there first has the good of it. The enemy only plunders.
# They live in r.job.sites as {k: kind, x, y, gone}, so a resumed battle knows them.
const SHEET = preload("res://sites.png")
# kind: [name, text, column in the sheet, where]
const OLD = {
	"cache":["순찰자의 은닉처","소모품 1개",0,"open"],
	"vault":["드워프 금고","금화 20~40",1,"stone"],
	"spring":["엘프의 샘","상처 전부 회복  ·  공포 해제",2,"open"],
	"cocoon":["거미 고치","병사 1명 구출",3,"wood"],
	"barrow":["고분","4+ 장비  ·  실패 시 상처 1",4,"open"],
	"statue":["옛 왕의 석상","아군 전원 다음 행동점 +1",5,""],
	"rune":["룬석","이번 전투 힘 +1  ·  방어 +1",6,"stone"],
	"horn":["버려진 뿔나팔","적 병사 용기 판정",7,""]
}
const WOODS = ["mirkwood","dol_guldur","lothlorien","fangorn","doriath","cirith_ungol","shelobs_lair","old_forest"]
var engines = preload("res://engines.gd").new()
var KINDS = OLD.merged(engines.KINDS) # name, text and column of everything that can stand there
var r
var g

func setup(run):
	r = run
	g = run.g
	engines.r = r
	engines.g = g
	KINDS.beacon = r.beacons.LABEL

func list(): return r.job.get("sites",[]) if r.active else []
func cell(e): return Vector2i(int(e.x),int(e.y))
func at(c):
	for e in list():
		if not e.gone and cell(e)==c:
			return e
	return null

func fits(k):
	var hall = g.land.arena_id in g.foley.HALLS
	match KINDS[k][3]:
		"open": return not hall
		"stone": return hall or g.land.arena_id in g.omens.STONE
		"wood": return g.land.arena_id in WOODS or not g.land.woods.is_empty() and not hall
	return true

func lay():
	r.job.sites = []
	if not r.active or r.siege.on:
		return
	r.job.sites = engines.lay() # what belongs to the shape of the ground comes first
	var kinds = OLD.keys().filter(fits)
	kinds.shuffle()
	var spots = g.cells.filter(func(c):return c.x>=5 and c.x<=12 and c.y>=1 and c.y<=9 and c not in g.land.blocks and c not in g.land.spans and c not in g.land.fires and c not in g.land.hills and c not in g.land.woods and c not in r.marked and c!=r.cart and not g.occupant(c))
	r.beacons.lay(spots)
	spots.shuffle()
	for k in kinds.slice(0,1+int(randf()<.45) if not g.land.plan else int(randf()<.6)):
		for c in spots:
			if list().all(func(e):return g.RULES.distance(cell(e),c)>4) and g.RULES.neighbours(c).filter(func(q):return q in g.cells and q not in g.land.blocks).size()>=4:
				r.job.sites.append({k=k,x=c.x,y=c.y,gone=false})
				break

# Somebody has come to a stop.
func visit(u):
	r.RESCUE.carry(r,u)
	var e = at(u.cell)
	if not e or u.hp<=0:
		return
	if e.k in engines.KINDS and (u.evil or g.hands_off() or g.marching) and engines.worth(e,u)<=0: # nobody brings rocks down on his own by chance
		return
	e.gone = true
	g.memo = []
	if e.k=="beacon":
		r.beacons.visit(e,u)
		return
	var name = KINDS[e.k][0]
	if e.k in engines.KINDS:
		var did = engines.use(e,u)
		g.rebuild()
		if did:
			g.history.push_front("%s   %s   %s"%[name,u.name,did])
			g.history = g.history.slice(0,10)
			if not u.evil:
				r.annals.add("%s  ·  %s"%[name,u.name.split("(")[0]],did,"road",[u.id])
		return
	if u.evil:
		g.say(u,"약탈",g.RED)
		g.glow.at_cell(g.glow.SMOKE,u.cell,.9)
		return
	var F = g.glow
	var got = ""
	match e.k:
		"cache":
			var id = g.supplies.ITEMS.keys().pick_random()
			if g.supplies.gain(id):
				got = g.supplies.ITEMS[id][0]
			else:
				r.state.gold += 20
				got = "금화 +20"
		"vault":
			var n = 20+randi_range(0,4)*5
			r.state.gold += n
			got = "금화 +%d"%n
			g.sound(preload("res://coin.wav"),-4)
		"spring":
			u.hp = int(u.w)
			u.shaken = false
			got = "상처 회복"
			F.at_unit(F.HEAL,u,1.2)
			g.sound(preload("res://heal.wav"),-3)
		"cocoon":
			var id = r.journey.recruit()
			var free = g.RULES.neighbours(u.cell).filter(func(c):return c in g.cells and not g.occupant(c) and c not in g.land.blocks and c not in g.land.fires)
			if id and free:
				var v = r.hoard.guest(id,free[0],false)
				v.saved = true
				v.name = r.company.CALLINGS.pick(g.roster[id],r.state.army.map(func(m):return m.get("call","")),randi())
				if not v.name:
					v.name = g.roster[id].name
				F.at_cell(F.SMOKE,v.cell,1.1)
				g.sheets.ask(g.companies.names([id],g,false),true)
				got = v.name+" 구출"
			else:
				r.state.gold += 25
				got = "금화 +25"
		"barrow":
			var id = r.company.find(false)
			var luck = randi_range(1,6) if id else 0
			g.dice.cast(u,[luck] if luck else [],4,"고분",luck>=4)
			if luck>=4:
				r.state.stash.append(id)
				got = r.company.label(id)
			else:
				F.at_unit(F.SMOKE,u,1.2)
				g.foley.play("screech",-12)
				g.say(u,"고분의 냉기",g.RED)
				g.hurt(u,u,1)
		"statue":
			for v in g.units:
				if v.hp>0 and not v.evil:
					v.rally += 1
					F.at_unit(F.BLESS,v,.8)
			got = "다음 행동점 +1"
		"rune":
			u.s += 1
			u.d += 1
			F.at_unit(F.BLESS,u,1.2)
			got = "힘 +1  ·  방어 +1"
		"horn":
			g.foley.horn(u,-3.0)
			g.omens.shaken(true)
			got = "뿔나팔"
	if got:
		g.say(u,got,g.GOLD)
		F.at_cell(F.BLESS,u.cell,.9)
	r.annals.add("%s  ·  %s"%[name,u.name.split("(")[0]],got if got else "차가운 손만 닿았다.","road",[u.id])
	g.history.push_front("%s   %s   %s"%[name,u.name,got])
	g.history = g.history.slice(0,10)

# Whoever was cut out of a web and lived through the day stays with the band.
func won():
	for u in g.units:
		if u.get("saved",false) and u.hp>0:
			r.enlist(u.id)
			r.state.army.back().call = u.name
			r.notes.append(["%s 합류"%r.company.full(r.state.army.back()),true])

# Automatic play picks one up when nobody stands in the way.
func errand(u):
	for e in list():
		var c = cell(e)
		if not e.gone and e.k=="beacon" and c in g.paths:return g.paths[c]
		if not e.gone and e.k in engines.KINDS:
			if c in g.paths and engines.worth(e,u)>=(1 if e.k=="winch" else 2):
				return g.paths[c]
			continue
		if not e.gone and c in g.paths and not g.units.any(func(v):return v.hp>0 and v.evil!=u.evil and g.RULES.distance(v.cell,c)<=2):
			if e.k!="spring" or u.hp<u.w:
				return g.paths[c]
	return []

# The enemy uses what the ground offers when it strikes more of us than of them.
func scheme(u):
	for e in list():
		if not e.gone and e.k=="beacon" and cell(e) in g.paths:return g.paths[cell(e)]
		if not e.gone and e.k in engines.KINDS and cell(e) in g.paths and cell(e)!=u.cell and engines.worth(e,u)>=(1 if e.k=="winch" else 2):
			return g.paths[cell(e)]
	return []

func draw(y):
	for e in list():
		var c = cell(e)
		if c.y!=y:
			continue
		var p = g.pos(c)
		g.ellipse(p+Vector2(0,10),30,.34)
		if e.k=="beacon":
			r.beacons.stack(g,p,1.0,e)
			continue
		g.draw_texture_rect_region(SHEET,Rect2((p-Vector2(48,76)).round(),Vector2(96,96)),Rect2(KINDS[e.k][2]*96,0,96,96),Color(.46,.45,.5) if e.gone else Color.WHITE)
		if not e.gone: # a glint now and then
			var t = fposmod(g.clock*.7+c.x*.37,1.0)
			var s = 7*sin(PI*clampf(t*3,0,1))
			var q = (p+Vector2(16,-46)).round()
			g.draw_rect(Rect2(q-Vector2(s,1),Vector2(s*2,2)),Color("fff4c0"))
			g.draw_rect(Rect2(q-Vector2(1,s),Vector2(2,s*2)),Color("fff4c0"))

func icon(canvas,k,box):
	if k=="beacon":
		r.beacons.stack(canvas,box.get_center()+Vector2(0,box.size.y*.38),box.size.y/80.0,{gone=false})
	else:
		canvas.draw_texture_rect_region(SHEET,box,Rect2(KINDS[k][2]*96,0,96,96))

func ground():
	for e in list():
		if not e.gone:
			if e.k=="beacon":g.hex(cell(e),Color("75ffe4"),.24+.1*sin(g.clock*4),.98,3)
			else:g.hex(cell(e),g.GOLD,.07+.04*sin(g.clock*3),.8,2)
			if e.k in engines.KINDS and (g.focus==cell(e) or g.route and g.route.back()==cell(e)): # what it would strike
				for c in engines.zone(e,g.current.evil):
					g.hex(c,g.RED,.22+.06*sin(g.clock*5),.85,2)
