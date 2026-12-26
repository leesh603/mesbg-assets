extends RefCounted
# Stateless drawing. All animation uses the battle clock, never gameplay RNG.
const WHITE = Color("fffbdb")
const ICE = Color("75deff")
const EMBER = Color("ff8432")
const DUST = Color("c4a479")

static func dot(g,p,size,color):
	g.draw_rect(Rect2((p/2).round()*2-Vector2.ONE*floorf(size/2),Vector2.ONE*size),color)

static func burst(g,at,age,tint,count,power):
	for i in count:
		var t = age*(1.0+float(i%4)*.15)
		if t>=1:
			continue
		var ray = Vector2.from_angle(i*2.39996)
		var d = power*(.48+(i*13%17)/30.0)
		var p = at+ray*(4+d*(1-pow(1-t,2)))+Vector2.DOWN*t*t*14
		g.pixel_streak(p-ray*(1-t)*11,p,Color(tint,1-t),3)
		dot(g,p,2,Color(WHITE,1-t))

static func walk(g,c,face,step,heavy):
	for i in 6 if heavy else 3:
		var t = fposmod(step-i*.23,1.0)
		var p = c+Vector2(-face*(6+t*(23+3*i)),2-sin(PI*t)*(4+i))
		dot(g,p,4 if heavy else 2,Color(DUST,(.5 if heavy else .32)*(1-t)))

static func spell(g,src,dst,t):
	var k = clampf(t/g.CONTACT,0,1)
	var orb = src+Vector2(signf(dst.x-src.x)*21,-14)
	if t<g.CONTACT:
		for i in 8:
			var p = orb+Vector2.from_angle(i*PI/4+t*5)*(30-26*k)
			dot(g,p,4,Color(ICE,.88))
		glow(g,orb,6+k*18,ICE)
	if t<.18 or t>g.CONTACT+.16:
		return
	var end = orb.lerp(dst,clampf((t-.18)/(g.CONTACT-.18),0,1))
	var norm = orb.direction_to(dst).orthogonal()
	var previous = orb
	for i in range(1,14):
		var mid = orb.lerp(end,i/13.0)
		if i<13:
			mid+=norm*sin(i*7.91+floorf(t*25)*8)*10
		g.pixel_streak(previous-Vector2.ONE*2,mid-Vector2.ONE*2,Color(ICE,.19),7)
		g.pixel_streak(previous,mid,ICE,3)
		g.pixel_streak(previous,mid,WHITE,1)
		previous = mid
	glow(g,end,16,ICE)

static func glow(g,point,radius,color):
	for i in 4:
		g.draw_circle(point,radius*(1.0-.21*i),Color(color,.09+.045*i))
	dot(g,point,6,WHITE)

static func shock(g,floor_point,t):
	if t>=1:
		return
	for j in 32:
		var v = Vector2.from_angle(TAU*j/32)
		var p = floor_point+v*Vector2(64,24)*(1-pow(1-t,3))
		g.pixel_streak(p,p+v*4,Color(DUST,1-t),4)
		if j%3==0:
			dot(g,p+Vector2.UP*sin(t*PI)*(14+j%13),4,Color(DUST,1-t))

static func impact(g,point,victim):
	var age = g.elapsed
	var res = g.result
	var hard = not res.counter and (g.current.art in [12,13] or g.current.charge)
	var color = g.fx_color(g.current.art)
	if res.missed:
		return
	if not res.damage:
		color = ICE if victim.guard else g.GOLD
		if age<.25:
			for sign_x in [-1,1]:
				var v = Vector2(sign_x,.77)*(1-age/.25)*24
				g.pixel_streak(point-v,point+v,Color(WHITE,1-age/.25),3)
	if res.damage and hard:
		shock(g,g.pos(victim.cell),age/.43)
	if age<.36:
		burst(g,point,age/.36,color,14 if hard else 9,50 if hard else 32)
	if age<.16:
		var p = 1-age/.16
		glow(g,point,28*p,color)
		for j in 4:
			var ray = Vector2.from_angle(j*PI*.5+.4)
			g.pixel_streak(point,point+ray*(28 if hard else 19)*p,Color(WHITE,p),3)
