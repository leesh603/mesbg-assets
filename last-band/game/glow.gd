extends RefCounted
# Spells, items, boss powers and the mood of a battlefield. Everything here is drawing only.
const SHEET = preload("res://spells.png")
const DARK = preload("res://vignette.png")
const CELL = 128.0
enum {BLESS,HEAL,DREAD,WARD,BLAST,BOLT,VENOM,QUAKE,FINISH,SMOKE,SNARE,RUSH,MIGHT,FLARE}
const HIGH = {BOLT:Vector2(0,-36),FINISH:Vector2(0,-38),FLARE:Vector2(0,-38),WARD:Vector2(0,-34),DREAD:Vector2(0,-34),SNARE:Vector2(0,-22)}
const FEET = Vector2(0,-36) # rows drawn around the ground point
# what drifts through the air of each place: colour, count, speed, kind
const AIRS = {
	"minas_morgul":["7fe0a8",16,16,"mote"],"barad_dur":["ff8a3a",30,38,"ember"],"black_gate":["ff8a3a",22,34,"ember"],"gorgoroth":["ff7a2a",34,42,"ember"],
	"angband":["ff5a2a",38,48,"ember"],"mirkwood":["b8e06a",18,12,"mote"],"lothlorien":["ffd75e",26,24,"leaf"],"amon_sul":["cfe08a",12,20,"leaf"],
	"gondolin":["fff0b8",16,14,"mote"],"erebor_hall":["ffc457",18,16,"mote"],"dol_guldur":["b48af0",18,14,"mote"],"isengard":["ff9a4a",14,30,"ember"],
	"orthanc":["cfd6dc",14,18,"mote"],"helms_deep":["cfd6dc",12,22,"leaf"],"hornburg":["cfd6dc",12,22,"leaf"],"pelennor":["e0d08a",16,28,"leaf"],
	"dale":["f0b060",16,26,"leaf"],"erebor":["e8eef4",14,18,"mote"]
}
var g
var live = []
var scars = []
var sign_cue = {}
var blink = 0.0
var blink_color = Color.WHITE

func clear():
	sign_cue = {}
	live = []
	rings = []
	scars = []
	blink = 0.0

func at_unit(row,u,size=1.0,wait=0.0,tint=Color.WHITE):
	live.append({row=row,unit=u,at=g.clock+wait,size=size*(1.35 if u.mm>=50 else 1.0),tint=tint,loop=0.0})

func at_cell(row,c,size=1.0,wait=0.0,tint=Color.WHITE):
	live.append({row=row,point=g.pos(c),at=g.clock+wait,size=size,tint=tint,loop=0.0})

# A sound going out over the ground: three waves, tile by tile, under everybody's feet.
var rings = []
func ring(c,far): rings.append({cell=c,far=far,at=g.clock})
func waves():
	rings = rings.filter(func(e):return g.clock-e.at<2.0)
	for e in rings:
		for c in g.cells:
			var d = g.RULES.distance(c,e.cell)
			if d<1 or d>e.far or g.land.drops(c):
				continue
			var glow_ = 0.0
			for k in 3:
				var t = g.clock-e.at-.42*k-.085*d
				if t>0 and t<.3:
					glow_ = maxf(glow_,(1-t/.3)*(1-.22*k)*(1-.09*d))
			if glow_>.03:
				var at = g.pos(c)
				var poly = PackedVector2Array()
				for j in 7:
					poly.append(at+Vector2(31*cos(PI/6+j*PI/3)/cos(PI/6),26*sin(PI/6+j*PI/3)))
				g.draw_colored_polygon(poly.slice(0,6),Color(1,.84,.45,.20*glow_))
				g.draw_polyline(poly,Color(1,.88,.55,.85*glow_),2)

func burn(u,seconds):
	live.append({row=MIGHT,unit=u,at=g.clock,size=1.35 if u.mm>=50 else 1.0,tint=Color.WHITE,loop=seconds})

func flash(color,power):
	if g.run.state.get("shake",true) and g.run.state.get("flash",true):
		blink = power
		blink_color = color

func scar(c,kind):
	scars.append([g.pos(c)+Vector2((scars.size()*17)%15-7,(scars.size()*11)%9-4),kind])
	if scars.size()>40:
		scars.pop_front()

func settle(delta):
	blink = maxf(0,blink-delta*3.4)

# Marks left on the ground: cracks, scorched earth and spent arrows.
func ground():
	for s in scars:
		match s[1]:
			"arrow":
				var p = s[0]
				g.pixel_streak(p+Vector2(-9,-13),p,Color("6b4a2c"),2)
				g.pixel_streak(p+Vector2(-13,-15),p+Vector2(-8,-11),Color("d8d2c0"),3)
			_:
				var tone = Color(.10,.05,.03,.62) if s[1]=="scorch" else Color(1,1,1,.55)
				frame(QUAKE,7,s[0]+FEET,.72,tone)

func frame(row,index,at,size=1.0,tint=Color.WHITE,flip=1):
	if index<0 or index>7:
		return
	g.draw_set_transform_matrix(g.base*Transform2D(0,Vector2(size*flip,size),0,at.round()))
	g.draw_texture_rect_region(SHEET,Rect2(-CELL/2,-CELL/2,CELL,CELL),Rect2(index*CELL,row*CELL,CELL,CELL),tint)
	g.draw_set_transform_matrix(g.base)

# Rings and flames lie behind the fighters, bursts in front.
func draw(front):
	if not front and rings:
		waves()
	if front and sign_cue:
		var age = g.clock-sign_cue.at
		if age>=.48:
			sign_cue = {}
		else:
			g.FX.sign_at(g,sign_cue.key,sign_cue.point,age)
	var kept = []
	for e in live:
		var age = g.clock-e.at
		var over = age>(e.loop if e.loop else .52)
		if front and over:
			continue
		if front:
			kept.append(e)
		var behind = e.row in [MIGHT,RUSH] or (e.row==QUAKE and e.has("point"))
		if age<0 or over or behind==front:
			continue
		var at = g.pos(e.unit.cell) if e.has("unit") else e.point
		if e.has("unit") and e.unit.has("seen") and e.unit.hp>0:
			at = e.unit.seen.at
		at += (HIGH.get(e.row,FEET) if e.row in HIGH else FEET)*e.size
		if e.row==BOLT:
			frame(BOLT,int(age/.055)%4,at-Vector2(0,96*e.size),e.size,e.tint)
		var fade = 1.0 if not e.loop else 1-smoothstep(e.loop-.2,e.loop,age)
		frame(e.row,int(age/.07)%8 if e.loop else int(age/.062),at,e.size,Color(e.tint,e.tint.a*fade))
	if front:
		live = kept

func aura(u,at):
	frame(MIGHT,int(g.clock/.07)%8,at+FEET*(1.35 if u.mm>=50 else 1.0),1.35 if u.mm>=50 else 1.0,Color(1,1,1,.92))

func shade(view):
	g.draw_texture_rect(DARK,view,false)

func air(view):
	var kind = AIRS.get(g.run.job.map if g.run.active else "",null)
	if kind and g.land.sky not in ["rain","snow","frost","gale"]:
		var color = Color(kind[0])
		var t = g.clock
		for i in kind[1]:
			var speed = kind[2]*(.6+(i*7%10)*.09)
			var x = fposmod(i*173.3+sin(t*.6+i)*30+(t*speed*.7 if kind[3]=="leaf" else 0.0),view.size.x)
			var y = fposmod(i*97.1+t*speed*(-1 if kind[3]=="ember" else (.55 if kind[3]=="leaf" else .12)),view.size.y)
			var p = (view.position+Vector2(x,y)).round()
			var glow = .35+.45*absf(sin(t*(1.2+i%5*.3)+i))
			match kind[3]:
				"leaf": g.draw_rect(Rect2(p,Vector2(5,3) if sin(t*3+i)>0 else Vector2(3,4)),Color(color,.62))
				"ember":
					g.draw_rect(Rect2(p,Vector2.ONE*(2+i%3)),Color(color,glow))
					g.draw_rect(Rect2(p+Vector2(0,5),Vector2(2,3)),Color(color,glow*.35))
				_:
					g.draw_rect(Rect2(p-Vector2.ONE*2,Vector2.ONE*6),Color(color,glow*.22))
					g.draw_rect(Rect2(p,Vector2.ONE*2),Color(color,glow))
	if blink>0:
		g.draw_rect(view,Color(blink_color,blink))

# Which picture belongs to a hero act, per person it touches.
func act(u,list):
	burn(u,.9)
	var seen = {}
	for step in u.act.actions:
		var v = step.split(".")
		var row = {"heal":HEAL,"restore":BLESS,"rally":BLESS,"protect":BLESS,"reroll":BLESS,"aim":BLESS,"guard":WARD,"hold":WARD,"veil":SMOKE,
			"drain":DREAD,"fear":DREAD,"slow":SNARE,"push":QUAKE,"hit":FLARE}.get(v[1],-1)
		if v[1]=="buff":
			row = DREAD if int(v[3])<0 else BLESS
		if row<0:
			continue
		for who in ([u] if v[0]=="self" else list):
			if who.serial not in seen:
				seen[who.serial] = true
				at_unit(row,who,1.0,.08+seen.size()*.05)
