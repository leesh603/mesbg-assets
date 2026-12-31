extends RefCounted
# What the painted poses leave out: the weight of a body between two of them.
# flex() answers [lean, stretch, turn, width] for the figure about to be drawn. Lean is a shear at the feet towards
# the way he faces, stretch his height, turn a roll about the feet, width the narrowing of an about-turn (negative: still the other way).
# Only drawing depends on it. No timing, no tile and no hit is moved.
const REST = [0.0,1.0,0.0,1.0]

static func bell(t,a,b,c,d): return smoothstep(a,b,t)*(1-smoothstep(c,d,t))
static func ring(t,fade,beat): return exp(-fade*t)*cos(beat*t) if t>=0 else 0.0

# How much of all this a figure shows. Trolls and horses give less than men, wings and water none.
static func ease_of(g,u):
	if u.id==g.GIANT.WATCHER:
		return 0.0
	if g.GIANT.flies(g,u.art):
		return .35
	if g.heavy(u.art) or u.mm>=60:
		return .5
	return .55 if g.mounted(u.art) or u.mm>=50 else 1.0

# The path is walked in the same time as ever, but he sets off and comes to a halt.
static func stride(step,cells):
	var give = .62/sqrt(maxf(1,cells))
	var x = step/cells
	return (x-give*sin(TAU*x)/TAU)*cells

# Breathing follows wall time, including at 3x. Keep soles and hooves
# planted. Positive shear moves the head BACK on Godot's downward Y axis.
static func stance(g,art,index,face,guard,wounded):
	if g.GIANT.flies(g,art) or g.SHOWCASE[art]==g.GIANT.WATCHER:return REST
	var horse = g.mounted(art)
	var large = g.heavy(art)
	var cycle = (1.72 if horse else (1.38 if large else 2.12))+.066*(index%7)
	var t = g.clock*cycle+index*2.39996
	var inhale = sin(t)+.19*sin(2*t-.56)
	var ready = smoothstep(.52,.98,sin(t*.37+index))
	var reach = .023+.014*ready+.006*sin(.76*t)
	var rise = .008*inhale-.007*ready
	if wounded:reach += .013
	if guard:reach += .013
	if horse:return [-.004-.005*inhale,1+.005*inhale,face*.004*ready,1.0]
	if large:return [-.013-.006*ready,1+.006*inhale,face*.005*sin(t-.7),1.0]
	return [-reach,1+rise,face*(.009*sin(t-.55)+.007*ready),1.0]

static func hover(now,index):
	return 7+roundi(2.5*sin(now*2.55+index*2.4))

# Track the side actually on screen separately from a new request. If the
# request is cancelled before the plant, do not play a second reversal.
static func pivot(memory,now,face,speed,massive,moving,lock):
	if not memory.has("shown"):memory.shown = face
	var span = (.225 if massive else .175)/clampf(speed,1.0,3.0)
	if face!=memory.get("desired",memory.shown):
		memory.desired = face
		memory.pivot_at = now if face!=memory.shown else -9.0
	var t = (now-memory.get("pivot_at",-9.0))/span
	if lock or moving or t>=.33 or t<0:memory.shown = face
	if lock or t>=1 or t<0:return REST
	var plant = bell(t,0,.3,.33,1)
	var sign_ = 1 if face==memory.shown else -1
	return [.022*plant,1-.026*plant,0.0,sign_*(1-.052*plant)]

static func settled(base,shift):
	return [base[0]+shift[0],base[1]*shift[1],base[2],shift[3]]

static func flex(g,u,face,way):
	var soft = ease_of(g,u)
	if soft==0:
		return REST
	var lean = 0.0
	var tall = 0.0
	var turn = 0.0
	var now = g.clock
	var acting = u==g.current
	if way.kind=="walk":
		var gait = g.GIANT.footfall(g,u.art,way.step)
		var on = smoothstep(0,.16,way.part)*(1-smoothstep(.84,1.0,way.part))
		if not g.GIANT.flies(g,u.art):
			lean -= (.061 if u.charge else .034)*on
			turn += face*(.019 if g.mounted(u.art) else .009)*sin(TAU*gait)*on
		u.went_at = now
	else:
		lean -= .029*ring(now-u.get("went_at",-9.0),14,20)
	if way.kind=="blow":
		var t = way.t
		if way.far and u.get("javelin",false):
			# Weight back on the draw, planted as the new release cel takes over.
			lean += .045*bell(t,.01,.11,.14,g.LOOSE)
		elif way.far:
			lean -= .055*bell(t,.02,g.LOOSE,g.LOOSE+.01,g.LOOSE+.05)
			lean -= .09*ring(t-g.LOOSE,9.0,17.0)
		else:
			var up = bell(t,.03,g.CONTACT*.72,g.CONTACT*.82,g.CONTACT)
			var through = smoothstep(g.CONTACT*.82,g.CONTACT,t)*(1.0 if t<g.CONTACT else ring(t-g.CONTACT,5.5,8.5))
			lean += .045*up-.067*through
			tall -= .018*through+.016*up
			turn -= face*.04*up
	if way.kind=="struck":
		var t = way.t
		var side = signf(u.push.x)*signf(face)
		if way.hard:
			lean -= side*.088*ring(t,5.2,13.0)
			tall -= .04*exp(-11.0*t)
			turn += signf(u.push.x)*.10*ring(t,7.0,11.0)
		else:
			lean -= side*.045*ring(t,8.0,17.0)
			tall -= .018*exp(-13.0*t)
	elif not acting and g.phase=="hit" and g.elapsed<.42 and not g.result.missed:
		# Those beside a hard blow start back from it.
		var hurt = g.current if g.result.counter else g.target
		if hurt and g.result.damage and g.RULES.distance(hurt.cell,u.cell)==1:
			lean += .021*sin(PI*clampf((g.elapsed-.05)/.36,0,1))
	var lock = way.kind=="struck" or (way.kind=="blow" and way.t>=.12)
	var shift = pivot(u,now,face,g.speed,soft<1.0,way.kind=="walk",lock)
	var form = [lean*soft,1+tall*soft,turn*soft,1.0]
	if way.kind=="rest":
		var rest = stance(g,u.art,u.serial,face,u.guard,u.w>1 and u.hp*2<=u.w)
		form[0] += rest[0]
		form[1] *= rest[1]
		form[2] += rest[2]
	return settled(form,shift)

# Which way he looks on every step of a walk. Rows of hexes are half a tile apart, so a walk straight up or down
# sways from side to side: only a real change of direction turns him.
static func looks(xs,face,wide):
	var out = []
	for i in maxi(1,xs.size()-1):
		var far = xs[mini(i+2,xs.size()-1)]-xs[i]
		var step = xs[mini(i+1,xs.size()-1)]-xs[i]
		# A full tile to the side is deliberate even when followed by a
		# half-tile correction. Alternating half-steps are a vertical walk.
		if absf(step)>=wide*.75 or (absf(far)>=wide*.75 and signf(far)==signf(step)):
			face = 1 if step>0 else -1
		out.append(face)
	return out

# Thrown off his feet: rolls back in the air and gives as he lands.
static func falling(g,u,impact,since):
	var soft = ease_of(g,u)
	var roll = signf(u.push.x if u.push.x else -float(u.facing))
	return [0.0,1-.2*soft*exp(-13.0*since)*float(impact>=1),roll*.42*soft*impact*float(impact<1),1.0]

# The survivors of a won battle: [hop, arms raised]
static func cheer(g,u):
	var t = g.clock-g.run.ended+g.run.REJOICE-.12-.06*(int(u.serial)%6)
	if t<0 or t>2.6:
		return [0.0,false]
	var beat = fposmod(t,.65)
	return [9.0*sin(PI*clampf(beat/.34,0,1))*(.5 if g.heavy(u.art) or g.mounted(u.art) else 1.0),beat<.46]
