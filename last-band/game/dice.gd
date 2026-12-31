extends RefCounted
# Dice that are seen: a die for every people, small throws over a fighter's head, and the great throw that holds everything up.
# Painted by dice.py. The numbers are always thrown by the rules first; what is shown here is what was thrown.
const SHEET = preload("res://dice.png")
const CELL = 34
const FLIGHT = .36 # until a small throw lies still
const STAY = 1.35
const FALL = 1.05 # until the great one does
const HOLD = 2.5
var g
var peoples = []
var live = [] # over the heads: {unit,at,list,need,word,won,add,row}
var knock = -9.0
var quiet = true # until a battle takes them up; the online duel throws by the same rules and shows its own report

func setup(game):
	g = game
	quiet = false
	peoples = JSON.parse_string(FileAccess.get_file_as_string("res://dice.json"))

func row_of(people): return maxi(0,peoples.find(people))
func of(u): return u.get("faction","original") if u else "original"

# spin: how many turns it has made, or -1 when it lies still.
func face(on,rect,people,value,spin=-1,tint=Color.WHITE):
	var col = clampi(value,1,6)-1
	if spin>=0:
		col = [6,int(spin*5)%6,7,int(spin*3+2)%6][int(spin)%4]
	on.draw_texture_rect_region(SHEET,rect,Rect2(col*CELL,row_of(people)*CELL,CELL,CELL),tint)

# ---- over a head. need: what one die, or all of them together with add, had to reach.
func cast(u,list,need,word,won,add=0):
	if quiet or not u or not list:
		return
	var row = live.filter(func(e):return is_same(e.unit,u) and g.clock-e.at<STAY).size()
	live.append({unit=u,at=g.clock,list=Array(list).slice(0,6),need=need,word=word,won=won,add=add,row=row})
	if g.clock-knock>.12:
		knock = g.clock
		g.sound(preload("res://dice_roll.wav"),-13)

# Two dice and his courage against ten. The same two throws as ever.
func courage(u,nerve):
	var a = randi_range(1,6)
	var b = randi_range(1,6)
	var won = a+b+nerve>=10
	cast(u,[a,b],10,"용기",won,nerve)
	return won

func paint(on):
	live = live.filter(func(e):return g.clock-e.at<STAY)
	for e in live:
		var age = g.clock-e.at
		var still = age>=FLIGHT
		var fade = 1-smoothstep(STAY-.25,STAY,age)
		var size = 34.0 if e.list.size()<3 else 26.0
		var wide = e.list.size()*(size+4)-4
		var top = g.pos(e.unit.cell)-Vector2(wide/2,g.height(e.unit)+58+e.row*62)
		for i in e.list.size():
			var late = clampf((age-i*.05)/FLIGHT,0,1)
			var hop = absf(cos(late*PI*1.5))*(1-late)*26
			var at = top+Vector2(i*(size+4)+(1-late)*-14,-hop)
			var alone = e.won if e.list.size()<2 or e.add or e.word=="용기" else e.list[i]>=e.need
			face(on,Rect2(at.round(),Vector2(size,size)),of(e.unit),e.list[i],-1 if still else age*30+i*1.7,Color(1,1,1,fade) if not still or alone else Color(.74,.70,.70,fade))
		if still:
			var text = "%s  %s"%[e.word,"성공" if e.won else "실패"]
			var tint = Color("a9e07f") if e.won else Color("f27b64")
			on.draw_string_outline(g.FONT,top+Vector2(wide/2-80,-8),text,HORIZONTAL_ALIGNMENT_CENTER,160,18,7,Color(.04,.03,.02,fade))
			on.draw_string(g.FONT,top+Vector2(wide/2-80,-8),text,HORIZONTAL_ALIGNMENT_CENTER,160,18,Color(tint,fade))

# ---- the great throw. t: seconds since it left the hand; c: where it comes to lie.
func great(h,c,size,people,value,t,won):
	var late = clampf(t/FALL,0,1)
	var still = t>=FALL
	var hop = absf(cos(pow(late,.8)*PI*2.5))*pow(1-late,1.3)*size*1.3
	var at = c+Vector2((1-late)*size*2.4,-hop)
	h.draw_set_transform(c+Vector2((1-late)*size*2.4,size*.56),0,Vector2(1,.22))
	h.draw_circle(Vector2.ZERO,size*(.62-.0012*hop),Color(0,0,0,.45))
	h.draw_set_transform(Vector2.ZERO)
	var tint = Color("a9e07f") if won else Color("f27b64")
	if still:
		var glow = maxf(0,1-(t-FALL)/.7)
		for i in 3:
			h.draw_circle(at,size*(.72+i*.22+.5*(1-glow)),Color(tint,(.10+.16*glow)/(i+1)))
	face(h,Rect2((at-Vector2(size,size)/2).round(),Vector2(size,size)),people,value,-1 if still else t*(26-14*late))
