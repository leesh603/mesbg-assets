extends RefCounted
# A resolved event is visualized locally. Never roll dice or mutate the
# authoritative units while making poses, audio, hit stop or health trails.
const Strike = preload("res://strikes.gd")
const Rules = preload("res://versus_rules.gd")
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
	kind = ""
	actor = -1
	target = -1
	attacker = -1
	victim = -1
	duration = .30
	last = -1.0
	freeze = 0.0
	var e = v.state.event
	if not animate or not e:return
	kind = e.kind
	actor = int(e.actor)
	source = fighter(v,actor)
	if kind=="move":
		path = e.get("path",[e.from,e.to])
		if path.size()<2:path = [e.from,e.to]
		duration = .25+.115*(path.size()-1)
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
		receiver.push = src.direction_to(dst)
		result = {"damage":int(e.loss),"missed":e.get("missed",false),"counter":actor==victim,"ranged":e.shot}
		heavy = Strike.heavy(source) or source.charge
		freeze = Strike.stop(result,receiver,heavy,source.mm)
		contact = v.g.CONTACT+(.14 if result.counter else 0.0)
		duration = contact+freeze+(.64 if receiver.hp<=0 else .47)
	elif kind=="guard":duration = .46
	advance(v)

func advance(v):
	if last>=duration:return
	var f = v.g.foley
	if kind=="move":
		var flying = "flying" in source.traits
		var steps = path.size()-1
		if flying:
			if last<0:f.play("sweep",-12,.72)
			if last<duration*.9 and v.age>=duration*.9:f.play("soil",-12,.8)
		else:
			var count = mini(steps,3 if v.speed==1 else 2)
			for k in count:
				var t = duration*(k+.25)/count
				if last<t and v.age>=t:f.footstep(source.art)
	elif kind=="guard" and last<0:
		f.play("rattle",-14)
	elif kind=="hit":
		if last<0 and result.ranged:f.wind_up(source)
		var cue = v.g.release_time(source) if result.ranged else contact-.12
		if last<cue and v.age>=cue:
			if result.ranged:f.release(source)
			else:f.swing(source)
		if last<contact and v.age>=contact:
			f.blow(source,receiver,result,heavy,receiver.hp<=0)
		if receiver.hp<=0 and last<contact+.30 and v.age>=contact+.30:
			f.play("soil",-10,.76)
	last = v.age

func elapsed(v):
	# Hold the painted contact frame while chips and the damage number move.
	return v.age-contact-clampf(v.age-contact,0,freeze)

func remaining(v,i):
	if kind!="hit" or i!=victim:return 0.0
	return result.damage*(1.0-smoothstep(.09,.46,v.age-contact))

func shown_hp(v,i):
	var hp = v.state.units[i].hp
	if kind=="hit" and i==victim and v.age<contact:hp += result.damage
	return int(hp)

func moving(v):
	var t = clampf(v.age/duration,0,1)
	var progress = (path.size()-1)*lerpf(t,smoothstep(0,1,t),.55)
	var n = mini(int(progress),path.size()-2)
	var a = v.view.point(path[n])
	var b = v.view.point(path[n+1])
	return [a.lerp(b,progress-n),progress,1 if b.x>=a.x else -1]

func draw(v,h):
	var g = v.g
	if kind=="guard" and v.age<.34:
		var unit = v.state.units[actor]
		Strike.turned(h,v.view.point(unit.cell),1 if unit.side==0 else -1,v.age)
	if kind!="hit" or v.age>contact+freeze+.64:return
	var src = v.view.point(v.state.units[attacker].cell)
	var dst = v.view.point(v.state.units[victim].cell)
	var from = src-Vector2(0,40)
	var hit = dst-Vector2(0,37)
	var life = elapsed(v)
	var t = g.CONTACT+life
	var dir = from.direction_to(hit)
	if result.ranged:
		if Strike.breath(source):
			Strike.fire(h,from+dir*32,hit,t)
		else:g.shot(from+dir*24,hit,t,false,result.missed,h)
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
	var label = "빗나감" if result.missed else ("운명" if v.state.event.get("saved",false) else "방어")
	if result.damage:label = "−%d"%result.damage
	var color = g.GOLD if receiver.hp<=0 else (g.RED if result.damage else g.PALE)
	Strike.number(h,label,hit,age,color,receiver.hp<=0 or result.damage>1)
