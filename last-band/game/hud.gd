extends Node2D
# Battle HUD: draws and handles everything that is not the battlefield.
# It only reads the battle state and calls its public actions; no rules live here.
# L/R/T/B are the real screen edges, so wide phones get the panels in the margins
# instead of on top of the board. The board itself keeps its 1280x720 coordinates.

const FONT = preload("res://Galmuri11-Bold.ttf")
const RULES = preload("res://rules.gd")
const ACTIONS = preload("res://actions.png") # drawn by last-band/icons.py
const GOLD = Color("f0c776")
const PALE = Color("f3ecdc")
const DIM = Color("a89d88")
const BLUE = Color("7fd3e0")
const RED = Color("f27b64")
const GREEN = Color("a9e07f")
const WILL = Color("c39bf0")
const EDGE = Color("837257")
const FILL = Color("101625f6")
const COST = [1,3,2]
const HINT_FIGHT = "공격 대상 선택"
const PIPS = {1:[4],2:[0,8],3:[0,4,8],4:[0,2,6,8],5:[0,2,4,6,8],6:[0,2,3,5,6,8]}

var touch = null # where a finger rests, in HUD coordinates
var hover = Vector2(-99,-99)
var sheet # fighter shown in the detail window
var back = "" # screen behind it
var tray = false # items open
var book = "" # open list: "deeds" or "magic"
var deed = "" # heroic action picked from it; "own" is the hero's own act
var lift = false
var round_at = -9.0
var gold_shown = -1.0
var slots = {} # smoothed places in the turn order
var last_screen = "title"
var wiped = -9.0
static var FACES = JSON.parse_string(FileAccess.get_file_as_string("res://faces.json"))
var herald = preload("res://herald.gd").new()
var menu = preload("res://camp.gd").new()
var g
var L = 0.0
var R = 1280.0
var T = 0.0
var B = 720.0

func measure(size):
	var off = ((size-Vector2(1280,720))/2).max(Vector2.ZERO).round()
	L = -off.x
	T = -off.y
	R = size.x-off.x
	B = size.y-off.y

# ---- places shared by drawing and touch
func mission(): return Rect2(L+10,T+8,218,60)
func top_button(i): return Rect2(R-10-(3-i)*80+4,T+8,76,60)
func card(): return Rect2(L+10,B-112,344,104)
func leader_button(): return Rect2(L+10,B-170,344,52)
# The blow comes first, then the weapon art; only casters have the magic button.
func keys(): return [1,0,2,3,4,5] if g.current.spells else [1,0,2,4,5]
func action(i):
	var list = keys()
	var w = (489.0-3*(list.size()-1))/list.size()
	return Rect2(roundf(367+list.find(i)*(w+3)),B-94,roundf(w),86) if i in list else Rect2(-999,0,0,0)
func dock(): return Rect2(360,B-122,500,122)
func forecast(): return Rect2(868,B-112,maxf(234,minf(R-1112,310)),104)
func end_button(): return Rect2(R-104,B-94,94,86)
func wait_button(): return Rect2(R-168,B-94,60,86)
func undo_button(): return Rect2(R-168,B-152,158,52)
func tray_box():
	var rows = maxi(1,ceili(g.supplies.held().size()/6.0))
	return Rect2(360,B-128-rows*80,500,rows*80+2)
func pages(): return (["own"]+g.current.menu if g.current.hero else []) if book=="deeds" else (g.current.spells if book=="magic" else [])
func book_rect():
	var n = pages().size()
	var h = (62+ceili((n-1)/3.0)*60+10) if book=="deeds" else ceili(n/2.0)*62+10
	return Rect2(360,B-128-h,500,h)
func book_cell(i):
	var y = book_rect().position.y+7
	if book!="deeds":
		return Rect2(368+(i%2)*243,y+int(i/2)*62,240,56)
	return Rect2(368,y,484,56) if i==0 else Rect2(368+(i-1)%3*162,y+62+int((i-1)/3)*60,160,55)
func side_panel():
	var up = 112 if g.spell else 58
	return Rect2(forecast().position-Vector2(0,up),forecast().size+Vector2(0,up))
func dice_button(i): return Rect2(side_panel().position.x+8+i*(side_panel().size.x-68),side_panel().position.y+84,52,46)
func might_box(): return Rect2(360,B-190,500,182)
func might_button(i): return Rect2(might_box().position.x+12+i*306,might_box().end.y-70,[298,170][i],58)
func tray_cell(i): return Rect2(367+(i%6)*82,tray_box().position.y+6+int(i/6)*80,79,74)

# Anything under the interface belongs to the interface, never to the map below.
func covers(p):
	if p.y<T+84 and (mission().grow(6).has_point(p) or p.x>top_button(-1).position.x-8):
		return true
	if card().has_point(p) or dock().has_point(p) or end_button().has_point(p) or wait_button().has_point(p):
		return true
	if book and book_rect().has_point(p) or g.phase in ["might","dare"] and might_box().has_point(p):
		return true
	return g.memo and undo_button().has_point(p) or tray and tray_box().has_point(p) or (g.target or g.focus!=g.ZERO or book or g.arting or g.spell) and side_panel().grow(4).has_point(p)

# A held button sinks.
func sunk(r):
	return touch!=null and r.grow(3).has_point(touch)

func knob(r,edge=EDGE,fill=FILL,on=true):
	var press = sunk(r) and on
	if press:
		r.position.y += 3
	elif on:
		draw_rect(Rect2(r.position+Vector2(3,r.size.y),Vector2(r.size.x-6,3)),Color(0,0,0,.6))
	plate(r,GOLD if press else edge,fill.lightened(.12) if press or (on and not g.field.touch and r.has_point(hover)) else fill)
	return r

func order():
	# Living units in turn order; `round` marks the first unit of the next round.
	var out = []
	var width = 0.0
	for j in g.units.size():
		var i = (g.index+j)%g.units.size()
		var u = g.units[i]
		if u.hp<=0:
			continue
		if i<g.index:
			break # the next round's order hangs on the priority roll
		var next = false
		var w = 60 if u==g.current else 50
		if width+w+34>top_button(-1).position.x-mission().end.x-24:
			break
		out.append({unit=u,w=w,round=next})
		width += w+4
	var x = clampf(640-width/2,mission().end.x+12,maxf(mission().end.x+12,top_button(-1).position.x-12-width))
	for e in out:
		e.rect = Rect2(x,T+8,e.w,e.w)
		x += e.w+4
	return out

func playable():
	return g.phase=="ready" and not g.current.evil and not g.auto

# ---- drawing kit: everything sits on a 2px grid like the sprites
func write(text,x,y,size=20,color=PALE,width=0,align=HORIZONTAL_ALIGNMENT_CENTER):
	draw_string(FONT,Vector2(x,y),str(text),align if width else HORIZONTAL_ALIGNMENT_LEFT,width if width else -1,size,color)

func outlined(text,x,y,size,color,width=0,align=HORIZONTAL_ALIGNMENT_CENTER):
	draw_string_outline(FONT,Vector2(x,y),str(text),align if width else HORIZONTAL_ALIGNMENT_LEFT,width if width else -1,size,8,Color(Color("0b0906"),.9*color.a))
	write(text,x,y,size,color,width,align)

func fit(text,width,size):
	while size>14 and FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		size -= 1
	return size

func span(text,size): return FONT.get_string_size(str(text),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x

func plate(r,edge=EDGE,fill=FILL):
	# stepped corners, dark rim, metal line, soft inner bevel
	for q in [[0,Color("060504")],[2,edge],[4,fill]]:
		var s = r.grow(-q[0])
		draw_rect(Rect2(s.position+Vector2(4,0),s.size-Vector2(8,0)),q[1])
		draw_rect(Rect2(s.position+Vector2(0,4),s.size-Vector2(0,8)),q[1])
		draw_rect(Rect2(s.position+Vector2(2,2),s.size-Vector2(4,4)),q[1])
	draw_rect(Rect2(r.position+Vector2(8,4),Vector2(r.size.x-16,2)),Color(1,.95,.8,.10))
	draw_rect(Rect2(r.position+Vector2(8,r.size.y-6),Vector2(r.size.x-16,2)),Color(0,0,0,.35))

	if r.size.y>=48 and r.size.x>=64:
		draw_rect(Rect2(r.position+Vector2(5,5),Vector2(r.size.x-10,r.size.y*.38)),Color(.65,.81,.97,.035))
		for x in [r.position.x+5,r.end.x-7]:
			for y in [r.position.y+5,r.end.y-7]:
				draw_rect(Rect2(x,y,2,2),edge.lightened(.3))

func gold_plate(r):
	plate(r,Color("fff0bc"),Color("cd9342"))
	draw_rect(Rect2(r.position+Vector2(6,6),Vector2(r.size.x-12,r.size.y*.42)),Color(1,.86,.5,.20))

func gem(c,size,color,filled=true):
	# action point: a stepped pixel diamond
	for k in [[size+2,Color("0b0906")],[size,color if filled else Color("3a3329")]]:
		var n = int(k[0]/2)
		for j in range(-n+1,n):
			var w = (n-absi(j))*2
			draw_rect(Rect2(c.x-w,c.y+j*2-1,w*2,2),k[1])
	if filled:
		draw_rect(Rect2(c.x-size/2,c.y-2,4,2),Color(1,1,1,.55))

func cost(n,right,y,color):
	for j in n:
		gem(Vector2(right-(n-1-j)*16,y),8,color)

func bar(r,hp,most,color):
	draw_rect(r.grow(2),Color("060504"))
	var w = (r.size.x-(most-1)*2)/most
	for j in int(most):
		draw_rect(Rect2(r.position.x+j*(w+2),r.position.y,w,r.size.y),color if j<hp else Color("3a3029"))

func face(u,r,edge):
	draw_rect(r,Color("060504"))
	draw_rect(r.grow(-2),edge)
	draw_rect(r.grow(-4),Color("4b211d") if u.evil else Color("1c3646"))
	if u.art>=g.ORIGINAL.size():
		# faces.json marks the head of every sprite (faces.py).
		var spot = FACES[g.SHOWCASE[u.art]]
		var cell = g.region(u.art,0)
		var part = Rect2(cell.position+Vector2(spot[0],spot[1]),Vector2.ONE*spot[2]).intersection(cell)
		var box = r.grow(-4)
		var k = box.size.x/spot[2]
		draw_texture_rect_region(g.sheet(u.art),Rect2(box.position+(part.position-cell.position-Vector2(spot[0],spot[1]))*k,part.size*k),part)
		return
	var s = g.PORTRAITS.get_width()
	draw_texture_rect_region(g.PORTRAITS,r.grow(-4),Rect2(0,u.art*s,s,s))

func die(r,value,win,color):
	draw_rect(r.grow(2),Color("060504"))
	draw_rect(r,color if win else color.darkened(.55))
	draw_rect(Rect2(r.position,Vector2(r.size.x,3)),Color(1,1,1,.35 if win else .1))
	var step = r.size.x/4
	for d in PIPS[clampi(value,1,6)]:
		draw_rect(Rect2(r.position+Vector2(step*(1+d%3)-3,step*(1+int(d/3))-3).round(),Vector2(6,6)),Color("1a1208") if win else Color("d8cbb0"))

# ---- numbers for the forecast card
func at_least(n,dice,chance_each):
	var total = 0.0
	for k in range(n,dice+1):
		var ways = 1.0
		for j in k:
			ways = ways*(dice-j)/(j+1)
		total += ways*pow(chance_each,k)*pow(1-chance_each,dice-k)
	return total

# Each wound consumes at most one Fate point, with a 4+ save.
func wound_odds(n,dice,hit,fate,ward=false):
	if fate==0 and not ward:
		return at_least(n,dice,hit)
	var total = 0.0
	for k in range(n,dice+1):
		var mass = at_least(k,dice,hit)-at_least(k+1,dice,hit)
		var normal = 1.0-at_least(k-n+1,mini(k,fate),0.5)
		if ward:
			# A successful Nenya roll removes one wound before Fate is spent.
			var protected = 1.0-at_least(k-n,mini(k-1,fate),0.5)
			normal = (protected+2*normal)/3.0
		total+=mass*normal
	return total

func odds():
	var a = g.current
	var b = g.target
	var stand = g.route.back() if g.route else a.cell
	var shoot = a.bow and RULES.distance(b.cell,stand)>1 and not (a.toss and stand!=a.cell)
	var extra = int(not g.run.active and a.serial==0 and not g.support_used[0])
	g.size_up(a,b,g.route.back() if g.route else a.cell)
	var charge = not shoot and (a.charge or ("mounted" in a.traits and g.route.size()>=(2 if g.profile.has(a,"rein") else 3))) and b.mm<=32 and not b.guard
	var win = RULES.chance(a,b,0,extra,g.roster[g.team[0]].f,shoot,charge)
	var need = RULES.threshold_for(a,b,shoot,charge)
	var hurt = 0.0
	if not shoot and not b.guard:
		hurt = (1-win)*wound_odds(1,RULES.blows(b,a,false),RULES.bite(b,a,false,false),a.t,RULES.ward(a))
	var hit = RULES.bite(a,b,shoot,charge)
	if shoot and a.rank>=3 and not a.moved and not g.route:
		hit = maxf(hit,1.0-pow(1.0-(7-need)/6.0,2))
	var blow = maxi(1,g.profile.top("blow",a,b,shoot))
	var swings = int(a.a) if shoot else RULES.blows(a,b,charge)
	return {win=win,blow=win*swings*hit*blow+.25,kill=win*wound_odds(ceili(b.hp/float(blow)),int(a.a) if shoot else RULES.blows(a,b,charge),hit,b.t,RULES.ward(b)),hurt=hurt,shoot=shoot,charge=charge}

func percent(v): return "%d%%"%roundi(100*v)

# ---- drawing
func _draw():
	paint()
	draw_wipe()

func paint():
	if g.run.screen=="sheet":
		draw_sheet()
		return
	if g.run.screen:
		menu.draw(self)
		if g.can_zoom():
			draw_zoom()
		return
	if g.showcase_index>=0:
		return
	if g.side>=0:
		draw_support()
		return
	if g.can_zoom():
		draw_zoom()
	draw_order()
	draw_corner()
	draw_card()
	if playable():
		draw_actions()
		draw_forecast()
	else:
		draw_events()
	draw_round()
	draw_cutin()
	draw_curtain()
	if g.outcome:
		draw_outcome()

func draw_round():
	var age = g.clock-round_at
	if age>1.5 or g.outcome:
		return
	var open = smoothstep(0,.16,age)*(1-smoothstep(1.25,1.5,age))
	var y = T+128
	var tall = 13 if g.toss else 7
	for i in tall:
		draw_rect(Rect2(640-300*open,y-20+i*6,600*open,6),Color(.05,.03,.02,.86*(1-absf(i-(tall-1)/2.0)/(tall*.9))))
	outlined("%d라운드"%g.cycle,640-200,y+8,28,Color(GOLD,open),400)
	for side in [-1,1]:
		draw_rect(Rect2(640+side*(90+130*open)-(70 if side>0 else 0),y-3,70*open,3),Color(GOLD,open))
	if not g.toss or open<.6:
		return
	var rolling = age<.38
	for k in 2:
		var shown = int(g.clock*20+k*3)%6+1 if rolling else g.toss[k]
		die(Rect2(640-150+k*270,y+18,30,30),shown,rolling or g.lead==k,RED if k else BLUE)
	outlined("주도권" if rolling else ["아군 주도권","적 주도권"][g.lead],540,y+41,21,PALE if rolling else (RED if g.lead else BLUE),200)
	if g.van and not rolling:
		outlined("영웅의 이동   "+g.van.name,440,y+74,20,RED if g.van.evil else GOLD,400)

# Changing screens closes and opens like tiles being turned.
func draw_wipe():
	if g.run.screen!=last_screen:
		var small = g.run.screen in ["sheet","pause","log"] or last_screen in ["sheet","pause","log"]
		last_screen = g.run.screen
		if not small:
			wiped = g.clock
	var age = g.clock-wiped
	if age>.34:
		return
	var size = Vector2((R-L)/16.0,(B-T)/9.0)
	for y in 9:
		for x in 16:
			var k = 1-clampf((age-(x+y)*.008)/.16,0,1)
			if k>0:
				var c = Vector2(L+(x+.5)*size.x,T+(y+.5)*size.y)
				draw_rect(Rect2(c-size*k/2-Vector2.ONE,size*k+Vector2.ONE*2),Color("0b0c0e"))

# Opening: the task in one band, or the boss across the whole field.
func draw_curtain():
	var tale = g.run.sagas.now()
	if tale and not g.outcome:
		tell(tale)
	if not g.run.active or g.outcome or g.run.siege.on:
		return
	var age = g.clock-g.run.curtain
	var boss = g.run.boss
	var span_time = 2.6 if boss else 1.5
	if age>span_time or age<0:
		return
	var open = smoothstep(0,.22,age)*(1-smoothstep(span_time-.25,span_time,age))
	var c = 330.0
	var tall = (270.0 if boss else 120.0)*open
	draw_rect(Rect2(L,T,R-L,B-T),Color(0,0,0,.45*open if boss else .15*open))
	draw_rect(Rect2(L,c-tall/2,R-L,tall),Color("0d0908f2"))
	for y in [c-tall/2,c+tall/2-3]:
		draw_rect(Rect2(L,y,R-L,3),RED if boss else GOLD)
	if open<.8:
		return
	if not boss:
		write(g.run.TASKS[g.run.job.mission],L,c+2,38,GOLD,R-L)
		var side = g.run.company.GOALS.get(g.run.job.get("goal",""))
		write(g.run.GOALS[g.run.job.mission]+("     추가 목표  %s  +%d"%[side[0],side[1]] if side else ""),L,c+38,20,PALE,R-L)
		return
	var intro = g.valor.lore.intro.get(boss.id,["적장",""])
	var x = 250+(1-smoothstep(0,.5,age))*-160
	for i in 26:
		var up = fmod(age*70+i*37,260)
		draw_rect(Rect2(Vector2(L+fmod(i*97.0,R-L),c+130-up),Vector2(3,3)),Color(1,.45,.2,.5*(1-up/260)))
	menu.h = self
	menu.g = g
	menu.portrait(boss.id,Vector2(x,c+4),236,300)
	write(intro[0],470,c-54,22,RED)
	write(boss.name,470,c,fit(boss.name,740,48),GOLD)
	write(intro[1],470,c+44,fit(intro[1],760,20),PALE)
	write("%s   %s"%["예고 공격",g.run.power()],470,c+86,19,DIM)

# A story battle opens with its name, its year and what decides it.
func tell(e):
	var age = g.clock-g.run.curtain
	if age>2.4 or age<0:
		return
	var open = smoothstep(0,.22,age)*(1-smoothstep(2.1,2.4,age))
	draw_rect(Rect2(L,T,R-L,B-T),Color(0,0,0,.35*open))
	draw_rect(Rect2(L,330-88*open,R-L,176*open),Color("0d0908f2"))
	for y in [330-88*open,327+88*open]:
		draw_rect(Rect2(L,y,R-L,3),GOLD)
	if open<.8:
		return
	write(e.when,L,276,20,DIM,R-L)
	write(e.name,L,328,44,GOLD,R-L)
	write("승리   "+g.run.sagas.goal(e),L,378,22,GREEN,(R-L)/2-24,HORIZONTAL_ALIGNMENT_RIGHT)
	write("패배   "+g.run.sagas.price(e),(L+R)/2+24,378,22,RED)

# Small banner over the unit card: portrait, name, act.
func draw_cutin():
	if not g.cutin:
		return
	var age = g.clock-g.cutin.at
	if age>1.35:
		g.cutin = {}
		return
	var u = g.cutin.unit
	var slide = (1-smoothstep(0,.14,age)+smoothstep(1.15,1.35,age))*-420
	var r = Rect2(L+10+slide,B-214,344,96)
	plate(r,RED if u.evil else GOLD,Color("2b1512f5") if u.evil else Color("2d2110f5"))
	face(u,Rect2(r.position+Vector2(8,8),Vector2(80,80)),RED if u.evil else GOLD)
	for i in 5:
		var x = fmod(age*520+i*71,250)
		draw_rect(Rect2(r.position+Vector2(94+x*.9,18+i*14),Vector2(34,2)),Color(1,.9,.6,.13))
	write(u.name,r.position.x+104,r.position.y+35,fit(u.name,226,19),PALE)
	write(g.cutin.text,r.position.x+104,r.position.y+74,fit(g.cutin.text,228,31),RED if u.evil else GOLD)

func draw_zoom():
	for i in 3:
		if not g.field.shown(i):
			continue
		var r = knob(g.field.control(i,R),EDGE,Color("100e09c7"))
		if i==1:
			write("%d%%"%roundi(g.field.magnification*100),r.position.x,r.position.y+36,19,GOLD,r.size.x)
		else:
			var c = r.get_center()
			draw_rect(Rect2(c-Vector2(11,2),Vector2(22,4)),PALE)
			if i==0:
				draw_rect(Rect2(c-Vector2(2,11),Vector2(4,22)),PALE)

func draw_order():
	var fresh = {}
	draw_rect(Rect2(L,T,R-L,74),Color("080d18a0"))
	draw_rect(Rect2(L,T+73,R-L,2),Color("bf985852"))
	for e in order():
		var u = e.unit
		var r = e.rect
		# Portraits slide along as turns pass instead of jumping.
		var from = slots.get(u.serial,r.position.x+40)
		var x = lerpf(from,r.position.x,.22) if absf(from-r.position.x)>1 else r.position.x
		x = minf(x,top_button(-1).position.x-12-r.size.x)
		if g.speed>2:
			x = r.position.x
		fresh[u.serial] = x
		r.position.x = x
		var active = u==g.current
		var marked = u==g.target or u==g.inspect
		if u.hit_at>g.clock-.35 and int(g.clock*24)%2:
			r.position.x += 3
		face(u,r,GOLD if active else (PALE if marked else (Color("a34f41") if u.evil else Color("3f8494"))))
		if u.leader:
			for j in 3:
				draw_rect(Rect2(r.position.x+5+j*6,r.position.y+3,3,5),GOLD)
			draw_rect(Rect2(r.position.x+5,r.position.y+7,15,3),GOLD)
		if u.shaken:
			outlined("!",r.end.x-18,r.position.y+20,20,RED,14)
		bar(Rect2(r.position.x+4,r.end.y+4,r.size.x-8,5),u.hp,u.w,RED if u.evil else BLUE)
		if active:
			for j in 4:
				draw_rect(Rect2(r.get_center().x-8+j*2,r.end.y+12+j*2,16-j*4,2),GOLD)
	slots = fresh
	var row = order()
	if row and row.back().unit==last_alive() and absf(fresh[row.back().unit.serial]-row.back().rect.position.x)<3:
		# A die marks where the next priority roll comes.
		var x = minf(fresh[row.back().unit.serial]+row.back().w+10,top_button(-1).position.x-34)
		die(Rect2(x,T+18,26,26),5,true,GOLD)

func last_alive():
	for i in range(g.units.size()-1,-1,-1):
		if g.units[i].hp>0:
			return g.units[i]
	return null

func draw_corner():
	var m = mission()
	var left = g.units.filter(func(u):return u.hp>0 and u.evil).size()
	plate(m)
	var title = ["고갯길의 매복","성문 앞의 전투"][g.arena]
	if g.run.faction>=0:
		title = g.run.sagas.goal(g.run.sagas.now()) if g.run.sagas.now() else g.run.TRIALS.entry(g.run,g.run.trial).name if g.run.trial>=0 else g.run.FACTIONS[g.run.faction].name+"  ·  섬멸전"
	if g.run.active:
		title = g.run.goal()
		left+=g.run.pending.size()
	if g.run.siege.on:
		var S = g.run.siege
		write(S.goal(),m.position.x+14,m.position.y+27,20,GOLD)
		write("적 %d"%(left+S.queue.size()),m.position.x+14,m.position.y+27,18,RED,m.size.x-52,HORIZONTAL_ALIGNMENT_RIGHT)
		var at = m.position.x+14
		for e in [["성채",S.keep],["성문",S.gate]]:
			write(e[0],at,m.position.y+50,17,DIM)
			at += span(e[0],17)+5
			write(e[1],at,m.position.y+51,20,PALE if e[1]>3 else RED)
			at += span(e[1],20)+16
		write("%dR"%g.cycle,m.position.x+14,m.position.y+50,17,DIM,m.size.x-28,HORIZONTAL_ALIGNMENT_RIGHT)
		for offset in [27,20]:
			draw_rect(Rect2(m.end.x-offset,m.position.y+13,4,14),DIM)
		title = ""
	if title:
		write(title,m.position.x+14,m.position.y+27,fit(title,165,20),GOLD)
	if title:
		for offset in [27,20]:
			draw_rect(Rect2(m.end.x-offset,m.position.y+13,4,14),DIM)
	var tale = g.run.sagas.now()
	if title:
		write("%d / %d라운드"%[g.cycle,tale.win[1]] if tale and tale.win[0]=="hold" else "%d라운드"%g.cycle,m.position.x+14,m.position.y+50,18,PALE)
		write("남은 적 %d"%left,m.position.x+14,m.position.y+50,18,RED,m.size.x-28,HORIZONTAL_ALIGNMENT_RIGHT)
	var sky = g.land.weather()
	if g.land.sky!="clear":
		var chip = Rect2(m.position.x,m.end.y+5,m.size.x,32)
		plate(chip,Color("4d5a66"))
		write(sky[0]+("  ·  "+sky[1] if sky[1] else ""),chip.position.x,chip.position.y+23,17,BLUE if sky[1] else DIM,chip.size.x)
	if not g.can_deploy():
		var w = knob(top_button(-1),RED if g.show_threat else EDGE,Color("4a1d18f2") if g.show_threat else FILL)
		write("위협",w.position.x,w.position.y+38,21,RED if g.show_threat else PALE,w.size.x)
	for i in 3:
		var lit = [not g.support_used[0],g.speed>1,g.auto][i]
		var r = knob(top_button(i),GOLD if lit and i else EDGE,Color("5a4120f2") if lit and i else FILL)
		var name = ["기록" if g.run.active else "지원","×%d"%g.speed,"자동"][i]
		var plain = i==0 and g.run.active
		write(name,r.position.x,r.position.y+(33 if i==0 and not plain else 38),21,GOLD if lit and not plain else (DIM if i==0 and not plain else PALE),r.size.x)
		if i==0 and not plain:
			write("+1개" if lit else "사용함",r.position.x,r.position.y+51,16,PALE if lit else DIM,r.size.x)
	if g.rushing:
		for k in 2:
			var x = 622+k*22+(int(g.clock*8)%2)*3
			draw_colored_polygon(PackedVector2Array([Vector2(x,T+98),Vector2(x+20,T+110),Vector2(x,T+122)]),GOLD)

# Numbers that differ from the roster show in green or red.
func stat(u,key):
	var base = g.roster[u.id].get(key,u[key])
	return GREEN if u[key]>base else (RED if u[key]<base else PALE)

func draw_card():
	var u = g.inspect if g.inspect else g.current
	var tint = RED if u.evil else BLUE
	if g.can_deploy():
		var b = knob(leader_button(),GOLD,Color("3a2a16f2"))
		write("지휘관 변경",b.position.x,b.position.y+34,21,GOLD,b.size.x)
	var r = knob(card(),EDGE,FILL)
	face(u,Rect2(r.position+Vector2(8,8),Vector2(88,88)),GOLD if u==g.current else tint)
	var x = r.position.x+108
	var w = r.end.x-12-x
	write(u.name,x,r.position.y+28,fit(u.name,w,22),PALE)
	bar(Rect2(x,r.position.y+38,w-52,13),u.hp,u.w,tint)
	write("%d/%d"%[u.hp,u.w],x,r.position.y+51,20,PALE,w,HORIZONTAL_ALIGNMENT_RIGHT)
	var cells = []
	for j in 4:
		cells.append([["결투","힘","방어","공격"][j],int([u.f,u.s,u.d,u.a][j]),stat(u,["f","s","d","a"][j])])
	var used = 0.0
	for c in cells:
		used += span(c[0],17)+4+span(c[1],21)
	var at = float(x)
	for c in cells:
		write(c[0],at,r.position.y+75,17,DIM)
		at += span(c[0],17)+4
		write(c[1],at,r.position.y+76,21,c[2])
		at += span(c[1],21)+(w-used)/3.0
	if u.hero:
		for j in 3:
			at = x+j*(w/3.0)
			gem(Vector2(at+7,r.position.y+90),7,[GOLD,WILL,BLUE][j])
			write("%s %d"%[["위력","의지","운명"][j],[u.m,u.will,u.t][j]],at+18,r.position.y+97,17,[GOLD,WILL,BLUE][j] if [u.m,u.will,u.t][j]>0 else DIM)
	else:
		var words = traits(u)
		write("  ·  ".join(words.slice(0,3)),x,r.position.y+97,fit("  ·  ".join(words.slice(0,3)),w,17),TEAL)

const TEAL = Color("85d6cb")
const TRAITS = {"mounted":"기마","spear":"창","pike":"장창","terror":"공포 유발","flying":"비행","monster":"괴수","ranger":"레인저","banner":"군기","fearless":"불굴"}

func traits(u):
	var out = []
	for key in TRAITS:
		if key in u.traits:
			out.append(TRAITS[key])
	if u.bow:
		out.append("사격 %d칸"%u.reach)
	if u.spells:
		out.append("마법")
	var own = g.profile.names(u)
	for i in mini(3,own.size()):
		if own[i]!="terror":
			out.push_front(g.profile.info(own[i])[0])
	if "shield" in u.weapon:
		out.append("방패")
	if u.hero:
		var t = g.legion.tier(u)
		out.push_front("%s  전투단 %d/%d"%[t[1],g.legion.band(u).size(),t[2]])
	if not u.hero:
		var lord = g.legion.lead(u)
		if lord:
			out.push_front("전투단 "+lord.name.split("(")[0])
	if not out:
		out.append({"infantry":"보병","hero":"영웅","archer":"궁병","support":"지원","monster":"괴수","beast":"야수"}.get(u.role,"보병"))
	return out

# What is acting on this fighter right now.
func states(u):
	var out = []
	for e in [[u.bound>0,"마비",RED],[u.foe>=0,"일대일",GOLD],[u.bulwark>0,"피격 부상 6+",GREEN],[u.van>0,"다음 라운드 선행동",GREEN],[u.rush>0,"돌격  결투 주사위 +1",GREEN],[u.focus>0,"집중  다음 시전 6",GREEN],[g.deeds.silenced(u),"도전 거절  영웅적 행동 봉쇄",RED],[u.shielded>0,"마법 저항 +1",GREEN],[u.guard,"방어 태세",GREEN],[u.brace,"창벽",GREEN],[u.sly,"은밀",GREEN],[u.stun,"다음 행동점 -3",RED],[u.cell in g.land.hills,"고지",GREEN],[g.run.siege.high(u.cell),"성벽  방어 +1 · 엄폐",GREEN],[u.shaken,"공포  행동점 -3",RED],[u.reroll>0,"결투 주사위 +1",GREEN],[u.hold>0,"밀림 면역",GREEN],[u.calm>0,"공포 면역",GREEN],
		[u.veil>0,"피사격 명중 -1",GREEN],[u.aimed>0,"명중 재굴림",GREEN],[u.chain>0,"처치 시 추가 공격",GREEN],[u.tie>0,"유대  결투 +1",GREEN],[u.cover,"수풀 엄폐",GREEN],
		[u.edge>0,"부상 1회 재굴림",GREEN],[u.tough>0,"피격 부상 -1",GREEN],[u.safe,"부상 방지",GREEN],[u.get("stout",0)>0,"완강  1회 피해 최대 %d"%u.get("stout",0),GREEN],[u.get("open",false),"빈틈  방어 -2",RED],[u.foul>0,"명중 -%d"%u.foul,RED],[u.rank>0,"숙련 %d"%u.rank,GOLD]]:
		if e[0]:
			out.append([e[1],e[2]])
	return out

func close_box(): return Rect2(938,606,252,60)
func book_box(): return Rect2(674,606,252,60)
const SHEET_BOX = Rect2(80,40,1120,640)

# The whole profile: numbers and arts in the middle, special rules on the right.
func draw_sheet():
	var u = sheet
	shade()
	plate(SHEET_BOX,RED if u.evil else GOLD,Color("12100df8"))
	draw_rect(Rect2(92,52,250,616),Color("20241ff0"))
	menu.h = self
	menu.g = g
	draw_rect(Rect2(92,482,250,186),Color("151914"))
	draw_set_transform(Vector2(217,532),0,Vector2(1,.24))
	draw_circle(Vector2.ZERO,104,Color(0,0,0,.4))
	draw_set_transform(Vector2.ZERO)
	menu.portrait(u.id,Vector2(217,356),340,244)
	var x = 362.0
	var w = 400.0
	write(u.name,x,92,fit(u.name,w,28),GOLD)
	bar(Rect2(x,106,w-64,14),u.hp,u.w,RED if u.evil else BLUE)
	write("%d/%d"%[u.hp,u.w],x,120,20,PALE,w,HORIZONTAL_ALIGNMENT_RIGHT)
	var cells = [["결투","f"],["힘","s"],["방어","d"],["공격","a"],["용기","courage"],["이동","budget"],["위력","m"],["의지","will"],["운명","t"]]
	for i in 9:
		var at = Vector2(x+(i%5)*82,154+int(i/5)*52)
		write(cells[i][0],at.x,at.y,17,DIM)
		write(int(u[cells[i][1]]),at.x,at.y+27,24,stat(u,cells[i][1]) if cells[i][1]!="budget" else PALE)
	if u.hero:
		var t = g.legion.tier(u)
		write(t[1],x+328,206,17,DIM)
		write("%d/%d"%[g.legion.band(u).size(),t[2]],x+328,233,24,TEAL)
	draw_line(Vector2(x,248),Vector2(x+w,248),EDGE,1)
	var art = g.arts.info(u)
	draw_texture_rect_region(g.arts.SHEET,Rect2(x,256,44,44),Rect2(g.arts.ORDER.find(u.skill)*24,0,24,24))
	write(art[0],x+54,275,19,GOLD)
	write(art[5],x+54,298,fit(art[5],w-54,16),PALE)
	var y = 326.0
	if u.hero:
		write(u.act.name,x,y,fit(u.act.name,w-70,19),GOLD)
		write("무료" if u.act.cost==0 else ("위력" if u.act.resource=="might" else "의지")+" %d"%u.act.cost,x,y,16,DIM,w,HORIZONTAL_ALIGNMENT_RIGHT)
		y += 23
		write(g.valor.describe(u.act),x,y,fit(g.valor.describe(u.act),w,16),PALE)
		y += 29
		write("영웅적 행동",x,y,17,DIM)
		y += 8
		for i in u.menu.size():
			var id = u.menu[i]
			var box = Rect2(x+(i%5)*81,y+int(i/5)*32,77,28)
			var known = id in g.deeds.ALL
			plate(box,EDGE if known else GOLD,Color("171a20") if known else Color("35260f"))
			write(g.deeds.LIST[id][0].trim_prefix("영웅적 "),box.position.x,box.position.y+20,16,DIM if known else PALE,box.size.x)
		y += ceili(u.menu.size()/5.0)*32+22
	if u.spells:
		var names = "  ·  ".join(u.spells.map(func(id):return g.magic.LIST[id][0]))
		write("마법",x,y,17,DIM)
		write(names,x+48,y,fit(names,w-48,17),WILL)
		y += 27
	if u.perks:
		var names = "  ·  ".join(u.perks.map(func(id):return g.run.perks.LIST[id][0]))
		write("특기",x,y,17,DIM)
		write(names,x+48,y,fit(names,w-48,17),GOLD)
		y += 27
	if u.get("member") is Dictionary and u.member.get("gear"):
		for i in u.member.gear.size():
			var id = u.member.gear[i]
			write(g.run.company.label(id),x,y,17,GOLD)
			var from = x+span(g.run.company.label(id),17)+12
			write(g.run.company.effect(id),from,y,fit(g.run.company.effect(id),x+w-from,16),TEAL)
			y += 25
	var list = states(u)
	for i in mini(list.size(),maxi(0,int((596-y)/25)*2)):
		write(list[i][0],x+(i%2)*204,y+int(i/2)*25,fit(list[i][0],196,16),list[i][1])
	# special rules
	var left = 786.0
	var wide = 398.0
	draw_line(Vector2(left-12,60),Vector2(left-12,590),EDGE,1)
	write("특별 규칙",left,86,19,DIM)
	var rules = g.profile.lines(u)
	var step = minf(60,508.0/maxi(1,rules.size()))
	for i in rules.size():
		var at = 112+i*step
		write(rules[i][0],left,at,21 if step>50 else 18,GOLD if i<u.rules.size() else TEAL)
		write(rules[i][1],left,at+(25 if step>50 else step*.46),fit(rules[i][1],wide,18 if step>50 else 16),PALE)
	for b in [[close_box(),"닫기"],[book_box(),"도감"]]:
		var q = knob(b[0],GOLD if b[1]=="닫기" else EDGE)
		write(b[1],q.position.x,q.position.y+41,23,PALE,q.size.x)

# A fighter of the band or the market, shown without a battle.
func show_profile(id,member=null):
	var kept = g.units
	g.units = []
	sheet = g.make_unit(id,Vector2i.ZERO)
	if member:
		sheet.member = member
		g.run.company.outfit(sheet,member)
		g.run.perks.apply(sheet,member)
	sheet.evil = g.roster[id].side=="evil"
	sheet.serial = -9
	sheet.foul = 0
	sheet.reach = clampi(roundi(sheet.shootRange/160.0),3,8) if sheet.shootRange>0 else sheet.reach
	g.units = kept
	g.profile.stale = true
	back = g.run.screen
	g.run.screen = "sheet"

func press_sheet(p):
	if book_box().has_point(p) and not sheet.token:
		g.run.screen = back
		g.open_stage(sheet.art,false)
	elif close_box().grow(8).has_point(p) or not SHEET_BOX.has_point(p):
		g.run.screen = back

func draw_actions():
	var ap = g.ap
	var after = ap
	var near = g.target!=null and g.cost_to(g.target)+3<=ap
	if near:
		after -= g.cost_to(g.target)+3
	elif g.using:
		after -= g.supplies.PRICE_AP
	elif g.spell:
		after -= g.magic.PRICE
	elif g.arting:
		var stand = g.arts.cells(g.current).get(g.focus,g.current.cell) if g.focus!=g.ZERO else g.current.cell
		after -= g.arts.price(g.current)+int(g.spent.get(stand,0))
	elif g.focus!=g.ZERO:
		after -= g.spent[g.focus]
	var d = dock()
	plate(d)
	write("행동점",d.position.x+14,d.position.y+22,18,DIM)
	var most = maxi(g.current.budget,ap)
	for j in most:
		var spent = j>=after and j<ap
		gem(Vector2(d.position.x+88+j*(22 if most<12 else 17),d.position.y+16),12 if most<12 else 9,GOLD if spent else GREEN,j<ap and (not spent or fmod(g.clock,.8)<.5))
	# The side's shared spirit; the part an aimed art would use blinks.
	var use = g.arts.spirit(g.current) if g.arting else 0
	write("기세",d.end.x-176,d.position.y+22,18,DIM)
	for j in g.arts.MOST:
		var full = j<g.spirit[0]
		var going = full and j>=g.spirit[0]-use
		gem(Vector2(d.end.x-124+j*21,d.position.y+16),12 if full else 9,Color("ff9b4a"),full and (not going or fmod(g.clock,.8)<.5))
	var ready = g.feat_ready(g.current)
	var stock = g.supplies.total()
	var bold = ready or g.current.menu.any(func(id):return g.deeds.can(g.current,id))
	for i in keys():
		var art = g.arts.info(g.current)
		var on = [g.arts.can(g.current),ap>=3 and not g.current.bound,ap>=2 and not g.current.bound,g.magic.can(g.current),bold,stock>0 and ap>=g.supplies.PRICE_AP][i]
		var lit = [g.arting,near,false,book=="magic" or g.spell!="",book=="deeds",tray or g.using!=""][i]
		var r = knob(action(i),GOLD if lit else EDGE,Color("4a3417") if lit else (Color("1a2133") if on else Color("10131c")),on)
		var icon = 3 if i==1 and g.current.bow else [0,1,2,8,5,6][i]
		var spot = Vector2(roundf((r.size.x-48)/2),4)
		if i==0:
			draw_texture_rect_region(g.arts.SHEET,Rect2(r.position+spot,Vector2(48,48)),Rect2(g.arts.ORDER.find(g.current.skill)*24,0,24,24),Color.WHITE if on else Color(.42,.40,.40,.75))
		else:
			draw_texture_rect_region(ACTIONS,Rect2(r.position+spot,Vector2(48,48)),Rect2(icon*24,0,24,24),Color.WHITE if on else Color(.42,.40,.40,.75))
		write([g.arts.SHORT.get(g.current.skill,art[0]),"사격" if g.current.bow else "공격","방어","마법","영웅","소모품"][i],r.position.x,r.position.y+68,18,(GOLD if lit else PALE) if on else Color("766d5e"),r.size.x)
		var foot = r.position.y+76
		if i==0:
			var n = g.arts.price(g.current)
			var z = g.arts.spirit(g.current)
			var x = r.get_center().x-((n+z)*13-13)/2.0
			for k in n+z:
				gem(Vector2(x+k*13,foot),6,(GREEN if k<n else Color("ff9b4a")) if on else Color("6d6452"))
		elif i<3:
			cost(COST[i],r.get_center().x+(COST[i]-1)*8,foot,GREEN if on else Color("6d6452"))
		elif i==4:
			if g.current.hero:
				var n = clampi(int(g.current.m),1,5)
				cost(n,r.get_center().x+(n-1)*8,foot,GOLD if on and g.current.m>0 else Color("6d6452"))
		elif i==5:
			outlined(stock,r.end.x-30,r.position.y+22,18,GOLD if stock else DIM,24,HORIZONTAL_ALIGNMENT_RIGHT)
			cost(2,r.get_center().x+8,foot,GREEN if on else Color("6d6452"))
		else:
			cost(2,r.get_center().x+8,foot,GREEN if on else Color("6d6452"))
	if ap==0 or not can_do_more():
		var glow = .25+.25*sin(g.clock*6)
		draw_rect(end_button().grow(6),Color(GOLD,glow))
	var e = knob(end_button(),GOLD if ap==0 else EDGE,Color("6b4d22") if ap==0 or not can_do_more() else FILL)
	if g.fuse>0:
		draw_rect(Rect2(e.position+Vector2(8,e.size.y-12),Vector2((e.size.x-16)*g.fuse/1.4,5)),GOLD)
	var q = knob(wait_button())
	var hold = not g.current.waited and not g.current.moved and ap>=g.current.budget and g.index<g.units.size()-1
	write("대기",q.position.x,q.position.y+52,20,PALE if hold else Color("6f6a5e"),q.size.x)
	write("차례",e.position.x,e.position.y+40,23,PALE,e.size.x)
	write("종료",e.position.x,e.position.y+69,23,PALE,e.size.x)
	if g.memo:
		var u = knob(undo_button())
		draw_texture_rect_region(ACTIONS,Rect2(u.position+Vector2(12,11),Vector2(30,30)),Rect2(168,0,24,24))
		write("되돌리기",u.position.x+46,u.position.y+34,20,PALE)
	if tray:
		draw_tray()
	if book:
		draw_book()

# Heroic actions or spells, two to a row.
func draw_book():
	plate(book_rect(),GOLD)
	var list = pages()
	for i in list.size():
		var id = list[i]
		var r = book_cell(i)
		var picked = book=="deeds" and deed==id
		if book=="magic":
			var e = g.magic.LIST[id]
			var on = g.magic.can(g.current) and not g.magic.cells(g.current,id).is_empty()
			r = knob(r,EDGE,Color("1a1a2c") if on else Color("10131c"),on)
			write(e[0],r.position.x+14,r.position.y+36,fit(e[0],160,21),PALE if on else Color("766d5e"))
			write("%d+"%e[1],r.position.x,r.position.y+37,23,WILL if on else Color("6d6452"),r.size.x-14,HORIZONTAL_ALIGNMENT_RIGHT)
			continue
		var own = id=="own"
		var on = g.feat_ready(g.current) if own else g.deeds.can(g.current,id)
		var name = g.current.act.name if own else g.deeds.LIST[id][0].trim_prefix("영웅적 ")
		r = knob(r,GOLD if picked else EDGE,Color("4a3417") if picked else (Color("251d14") if on else Color("10131c")),on)
		write(name,r.position.x+14,r.position.y+36,fit(name,r.size.x-44,21),(GOLD if own else PALE) if on else Color("766d5e"))
		if not own or g.current.act.cost:
			gem(Vector2(r.end.x-18,r.get_center().y),9,(WILL if own and g.current.act.resource!="might" else GOLD) if on else Color("6d6452"))

func draw_tray():
	var list = g.supplies.held()
	plate(tray_box(),GOLD)
	if not list:
		write("소모품 없음",tray_box().position.x,tray_box().get_center().y+8,20,DIM,tray_box().size.x)
	for i in list.size():
		var id = list[i]
		var r = knob(tray_cell(i),GOLD if g.using==id else EDGE,Color("4a3417") if g.using==id else Color("0f1112"))
		draw_texture_rect(menu.texture("res://items/%s.png"%id),Rect2(r.position+Vector2(8,4),Vector2(63,66)),false)
		outlined(int(g.supplies.bag()[id]),r.position.x,r.end.y-6,20,PALE,r.size.x-6,HORIZONTAL_ALIGNMENT_RIGHT)

func can_do_more(): return g.ap>=2 or g.paths.size()>1

func draw_forecast():
	var r = forecast()
	if book=="deeds":
		if deed:
			draw_act(side_panel())
		return
	if g.spell:
		draw_spell(side_panel())
		return
	if g.using:
		draw_item(r)
		return
	if g.arting:
		draw_art(r)
		return
	if g.target:
		var price = g.cost_to(g.target)+3
		var o = odds()
		var ok = price<=g.ap
		g.loss = roundi(minf(g.target.hp,o.blow)) if ok else 0
		plate(r,GOLD if ok else Color("7a3a30"))
		if not ok:
			write(g.refusal(g.target),r.position.x,r.position.y+60,22,RED,r.size.x)
			return
		var third = (r.size.x-16)/3
		var tone = GREEN if o.win>=.6 else (GOLD if o.win>=.4 else RED)
		var cols = [["명중" if o.shoot else "승률",o.win,tone],["처치",o.kill,PALE],["피격",o.hurt,RED if o.hurt>.005 else DIM]]
		for k in 3:
			write(cols[k][0],r.position.x+8+k*third,r.position.y+25,18,DIM,third)
			write(percent(cols[k][1]),r.position.x+8+k*third,r.position.y+52,26,cols[k][2],third)
		confirm_bar(r,"사격" if o.shoot else ("돌진" if o.charge else "공격"),price)
		var tags = factors(o)
		if tags:
			var strip = Rect2(r.position.x,r.position.y-32,r.size.x,28)
			plate(strip,EDGE)
			tags = tags.slice(0,5)
			write("  ·  ".join(tags),strip.position.x,strip.position.y+20,fit("  ·  ".join(tags),strip.size.x-16,16),GOLD,strip.size.x)
		var head = g.field.camera*(g.pos(g.target.cell)-Vector2(0,g.height(g.target)+12))
		outlined(percent(o.win),head.x-40,head.y,21,PALE,80)
	elif g.focus!=g.ZERO:
		plate(r,GOLD)
		var danger = int(g.threat.get(g.focus,0))
		var line = "%d칸%s"%[g.route.size(),"  ·  수풀" if g.focus in g.land.woods else ""]
		if danger:
			var w = span(line+"  ·  ",21)
			var full = w+span("위협 %d"%danger,21)
			write(line+"  ·  ",r.get_center().x-full/2,r.position.y+37,21,PALE)
			write("위협 %d"%danger,r.get_center().x-full/2+w,r.position.y+37,21,RED)
		else:
			write(line,r.position.x,r.position.y+37,22,PALE,r.size.x)
		confirm_bar(r,"이동",g.spent[g.focus])
	elif g.timer>0:
		lines(g.message,r,GOLD)

# Position and nerve that change this duel.
func factors(o):
	var a = g.current
	var b = g.target
	var out = []
	if b.bulwark: out.append("영웅의 수비")
	if b.bound: out.append("마비")
	if not o.shoot:
		if a.standard: out.append("군기")
		if b.standard: out.append("적 군기")
		if RULES.elven(a) and not RULES.elven(b) and RULES.skill(a,b)==RULES.skill(b,a): out.append("요정 무기")
		if RULES.heavy(a): out.append("양손 무기")
		if o.charge and a.weapon=="lance": out.append("랜스")
		out.append_array(g.profile.at_work(a,b,false))
		if b.caught: out.append("포위")
		if a.caught: out.append("역포위")
		if a.flank: out.append("협공")
		if a.backed: out.append("창 지원")
		if b.backed: out.append("적 창 지원")
		if b.wall: out.append("적 성벽")
		elif b.high: out.append("적 고지")
		if a.wall: out.append("성벽")
		elif a.high: out.append("고지")
		if a.tie: out.append("유대")
		if RULES.scared(a,b): out.append("공포")
	else:
		if b.cover or b.veil>0: out.append("엄폐")
		if a.lit: out.append("불화살")
		out.append_array(g.profile.at_work(a,b,true))
		if a.high: out.append("고지")
		if b.high: out.append("적 고지")
	return out

func draw_item(r):
	var item = g.supplies.ITEMS[g.using]
	r = Rect2(r.position-Vector2(0,30),r.size+Vector2(0,30))
	plate(r,GOLD,Color("2a2015f5"))
	write(item[0],r.position.x+12,r.position.y+30,fit(item[0],r.size.x-24,21),GOLD)
	var rows = item[4].split("  ·  ")
	for i in rows.size():
		write(rows[i],r.position.x+12,r.position.y+54+i*20,fit(rows[i],r.size.x-24,17),PALE)
	var b = Rect2(Vector2(r.position.x+8,r.end.y-50),Vector2(r.size.x-16,42))
	var on = g.focus!=g.ZERO and g.focus in g.supplies.cells(g.current,g.using)
	var any = not g.supplies.cells(g.current,g.using).is_empty()
	if on:
		b = knob(b,GOLD,Color("a87831"))
		write("사용",b.position.x,b.position.y+29,21,Color("fff6df"),b.size.x)
	else:
		write("대상 선택" if any else "대상 없음",b.position.x,b.position.y+29,19,GOLD if any else RED,b.size.x)

# The weapon art: what it does, and what will come of it on the chosen enemy.
func draw_art(r):
	var u = g.current
	var art = g.arts.info(u)
	r = Rect2(r.position-Vector2(0,58),r.size+Vector2(0,58))
	plate(r,GOLD,Color("1a2133f8"))
	write(art[0],r.position.x+12,r.position.y+30,21,GOLD)
	var rows = art[5].split("  ·  ")
	for i in rows.size():
		write(rows[i],r.position.x+12,r.position.y+55+i*21,fit(rows[i],r.size.x-24,17),PALE)
	var b = Rect2(Vector2(r.position.x+8,r.end.y-52),Vector2(r.size.x-16,44))
	var open = g.arts.cells(u)
	if g.focus in open:
		var stand = open[g.focus]
		var v = g.occupant(g.focus)
		var word = ""
		var tint = GOLD
		var t = g.arts.outlook(u,g.focus,stand)
		if t:
			word = "밀림 면역" if t[1]=="firm" else ({"fall":"추락  "+("즉사" if g.arts.dies(v) else "피해 2"),"drop":"추락  피해 1","hit":"충돌 피해","fire":"화상 피해","edge":"","":"%d칸 밀침"%t[0].size()}[t[1]])
			tint = DIM if t[1]=="firm" else (RED if t[1] in ["fall","hit","fire","drop"] else GOLD)
		elif art[3]=="foe":
			var shoot = u.skill=="pin"
			g.size_up(u,v,stand)
			if u.skill=="leap":
				u.flank = 1
			word = ("명중 " if shoot else "승률 ")+percent(RULES.chance(u,v,0,0,0,shoot))
			tint = GREEN
		elif u.skill=="sweep":
			word = "대상 %d명"%g.arts.around(u,u.cell).size()
		if word:
			outlined(word,r.position.x,r.position.y-10,21,tint,r.size.x)
		b = knob(b,GOLD,Color("a87831"))
		write("사용",b.position.x,b.position.y+30,21,Color("fff6df"),b.size.x)
	else:
		plate(b)
		var why = "행동점 부족" if g.ap<g.arts.price(u) else ("기세 부족" if not g.arts.can(u) else ("대상 선택" if open else "대상 없음"))
		write(why,b.position.x,b.position.y+29,19,GOLD if open else RED,b.size.x)

func paragraph(text,r,y,size=16):
	var line = ""
	for word in text.split("  ·  "):
		var next = word if not line else line+"  ·  "+word
		if line and span(next,size)>r.size.x-24:
			write(line,r.position.x+12,y,size,PALE)
			y += 21
			line = word
		else:
			line = next
	write(line,r.position.x+12,y,fit(line,r.size.x-24,size),PALE)

func draw_act(r):
	var u = g.current
	var own = deed=="own"
	var on = g.feat_ready(u) if own else g.deeds.can(u,deed)
	var name = u.act.name if own else g.deeds.LIST[deed][0]
	plate(r,GOLD if on else EDGE,Color("2a2015f8"))
	write(name,r.position.x+12,r.position.y+30,fit(name,r.size.x-24,21),GOLD)
	paragraph(g.valor.describe(u.act) if own else g.deeds.LIST[deed][1],r,r.position.y+55)
	var b = Rect2(Vector2(r.position.x+8,r.end.y-52),Vector2(r.size.x-16,44))
	if on:
		gold_plate(b)
		write("발동",b.position.x,b.position.y+30,21,Color("fff6df"),b.size.x)
	else:
		var why = g.deeds.why(u,deed)
		if own:
			why = "사용 완료" if not u.feat else (("위력 부족" if u.act.resource=="might" else "의지 부족") if not g.valor.can_act(u) else "대상 없음")
		plate(b)
		write(why,b.position.x,b.position.y+29,19,DIM,b.size.x)

# Dice of Will against the difficulty, then the target's own Will against the result.
func draw_spell(r):
	var u = g.current
	var e = g.magic.LIST[g.spell]
	plate(r,WILL,Color("1a1a2cf8"))
	write(e[0],r.position.x+12,r.position.y+30,fit(e[0],r.size.x-80,22),WILL)
	write("%d+"%e[1],r.position.x,r.position.y+31,23,PALE,r.size.x-12,HORIZONTAL_ALIGNMENT_RIGHT)
	paragraph(e[4],r,r.position.y+54)
	for i in 2:
		var on = g.dicing>1 if i==0 else g.dicing<mini(4,int(u.will))
		var q = knob(dice_button(i),EDGE,FILL,on)
		var c = q.get_center()
		draw_rect(Rect2(c-Vector2(9,2),Vector2(18,4)),PALE if on else Color("5f574b"))
		if i:
			draw_rect(Rect2(c-Vector2(2,9),Vector2(4,18)),PALE if on else Color("5f574b"))
	write("의지 %d / %d"%[g.dicing,u.will],r.position.x,dice_button(0).position.y+30,20,WILL,r.size.x)
	var open = g.magic.cells(u,g.spell)
	var v = g.occupant(g.focus) if g.focus in open else null
	var foe = v if v and v.evil!=u.evil else null
	var line = "성공 "+percent(g.magic.odds(g.spell,g.dicing,foe))
	var t = g.magic.outlook(u,g.spell,v) if foe else []
	if t and t[1] in ["fall","hit","fire","drop"]:
		line += "  ·  "+{"fall":"추락","hit":"충돌","fire":"화상","drop":"추락"}[t[1]]
	elif foe and g.magic.ward(foe):
		line += "  ·  저항 %d개"%g.magic.ward(foe)
	write(line,r.position.x+8,dice_button(0).end.y+22,fit(line,r.size.x-16,18),GOLD if foe else DIM,r.size.x-16)
	var b = Rect2(Vector2(r.position.x+8,r.end.y-50),Vector2(r.size.x-16,43))
	if g.focus in open and g.magic.can(u):
		b = knob(b,WILL,Color("5a3d86"))
		write("시전",b.position.x,b.position.y+29,21,Color("fff6df"),b.size.x)
	else:
		plate(b)
		write(g.magic.why(u) if not g.magic.can(u) else ("대상 선택" if open else "대상 없음"),b.position.x,b.position.y+28,19,GOLD if open else RED,b.size.x)

# The dice lie on the table and a hero can still turn them.
func draw_dare():
	var r = might_box()
	var a = g.ask.by
	var b = g.ask.u
	plate(r,GOLD,Color("17130ffa"))
	face(a,Rect2(r.position+Vector2(14,14),Vector2(82,82)),RED if a.evil else BLUE)
	face(b,Rect2(Vector2(r.end.x-96,r.position.y+14),Vector2(82,82)),GOLD)
	var mid = r.get_center().x
	write("영웅적 도전",mid-130,r.position.y+42,26,GOLD,260)
	write("결투 %d : %d   ·   상처 %d : %d"%[a.f,b.f,a.hp,b.hp],mid-130,r.position.y+78,19,PALE,260)
	var yes = might_button(0)
	gold_plate(yes)
	write("수락",yes.position.x,yes.position.y+38,24,Color("fff6df"),yes.size.x)
	var no = knob(might_button(1))
	write("거절",no.position.x,no.position.y+38,24,PALE,no.size.x)

func draw_might():
	var r = might_box()
	var res = g.result
	var a = g.current
	var b = g.target
	var u = g.ask.u
	var rolling = g.elapsed<.38 and not res.seen
	var roll = int(g.clock*18)
	plate(r,GOLD,Color("17130ffa"))
	face(a,Rect2(r.position+Vector2(14,14),Vector2(82,82)),GOLD if a==u else (RED if a.evil else BLUE))
	face(b,Rect2(Vector2(r.end.x-96,r.position.y+14),Vector2(82,82)),GOLD if b==u else (RED if b.evil else BLUE))
	var mid = r.get_center().x
	if res.step=="wound":
		write("부상 %d+"%res.threshold,mid-130,r.position.y+48,30,PALE,260)
		write("%d 부족"%g.ask.n if not res.hits else "피해 %d"%res.hits,mid-130,r.position.y+82,21,DIM,260)
	else:
		var won = res.wins
		die(Rect2(r.position+Vector2(112,28),Vector2(54,54)),roll%6+1 if rolling else res.left,rolling or won,RED if a.evil else BLUE)
		if res.ranged:
			write("%d+"%res.need,r.end.x-176,r.position.y+68,32,PALE,70)
		else:
			die(Rect2(Vector2(r.end.x-166,r.position.y+28),Vector2(54,54)),(roll+3)%6+1 if rolling else res.right,rolling or not won,RED if b.evil else BLUE)
		write("명중" if res.ranged else "결투",mid-70,r.position.y+50,24,PALE,140)
		if not rolling and not res.ranged and res.left==res.right:
			write("동점 패배",mid-70,r.position.y+80,18,RED,140)
		elif not rolling:
			write("빗나감" if res.ranged else "패배",mid-70,r.position.y+80,18,RED,140)
	if rolling:
		return
	var yes = might_button(0)
	gold_plate(yes)
	var gain = "피해 +1" if res.step=="wound" else ("명중" if res.ranged else "승리")
	write(gain,yes.position.x+18,yes.position.y+38,24,Color("fff6df"))
	write("위력 %d / %d"%[g.ask.n,u.m],yes.position.x,yes.position.y+37,21,Color("3a2410"),yes.size.x-18,HORIZONTAL_ALIGNMENT_RIGHT)
	var no = knob(might_button(1))
	write("유지",no.position.x,no.position.y+38,24,PALE,no.size.x)

func confirm_bar(r,text,price):
	var b = Rect2(r.position+Vector2(8,58),Vector2(r.size.x-16,r.size.y-66))
	b = knob(b,GOLD,Color("a87831"))
	var w = span(text,21)+12+price*16
	var x = b.get_center().x-w/2
	write(text,x,b.position.y+28,21,Color("fff6df"))
	cost(price,x+w-8,b.position.y+20,GREEN)

func lines(text,r,color):
	var rows = str(text).split("\n")
	for i in rows.size():
		outlined(rows[i],r.position.x,r.get_center().y+8+(i-(rows.size()-1)*.5)*27,20,color,r.size.x)

func draw_events():
	if g.phase=="dare":
		draw_dare()
		return
	if g.phase=="might":
		draw_might()
		return
	# While somebody else acts the dock turns into a readable duel report.
	var r = dock()
	plate(r)
	if g.phase in ["strike","hit"] and g.target:
		var a = g.current
		var b = g.target
		var done = g.phase=="hit"
		var res = g.result
		var won = not res.counter and not res.missed
		face(a,Rect2(r.position+Vector2(12,14),Vector2(76,76)),RED if a.evil else BLUE)
		face(b,Rect2(Vector2(r.end.x-88,r.position.y+14),Vector2(76,76)),RED if b.evil else BLUE)
		done = done or res.seen
		var roll = int(g.clock*18)
		die(Rect2(r.position+Vector2(100,28),Vector2(44,44)),res.left if done else roll%6+1,not done or won,RED if a.evil else BLUE)
		if res.ranged:
			write("%d+"%res.need,r.end.x-146,r.position.y+60,24,PALE,48)
		else:
			die(Rect2(Vector2(r.end.x-144,r.position.y+28),Vector2(44,44)),res.right if done else (roll+3)%6+1,not done or not won,RED if b.evil else BLUE)
		if g.phase=="hit":
			var hit = int(res.damage)
			write(res.verb,r.position.x+146,r.position.y+45,20,GOLD,144)
			write("피해 %d"%hit if hit else "피해 없음",r.position.x+146,r.position.y+73,20,RED if hit else DIM,144)
		else:
			write("사격" if res.ranged else "결투",r.position.x+146,r.position.y+58,22,PALE,144)
		var half = r.size.x/2-16
		write(a.name,r.position.x+12,r.end.y-13,fit(a.name,half,17),DIM,half,HORIZONTAL_ALIGNMENT_LEFT)
		write(b.name,r.get_center().x+4,r.end.y-13,fit(b.name,half,17),DIM,half,HORIZONTAL_ALIGNMENT_RIGHT)
		return
	face(g.current,Rect2(r.position+Vector2(16,22),Vector2(84,84)),GOLD)
	var w = r.size.x-132
	write(g.current.name,r.position.x+116,r.position.y+60,fit(g.current.name,w,23),PALE,w,HORIZONTAL_ALIGNMENT_LEFT)
	write("이동 중" if g.phase=="walk" else "행동 중",r.position.x+116,r.position.y+90,19,RED if g.current.evil else BLUE)

func shade():
	draw_rect(Rect2(L,T,R-L,B-T),Color("070605e8"))

func draw_support():
	shade()
	write("지원군 선택",60,58,28,GOLD)
	write("지휘관의 첫 공격   ·   주사위 +1   ·   전투력 지원",60,86,18,DIM)
	for i in 2:
		var r = Rect2(60+i*300,98,284,58)
		plate(r,GOLD if g.side==i else EDGE,Color("3a2a16") if g.side==i else FILL)
		var text = ["아군","적군"][i]+"  "+g.roster[g.team[i]].name
		write(text,r.position.x+10,r.position.y+37,fit(text,264,21),PALE if g.side==i else DIM,264)
	plate(Rect2(1080,98,130,58))
	write("닫기",1080,135,22,PALE,130)
	for k in 12:
		if g.page*12+k>=g.choices.size():
			break
		var id = g.choices[g.page*12+k]
		var u = g.roster[id]
		var r = Rect2(60+(k%3)*390,170+int(k/3)*108,378,98)
		var on = g.team[g.side]==id
		plate(r,GOLD if on else EDGE,Color("3a2a16") if on else FILL)
		write(u.name,r.position.x+18,r.position.y+40,fit(u.name,340 if not on else 260,22),PALE)
		if on:
			write("선택됨",r.position.x,r.position.y+40,17,GOLD,r.size.x-18,HORIZONTAL_ALIGNMENT_RIGHT)
		var x = r.position.x+18
		for s in [["결투",u.f],["힘",u.s],["방어",u.d],["공격",u.a]]:
			write(s[0],x,r.position.y+76,18,DIM)
			x += span(s[0],18)+6
			write(int(s[1]),x,r.position.y+77,21,PALE)
			x += 36
	var pages = ceili(g.choices.size()/12.0)
	for q in [[260,"이전",g.page>0],[860,"다음",g.page<pages-1]]:
		plate(Rect2(q[0],614,160,64))
		write(q[1],q[0],654,22,PALE if q[2] else Color("5f574b"),160)
	write("%d / %d"%[g.page+1,pages],540,654,22,DIM,200)

func draw_outcome():
	var age = g.clock-g.run.ended if g.run.ended>=0 else 9.0
	var open = smoothstep(0,.25,age)
	draw_rect(Rect2(L,T,R-L,B-T),Color(.02,.01,.01,.66*open))
	var win = g.outcome=="승리"
	var r = Rect2(360,176-(1-open)*30,560,312)
	var tone = GOLD if win else Color("a34f41")
	draw_rect(Rect2(L,r.position.y+34,R-L,64),Color(tone,.20*open))
	if win:
		for i in 46:
			var fall = fmod(age*(120+i%6*34)+i*71,B-T+60)
			var p = Vector2(L+fposmod(i*149.0+sin(age*2+i)*34,R-L),T-30+fall)
			draw_rect(Rect2(p.round(),Vector2(7,4) if sin(age*7+i)>0 else Vector2(4,7)),Color([GOLD,Color("fff0c0"),Color("d98a2b"),BLUE][i%4],.85*open))
	plate(r,tone,Color("17130ff5"))
	var size = int(lerpf(84,54,smoothstep(0,.22,age)))
	write(g.outcome,r.position.x,r.position.y+78,size,GOLD if win else RED,r.size.x)
	var mine = g.units.filter(func(u):return not u.evil)
	var detail = "%d라운드   ·   생존 %d / %d"%[g.cycle,mine.filter(func(u):return u.hp>0).size(),mine.size()]
	if win and g.run.active:
		detail+="   ·   +%d 금화"%int(g.run.last_reward*smoothstep(.2,.8,age))
	elif g.run.active:
		detail+="   ·   "+("퇴각" if g.run.retreat else "군기 %d / 3"%int(g.run.state.morale))
	write(detail,r.position.x,r.position.y+116,20,PALE,r.size.x)
	if g.run.active and win or g.run.notes and g.run.ended>=0:
		var rows = []
		if g.run.active and win and g.run.job.get("goal"):
			var side = g.run.company.GOALS[g.run.job.goal]
			rows.append([("추가 목표  %s  +%d"%[side[0],side[1]]) if g.run.goal_met else "추가 목표 실패  %s"%side[0],GOLD if g.run.goal_met else DIM])
		for e in g.run.company.fled if g.run.active and win else []:
			rows.append(["%s  도주  ·  숙적"%g.roster[e.id].name,RED])
		for n in g.run.notes:
			rows.append([n[0],GOLD if n[1] else RED])
		for k in mini(rows.size(),4):
			outlined(rows[k][0],r.position.x,r.end.y+34+k*28,19,rows[k][1],r.size.x)
	var w = 42.0
	var ace = mine[0]
	for u in mine:
		if u.kills>ace.kills:
			ace = u
	for i in mini(mine.size(),12):
		var late = smoothstep(.2+i*.05,.4+i*.05,age)
		var box = Rect2(640-mini(mine.size(),12)*w/2+i*w,r.position.y+130+(1-late)*14,w-4,w-4)
		if late<=0:
			continue
		face(mine[i],box,GOLD if mine[i]==ace and ace.kills else (BLUE if mine[i].hp>0 else RED))
		if mine[i].hp<=0:
			draw_rect(box.grow(-2),Color(.35,.04,.02,.55))
		if mine[i].kills:
			outlined(mine[i].kills,box.position.x,box.end.y+3,17,GOLD,box.size.x-2,HORIZONTAL_ALIGNMENT_RIGHT)
	if ace.kills and mine.size()>1:
		outlined("최다 처치   %s   %d"%[ace.name,ace.kills],L,r.position.y-14,20,GOLD,R-L)
	gold_plate(Rect2(392,366,235,76))
	plate(Rect2(652,366,235,76))
	var next = "진영 선택" if g.run.faction>=0 else "다른 전장"
	if g.run.trial>=0 and g.run.lobby()!="factions":
		next = "요새 방어" if g.run.siege.on else ("역사 전투" if g.run.sagas.now() else "시련의 장")
	if g.run.active:
		next = ("원정 완수" if g.run.state.cleared==70 else "전리품") if win else ("원정 지도" if g.run.retreat else "다시 도전")
	write(next,392,413,24,Color("fff6df"),235)
	write("야영지",652,413,24,PALE,235)

# ---- touch; true when the HUD used the tap
func hit(r,p,pad=4): return r.grow(pad).has_point(p)

func press(p):
	if hit(mission(),p):
		g.run.screen = "pause"
		return true
	for i in 3:
		if Rect2(top_button(i).position-Vector2(2,8),Vector2(80,78)).has_point(p):
			if i==0 and g.run.active:
				g.run.screen = "log"
			elif i==0:
				g.choose(0)
			elif i==1:
				g.speed = g.speed%3+1
				g.run.save()
			else:
				g.auto = not g.auto
				if g.phase=="ready":
					g.clear_selection()
			return true
	if not g.can_deploy() and Rect2(top_button(-1).position-Vector2(2,8),Vector2(80,78)).has_point(p):
		g.show_threat = not g.show_threat
		return true
	if g.can_deploy() and hit(leader_button(),p,0):
		g.open_stage(g.commander,true)
		return true
	if g.phase in ["might","dare"]:
		if g.elapsed>.38 or g.phase=="might" and g.result.seen:
			for i in 2:
				if hit(might_button(i),p):
					g.answer(i==0)
					return true
		return might_box().has_point(p)
	if hit(card(),p,0):
		back = ""
		sheet = g.inspect if g.inspect else g.current
		g.run.screen = "sheet"
		return true
	if not playable():
		return hit(card(),p) or hit(mission(),p)
	for e in order():
		if hit(e.rect,p,2):
			g.select_unit(e.unit)
			return true
	if tray:
		var list = g.supplies.held()
		for i in list.size():
			if tray_cell(i).has_point(p):
				pick_item(list[i])
				return true
	if book:
		for i in pages().size():
			if book_cell(i).has_point(p):
				open_page(pages()[i])
				return true
		if deed and side_panel().has_point(p):
			perform()
			return true
	if g.spell and side_panel().has_point(p):
		for i in 2:
			if hit(dice_button(i),p):
				g.dicing = clampi(g.dicing+i*2-1,1,mini(4,maxi(1,int(g.current.will))))
				g.sound(preload("res://ui_select.wav"),-12)
				return true
		if p.y>side_panel().end.y-56:
			g.use_spell(g.focus)
		return true
	for i in keys():
		if hit(action(i),p,1):
			act(i)
			return true
	if g.memo and hit(undo_button(),p,2):
		g.take_back()
		return true
	if g.using and hit(Rect2(forecast().position-Vector2(0,30),forecast().size+Vector2(0,30)),p):
		if g.focus in g.supplies.cells(g.current,g.using):
			g.use_item(g.focus)
			tray = false
		return true
	if hit(wait_button(),p,1):
		if not g.hold_off():
			g.note("대기 불가")
		return true
	if hit(end_button(),p,3):
		g.next_turn()
		return true
	if g.arting and hit(Rect2(forecast().position-Vector2(0,58),forecast().size+Vector2(0,58)),p):
		if g.focus in g.arts.cells(g.current):
			g.use_art(g.focus)
		return true
	if book:
		book = ""
		if not hit(dock(),p,0):
			return true
	if (g.target or g.focus!=g.ZERO) and hit(forecast(),p):
		g.confirm()
		return true
	return hit(card(),p) or hit(mission(),p) or hit(dock(),p,0)

func open_page(id):
	g.sound(preload("res://ui_select.wav"),-10)
	if book=="deeds":
		if deed==id:
			perform()
		deed = id
		return
	book = ""
	g.clear_selection()
	g.spell = id
	g.dicing = mini(2,maxi(1,int(g.current.will)))
	var open = g.magic.cells(g.current,id).keys()
	if open.size()==1:
		g.focus = open[0]

func perform():
	if deed=="own":
		if g.feat_ready(g.current):
			book = ""
			g.use_feat()
	elif g.deeds.can(g.current,deed):
		book = ""
		g.deeds.perform(g.current,deed)

func pick_item(id):
	g.clear_selection()
	if g.ap<g.supplies.PRICE_AP:
		g.note("행동점 부족")
		return
	g.using = id
	tray = false # the board underneath may hold the target
	var cells = g.supplies.cells(g.current,id).keys()
	if cells.size()==1 or g.current.cell in cells and g.supplies.ITEMS[id][2] in ["self","circle"]:
		g.focus = cells[0]
	g.sound(preload("res://ui_select.wav"),-8)

func key(code):
	if g.run.screen=="sheet":
		if code in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER]:
			g.run.screen = back
		return
	if g.run.screen or g.outcome or g.showcase_index>=0:
		return
	if code==KEY_ESCAPE:
		if book:
			book = ""
		elif g.target or g.focus!=g.ZERO or g.using or g.arting or g.spell:
			g.cancel_order()
		else:
			g.run.screen = "pause"
	elif g.phase in ["might","dare"]:
		if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			g.answer(code!=KEY_SPACE)
	elif not playable():
		return
	elif code>=KEY_1 and code<=KEY_6:
		act(code-KEY_1)
	elif code in [KEY_ENTER,KEY_KP_ENTER] and book=="deeds":
		perform()
	elif code in [KEY_ENTER,KEY_KP_ENTER] and g.spell:
		g.use_spell(g.focus)
	elif code in [KEY_ENTER,KEY_KP_ENTER] and g.arting:
		if g.focus in g.arts.cells(g.current):
			g.use_art(g.focus)
	elif code==KEY_W:
		g.hold_off()
	elif code in [KEY_ENTER,KEY_KP_ENTER] and g.using:
		if g.focus in g.supplies.cells(g.current,g.using):
			g.use_item(g.focus)
	elif code in [KEY_ENTER,KEY_KP_ENTER] and (g.target or g.focus!=g.ZERO):
		g.confirm()
	elif code==KEY_SPACE:
		g.next_turn()
	elif code in [KEY_Z,KEY_BACKSPACE]:
		g.take_back()

func act(i):
	var was_book = book
	book = ""
	if i!=5:
		tray = false
	if i==5:
		var open = not tray
		g.clear_selection()
		tray = open
		return
	if i==0:
		if g.arting and g.focus in g.arts.cells(g.current):
			g.use_art(g.focus)
			return
		var aim = g.target.cell if g.target else g.ZERO
		var was = g.arting
		g.clear_selection()
		g.arting = not was
		if g.arting:
			var open = g.arts.cells(g.current)
			if aim in open:
				g.focus = aim
			elif open.size()==1:
				g.focus = open.keys()[0]
	elif i<3 and g.ap<COST[i]:
		g.note("행동점 부족")
	elif i==1:
		if g.target:
			g.confirm()
		else:
			g.clear_selection()
			g.intent = 1
			g.note(HINT_FIGHT)
	elif i==2:
		g.current.guard = true
		g.note("방어 태세")
		g.next_turn()
	elif i==4:
		if not g.current.hero:
			g.note("영웅 전용")
		elif was_book=="deeds":
			perform()
		else:
			g.clear_selection() if not g.target else null
			book = "deeds"
			deed = "own" if g.feat_ready(g.current) else "" # nothing is spent on a first tap
	elif not g.current.spells:
		return
	elif was_book!="magic":
		g.clear_selection()
		book = "magic"
