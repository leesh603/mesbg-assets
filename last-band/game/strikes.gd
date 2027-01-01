extends RefCounted
# Weapon effects, impact feel and body motion. Drawing only; the battle clock decides when.
# strikes.png comes from last-band/strikes.py: 8 frames of 128px per row.
const SHEET = preload("res://strikes.png")
const CELL = 128.0
enum {STEEL,GOLD,FIRE,RUST,CLEAVE,CLAW,BITE,LANCE,SPEAR,SMASH,SPARK,BLOOD,CLANG,FALL,NOVA}
const CHECK = -2
const IGNITE = -1 # Generated at the torch tip, outside the painted slash atlas.
const STEP = 0.034 # seconds per frame
const FANGS = ["claws","talons","none","various",""]

# Impact effects by weapon and fighting style. Sprite art is stored per fighter.
const KITS = {
	"wolf":BITE,"spider":BITE,"hare":SMASH,"boar":SMASH,"goat":SMASH,"cart":LANCE,"wargRider":CLAW,"bear":CLAW,"eagle":CLAW,"bat":CLAW,
	"wyvern":CLAW,"dragon":CLAW,"water":CLAW,"troll":SMASH,"giant":SMASH,"mammoth":SMASH,"oak":SMASH,"firelord":FIRE,"mace":SMASH,
	"knight":LANCE,"lancer":LANCE,"marshal":LANCE,"spear":SPEAR,"footpike":SPEAR,"orcPike":SPEAR,"orcSpear":SPEAR,"greenSpear":SPEAR,"sunSpear":SPEAR,
	"axe":CLEAVE,"dwarf":CLEAVE,"hill":CLEAVE,"brute":CLEAVE,"gold":GOLD,"king":GOLD,"prince":GOLD,"highKing":GOLD
}

# Which blow this fighter lands. Sprite units match the weapon they are drawn with.
static func close_weapon(u):
	return u.get("weapon","") in ["bow","crossbow","blowpipe"]

static func style(u):
	if u.get("javelin",false):return SPEAR
	if close_weapon(u):return CHECK
	match u.id:
		"warg_rider": return RUST
		"rohan_rider","imrahil": return SPEAR if u.id=="rohan_rider" else STEEL
		"witchking_foot_mace","witchking_foot": return FIRE
		"uruk_sapper": return IGNITE
		"glorfindel_foot","glorfindel_mounted","theoden_foot","eomer","eomer_foot": return GOLD
		"saruman": return NOVA
	if u.get("kit","") in KITS:
		return KITS[u.kit]
	if u.weapon=="bite" or "warg" in u.id or "wolf" in u.id or u.id=="carcharoth":
		return BITE if u.weapon!="spear" else CLAW
	if u.weapon in FANGS and (u.role in ["monster","beast"] or "monster" in u.traits):
		return CLAW
	if u.weapon in ["club","mace","hammer","mattock","bomb","drum"]:
		return SMASH
	if u.weapon in ["spear","spear_shield","lance","pike","pitchfork"]:
		return LANCE if "mounted" in u.traits else SPEAR
	if u.weapon in ["twohanded","axe","cleaver","glaive"]:
		return CLEAVE
	if u.weapon=="staff":
		return SMASH
	if u.evil:
		return RUST
	return GOLD if u.hero else STEEL

static func heavy(u):
	return u.mm>=50 or style(u) in [SMASH,CLEAVE]

# Basket centres measured in the unflipped 160x120 cells, relative to the feet.
const TORCH = [
	Vector2(35,-61),Vector2(27,-57),Vector2(50,-14),Vector2(-30,-66),Vector2(27,-47),
	Vector2(1,-67),Vector2(42,-23),Vector2(28,-65),Vector2(-15,-78),Vector2(35,-10)
]

static func embers(on,pose,clock,tint):
	var flame = TORCH[pose]
	var tick = floori(clock*16)
	for i in 3:
		var age = (tick+i*4)%12
		var drift = -age*.65 if pose in [1,7] else sin(age*.65+i)*2
		var at = flame+Vector2(roundf(drift)+i*3-3,-age-2)
		var ink = Color("fff296").lerp(Color("ec491a"),age/11.0)
		on.draw_rect(Rect2(at,Vector2.ONE*(2 if age<6 else 1)),ink*tint)

static func frame(g,row,index,at,turn=0.0,flip=1,size=1.0,tint=Color.WHITE):
	if index<0 or index>7:
		return
	# Compose with the actor transform used by the gallery's enlarged view.
	g.draw_set_transform_matrix(g.base*Transform2D(turn,Vector2(size,size*flip),0,at))
	g.draw_texture_rect_region(SHEET,Rect2(-CELL/2,-CELL/2,CELL,CELL),Rect2(index*CELL,row*CELL,CELL,CELL),tint)
	g.draw_set_transform_matrix(g.base)

# The swing itself, timed so its widest frame sits on contact and is held there by hit stop.
static func swing(g,src,dst,t,row,big,base_mm):
	var dir = src.direction_to(dst)
	var flip = 1 if dir.x>=0 else -1
	var size = 1.35 if big else 1.0
	var at = src.lerp(dst,.55)
	var start = g.CONTACT-STEP*2.4
	match row:
		CHECK:
			# Two trails close on the stock. Only landed() emits impact sparks.
			var p = (t-g.CONTACT+.118)/.152
			if p<0 or p>=1:return
			for j in [-1,1]:
				var tip = src.lerp(dst,.28+.53*p)+dir.orthogonal()*j*(14-8*p)
				var tail = tip-dir*(15+7*j)*sin(PI*p)
				g.pixel_streak(tail,tip,Color(.87,.75,.51,.72*sin(PI*p)),3)
			return
		IGNITE:
			# The low torch plant scatters sparks at shin height, never an overhead cut.
			var age = (t-g.CONTACT+.025)/.23
			if age<0 or age>=1:
				return
			var tip = src.lerp(dst,.19)+TORCH[2]*Vector2(flip,1)+Vector2(0,39)
			for i in 13:
				var speed = 9.0+float((i*17)%29)
				var lift = 12.0+float((i*13)%24)
				var p = tip+Vector2(flip*speed*age,age*(age*21-lift))
				var spark_size = 3 if age<.5 else 1
				var ink = Color("fff3b8").lerp(Color("fb5118"),age)
				g.draw_rect(Rect2(p.round(),Vector2.ONE*spark_size),Color(ink,1-age*age))
			return
		CLAW,BITE:
			at = dst
			start = g.CONTACT-STEP*1.8
			frame(g,row,int(floor((t-start)/STEP)),at,0.0 if flip>0 else PI,flip,size)
			return
		SMASH:
			frame(g,row,int(floor((t-g.CONTACT+.01)/(STEP*1.25))),dst,0,1,size)
			return
		NOVA:
			frame(g,row,int(floor((t-g.CONTACT+.01)/(STEP*1.3))),dst,0,1,size*.85)
			return
		SPEAR,LANCE:
			at = dst-dir*(30 if row==LANCE or base_mm>=40 else 42)*size-Vector2(0,8 if base_mm>=40 else 0)
	frame(g,row,int(floor((t-start)/STEP)),at,dir.angle(),flip,size)

static func breath(u):
	return u.shootRange>0 and u.mm>=60 and u.weapon in FANGS

# Turn the facets a quarter turn at a time to preserve the pixel grid.
const ROCK = [
	"000111100", "001444310", "014433321", "143332321", "133233221",
	"012322210", "012222110", "001111000"
]
const STONE = [Color.TRANSPARENT, Color("181921"), Color("504850"), Color("897d73"), Color("dac9a8")]

static func stone(g,center,large,flight):
	var turn = int(flight*4)%4
	var pixel = 2 if large else 1
	for y in ROCK.size():
		for x in ROCK[y].length():
			var shade = ROCK[y].unicode_at(x)-48
			if shade==0:continue
			var offset = Vector2(x-4,y-4)
			for i in turn:offset = offset.orthogonal()
			g.draw_rect(Rect2(center+offset*pixel,Vector2.ONE*pixel),STONE[shade])

# Dragon fire: a widening jet of square embers.
static func fire(g,src,dst,t):
	var dir = src.direction_to(dst)
	var far = src.distance_to(dst)+18
	for i in 74:
		var born = .16+.30*(i%37)/37.0
		var k = (t-born)/.24
		if k<0 or k>1:
			continue
		var side = (fposmod(sin(i*78.233)*43758.5,2.0)-1.0)*(5+26*k)
		var p = src+dir*far*k+dir.orthogonal()*side-Vector2(0,14*k*k)
		var size = int(5+11*sin(PI*minf(1,k+.15)))
		var c = [Color("fff3b8"),Color("ffc24a"),Color("ff7a26"),Color("c23416"),Color("4a2420")][clampi(int(k*5+(i%3)*.4),0,4)]
		g.draw_rect(Rect2((p/2).round()*2-Vector2.ONE*(size>>1),Vector2.ONE*size),Color(c,1-.55*k*k))

# A blow caught on the shield: a hard ring of light at its rim, and sparks thrown back at the striker.
static func turned(g,at,face,age):
	var t = age/.34
	if t<0 or t>1:
		return
	var c = at+Vector2(face*15,-34)
	var far = 10+34*(1-pow(1-t,3))
	for i in 11:
		var a = (i-5)*.26
		var p = c+Vector2(cos(a)*face,sin(a))*far
		var w = 5 if absi(i-5)<3 else 3
		g.draw_rect(Rect2((p/2).round()*2-Vector2.ONE*w/2,Vector2.ONE*w),Color(Color("fff6d8") if t<.35 else Color("8fd6ea"),1-t))
	for i in 12:
		var v = Vector2(face*(90+(i*37)%80),-70+(i*53)%130)
		var p = c+v*age*1.6+Vector2(0,190*age*age)
		g.draw_rect(Rect2((p/2).round()*2,Vector2(4,4) if i%3 else Vector2(6,4)),Color(Color("ffd873") if i%2 else Color("fff6d8"),1-t))

# After contact: sparks, blood or a shield clang, plus dust when a body drops.
static func landed(g,at,victim,from,age,res,blunt):
	var k = int(age/STEP)
	var flip = 1 if at.x>=from.x else -1
	if res.missed:
		return
	if res.damage:
		var size = 1.0+.2*mini(res.damage-1,2)+(.2 if victim.hp<=0 else 0.0)
		# Glaring for an instant, then thin enough to see who was hit.
		var glare = Color(1,1,1,lerpf(1.0,.34,smoothstep(.05,.16,age)))
		frame(g,BLOOD,k,at,from.angle_to_point(at),flip,size,Color(1,1,1,lerpf(1.0,.7,smoothstep(.05,.2,age))))
		if victim.hp<=0 or blunt:
			frame(g,SPARK,k,at,.4,1,size*lerpf(1.0,.8,smoothstep(.04,.14,age)),glare)
	else:
		frame(g,CLANG if victim.guard or res.counter else SPARK,k,at,0.0 if flip>0 else PI,flip,.9)

# Speed lines behind whoever is struck, chips of what he wore, and a ring of dust under a heavy blow.
static func force(g,at,floor_at,victim,age,res,big,mass):
	if res.missed:
		return
	var dir = victim.push
	var side_ = dir.orthogonal()
	var strong = res.damage>1 or victim.hp<=0 or big
	if res.damage and strong and age<.2:
		var k = age/.2
		for i in 9:
			var off = side_*((i-4)*9.0+((i*37)%7))
			var from = at+off+dir*(16+90*k+(i*23)%19)
			var long = (30+(i*31)%34)*(1-k)
			g.pixel_streak(from,from+dir*long,Color(Color("fff6d8") if i%3 else Color("ffcf7a"),.85*(1-k)),3 if i%2 else 2)
	if age<.55:
		var hard = victim.d>=5
		var n = (13 if victim.hp<=0 else 8) if res.damage else 5
		for i in n:
			var v = dir*(70+(i*61)%130)+side_*(((i*47)%120)-60)+Vector2(0,-120-(i*29)%90)
			var p = at+v*age+Vector2(0,430*age*age)
			if p.y>floor_at.y+6:
				p.y = floor_at.y+6-(i%3)
			var c = [Color("e8eef5"),Color("8d99ac"),Color("4d5563")][i%3] if hard else [Color("a26b3e"),Color("6b4326"),Color("cf9759")][i%3]
			var s = 4 if i%4 else 6
			g.draw_rect(Rect2((p/2).round()*2,Vector2(s,s-2 if int(age*30+i)%2 else s)),Color(c,1-smoothstep(.38,.55,age)))
	if big and res.damage and not res.ranged and age<.42:
		var k = age/.42
		var wide = (34 if mass<60 else 62)+(64 if mass<60 else 110)*(1-pow(1-k,3))
		for i in 26:
			var a = TAU*i/26+.13*(i%3)
			var p = floor_at+Vector2(cos(a),sin(a)*.42)*wide-Vector2(0,(6+(i*13)%11)*sin(PI*k))
			var s = 8 if i%3 else 5
			g.draw_rect(Rect2((p/2).round()*2-Vector2.ONE*s/2,Vector2.ONE*s*(1-.4*k)),Color(Color("cbb68e") if i%2 else Color("8f7c5c"),.8*(1-k)))

# Seconds the whole scene holds on contact, and how hard the ground jumps.
static func stop(res,victim,big,mass=25):
	if res.missed:
		return 0.0
	if not res.damage:
		return .055 if big else .04
	return minf(.080,.050+.010*mini(res.damage-1,2)+(.015 if big or mass>=60 else 0.0)+(.015 if victim.hp<=0 else 0.0))

static func quake(res,victim,big):
	if res.missed:
		return 0.0
	if not res.damage:
		return 2.0
	return 4.0+2.0*mini(res.damage-1,2)+(4.0 if victim.hp<=0 else 0.0)+(5.0 if big else 0.0)

# Damage number: snaps in large, settles, then lifts.
static func number(g,text,at,age,color,strong):
	var size = int(lerpf(46 if strong else 36,30 if strong else 24,smoothstep(0,.11,age)))
	var y = at.y-30-26*smoothstep(.12,.6,age)
	var fade = 1-smoothstep(.45,.62,age)
	g.draw_string_outline(g.FONT,Vector2(at.x-80,y),text,HORIZONTAL_ALIGNMENT_CENTER,160,size,8,Color(.05,.03,.02,.95*fade))
	g.draw_string(g.FONT,Vector2(at.x-80,y),text,HORIZONTAL_ALIGNMENT_CENTER,160,size,Color(color,fade))
