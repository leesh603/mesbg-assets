extends RefCounted
# A resolved event is visualized locally. Never roll dice or mutate the
# authoritative units while making poses, audio, hit stop or health trails.
const Strike = preload("res://strikes.gd")
const Rules = preload("res://versus_rules.gd")
const Glow = preload("res://glow.gd")
const FX = preload("res://effects.gd")
var power = {}
var spell = false
var duration = .3
var kind = ""
var actor = -1
var target = -1
var attacker = -1
var victim = -1
var source = {}
var receiver = {}
var result = {}
var path = []
var facing = []
var cycles = 0
# Presentation belongs to this client, never to the units on the wire.
var looks = []

func remember(v):
	looks.clear()
	var copies = [{},{}]
	for u in v.state.units:
		var side = 1 if u.side==0 else -1
		var ranks = copies[int(u.side)]
		var slot = 0
		if v.g.RANKS.eligible(u.id,v.g.roster[u.id]):
			slot = ranks.get(u.id,0)
			ranks[u.id] = (slot+1)%v.g.RANKS.CUTS.size()
		looks.append({direction=side,shown=side,livery=slot})

func toward(v,i,j):
	var dx = v.view.point(v.state.units[j].cell).x-v.view.point(v.state.units[i].cell).x
	if dx:looks[i].direction = int(signf(dx))

# After a move, only turn for close contact. Ties favour the held side.
func engage(v):
	var units = v.state.units
	for i in units.size():
		var a = units[i]
		if a.hp<=0:continue
		var side = looks[i].direction
		for b in units:
			if b.hp<=0 or b.side==a.side or Rules.R.distance(Rules.xy(a.cell),Rules.xy(b.cell))!=1:continue
			side = int(signf(v.view.point(b.cell).x-v.view.point(a.cell).x))
			if side==looks[i].direction:break
		looks[i].direction = side

var foot = -1
var freeze = 0.0
var heavy = false
var last = -1.0
var contact = 0.0

func fighter(v,i):
	var unit = v.state.units[i]
	var u = v.rules.profile(unit).duplicate()
	u.id = unit.id
	u.art = v.g.SHOWCASE.find(unit.id)
	u.kit = v.g.companies.kit(u.art)
	u.evil = unit.side==1
	u.hp = int(unit.hp)
	u.guard = unit.guard
	u.charge = false
	return u

func begin(v,animate):
	power = {}
	spell = false
	kind = ""
	actor = -1
	target = -1
	attacker = -1
	victim = -1
	duration = .30
	last = -1.0
	freeze = 0.0
	var e = v.state.event
	if not animate or looks.size()!=v.state.units.size():
		remember(v)
		engage(v)
	if not animate or not e:return
	kind = e.kind
	actor = int(e.actor)
	source = fighter(v,actor)
	if e.has("power"):
		power = v.rules.book(v.state.units[actor])[e.power]
		spell = e.power!="act"
	if kind=="power":
		target = int(e.target)
		if target>=0:toward(v,actor,target)
		contact = .54
		duration = 1.17
	elif kind=="move":
		path = e.get("path",[e.from,e.to])
		if path.size()<2:path = [e.from,e.to]
		var side = looks[actor].direction
		facing = v.g.LIMBS.looks(path.map(func(c):return v.view.point(c).x),side,v.view.PITCH_X)
		foot = -1
		duration = .25+.115*(path.size()-1)
		if v.g.GIANT.flies(v.g,source.art):duration = maxf(.62,duration)
		cycles = v.g.GIANT.stride_count(v.g,source.art,path.size()-1,duration,v.speed)
		looks[actor].direction = facing.back()
	elif kind=="hit":
		target = int(e.get("target",Rules.at(v.state,e.to) if e.actor==e.victim else e.victim))
		if target<0:target = int(e.victim)
		victim = int(e.victim)
		attacker = target if victim==actor else actor
		source = fighter(v,attacker)
		source.charge = attacker==actor and e.get("charge",false)
		receiver = fighter(v,victim)
		var src = v.view.point(v.state.units[attacker].cell)
		var dst = v.view.point(v.state.units[victim].cell)
		toward(v,attacker,victim)
		toward(v,victim,attacker)
		receiver.push = src.direction_to(dst)
		result = {"damage":int(e.loss),"missed":e.get("missed",false),"counter":actor==victim,"ranged":e.shot}
		heavy = Strike.heavy(source) or source.charge
		freeze = Strike.stop(result,receiver,heavy,source.mm)
		contact = v.g.CONTACT+(.14 if result.counter else 0.0)
		if spell:contact = .54
		duration = contact+freeze+(.64 if receiver.hp<=0 or power else .47)
	elif kind=="guard":duration = .46
	advance(v)

func advance(v):
	if last>=duration:return
	var f = v.g.foley
	if power and last<0:
		var cue = ("spell_" if spell else "hero_")+power.key
		if spell and not v.state.event.get("success",true):
			cue = "spell_resist" if v.state.event.resisted else "spell_fail"
		f.skill(cue if power.key else "deed_combat",-6)
	if kind=="move":
		var flying = v.g.GIANT.flies(v.g,source.art)
		var steps = path.size()-1
		if flying:
			if last<0:f.play("sweep",-12,.72)
			if last<duration*.9 and v.age>=duration*.9:f.play("soil",-12,.8)
		else:
			var beat = v.g.GIANT.route_beat(v.g,source.art,moving(v)[1],steps,cycles)
			if beat!=foot and beat<cycles and v.age<duration:
				if source.id==v.g.GIANT.WATCHER:v.g.sound(v.g.ambience.SPLASH,-14)
				else:f.footstep(source.art,steps>=2,foot<0)
			foot = beat
		if v.age>=duration:engage(v)
	elif kind=="guard" and last<0:
		f.play("rattle",-14)
	elif kind=="hit":
		if last<0 and result.ranged and not spell:f.wind_up(source)
		var cue = v.g.release_time(source) if result.ranged else contact-v.g.CUES.lead(source.id)
		if not spell and last<cue and v.age>=cue:
			if result.ranged:f.release(source)
			else:f.swing(source)
		if last<contact and v.age>=contact:
			if spell and result.missed:f.skill("spell_fail",-8)
			else:f.blow(source,receiver,result,heavy,receiver.hp<=0)
		if receiver.hp<=0 and last<contact+.30 and v.age>=contact+.30:
			f.play("land",-10,.86 if receiver.mm>=40 else 1.0)
	last = v.age

func elapsed(v):
	# Hold the painted contact frame while chips and the damage number move.
	return v.age-contact-clampf(v.age-contact,0,freeze)

func remaining(v,i):
	if kind!="hit" or i!=victim:return 0.0
	return result.damage*(1.0-smoothstep(.09,.46,v.age-contact))

func shown_hp(v,i):
	var hp = v.state.units[i].hp
	if kind=="power" and Rules.campaign_mode(v.state) and v.age<contact:
		for line in v.state.event.changes:
			if line[0]==i:hp -= line[2]
	elif kind=="power" and power.effect=="heal" and i==target and v.age<contact:hp -= 1
	if kind=="hit" and i==victim and v.age<contact:hp += result.damage
	return int(hp)

func moving(v):
	var t = clampf(v.age/duration,0,1)
	var progress = v.g.LIMBS.stride((path.size()-1)*t,path.size()-1.0)
	var n = mini(int(progress),path.size()-2)
	var a = v.view.point(path[n])
	var b = v.view.point(path[n+1])
	return [a.lerp(b,progress-n),progress,facing[n]]

func chest(v,art):
	var height = v.g.HEIGHTS[art]*v.view.scale_for(v.g,art)
	return roundf(height*(.44 if v.g.SHOWCASE[art] in v.g.GIANT.FELL else .56))

func draw(v,h):
	var g = v.g
	if power and v.age<duration:magic_fx(v,h)
	if kind=="guard" and v.age<.34:
		var unit = v.state.units[actor]
		Strike.turned(h,v.view.point(unit.cell),1 if unit.side==0 else -1,v.age)
	if kind!="hit" or v.age>contact+freeze+.64:return
	var src = v.view.point(v.state.units[attacker].cell)
	var dst = v.view.point(v.state.units[victim].cell)
	var from = src-Vector2(0,chest(v,source.art))
	var hit = dst-Vector2(0,chest(v,receiver.art))
	var life = elapsed(v)
	var t = v.age if result.ranged and not spell else g.CONTACT+life
	var dir = from.direction_to(hit)
	if spell:
		if life<0:return
	elif result.ranged:
		if Strike.breath(source):
			Strike.fire(h,from+dir*32,hit,t)
		elif source.get("javelin",false):
			var k = v.view.scale_for(g,source.art)
			var height = g.HEIGHTS[source.art]
			var hand = Rules.JAVELIN.hand(source.id,src+Vector2(0,4),looks[attacker].direction,height*k)
			Rules.JAVELIN.flight(g,h,source.id,hand,hit,t,result.missed,height*k)
		else:
			var start = from+dir*24
			if source.id in g.CUES.ARROW_TIP:
				start = g.CUES.arrow_origin(source.id,src+Vector2(0,4),looks[attacker].direction,v.view.scale_for(g,source.art))
			g.shot(start,hit,t,false,result.missed,h)
			if power and power.effect in ["volley","triple"]:
				g.shot(start,hit+dir.orthogonal()*10,t-.03,false,result.missed,h)
				if power.effect=="triple":g.shot(start,hit-dir.orthogonal()*10,t-.05,false,result.missed,h)
	else:
		var style = Strike.FIRE if source.id==g.GIANT.TYRANT else Strike.style(source)
		Strike.swing(h,from,hit,t,style,heavy,source.mm)
	if life<0:return
	var age = v.age-contact
	Strike.landed(h,hit,receiver,from,life,result,heavy)
	Strike.force(h,hit,dst,receiver,age,result,heavy,source.mm)
	if not result.damage and not result.missed:
		Strike.turned(h,dst,1 if src.x>dst.x else -1,age)
	if receiver.hp<=0 and life>=.23:
		Strike.frame(h,Strike.FALL,int((life-.23)/.05),dst-Vector2(0,24),0,1,1.25 if heavy else .83)
	var label = ("실패" if spell else "빗나감") if result.missed else ("운명" if v.state.event.get("saved",false) else "방어")
	if result.damage:label = "−%d"%result.damage
	var color = g.GOLD if receiver.hp<=0 else (g.RED if result.damage else g.PALE)
	Strike.number(h,label,Vector2(hit.x,maxf(155,hit.y)),age,color,receiver.hp<=0 or result.damage>1)

# This board is drawn on the HUD. Use the campaign spell atlas in the same
# pixel space as its fighters, with a single clock for travel, hit and audio.
func magic_anchor(v,index):
	var u = v.state.units[index]
	var art = v.g.SHOWCASE.find(u.id)
	return v.view.point(u.cell)-Vector2(0,chest(v,art))

func magic_fx(v,h):
	var b = v.view.point(v.state.units[target].cell)
	var life = v.age-contact
	var effect = power.effect
	var tint = Color("ffd472")
	if effect in ["heal","ward","veil","march"]:tint = Color("79ffca")
	if effect in ["dart","chill","bind","weak","dread","crown"]:tint = Color("c182ff")
	if effect in ["blast","flood"]:tint = Color("67d7ff")
	if effect=="flame":tint = Color("ff7129")
	if spell and power.key in FX.SIGNS:tint = Color(FX.SIGNS[power.key][1])
	var origin = magic_anchor(v,actor)
	var end = magic_anchor(v,target)
	if life<0:
		var p = clampf(v.age/contact,0,1)
		glow_row(h,Glow.MIGHT,int(p*8),origin,.96,tint)
		if kind=="power" or spell:
			var way = origin.direction_to(end)
			var hand = origin+way*27+Vector2.UP*18
			FX.glow(h,hand,5+p*12,tint)
			var prev = hand
			for n in 11:
				var t = clampf((p-.37)*1.59-n*.031,0,1)
				var pos = hand.lerp(end,t)+Vector2.UP*(4*t*(1-t)*32)
				if n>0:
					var alpha = 1.0-n*.087
					h.pixel_streak(prev,pos,Color(tint,alpha*.35),9)
					h.pixel_streak(prev,pos,Color(tint,alpha),5)
					h.pixel_streak(prev,pos,Color(Color.WHITE,alpha),2)
					var ripple = 9*sin(n*2.4+v.age*19)
					FX.dot(h,pos+way.orthogonal()*ripple,3,Color(tint,alpha))
				else:FX.glow(h,pos,11,tint)
				prev = pos
		return
	if spell and v.state.event.get("success",true) and not (kind=="hit" and result.missed):
		FX.sign_at(h,power.key,end,life)
	if kind=="power" and Rules.campaign_mode(v.state):
		var event = v.state.event
		for item in event.rows:
			var point = magic_anchor(v,int(item[0]))
			glow_row(h,int(item[1]),int(life/.067),point,1.08,Color.WHITE)
		if life<.46 and effect in ["blast","flame","wrath","flood"] and event.get("success",true):FX.shock(h,b,life/.46)
		for line in event.changes:
			var point = magic_anchor(v,int(line[0]))
			var label = "%+d"%line[2] if line[2] else line[3]
			if label:Strike.number(h,label,Vector2(point.x,maxf(155,point.y)),life,v.g.RED if line[2]<0 else tint,false)
		return
	if kind=="hit" and (result.missed or result.counter):return
	var row = {"heal":Glow.HEAL,"ward":Glow.WARD,"veil":Glow.WARD,"march":Glow.RUSH,
		"blast":Glow.BOLT,"dart":Glow.DREAD,"flood":Glow.BLAST,"flame":Glow.FLARE,
		"chill":Glow.BOLT,"dread":Glow.DREAD,"bind":Glow.SNARE,"weak":Glow.VENOM,
		"crown":Glow.DREAD,"command":Glow.BLESS,"fury":Glow.MIGHT}.get(effect,Glow.BLESS)
	if life<.46:
		FX.burst(h,end,life/.46,tint,16,52)
		if effect in ["blast","flood","flame"]:FX.shock(h,b,life/.46)
		if row==Glow.BOLT:glow_row(h,row,int(life/.05)%4,end-Vector2(0,100),1.12,tint)
	glow_row(h,row,int(life/.066),end,1.14,tint if effect in ["chill","dart","flood"] else Color.WHITE)
	if kind=="power":
		var label = "+1" if effect=="heal" else Rules.Powers.STATUS[effect].get_slice(" ",0)
		Strike.number(h,label,end,life,tint,false)

static func glow_row(h,row,index,at,zoom,tint):
	if index<0 or index>7:return
	var size = Vector2.ONE*roundf(Glow.CELL*zoom)
	h.draw_texture_rect_region(Glow.SHEET,Rect2((at-size*.5).round(),size),Rect2(index*Glow.CELL,row*Glow.CELL,Glow.CELL,Glow.CELL),tint)
