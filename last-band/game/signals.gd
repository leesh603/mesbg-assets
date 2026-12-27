extends RefCounted

# One ninth drawing per fighter, outside the original eight-pose atlas.
# A page is streamed only on first use.
const CELL = Vector2(160,120)
const FOOT = Vector2(80,114)
var available = {}
var defeat = {}

func _init():
	for i in JSON.parse_string(FileAccess.get_file_as_string("res://field/signals.json")):
		available[int(i[0])]=i[1]
	for i in JSON.parse_string(FileAccess.get_file_as_string("res://field/defeat.json")):
		defeat[int(i[0])]=i[1]

func top(art):
	return maxf(available.get(art,0),defeat.get(art,0))

var sheets

# Until its sheet arrives an order falls back to the ordinary poses.
func here(name):
	if sheets.ready_for(name):
		return true
	sheets.ask([name])
	return false

func has_pose(art):
	return available.has(art) and here("actions%d"%floori(art/100.0))

func has_fall(art):
	return defeat.has(art) and here("fallen%d"%floori(art/100.0))

# A page that was drawn a moment ago must stay in memory: dropping it before the frame is
# shown leaves a white box where the fighter stands. Only pages out of use for a while go.
const LIMIT = 3
const MOST = 12
var cache = {}
var used = {}

func keep(page):
	var now = Engine.get_process_frames()
	if not cache.has(page):
		var tex = sheets.open(page)
		if not tex:
			return null
		for old in cache.keys():
			if cache.size()>=LIMIT and now-used[old]>4 or cache.size()>=MOST:
				cache.erase(old)
				used.erase(old)
		cache[page] = tex
	used[page] = now
	return cache[page]

func draw(on,art,tint,fallen=false):
	var page = ("fallen" if fallen else "actions")+str(floori(art/100.0))
	var tex = keep(page)
	if not tex:
		return
	var corner = Vector2(art%10,floori(art%100/10.0))*CELL
	on.draw_texture_rect_region(tex,Rect2(-FOOT,CELL),Rect2(corner,CELL),tint)

static func frame(g,art,t):
	var id=g.SHOWCASE[art]
	if id==g.GIANT.WATCHER:
		return 5 if t<.27 else (8 if t<.54 else (3 if t<.68 else (6 if t<.80 else 0)))
	var kit=g.companies.kit(art)
	if g.heavy(art):
		return 4 if t<.12 else (5 if t<.28 else (8 if t<.61 else (6 if t<.82 else 0)))
	if g.mounted(art):
		return 1 if t<.12 else (8 if t<.58 else (7 if t<.74 else 0))
	if kit in ["grey","mage"] or g.roster[id].weapon=="staff":
		return 5 if t<.18 else (8 if t<.69 else (4 if t<.79 else 0))
	if kit in ["spider","wolf","eagle","bat"]:
		return 4 if t<.15 else (8 if t<.54 else (6 if t<.75 else 0))
	if t<.08:return 4
	if t<.19:return 5
	if t<.64:return 8
	if t<.77:return 6
	return 0

static func glow(g,p,c,w,alpha):
	var a = p.round()
	g.draw_rect(Rect2(a-Vector2.ONE*w,Vector2.ONE*w*2),Color(c,alpha*.23))
	g.draw_rect(Rect2(a-Vector2(w,1),Vector2(w*2,2)),Color(c,alpha))
	g.draw_rect(Rect2(a-Vector2(1,w),Vector2(2,w*2)),Color(c,alpha))
	g.draw_rect(Rect2(a-Vector2.ONE,Vector2.ONE*2),Color(Color.WHITE,alpha))

# Different trajectories and accents for each kind of order.
static func accent(g,art,at,face,h,t):
	if t<.08 or t>.88:return
	var k=clampf((t-.08)/.8,0,1)
	var alpha=sin(k*PI)
	var id=g.SHOWCASE[art]
	var unit=g.roster[id]
	var kind=g.companies.kit(art)
	var enemy=unit.side=="evil"
	var center=at-Vector2(0,h*.58)
	var hue=g.RED if enemy else g.GOLD
	if id==g.GIANT.WATCHER:
		g.GIANT.breach(g,at+Vector2(face*38,0),t)
		return
	if id in ["glorfindel_foot","glorfindel_mounted"]:
		# The two painted swords point in opposite directions. Register
		# this glint at the actual blade tip rather than above the head.
		var tip=Vector2(27,-107) if art==7 else Vector2(-64,-108)
		var point=at+tip*Vector2(face,1)
		var focus=smoothstep(.16,.27,t)*(1-smoothstep(.44,.59,t))
		for i in 15:
			var a=i*TAU/15.0+k*3
			var q=fposmod(i*.387+k,1)
			var p=point+Vector2(cos(a)*50,sin(a)*31+36)*(1-q)
			glow(g,p,Color("fff0b4") if i%2 else Color("96dcff"),2+i%3,alpha*sin(PI*q))
		if focus>0:
			for i in 8:
				var dir=Vector2.from_angle(i*PI*.25)
				var r=(14 if i%2 else 24)*focus
				g.pixel_streak(point,point+dir*r,Color(Color("ffdd76"),focus),1)
			glow(g,point,Color("fff9d6"),5,focus)
	elif id in ["legolas","beleg","tauriel"]:
		# Three staggered glints fan out from the shooting hand.
		for i in 3:
			var q=clampf((t-.19-i*.065)/.38,0,1)
			if q<=0 or q>=1:continue
			var dir=Vector2(face,(i-1)*.20)
			var p=center+dir*(19+76*q)-Vector2(0,sin(q*PI)*7)
			g.pixel_streak(p-dir*25*q,p,Color(Color("58baa8"),1-q*.8),3)
			g.pixel_streak(p-dir*12,p,Color(Color("efffb6"),1-q*.7),1)
			glow(g,p,Color("81faff"),4,sin(PI*q))
	elif kind in ["dragon","firelord"]:
		# Sparks accelerate upward through the hot air.
		for i in 26:
			var q=fposmod(i*.523+k,1)
			var x=sin(i*4.52+q*2)*h*(.28+.23*q)
			var p=at+Vector2(x,-h*q*q*1.23)
			var c=[Color("ff6b2d"),Color("fed274"),Color("e24927")][i%3]
			g.pixel_streak(p,p+Vector2(2*sin(i),q*11),Color(c,alpha*sin(PI*q)),2+i%4)
	elif kind in ["wraith","wyvern","blackHorse"] or "witchking" in id or "nazgul" in id:
		if id=="witchking_foot_mace" and frame(g,art,t)==8:
			# The raised blade runs from (13,-82) to (28,-109) in the command cell.
			var factor=float(h)/g.HEIGHTS[art]
			var tip=at+Vector2(28*face,-109)*factor
			for i in 14:
				var q=fposmod(t*3+i*.366,1)
				var p=tip+Vector2(face*((i-13)*1.15+sin(i+q*7)*(1+4*q)),27-i*2.08-q*10)*factor
				var hot=Color("ffe8a0") if q<.39 else Color("ff5b22")
				g.pixel_streak(p,p+Vector2(face*2,4+q*3),Color(hot,(1-q)*alpha),1+i%3)
		# Strips of smoke rushing in from the outer edge.
		for i in 15:
			var a=(i*2.4+k*1.9)
			var p=at+Vector2(cos(a)*(54-26*k),sin(a)*(9+8*k)-k*(h*.6+i%5*12))
			var c=Color("8157c6") if i%3 else Color("ffa345")
			g.pixel_streak(p,p+Vector2(6*sin(a),9+8*cos(a)),Color(c,.85*alpha),2+i%4)
	elif kind in ["mage","grey","whiteHorse"] or unit.weapon=="staff" or id in ["galadriel","arwen","saruman"]:
		# Two opposite spirals closing at the tip of the staff.
		for i in 22:
			var q=fposmod(k*1.25+i/22.0,1)
			var a=q*8+k*4+PI*(i%2)
			var p=at+Vector2(cos(a)*(38-21*q),-h*q+sin(a)*7)
			glow(g,p,Color("cf94ff") if enemy else Color("94e8ff"),2+i%4,alpha*sin(q*PI))
	elif g.heavy(art) or kind in ["wolf","spider"]:
		# Boulders fall back to ground instead of drifting away.
		for i in 19:
			var v=fposmod(i*.619,1)
			var q=clampf((k-v*.21)*1.33,0,1)
			var p=at+Vector2((v-.5)*(54+105*q),sin(i*5)*8-sin(PI*q)*(14+i%7*6))
			g.draw_rect(Rect2(p.round(),Vector2.ONE*(3+i%5)),Color(hue,alpha))
	elif unit.weapon in ["bow","crossbow","blowpipe"]:
		for i in 3:
			var start=center+Vector2(face*(-16+i*5),-12+i*12)
			var travel=Vector2(face*93,(i-1)*21)*smoothstep(.18,.9,k)
			var p=start+travel
			g.pixel_streak(p,p-travel*.56,Color(g.GREEN,alpha*.82),2)
			glow(g,p,g.GREEN,3,alpha)
	elif id in ["boromir","boromir_mounted"] or unit.weapon in ["banner","drum"]:
		for i in 3:
			var q=fposmod(k*1.2+i*.24,1)
			var radius=12+64*q
			var p=center+Vector2(face*12,-h*.18)
			for j in range(-5,5):
				var a=j*.135
				g.pixel_streak(p+Vector2(face*cos(a),sin(a))*radius,p+Vector2(face*cos(a+.135),sin(a+.135))*radius,Color(g.GOLD,alpha*(1-q)),2)
	else:
		for i in 13:
			var q=fposmod(k+i*.629,1)
			var p=at+Vector2(sin(i*3.663+q)*35,-(12+h*q))
			glow(g,p,hue,2+i%4,alpha*sin(q*PI))
