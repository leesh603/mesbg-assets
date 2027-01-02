extends RefCounted
# What each land does to a battle, whoever fights there. Told a round ahead where it strikes; places to hold stand in sight.
# State lies in r.job.realm {cells:[[x,y]], at, gone} so a resumed battle knows it.
const SHEET = preload("res://realms.png")
# kind: [text on the map, danger], and the strength of the blow
const KINDS = {
	"steam":["표시 칸 힘 5 타격",5],"lava":["표시 칸 힘 6 타격  ·  불길",6],"slide":["표시 칸 힘 6 타격  ·  밀림",6],"barrage":["표시 칸 힘 6 타격",6],
	"gaze":["표시 줄 이동 -2  ·  병사 공포",0],"whisper":["표시 칸 병사 공포",0],
	"web":["발이 묶임  ·  엘프 · 거미 제외",0],"fire":["점유 시 기세 +1",0],"mire":["발이 묶임  ·  엘프 제외",0],"shafts":["표시 칸 힘 4 타격",4],"hoard":["점유 시 금화 +15",0],"heal":["점유 시 상처 +1  ·  1회",0]
}
const DANGERS = ["steam","lava","slide","barrage","gaze","whisper","shafts"]
const PROPS = {"fire":0,"hoard":1,"web":2,"heal":3}
const LANDS = {
	"amon_sul":["감시탑의 봉화","fire"],"hornburg":["뿔나팔 성의 봉화","fire"],"helms_deep":["협곡의 봉화","fire"],"dale":["너른골의 봉화","fire"],"gondolin":["글링갈의 그늘","heal"],
	"isengard":["지하 갱의 증기","steam"],"orthanc":["지하 갱의 증기","steam"],"pelennor":["투석기 포격","barrage"],"erebor":["외로운 산의 산사태","slide"],"erebor_hall":["산 아래 황금","hoard"],
	"mirkwood":["거미의 숲","web"],"dol_guldur":["망령의 속삭임","whisper"],"minas_morgul":["모르굴의 빛","whisper"],"black_gate":["붉은 눈의 시선","gaze"],"barad_dur":["붉은 눈의 시선","gaze"],
	"angband":["상고로드림의 용암","lava"],"gorgoroth":["운명의 산의 불","lava"],"lothlorien":["황금 숲의 그늘","heal"]
}
var r
var g
var rung = -9.0

func setup(run):
	r = run
	g = run.g

# A stop of the Ring's road has its own (scenes.gd), else the map decides.
func place(job,map): return r.scenes.of(job).land if r.scenes.of(job) else LANDS.get(map,[])
func here(): return place(r.job,g.land.arena_id)
func on(): return r.active and not r.siege.on and r.job.has("realm") and not here().is_empty()
func kind(): return here()[1] if on() else ""
func title(): return here()[0]
func text(): return KINDS[kind()][0]
func of(job):
	var e = place(job,job.map)
	return "%s  ·  %s"%[e[0],KINDS[e[1]][0]] if e and job.mission!="defense" else ""
func danger(): return kind() in DANGERS
func page(): return r.job.get("realm",{})
func cells(): return page().get("cells",[]).map(func(c):return Vector2i(int(c[0]),int(c[1]))) if on() else []
func put(list): r.job.realm.cells = list.map(func(c):return [c.x,c.y])
func hot(c): return danger() and [c.x,c.y] in page().cells
func due(): return danger() and not page().cells.is_empty()

func bare():
	return g.cells.filter(func(c):return c.x>=4 and c.x<=13 and c not in g.land.blocks and c not in g.land.spans and c not in g.land.fires and c not in r.marked and c!=r.cart and not g.occupant(c) and r.sites.list().all(func(e):return g.RULES.distance(r.sites.cell(e),c)>1))

func lay():
	r.job.realm = {cells=[],at=3}
	if not on() or danger():
		return
	var k = kind()
	var spots = bare()
	spots.shuffle()
	if k in ["web","mire"]:
		spots.sort_custom(func(a,b):return near_wood(a)<near_wood(b))
	elif k=="fire": # one flame between the lines, open to both
		spots = spots.filter(func(c):return c.x in [8,9] and c.y>=2 and c.y<=8)
	var out = []
	for c in spots:
		if out.size()<{"web":6,"mire":8,"fire":1,"hoard":4,"heal":3}[k] and out.all(func(q):return g.RULES.distance(q,c)>(1 if k in ["web","mire"] else 3)):
			out.append(c)
	put(out)

func near_wood(c): return 9 if g.land.woods.is_empty() else g.land.woods.keys().map(func(w):return g.RULES.distance(w,c)).min()

# At the start of a round: the blow told last round falls, or the next one is told.
func turn():
	if not on() or not danger():
		return
	if due():
		strike()
	elif g.cycle>=int(page().at) and not r.warning and not (r.boss and r.lords.kind()):
		tell()

func tell():
	var men = g.units.filter(func(u):return u.hp>0)
	var out = []
	if kind()=="gaze": # a band across the field, where most of them stand
		var x = men.pick_random().cell.x
		for c in g.cells:
			if c.x in [x,x+1] and c not in g.land.blocks:
				out.append(c)
	else:
		var seeds = []
		if kind()=="steam":
			seeds = g.land.pits.keys()
			seeds.shuffle()
			seeds = seeds.slice(0,2)
		for side in [false,true]:
			var own = men.filter(func(u):return u.evil==side)
			for i in mini(own.size(),1 if seeds else 2):
				seeds.append(own.pick_random().cell)
		for s in seeds:
			var ring = g.RULES.neighbours(s)
			ring.shuffle()
			for c in [s]+ring.slice(0,6 if s in g.land.pits else 2):
				if c in g.cells and c not in g.land.blocks and c not in out:
					out.append(c)
	put(out)
	rung = g.clock
	g.foley.play({"steam":"rockfall","lava":"rockfall","slide":"rockfall","barrage":"drums","gaze":"screech","whisper":"screech","shafts":"volley"}[kind()],-15)

func strike():
	var k = kind()
	var F = g.glow
	var struck = cells()
	put([])
	r.job.realm.at = g.cycle+2
	F.flash({"lava":Color("ff7a2a"),"gaze":Color("ff5a20"),"whisper":Color("3a7a60"),"steam":Color("dfe6e0")}.get(k,Color("d8c8a8")),.22)
	for i in struck.size():
		var c = struck[i]
		F.at_cell({"steam":F.SMOKE,"lava":F.BLAST,"slide":F.QUAKE,"barrage":F.QUAKE,"gaze":F.DREAD,"whisper":F.DREAD,"shafts":F.SMOKE}[k],c,{"gaze":.7,"shafts":.5}.get(k,.95),(i%5)*.04)
		if k in ["slide","barrage","lava"] and i%2==0:
			F.scar(c,"scorch" if k=="lava" else "crack")
		if k=="shafts":
			F.scar(c,"arrow")
		var u = g.occupant(c)
		if u and u.hp>0:
			touch(u,k,c)
		if k=="lava" and i%4==0 and not g.occupant(c) and c not in r.marked and c not in g.land.woods and c not in g.land.hills:
			g.land.fires[c] = true
	if k=="shafts":
		g.foley.play("volley",-4)
	if k in ["slide","barrage","lava"]:
		g.foley.play("rockfall",-5)
		g.omens.jolt(6.0)
	g.profile.stale = true

func touch(u,k,c):
	var force = KINDS[k][1]
	if force:
		if "flying" in u.traits:
			return
		if g.RULES.pierces(g.RULES.wound(force,u.d)):
			g.hurt(u,u,1)
			if k=="slide" and u.hp>0:
				g.topple(u)
		else:
			g.say(u,"견딤",g.PALE)
	else:
		if k=="gaze":
			if u.evil:
				return
			u.rally -= 2
			g.say(u,"이동 -2",g.RED)
		if not u.hero and u.calm<=0 and not "terror" in u.traits and not g.dice.courage(u,g.profile.nerve(u)):
			u.shaken = true
			g.say(u,"공포",g.RED)

# Somebody has come to a stop on a place that matters.
func visit(u):
	if not on() or danger() or u.hp<=0 or u.cell not in cells():
		return
	match kind():
		"mire":
			if u.faction in g.RULES.ELVES or u.mm>=60 or "flying" in u.traits or u.bound:
				return
			u.bound = 1
			drop(u.cell)
			g.glow.at_unit(g.glow.SNARE,u)
			g.say(u,"수렁",g.RED)
		"web":
			if u.faction in g.RULES.ELVES or "ranger" in u.traits or u.id.contains("spider") or u.id=="ungoliant" or u.mm>=60 or "flying" in u.traits or u.bound:
				return
			u.bound = 1
			drop(u.cell)
			g.glow.at_unit(g.glow.SNARE,u)
			g.say(u,"거미줄",g.RED)
		"hoard":
			drop(u.cell)
			if u.evil:
				g.say(u,"약탈",g.RED)
				return
			r.state.gold += 15
			g.say(u,"금화 +15",g.GOLD)
			g.sound(preload("res://coin.wav"),-4)

func drop(c): put(cells().filter(func(q):return q!=c))

func round_end():
	if not on() or danger():
		return
	for c in cells():
		var u = g.occupant(c)
		if not u or u.hp<=0:
			continue
		match kind():
			"fire":
				g.arts.stir(u.evil,1)
				g.say(u,"기세 +1",g.RED if u.evil else g.GOLD)
				g.glow.at_cell(g.glow.BLESS,c,.9)
			"heal":
				if u.hp<u.w:
					u.hp += 1
					g.say(u,"+1",g.GREEN)
					g.glow.at_unit(g.glow.HEAL,u)
					drop(c)

# Automatic play steps on a good place when it is free to take.
func errand(u):
	if not on() or kind() not in ["fire","hoard","heal"]:
		return []
	for c in cells():
		if c in g.paths and (kind()!="heal" or u.hp<u.w) and not g.units.any(func(v):return v.hp>0 and v.evil!=u.evil and g.RULES.distance(v.cell,c)<=1):
			return g.paths[c]
	return []

func ground():
	if not on():
		return
	var tone = Color("ff9a3c") if danger() else {"web":Color("c8c8dc"),"mire":Color("8f9a62"),"heal":g.GREEN}.get(kind(),g.GOLD)
	for c in cells():
		if danger():
			g.hex(c,tone,.20+.08*sin(g.clock*4),.92,3)
		else:
			g.hex(c,tone,.07+.03*sin(g.clock*3),.8,2)

func draw(y):
	if not on() or danger():
		return
	for c in cells():
		if c.y==y:
			var p = g.pos(c)
			var k = kind()
			if k=="mire": # dark water with a skin of weed
				for i in 9:
					var w = [20,36,44,48,52,48,40,32,18][i]
					g.draw_rect(Rect2(((p+Vector2(-w/2+(i*7)%5,-16+i*4))/2).round()*2,Vector2(w,4)),Color("1c2618") if i%3 else Color("2b3820"))
				for i in 5:
					g.draw_rect(Rect2(((p+Vector2(-18+i*9,-10+(i*13)%18))/2).round()*2,Vector2(6 if i%2 else 4,2)),Color("7f9150",.75+.25*sin(g.clock*2+i)))
				continue
			g.draw_texture_rect_region(SHEET,Rect2((p-Vector2(48,68 if k=="web" else 76)).round(),Vector2(96,96)),Rect2(PROPS[k]*96,0,96,96))
