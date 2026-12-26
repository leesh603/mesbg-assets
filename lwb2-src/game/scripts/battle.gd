class_name Battle extends Node3D
## One skirmish round: priority, move, shoot, fight. Distances are in inches on the card, INCH metres in the world.
const INCH := .8
const NAMES := {soldier="창방패병",archer="숲 궁수",dwarf="드워프 도끼병",captain="대장",rider="기병",orc="오크 칼잡이",orcbow="오크 궁수",wolfrider="늑대 기수",troll="동굴 트롤",revenant="묘지 기사"}
# fight, shoot-on, strength, defence, attacks, wounds, move, might
const ST := {soldier=[3,0,3,6,1,1,6,0],archer=[5,3,3,4,1,1,6,0],dwarf=[4,0,4,6,1,1,5,0],captain=[5,0,4,6,2,2,6,2],rider=[4,0,4,5,1,1,10,0],orc=[3,0,4,5,1,1,6,0],orcbow=[3,5,3,4,1,1,6,0],wolfrider=[3,0,4,4,1,1,10,0],troll=[4,0,5,6,2,3,6,0],revenant=[5,0,4,6,2,2,6,1]}
const PROPS := [["arch",-3.3,1.3,18.0,1.0],["wall",3.6,-.6,-24.0,.9],["low",.9,1.9,8.0,.9],["pillar",-3.6,-2.2,10.0,.95],["rock1",4.0,3.1,30.0,.85],["rock2",-1.5,-.6,60.0,1.0],["tree",-4.9,-5.2,0.0,1.05],["tree",5.3,-4.4,120.0,.9],["tree",5.6,5.9,40.0,1.0],["tree",-5.4,5.6,200.0,.95],["bush",4.7,-2.3,0.0,1.0],["bush",-4.6,3.4,80.0,1.1],["bush",-2.3,1.5,0.0,.8],["rock2",2.7,5.9,10.0,1.1],["rock1",-5.6,-.6,100.0,.9],["low",-2.9,-7.9,-12.0,1.0],["flag_g",-2.7,-6.6,14.0,.9],["flag_e",3.9,7.0,14.0,.9]]
# blocking circles: x, z, radius, stops arrows
const BLOCK := [[-4.15,1.6,.42,1],[-2.45,1.0,.42,1],[2.5,-.1,.42,1],[3.1,-.35,.42,1],[3.7,-.6,.42,1],[4.3,-.9,.42,1],[.3,2.0,.3,0],[.9,1.9,.3,0],[1.5,1.8,.3,0],[-3.6,-2.2,.5,1],[4.0,3.1,.8,1],[-1.5,-.6,.42,0],[-4.9,-5.2,.4,1],[5.3,-4.4,.4,1],[-5.4,5.6,.4,1],[2.7,5.9,.45,0],[-5.6,-.6,.8,1]]
class U:
	var n: Node3D; var f: Figure; var k: String; var side: int; var r: float; var st: Array; var w: int; var might = 0; var alive = true; var moved = 0.0; var charged = false; var dest: Vector3
	var pos: Vector3:
		get: return n.position
	var name: String:
		get: return NAMES[k]
signal go
var m; var us: Array[U] = []; var phase := "deploy"; var auto := false; var speed := 1; var over := false; var sel: U; var busy := false; var round_ := 0; var prio := 0
var grid := AStarGrid2D.new(); var ring_sel: MeshInstance3D; var ring_mv: MeshInstance3D; var foes: Array = []
func begin() -> void:
	m=get_tree().root.get_node("Main"); grid.region=Rect2i(-24,-34,49,70); grid.cell_size=Vector2(.25,.25); grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; grid.update()
	ring_sel=ring(Color("ffd36b"),.5,.0,0.0,.045); ring_mv=ring(Color("9fd0ff"),1.0,.10,0.0,.03)
	for q in [["captain",0,-4.1],["soldier",-1.25,-3.9],["dwarf",1.25,-3.9],["archer",-1.0,-5.6],["archer",1.0,-5.6],["rider",2.75,-4.3],["soldier",-2.5,-4.0]]: add(q[0],0,Vector3(q[1],0,q[2]))
	for q in [["troll",.2,5.0],["revenant",-1.6,4.4],["orc",1.9,4.3],["orcbow",-.9,6.3],["orcbow",1.6,6.2],["wolfrider",-3.6,6.2]]: add(q[0],1,Vector3(q[1],0,q[2]))
	m.tap=on_tap; m.drag_start=on_drag_start; m.drag_move=on_drag; m.ov.pips=draw_pips; select(us[0]); hint("병사를 끌어 놓거나, 골라서 놓을 자리를 누르세요"); m.sfx("war_horn")
	var z = ring(Color("9fd0ff"),1.0,0.0,0.0,.03); z.visible=false
func ring(c: Color, r: float, fill: float, dash: float, w: float) -> MeshInstance3D:
	var i = MeshInstance3D.new(); var pm = PlaneMesh.new(); pm.size=Vector2(2,2)*(r+.05); i.mesh=pm; var s = ShaderMaterial.new(); s.shader=load("res://shaders/ring.gdshader"); i.material_override=s; s.set_shader_parameter("color",c); s.set_shader_parameter("fill",fill); s.set_shader_parameter("dash",dash); s.set_shader_parameter("w",w); i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); size_ring(i,r); i.visible=false; return i
func size_ring(i: MeshInstance3D, r: float) -> void: (i.mesh as PlaneMesh).size=Vector2(2,2)*(r+.05); i.material_override.set_shader_parameter("r",r)
func add(k: String, side: int, p: Vector3) -> void:
	var u = U.new(); u.n=Node3D.new(); u.n.position=p; add_child(u.n); u.f=Stage.unit(u.n,k); u.k=k; u.side=side; u.r=u.f.mount.data.meta.base if u.f.mount else u.f.data.meta.base; u.st=ST[k]; u.w=u.st[5]; u.might=u.st[7]; u.dest=p; u.n.rotation_degrees.y=(16.0 if side==0 else 196.0)+randf_range(-10,10); us.append(u)
func hint(s: String) -> void: m.bt.hint.text=s
func title(s: String) -> void: m.bt.phase.text=s
func live(side: int) -> Array: return us.filter(func(u): return u.alive and u.side==side)
func wait(t: float) -> void: await get_tree().create_timer(t).timeout
func flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x-b.x,a.z-b.z).length()
func touch(a: U, b: U) -> bool: return flat(a.pos,b.pos) < a.r+b.r+.16
func engaged(u: U) -> Array: return us.filter(func(e): return e.alive and e.side!=u.side and touch(u,e))
func draw_pips(o: Overlay) -> void:
	for u in us: if u.alive and u.st[5]>1 and u.n.visible:
		var c: Vector2=m.to_screen(u.pos+Vector3(0,-.05,0))+Vector2(0,u.r*m.ppu*.62+4); var n: int=u.st[5]
		for i in n: var r = Rect2(c+Vector2((i-n*.5)*11+1,0),Vector2(9,6)); o.draw_rect(r.grow(1.5),Color("120e0b")); o.draw_rect(r,(Color("8fd06a") if u.side==0 else Color("e0604a")) if i<u.w else Color("3a3029"))
# ---- choosing and placing
func select(u: U) -> void:
	sel=u; ring_mv.visible=false; for x in foes: x.queue_free()
	foes.clear(); ring_sel.visible=u!=null
	if u==null: m.bt.name.text=""; m.bt.stat.text=""; return
	var s = u.st; m.bt.name.text=u.name+("   위력 %d"%u.might if s[7] else ""); m.bt.stat.text="전투 %d  힘 %d  방어 %d  공격 %d  체력 %d  이동 %d″"%[s[0],s[2],s[3],s[4],u.w,s[6]]
	size_ring(ring_sel,u.r+.10); follow()
	if phase=="move" and u.side==0 and u.moved==0.0 and engaged(u).is_empty() and not busy:
		size_ring(ring_mv,s[6]*INCH); ring_mv.position=u.pos+Vector3(0,-.055,0); ring_mv.visible=true
		for e in live(1): if flat(e.pos,u.pos)-e.r-u.r<=s[6]*INCH: var q = ring(Color("ff6a4d"),e.r+.10,0.0,12.0,.05); q.position=e.pos+Vector3(0,.02,0); q.visible=true; foes.append(q)
func follow() -> void: if sel and sel.alive: ring_sel.position=sel.pos+Vector3(0,.02,0)
func _process(_d: float) -> void: follow()
func pick(p: Vector2) -> U:
	var best: U=null; var bd = 34.0+m.ppu*.12
	for u in us: if u.alive: for h in [0.0,.75,1.35]: var d: float=(m.to_screen(u.pos+Vector3(0,h*(1.0 if u.r<.6 else 1.35),0)) as Vector2).distance_to(p)*(1.0 if u.r<.6 else .75); if d<bd: bd=d; best=u
	return best
func free_at(u: U, p: Vector3, pad := .0) -> bool:
	if absf(p.x)>5.2 or absf(p.z)>7.4: return false
	for o in us: if o!=u and o.alive and flat(o.dest,p)<o.r+u.r+pad: return false
	for b in BLOCK: if Vector2(b[0]-p.x,b[1]-p.z).length()<b[2]+u.r: return false
	return true
var du: U; var dfrom: Vector3
func on_drag_start(p: Vector2) -> bool:
	if phase!="deploy": return false
	du=pick(p); if du==null or du.side!=0: return false
	select(du); dfrom=du.pos; return true
func on_drag(p: Vector2, end: bool) -> void:
	var g: Vector3=m.ground(p); g.x=clampf(g.x,-4.9,4.9); g.z=clampf(g.z,-7.0,-3.4); g.y=0
	if not end: du.n.position=g; return
	if free_at(du,g): du.dest=g; du.n.position=g; m.sfx("ui_select")
	else: du.n.position=dfrom; m.sfx("ui_error")
func on_tap(p: Vector2) -> void:
	if busy or over: return
	var u = pick(p); var g: Vector3=m.ground(p); g.y=0
	if u and (u.side==0 or phase!="move" or sel==null or sel.side!=0): m.sfx("ui_select"); select(u); return
	if phase=="deploy" and sel and sel.side==0:
		if g.z<-3.3 and free_at(sel,g): sel.dest=g; sel.n.position=g; m.sfx("ui_select")
		else: m.sfx("ui_error"); m.ov.toast("여기에는 놓을 수 없어요",.9)
	elif phase=="move" and sel and sel.side==0:
		if sel.moved>0.0 or not engaged(sel).is_empty(): m.sfx("ui_error"); return
		busy=true; var s = sel; ring_mv.visible=false; for x in foes: x.visible=false
		var ok = false
		if u: ok=await charge(s,u)
		else: ok=await walk(s,g,s.st[6]*INCH)
		busy=false; if over: return
		if not ok: m.sfx("ui_error"); m.ov.toast("거기까지는 갈 수 없어요",.9); select(s)
		else:
			var rest = live(0).filter(func(x): return x.moved==0.0 and engaged(x).is_empty()); select(rest[0] if rest.size() else s); if rest.is_empty() and phase=="move": go.emit()
func alt() -> void:
	if phase!="deploy": return
	m.sfx("ui_confirm"); var a = live(0); var row = {front=[],back=[],wing=[]}
	for u in a: (row.back if u.st[1] else row.wing if u.f.mount else row.front).append(u); u.dest=Vector3(99,0,99)
	for q in [[row.front,-3.75,1.25],[row.back,-5.3,1.5]]: var n: int=q[0].size(); for i in n: slot(q[0][i],Vector3((i-(n-1)*.5)*q[2],0,q[1]))
	for i in row.wing.size(): slot(row.wing[i],Vector3((3.0+i*.9)*(1 if i%2==0 else -1),0,-4.3))
func slot(u: U, p: Vector3) -> void:
	for r in 14: for k in 8:
		var q = p+Vector3(cos(k*.785),0,sin(k*.785))*r*.25; if q.z<-3.3 and free_at(u,q): u.dest=q; create_tween().tween_property(u.n,"position",q,.25); return
func next() -> void:
	if phase=="deploy": m.sfx("ui_confirm"); run()
	elif phase=="move" and not busy: m.sfx("ui_confirm"); go.emit()
	elif phase=="end": m.start_battle()
# ---- moving
func cell(p: Vector3) -> Vector2i: return Vector2i(roundi(p.x*4),roundi(p.z*4))
func path(u: U, to: Vector3) -> PackedVector3Array:
	grid.fill_solid_region(grid.region,false)
	for x in range(-24,25): for z in range(-34,36):
		var p = Vector3(x*.25,0,z*.25); var bad = absf(p.x)>5.4 or absf(p.z)>7.6
		if not bad: for b in BLOCK: if Vector2(b[0]-p.x,b[1]-p.z).length()<b[2]+minf(u.r,.6)-.05: bad=true; break
		if not bad: for o in us: if o!=u and o.alive and flat(o.pos,p)<o.r+u.r*.8: bad=true; break
		if bad: grid.set_point_solid(Vector2i(x,z))
	var a = cell(u.pos); var b = cell(to); if not grid.region.has_point(b): return PackedVector3Array()
	grid.set_point_solid(a,false); grid.set_point_solid(b,false); var ids = grid.get_id_path(a,b); var out = PackedVector3Array([u.pos]); if ids.is_empty(): return PackedVector3Array()
	var i = 0
	while i<ids.size()-1: # pull the path tight
		var j = ids.size()-1
		while j>i+1 and not clear_line(ids[i],ids[j]): j-=1
		out.append(Vector3(ids[j].x*.25,0,ids[j].y*.25)); i=j
	out[out.size()-1]=to; return out
func clear_line(a: Vector2i, b: Vector2i) -> bool:
	var n = maxi(1,(b-a).length()*2.0 as int); for i in n+1: if grid.is_point_solid(Vector2i(Vector2(a).lerp(Vector2(b),float(i)/n).round())): return false
	return true
func walk(u: U, to: Vector3, maxd: float, face: U = null) -> bool:
	var ph = path(u,to); if ph.size()<2: return false
	var L = 0.0; var pts = PackedVector3Array([ph[0]])
	for i in range(1,ph.size()):
		var d = ph[i].distance_to(ph[i-1]); if L+d>maxd: pts.append(ph[i-1].lerp(ph[i],(maxd-L)/d)); L=maxd; break
		pts.append(ph[i]); L+=d
	var end = pts[pts.size()-1]; var t = 0
	while not free_at(u,end,-.03) and t<24: # never stop on somebody's base
		t+=1; end=end.lerp(pts[pts.size()-2],.12)
		if end.distance_to(pts[pts.size()-2])<.1:
			if pts.size()<=2: return false
			pts.remove_at(pts.size()-1); end=pts[pts.size()-1]
	pts[pts.size()-1]=end; if end.distance_to(u.pos)<.12: return false
	u.dest=end; u.moved=maxf(L,.01); var v = 5.6 if u.f.mount else (2.5 if u.k!="troll" else 2.9); u.f.speed=v; if u.f.mount: u.f.mount.speed=v; if u.charged: m.sfx("cavalry_charge")
	u.f.play("walk",.12)
	for i in range(1,pts.size()):
		var s = u.pos; var d = pts[i].distance_to(s); if d<.02: continue
		turn_to(u,pts[i],.16); var tw = create_tween(); tw.tween_property(u.n,"position",pts[i],d/v); await tw.finished; if over: return true
	u.f.speed=0; if u.f.mount: u.f.mount.speed=0
	u.f.play("idle",.18); if face: turn_to(u,face.pos,.15)
	return true
func turn_to(u: U, p: Vector3, t: float) -> void:
	var d = p-u.pos; if Vector2(d.x,d.z).length()<.02: return
	var a = u.n.rotation.y; create_tween().tween_property(u.n,"rotation:y",a+wrapf(atan2(d.x,d.z)-a,-PI,PI),t)
func charge(u: U, e: U) -> bool:
	var best = Vector3.INF; var bl = 1e9; var d = (u.pos-e.pos).normalized(); var base = atan2(d.x,d.z)
	for i in 13: var a = base+((i+1)/2)*(1 if i%2 else -1)*.42; var p = e.pos+Vector3(sin(a),0,cos(a))*(u.r+e.r+.04); if free_at(u,p,-.03): var l = p.distance_to(u.pos)+absf(a-base)*.3; if l<bl: bl=l; best=p
	if best==Vector3.INF: return false
	var ph = path(u,best); var L = 0.0; for i in range(1,ph.size()): L+=ph[i].distance_to(ph[i-1])
	if ph.is_empty() or L>u.st[6]*INCH+.05: return false
	u.charged=u.f.mount!=null; if not await walk(u,best,99.0,e): return false
	if engaged(e).size()<=1: turn_to(e,u.pos,.2)
	return true
func los(a: Vector3, b: Vector3) -> bool:
	for q in BLOCK: if q[3]: var c = Vector2(q[0],q[1]); if Geometry2D.get_closest_point_to_segment(c,Vector2(a.x,a.z),Vector2(b.x,b.z)).distance_to(c)<q[2]*.8: return false
	return true
func target(u: U) -> U:
	var best: U=null; var bd = 16.0*INCH; for e in live(1-u.side): if engaged(e).is_empty() and los(u.pos,e.pos): var d = flat(u.pos,e.pos); if d<bd: bd=d; best=e
	return best
func ai_move(side: int) -> void:
	var l = live(side); l.sort_custom(func(a,b): return a.st[6]>b.st[6])
	for u in l:
		if over: return
		if u.moved>0.0 or not engaged(u).is_empty(): continue
		var es = live(1-side); if es.is_empty(): return
		es.sort_custom(func(a,b): return flat(a.pos,u.pos)+engaged(a).size()*1.6<flat(b.pos,u.pos)+engaged(b).size()*1.6)
		if u.st[1] and target(u) and flat(es[0].pos,u.pos)>2.2: continue
		var hit = false; for e in es.slice(0,3): if not hit and await charge(u,e): hit=true
		if not hit: var e: U=es[0]; var d = (e.pos-u.pos); await walk(u,e.pos-d.normalized()*(e.r+u.r+.1),u.st[6]*INCH*(.5 if u.st[1] else 1.0))
# ---- the round
func run() -> void:
	m.bt.alt.visible=false; m.bt.auto.disabled=false; phase="start"; m.bt.next.disabled=true; m.bt.next.text="진행 중"; hint("")
	while not over:
		round_+=1; for u in us: u.moved=0.0; u.charged=false
		var a = randi_range(1,6); var b = randi_range(1,6); prio=(0 if a>b else 1) if a!=b else 1-prio; m.sfx("dice_roll"); m.ov.toast("%d라운드 · %s 먼저"%[round_,"아군" if prio==0 else "적군"],1.4); title("%d라운드"%round_); await wait(1.1); if over: return
		for s in [prio,1-prio]:
			if s==0 and not auto:
				phase="move"; title("%d라운드 · 이동"%round_); m.bt.next.text="이동 끝내기"; m.bt.next.disabled=false; hint("땅을 누르면 이동, 적을 누르면 돌격"); var r = live(0).filter(func(x): return engaged(x).is_empty()); select(r[0] if r.size() else live(0)[0]); if r.size(): await go
				if over: return
				while busy: await get_tree().process_frame
				if auto: phase="ai"; await ai_move(0)
			else: phase="ai"; title("%d라운드 · %s 이동"%[round_,"아군" if s==0 else "적군"]); hint(""); m.bt.next.disabled=true; m.bt.next.text="진행 중"; await ai_move(s)
			phase="ai"; select(null); m.bt.next.disabled=true; m.bt.next.text="진행 중"; if over: return
		title("%d라운드 · 사격"%round_); hint(""); for s in [prio,1-prio]: await shooting(s); if over: return
		title("%d라운드 · 결투"%round_); await fights(); if over: return
		go_home()
		if finish(): return
func finish() -> bool:
	var g = live(0).size(); var e = live(1).size(); if g and e and round_<12: return false
	var worth = func(l): return l.reduce(func(t,u): return t+u.w*(u.st[0]+u.st[3]),0)
	phase="end"; var win = g>0 and (e==0 or worth.call(live(0))>=worth.call(live(1))); for u in us: if u.alive and (u.side==0)==win: u.f.play("cheer")
	m.sfx("victory" if win else "defeat"); m.ov.toast("승리" if win else "패배",3.0); title("승리" if win else "패배"); m.bt.name.text="승리했습니다" if win else "패배했습니다"; m.bt.stat.text="%d라운드 · 남은 아군 %d명"%[round_,g]; hint(""); m.bt.next.text="다시 하기"; m.bt.next.disabled=false; return true
func need(s: int, d: int) -> int: return clampi(4+floori((d-s)/2.0),3,6)
func hurt(e: U, from: Vector3) -> bool:
	e.w-=1; e.f.flash=1.0; m.shake=.10 if e.k!="troll" else .16; m.ov.spark(e.pos+Vector3(0,1.0,0),Color("d8452f"),11); Engine.time_scale=speed*.12; await get_tree().create_timer(.055,true,false,true).timeout; if over: return false
	Engine.time_scale=speed
	if e.w>0: e.f.play("hit",.05); return false
	kill(e); return true
func kill(e: U) -> void:
	e.alive=false; e.f.play("die",.06); m.sfx("death"); m.ov.word(e.pos+Vector3(0,1.7,0),"처치",Color("ffb14d"),true); if sel==e: select(null)
	var t = create_tween(); t.tween_interval(1.5); t.tween_property(e.n,"position:y",-2.2 if e.f.mount or e.k=="troll" else -1.0,.9).set_ease(Tween.EASE_IN); t.tween_callback(func(): e.n.visible=false; e.n.process_mode=Node.PROCESS_MODE_DISABLED)
func shooting(side: int) -> void:
	for u in live(side):
		if u.st[1]==0 or not engaged(u).is_empty() or u.moved>u.st[6]*INCH*.55: continue
		var e = target(u); if e==null: continue
		turn_to(u,e.pos,.18); u.f.play("shoot",.15); await u.f.event; if over: return
		m.sfx("arrow_release"); var a = Figure.make_arrow(); add_child(a); var p0 = u.pos+Vector3(0,1.35,0); var p1 = e.pos+Vector3(0,1.6 if e.r>.6 else 1.0,0); var hit = randi_range(1,6)>=u.st[1]; if not hit: p1+=Vector3(randf_range(-.7,.7),-.7,1.4 if side==0 else -1.4)
		var tw = create_tween(); var T = p0.distance_to(p1)/15.0
		tw.tween_method(func(x: float): var q = p0.lerp(p1,x)+Vector3(0,sin(x*PI)*T*1.5,0); var d = (p1-p0).normalized()+Vector3(0,cos(x*PI)*.35,0); a.transform=Transform3D(Figure.frame(d.normalized(),Vector3(.1,1,.2)),q),0.0,1.0,T); await tw.finished; if over: return
		a.queue_free()
		if not hit: m.ov.word(e.pos+Vector3(0,1.7,0),"빗나감",Color("c9bda5"))
		elif randi_range(1,6)>=need(u.st[2],e.st[3]): m.sfx("arrow_impact"); await hurt(e,u.pos)
		else: m.sfx("sword_parry"); e.f.play("block",.06); m.ov.spark(p1,Color("ffe6a0"),6); m.ov.word(e.pos+Vector3(0,1.7,0),"막음",Color("9fd0ff"))
		await wait(.25)
func fights() -> void:
	var done = {}; var order = us.filter(func(u): return u.alive and engaged(u).size()); order.sort_custom(func(a,b): return engaged(a).size()>engaged(b).size())
	for u in order:
		if over: return
		if done.has(u) or not u.alive: continue
		var es = engaged(u).filter(func(e): return not done.has(e)); if es.is_empty(): continue
		done[u]=1; for e in es: done[e]=1
		await duel([u],es); await wait(.2)
func duel(A: Array, B: Array) -> void:
	var mid: Vector3=A[0].pos.lerp(B[0].pos,.5); frame_duel(A[0].pos,B[0].pos,mid,A+B)
	for a in A: turn_to(a,B[0].pos,.15)
	for b in B: turn_to(b,A[0].pos,.15)
	var ra = roll(A); var rb = roll(B); var ba: int=ra.max(); var bb: int=rb.max(); m.sfx("dice_roll"); var note = ""
	for q in [[A,ra,ba,bb],[B,rb,bb,ba]]: # a hero spends might to turn a lost duel
		var h: Array=q[0].filter(func(x): return x.might>0); if h.size() and q[2]<=q[3] and q[3]-q[2]<=h[0].might and q[2]<6 and q[3]<6: var x: int=q[3]-q[2]+1; if x<=h[0].might: h[0].might-=x; q[1][q[1].find(q[2])]+=x; note="위력"
	ba=ra.max(); bb=rb.max(); var fa: int=A.map(func(x): return x.st[0]).max(); var fb: int=B.map(func(x): return x.st[0]).max(); var aw = ba>bb or (ba==bb and (fa>fb or (fa==fb and randi()%2==0)))
	m.ov.dice(A[0].pos+Vector3(0,top_of(A[0]),0),ra,ba,aw,side_c(A[0].side)); m.ov.dice(B[0].pos+Vector3(0,top_of(B[0]),0),rb,bb,not aw,side_c(B[0].side)); await wait(.62); if over: return
	if note: m.ov.word((A if A[0].might!=A[0].st[7] else B)[0].pos+Vector3(0,2.1,0),"위력!",Color("ffd98a"),true)
	var W = A if aw else B; var Lo = B if aw else A
	for w in W:
		var tg = Lo.filter(func(x): return x.alive); if tg.is_empty(): break
		var e: U=tg[0]; turn_to(w,e.pos,.08); w.f.play("attack",.08); await w.f.event; if over: return
		var n: int=w.st[4]+(1 if w.charged else 0); var got = false
		for i in n:
			if not e.alive:
				tg=Lo.filter(func(x): return x.alive and touch(w,x))
				if tg.is_empty(): break
				e=tg[0]
			if randi_range(1,6)>=need(w.st[2],e.st[3]): got=true; m.sfx("axe_hit" if w.k=="dwarf" else "monster_hit" if w.k=="troll" else "sword_flesh"); await hurt(e,w.pos); if over: return
		if not got: m.sfx("sword_parry"); e.f.play("block",.05); m.ov.spark(e.pos.lerp(w.pos,.35)+Vector3(0,1.1,0),Color("ffe6a0"),8); m.ov.word(e.pos+Vector3(0,1.7,0),"막음",Color("9fd0ff"))
		if w.k=="troll": m.shake=.16
		await wait(.42)
	for e in Lo: if e.alive: push(e,W[0])
	await wait(.3)
# swing the camera so the two fighters stand side on, the short way round
func frame_duel(a: Vector3, b: Vector3, mid: Vector3, who: Array) -> void:
	if home.is_empty(): home=[m.yaw,m.pitch,m.focus,m.ppu]
	if speed>=4: m.cam_to(home[0],home[1],mid*.6,home[3],.3); return
	var d = b-a; var y = rad_to_deg(atan2(-d.z,d.x)); y=home[0]+wrapf(y-home[0],-90,90); y=home[0]+clampf(y-home[0],-62,62)
	# whatever stands between the camera and the fight steps out of the shot
	unhide(); var back = Vector3(sin(deg_to_rad(y)),0,cos(deg_to_rad(y))); var side_ = Vector3(back.z,0,-back.x)
	for p in m.props: hide_if(p,p.position-mid,back,side_,.35)
	for u in us: if u.alive and not who.has(u): hide_if(u.n,u.pos-mid,back,side_,.5)
	m.cam_to(y,-15.0,mid+Vector3(0,.9,0),minf(m.view.size.x/4.6,110.0),.45)
var hidden := []
func hide_if(n: Node3D, d: Vector3, back: Vector3, side_: Vector3, near: float) -> void:
	if d.dot(back)>near and absf(d.dot(side_))<3.4: n.visible=false; hidden.append(n)
func unhide() -> void:
	for n in hidden: if is_instance_valid(n): n.visible=true
	hidden.clear()
var home := []
func go_home() -> void:
	unhide()
	if home.size(): m.cam_to(home[0],home[1],home[2],home[3],.5); home=[]
func roll(A: Array) -> Array:
	var o = []
	for u in A:
		for i in u.st[4]+(1 if u.charged else 0): o.append(randi_range(1,6))
	return o
func top_of(u: U) -> float: return 2.95 if u.k=="revenant" else 3.3 if u.k=="troll" else 3.0 if u.f.mount else 1.7 if u.k=="dwarf" else 2.2
func side_c(s: int) -> Color: return Color("3f77bf") if s==0 else Color("b5402f")
func push(e: U, w: U) -> void:
	var d = e.pos-w.pos; d.y=0; d=d.normalized()
	for l in [INCH,.5,.25]: var p = e.pos+d*l; if free_at(e,p,-.03): e.dest=p; create_tween().tween_property(e.n,"position",p,.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); return
