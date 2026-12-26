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
const EDGE = Color("77664a")
const FILL = Color("15130fee")
const COST = [1,3,2]
const HINT_MOVE = "이동 위치 선택"
const HINT_FIGHT = "공격 대상 선택"
const PIPS = {1:[4],2:[0,8],3:[0,4,8],4:[0,2,6,8],5:[0,2,4,6,8],6:[0,2,3,5,6,8]}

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
func action(i): return Rect2(426+i*87,B-94,84,86)
func dock(): return Rect2(418,B-122,440,122)
func forecast(): return Rect2(862,B-112,maxf(236,minf(R-1108,300)),104)
func end_button(): return Rect2(R-170,B-94,160,86)

func order():
	# Living units in turn order; `round` marks the first unit of the next round.
	var out = []
	var width = 0.0
	for j in g.units.size():
		var i = (g.index+j)%g.units.size()
		var u = g.units[i]
		if u.hp<=0:
			continue
		var next = j>0 and i<g.index and out.all(func(e):return not e.round)
		var w = 60 if u==g.current else 50
		if width+w+4+(26 if next else 0)>top_button(0).position.x-mission().end.x-24:
			break
		out.append({unit=u,w=w,round=next})
		width += w+4+(26 if next else 0)
	var x = clampf(640-width/2,mission().end.x+12,maxf(mission().end.x+12,top_button(0).position.x-12-width))
	for e in out:
		if e.round:
			x += 26
		e.rect = Rect2(x,T+8,e.w,e.w)
		x += e.w+4
	return out

func playable():
	return g.phase=="ready" and not g.current.evil and not g.auto

# ---- drawing kit: everything sits on a 2px grid like the sprites
func write(text,x,y,size=20,color=PALE,width=0,align=HORIZONTAL_ALIGNMENT_CENTER):
	draw_string(FONT,Vector2(x,y),str(text),align if width else HORIZONTAL_ALIGNMENT_LEFT,width if width else -1,size,color)

func outlined(text,x,y,size,color,width=0,align=HORIZONTAL_ALIGNMENT_CENTER):
	draw_string_outline(FONT,Vector2(x,y),str(text),align if width else HORIZONTAL_ALIGNMENT_LEFT,width if width else -1,size,8,Color("0b0906e6"))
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

func gold_plate(r):
	plate(r,Color("ffe3a0"),Color("b9822f"))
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
	if u.token:
		draw_texture_rect_region(g.TOKENS,r.grow(-4),g.token_rect(u))
		return
	if u.art>=g.ORIGINAL.size():
		var head = g.region(u.art,0).position+g.FOOT-Vector2(0,g.height(u))
		var size = 56 if g.heavy(u.art) else 37
		if g.mounted(u.art):
			# Lances reach above the rider, so frame horse and rider instead of the top pixels.
			size = 72
			head = g.region(u.art,0).position+g.FOOT-Vector2(0,82)
		draw_texture_rect_region(g.sheet(u.art),r.grow(-4),Rect2(head-Vector2(size/2.0,1),Vector2.ONE*size))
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
	var shoot = a.bow and RULES.distance(b.cell,a.cell)>1
	var extra = int(not g.run.active and a.serial==0 and not g.support_used[0])
	g.size_up(a,b,g.route.back() if g.route else a.cell)
	var charge = not shoot and (a.charge or ("mounted" in a.traits and g.route.size()>=3)) and b.mm<=32 and not b.guard
	var win = RULES.chance(a,b,g.boost,extra,g.roster[g.team[0]].f,shoot,charge)
	var need = RULES.threshold_for(a,b,shoot,charge)
	var hurt = 0.0
	if not shoot and not b.guard:
		hurt = (1-win)*wound_odds(1,RULES.blows(b,a,false),(7-RULES.threshold_for(b,a,false,false))/6.0,a.t,RULES.ward(a))
	var hit = (7-need)/6.0
	if shoot and a.rank>=3 and not a.moved and not g.route:
		hit = 1.0-pow(1.0-hit,2)
	elif RULES.keen(a,b,shoot):
		hit = 1.0-pow(1.0-hit,2)
	return {win=win,kill=win*wound_odds(int(b.hp),int(a.a) if shoot else RULES.blows(a,b,charge),hit,b.t,RULES.ward(b)),hurt=hurt,shoot=shoot,charge=charge}

func percent(v): return "%d%%"%roundi(100*v)

# ---- drawing
func _draw():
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
	draw_cutin()
	draw_curtain()
	if g.outcome:
		draw_outcome()

# Opening: the task in one band, or the boss across the whole field.
func draw_curtain():
	if not g.run.active or g.outcome:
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
		var r = g.field.control(i,R)
		plate(r,EDGE,Color("100e09c7"))
		if i==1:
			write("%d%%"%roundi(g.field.magnification*100),r.position.x,r.position.y+41,21,GOLD,r.size.x)
		else:
			var c = r.get_center()
			draw_rect(Rect2(c-Vector2(13,2),Vector2(26,4)),PALE)
			if i==0:
				draw_rect(Rect2(c-Vector2(2,13),Vector2(4,26)),PALE)

func draw_order():
	for e in order():
		var u = e.unit
		var r = e.rect
		if e.round:
			var x = r.position.x-15
			draw_rect(Rect2(x-1,r.position.y+2,2,10),GOLD)
			draw_rect(Rect2(x-1,r.position.y+36,2,12),GOLD)
			outlined(g.cycle+1,x-13,r.position.y+31,20,GOLD,26)
		var active = u==g.current
		var marked = u==g.target or u==g.inspect
		face(u,r,GOLD if active else (PALE if marked else (Color("a34f41") if u.evil else Color("3f8494"))))
		bar(Rect2(r.position.x+4,r.end.y+4,r.size.x-8,5),u.hp,u.w,RED if u.evil else BLUE)
		if active:
			for j in 4:
				draw_rect(Rect2(r.get_center().x-8+j*2,r.end.y+12+j*2,16-j*4,2),GOLD)

func draw_corner():
	var m = mission()
	var left = g.units.filter(func(u):return u.hp>0 and u.evil).size()
	plate(m)
	var title = ["고갯길의 매복","성문 앞의 전투"][g.arena]
	if g.run.faction>=0:
		title = g.run.FACTIONS[g.run.faction].name+"  ·  섬멸전"
	if g.run.active:
		title = g.run.goal()
		left+=g.run.pending.size()
	write(title,m.position.x+14,m.position.y+27,fit(title,165,20),GOLD)
	for offset in [27,20]:
		draw_rect(Rect2(m.end.x-offset,m.position.y+13,4,14),DIM)
	write("%d라운드"%g.cycle,m.position.x+14,m.position.y+50,18,PALE)
	write("남은 적 %d"%left,m.position.x+14,m.position.y+50,18,RED,m.size.x-28,HORIZONTAL_ALIGNMENT_RIGHT)
	var sky = g.land.weather()
	if g.land.sky!="clear":
		var chip = Rect2(m.position.x,m.end.y+5,m.size.x,32)
		plate(chip,Color("4d5a66"))
		write(sky[0]+("  ·  "+sky[1] if sky[1] else ""),chip.position.x,chip.position.y+23,17,BLUE if sky[1] else DIM,chip.size.x)
	for i in 3:
		var r = top_button(i)
		var lit = [not g.support_used[0],g.speed>1,g.auto][i]
		plate(r,GOLD if lit and i else EDGE,Color("5a4120f2") if lit and i else FILL)
		write(["기록" if g.run.active else "지원","×%d"%g.speed,"자동"][i],r.position.x,r.position.y+(33 if i==0 and not g.run.active else 38),20,GOLD if lit else (DIM if i==0 and not g.run.active else PALE),r.size.x)
		if i==0:
			write("" if g.run.active else ("+1개" if lit else "사용함"),r.position.x,r.position.y+51,16,PALE if lit else DIM,r.size.x)

func draw_card():
	var u = g.inspect if g.inspect else g.current
	var r = card()
	var tint = RED if u.evil else BLUE
	if g.can_deploy():
		var b = leader_button()
		plate(b,GOLD,Color("3a2a16f2"))
		write("지휘관 변경",b.position.x,b.position.y+34,21,GOLD,b.size.x)
	plate(r)
	face(u,Rect2(r.position+Vector2(10,10),Vector2(84,84)),GOLD if u==g.current else tint)
	var x = r.position.x+106
	var w = r.end.x-14-x
	var side_text = "적군" if u.evil else "아군"
	var tag = span(side_text,16)
	var name_size = fit(u.name,w-tag-10,22)
	write(u.name,x,r.position.y+31,name_size,PALE)
	write(side_text,x,r.position.y+30,16,tint,w,HORIZONTAL_ALIGNMENT_RIGHT)
	var hp_text = "%d/%d"%[u.hp,u.w]
	var might = int(u.m)
	var hp_w = w-52-(might*18+10 if might else 0)
	bar(Rect2(x,r.position.y+45,hp_w,12),u.hp,u.w,tint)
	write(hp_text,x+hp_w+10,r.position.y+58,19,PALE)
	for j in might:
		gem(Vector2(r.end.x-20-j*18,r.position.y+51),8,GOLD)
	for j in mini(u.t,6):
		gem(Vector2(r.end.x-20-j*14,r.position.y+63),5,BLUE)
	if u.hero:
		for j in mini(u.will,6):
			gem(Vector2(r.end.x-20-(mini(u.t,6)+j)*14-4,r.position.y+63),5,WILL)
	var labels = ["결투","힘","방어","공격"]
	var values = [u.f,u.s,u.d,u.a]
	for j in 4:
		write(labels[j],x,r.position.y+87,18,DIM)
		x += span(labels[j],18)+4
		write(int(values[j]),x,r.position.y+88,21,PALE)
		x += 24 if j==1 else 22

func draw_actions():
	var ap = g.ap
	var after = ap
	var near = g.target!=null and g.cost_to(g.target)+3<=ap
	if near:
		after -= g.cost_to(g.target)+3
	elif g.focus!=g.ZERO:
		after -= g.spent[g.focus]
	var dock = dock()
	plate(dock)
	write("행동점",dock.position.x+16,dock.position.y+23,18,DIM)
	for j in g.current.budget:
		var spent = j>=after and j<ap
		gem(Vector2(dock.position.x+92+j*22,dock.position.y+17),12,GOLD if spent else GREEN,j<ap and (not spent or fmod(g.clock,.8)<.5))
	if after<ap:
		write("%d점 남음"%maxi(after,0),dock.position.x,dock.position.y+23,18,GOLD if after>=0 else RED,dock.size.x-16,HORIZONTAL_ALIGNMENT_RIGHT)
	var ready = g.feat_ready(g.current)
	for i in 5:
		var r = action(i)
		var on = [ap>=1,ap>=3,ap>=2,g.current.m>0,ready][i]
		var lit = [g.focus!=g.ZERO,near,false,g.boost,g.intent==4][i]
		plate(r,GOLD if lit else EDGE,Color("2a2015") if on else Color("15130f"))
		# 24px pixel icon at 2x, name, then what it costs
		var icon = 3 if i==1 and g.current.bow else (i+1 if i>=3 else i)
		if g.current.caster and g.current.bow and i==1:
			var center = r.get_center()-Vector2(0,15)
			g.FX.glow(self,center,21,BLUE)
			gem(center,15,BLUE,false)
			gem(center,6,PALE)
		else:
			draw_texture_rect_region(ACTIONS,Rect2(r.position+Vector2(18,5),Vector2(48,48)),Rect2(icon*24,0,24,24),Color.WHITE if on else Color(.42,.40,.40,.75))
		write(["이동",("마법" if g.current.caster else "사격") if g.current.bow else "공격","방어","위력","영웅"][i],r.position.x,r.position.y+68,18,(GOLD if lit else PALE) if on else Color("766d5e"),r.size.x)
		if i<3:
			cost(COST[i],r.get_center().x+(COST[i]-1)*8,r.position.y+76,GREEN if on else Color("6d6452"))
		elif i==4:
			if g.current.hero and g.current.feat and g.current.act.cost:
				cost(1,r.get_center().x,r.position.y+76,(GOLD if g.current.act.resource=="might" else WILL) if on else Color("6d6452"))
		elif on:
			cost(g.current.m,r.get_center().x+(g.current.m-1)*8,r.position.y+76,GOLD)
	var e = end_button()
	if ap==0 or not can_do_more():
		gold_plate(e)
	else:
		plate(e)
	write("차례",e.position.x,e.position.y+40,22,PALE,e.size.x)
	write("종료",e.position.x,e.position.y+68,22,PALE,e.size.x)

func can_do_more(): return g.ap>=2 or g.paths.size()>1

func draw_forecast():
	var r = forecast()
	if g.intent==4 and g.current.hero:
		draw_act(r)
		return
	if g.target:
		var price = g.cost_to(g.target)+3
		var o = odds()
		var ok = price<=g.ap
		plate(r,GOLD if ok else Color("7a3a30"))
		if not ok:
			write("시야 막힘" if g.hidden(g.target) else "사거리 밖",r.position.x,r.position.y+60,22,RED,r.size.x)
			return
		var third = (r.size.x-16)/3
		var tone = GREEN if o.win>=.6 else (GOLD if o.win>=.4 else RED)
		var cols = [["명중" if o.shoot else "승률",o.win,tone],["처치",o.kill,PALE],["피격",o.hurt,RED if o.hurt>.005 else DIM]]
		for k in 3:
			write(cols[k][0],r.position.x+8+k*third,r.position.y+26,16,DIM,third)
			write(percent(cols[k][1]),r.position.x+8+k*third,r.position.y+51,25,cols[k][2],third)
		confirm_bar(r,("마법" if g.current.caster else "사격") if o.shoot else ("돌진" if o.charge else "공격"),price)
		var tags = factors(o)
		if tags:
			var strip = Rect2(r.position.x,r.position.y-32,r.size.x,28)
			plate(strip,EDGE)
			write("  ·  ".join(tags),strip.position.x,strip.position.y+20,fit("  ·  ".join(tags),strip.size.x-16,16),GOLD,strip.size.x)
		var head = g.field.camera*(g.pos(g.target.cell)-Vector2(0,g.height(g.target)+12))
		outlined(percent(o.win),head.x-40,head.y,21,PALE,80)
	elif g.focus!=g.ZERO:
		plate(r,GOLD)
		write("%d칸%s"%[g.route.size(),"  ·  수풀" if g.focus in g.land.woods else ""],r.position.x,r.position.y+37,22,PALE,r.size.x)
		confirm_bar(r,"이동",g.spent[g.focus])
	elif g.timer>0:
		lines(g.message,r,GOLD)

# Position and nerve that change this duel.
func factors(o):
	var a = g.current
	var b = g.target
	var out = []
	if not o.shoot:
		if b.caught: out.append("포위")
		if a.caught: out.append("역포위")
		if a.backed: out.append("창 지원")
		if b.backed: out.append("적 창 지원")
		if a.tie: out.append("유대")
		if RULES.scared(a,b): out.append("공포")
	elif b.cover or b.veil>0:
		out.append("엄폐")
	return out

func draw_act(r):
	var act = g.current.act
	var on = g.feat_ready(g.current)
	r = Rect2(r.position-Vector2(0,58),r.size+Vector2(0,58))
	plate(r,GOLD if on else EDGE,Color("2a2015f5"))
	write(act.name,r.position.x+12,r.position.y+30,fit(act.name,r.size.x-24,21),GOLD)
	var y = r.position.y+55
	var line = ""
	for word in g.valor.describe(act).split("  ·  "):
		var next = word if not line else line+"  ·  "+word
		if line and span(next,16)>r.size.x-24:
			write(line,r.position.x+12,y,16,PALE)
			y += 21
			line = word
		else:
			line = next
	write(line,r.position.x+12,y,fit(line,r.size.x-24,16),PALE)
	var b = Rect2(Vector2(r.position.x+8,r.end.y-52),Vector2(r.size.x-16,44))
	if on:
		gold_plate(b)
		write("발동",b.position.x,b.position.y+30,21,Color("fff6df"),b.size.x)
	else:
		var why = "사용 완료" if not g.current.feat else (("위력 부족" if act.resource=="might" else "의지 부족") if not g.valor.can_act(g.current) else "대상 없음")
		plate(b)
		write(why,b.position.x,b.position.y+29,19,DIM,b.size.x)

func confirm_bar(r,text,price):
	var b = Rect2(r.position+Vector2(8,56),Vector2(r.size.x-16,r.size.y-64))
	gold_plate(b)
	var w = span(text,21)+12+price*16
	var x = b.get_center().x-w/2
	write(text,x,b.position.y+28,21,Color("fff6df"))
	cost(price,x+w-8,b.position.y+20,GREEN)

func lines(text,r,color):
	var rows = str(text).split("\n")
	for i in rows.size():
		outlined(rows[i],r.position.x,r.get_center().y+8+(i-(rows.size()-1)*.5)*27,20,color,r.size.x)

func draw_events():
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
		var roll = int(g.clock*18)
		die(Rect2(r.position+Vector2(100,28),Vector2(44,44)),res.left if done else roll%6+1,not done or won,RED if a.evil else BLUE)
		if res.ranged:
			write("%d+"%res.need,r.end.x-146,r.position.y+60,24,PALE,48)
		else:
			die(Rect2(Vector2(r.end.x-144,r.position.y+28),Vector2(44,44)),res.right if done else (roll+3)%6+1,not done or not won,RED if b.evil else BLUE)
		if done:
			var hit = int(res.damage)
			write(res.verb,r.position.x+146,r.position.y+45,20,GOLD,144)
			write("피해 %d"%hit if hit else "피해 없음",r.position.x+146,r.position.y+73,20,RED if hit else DIM,144)
		else:
			write(("마법" if g.current.caster else "사격") if res.ranged else "결투",r.position.x+146,r.position.y+58,22,PALE,144)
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
	if g.run.active and win:
		var rows = []
		if g.run.job.get("goal"):
			var side = g.run.company.GOALS[g.run.job.goal]
			rows.append([("추가 목표  %s  +%d"%[side[0],side[1]]) if g.run.goal_met else "추가 목표 실패  %s"%side[0],GOLD if g.run.goal_met else DIM])
		for e in g.run.company.fled:
			rows.append(["%s  도주  ·  숙적"%g.roster[e.id].name,RED])
		for n in g.run.notes:
			rows.append([n[0],GOLD if n[1] else RED])
		for k in mini(rows.size(),4):
			outlined(rows[k][0],r.position.x,r.end.y+34+k*28,19,rows[k][1],r.size.x)
	var w = 42.0
	for i in mini(mine.size(),12):
		var box = Rect2(640-mini(mine.size(),12)*w/2+i*w,r.position.y+134,w-4,w-4)
		face(mine[i],box,BLUE if mine[i].hp>0 else RED)
		if mine[i].hp<=0:
			draw_rect(box.grow(-2),Color(.35,.04,.02,.55))
	gold_plate(Rect2(392,366,235,76))
	plate(Rect2(652,366,235,76))
	var next = "진영 선택" if g.run.faction>=0 else "다른 전장"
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
				g.speed = 3 if g.speed==1 else 1
				g.run.save()
			else:
				g.auto = not g.auto
				if g.phase=="ready":
					g.clear_selection()
			return true
	if g.can_deploy() and hit(leader_button(),p,0):
		g.open_stage(g.commander,true)
		return true
	if hit(Rect2(card().position,Vector2(100,104)),p):
		var unit = g.inspect if g.inspect else g.current
		if not unit.token:
			g.open_stage(unit.art,false)
		return true
	if not playable():
		return hit(card(),p) or hit(mission(),p)
	for e in order():
		if hit(e.rect,p,2):
			g.select_unit(e.unit)
			return true
	for i in 5:
		if hit(action(i),p,1):
			act(i)
			return true
	if hit(end_button(),p):
		g.next_turn()
		return true
	if g.intent==4 and hit(Rect2(forecast().position-Vector2(0,58),forecast().size+Vector2(0,58)),p):
		if g.feat_ready(g.current):
			act(4)
		return true
	if (g.target or g.focus!=g.ZERO) and hit(forecast(),p):
		g.confirm()
		return true
	return hit(card(),p) or hit(mission(),p) or hit(dock(),p,0)

func act(i):
	if i<3 and g.ap<COST[i]:
		g.note("행동점 부족")
	elif i==0:
		if g.focus!=g.ZERO:
			g.confirm()
		else:
			g.clear_selection()
			g.intent = 0
			g.note(HINT_MOVE)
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
		elif g.intent==4 and g.feat_ready(g.current):
			g.intent = -1
			g.use_feat()
		else:
			g.intent = -1 if g.intent==4 else 4
	elif g.current.m>0:
		g.boost = not g.boost
		g.note("위력 사용   ·   눈 +1" if g.boost else "위력 취소")
	else:
		g.note("위력 없음")
