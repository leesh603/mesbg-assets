class_name Overlay extends Control
## dice, damage words and wound pips, drawn over the field at full sharpness
var main; var items := []; var pips := Callable(); var fb: Font = load("res://fonts/Galmuri11-Bold.ttf")
func word(p: Vector3, s: String, c: Color, big := false) -> void: items.append({k="w",p=p,s=s,c=c,t=0.0,l=.95,z=17 if big else 14})
func dice(p: Vector3, v: Array, best: int, win: bool, c: Color) -> void: items.append({k="d",p=p,v=v,b=best,w=win,c=c,t=0.0,l=1.05})
func toast(s: String, l := 1.3) -> void: items=items.filter(func(i): return i.k!="t"); items.append({k="t",s=s,t=0.0,l=l})
func spark(p: Vector3, c: Color, n := 9) -> void:
	for i in n: items.append({k="s",p=p,v=Vector2.from_angle(randf()*TAU)*randf_range(30,95),c=c,t=0.0,l=randf_range(.18,.38)})
func _process(dt: float) -> void:
	for i in items: i.t+=dt
	items=items.filter(func(i): return i.t<i.l); queue_redraw()
func txt(p: Vector2, s: String, z: int, c: Color) -> void:
	var w := fb.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,z).x; p.x=clampf(p.x-w/2,4,size.x-w-4); p.y=maxf(p.y,z+4); draw_string_outline(fb,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,z,5,Color(.06,.04,.03,c.a)); draw_string(fb,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,z,c)
const DOT := {1:[4],2:[0,8],3:[0,4,8],4:[0,2,6,8],5:[0,2,4,6,8],6:[0,2,3,5,6,8]}
func die(o: Vector2, n: int, hot: bool, c: Color, z := 22.0) -> void:
	draw_rect(Rect2(o-Vector2(2,2),Vector2(z+4,z+4)),Color("120e0b")); draw_rect(Rect2(o,Vector2(z,z)),c if hot else c.darkened(.35).lerp(Color("6b6257"),.35)); draw_rect(Rect2(o,Vector2(z,2)),Color(1,1,1,.35 if hot else .12))
	for d in DOT[n]: draw_rect(Rect2(o+Vector2(3+(d%3)*6.2,3+(d/3)*6.2),Vector2(4,4)),Color("fff4d6") if hot else Color("c9bda5"))
func _draw() -> void:
	if pips.is_valid(): pips.call(self)
	for i in items:
		var f: float=i.t/i.l
		match i.k:
			"w": var c: Color=i.c; c.a=clampf((1.0-f)*3.0,0,1); txt(main.to_screen(i.p)-Vector2(0,30*(1.0-pow(1.0-f,3))),i.s,i.z,c)
			"s": var q: Vector2=main.to_screen(i.p)+i.v*f; var z := 5.0*(1.0-f)+1.0; draw_rect(Rect2(q-Vector2(z,z)/2,Vector2(z,z)),i.c)
			"d":
				var n: int=i.v.size(); var o: Vector2=main.to_screen(i.p)-Vector2(n*13.0,26); o.x=clampf(o.x,6,size.x-n*26-6); o.y=maxf(o.y,8)
				for j in n: var r: int=i.v[j] if f>.28 else randi_range(1,6); die(o+Vector2(j*26,-absf(sin(f*22.0+j))*8.0*maxf(0,.28-f)/.28),r,f<=.28 or (i.w and r==i.b),i.c)
			"t":
				var a := clampf(minf(f*8.0,(1.0-f)*6.0),0,1); var w := fb.get_string_size(i.s,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+36; var r := Rect2((size.x-w)/2,14,w,36); draw_rect(r,Color(.07,.055,.04,.93*a)); draw_rect(r,Color(.85,.64,.25,a),false,2.0); draw_string(fb,Vector2(r.position.x+18,38),i.s,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color(1,.87,.58,a))
