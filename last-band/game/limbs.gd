extends RefCounted
# What the painted poses leave out: the weight of a body between two of them.
# flex() answers [lean, stretch, turn, width] for the figure about to be drawn. Lean is a shear at the feet towards
# the way he faces, stretch his height, turn a roll about the feet, width the squeeze of an about-turn.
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
		var gait = fposmod(g.GIANT.footfall(g,u.art,way.step),1.0)
		var on = smoothstep(0,.16,way.part)*(1-smoothstep(.84,1.0,way.part))
		lean += (.12 if u.charge else .085)*on
		if g.mounted(u.art):
			turn += face*.05*sin(TAU*gait)*on # the horse rocks from quarters to forehand
		elif not g.GIANT.flies(g,u.art):
			tall += (.035 if g.heavy(u.art) else .03)*sin(TAU*gait)*on
			turn += face*.02*sin(PI*floorf(g.GIANT.footfall(g,u.art,way.step)))*on
		u.went = now
	else:
		# He leans past his feet as he stops, and comes back.
		lean += .10*ring(now-u.get("went",-9.0),7.5,15.0)
	if way.kind=="blow":
		var t = way.t
		if way.far:
			lean -= .055*bell(t,.02,g.LOOSE,g.LOOSE+.01,g.LOOSE+.05)
			lean -= .09*ring(t-g.LOOSE,9.0,17.0)
		else:
			var up = bell(t,.03,g.CONTACT*.72,g.CONTACT*.82,g.CONTACT)
			var through = smoothstep(g.CONTACT*.82,g.CONTACT,t)*(1.0 if t<g.CONTACT else ring(t-g.CONTACT,5.5,8.5))
			lean += .20*through-.15*up
			tall += .045*through-.055*up
			turn -= face*.04*up
	if way.kind=="struck":
		var t = way.t
		var side = signf(u.push.x)*signf(face)
		if way.hard:
			lean += side*.30*ring(t,5.2,13.0)
			tall -= .11*exp(-11.0*t)
			turn += signf(u.push.x)*.10*ring(t,7.0,11.0)
		else:
			lean += side*.10*ring(t,8.0,17.0)
			tall -= .05*exp(-13.0*t)
	elif not acting and g.phase=="hit" and g.elapsed<.42 and not g.result.missed:
		# Those beside a hard blow start back from it.
		var hurt = g.current if g.result.counter else g.target
		if hurt and g.result.damage and g.RULES.distance(hurt.cell,u.cell)==1:
			lean -= .055*sin(PI*clampf((g.elapsed-.05)/.36,0,1))
	if way.kind=="rest":
		# Shifts his weight now and then. The wounded stand bent and breathe hard.
		var s = sin(now*.62+u.serial*2.17)
		lean += .034*s*s*s
		if u.w>1 and u.hp*2<=u.w and u.hp>0:
			lean += .055
			tall -= .02
	return [lean*soft,1+tall*soft,turn*soft,about(g,u,face)]

# Turning round takes a moment.
static func about(g,u,face):
	if u.get("looked",0)!=face:
		if u.get("looked",0)!=0:
			u.turned = g.clock
		u.looked = face
	var t = g.clock-u.get("turned",-9.0)
	return 1.0 if t>=.13 or t<0 else lerpf(.45,1.0,smoothstep(0,.13,t))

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
