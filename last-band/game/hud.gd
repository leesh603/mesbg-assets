extends Node2D
# Battle HUD: draws and handles everything that is not the battlefield.
# It only reads the battle state and calls its public actions; no rules live here.
# L/R/T/B are the real screen edges, so wide phones get the panels in the margins
# instead of on top of the board. The board itself keeps its 1280x720 coordinates.

# The online board is painted in HUD coordinates. Expose the same drawing
# surface as the campaign for the shared strike atlas.
const base = Transform2D.IDENTITY
var CONTACT:
	get:return g.CONTACT

func pixel_streak(a,b,color,width=2):
	g.pixel_streak(a,b,color,width,self)

const FONT = preload("res://Galmuri11-Bold.ttf")
const RULES = preload("res://rules.gd")
const ACTIONS = preload("res://actions.png") # drawn by last-band/icons.py
const UI = preload("res://ui.png") # frames, marks and icons are baked by last-band/ui.py
const MINI = preload("res://mini.png")
const MARK = ["pause","skull","eye","scroll","fast","auto","keep","gate","sword","fist","shield","blades","flame","will","fate","round","rain","crown","plus","next","left","right","cog","book","grid","foot"]
const GALLERY = preload("res://gallery.gd")
const DEEDS = preload("res://deeds.png")
const DEED = ["own","move","charge","combat","shoot","march","strike","defence","strength","challenge","resolve","accuracy","channel"]
const LORE = preload("res://lore.png")
const SPELL = ["bind","command","blast","dart","chill","flame","flood","wrath","light","fury","heal","will","dread","sap","curse","wither","banish"]
const DEEP = 116.0 # height of the command console
const INKED = Color("2a1a0a")
const REALM = preload("res://realm.png") # ornament of the peoples, runes and parchment: last-band/realm.py
const RUNES = preload("res://runes.png")
const PAPER = preload("res://paper.png")
const MATTER = [preload("res://matter/0.png"),preload("res://matter/1.png"),preload("res://matter/2.png"),preload("res://matter/3.png"),preload("res://matter/4.png"),preload("res://matter/5.png"),preload("res://matter/6.png")] # oak, ashlar, tracery, hewn stone, boards, iron, scales: last-band/matter.py
const DENTS = preload("res://matter/7.png")
const FUTHARK = "FUÞARKGWHNIPSTBEMLDO·"
const PEOPLES = ["men","stone","elf","dwarf","shire","iron","sun"]
const FOLK = {"gondor":"stone","arnor":"stone","numenor":"stone","dol_amroth":"stone","dead":"stone","umbar":"sun","harad":"sun","easterling":"sun","rhun":"sun",
	"rivendell":"elf","elf":"elf","lothlorien":"elf","doriath":"elf","mirkwood":"elf","maiar":"elf","valinor":"elf","eagle":"elf",
	"dwarf":"dwarf","erebor":"dwarf","iron_hills":"dwarf","shire":"shire","bree":"shire","ent":"shire","fangorn":"shire",
	"mordor":"iron","isengard":"iron","angmar":"iron","moria":"iron","gundabad":"iron","angband":"iron","dol_guldur":"iron","dragon":"iron"}
const TRIM = {"men":Color("8a6637"),"stone":Color("71819a"),"elf":Color("5f9276"),"dwarf":Color("96713a"),"shire":Color("768a48"),"iron":Color("87493a"),"sun":Color("9c7331")}
const SPARK = {"men":Color("ffd27a"),"stone":Color("d8ecff"),"elf":Color("bff5c4"),"dwarf":Color("ffcf6a"),"shire":Color("d6f08e"),"iron":Color("ff7a3c"),"sun":Color("ffc85a")}
# What the bright colours of the dark panels become in ink on parchment.
const INKS = {"f0c776":Color("7c2f12"),"f3ecdc":Color("2c1a0c"),"bdb29c":Color("6a4e31"),"85d6cb":Color("1d5a4d"),"f27b64":Color("a0261a"),"a9e07f":Color("39611a"),"c39bf0":Color("5b3192"),"7fd3e0":Color("1f5673")}
const GOLD = Color("f0c776")
const PALE = Color("f3ecdc")
const DIM = Color("bdb29c")
const BLUE = Color("7fd3e0")
const RED = Color("f27b64")
const GREEN = Color("a9e07f")
const WILL = Color("c39bf0")
const EDGE = Color("665a47")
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
var opened = -9.0 # when the console last changed its page
var page_key = ""
var card_at = -9.0
var card_of
var folk = "men" # whose ornament the interface wears, and whose it wore before
var folk_was = "men"
var folk_at = -9.0
var ink = false # writing on parchment
var feel = {} # springs of the buttons, by place
var bursts = []
var tick = 0
var beat = 0.0
var last_beat = 0.0
var born = 0
var bent = false
var round_at = -9.0
var gold_shown = -1.0
var gold_seen = -1
var slots = {} # smoothed places in the turn order
var last_screen = "title"
var wiped = -9.0
const HEADS = preload("res://heads.png") # heads of all sprites, 26 in a row, 60 px each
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
func mission(): return Rect2(L+10,T+8,262 if g.run.siege.on else 218,60)
func top_button(i): return Rect2(R-10-(3-i)*80+4,T+8,76,57)
func card(): return Rect2(L+6,B-110,350,106)
func auto_chip(): return Rect2(card().end.x-88,card().position.y+2,84,33)
func leader_button(): return Rect2(L+10,B-172,344,52)
# The blow comes first, then the weapon art; only casters have the magic button.
func keys(): return [1,0,2,3,4,5] if g.current.spells else [1,0,2,4,5]
func action(i):
	var list = keys()
	var w = (489.0-3*(list.size()-1))/list.size()
	return Rect2(roundf(367+list.find(i)*(w+3)),B-84,roundf(w),78) if i in list else Rect2(-999,0,0,0)
func dock(): return Rect2(360,B-113,500,113)
func forecast(): return Rect2(868,B-108,R-180-868,102)
func end_button(): return Rect2(R-104,B-105,94,98)
func wait_button(): return Rect2(R-170,B-105,62,98)
# Lists and aimed actions borrow the whole foot of the screen, so nothing opens over the battlefield.
func stage(): return Rect2(360,B-113,R-176-360,113)
func back_button(): return Rect2(366,B-105,50,98)
func confirm_box(): return Rect2(stage().end.x-184,B-105,176,98)
func mode():
	if tray or book and not deed:
		return "list"
	return "aim" if book or g.spell or g.using or g.arting else ""
func entries(): return g.supplies.held() if tray else pages()
func cell(i):
	# One row of cards; the hero's own act is wider because its name is longer.
	var n = entries().size()
	var own = 1.8 if book=="deeds" else 1.0
	var gap = 5.0
	var unit = minf((stage().end.x-6-422-(n-1)*gap)/(n-1+own),84 if book=="deeds" else 150)
	return Rect2(roundf(422+(0 if i==0 else unit*(own+i-1)+gap*i)),B-105,floorf(unit*(own if i==0 else 1.0)),98)
func pages(): return (["own"]+(["epic"] if g.feats.known(g.current) else [])+(["cry"] if g.cries.known(g.current) else [])+g.current.menu if g.current.hero else []) if book=="deeds" else (g.current.spells if book=="magic" else (g.current.powers if book=="powers" else []))
func dice_button(i): return Rect2(confirm_box().position.x-218+i*156,B-103,52,50)
func might_button(i):
	var w = R-176-868
	return Rect2(868+i*(w*.62+6),B-105,w*.62 if i==0 else w*.38-10,98)

# Anything under the interface belongs to the interface, never to the map below.
func covers(p):
	return horse_shown() and horse_box().has_point(p) or ward_key.has_point(p) or p.y<T+74 or p.y>B-DEEP or g.can_deploy() and leader_button().has_point(p)

# A held button sinks.
func sunk(r):
	return touch!=null and r.grow(3).has_point(touch)

func knob(r,edge=EDGE,fill=FILL,on=true):
	if ledger!=null:
		ledger.append({box=r,button=true})
	var press = sunk(r) and on
	touchy(r,on,false)
	if edge==EDGE or edge==menu.LINE:
		edge = TRIM[folk]
	if press:
		r.position.y += 3
	elif on:
		draw_rect(Rect2(r.position+Vector2(4,r.size.y),Vector2(r.size.x-8,3)),Color(0,0,0,.6))
	var near = on and not g.field.touch and r.has_point(hover)
	if press or near:
		fill = fill.lightened(.14 if press else .09)
	# A plain button shows its wood or stone; a lit one glows through it, a dead one lies in shadow.
	var plain = fill.get_luminance()<.10 and fill.r<fill.b*1.25+.02
	stuff(r,(1.12 if near or press else .98) if on else .5)
	skin(0,r,Color(fill,(.16 if plain else .52) if on else .62))
	skin(5 if press or not on else 4,r)
	skin(2,r,GOLD if press or near else (edge if on else edge.darkened(.35)))
	return r

# Coloured metal for the one thing to press next: 6 gold, 7 violet, 8 red.
func metal(r,kind=6,studs=true):
	if ledger!=null:
		ledger.append({box=r,button=true})
	var press = sunk(r)
	touchy(r,true,true)
	if press:
		r.position.y += 3
	else:
		# It breathes, and a glint runs over it now and then.
		var glow = .5+.5*sin(g.clock*3.2)
		for k in 3:
			skin(2,r.grow(2+k*3+glow*2),Color(WILL if kind==7 else SPARK[folk],(.34-.10*k)*(.35+.65*glow)))
		draw_rect(Rect2(r.position+Vector2(4,r.size.y),Vector2(r.size.x-8,4)),Color(0,0,0,.6))
	skin(kind,r,Color.WHITE if not press else Color(.86,.84,.8),10)
	draw_texture_rect(DENTS,Rect2(r.position+Vector2(5,5),r.size-Vector2(10,13)),true,Color(1,1,1,.62))
	if r.size.y>=60:
		# An engraved line, and the badge of the people riveted at both ends.
		var e = Rect2(r.position+Vector2(9,8),r.size-Vector2(18,20))
		for k in [[Vector2(0,2),Color(1,.95,.75,.35)],[Vector2.ZERO,Color(.25,.12,.02,.55)]]:
			for bar_ in [Rect2(e.position,Vector2(e.size.x,2)),Rect2(e.position+Vector2(0,e.size.y-2),Vector2(e.size.x,2)),Rect2(e.position,Vector2(2,e.size.y)),Rect2(e.position+Vector2(e.size.x-2,0),Vector2(2,e.size.y))]:
				draw_rect(Rect2(bar_.position+k[0],bar_.size),k[1])
		if studs and r.size.x>=230:
			for x in [r.position.x+28,r.end.x-28]:
				stud(Vector2(x,r.get_center().y-2),2)
	var at = fmod(g.clock*230,r.size.x+620)-60
	if at<r.size.x-32 and at>6 and not press:
		draw_colored_polygon(PackedVector2Array([r.position+Vector2(at+16,4),r.position+Vector2(at+28,4),r.position+Vector2(at+14,r.size.y-8),r.position+Vector2(at+2,r.size.y-8)]),Color(1,1,.88,.24))
	return r

# Every button hangs on a spring: it gives under the finger, jumps back when let go and shakes its head when it may not be used.
func touchy(r,on,strong):
	rest()
	var key = Vector2i(roundi(r.get_center().x/8),roundi(r.get_center().y/24))
	var e = feel.get(key)
	if e==null or e.seen<tick-2:
		e = {x=0.0,v=0.0,shake=-9.0,born=g.clock+born*.022 if g.run.screen and g.clock-wiped<.6 else -9.0}
		born += 1
		feel[key] = e
	e.r = r
	e.on = on
	e.strong = strong
	e.seen = tick
	var goal = 0.0
	if on:
		goal = -.075 if sunk(r) else (.022 if not g.field.touch and r.has_point(hover) else 0.0)
	for k in 3:
		e.v += ((goal-e.x)*560-e.v*19)*beat/3
		e.x += e.v*beat/3
	var shift = Vector2.ZERO
	var t = g.clock-e.shake
	if t>=0 and t<.32:
		shift.x = roundf(sin(t*58)*7*(1-t/.32))
	shift.y = roundf((1-smoothstep(0,.2,g.clock-e.born))*26)
	if absf(e.x)>.002 or shift!=Vector2.ZERO:
		var c = r.get_center()
		draw_set_transform(c*-e.x+shift,0,Vector2.ONE*(1+e.x))
		bent = true

func rest():
	if bent:
		bent = false
		draw_set_transform(Vector2.ZERO)

# A finished tap: the button under it answers at once, even if its page is already gone in the next frame.
func struck(p):
	var best = null
	for e in feel.values():
		if e.seen==tick and e.r.grow(5).has_point(p) and (best==null or e.r.get_area()<best.r.get_area()):
			best = e
	if best==null and g.run.screen:
		for b in menu.buttons:
			if b[0].has_point(p):
				best = {r=b[0],on=true,strong=false,x=0.0,v=0.0,shake=-9.0}
				break
	if best==null:
		return
	if not best.on:
		best.shake = g.clock
		g.sound(preload("res://deny.wav"),-9)
		return
	g.sound(preload("res://forge.wav") if best.strong else preload("res://tap.wav"),-11 if best.strong else -8)
	best.x = minf(best.x,-.06)
	best.v = 1.6
	bursts.append({r=best.r,at=g.clock,strong=best.strong,seed=int(g.clock*1000)%997})
	if g.run.state.get("shake",true):
		Input.vibrate_handheld(18 if best.strong else 9)

func draw_bursts():
	rest()
	bursts = bursts.filter(func(b):return g.clock-b.at<.62)
	for b in bursts:
		var t = g.clock-b.at
		var tint = SPARK[folk]
		var k = t/.34
		if k<1:
			var out = 3+(26 if b.strong else 15)*(1-pow(1-k,3))
			skin(2,b.r.grow(out),Color(tint,(1-k)*.85))
			draw_rect(b.r.grow(-3),Color(1,.96,.82,.30*maxf(0,1-k*2.6)))
		# sparks from the forge
		for i in 16 if b.strong else 7:
			var u = fmod(b.seed*.37+i*.618,1.0)
			var top = i%2==0
			var from = Vector2(b.r.position.x+b.r.size.x*u,b.r.position.y if top else b.r.end.y)
			var go = Vector2((u-.5)*190,(-150-40*(i%4)) if top else (40+22*(i%3)))
			var q = from+go*t+Vector2(0,430*t*t)
			var size = (6 if b.strong and i%3==0 else 4)*(1-t/.62)
			if size>1:
				draw_rect(Rect2(q.round(),Vector2.ONE*size),Color(tint.lerp(Color.WHITE,.5*(1-t/.62)),1-t/.62))
		if b.strong:
			for i in 3:
				rune((b.seed+i*7)%20,Vector2(b.r.get_center().x+(i-1)*52-14,b.r.position.y-18-t*74-(i%2)*14),4,Color(tint,sin(minf(1,t/.6)*PI)*.9))

# ---- runes and ornament
func rune(i,at,k,color):
	draw_texture_rect_region(RUNES,Rect2(at.round(),Vector2(7,10)*k),Rect2(i*7,0,7,10),color)

# A word in the old letters, lit one after another from the given moment and glimmering afterwards.
func runes(word,at,k,color,since=-9.0,center=false):
	var step = 7*k
	if center:
		at.x -= word.length()*step/2.0
	for i in word.length():
		var letter = FUTHARK.find(word[i])
		if letter<0:
			continue
		var t = g.clock-since-i*.05
		var lit = clampf(t/.22,0,1)
		var flash = maxf(0,1-absf(t-.22)/.22)
		var wave = .74+.26*sin(g.clock*1.7-i*.55)
		var c = color.lerp(Color.WHITE,.75*flash)
		c.a = color.a*lit*(wave+flash*.4)
		rune(letter,at+Vector2(i*step,0),k,c)

func strip(who,y,alpha=1.0,from=INF,to=INF):
	from = L if from==INF else from
	to = R if to==INF else to
	var row = PEOPLES.find(who)*16
	var x = from
	while x<to:
		var w = minf(64,to-x)
		draw_texture_rect_region(REALM,Rect2(x,y,w,12),Rect2(0,row,w/2,6),Color(1,1,1,alpha))
		x += 64

# The band changes its ornament with whoever acts; light runs along it when it does.
func trimmed(y):
	var k = smoothstep(0,.3,g.clock-folk_at)
	if k<1:
		strip(folk_was,y,1-k)
	strip(folk,y,k)
	var x = L+(g.clock-folk_at)*2600
	if x<R+300:
		for i in 8:
			draw_rect(Rect2(x-i*26,y,26,12),Color(1,.97,.85,.42*(1-i/8.0)))

func trim(r,who=""):
	rest()
	var row = PEOPLES.find(who if who else folk)*16
	var part = Rect2(32,row,16,16)
	for c in [[0,0],[1,0],[0,1],[1,1]]:
		draw_texture_rect_region(REALM,Rect2(r.position+Vector2(-4+c[0]*(r.size.x-24),-4+c[1]*(r.size.y-24)),Vector2(32*(1-2*c[0]),32*(1-2*c[1]))),part)

func stud(at,k=2,who=""):
	draw_texture_rect_region(REALM,Rect2((at-Vector2.ONE*5*k).round(),Vector2.ONE*10*k),Rect2(48,PEOPLES.find(who if who else folk)*16+3,10,10))

# The hall behind every menu: the walls of the captain's people by torchlight.
func hall():
	rest()
	var view = Rect2(L,T,R-L,B-T)
	stuff(view.grow(2),.62)
	draw_rect(view,Color(.02,.025,.035,.50))
	var wide = L<=-90
	var fires = [Vector2(L+58,236),Vector2(R-58,236)] if wide else [Vector2(L+4,250),Vector2(R-4,250)]
	for f in fires.size():
		var beat_ = 1.0+.05*sin(g.clock*9+f*2)+.035*sin(g.clock*23+f)
		for k in 9:
			draw_circle(fires[f]+Vector2(0,-20),(60+k*44)*beat_,Color(1,.52,.18,.034))
	for k in 6:
		draw_rect(Rect2(L,B-26-k*26,R-L,26+k*26),Color(0,0,0,.07))
	if not wide:
		return
	for side in 2:
		var x = L if side==0 else R-116
		var post = Rect2(x,86,116,B-86)
		stuff(post.grow(2),.86)
		draw_rect(post,Color(.02,.02,.03,.22))
		for k in 5:
			draw_rect(Rect2(x+(116-6 if side==0 else 0)-(k*5 if side==0 else 0)+(k*5 if side else 0),86,6,B-86),Color(0,0,0,.30-.05*k))
		draw_rect(Rect2(x+(114 if side==0 else 0),86,2,B-86),TRIM[folk])
		for y in [116,B-38]:
			strip(folk,y,1.0,x+4,x+112)
			draw_rect(Rect2(x,y-6,116,2),TRIM[folk])
			draw_rect(Rect2(x,y+16,116,2),TRIM[folk])
		stud(Vector2(x+58,B-110),7)
		# the torch
		var at = fires[side]
		draw_rect(Rect2(at.x-5,at.y,10,64),Color("1a0f08"))
		draw_rect(Rect2(at.x-3,at.y,6,62),Color("6b4423"))
		draw_rect(Rect2(at.x-13,at.y+14,26,8),Color("0b0906"))
		draw_rect(Rect2(at.x-11,at.y+16,22,4),TRIM[folk])
		var lick = int(g.clock*9+side*3)%4
		var tall = [72,78,70,76][lick]
		draw_texture_rect_region(ACTIONS,Rect2(at.x-36+[0,1,-1,0][lick],at.y-tall+14,72,tall),Rect2(96,0,24,24))

func people(u): return FOLK.get(u.faction,"men")

# A worn sheet; whatever is written until `ink` is cleared is written with a quill.
func sheet_of(r):
	if ledger!=null:
		ledger.append({box=r})
	rest()
	draw_texture_rect(PAPER,Rect2(r.position+Vector2(5,7),r.size),false,Color(0,0,0,.5))
	draw_texture_rect(PAPER,r,false)
	ink = true

func quill(c):
	if not ink:
		return c
	var t = INKS.get(c.to_html(false))
	if t==null:
		t = Color("2c1a0c") if c.get_luminance()>.5 else (Color("6a4e31") if c.get_luminance()>.25 else c)
	return Color(t,c.a)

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
		if width+w+44>top_button(-1).position.x-mission().end.x-24:
			break
		out.append({unit=u,w=w,round=next})
		width += w+4
	var x = clampf(640-width/2,mission().end.x+12,maxf(mission().end.x+12,top_button(-1).position.x-46-width))
	for e in out:
		e.rect = Rect2(x,T+8,e.w,e.w)
		x += e.w+4
	return out

func playable():
	return g.phase=="ready" and not g.current.evil and not g.hands_off()

# ---- drawing kit: everything sits on a 2px grid like the sprites
var ledger = null # check-letters.gd reads here what a page writes, where and how large
func note_down(f,text,x,y,size,width,align):
	var w = f.get_string_size(str(text),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var left = x+((width-w)/2 if align==HORIZONTAL_ALIGNMENT_CENTER else width-w if align==HORIZONTAL_ALIGNMENT_RIGHT else 0.0) if width else x
	ledger.append({text=str(text),size=size,width=width,rect=Rect2(left,y-size*.78,w,size*.86)})

func write(text,x,y,size=20,color=PALE,width=0,align=HORIZONTAL_ALIGNMENT_CENTER):
	if ledger!=null:
		note_down(FONT,text,x,y,size,width,align)
	draw_string(FONT,Vector2(x,y),str(text),align if width else HORIZONTAL_ALIGNMENT_LEFT,width if width else -1,size,quill(color))

func outlined(text,x,y,size,color,width=0,align=HORIZONTAL_ALIGNMENT_CENTER):
	draw_string_outline(FONT,Vector2(x,y),str(text),align if width else HORIZONTAL_ALIGNMENT_LEFT,width if width else -1,size,8,Color(Color("0b0906"),.9*color.a))
	var was = ink
	ink = false
	write(text,x,y,size,color,width,align)
	ink = was

func shortened(text,width):
	var line = str(text)
	if span(line,18)<=width:return line
	while line and span(line+"…",18)>width:line = line.left(-1)
	return line.rstrip(" ·")+"…"

# A name and what it brings, "name  effect". Too long for its place, the name gives way and the effect stays.
func snug(text,width):
	var line = str(text)
	var at = line.rfind("  ")
	if span(line,18)<=width or at<0:return shortened(line,width)
	var room = width-span(line.substr(at),18)
	return shortened(line,width) if room<54 else shortened(line.left(at),room)+line.substr(at)

func fit(text,width,size):
	while size>18 and FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		size -= 1
	return size

# The list with narrow dots when the wide ones do not fit.
func close(text,width,size):
	return str(text) if span(text,size)<=width else str(text).replace("  ·  "," · ")

# Short names: the great cries in the letters of the Ringbearer, all else in Hangul cut in the same manner.
const SPEECH = preload("res://speech.gd")
static var RING = ring()
static func ring():
	var f = FontVariation.new()
	f.base_font = preload("res://ringbearer.ttf")
	f.variation_embolden = .45
	return f

static var CUT = cut()
static func cut():
	var f = FontVariation.new()
	f.base_font = preload("res://letters.ttf")
	f.variation_embolden = .3
	f.fallbacks = [preload("res://ringbearer.ttf"),FONT]
	return f

func royal_size(f,t,size,width=0):
	var n = roundi(size*(1.32 if f==RING else 1.18))
	while width and n>15 and f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>width-(6 if f==RING else (8 if width<100 else 18)):
		n -= 1
	return n

func royal(text,x,y,size=20,color=PALE,width=0,align=HORIZONTAL_ALIGNMENT_CENTER):
	var t = str(text) if SPEECH.latin(str(text)) else SPEECH.tongue(text)
	var f = RING
	if t=="":
		t = str(text)
		f = CUT
	var n = royal_size(f,t,size,width)
	var c = quill(color)
	var how = align if width else HORIZONTAL_ALIGNMENT_LEFT
	var wide = width if width else -1
	# The letters stand a little higher than the plain ones; bright ones need a dark bed to be read on a phone.
	if ledger!=null:
		note_down(f,t,x,y,n,width,align)
	var at = Vector2(x,y-roundf(n*(.03 if f==RING else .01)))
	if c.get_luminance()>.35:
		draw_string_outline(f,at,t,how,wide,n,6,Color(.03,.02,.04,.85*c.a))
	draw_string(f,at,t,how,wide,n,c)

func royal_span(text,size):
	var t = str(text) if SPEECH.latin(str(text)) else SPEECH.tongue(text)
	if t=="":
		return CUT.get_string_size(str(text),HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(size*1.18)).x
	return RING.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(size*1.32)).x

# As many words of a list as the width holds.
func joined(words,width,size):
	var line = ""
	for word in words:
		var next = word if not line else line+"  ·  "+word
		if line and span(next,size)>width:
			if ledger!=null:
				ledger.append({lost="  ·  ".join(words)})
			break
		line = next
	return line

func span(text,size): return FONT.get_string_size(str(text),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x

func skin(i,r,tint=Color.WHITE,m=8):
	RenderingServer.canvas_item_add_nine_patch(get_canvas_item(),r,Rect2(i*48,0,48,48),UI.get_rid(),Vector2(m,m),Vector2(m,m),RenderingServer.NINE_PATCH_STRETCH,RenderingServer.NINE_PATCH_STRETCH,true,tint)

func plate(r,edge=EDGE,fill=FILL):
	if ledger!=null:
		ledger.append({box=r})
	rest()
	if edge==EDGE or edge==menu.LINE:
		edge = TRIM[folk]
	var big = r.size.x>=200 and r.size.y>=90
	stuff(r,.8)
	skin(0,r,Color(fill,.66))
	skin(3,r)
	skin(1 if big else 2,r,edge,14 if big else 8)

func gold_plate(r): skin(6,r,Color.WHITE,10)

# The matter a thing is made of: planks, blocks, plates.
func stuff(r,tone=1.0,who="",alpha=1.0):
	draw_texture_rect(MATTER[PEOPLES.find(who if who else folk)],r.grow(-2),true,Color(tone,tone,tone,alpha))

# A recess that holds an icon or a figure.
func slot(r,edge=EDGE,fill=Color("0c0f16")):
	if ledger!=null:
		ledger.append({box=r})
	rest()
	if edge==EDGE or edge==menu.LINE:
		edge = TRIM[folk]
	skin(0,r,fill)
	skin(5,r)
	skin(2,r,edge)

func glyph(name,at,tint=Color.WHITE,k=2):
	draw_texture_rect_region(MINI,Rect2(at.round(),Vector2(14,14)*k),Rect2(MARK.find(name)*14,0,14,14),tint)

func badge(c,n,color,on=true):
	gem(c,14,color if on else Color("5b5448"))
	write(n,c.x-15,c.y+7,20,INKED,31)

# The dark band that carries the panels along an edge of the screen.
func band(r,line):
	rest()
	draw_rect(r,Color("08090d"))
	var turned = smoothstep(0,.3,g.clock-folk_at)
	if turned<1:
		stuff(r.grow(2),.62,folk_was)
	stuff(r.grow(2),.62,folk,turned)
	draw_rect(r,Color(.03,.035,.05,.44))
	for k in 5:
		# darker towards the edge that touches the field and at the very rim
		draw_rect(Rect2(r.position.x,r.position.y if line=="under" else r.end.y-10-k*10,r.size.x,10+k*10),Color(0,0,0,.075))
	for k in 3:
		draw_rect(Rect2(r.position.x,r.end.y+k*4 if line=="under" else r.position.y-4-k*4,r.size.x,4),Color(0,0,0,.34-k*.11))
	var y = r.end.y-4 if line=="under" else r.position.y
	draw_rect(Rect2(r.position.x,y,r.size.x,4),Color("060504"))
	draw_rect(Rect2(r.position.x,y+(0 if line=="under" else 2),r.size.x,2),TRIM[folk])
	if line=="over":
		trimmed(r.position.y)
	elif r.size.y>=86:
		trimmed(r.end.y-17)

func groove(x,y,tall):
	rest()
	draw_rect(Rect2(x,y,2,tall),Color(0,0,0,.55))
	draw_rect(Rect2(x+2,y,2,tall),Color(1,.95,.8,.07))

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

func bar(r,hp,most,color,loss=0):
	draw_rect(r.grow(2),Color("060504"))
	var w = (r.size.x-(most-1)*2)/most
	for j in int(most):
		var c = Rect2(r.position.x+j*(w+2),r.position.y,w,r.size.y)
		var tint = color if j<hp else Color("2b2622")
		if j<hp and j>=hp-loss and fmod(g.clock,.6)<.3:
			tint = Color("fff3d0")
		draw_rect(c,tint)
		if j<hp and r.size.y>=8:
			draw_rect(Rect2(c.position,Vector2(w,floorf(r.size.y*.3))),tint.lightened(.3))
			draw_rect(Rect2(c.position+Vector2(0,r.size.y-floorf(r.size.y*.28)),Vector2(w,floorf(r.size.y*.28))),tint.darkened(.28))

func face(u,r,edge):
	draw_rect(r.grow(-2),Color("4b211d") if u.evil else Color("1c3646"))
	draw_rect(Rect2(r.position+Vector2(2,r.size.y*.55),Vector2(r.size.x-4,r.size.y*.45-2)),Color(0,0,0,.28))
	# heads.png is cut from the sheets by faces.py, so a portrait is there before its sheet is.
	var tone = g.COSTUME_TONES.get(g.SHOWCASE[u.art],Color.WHITE)
	if g.SHOWCASE[u.art]==g.GIANT.TYRANT:
		var bust = Rect2(238,62,80,80)
		var sheet = g.GIANT.flight_texture(g.GIANT.TYRANT,self,(r.size.x-8)*3.0/bust.size.x)
		draw_texture_rect_region(sheet,r.grow(-4),bust,tone)
	else:
		draw_texture_rect_region(HEADS,r.grow(-4),Rect2(Vector2(u.art%26,int(u.art/26))*60,Vector2(60,60)),tone)
	skin(2,r,edge)

# A die of his own people in a frame of his side; the lesser one falls into the shade.
func die(r,value,win,color,people="original",spin=-1):
	draw_rect(r.grow(4),Color("060504"))
	draw_rect(r.grow(2),color if win else color.darkened(.5),false,2)
	g.dice.face(self,r,people,value,spin,Color.WHITE if win else Color(.5,.47,.47))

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
	var extra = int(g.can_deploy_side() and a.serial==0 and not g.support_used[0])
	g.size_up(a,b,g.route.back() if g.route else a.cell)
	var charge = not shoot and (a.charge or g.gallop(a,g.route)) and b.mm<=32
	var win = RULES.chance(a,b,0,extra,g.roster[g.team[0]].f,shoot,charge)
	var need = RULES.threshold_for(a,b,shoot,charge)
	var hurt = 0.0
	if not shoot and not b.guard and not b.down:
		hurt = (1-win)*wound_odds(1,RULES.blows(b,a,false),RULES.bite(b,a,false,false),a.t,RULES.ward(a))
	var hit = RULES.bite(a,b,shoot,charge)
	if shoot and a.rank>=3 and not a.moved and not g.route:
		hit = maxf(hit,1.0-pow(1.0-RULES.share(need),2))
	var blow = maxi(1,g.profile.top("blow",a,b,shoot))
	var swings = RULES.shots(a) if shoot else RULES.blows(a,b,charge)
	return {win=win,blow=win*swings*hit*blow+.25,kill=win*wound_odds(ceili(b.hp/float(blow)),RULES.shots(a) if shoot else RULES.blows(a,b,charge),hit,b.t,RULES.ward(b)),hurt=hurt,shoot=shoot,charge=charge}

func percent(v): return "%d%%"%roundi(100*v)

# ---- drawing
func _draw():
	if g.raiding():
		tick+=1
		ink=false
		g.raid.view.draw(self,g,g.raid)
		if g.outcome and g.clock>=g.run.ended:draw_outcome()
		return
	if g.arrival.id:
		ink=false
		g.arrival.draw(self)
		return
	paint()
	draw_wipe()

func _init():
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED # planks and blocks run on across a panel

func paint():
	tick += 1
	beat = clampf(g.clock-last_beat,0,.05)
	last_beat = g.clock
	born = 0
	ink = false
	bent = false
	if feel.size()>240:
		feel = feel.duplicate()
		for key in feel.keys():
			if feel[key].seen<tick-2:
				feel.erase(key)
	# The interface dresses like whoever acts, in the menus like the captain of the band.
	var who = null
	if g.showcase_index>=0 and g.run.screen!="sheet":
		who = g.roster[g.SHOWCASE[g.showcase_index]]
	elif g.run.screen in ["","sheet","pause","log","deploy"]:
		who = sheet if g.run.screen=="sheet" else g.current
	else:
		for u in g.run.state.army:
			if u.field:
				who = g.roster[u.id]
				break
	var next = people(who) if who else "men"
	if next!=folk:
		folk_was = folk
		folk = next
		folk_at = g.clock
	paint_page()
	ink = false
	draw_bursts()

func paint_page():
	if g.run.screen=="sheet":
		draw_sheet()
		return
	if g.run.screen:
		menu.draw(self)
		if g.can_zoom():
			draw_zoom()
		return
	if g.showcase_index>=0:
		GALLERY.draw(self)
		return
	if g.side>=0:
		draw_support()
		return
	if g.can_zoom():
		draw_zoom()
	if g.outcome:
		if g.run.ended>g.clock:
			return
		draw_outcome()
		return
	band(Rect2(L,T,R-L,74),"under")
	band(Rect2(L,B-DEEP,R-L,DEEP),"over")
	groove(356,B-100,92)
	groove(R-178,B-100,92)
	stud(Vector2(358,B-DEEP+7))
	stud(Vector2(R-176,B-DEEP+7))
	var key = mode()+deed+g.spell+g.using+str(tray)+book+(str(g.target.serial) if g.target else "")
	if key!=page_key:
		page_key = key
		opened = g.clock
	draw_order()
	draw_corner()
	draw_card()
	if playable():
		draw_actions()
		draw_forecast()
	else:
		draw_events()
	draw_lead()
	draw_round()
	draw_cutin()
	draw_voice()
	draw_sites()
	draw_curtain()

# In the very first battle a mark hangs over the next sensible step until a few have been made.
var lead_key = ""
var lead_cell
var lead_foe = false
func draw_lead():
	var s = g.run.state
	if not g.run.active or int(s.cleared)>0 or int(s.get("led",0))>=5 or not playable() or mode() or g.target or g.focus!=g.ZERO:
		return
	var key = "%d/%d/%d/%s"%[g.cycle,g.index,g.ap,g.current.cell]
	if key!=lead_key:
		lead_key = key
		lead_cell = null
		lead_foe = false
		var foes = g.units.filter(func(u):return u.hp>0 and u.evil and not g.hidden(u))
		var best = 999
		for u in foes:
			if g.cost_to(u)+3<=g.ap and g.cost_to(u)<best:
				best = g.cost_to(u)
				lead_cell = u.cell
				lead_foe = true
		if lead_cell==null and foes and g.ap>=3:
			var near = foes[0]
			for u in foes:
				if RULES.distance(u.cell,g.current.cell)<RULES.distance(near.cell,g.current.cell):
					near = u
			for c in g.paths:
				if c!=g.current.cell and RULES.distance(c,near.cell)<best:
					best = RULES.distance(c,near.cell)
					lead_cell = c
	if lead_cell==null:
		return
	var foe = g.occupant(lead_cell)
	var at = g.field.camera*(g.pos(lead_cell)-Vector2(0,g.height(foe)+14 if foe else 10))
	at.y += roundf(sin(g.clock*5)*5)
	for k in 9:
		draw_rect(Rect2(at.x-18+k*2,at.y-20+k*2,36-k*4,2),GOLD)
	draw_rect(Rect2(at.x-20,at.y-24,40,4),Color("0b0906"))
	royal("공격" if lead_foe else "이동",at.x-60,at.y-30,20,GOLD,120)

func draw_round():
	var age = g.clock-round_at
	if age>1.5 or g.outcome:
		return
	var open = smoothstep(0,.16,age)*(1-smoothstep(1.25,1.5,age))
	var y = T+128
	var tall = 13 if g.toss else 7
	for i in tall:
		draw_rect(Rect2(640-300*open,y-20+i*6,600*open,6),Color(.05,.03,.02,.86*(1-absf(i-(tall-1)/2.0)/(tall*.9))))
	strip(folk,y-26,open,640-300*open,640+300*open)
	strip(folk,y-20+tall*6-6,open,640-300*open,640+300*open)
	royal("%d라운드"%g.cycle,640-200,y+8,28,Color(GOLD,open),400)
	for side in [-1,1]:
		draw_rect(Rect2(640+side*(90+130*open)-(70 if side>0 else 0),y-3,70*open,3),Color(GOLD,open))
	if not g.toss or open<.6:
		return
	var rolling = age<.38
	var heads = [false,true].map(func(evil): # the leader of each side throws his own people's die
		var men = g.units.filter(func(u):return u.hp>0 and u.evil==evil)
		men.sort_custom(func(a,b):return a.points>b.points)
		return men[0] if men else null)
	for k in 2:
		var shown = int(g.clock*20+k*3)%6+1 if rolling else g.toss[k]
		die(Rect2(640-152+k*270,y+15,34,34),shown,rolling or g.lead==k,RED if k else BLUE,g.dice.of(heads[k]),g.clock*26+k*1.7 if rolling else -1)
	royal("주도권" if rolling else ["아군 주도권","적 주도권"][g.lead],540,y+41,21,PALE if rolling else (RED if g.lead else BLUE),200)
	if g.van and not rolling:
		outlined("영웅의 이동   "+g.van.name,440,y+74,20,RED if g.van.evil else GOLD,400)
	if g.run.active and g.run.scenes.playing():
		var e = g.run.scenes.seen
		outlined(e.name,440,y+(130 if g.van else 106),30,g.omens.tone(0 if e.ours else 1),400)
	elif g.omens.seen:
		var e = g.omens.LIST[g.omens.seen.id]
		outlined(e[0],440,y+(130 if g.van else 106),30,g.omens.tone(e[2]),400)

# Changing screens passes a gate.
func draw_wipe():
	if g.run.screen!=last_screen:
		var small = g.run.screen in ["sheet","pause","log"] or last_screen in ["sheet","pause","log"]
		if g.run.screen in ["sheet","log","rules"] or last_screen in ["sheet","log"]:
			g.sound(preload("res://page.wav"),-10)
		elif not small:
			g.sound(preload("res://gate.wav"),-13)
		last_screen = g.run.screen
		if not small:
			wiped = g.clock
	var age = g.clock-wiped
	if age>.42:
		return
	# Two halves of a gate draw apart.
	var half = (B-T)/2
	var open = half*pow(clampf((age-.05)/.35,0,1),2.2)
	for side in 2:
		var r = Rect2(L,T-open if side==0 else T+half+open,R-L,half)
		draw_rect(r,Color("0b0d14"))
		var edge = r.end.y-16 if side==0 else r.position.y+4
		strip(folk,edge)
		draw_rect(Rect2(L,r.end.y-4 if side==0 else r.position.y,R-L,4),TRIM[folk])
	if age<.2:
		stud(Vector2(640,(T+B)/2),6)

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
	var mark = people(boss) if boss else folk
	strip(mark,c-tall/2+5)
	strip(mark,c+tall/2-17)
	if open<.8:
		return
	if not boss:
		write(g.run.TASKS[g.run.job.mission],L,c+2,38,GOLD,R-L)
		var side = g.run.company.GOALS.get(g.run.job.get("goal",""))
		write(g.run.GOALS[g.run.job.mission]+("     추가 목표  %s  +%d"%[side[0],side[1]] if side else "")+("     전법  %s"%g.run.plays.names(g.run.job.plays) if g.run.active and g.run.job.get("plays",[]) else "")+("     새로 열림  "+g.run.lessons.news() if g.run.lessons.news() else ""),L,c+38,20,PALE,R-L)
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
	write("%s      약점   %s"%["  ·  ".join(g.run.lords.moves()),g.run.lords.book().weak] if g.run.lords.book().weak else "  ·  ".join(g.run.lords.moves()),470,c+80,20,GOLD)
	var gained = joined(g.run.front.lines(),760,20)
	if gained:
		write("결전 효과   "+gained,470,c+110,20,GREEN)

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
	strip(folk,335-88*open)
	strip(folk,313+88*open)
	if open<.8:
		return
	royal(e.name,L,314,44,GOLD,R-L)
	write(e.name+"   ·   "+e.when,L,346,20,PALE,R-L)
	write("승리   "+g.run.sagas.goal(e),L,378,22,GREEN,(R-L)/2-24,HORIZONTAL_ALIGNMENT_RIGHT)
	write("패배   "+g.run.sagas.price(e),(L+R)/2+24,378,22,RED)

# Small banner over the unit card: portrait, name, act.
func draw_cutin():
	if not g.cutin:
		return
	var age = g.clock-g.cutin.at
	if g.cutin.has("stage"):
		if age>=2.1:g.cutin={}
		else:g.arrival.rage(self,g.cutin,age)
		return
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
	write(u.name,r.position.x+104,r.position.y+35,fit(u.name,226,20),PALE)
	royal(g.cutin.text,r.position.x+104,r.position.y+74,29,RED if u.evil else GOLD,228,HORIZONTAL_ALIGNMENT_LEFT)

# What an old thing on the field is good for: while the band is placed, and when its tile is chosen.
# What the lord is about to do, and the answer to it, beside his face.
var ward_key = Rect2()

func can_seek():
	return not g.run.screen and not g.outcome and g.run.active and g.run.boss and g.run.boss.hp>0 and g.run.lords.kind() and g.phase=="ready" and not g.current.evil and not g.hands_off() and not g.marching and not g.using and not g.spell and not g.arting and not g.cutin

func draw_lord(m):
	ward_key = Rect2()
	var r = g.run
	if not r.active or not r.boss or r.boss.hp<=0 or r.siege.on or r.screen!="" or g.outcome:
		return
	var k = r.lords.kind()
	if not k or g.cutin or g.clock-r.curtain<2.6:
		return
	if r.scenes.due() or g.omens.due() or r.realms.due() or r.hosts.due():
		return
	var y = m.end.y+(42 if g.land.sky!="clear" else 16)
	var hint = r.lords.hint()
	var response = r.lords.response()
	var safe = response in ["대응 완료","차단 성공"]
	var offer = can_seek() and k!="조롱"
	if offer and g.route:
		var left = r.lords.risk(g.current,g.route.back())
		var n = r.lords.risk()
		safe = left==0
		response = ("증원 %d → %d칸" if k=="소집" else "위험 %d → %d명")%[n,left]
		if left>n:response += " !"
	var w = 34+maxf(span(k,24)+20+span(response,20),span(hint,20))
	draw_rect(Rect2(L+4,y,w,62),Color(.09,.03,.03,.82))
	draw_rect(Rect2(L+4,y,4,62),RED)
	outlined(k,L+20,y+27,24,Color(RED,.8+.2*sin(g.clock*5)))
	outlined(response,L+40+span(k,24),y+26,20,g.GREEN if safe else GOLD)
	outlined(hint,L+20,y+51,20,PALE)
	if offer and r.lords.risk()>0 and not safe:
		ward_key = Rect2(L+w+9,y,116,62)
		knob(ward_key,Color("6bbcac"),Color("10312f"))
		outlined("대응 경로",ward_key.position.x,y+39,21,Color("adfff1"),116)

func draw_sites():
	var aid = g.run.RESCUE.mark(g.run)
	if aid and g.focus==aid.at and g.run.screen=="" and g.route and g.route.back()==aid.at:
		var who = g.run.RESCUE.patient(g.run,aid)
		if who:
			var title = "전우 구조  ·  "+who.name.split("(")[0]
			var help = "이 칸에 도착하면 후송  ·  전투당 1명"
			var box = Rect2(L+10,B-190,76+maxf(span(title,21),span(help,19)),64)
			draw_rect(box,Color(.02,.08,.07,.94))
			draw_rect(Rect2(box.position,Vector2(3,box.size.y)),g.run.RESCUE.GREEN)
			g.run.RESCUE.leaf(self,box.position+Vector2(32,29),4,1+aid.until-g.cycle)
			outlined(title,box.position.x+64,box.position.y+27,21,g.run.RESCUE.GREEN)
			outlined(help,box.position.x+64,box.position.y+53,19,PALE)
			return
	var S = g.run.sites
	for e in S.list():
		if e.gone or g.run.screen!="" or g.focus!=S.cell(e):
			continue
		var k = S.KINDS[e.k] # in the empty corner over the dock, where the cut-in comes at other times: never over a fighter
		var r = Rect2(L+10,B-190,76+maxf(span(k[0],21),span(k[1],19)),64)
		draw_rect(r,Color(.03,.03,.05,.82))
		draw_rect(Rect2(r.position,Vector2(3,r.size.y)),GOLD)
		S.icon(self,e.k,Rect2(r.position+Vector2(9,8),Vector2(48,48)))
		outlined(k[0],r.position.x+64,r.position.y+27,21,GOLD)
		outlined(k[1],r.position.x+64,r.position.y+53,19,PALE)

# A line somebody calls out, where the cut-in stands when it has gone.
func draw_voice():
	var v = g.run.feuds.voice
	if not v or g.cutin or g.route:
		return
	var age = g.clock-v.at
	if age<0:
		return
	if age>g.run.feuds.LONG:
		g.run.feuds.voice = {}
		return
	var line = v.text.trim_suffix(".")
	var w = clampf(span(line,21)+100,240,430)
	var show = smoothstep(0,.12,age)*(1-smoothstep(g.run.feuds.LONG-.3,g.run.feuds.LONG,age))
	var r = Rect2(L+10-(1-show)*30,B-196,w,72)
	modulate_plate(r,v.unit,show)
	write(v.unit.name.split("(")[0],r.position.x+82,r.position.y+27,19,Color(RED if v.unit.evil else GOLD,show))
	write(line,r.position.x+82,r.position.y+54,fit(line,w-92,21),Color(PALE,show))

func modulate_plate(r,u,show):
	if show<.35:
		return
	plate(r,RED if u.evil else GOLD,Color("1d1311ee") if u.evil else Color("191610ee"))
	face(u,Rect2(r.position+Vector2(8,6),Vector2(60,60)),RED if u.evil else GOLD)

func draw_zoom():
	for i in 3:
		if not g.field.shown(i):
			continue
		var r = knob(g.field.control(i,R),EDGE,Color("100e09c7"))
		if i==1:
			write("%d%%"%roundi(g.field.magnification*100),r.position.x,r.position.y+36,20,GOLD,r.size.x)
		else:
			var c = r.get_center()
			draw_rect(Rect2(c-Vector2(11,2),Vector2(22,4)),PALE)
			if i==0:
				draw_rect(Rect2(c-Vector2(2,11),Vector2(4,22)),PALE)

func draw_order():
	var fresh = {}
	for e in order():
		var u = e.unit
		var r = e.rect
		# Portraits slide along as turns pass instead of jumping.
		var from = slots.get(u.serial,r.position.x+40)
		var x = lerpf(from,r.position.x,1.0-pow(.78,beat*60)) if absf(from-r.position.x)>1 else r.position.x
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
		if u.get("auto",false) and not g.auto:
			draw_rect(Rect2(r.end.x-19,r.end.y-19,17,17),Color(.05,.05,.08,.85))
			glyph("auto",Vector2(r.end.x-17,r.end.y-18),Color.WHITE,1)
		if u.shaken:
			outlined("!",r.end.x-18,r.position.y+20,20,RED,14)
		bar(Rect2(r.position.x+4,r.end.y+4,r.size.x-8,5),u.hp,u.w,RED if u.evil else BLUE)
		if active:
			for j in 4:
				draw_rect(Rect2(r.get_center().x-8+j*2,r.end.y+12+j*2,16-j*4,2),GOLD)
	slots = fresh
	var row = order()
	if row and row.back().unit==last_alive() and absf(fresh[row.back().unit.serial]-row.back().rect.position.x)<3:
		# The next round begins here; its order hangs on the priority roll.
		var x = minf(fresh[row.back().unit.serial]+row.back().w+8,top_button(-1).position.x-40)
		draw_rect(Rect2(x,T+12,2,42),GOLD)
		write("%dR"%(g.cycle+1),x+6,T+40,20,GOLD)

func last_alive():
	for i in range(g.units.size()-1,-1,-1):
		if g.units[i].hp>0:
			return g.units[i]
	return null

# Show the same end-of-round test that awards control, including unit mass.
func draw_objective(m):
	var r = g.run
	if not r.active or r.siege.on or r.screen or g.outcome or g.cutin or g.clock-r.curtain<2.6:return
	if r.boss and r.boss.hp>0 or r.scenes.due() or g.omens.due() or r.realms.due() or r.hosts.due():return
	var task = r.job.mission
	if task not in ["hold","rescue","escort","survive"]:return
	var n = r.progress
	var total = 3
	var title = ""
	var result = ""
	var tone = BLUE
	if task=="survive":
		n = g.cycle-1
		total = r.LAST
		title = "생존 아군  %d명"%r.alive(false).size()
		result = "마지막 라운드" if g.cycle>=total else "이번 턴 포함 %d라운드"%(total-n)
	else:
		var f = r.control(true)
		title = ("이동 후" if f.preview else "점유력")+"   %d 대 %d"%[f.ours,f.theirs]
		if f.change<=0:tone = RED if f.theirs else GOLD
		match task:
			"escort":
				n = r.cart.x
				total = 16
				result = "수레 %d칸 전진"%f.change if f.change else ("주변 적 제거" if f.theirs else "수레 호위 필요")
			"hold":
				result = "거점 확보  +1" if f.change>0 else ("거점 상실  -1" if f.change<0 else "점유력 우세 필요")
			"rescue":
				result = "구출 후 엄호  +1" if r.rescued else ("포로 구출  +1" if f.change else ("주변 적 제거" if f.theirs else "포로에게 접근"))
	var x = m.position.x
	var y = m.end.y+(40 if g.land.sky!="clear" else 10)
	var w = m.size.x
	draw_rect(Rect2(x,y,w,68),Color("0c101bd8"))
	draw_rect(Rect2(x,y,3,68),tone)
	glyph("round" if task=="survive" else "shield",Vector2(x+10,y+13),tone)
	write(title,x+43,y+23,19,PALE)
	write(result,x+43,y+49,fit(result,w-46,21),tone)
	var step = (w-14)/total
	for i in total:
		draw_rect(Rect2(x+9+i*step,y+57,step-3,5),tone if i<n else EDGE)

func draw_corner():
	var m = mission()
	var left = g.units.filter(func(u):return u.hp>0 and u.evil).size()
	var p = knob(Rect2(m.position,Vector2(56,56)))
	glyph("pause",p.position+Vector2(14,14))
	var title = ["고갯길의 매복","성문 앞의 전투"][g.arena]
	if g.run.faction>=0:
		title = g.run.sagas.goal(g.run.sagas.now()) if g.run.sagas.now() else g.run.TRIALS.entry(g.run,g.run.trial).name if g.run.trial>=0 else "섬멸전"
	if g.run.active:
		title = g.run.goal()
		left+=g.run.pending.size()
	var S = g.run.siege
	var tale = g.run.sagas.now()
	var facts = [["round","%d/%d"%[g.cycle,tale.win[1]] if tale and tale.win[0]=="hold" else str(g.cycle),PALE],["skull",str(left),RED]]
	if S.on:
		title = S.goal()
		facts = [["skull",str(left+S.queue.size()),RED],["keep",str(S.keep),PALE if S.keep>3 else RED],["gate",str(S.gate),PALE if S.gate>3 else RED]]
	var at = m.position.x+66
	write(title,at,m.position.y+24,fit(title,154,20),GOLD)
	for f in facts:
		glyph(f[0],Vector2(at-2,m.position.y+30))
		write(f[1],at+29,m.position.y+52,21,f[2])
		at += 29+span(f[1],21)+12
	var sky = g.land.weather()
	if g.land.sky!="clear":
		outlined(joined([sky[0]]+([sky[1]] if sky[1] else []),m.size.x,20),m.position.x+4,m.end.y+30,20,BLUE if sky[1] else DIM)
	if g.run.active and g.run.scenes.due():
		var scene_ = g.run.scenes
		var y = m.end.y+(54 if g.land.sky!="clear" else 30)
		outlined("다음 라운드   "+scene_.title(),m.position.x+4,y,20,scene_.tone())
		outlined(scene_.text(),m.position.x+4,y+23,19,PALE)
	elif g.omens.due():
		var e = g.omens.info()
		var y = m.end.y+(54 if g.land.sky!="clear" else 30)
		outlined("다음 라운드   "+e[0],m.position.x+4,y,20,g.omens.tone(e[2]))
		outlined(e[1],m.position.x+4,y+23,19,PALE)
	elif g.run.realms.due():
		var y = m.end.y+(54 if g.land.sky!="clear" else 30)
		outlined("다음 라운드   "+g.run.realms.title(),m.position.x+4,y,20,Color("ff9a3c"))
		outlined(g.run.realms.text(),m.position.x+4,y+23,19,PALE)
	elif g.run.hosts.due():
		var y = m.end.y+(54 if g.land.sky!="clear" else 30)
		outlined("다음 라운드   "+g.run.hosts.title(),m.position.x+4,y,20,Color("ff9a3c"))
		outlined(g.run.hosts.text(),m.position.x+4,y+23,19,PALE)
	draw_lord(m)
	draw_objective(m)
	for i in range(-1 if not g.can_deploy() else 0,3):
		var lit = [g.show_threat,g.can_deploy() and not g.support_used[0],g.speed>1,g.auto][i+1]
		var hot = lit and i!=0
		var b = knob(top_button(i),(RED if i<0 else GOLD) if hot else EDGE,(Color("4a1d18") if i<0 else Color("5a4120")) if hot else FILL)
		var name = [["eye","위협"],["plus","지원"] if g.can_deploy() else ["scroll","기록"],["fast","×%d"%g.speed],["auto","자동"]][i+1]
		glyph(name[0],b.position+Vector2(24,5))
		royal(name[1],b.position.x,b.position.y+50,17,(RED if i<0 else GOLD) if lit else PALE,b.size.x)
	if g.marching and not g.outcome and not g.current.evil:
		var m_ = march_box()
		glyph("fast",Vector2(m_.position.x+8,m_.get_center().y-21),Color(1,1,1,.6+.4*sin(g.clock*6)),3)
		royal("전진 중",m_.position.x+54,m_.get_center().y,23,GOLD,m_.size.x-60,HORIZONTAL_ALIGNMENT_LEFT)
		write("화면 터치  정지",m_.position.x+54,m_.get_center().y+26,18,PALE)
	if g.rushing:
		for k in 2:
			var x = 622+k*22+(int(g.clock*8)%2)*3
			draw_colored_polygon(PackedVector2Array([Vector2(x,T+98),Vector2(x+20,T+110),Vector2(x,T+122)]),GOLD)

# Numbers that differ from the roster show in green or red.
func stat(u,key):
	var initial = g.roster[u.id].get(key,u[key])
	return GREEN if u[key]>initial else (RED if u[key]<initial else PALE)

func draw_card():
	var u = g.inspect if g.inspect else g.current
	var tint = RED if u.evil else BLUE
	if g.can_deploy():
		var b = knob(leader_button(),GOLD,Color("3a2a16f2"))
		write("지휘관 변경",b.position.x,b.position.y+34,21,GOLD,b.size.x)
	if not is_same(u,card_of):
		card_of = u
		card_at = g.clock
	if g.run.active and not u.evil and u.hp>0 and not g.run.siege.on:
		preload("res://bonds.gd").label(self,u)
	var r = card()
	if sunk(r):
		draw_rect(r,Color(1,.95,.8,.05))
	var glide = roundf((1-smoothstep(0,.16,g.clock-card_at))*-26)
	face(u,Rect2(r.position+Vector2(5+glide,5),Vector2(96,96)),GOLD if u==g.current else tint)
	stud(r.position+Vector2(15+glide,91),3,people(u))
	var x = r.position.x+113
	var w = r.end.x-8-x
	var room = w
	if not u.evil and u.hp>0:
		room -= 90
		var on = u.get("auto",false)
		var chip = knob(auto_chip(),GOLD if on else EDGE,Color("4a3417") if on else Color("1a2133"))
		royal("자동",chip.position.x,chip.position.y+24,19,GOLD if on else PALE,chip.size.x)
	var called = shortened(u.name,room-4)
	write(called,x+glide,r.position.y+29,fit(called,room-4,21),PALE)
	bar(Rect2(x,r.position.y+37,w-50,12),u.hp,u.w,tint,g.loss if u==g.target and g.phase=="ready" else 0)
	write("%d/%d"%[u.hp,u.w],x,r.position.y+49,20,PALE,w,HORIZONTAL_ALIGNMENT_RIGHT)
	for j in 4:
		var c = x+j*w/4.0
		glyph(["sword","fist","shield","blades"][j],Vector2(c-4,r.position.y+53))
		write(int([u.f,u.s,u.d,u.a][j]),c+27,r.position.y+76,22,stat(u,["f","s","d","a"][j]))
	if u.hero:
		var stock = [["flame",u.m,GOLD],["will",u.will,WILL],["fate",u.t,BLUE]]
		for j in 3:
			var c = x+j*w/4.0
			glyph(stock[j][0],Vector2(c-4,r.position.y+78),Color.WHITE if stock[j][1]>0 else Color(.45,.45,.45))
			write(int(stock[j][1]),c+27,r.position.y+101,22,stock[j][2] if stock[j][1]>0 else DIM)
	var felled = g.slain(u)
	var last = x+3*w/4.0
	if u.hero or felled:
		glyph("skull",Vector2(last-4,r.position.y+78),Color.WHITE if felled else Color(.45,.45,.45))
		write(felled,last+27,r.position.y+101,22,PALE if felled else DIM)
	if not u.hero:
		write(joined(traits(u),last-x-10 if felled else w,20),x,r.position.y+99,20,TEAL)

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
	if u.evil:
		var victim = g.victim_of(u)
		if victim:
			out.append(["표적  "+victim.name.split("(")[0],RED])
	elif g.aimed_at(u):
		out.append(["적 %d명의 표적"%g.aimed_at(u),RED])
	for e in [[u.down,"넘어짐  반격 불가 · 피격 2배",RED],[u.bound>0,"마비",RED],[u.foe>=0,"일대일",GOLD],[u.bulwark>0,"피격 부상 6+",GREEN],[u.van>0,"다음 라운드 선행동",GREEN],[u.rush>0,"돌격  결투 주사위 +1",GREEN],[u.focus>0,"집중  다음 시전 6",GREEN],[g.deeds.silenced(u),"도전 거절  영웅적 행동 봉쇄",RED],[u.shielded>0,"마법 저항 +1",GREEN],[u.guard,"방패 태세  결투 주사위 2배" if RULES.bears(u) else "방어 태세",GREEN],[u.brace,"창벽",GREEN],[u.watch,"경계  사거리 진입 적 사격",GREEN],[u.sly,"은밀",GREEN],[u.stun,"다음 행동점 -3",RED],[u.cell in g.land.hills,"고지",GREEN],[g.run.siege.high(u.cell),"성벽  방어 +1 · 엄폐",GREEN],[u.shaken,"공포  행동점 -3",RED],[u.reroll>0,"결투 주사위 +1",GREEN],[u.hold>0,"밀림 면역",GREEN],[u.calm>0,"공포 면역",GREEN],
		[u.veil>0,"피사격 명중 -1",GREEN],[u.aimed>0,"명중 재굴림",GREEN],[u.chain>0,"처치 시 추가 공격",GREEN],[u.tie>0,preload("res://bonds.gd").title(u).split(" · ")[0]+"  결투 +1",GREEN],[g.run.fellows.ward(u)!=null,"엄호  치명상 1회 무효",GREEN],[u.cover,"수풀 엄폐",GREEN],
		[u.edge>0,"부상 1회 재굴림",GREEN],[u.tough>0,"피격 부상 -1",GREEN],[u.safe,"전사 방지",GREEN],[u.get("stout",0)>0,"완강  1회 피해 최대 %d"%u.get("stout",0),GREEN],[g.run.lords.sealed(u),"굳건  이번 라운드 피해 차단",BLUE],[u.get("open",false),"빈틈  방어 -%d"%int(u.get("gap",2)),RED],[u.get("soft",0)>0,"사격에 방어 -%d"%int(u.get("soft",0)),RED],[u.foul>0,"명중 -%d"%u.foul,RED],[u.rank>0,"숙련 %d"%u.rank,GOLD],[u.get("build","")!="","%s  %s"%[g.run.company.BUILDS[u.get("build","")][0],g.run.company.BUILDS[u.get("build","")][1]],PALE]]:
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
	trim(SHEET_BOX)
	menu.h = self
	menu.g = g
	draw_rect(Rect2(92,452,250,216),Color("151914"))
	if u.hero:
		menu.HERALDRY.profile(self,g.legion.tier(u))
	# The figure stands on its shadow whatever its height.
	var form = g.SHOWCASE.find(u.id)
	var tall = 0.0
	if form>=0:
		var scale = minf(340.0/g.HEIGHTS[form],216.0/g.companies.width(form))
		tall = scale*g.HEIGHTS[form]
		draw_set_transform(Vector2(217,514),0,Vector2(1,.22))
		draw_circle(Vector2.ZERO,clampf(scale*g.companies.width(form)*.42,60,112),Color(0,0,0,.45))
		draw_set_transform(Vector2.ZERO)
	menu.portrait(u.id,Vector2(217,516-tall*.48),340,216,u.get("coat",""),u.get("javelin",false))
	if u.serial!=-9 or u.get("member") is Dictionary:
		slot(Rect2(104,602,226,50),Color("3d372d"),Color("16161a"))
		glyph("skull",Vector2(118,615))
		write("처치",146,635,20,DIM)
		write(g.slain(u),104,637,28,GOLD,214,HORIZONTAL_ALIGNMENT_RIGHT)
	var x = 362.0
	var w = 400.0
	var kind = g.roster[u.id].name if g.roster.has(u.id) else u.name
	if kind!=u.name:
		write(u.name,x,92,28,GOLD)
		write(kind,x+span(u.name,28)+14,91,fit(kind,w-span(u.name,28)-14,20),PALE)
	else:
		write(u.name,x,92,fit(u.name,w,28),GOLD)
	bar(Rect2(x,106,w-64,14),u.hp,u.w,RED if u.evil else BLUE)
	write("%d/%d"%[u.hp,u.w],x,120,20,PALE,w,HORIZONTAL_ALIGNMENT_RIGHT)
	var cells = [["결투","f"],["힘","s"],["방어","d"],["공격","a"],["용기","courage"],["이동","budget"],["권능","m"],["의지","will"],["운명","t"]]
	for i in 10:
		var box = Rect2(x+(i%5)*81,134+int(i/5)*58,77,54)
		var name = ""
		var value = ""
		var tone = PALE
		if i<9:
			name = cells[i][0]
			value = str(int(u[cells[i][1]]))
			tone = stat(u,cells[i][1]) if cells[i][1]!="budget" else PALE
		elif u.hero:
			var t = g.legion.tier(u)
			name = t[1]
			value = "%d/%d"%[g.legion.band(u).size(),t[2]]
			tone = TEAL
		else:
			continue
		slot(box,Color("3d372d"),Color("16161a"))
		if i==9 and u.hero:
			royal(name,box.position.x,box.position.y+20,17,menu.HERALDRY.METAL[name].lightened(.3),box.size.x)
		else:
			write(name,box.position.x,box.position.y+20,19,DIM,box.size.x)
		var pic = ["sword","fist","shield","blades","","foot","flame","will","fate",""][i]
		if pic:
			glyph(pic,box.position+Vector2(8,23))
			write(value,box.position.x+30,box.position.y+46,24,tone,box.size.x-32)
		else:
			write(value,box.position.x,box.position.y+46,24,tone,box.size.x)
	var art = g.arts.info(u)
	draw_texture_rect_region(g.arts.SHEET,Rect2(x,258,48,48),Rect2(g.arts.ORDER.find(u.skill)*24,0,24,24))
	write(art[0],x+58,278,20,GOLD)
	var y = 336.0
	var words = str(art[5]).split("  ·  ")
	if span(art[5],20)>w-58 and words.size()>1: # two lines rather than running under the parchment
		var half = ceili(words.size()/2.0)
		for k in 2:
			var line = "  ·  ".join(words.slice(k*half,(k+1)*half))
			write(line,x+58,300+k*22,fit(line,w-58,19),PALE)
		y += 14
	else:
		write(art[5],x+58,303,fit(art[5],w-58,20),PALE)
	if u.hero:
		write(u.act.name,x,y,fit(u.act.name,w-70,20),GOLD)
		write("무료" if u.act.cost==0 else ("권능" if u.act.resource=="might" else "의지")+" %d"%u.act.cost,x,y,20,DIM,w,HORIZONTAL_ALIGNMENT_RIGHT)
		y += 24
		var told = close(g.valor.describe(u.act),w,18)
		write(told,x,y,fit(told,w,20),PALE)
		y += 32
		royal("영웅적 행동",x,y,17,DIM)
		y += 8
		for i in u.menu.size():
			var id = u.menu[i]
			var box = Rect2(x+(i%5)*81,y+int(i/5)*35,77,31)
			var known = id in g.deeds.ALL
			plate(box,EDGE if known else GOLD,Color("171a20") if known else Color("35260f"))
			write(g.deeds.LIST[id][0].trim_prefix("영웅적 "),box.position.x,box.position.y+22,20,DIM if known else PALE,box.size.x)
		y += ceili(u.menu.size()/5.0)*35+20
	if u.spells:
		var books = u.spells.map(func(id):return g.magic.LIST[id][0])
		royal("마법",x,y,17,DIM)
		var half = books.size() if span("  ·  ".join(books),18)<=w-48 else ceili(books.size()/2.0)
		for k in range(0,books.size(),half):
			var names = "  ·  ".join(books.slice(k,k+half))
			write(names,x+48,y,fit(names,w-48,19),WILL)
			y += 27
	if u.perks:
		var names = "  ·  ".join(u.perks.map(func(id):return g.run.perks.LIST[id][0]))
		write("특기",x,y,19,DIM)
		write(names,x+48,y,fit(names,w-48,19),GOLD)
		y += 27
	if u.get("member") is Dictionary and u.member.get("gear"):
		for i in u.member.gear.size():
			var id = u.member.gear[i]
			write(g.run.company.label(id),x,y,19,GOLD)
			var from = x+span(g.run.company.label(id),19)+12
			write(g.run.company.effect(id),from,y,fit(g.run.company.effect(id),x+w-from,19),TEAL)
			y += 25
	if u.has("trophy"):
		var id = u.trophy
		write("처치 시 노획  "+g.run.company.label(id),x,y,19,GOLD)
		y += 25
	var list = states(u)
	var rows = maxi(0,int((596-y)/25))
	var cols = 1 if list.size()<=rows else 2
	for i in mini(list.size(),rows*cols):
		var line = snug(list[i][0],408/cols-8)
		write(line,x+(i%cols)*204,y+int(i/cols)*25,fit(line,408/cols-8,19),list[i][1])
	# special rules
	var left = 786.0
	left += 2
	var wide = 386.0
	sheet_of(Rect2(left-18,50,438,548))
	royal("특별 규칙",left+2,84,18,DIM)
	runes("LORE",Vector2(left+322,68),2,Color("7c2f12"))
	var rules = g.profile.lines(u)
	var tale = g.feats.info(u.id)
	if tale:
		rules = [["비기  "+tale[0],g.feats.say_what(tale)],["충전",g.feats.how(tale)],["유래",g.feats.from(tale)]]+rules
	var step = minf(62,496.0/maxi(1,rules.size()))
	for i in rules.size():
		var at = 114+i*step
		write(rules[i][0],left,at,21 if step>50 else 18,GOLD if i<u.rules.size()+(3 if tale else 0) else TEAL)
		var told = close(rules[i][1],wide,18)
		var cut = told.rfind(" · ") if span(told,18)>wide and step>=60 else -1
		if cut>0: # room for a second line below
			write(told.substr(cut+3),left,at+44,18,PALE)
			told = told.left(cut)
		write(told,left,at+(25 if step>50 else step*.46),fit(told,wide,19 if step>50 else 17),PALE)
	ink = false
	for b in [[close_box(),"닫기"],[book_box(),"도감"]]:
		var q = knob(b[0],GOLD if b[1]=="닫기" else EDGE)
		royal(b[1],q.position.x,q.position.y+41,23,PALE,q.size.x)

# A fighter of the band or the market, shown without a battle.
func show_profile(id,member=null):
	var kept = g.units
	g.units = []
	sheet = g.make_unit(id,Vector2i.ZERO)
	if member:
		sheet.member = member
		g.run.company.outfit(sheet,member)
		g.run.perks.apply(sheet,member)
		g.run.oaths.friend(sheet,true)
		g.run.fellows.friend(sheet,member)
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
		if g.showcase_index<0: # from there it only leads back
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
		after -= g.supplies.fee()
	elif g.spell:
		after -= g.magic.PRICE
	elif g.arting:
		var stand = g.arts.cells(g.current).get(g.focus,g.current.cell) if g.focus!=g.ZERO else g.current.cell
		after -= g.arts.price(g.current)+int(g.spent.get(stand,0))
	elif g.focus!=g.ZERO:
		after -= g.spent[g.focus]
	var d = dock()
	draw_turn()
	if mode()=="list":
		draw_list()
		return
	if mode()=="aim":
		draw_aim()
		return
	royal("행동점",d.position.x+18,d.position.y+25,16,DIM,64,HORIZONTAL_ALIGNMENT_LEFT)
	var most = maxi(g.current.budget,ap)
	for j in most:
		var spent = j>=after and j<ap
		gem(Vector2(d.position.x+84+j*(22 if most<12 else 17),d.position.y+19),12 if most<12 else 9,GOLD if spent else GREEN,j<ap and (not spent or fmod(g.clock,.8)<.5))
	# The side's shared spirit; the part an aimed art would use blinks.
	var use = g.arts.spirit(g.current) if g.arting else 0
	royal("기세",d.end.x-176,d.position.y+25,16,DIM,60,HORIZONTAL_ALIGNMENT_LEFT)
	for j in g.arts.MOST:
		var full = j<g.spirit[0]
		var going = full and j>=g.spirit[0]-use
		gem(Vector2(d.end.x-121+j*21,d.position.y+19),12 if full else 9,Color("ff9b4a"),full and (not going or fmod(g.clock,.8)<.5))
	var ready = g.feat_ready(g.current)
	var stock = g.supplies.total()
	var bold = ready or g.current.menu.any(func(id):return g.deeds.can(g.current,id))
	for i in keys():
		var art = g.arts.info(g.current)
		var on = [g.arts.can(g.current),ap>=3 and not g.current.bound,g.arts.can_watch(g.current) if g.current.bow else ap>=2 and not g.current.bound,g.magic.can(g.current),bold,stock>0 and ap>=g.supplies.fee()][i] and g.run.lessons.shown(i)
		var lit = [g.arting or book=="powers",near,false,book=="magic" or g.spell!="",book=="deeds",tray or g.using!=""][i]
		var great = i==4 and g.feats.can(g.current)
		if great:
			draw_rect(action(i).grow(4),Color(Color("ffcb54"),.35+.25*sin(g.clock*5)))
		if g.run.lessons.fresh(i):
			draw_rect(action(i).grow(5),Color(GOLD,.3+.3*sin(g.clock*5)))
		var r = knob(action(i),GOLD if lit else EDGE,Color("4a3417") if lit else (Color("1a2133") if on else Color("10131c")),on)
		var icon = 3 if i==1 and g.current.bow else [0,1,2,8,5,6][i]
		var spot = Vector2(roundf((r.size.x-48)/2)-(6 if r.size.x<92 else 0),3)
		if i==0:
			draw_texture_rect_region(g.arts.SHEET,Rect2(r.position+spot,Vector2(48,48)),Rect2(g.arts.ORDER.find(g.current.skill)*24,0,24,24),Color.WHITE if on else Color(.42,.40,.40,.75))
		else:
			if i==2 and g.current.bow:
				glyph("eye",r.position+spot+Vector2(3,3),Color.WHITE if on else Color(.42,.40,.40,.75),3)
			else:
				draw_texture_rect_region(ACTIONS,Rect2(r.position+spot,Vector2(48,48)),Rect2(icon*24,0,24,24),Color.WHITE if on else Color(.42,.40,.40,.75))
		royal([g.arts.SHORT.get(g.current.skill,art[0]),"사격" if g.current.bow else "공격","경계" if g.current.bow else ("방패" if RULES.bears(g.current) else "방어"),"마법","영웅","소모품"][i],r.position.x,r.position.y+68,17,(GOLD if lit else PALE) if on else Color("766d5e"),r.size.x)
		var spot2 = Vector2(r.end.x-15,r.position.y+16)
		if i==4:
			if g.current.hero:
				badge(spot2,int(g.current.m),GOLD,on and g.current.m>0)
				if g.feats.known(g.current):
					for k in int(g.feats.info(g.current.id)[2]):
						gem(Vector2(r.position.x+13,r.position.y+16+k*15),7,Color("ffcb54"),k<int(g.current.get("epic",0)))
			continue
		badge(spot2,[g.arts.price(g.current),3,3 if g.current.bow else 2,g.magic.PRICE,0,g.supplies.fee()][i],GREEN,on)
		if i==0 and g.arts.spirit(g.current):
			badge(spot2+Vector2(0,27),g.arts.spirit(g.current),Color("ff9b4a"),on)
		if i==5:
			outlined("×%d"%stock,r.position.x+6,r.position.y+22,19,PALE if stock else DIM)

# Waiting, taking back and ending the turn. Once a step is made it can only be taken back, so both share a place.
func draw_turn():
	var ap = g.ap
	var done = ap==0 or not can_do_more()
	if done:
		draw_rect(end_button().grow(6),Color(GOLD,.25+.25*sin(g.clock*6)))
	var e = metal(end_button()) if done else knob(end_button())
	var ink = INKED if done else PALE
	glyph("next",e.position+Vector2(26,12),Color("5a3a12") if done else Color.WHITE,3)
	royal("턴 종료",e.position.x,e.position.y+78,17,ink,e.size.x)
	if g.fuse>0:
		draw_rect(Rect2(e.position+Vector2(8,e.size.y-10),Vector2((e.size.x-16)*g.fuse/1.4,4)),INKED)
	if g.memo:
		var u = knob(wait_button(),GOLD,Color("2e2415"))
		draw_texture_rect_region(ACTIONS,Rect2(u.position+Vector2(7,16),Vector2(48,48)),Rect2(168,0,24,24))
		royal("무르기",u.position.x,u.position.y+78,17,GOLD,u.size.x)
		return
	var hold = not g.current.waited and not g.current.moved and ap>=g.current.budget and g.index<g.units.size()-1
	var q = knob(wait_button(),EDGE,FILL,hold)
	glyph("round",q.position+Vector2(10,14),Color.WHITE if hold else Color(.45,.45,.45),3)
	royal("대기",q.position.x,q.position.y+78,17,PALE if hold else Color("6f6a5e"),q.size.x)

func chevron(r):
	var b = knob(r)
	glyph("left",b.position+Vector2(4,28),Color.WHITE,3)

# Pages of the console rise into place.
func rise(i=0): return roundf((1-smoothstep(0,.13,g.clock-opened-i*.018))*34)

func icon(sheet,i,r,on=true):
	draw_texture_rect_region(sheet,r,Rect2(i*24,0,24,24),Color.WHITE if on else Color(.42,.42,.46,.8))

# Heroic actions, spells or items across the foot of the screen.
func draw_list():
	chevron(back_button())
	var list = entries()
	if not list:
		write("소모품 없음",stage().position.x,B-50,21,DIM,stage().size.x)
	for i in list.size():
		var id = list[i]
		var r = cell(i)
		r.position.y += rise(i)
		var c = r.get_center().x
		if tray:
			r = knob(r,EDGE,Color("141a26"))
			var name = g.supplies.ITEMS[id][0]
			var wide = span(name,20)<=r.size.x-10
			draw_texture_rect(menu.texture("res://items/%s.png"%id),Rect2(c-32,r.position.y+(6 if wide else 17),64,64),false)
			if wide:
				write(name,r.position.x,r.end.y-10,20,PALE,r.size.x)
			outlined("×%d"%int(g.supplies.bag()[id]),r.position.x,r.position.y+24,20,GOLD,r.size.x-8,HORIZONTAL_ALIGNMENT_RIGHT)
		elif book=="powers":
			var e = g.arts.LIST[id]
			var was = g.current.skill
			g.current.skill = id
			var on = not g.arts.cells(g.current).is_empty()
			var gone = g.arts.used_up(g.current)
			g.current.skill = was
			r = knob(r,GOLD if on else EDGE,Color("3a2a16") if on else Color("10131c"),on)
			draw_texture_rect_region(g.arts.SHEET,Rect2(c-24,r.position.y+10,48,48),Rect2(g.arts.ORDER.find(id)*24,0,24,24),Color.WHITE if on else Color(.42,.40,.40,.75))
			badge(Vector2(r.end.x-17,r.position.y+18),e[1],GREEN,on)
			if e[2]:
				badge(Vector2(r.end.x-17,r.position.y+45),e[2],Color("ff9b4a"),on)
			royal("사용 완료" if gone else e[0],r.position.x,r.end.y-12,21 if span(e[0],21)<r.size.x-6 else 18,PALE if on else Color("8f8676"),r.size.x)
		elif book=="magic":
			var e = g.magic.LIST[id]
			var on = g.magic.can(g.current) and not g.magic.cells(g.current,id).is_empty()
			r = knob(r,WILL.darkened(.3) if on else EDGE,Color("1f1a35") if on else Color("10131c"),on)
			icon(LORE,SPELL.find(id),Rect2(c-26,r.position.y+8,48,48),on)
			write("%d+"%e[1],r.position.x,r.position.y+28,21,WILL if on else Color("7d7466"),r.size.x-9,HORIZONTAL_ALIGNMENT_RIGHT)
			write(e[0],r.position.x,r.end.y-28+8,fit(e[0],r.size.x-10,20),PALE if on else Color("8f8676"),r.size.x)
		else:
			var own = id=="own"
			if id=="epic":
				var e = g.feats.info(g.current.id)
				var ready_ = g.feats.can(g.current)
				r = knob(r,GOLD if ready_ else EDGE,Color("4a3410") if ready_ else Color("10131c"),ready_)
				draw_texture_rect_region(g.arts.SHEET,Rect2(c-24,r.position.y+7,48,48),Rect2(g.arts.ORDER.find(g.feats.FACE[e[3]])*24,0,24,24),Color.WHITE if ready_ else Color(.6,.58,.52,.9))
				write("비기",r.position.x,r.position.y+76,20,Color("ffcb54") if ready_ else Color("b9a678"),r.size.x)
				for k in e[2]:
					gem(Vector2(c+(k-(e[2]-1)*.5)*15,r.end.y-11),7,Color("ffcb54"),k<int(g.current.get("epic",0)))
				continue
			if id=="cry":
				var ready_ = g.cries.can(g.current)
				r = knob(r,GOLD if ready_ else EDGE,Color("3a1b12") if ready_ else Color("10131c"),ready_)
				draw_texture_rect_region(g.arts.SHEET,Rect2(c-24,r.position.y+7,48,48),Rect2(g.arts.ORDER.find("horn")*24,0,24,24),Color.WHITE if ready_ else Color(.42,.42,.46,.8))
				write("함성",r.position.x,r.position.y+76,20,GOLD if ready_ else Color("8f8676"),r.size.x)
				for k in g.cries.PRICE:
					gem(Vector2(c+(k-(g.cries.PRICE-1)*.5)*15,r.end.y-11),7,Color("ff9b4a"),ready_)
				continue
			var on = g.feat_ready(g.current) if own else g.deeds.can(g.current,id)
			var name = g.current.act.name if own else g.deeds.LIST[id][0].trim_prefix("영웅적 ")
			r = knob(r,GOLD if own and on else EDGE,(Color("3a2a16") if own else Color("1d1a18")) if on else Color("10131c"),on)
			icon(DEEDS,DEED.find(id),Rect2(c-24,r.position.y+7,48,48),on)
			write(name,r.position.x,r.position.y+76,fit(name,r.size.x-8,20),(GOLD if own else PALE) if on else Color("8f8676"),r.size.x)
			var price = int(g.current.act.cost) if own else g.deeds.cost(g.current)
			for k in price:
				gem(Vector2(c+(k-(price-1)*.5)*15,r.end.y-11),7,WILL if own and g.current.act.resource!="might" else GOLD,on)

# One chosen action: what it does on the left, what comes of it in the middle, the button on the right.
func draw_aim():
	var s = stage()
	var u = g.current
	var tone = WILL if g.spell else GOLD
	draw_rect(Rect2(s.position.x,s.position.y+4,s.size.x-2,s.size.y-4),Color(tone,.05))
	chevron(back_button())
	var up = rise()
	var box = Rect2(424,B-100+up,88,88)
	slot(box,tone,Color("191531") if g.spell else Color("1f170c"))
	var name = ""
	var words = ""
	var x = 526.0
	var mid = confirm_box().position.x-226
	var on = false
	var label = "사용"
	var why = ""
	var price = 0
	var gain = ""
	var tint = GREEN
	if g.spell:
		var e = g.magic.LIST[g.spell]
		icon(LORE,SPELL.find(g.spell),Rect2(box.position+Vector2(8,8),Vector2(72,72)))
		var open = g.magic.cells(u,g.spell)
		var v = g.occupant(g.focus) if g.focus in open else null
		var foe = v if v and v.evil!=u.evil else null
		name = "%s   %d+"%[e[0],e[1]]
		words = e[4]
		on = g.focus in open and g.magic.can(u)
		label = "시전"
		why = g.magic.why(u) if not g.magic.can(u) else ("대상 선택" if open else "대상 없음")
		price = g.magic.PRICE
		for i in 2:
			var ok = g.dicing>1 if i==0 else g.dicing<mini(4,int(u.will))
			var q = knob(dice_button(i),EDGE,FILL,ok)
			var c = q.get_center()
			draw_rect(Rect2(c-Vector2(9,2),Vector2(18,4)),PALE if ok else Color("5f574b"))
			if i:
				draw_rect(Rect2(c-Vector2(2,9),Vector2(4,18)),PALE if ok else Color("5f574b"))
		royal("의지",mid+60,B-84,17,DIM,104)
		write("%d / %d"%[g.dicing,u.will],mid+60,B-61,22,WILL,104)
		gain = "성공 "+percent(g.magic.odds(g.spell,g.dicing,foe))
		tint = GOLD if foe or e[3]!="foe" else DIM
		var t = g.magic.outlook(u,g.spell,v) if foe else []
		if t and t[1] in ["fall","hit","fire","drop"]:
			gain += "  "+{"fall":"추락","hit":"충돌","fire":"화상","drop":"추락"}[t[1]]
		elif foe and g.magic.ward(foe,u):
			gain += "  저항 %d"%g.magic.ward(foe,u)
		write(gain,mid,B-22,fit(gain,216,21),tint,216)
	elif g.using:
		var item = g.supplies.ITEMS[g.using]
		var open = g.supplies.cells(u,g.using)
		draw_texture_rect(menu.texture("res://items/%s.png"%g.using),Rect2(box.position+Vector2(7,7),Vector2(74,74)),false)
		name = item[0]
		words = item[4]
		on = g.focus in open
		why = "대상 선택" if open else "대상 없음"
		price = g.supplies.fee()
	elif g.arting:
		var art = g.arts.info(u)
		var open = g.arts.cells(u)
		draw_texture_rect_region(g.arts.SHEET,Rect2(box.position+Vector2(8,8),Vector2(72,72)),Rect2(g.arts.ORDER.find(u.skill)*24,0,24,24))
		name = art[0]
		words = art[5]
		on = g.focus in open
		price = g.arts.price(u)
		why = "행동점 부족" if g.ap<price else ("사용 완료" if g.arts.used_up(u) else "기세 부족" if not g.arts.can(u) else ("대상 선택" if open else "대상 없음"))
		if on:
			var stand = open[g.focus]
			var v = g.occupant(g.focus)
			price += int(g.spent.get(stand,0))
			var t = g.arts.outlook(u,g.focus,stand)
			if t:
				gain = "밀림 면역" if t[1]=="firm" else {"fall":"추락  "+("즉사" if g.arts.dies(v) else "피해 2"),"drop":"추락  피해 1","hit":"충돌 피해","fire":"화상 피해","edge":"","":"%d칸 밀침"%t[0].size()}[t[1]]
				tint = DIM if t[1]=="firm" else (RED if t[1] in ["fall","hit","fire","drop"] else GOLD)
			elif art[3]=="foe":
				var shoot = u.skill in ["pin","fatal"]
				u.trick = u.skill
				g.size_up(u,v,stand)
				if u.skill=="leap":
					u.flank = 1
				var ride = u.skill=="charge"
				gain = ("명중 " if shoot else "승률 ")+percent(RULES.chance(u,v,0,0,0,shoot,ride)*(.5 if u.skill=="stun" else 1.0))
				g.arts.calm_down(u)
				if u.skill=="stun":
					gain = gain.replace("승률","기절")
			elif u.skill in ["sweep","quake","horn","light"]:
				gain = "대상 %d명"%g.arts.reached(u,u.cell).size()
			write(gain,mid,B-46,fit(gain,216,27),tint,216)
	else:
		var own = deed=="own"
		var cry = deed=="cry"
		var epic = deed=="epic"
		var tale = g.feats.info(u.id) if epic else []
		on = g.feats.can(u) if epic else g.cries.can(u) if cry else g.feat_ready(u) if own else g.deeds.can(u,deed)
		name = tale[0] if epic else g.cries.info(u)[0] if cry else u.act.name if own else g.deeds.LIST[deed][0]
		words = g.feats.say_what(tale)+("" if g.feats.full(u) else "  ·  충전  "+g.feats.how(tale)) if epic else g.cries.info(u)[1] if cry else g.valor.describe(u.act) if own else g.deeds.LIST[deed][1]
		if cry:
			draw_texture_rect_region(g.arts.SHEET,Rect2(box.position+Vector2(8,8),Vector2(72,72)),Rect2(g.arts.ORDER.find("horn")*24,0,24,24))
			gain = "%d명"%g.cries.touched(u)
			write(gain,mid,B-46,27,GREEN,216)
		elif epic:
			draw_texture_rect_region(g.arts.SHEET,Rect2(box.position+Vector2(8,8),Vector2(72,72)),Rect2(g.arts.ORDER.find(g.feats.FACE[tale[3]])*24,0,24,24))
		else:
			icon(DEEDS,DEED.find(deed),Rect2(box.position+Vector2(8,8),Vector2(72,72)))
		label = "발동"
		why = g.feats.why(u) if epic else g.cries.why(u) if cry else g.deeds.why(u,deed)
		if own:
			why = "사용 완료" if not u.feat else (("권능 부족" if u.act.resource=="might" else "의지 부족") if not g.valor.can_act(u) else "대상 없음")
	var width = (confirm_box().position.x-14 if not gain else mid-10)-x
	royal(name,x,B-70+up,27,tone,(mid if gain else confirm_box().position.x)-x-14,HORIZONTAL_ALIGNMENT_LEFT)
	paragraph(words,x,B-39+up,width,19)
	var b = confirm_box()
	if not on:
		slot(b,EDGE)
		write(why,b.position.x,b.position.y+57,21,DIM,b.size.x)
		return
	b = metal(b,7 if g.spell else 6)
	royal(label,b.position.x,b.position.y+50,29,Color("fff6df") if g.spell else INKED,b.size.x)
	var c = b.get_center().x
	if price:
		cost(price,c+(price-1)*8,b.end.y-22,GREEN)
	else:
		var n = 0 if deed=="epic" else g.cries.PRICE if deed=="cry" else int(u.act.cost) if deed=="own" else g.deeds.cost(u)
		for k in n:
			gem(Vector2(c+(k-(n-1)*.5)*18,b.end.y-22),9,WILL if deed=="own" and u.act.resource!="might" else Color("fff2c4"))

func can_do_more(): return g.ap>=2 or g.paths.size()>1

func draw_forecast():
	var r = forecast()
	if mode():
		return
	if g.target:
		var price = g.cost_to(g.target)+3
		var o = odds()
		var ok = price<=g.ap
		g.loss = roundi(minf(g.target.hp-int(g.target.get("floor",0)),o.blow)) if ok else 0
		if not ok:
			slot(r,Color("7a3a30"),Color("22100e"))
			write(g.refusal(g.target),r.position.x,r.position.y+60,22,RED,r.size.x)
			return
		var wide = r.size.x>=340
		var room = r.size.x-184 if wide else r.size.x
		var third = room/3
		var up = smoothstep(0,.28,g.clock-opened)
		var tone = GREEN if o.win>=.6 else (GOLD if o.win>=.4 else RED)
		var horse = g.steeds.rides(g.target)
		var low = horse and g.steeds.aimed
		if low:
			g.loss = 0
		var cols = [["명중" if o.shoot else "승률",o.win,tone],["낙마",o.win*g.steeds.odds(g.current,g.target,o.shoot,o.charge),GOLD] if low else ["처치",o.kill,PALE],["피격",o.hurt,RED if o.hurt>.005 else DIM]]
		for k in 3:
			var y = r.position.y+(36 if wide else 20)
			royal(cols[k][0],r.position.x+k*third,y,18,DIM,third)
			write(percent(cols[k][1]*up),r.position.x+k*third,y+32,29 if wide else 25,cols[k][2],third)
			if k:
				groove(r.position.x+k*third-2,y-12,46)
		order_button(r,"사격" if o.shoot else ("차지" if o.charge and "mounted" in g.current.traits else "공격"),price)
		if horse:
			var k = knob(horse_box(),GOLD if low else EDGE,Color("4a3417") if low else Color("141a26"))
			royal("말 공격" if low else "기수 공격",k.position.x,k.position.y+33,20,GOLD if low else PALE,k.size.x)
		var tags = factors(o)
		if tags:
			outlined(joined(tags,r.size.x,20),r.position.x,r.position.y-14,20,GOLD,r.size.x)
		var head = g.field.camera*(g.pos(g.target.cell)-Vector2(0,g.height(g.target)+12))
		outlined(percent(o.win),head.x-40,head.y,21,PALE,80)
	elif g.focus!=g.ZERO:
		var danger = int(g.threat.get(g.focus,0))
		var wide = r.size.x>=340
		var room = r.size.x-184 if wide else r.size.x
		var y = r.position.y+(44 if wide else 38)
		var rows = [["%d칸"%g.route.size(),PALE]]
		if g.focus in g.land.woods:
			rows.append(["수풀",GREEN])
		if danger:
			rows.append(["위협 %d"%danger,RED])
		if wide:
			glyph("foot",Vector2(r.position.x+18,r.position.y+26),Color.WHITE,3)
			write(rows[0][0],r.position.x+70,y+14,28,PALE)
			for k in range(1,rows.size()):
				write(rows[k][0],r.position.x+136,r.position.y+(58 if rows.size()==2 else 14+k*32),20,rows[k][1])
		else:
			var total = -14.0
			for e in rows:
				total += span(e[0],21)+14
			var at = r.get_center().x-total/2
			for e in rows:
				write(e[0],at,y,21,e[1])
				at += span(e[0],21)+14
		order_button(r,"이동",g.spent[g.focus])
	elif g.timer>0:
		lines(g.message,r,GOLD)
	else:
		# What is at work on the shown fighter right now.
		var u = g.inspect if g.inspect else g.current
		var list = states(u)
		var go = not g.inspect and g.can_march()
		var rows = 1 if go else 3
		var cols = 2 if r.size.x>=340 and list.size()>rows else 1
		var w = r.size.x/cols
		if go: # nobody in reach: the band can walk on by itself
			var b = metal(march_box())
			glyph("fast",Vector2(b.position.x+14,b.get_center().y-21),INKED,3)
			royal("전진",b.position.x+40,b.get_center().y+9,24,INKED,b.size.x-44)
		for k in least(list.size(),cols*rows):
			var at = r.position+Vector2(8+(k%cols)*w,8+int(k/cols)*31)
			draw_rect(Rect2(at+Vector2(0,8),Vector2(4,16)),list[k][1])
			var line = snug(list[k][0],w-26)
			write(line,at.x+13,at.y+23,fit(line,w-26,20),PALE)

func horse_box(): return Rect2(confirm_box().position.x if forecast().size.x>=340 else forecast().end.x-150,B-198,150 if forecast().size.x<340 else 176,50)
func horse_shown(): return not mode() and g.target and g.phase=="ready" and not g.run.screen and g.cost_to(g.target)+3<=g.ap and g.steeds.rides(g.target)
func least(a,b): return a if a<b else b
func march_box():
	var r = forecast()
	return Rect2(r.position+Vector2(0,40),Vector2(minf(r.size.x,300),r.size.y-41))

# The order button stands where every other confirmation stands when there is room for it.
func order_button(r,text,price):
	if r.size.x<340:
		confirm_bar(r,text,price)
		return
	var b = metal(confirm_box())
	royal(text,b.position.x,b.position.y+50,29,INKED,b.size.x)
	cost(price,b.get_center().x+(price-1)*8,b.end.y-22,GREEN)

# Position and nerve that change this duel.
func factors(o):
	var a = g.current
	var b = g.target
	var out = []
	if b.bulwark: out.append("영웅적 방어")
	if b.bound: out.append("마비")
	if not o.shoot:
		if o.charge: out.append("카발리 차지")
		if b.down: out.append("넘어짐")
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
		if a.tie: out.append("유대" if a.hero else "전우")
		if RULES.scared(a,b): out.append("공포")
	else:
		if b.cover or b.veil>0: out.append("엄폐")
		if a.lit: out.append("불화살")
		out.append_array(g.profile.at_work(a,b,true))
		if a.high: out.append("고지")
		if b.high: out.append("적 고지")
	return out

func paragraph(text,x,y,width,size=18):
	var line = ""
	for word in text.split("  ·  "):
		var next = word if not line else line+"  ·  "+word
		if line and span(next,size)>width:
			write(line,x,y,fit(line,width,size),PALE)
			y += size+8
			line = word
		else:
			line = next
	write(line,x,y,fit(line,width,size),PALE)

# Both fighters and their dice. The same picture serves the roll, a hero's decision and the result.
func draw_duel():
	var r = dock()
	var a = g.current
	var b = g.target
	var res = g.result
	var deciding = g.phase=="might"
	var hit = g.phase=="hit"
	var rolling = not hit and not res.seen and not (deciding and g.elapsed>=.38)
	var won = not res.counter and not res.missed if hit else res.wins
	face(a,Rect2(r.position+Vector2(10,7),Vector2(72,72)),GOLD if deciding and g.ask.u==a else (RED if a.evil else BLUE))
	face(b,Rect2(Vector2(r.end.x-82,r.position.y+7),Vector2(72,72)),GOLD if deciding and g.ask.u==b else (RED if b.evil else BLUE))
	die(Rect2(r.position+Vector2(94,17),Vector2(52,52)),res.left,rolling or won,RED if a.evil else BLUE,g.dice.of(a),g.clock*24 if rolling else -1)
	if res.ranged:
		write("%d+"%res.need,r.end.x-152,r.position.y+56,32,PALE,60)
	else:
		die(Rect2(Vector2(r.end.x-146,r.position.y+17),Vector2(52,52)),res.right,rolling or not won,RED if b.evil else BLUE,g.dice.of(b),g.clock*24+1.7 if rolling else -1)
	var head = "사격" if res.ranged else "결투"
	var line = ""
	var tone = PALE
	if hit:
		head = res.verb
		line = "피해 %d"%int(res.damage) if res.damage else "피해 없음"
		tone = RED if res.damage else DIM
	elif deciding and res.step=="wound":
		head = "부상 "+RULES.label(res.threshold)
		line = "%d 부족"%g.ask.n if not res.hits else "피해 %d"%res.hits
		tone = DIM
	elif not rolling:
		var ours = won!=a.evil # said from our side of the table
		line = ("명중" if won else "빗나감") if res.ranged else (("승리" if ours else "패배") if res.left!=res.right else ("동점 승리" if ours else "동점 패배"))
		tone = GREEN if won!=a.evil else RED
	royal(head,r.position.x+160,r.position.y+39,24,GOLD if hit else PALE,180)
	royal(line,r.position.x+160,r.position.y+69,21,tone,180)
	plates(a,b,r)

# Who strikes whom, under their heads.
func plates(a,b,r):
	var w = r.size.x/2-16
	write(a.name,r.position.x+10,r.position.y+101,fit(a.name,w,20),RED if a.evil else BLUE)
	write(b.name,r.get_center().x+6,r.position.y+101,fit(b.name,w,20),RED if b.evil else BLUE,w,HORIZONTAL_ALIGNMENT_RIGHT)

func choice(yes,under,no):
	var b = metal(might_button(0))
	royal(yes,b.position.x,b.position.y+(48 if under else 60),29,INKED,b.size.x)
	if under:
		write(under,b.position.x,b.position.y+80,20,Color("5a3a12"),b.size.x)
	var q = knob(might_button(1))
	royal(no,q.position.x,q.position.y+58,22,PALE,q.size.x)

func draw_dare():
	var r = dock()
	var a = g.ask.by
	var b = g.ask.u
	face(a,Rect2(r.position+Vector2(10,7),Vector2(72,72)),RED if a.evil else BLUE)
	face(b,Rect2(Vector2(r.end.x-82,r.position.y+7),Vector2(72,72)),GOLD)
	royal("영웅적 도전",r.position.x+96,r.position.y+42,25,GOLD,308)
	write("결투 %d : %d   ·   상처 %d : %d"%[a.f,b.f,a.hp,b.hp],r.position.x+96,r.position.y+76,20,PALE,308)
	plates(a,b,r)
	choice("수락","","거절")

# A blow is coming: raise the shield or fight back.
func draw_shield():
	var r = dock()
	var a = g.ask.by
	var b = g.ask.u
	var p = g.shield_odds(b,a)
	face(a,Rect2(r.position+Vector2(10,7),Vector2(72,72)),RED if a.evil else BLUE)
	face(b,Rect2(Vector2(r.end.x-82,r.position.y+7),Vector2(72,72)),GOLD)
	draw_texture_rect_region(ACTIONS,Rect2(r.get_center().x-36,r.position.y+6+roundf(sin(g.clock*6)*2),72,72),Rect2(48,0,24,24))
	plates(a,b,r)
	for k in 2:
		var q = metal(might_button(0),6,false) if k==0 else knob(might_button(1))
		royal(["방패를 든다","맞선다"][k],q.position.x,q.position.y+46,27 if k==0 else 20,INKED if k==0 else PALE,q.size.x)
		var risk = ("피격 위험 " if q.size.x>150 else "피격 ")+percent(p[1-k])
		write(risk,q.position.x,q.position.y+78,fit(risk,q.size.x-14,20),Color("5a3a12") if k==0 else RED,q.size.x)

# The dice lie on the table and a hero can still turn them.
func draw_might():
	draw_duel()
	if g.elapsed<.38 and not g.result.seen:
		return
	var gain = "피해 +1" if g.result.step=="wound" else ("명중" if g.result.ranged else "역전")
	choice(gain,"권능 %d / %d"%[g.ask.n,g.ask.u.m],"유지")

func confirm_bar(r,text,price):
	var b = metal(Rect2(r.position+Vector2(0,60),Vector2(r.size.x,r.size.y-61)))
	var w = span(text,21)+12+price*16
	var x = b.get_center().x-w/2
	write(text,x,b.position.y+28,21,INKED)
	cost(price,x+w-8,b.position.y+20,GREEN)

func lines(text,r,color):
	var rows = str(text).split("\n")
	for i in rows.size():
		outlined(rows[i],r.position.x,r.get_center().y+8+(i-(rows.size()-1)*.5)*27,20,color,r.size.x)

func draw_events():
	if g.phase=="dare":
		draw_dare()
		return
	if g.phase=="shield":
		draw_shield()
		return
	if g.phase=="might":
		draw_might()
		return
	# While somebody else acts the dock turns into a readable duel report.
	if g.phase in ["strike","hit"] and g.target:
		draw_duel()
		draw_news()
		return
	var r = dock()
	face(g.current,Rect2(r.position+Vector2(16,22),Vector2(84,84)),GOLD)
	var w = r.size.x-132
	write(g.current.name,r.position.x+116,r.position.y+60,fit(g.current.name,w,23),PALE,w,HORIZONTAL_ALIGNMENT_LEFT)
	write("이동 중" if g.phase=="walk" else "행동 중",r.position.x+116,r.position.y+90,20,RED if g.current.evil else BLUE)
	draw_news()

# What just happened, newest first.
func focus_key():return Rect2(R-167,B-105,156,96)

func draw_news():
	if g.run.aims.commandable():
		var enemy = g.run.aims.priority()
		var box = focus_key()
		var x0 = box.position.x+4
		knob(box,GOLD if enemy else EDGE,Color("422816") if enemy else FILL)
		var title = enemy.name if enemy else "집중 공격"
		outlined(title,x0,B-65,fit(title,148,22),GOLD,148)
		outlined("눌러서 해제" if enemy else "적 직접 선택",x0,B-31,19,PALE,148)
	var x = 880.0
	var w = R-196-x
	if w<200:
		x = 876.0
		w = R-14-x
	var y = B-82
	for i in least(g.history.size(),2):
		var part = str(g.history[i]).split("   ",true,1)
		write(part[0],x,y,fit(part[0],w,20),GOLD if i==0 else DIM)
		if part.size()>1:
			write(joined(Array(part[1].split("  ·  ")),w,20),x,y+25,20,PALE if i==0 else Color("8d8474"))
		y += 54

func shade():
	draw_rect(Rect2(L,T,R-L,B-T),Color("070605e8"))

func draw_support():
	shade()
	write("지원군 선택",60,58,28,GOLD)
	write("지휘관의 첫 공격   ·   주사위 +1   ·   전투력 지원",60,86,20,DIM)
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
			write("선택됨",r.position.x,r.position.y+40,19,GOLD,r.size.x-18,HORIZONTAL_ALIGNMENT_RIGHT)
		var x = r.position.x+18
		for s in [["결투",u.f],["힘",u.s],["방어",u.d],["공격",u.a]]:
			write(s[0],x,r.position.y+76,20,DIM)
			x += span(s[0],20)+6
			write(int(s[1]),x,r.position.y+77,21,PALE)
			x += 36
	var pages = ceili(g.choices.size()/12.0)
	for q in [[260,"이전",g.page>0],[860,"다음",g.page<pages-1]]:
		plate(Rect2(q[0],614,160,64))
		write(q[1],q[0],654,22,PALE if q[2] else Color("5f574b"),160)
	write("%d / %d"%[g.page+1,pages],540,654,22,DIM,200)

func result_button(i): return Rect2(560+i*290,566,276,84)

# Set only the short Roman award lettering in the unemboldened title face.
# A thin lit edge keeps the thinnest strokes visible at phone scale.
const TITLE_FACE = preload("res://ringbearer.ttf")

func award(word,center,baseline,size,width,tone):
	var n = int(size)
	while n>16 and TITLE_FACE.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>width-8:
		n -= 1
	var at = Vector2(roundf(center-width*.5),roundf(baseline))
	if ledger!=null:note_down(TITLE_FACE,word,at.x,at.y,n,width,HORIZONTAL_ALIGNMENT_CENTER)
	var depth = maxf(1,roundf(n*.035))
	draw_string_outline(TITLE_FACE,at+Vector2(0,depth),word,HORIZONTAL_ALIGNMENT_CENTER,width,n,4,Color("170e0a"))
	draw_string(TITLE_FACE,at+Vector2(0,depth),word,HORIZONTAL_ALIGNMENT_CENTER,width,n,tone.darkened(.58))
	draw_string(TITLE_FACE,at-Vector2(0,1),word,HORIZONTAL_ALIGNMENT_CENTER,width,n,tone.lightened(.62))
	draw_string(TITLE_FACE,at,word,HORIZONTAL_ALIGNMENT_CENTER,width,n,tone)

# A lump of wax with the grade pressed into it.
const WAX = {"S":Color("c98d2b"),"A":Color("9c2a22"),"B":Color("2f5c86"),"C":Color("5d5a55")}
var sealed = -9.0

func seal_of(at,letter,age):
	if sealed!=g.run.ended:
		sealed = g.run.ended
		g.foley.play("seal",-1)
		if g.run.state.get("shake",true):
			Input.vibrate_handheld(22)
	var k = 1+.7*pow(1-clampf(age/.16,0,1),2)
	var c = WAX[letter]
	for layer in 3:
		var pts = PackedVector2Array()
		for i in 22:
			var a = TAU*i/22
			var r = ([56,52,37][layer]+(sin(i*2.6)*4+sin(i*1.1)*3 if layer<2 else 0.0))*k
			pts.append(at+(Vector2(cos(a),sin(a))*r/2).round()*2)
		draw_colored_polygon(pts,[Color(.04,.02,.02),c,c.darkened(.28)][layer])
	for i in 9:
		var a = PI*1.05+i*.13
		draw_rect(Rect2(((at+Vector2(cos(a),sin(a))*45*k)/2).round()*2-Vector2(3,3),Vector2(6,6)),c.lightened(.45))
	award(letter,at.x,at.y+20*k,67*k,72*k,Color("ffe4a5"))

# ---- the great throws of the reckoning, one hero after another, before anything else is told
var fate = 0
var fate_at = -9.0
var fate_of = null

func fated():
	return g.outcome!="" and g.run.ended>=0 and g.run.fates.size()>0 and not (is_same(fate_of,g.run.fates) and fate>=g.run.fates.size())

func fate_on(): # a finger: let it fall at once, or go on
	if not is_same(fate_of,g.run.fates):
		return
	if g.clock-fate_at<g.dice.FALL:
		fate_at = g.clock-g.dice.FALL
	else:
		next_fate()

func next_fate():
	fate += 1
	fate_at = g.clock
	if fate>=g.run.fates.size():
		g.run.ended = g.clock # and now the reckoning

func draw_fate():
	if not is_same(fate_of,g.run.fates):
		fate_of = g.run.fates
		fate = 0
		fate_at = g.clock
	var e = g.run.fates[fate]
	var t = g.clock-fate_at
	if t>g.dice.HOLD:
		next_fate()
		if fate>=g.run.fates.size():
			return
		e = g.run.fates[fate]
		t = 0.0
	var key = fate*2+int(t>=g.dice.FALL)
	if t<.1 and sounded!=key or t>=g.dice.FALL and sounded!=key:
		sounded = key
		if t>=g.dice.FALL:
			g.foley.play("seal",-3)
			if g.run.state.get("shake",true): Input.vibrate_handheld(30)
		else: g.sound(preload("res://dice_roll.wav"),-4)
	var landed = t>=g.dice.FALL
	var tone = GREEN if e.won else RED
	draw_rect(Rect2(L,T,R-L,B-T),Color(.02,.02,.035,.9))
	for k in 14: # light from the side of the throw
		draw_circle(Vector2(790,360),60+k*26,Color(tone if landed else GOLD,.012))
	royal(e.word,340,118,46,GOLD,600)
	herald.divider(self,Vector2(640,140),240)
	royal("%d+ 생환"%e.need,340,180,25,PALE,600)
	# He lies in the shade until it is decided.
	var ground = Vector2(450,520)
	draw_set_transform(ground,0,Vector2(1,.2)); draw_circle(Vector2.ZERO,100,Color(0,0,0,.6)); draw_set_transform(Vector2.ZERO)
	var lit = smoothstep(g.dice.FALL,g.dice.FALL+.35,t)
	var shade = Color(.16,.16,.2).lerp(Color.WHITE if e.won else Color(.34,.12,.10),lit)
	menu.stand(e.id,ground,2.5,Rect2(290,210,320,330),false,e.coat,shade)
	royal(e.name,250,572,27,PALE,400)
	g.dice.great(self,Vector2(800,390),136,e.people,e.roll,t,e.won)
	if landed:
		royal("생환" if e.won else "전사",600,572,int(lerpf(66,46,smoothstep(0,.16,t-g.dice.FALL))),tone,400)

var sounded = -1

func draw_outcome():
	if fated():
		draw_fate()
		return
	var age = g.clock-g.run.ended if g.run.ended>=0 else 9.0
	var open = smoothstep(0,.25,age)
	var win = g.outcome=="승리"
	var tone = GOLD if win else Color("c2604f")
	draw_rect(Rect2(L,T,R-L,B-T),Color(.02,.02,.035,.82*open))
	# the ribbon
	for k in 12:
		draw_rect(Rect2(L,62+k*9,R-L,9),Color(tone,(.17 if win else .11)*open*(1-absf(k-5.5)/7)))
	for y in [58,172]:
		draw_rect(Rect2(640-(R-L)/2*open,y,(R-L)*open,2),Color(tone,.8))
	if win:
		for i in 46:
			var fall = fmod(age*(120+i%6*34)+i*71,B-T+60)
			var p = Vector2(L+fposmod(i*149.0+sin(age*2+i)*34,R-L),T-30+fall)
			draw_rect(Rect2(p.round(),Vector2(7,4) if sin(age*7+i)>0 else Vector2(4,7)),Color([GOLD,Color("fff0c0"),Color("d98a2b"),BLUE][i%4],.8*open))
	award("VICTORY" if win else "DEFEAT",640,131,lerpf(99,79,smoothstep(0,.22,age)),380,tone)
	runes("HAIL" if win else "FALL",Vector2(640,154),2,Color(tone,.9),g.run.ended+.3 if g.run.ended>=0 else -9.0,true)
	for side in [-1,1]:
		gem(Vector2(640+side*214,116),14,tone)
		draw_rect(Rect2(640+side*(234 if side>0 else 364),114,130,4),Color(tone,.7*open))
	# the best fighter of the day
	var mine = g.units.filter(func(u):return not u.evil)
	var ace = mine[0]
	for u in mine:
		if u.kills>ace.kills or ace.hp<=0 and u.hp>0 and u.kills==ace.kills:
			ace = u
	var slide = (1-smoothstep(.1,.35,age))*-60
	var frame = Rect2(180+slide,200,330,450)
	plate(frame,tone,Color("141210f8"))
	trim(frame,people(ace))
	for k in 8:
		draw_rect(Rect2(frame.position.x+8,frame.position.y+330-k*34,314,34),Color(tone,.016*(8-k)))
	menu.h = self
	menu.g = g
	var form = g.SHOWCASE.find(ace.id)
	if form>=0:
		var scale = minf(270.0/g.HEIGHTS[form],280.0/g.companies.width(form))
		draw_set_transform(Vector2(frame.get_center().x,542),0,Vector2(1,.2))
		draw_circle(Vector2.ZERO,clampf(scale*g.companies.width(form)*.42,60,120),Color(0,0,0,.5))
		draw_set_transform(Vector2.ZERO)
		menu.portrait(ace.id,Vector2(frame.get_center().x,544-scale*g.HEIGHTS[form]*.48),270,280,ace.get("coat",""),ace.get("javelin",false))
	write(ace.name,frame.position.x,592,fit(ace.name,300,26),PALE,frame.size.x)
	write("최다 처치  %d"%ace.kills if ace.kills else "생존" if ace.hp>0 else ("생환" if ace.safe else "전사"),frame.position.x,626,21,tone,frame.size.x)
	if win and g.run.mark and age>.62:
		seal_of(Vector2(frame.end.x-34,frame.position.y+42),g.run.mark,age-.62)
	# facts, one after another
	var bonus = []
	var survivors = mine.filter(func(u):return u.hp>0 or u.safe).size()
	var rows = [["round","라운드",str(g.cycle),PALE],["shield","생환" if mine.any(func(u):return u.hp<=0 and u.safe) else "생존","%d / %d"%[survivors,mine.size()],PALE]]
	if g.run.active:
		if win:
			rows.append(["plus","금화","+%d"%int(g.run.last_reward*smoothstep(.4,1.0,age)),GOLD])
		else:
			rows.append(["plus","보충금","+%d"%int(g.run.last_reward*smoothstep(.4,1.0,age)),GOLD])
			rows.append(["crown","군기","퇴각" if g.run.retreat else "%d / 3"%int(g.run.state.morale),RED])
	if win and g.run.mark:
		bonus = [["",true]] # the rank has the first and the tallest row
	var ranked = not bonus.is_empty()
	var notes = bonus
	if g.run.active and win and g.run.job.get("goal"):
		var side = g.run.company.GOALS[g.run.job.goal]
		notes.append(["추가 목표  %s%s"%[side[0],"  +%d"%side[1] if g.run.goal_met else "  실패"],g.run.goal_met])
	for e in g.run.company.fled if g.run.active and win else []:
		notes.append(["%s  도주  ·  숙적"%g.roster[e.id].name,false])
	if g.run.active and win or g.run.notes and g.run.ended>=0:
		notes += g.run.notes
	var wide = 566.0/rows.size()
	for i in rows.size():
		var late = smoothstep(.2+i*.08,.42+i*.08,age)
		var box = Rect2(560+i*wide+(1-late)*50,200,wide-8,78)
		if late>0:
			slot(box,EDGE,Color("12151d"))
			if rows[i][0]=="plus":
				draw_texture_rect_region(menu.road.MARK,Rect2(box.position+Vector2(10,15),Vector2(48,48)),Rect2(144,0,24,24))
			else:
				glyph(rows[i][0],box.position+Vector2(14,18),Color.WHITE,3)
			var room = box.size.x-68
			royal(rows[i][1],box.position.x+64,box.position.y+29,17,DIM,room,HORIZONTAL_ALIGNMENT_LEFT)
			write(rows[i][2],box.position.x+66,box.position.y+62,fit(rows[i][2],room-4,27),rows[i][3])
	for k in least(notes.size(),4):
		var late = smoothstep(.45+k*.12,.65+k*.12,age)
		if late>0:
			var y = (286+k*40+(26 if k else 0)) if ranked else 292+k*42
			var tall_ = 62 if ranked and k==0 else 36
			draw_rect(Rect2(560,y,558,tall_),Color(1,.95,.8,.045))
			if not (ranked and k==0):
				gem(Vector2(584,y+18),int(lerpf(22,13,late)),GOLD,notes[k][1])
			var line = shortened(notes[k][0],490)
			if ranked and k==0:
				award("RANK",666,y+50,56,200,GOLD)
				award(g.run.mark,806,y+49,lerpf(80,58,late),90,WAX[g.run.mark].lightened(.45))
				if g.run.active and g.run.prize:
					royal("+%d 금화"%g.run.prize,870,y+42,24,PALE,230,HORIZONTAL_ALIGNMENT_LEFT)
			else:
				write(line,610,y+26,fit(line,490,20),PALE if notes[k][1] else DIM)
	var w = minf(62,558.0/mine.size())
	for i in mine.size():
		var late = smoothstep(.3+i*.04,.5+i*.04,age)
		if late<=0:
			continue
		var box = Rect2(560+i*w,482+(1-late)*14,w-5,w-5)
		face(mine[i],box,GOLD if mine[i]==ace and ace.kills else (BLUE if mine[i].hp>0 or mine[i].safe else RED))
		if mine[i].hp<=0:
			if mine[i].safe:
				draw_rect(box.grow(-3),Color(BLUE,.17))
				glyph("plus",box.position+Vector2(2,2),BLUE,1)
			else:
				draw_rect(box.grow(-3),Color(.3,.03,.02,.62))
		if mine[i].kills:
			outlined(mine[i].kills,box.position.x,box.end.y-3,20,GOLD,box.size.x-4,HORIZONTAL_ALIGNMENT_RIGHT)
	var next = "진영 선택" if g.run.faction>=0 else "다른 전장"
	if g.run.trial>=0 and g.run.lobby()!="factions":
		next = "요새 방어" if g.run.siege.on else ("역사 전투" if g.run.sagas.now() else "시련의 장")
	if g.run.active:
		next = ("원정 완수" if g.run.state.cleared>=g.run.front.last() else "전리품") if win else ("원정 지도" if g.run.retreat else "다시 도전")
	var b = metal(result_button(0))
	royal(next,b.position.x,b.position.y+53,28,INKED,b.size.x)
	b = knob(result_button(1))
	royal("야영지",b.position.x,b.position.y+52,24,PALE,b.size.x)

# ---- touch; true when the HUD used the tap
func hit(r,p,pad=4): return r.grow(pad).has_point(p)

func press(p):
	if horse_shown() and horse_box().grow(5).has_point(p):
		g.steeds.aimed = not g.steeds.aimed
		return true
	if ward_key.has_point(p) and can_seek():
		g.run.lords.preview()
		return true
	if hit(mission(),p):
		g.run.screen = "pause"
		return true
	for i in 3:
		if Rect2(top_button(i).position-Vector2(2,8),Vector2(80,78)).has_point(p):
			if i==0 and not g.can_deploy():
				g.run.screen = "log"
			elif i==0:
				g.choose(0)
			elif i==1:
				g.speed = g.speed%3+1
				g.run.save()
			else:
				g.auto = not g.auto
				if not g.auto:g.run.aims.clear_priority()
				if g.phase=="ready":
					g.clear_selection()
			return true
	if not g.can_deploy() and Rect2(top_button(-1).position-Vector2(2,8),Vector2(80,78)).has_point(p):
		g.show_threat = not g.show_threat
		return true
	var who = g.inspect if g.inspect else g.current
	if not who.evil and who.hp>0 and auto_chip().grow_individual(10,18,8,6).has_point(p):
		g.entrust(who)
		return true
	if g.can_deploy() and hit(leader_button(),p,0):
		g.open_stage(g.commander,true)
		return true
	if g.phase in ["might","dare","shield"]:
		if g.elapsed>(.22 if g.phase=="shield" else .38) or g.phase=="might" and g.result.seen:
			for i in 2:
				if hit(might_button(i),p):
					g.answer(i==0)
					return true
		return stage().has_point(p)
	if hit(card(),p,0):
		back = ""
		sheet = g.inspect if g.inspect else g.current
		g.run.screen = "sheet"
		return true
	if g.run.aims.commandable():
		if focus_key().has_point(p):
			g.run.aims.target_button()
			return true
		if p.y<T+74:
			for entry in order():
				if hit(entry.rect,p,2):g.run.aims.signal_foe(entry.unit)
			return true
	if not playable():
		return hit(card(),p) or hit(mission(),p)
	for e in order():
		if hit(e.rect,p,2):
			g.select_unit(e.unit)
			return true
	if mode() and stage().has_point(p):
		if back_button().grow(6).has_point(p):
			go_back()
			return true
		if mode()=="list":
			for i in entries().size():
				if hit(cell(i),p,2):
					if tray:
						pick_item(entries()[i])
					else:
						open_page(entries()[i])
					return true
			return true
		if g.spell:
			for i in 2:
				if hit(dice_button(i),p):
					g.dicing = clampi(g.dicing+i*2-1,1,mini(4,maxi(1,int(g.current.will))))
					g.sound(preload("res://ui_select.wav"),-12)
					return true
		if hit(confirm_box(),p):
			confirm()
		return true
	for i in keys() if not mode() else []:
		if hit(action(i),p,1):
			act(i)
			return true
	if hit(wait_button(),p,1):
		if g.memo:
			g.take_back()
		elif not g.hold_off():
			g.note("대기 불가")
		return true
	if hit(end_button(),p,3):
		g.next_turn()
		return true
	if mode()=="list": # a touch on the field closes the list
		book = ""
		tray = false
		return true
	if not g.inspect and g.can_march() and hit(march_box(),p,3):
		g.march()
		return true
	if (g.target or g.focus!=g.ZERO) and hit(forecast(),p):
		g.confirm()
		return true
	return hit(card(),p) or hit(mission(),p) or hit(dock(),p,0)

func open_page(id):
	g.sound(preload("res://ui_select.wav"),-10)
	if book=="deeds":
		deed = id
		return
	var from_powers = book=="powers"
	book = ""
	g.clear_selection()
	if from_powers:
		g.current.skill = id
		g.arting = true
		var marks = g.arts.cells(g.current).keys()
		if marks.size()==1:
			g.focus = marks[0]
		return
	g.spell = id
	g.dicing = mini(2,maxi(1,int(g.current.will)))
	var open = g.magic.cells(g.current,id).keys()
	if open.size()==1:
		g.focus = open[0]

# One step back: from the aimed action to its list, from the list to the action buttons.
func go_back():
	g.sound(preload("res://ui_select.wav"),-14)
	if mode()=="list":
		book = ""
		tray = false
	elif deed:
		deed = ""
	else:
		var from = "powers" if g.arting and g.current.powers.size()>1 else "magic" if g.spell else ("items" if g.using else "")
		g.clear_selection()
		book = from if from in ["magic","powers"] else ""
		tray = from=="items"

func confirm():
	if g.spell:
		g.use_spell(g.focus)
	elif g.using:
		if g.focus in g.supplies.cells(g.current,g.using):
			g.use_item(g.focus)
	elif g.arting:
		if g.focus in g.arts.cells(g.current):
			g.use_art(g.focus)
	else:
		perform()

func perform():
	if deed=="own":
		if g.feat_ready(g.current):
			book = ""
			deed = ""
			g.use_feat()
	elif deed=="epic":
		if g.feats.can(g.current):
			book = ""
			deed = ""
			g.feats.perform(g.current)
	elif deed=="cry":
		if g.cries.can(g.current):
			book = ""
			deed = ""
			g.cries.raise(g.current)
	elif g.deeds.can(g.current,deed):
		var id = deed
		book = ""
		deed = ""
		g.deeds.perform(g.current,id)

func pick_item(id):
	g.clear_selection()
	if g.ap<g.supplies.fee():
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
		if mode():
			go_back()
		elif g.target or g.focus!=g.ZERO or g.using or g.arting or g.spell:
			g.cancel_order()
		else:
			g.run.screen = "pause"
	elif g.phase in ["might","dare","shield"]:
		if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			g.answer(code!=KEY_SPACE)
	elif not playable():
		return
	elif code>=KEY_1 and code<=KEY_6:
		act(code-KEY_1)
	elif code in [KEY_ENTER,KEY_KP_ENTER] and mode()=="aim":
		confirm()
	elif code==KEY_W:
		g.hold_off()
	elif code in [KEY_ENTER,KEY_KP_ENTER] and (g.target or g.focus!=g.ZERO):
		g.confirm()
	elif code==KEY_SPACE:
		g.next_turn()
	elif code in [KEY_Z,KEY_BACKSPACE]:
		g.take_back()

func act(i):
	if not g.run.lessons.shown(i):
		g.note("%d승 후 열림"%g.run.lessons.NEED[g.run.lessons.KEY[i]])
		return
	g.run.lessons.tried(i)
	var was_book = book
	var was_deed = deed
	book = ""
	deed = ""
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
		if g.current.powers.size()>1 and was_book!="powers" and not g.arting:
			g.clear_selection()
			book = "powers"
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
	elif i<3 and g.ap<(g.arts.WATCH if i==2 and g.current.bow else COST[i]):
		g.note("행동점 부족")
	elif i==1:
		if g.target:
			g.confirm()
		else:
			g.clear_selection()
			g.intent = 1
			g.note(HINT_FIGHT)
	elif i==2 and g.current.bow:
		if g.current.bound:
			return
		g.current.watch = true
		g.note("경계 사격")
		g.foley.play("draw",-3)
		g.next_turn()
	elif i==2:
		g.current.guard = true
		g.note("방패 태세" if RULES.bears(g.current) else "방어 태세")
		g.next_turn()
	elif i==4:
		if not g.current.hero:
			g.note("영웅 전용")
		elif was_book=="deeds":
			if was_deed:
				deed = was_deed
				book = "deeds"
				perform()
		else:
			g.clear_selection() if not g.target else null
			book = "deeds"
	elif not g.current.spells:
		return
	elif was_book!="magic":
		g.clear_selection()
		book = "magic"
