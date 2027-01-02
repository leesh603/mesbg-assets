extends RefCounted
# What the world itself does to a battle. One omen is told a whole round before it comes, so both sides can use or dodge it.
# id -> [name, text, whose luck it is (0 ours, 1 theirs, 2 anybody's), where, does it mark tiles]
const LIST = {
	"eagles":["독수리의 도래","최강 적에게 힘 7 타격 2회  ·  넘어짐",0,"sky",false],
	"horns":["원군의 뿔나팔","아군 전원 다음 행동점 +2",0,"",false],
	"dawn":["여명","적 병사 용기 판정  ·  실패 시 공포",0,"sky",false],
	"kingsfoil":["왕의 풀","표시 칸 상처 +1",2,"",true],
	"screech":["나즈굴의 비명","아군 병사 용기 판정  ·  실패 시 공포",1,"sky",false],
	"drums":["심연의 북소리","적 전원 다음 행동점 +2",1,"",false],
	"mist":["짙은 안개","2라운드 사격 명중 -1",2,"sky",false],
	"rockfall":["낙석","표시 칸 힘 7 타격",2,"stone",true],
	"rear":["후방 기습","표시 칸 적 출현  ·  점유 시 차단",1,"",true],
	"flank":["측면 기습","표시 칸 적 출현  ·  점유 시 차단",1,"",true],
	"wraith":["나즈굴 난입","표시 칸 나즈굴 출현  ·  3라운드 뒤 퇴각",1,"",true],
	"troll":["트롤 난입","표시 칸 트롤 출현  ·  점유 시 차단",1,"",true],
	"crows":["크레바인 떼","아군 전원 다음 행동점 -1  ·  사격 명중 -1",1,"sky",false],
	"chill":["검은 숨결","아군 영웅 의지 · 권능 -1",1,"sky",false]
}
const RAIDS = ["rear","flank","wraith","troll"]
# One great shape out of the dark: the riders on horseback first, on their winged beasts when the war has grown old.
func shape(id):
	var at = int(g.run.state.get("cleared",0))
	if not g.run.active or g.run.job.has("raid"):
		return ""
	if id=="wraith":
		return "" if at<9 else ("nazgul_mounted" if at<20 else "nazgul_fellbeast")
	return "" if at<12 else ["hill_troll","cave_troll","stone_troll"][at%3]
# Who comes out of the dark, by the people we are fighting: fast ones, or ones used to creeping.
const RAIDERS = {
	"mordor":["warg_rider","orc_tracker"],"isengard":["warg_rider_spear","wild_warg","uruk_scout"],"gundabad":["gundabad_warg_rider","wild_warg"],"moria":["moria_goblin","warg"],
	"dol_guldur":["mirkwood_spider","gundabad_warg_rider"],"angmar":["wild_warg","orc_tracker"],"harad":["haradrim_raider","mahud_raider"]
}
const STONE = ["erebor_hall","moria","helms_deep","hornburg","erebor","black_gate","minas_morgul","amon_sul","weathertop","gondolin","gorgoroth","barad_dur","isengard","orthanc","goblin_town"]
const FOLIAGE = Color("7be08a")
var g
var dice = RandomNumberGenerator.new() # its own dice: the battle's stay as they are

func on(): return not g.omen.is_empty() and g.omen.get("id","")!=""
func due(): return on() and g.omen.at==g.cycle+1
func info(): return LIST[g.omen.id]
func tone(side): return [Color("f3c767"),Color("ff7a5c"),Color("8fd6ea")][side]

func fits(id):
	var hall = g.land.arena_id in g.foley.HALLS
	if id in ["wraith","troll"]:
		return shape(id)!=""
	if id in RAIDS:
		return raiders()!=[]
	if id=="crows" or id=="chill":
		return not hall and g.run.active and int(g.run.state.get("cleared",0))>=3
	match LIST[id][3]:
		"sky": return not hall and not (id=="mist" and g.land.sky!="clear") and not (id=="dawn" and g.land.sky in ["dark","eclipse"])
		"stone": return g.land.arena_id in STONE
	return true

# The people most of the enemies belong to, if it sends raiders.
func raiders():
	var count = {}
	for u in g.units:
		if u.evil and RAIDERS.has(u.faction):
			count[u.faction] = count.get(u.faction,0)+1
	var best = ""
	for f in count:
		if not best or count[f]>count[best]:
			best = f
	return RAIDERS[best].filter(func(id):return g.roster.has(id)) if best else []

func lots(first=false):
	g.omen = {}
	if g.run.siege.on or g.run.trial>=0 and g.run.lobby()!="factions" or g.run.boss or g.run.active and g.run.job.has("raid"): # a raid is surprise enough
		return
	if first and g.run.scenes.beats(): # the tale has its own surprise here
		return
	dice.seed = hash([g.land.arena_id,int(g.run.state.get("cleared",0)),g.units.size(),g.units[0].id,g.units.back().id,g.cycle])
	if dice.randf()>(.8 if first else .55):
		return
	var pool = LIST.keys().filter(fits)
	pool += pool.filter(func(k):return k in ["rear","flank"]) # the dark is never far
	var id = pool[dice.randi()%pool.size()]
	g.omen = {id=id,at=g.cycle+(2+dice.randi()%2 if first else 3),cells=[],rung=false}
	if id in RAIDS:
		var kin = [shape(id)] if id in ["wraith","troll"] else raiders()
		var n = 1 if id in ["wraith","troll"] else 2+int(int(g.run.state.get("cleared",0))>=12 and g.run.active)+int(int(g.run.state.get("cleared",0))>=35 and g.run.active)
		var kind = kin[dice.randi()%kin.size()]
		g.omen.crew = range(n).map(func(i):return kind)
		g.sheets.ask(g.companies.names(g.omen.crew,g,false),true)

func hot(c): return on() and g.omen.id=="rockfall" and c in g.omen.cells or g.run.realms.hot(c) or g.run.scenes.hot(c) or g.run.hosts.hot(c)

# Tiles near those who fight, as many of ours as of theirs.
func mark():
	if g.omen.id in RAIDS:
		g.omen.cells = doors()
		return
	var stone = g.omen.id=="rockfall"
	var out = []
	for side in [false,true]:
		var men = g.units.filter(func(u):return u.hp>0 and u.evil==side)
		for i in (4 if stone else 1):
			if not men:
				break
			var who = men[dice.randi()%men.size()]
			var near = g.cells.filter(func(c):return c not in g.land.blocks and c not in g.land.fires and c not in out and g.RULES.distance(c,who.cell)<=(1 if stone else 2) and (stone or not g.occupant(c)))
			if near:
				out.append(near[dice.randi()%near.size()])
	g.omen.cells = out

# A gap behind our line, or at the edge beside it.
func doors():
	var men = g.units.filter(func(u):return u.hp>0 and not u.evil)
	if not men:
		return []
	var mid = men.reduce(func(sum,u):return sum+Vector2(u.cell),Vector2.ZERO)/men.size()
	var spots = []
	if g.omen.id=="rear":
		for y in range(1,10):
			spots.append(Vector2i(0,y))
	else:
		var y = 0 if dice.randf()<.5 else 10
		for x in range(clampi(int(mid.x)-3,0,10),clampi(int(mid.x)+4,4,14)):
			spots.append(Vector2i(x,y))
	spots = spots.filter(func(c):return c in g.cells and c not in g.land.blocks and c not in g.land.fires and not g.occupant(c))
	if not spots:
		return []
	var root = spots[dice.randi()%spots.size()]
	spots.sort_custom(func(a,b):return absi(a.x-root.x)+absi(a.y-root.y)<absi(b.x-root.x)+absi(b.y-root.y))
	return spots.slice(0,g.omen.crew.size())

# At the start of every round: tell what is coming, or let it come.
func turn():
	for u in g.units:
		if u.hp>0 and u.has("leaves") and g.cycle>=u.leaves:
			u.hp = 0
			u.fled = true
			u.died = g.clock
			g.say(u,"퇴각",g.PALE)
			g.glow.at_cell(g.glow.SMOKE,u.cell,1.3)
			g.valor.undo(u)
	if not on():
		if g.omen.has("mist") and g.cycle>=g.omen.mist:
			for u in g.units:
				if not (g.omen.get("ours",false) and u.evil):
					u.foul = maxi(0,u.foul-1)
			g.omen = {}
		elif g.omen.is_empty() and g.cycle%3==0:
			lots()
		return
	if due() and not g.omen.rung:
		g.omen.rung = true
		if info()[4]:
			mark()
		g.foley.play({"eagles":"eagle","drums":"drums","rockfall":"rockfall","rear":"howl","flank":"howl","wraith":"screech","troll":"quake","crows":"dread","chill":"dread"}.get(g.omen.id,"draw"),-9 if g.omen.id in RAIDS else -14)
	if g.omen.at==g.cycle:
		strike()

func shaken(evil):
	for u in g.units:
		if u.hp>0 and u.evil==evil and not u.hero and u.calm<=0 and not g.dice.courage(u,g.profile.nerve(u)):
			u.shaken = true
			g.say(u,"공포",g.RED)

func strike():
	var id = g.omen.id
	var F = g.glow
	var after = {}
	g.omen.came = g.clock
	match id:
		"eagles":
			g.foley.play("eagle",-2)
			var foes = g.units.filter(func(u):return u.hp>0 and u.evil)
			var by = g.units.filter(func(u):return u.hp>0 and not u.evil)
			if foes and by:
				foes.sort_custom(func(a,b):return a.points+30*int(a.hero)>b.points+30*int(b.hero))
				var v = foes[0]
				g.glow.at_unit(F.FINISH,v,1.3)
				g.foley.later(.12,"crush",-2)
				g.omen.on_cell = v.cell
				for i in 2:
					if v.hp>0:
						g.supplies.strike(v,by[0],7)
				if v.hp>0:
					g.topple(v,true)
				jolt(8.0)
		"horns","drums":
			g.foley.play("drums" if id=="drums" else g.foley.HORNS[g.hud.people(g.units.filter(func(u):return not u.evil)[0])][0],-5)
			for u in g.units:
				if u.hp>0 and u.evil==(id=="drums"):
					u.rally += 2
					F.at_unit(F.BLESS,u)
		"dawn":
			g.land.sky = "clear"
			F.flash(Color("ffe6a0"),.5)
			g.foley.play("elven",-9)
			shaken(true)
		"screech":
			F.flash(Color("2a3050"),.55)
			g.foley.play("screech",-3)
			shaken(false)
		"mist":
			F.flash(Color("cfd8e0"),.4)
			for u in g.units:
				u.foul += 1
			after = {mist=g.cycle+2}
		"crows":
			F.flash(Color("15151c"),.5)
			for u in g.units:
				if u.hp>0 and not u.evil:
					u.rally -= 1
					u.foul += 1
			after = {mist=g.cycle+2,ours=true}
		"chill":
			F.flash(Color("20182e"),.55)
			g.foley.play("dread",-2)
			for u in g.units:
				if u.hp>0 and not u.evil and u.hero:
					u.will = maxi(0,int(u.will)-1)
					u.m = maxi(0,int(u.m)-1)
					F.at_unit(F.DREAD,u)
					g.say(u,"의지 · 권능 -1",g.RED)
		"rear","flank","wraith","troll":
			var came = 0
			for i in g.omen.cells.size():
				var c = g.omen.cells[i]
				if g.occupant(c):
					g.say(g.occupant(c),"기습 차단",g.GREEN)
					F.at_cell(F.WARD,c,1.0)
					continue
				var u = g.make_unit(g.omen.crew[i],c)
				u.evil = true
				u.facing = 1
				if id=="wraith": # they strike and are gone again
					u.leaves = g.cycle+3
				if g.run.active:
					u.f += int(int(g.run.state.cleared)>=24)
					u.d += int(int(g.run.state.cleared)>=40)
				F.at_cell(F.SMOKE,c,1.2)
				came += 1
			if came:
				g.run.strength[1] += came
				g.foley.play({"wraith":"screech","troll":"quake"}.get(id,"howl"),-1)
				F.flash(Color("2a0f0c"),.45)
				jolt(5.0)
		"kingsfoil":
			g.sound(preload("res://heal.wav"),-3)
			for c in g.omen.cells:
				F.at_cell(F.BLESS,c,1.2)
				var u = g.occupant(c)
				if u and u.hp<u.w:
					u.hp += 1
					g.say(u,"+1",g.GREEN)
		"rockfall":
			g.foley.play("rockfall",0)
			jolt(12.0)
			var other = g.units.filter(func(u):return u.hp>0)
			for c in g.omen.cells:
				F.scar(c,"crack")
				F.at_cell(F.QUAKE,c,1.1)
				var u = g.occupant(c)
				if u and not "flying" in u.traits:
					var by = other.filter(func(v):return v.hp>0 and v.evil!=u.evil)
					g.supplies.strike(u,by[0] if by else u,7)
	g.history.push_front(LIST[id][0]+"   "+LIST[id][1])
	g.history = g.history.slice(0,10)
	seen = {id=id,at=g.clock,cells=g.omen.cells,cell=g.omen.get("on_cell",g.ZERO)}
	g.omen = after if after else {past=true}

var seen = {} # the omen now playing on the board

func jolt(power):
	if g.run.state.get("shake",true):
		g.shake = power
		g.kick = Vector2.DOWN
		g.kick_at = g.clock
		Input.vibrate_handheld(40)

# ---- drawing
func ground():
	if on() and g.omen.rung and g.run.screen=="":
		for c in g.omen.cells:
			var tint = FOLIAGE if g.omen.id=="kingsfoil" else Color("ff6a4a")
			g.hex(c,tint,.16+.08*sin(g.clock*5),.9,3)

func air():
	if on() and g.omen.rung and g.omen.id=="kingsfoil" and g.run.screen=="":
		for c in g.omen.cells:
			var p = g.pos(c)
			for i in 5: # a small plant with long leaves
				var a = -PI/2+(i-2)*.5+sin(g.clock*1.6+i)*.05
				for k in 5:
					g.draw_rect(Rect2(((p+Vector2(cos(a),sin(a))*(4+k*4))/2).round()*2,Vector2(4,4)),Color("3f8f52") if k<3 else Color("a6f0a0"))
	if not seen:
		return
	var age = g.clock-seen.at
	if age>1.3 or age<0:
		seen = {}
		return
	if seen.id=="rockfall":
		for i in seen.cells.size():
			var p = g.pos(seen.cells[i])
			for k in 7:
				var v = Vector2(((k*53+i*17)%90)-45,-150-(k*37)%120)
				var q = p+v*age+Vector2(0,420*age*age)
				if q.y>p.y+8 and age>.2:
					q.y = p.y+8
				var s = 12-k
				g.draw_rect(Rect2((q/2).round()*2-Vector2.ONE*s/2,Vector2.ONE*s),Color([Color("6e6a66"),Color("4a4744"),Color("96918a")][k%3],1-smoothstep(.7,1.0,age)))
	elif seen.id=="eagles" and seen.cell!=g.ZERO:
		# A great shadow crosses the field, and feathers come down after it.
		var p = g.pos(seen.cell)
		var at = p+Vector2(-760+1900*age,(age-.4)*60)
		var wing = 90+26*sin(age*16)
		for s in [-1,1]:
			g.draw_colored_polygon(PackedVector2Array([at+Vector2(34,0),at+Vector2(-30,s*wing*.42),at+Vector2(-54,s*wing*.5),at+Vector2(-22,0)]),Color(0,0,0,.42))
		g.draw_colored_polygon(PackedVector2Array([at+Vector2(52,0),at+Vector2(10,-9),at+Vector2(-58,-14),at+Vector2(-58,14),at+Vector2(10,9)]),Color(0,0,0,.42))
		for i in 9:
			var q = p+Vector2(((i*47)%120)-60+sin(age*6+i)*14,-120+age*(90+i*9))
			g.draw_rect(Rect2((q/2).round()*2,Vector2(8,4) if int(age*9+i)%2 else Vector2(4,6)),Color(Color("c9a878") if i%2 else Color("8a6a4a"),1-smoothstep(.9,1.3,age)))
