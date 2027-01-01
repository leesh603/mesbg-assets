extends RefCounted
# The places the road leads through, as pictures behind its stops, with the player's own band standing in them.
# Painted by vistas.py at 640x288; here come the things that move: flames, sparks, snow, mist, light on water.
const FIRES = preload("res://tiles.png") # the flames are its last row, four frames of 80x88
const FEET = 652.0 # where the band stands
# Single events in the order of tales.gd; the parts of the longer stories below.
const EVENTS = ["wood","stones","road","peak","wood","camp","ruin","road","wood","wood","ruin","wood","hall","wood","shore","ruin","wood","camp","camp","camp",
	"hall","camp","wood","camp","plain","ruin","peak","stones","peak","hall","plain","ruin","wood","peak","wood","camp","hall","peak","ruin","wood",
	"plain","road","camp","road","ruin","camp","hall","camp","peak","shore"]
const TALES = {"smeagol":["camp","hall","peak"],"moria":["peak","hall","hall"],"dead":["stones","peak","shore"],"rohan":["road","plain","plain"],"ents":["wood","wood","wood"],"ithilien":["camp","wood","field"],
	"mountain":["camp","hall","peak"],"trolls":["wood","hall","camp"],"necromancer":["wood","ruin","ruin"],"luthien":["wood","hall","hall"],"gondolin":["shore","peak","plain"],"turin":["stones","shore","peak"],
	"ferryman":["shore"],"fireside":["camp"],"barrow":["stones"],"pedlar":["road"],"raven":["ruin"],"goblins":["hall"],"wyrm":["hoard"],"stone_face":["peak"],"star_lake":["camp"],"sentinel":["ruin"]}
# The land each act opens on, and one line for it.
const ACTS = [["hall","광산의 어둠이 발소리를 세다."],["tower","흰 손이 숲을 베어 용광로를 먹이다."],["field","해 없는 아침, 성벽 앞에 검은 깃발이 서다."],["gate","문이 열리다.  돌아갈 길은 세지 않다."],
	["wood","산 밑에서 천 개의 눈이 켜지다."],["peak","다섯 깃발이 한 골짜기에 모이다."],["hoard","금 더미가 숨을 쉬다."],["ruin","버려진 요새의 주인이 이름을 되찾다."],["fire","겨울밤, 북쪽 산이 불을 토하다."],
	["wood","굶주린 늑대가 숲을 가로지르다."],["stones","빛이 먼저 죽고, 별이 뒤를 따르다."],["peak","숨은 도시의 문을 누군가 가르쳐 주다."],["fire","하늘이 날개로 덮이다."],["gate","첫 어둠이 왕좌에서 일어서다."]]
const STOPS = {"rest":"camp","trade":"road"}
var m
var h
var g
var r

func tie(menu):
	m = menu
	h = m.h
	g = m.g
	r = m.r

func of(stop):
	if stop.has("tale") and stop.tale[0] in TALES:
		return TALES[stop.tale[0]][mini(int(stop.tale[1]),2)]
	if stop.kind=="event":
		return EVENTS[int(stop.get("event",0))%EVENTS.size()]
	return STOPS.get(stop.kind,"road")

func spark(k): return fposmod(sin(k*127.1+3.7)*43758.5,1.0)

func draw(name,shade=0.0):
	var wide = h.R-h.L
	var tall = h.B-h.T
	var k = maxf(wide/640.0,tall/288.0)
	var box = Rect2(640-320*k,h.B-288*k,640*k,288*k)
	h.draw_texture_rect(m.texture("res://vistas/%s.png"%name),box,false,Color(1-shade,1-shade,1-shade))
	var t = g.clock
	var at = func(x,y):return box.position+Vector2(x,y)*k
	match name:
		"camp":
			for i in 26:
				if sin(t*(1.1+spark(i)*2)+i*2.1)>.75: h.draw_rect(Rect2(at.call(int(spark(i+.3)*640),int(spark(i+.6)*96)),Vector2(k,k)),Color("eef2ff"))
			sparks(at.call(320,248),150,16)
		"field": sparks(at.call(320,280),wide*.9,26,.5)
		"gate","fire","tower":
			sparks(at.call(320,286),wide*.95,34,.7)
			if name!="tower": # ash
				for i in 40: h.draw_rect(Rect2(h.L+fposmod(spark(i)*wide-t*(12+16*spark(i+.4)),wide),h.T+fposmod(spark(i+.2)*tall+t*(20+22*spark(i+.7)),tall),4,3),Color(.62,.55,.54,.45))
		"hoard":
			for i in 40:
				if sin(t*2.1+i*2.7)>.7: h.draw_rect(Rect2(at.call(int(spark(i)*640),int(216+spark(i+.3)*70)),Vector2(k,k)*(2 if i%4==0 else 1)),Color("fffbe0"))
		"peak":
			for i in 70:
				var p = Vector2(fposmod(spark(i)*wide+t*(14+18*spark(i+.4))+sin(t*.8+i)*14,wide),fposmod(spark(i+.2)*tall+t*(34+40*spark(i+.7)),tall))
				h.draw_rect(Rect2(Vector2(h.L,h.T)+p,Vector2.ONE*(3+2*int(i%3==0))),Color(1,1,1,.75))
		"stones","ruin","wood":
			var tone = {"stones":Color(.72,.80,.76),"ruin":Color(.62,.46,.66),"wood":Color(.62,.86,.48)}[name]
			for i in 7:
				var x = fposmod(spark(i)*wide*1.4+t*(7+6*spark(i+.5)),wide*1.4)-wide*.2
				for q in 4: h.draw_rect(Rect2(h.L+x+q*26,at.call(0,206+i*9).y+q%2*6,190-q*30,9),Color(tone,.055))
			if name=="wood":
				for i in 18: h.draw_rect(Rect2(h.L+spark(i)*wide+sin(t*.6+i)*30,h.B-90-spark(i+.4)*330+cos(t*.5+i*2)*22,4,4),Color("e8f0a0",.35+.35*sin(t*2+i)))
		"shore":
			for i in 34:
				if sin(t*1.7+i*1.9)>.2: h.draw_rect(Rect2(at.call(int(150+spark(i)*330),int(168+spark(i+.3)*64)),Vector2((3+int(spark(i+.8)*7))*k,k)),Color("fff4d8",.55))
		"plain","road","dawn":
			for i in 16: h.draw_rect(Rect2(h.L+fposmod(spark(i)*wide+t*(22+20*spark(i+.4)),wide),h.B-40-spark(i+.6)*230+sin(t+i)*16,4,3),Color("fff0b0",.55))
		"hall":
			for x in [106,534]:
				h.draw_circle(at.call(x,160),(26+2*sin(t*9+x)+1.4*sin(t*17))*k,Color(1,.5,.15,.07))
				h.draw_circle(at.call(x,160),(14+1.6*sin(t*11+x))*k,Color(1,.6,.2,.10))
				fire(at.call(x,172),.52*k/2.5)
				sparks(at.call(x,150),24,5)

# Sparks going up from a fire.
func sparks(at,wide,n,power=1.0):
	for i in n:
		var life = fposmod(g.clock*(.22+.2*spark(i))+spark(i+.1),1.0)
		h.draw_rect(Rect2(at+Vector2((spark(i+.5)-.5)*wide+sin(g.clock*2+i)*12*life,-life*(150+spark(i+.9)*170)),Vector2.ONE*(4 if i%3 else 3)),Color(1,.45+.4*(1-life),.15,(1-life)*.85*power))

func fire(at,size=1.0):
	for i in 3: h.draw_circle(at+Vector2(0,-16),(58+i*46+5*sin(g.clock*(7+i*3)))*size,Color(1,.52,.18,.05))
	var frame = int(g.clock*8)%4
	h.draw_texture_rect_region(FIRES,Rect2(at-Vector2(60,96)*size,Vector2(120,132)*size),Rect2(frame*80,FIRES.get_height()-88,80,88))

# Those who take the field, heroes first. spots: [x, how far back]; the ones at the back are drawn first.
func band(spots,size=1.55,shift=0.0):
	var men = r.state.army.filter(func(u):return u.get("field",false))
	men.sort_custom(func(a,b):return g.roster[a.id].points>g.roster[b.id].points)
	var line = []
	for i in mini(men.size(),spots.size()):
		line.append([men[i],spots[i]])
	line.sort_custom(func(a,b):return a[1][1]>b[1][1])
	for e in line:
		var at = Vector2(e[1][0]+shift,FEET-e[1][1]-absf(sin(g.clock*9+e[1][0]))*4*minf(1,absf(shift)/60)) # a step in it while they come
		var k = size*(1-e[1][1]*.0022)
		h.draw_set_transform(at,0,Vector2(1,.26))
		h.draw_circle(Vector2.ZERO,38*k/1.55*(1.5 if g.mounted(g.SHOWCASE.find(e[0].id)) else 1.0),Color(0,0,0,.42))
		h.draw_set_transform(Vector2.ZERO)
		m.stand(e[0].id,at,k,Rect2(at-Vector2(150,240),Vector2(300,250)),false,r.depot.appearance(e[0]),Color.WHITE,m.JAVELIN.active(e[0]))
