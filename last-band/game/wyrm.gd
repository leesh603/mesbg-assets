extends RefCounted
# A telegraphed round is a single order to the whole company. Keep the
# ordinary world cells intact for returning to the expedition. Only the
# decisions at the start of a round travel through suspend.gd.
const View = preload("res://wyrm_view.gd")
const PART = ["화염낭","꼬리","가슴 비늘"]
const MOVE = ["용의 숨결","꼬리 휩쓸기","발톱 강타","심장 노출","초토화 브레스"]
enum { EAST, NORTH, WEST, SOUTH, SKY }
enum { FIRE, TAIL, CLAW, HEART, INFERNO }
const BEARINGS = ["동쪽","북쪽","서쪽","남쪽","공중"]
# Keep attack, target and approach together. A stagger is an extra turn,
# not a skipped pattern. The first circuit teaches all four approaches.
const ROUTE = [
	[EAST,FIRE], [NORTH,FIRE], [WEST,TAIL], [SKY,INFERNO],
	[SOUTH,CLAW], [WEST,FIRE], [EAST,TAIL], [SKY,INFERNO],
	[NORTH,FIRE], [WEST,CLAW], [SOUTH,CLAW], [SKY,INFERNO],
	[EAST,CLAW], [WEST,FIRE]
]
const MAX_ROUNDS = 14
const RESERVE = 12
const WIDTH = 6
const TILES = 24
const CONTACT = .72
const IMPACT = 1.58
const STOP = 2.55
const SKY_HIT = 2.12
const SKY_END = 3.38
var bearing = EAST
var age = 0.0
var clock = 0.0
var threats = []
var view = View.new()
var dragon
var party = []
var state
var chosen = -1
var origin = {}
var danger = []
var pattern = 0
var aim = true
var time = -1.0
var wait = 0.0
var broken = false
var paused = false
var damage = 0
var losses = {}
var start_pos = {}
var feet_at = {}
var hint = ""
var hint_until = 0.0

static func encounter(g):
	return g.run.screen=="deploy" and ((g.run.active and g.run.job.get("boss","")=="smaug") or (not g.run.active and g.run.trial==4))

func visible(g):
	return g.run.screen in ["deploy",""] and g.showcase_index<0 and g.side<0

func setup(g,b,resuming=false):
	dragon = b
	party = g.units.filter(func(u):return not u.evil)
	if resuming:
		state = b.wyrm
	else:
		# Part toughness and wounds depend on the encounter, never on auto.
		var life = 259 if not g.run.active else 15*int(b.w)+50
		var shell = 39 if not g.run.active else 37
		state = {life=life,maximum=life,armor=[shell,shell-4,shell+4],cap=[shell,shell-4,shell+4],
			step=0,opening=false,side=randi_range(0,3),avoided=0}
		b.wyrm = state
		for u in party:u.raid_pos=-1
		deploy()
		if g.run.active and g.run.state.get("auto_start",0)!=0:g.auto=g.run.starts_auto()
	forecast(g)
	age=1.5

func front():
	return party.filter(func(u):return u.hp>0 and u.raid_pos>=0)

func at(cell):
	for u in party:
		if u.hp>0 and u.raid_pos==cell:return u
	return null

func deploy():
	var slots = front().size()
	for u in party:
		if slots>=RESERVE:break
		if u.hp<=0 or u.raid_pos>=0:continue
		var order = [1,13,8,20,7,19,2,14] if u.bow else [4,16,9,21,3,15,10,22]
		for cell in order+range(TILES):
			if not at(cell):
				u.raid_pos = cell
				slots+=1
				break

func launch(g):
	# Smaug fights alone. No offscreen escorts to farm for kills or loot.
	g.units = g.units.filter(func(u):return not u.evil or is_same(u,dragon))
	if g.run.active:
		g.run.pending.clear()
		g.run.warning.clear()
	g.foley.play("beast",-5,.72)
	begin(g)

func begin(g):
	g.current = front()[0]
	g.index = g.units.find(g.current)
	g.phase = "ready"
	g.suspend.last = -9.0
	g.suspend.keep()

func route(step_index,opening):
	if opening:
		var last = ROUTE[posmod(step_index-1,ROUTE.size())][0]
		return [WEST if last==WEST or last==SOUTH else EAST, HEART]
	return ROUTE[step_index%ROUTE.size()]

func next_bearing():
	return route(state.step+int(pattern!=HEART),broken)[0]

func impact():
	return SKY_HIT if pattern==INFERNO else IMPACT

func duration():
	return SKY_END if pattern==INFERNO else STOP

func forecast(g):
	time = -1
	wait = 0
	broken = false
	losses.clear()
	chosen = -1
	hint = ""
	origin.clear()
	for u in front():origin[u.serial]=u.raid_pos
	age=0
	var entry = route(state.step,state.opening)
	bearing = entry[0]
	pattern = entry[1]
	view.offset = view.anchor(bearing)
	aim = pattern<HEART and state.armor[pattern]>0
	danger.clear()
	state.enraged = state.life*2<=state.maximum
	if pattern==HEART:return
	# Broken armour permanently narrows the matching attack, even after
	# a change of direction. The warning and damage use the same snapshot.
	var span = 1+int(aim)+int(state.enraged)
	var crowded = front().size()>8
	for c in TILES:
		var x = c%WIDTH
		var y = floori(c/float(WIDTH))
		var danger_here=false
		match pattern:
			FIRE:
				if bearing==NORTH:
					danger_here=posmod(x-state.side,WIDTH)<span+1
				else:
					danger_here=posmod(y-state.side,4)<span
			TAIL:
				danger_here=distance_to_edge(c)<=span
			CLAW:
				# Two rakes, with a gap between the claws.
				var line=(y if bearing!=SOUTH else x)+state.side
				danger_here=line%3!=0 if span==2 else (line%3==0 if span==1 else (x+y+state.side)%4!=0)
			INFERNO:
				var lane=posmod(x-state.side-floori(state.step/4.0),3)
				danger_here=lane!=0 and not (crowded and lane==1 and y%2==0)
		if danger_here:danger.append(c)
	if pattern==INFERNO and g.run.screen!="deploy":
		g.sound(preload("res://wyrm/wing.wav"),-5,1.,2)

func distance_to_edge(c):
	var x=c%WIDTH
	var y=floori(c/float(WIDTH))
	match bearing:
		EAST:return WIDTH-1-x
		WEST:return x
		NORTH:return y
		SOUTH:return 3-y
	return 9

func reach(u):
	return (3 if "mounted" in u.traits or "flying" in u.traits else 2)+int(pattern==INFERNO)

func can_move(u,c):
	var src = origin[u.serial]
	return c>=0 and c<TILES and not at(c) and absi(c%WIDTH-src%WIDTH)+absi(floori(c/6.0)-floori(src/6.0))<=reach(u)

func power(u,c):
	var distance=distance_to_edge(c)
	var ranged=u.bow or "flying" in u.traits
	if pattern==INFERNO and not ranged:return 0
	if pattern!=HEART and not ranged and distance>=(2 if bearing in [NORTH,SOUTH] else 3):return 0
	var n = 1+mini(4,int(u.a))+int(u.s>=4)+int(u.hero)
	if ranged:n+=int(distance>=3)
	else:n+=int(distance==0)
	if pattern==HEART and u.id=="bard":n+=6
	return n+state.get("rally",0)

func force():
	var total = 0
	for u in front():total+=power(u,u.raid_pos)
	return total

func hit(total):
	if pattern==HEART:return total*2
	return roundi(total*.6) if aim else total

func cut(total):
	return aim and total>=state.armor[pattern]

func report(g,s):
	hint = s
	hint_until = clock+2.0

func move(g,u,c):
	start_pos[u.serial] = u.raid_pos
	feet_at[u.serial] = clock
	u.raid_pos = c

func automate(g):
	# The normal attack-first policy seeks maximum immediate damage. It
	# will escape when it can do so without giving up its attack. No
	# special damage multiplier, forced misses or hidden boss bonus.
	for u in front():
		var target = u.raid_pos
		var best = -100
		for c in TILES:
			if c!=u.raid_pos and not can_move(u,c):continue
			var score = power(u,c)*3-int(c in danger)*(5 if u.hp<=1 else 2)
			if score>best or (score==best and c==u.raid_pos):
				best=score
				target=c
		if target!=u.raid_pos:move(g,u,target)
	aim = aim and (cut(force()) or front().filter(func(u):return u.raid_pos in danger).size()>=4)
	commit(g)

func commit(g):
	chosen = -1
	hint = ""
	time = 0
	threats = front().filter(func(u):return u.raid_pos in danger)
	damage = hit(force())
	g.foley.play("sweep",-10)
	if front().any(func(u):return u.bow):g.foley.later(.26/g.speed,"loose",-9)

func strike(g):
	var n = force()
	if aim:
		broken=cut(n)
		state.armor[pattern]=maxi(0,state.armor[pattern]-n)
	state.life=maxi(0,state.life-damage)
	dragon.hp=ceili(dragon.w*float(state.life)/state.maximum)
	if damage:g.foley.play("iron" if aim else "pierce",-8,.82)
	if broken or not state.life:
		g.foley.play("rockfall",-4)
		g.foley.later(.18,"beast",-6,.72)
	elif pattern in [FIRE,INFERNO]:
		g.sound(preload("res://wyrm/inhale.wav"),-6,.86 if pattern==INFERNO else 1.,2)
	elif pattern==TAIL:
		g.foley.play("aircut",-9,.63)

func incoming():
	if pattern==INFERNO:return 3
	if pattern==HEART:return 0
	return 1+int(state.enraged and state.armor[pattern]>0)

func retaliation(g):
	if broken or pattern==HEART or state.life<=0:return
	if pattern in [FIRE,INFERNO]:
		g.sound(preload("res://wyrm/furnace.wav"),-3 if pattern==INFERNO else -5,.84 if pattern==INFERNO else 1.,2)
	else:
		g.sound(preload("res://wyrm/tremor.wav"),-4,1.08 if pattern==TAIL else .89,2)
	for u in front():
		if u not in threats:
			state.avoided+=1
			continue
		var n = incoming()
		losses[u.serial]=mini(n,u.hp)
		u.hp=maxi(0,u.hp-n)
		if not u.hp:
			u.died=g.clock
			dragon.kills+=1
			if g.run.active:g.run.felled(dragon,u,{})

func finish(g,won):
	if won:
		var best = front()[0]
		for u in front():
			if power(u,u.raid_pos)>power(best,best.raid_pos):best=u
		best.kills+=1
		dragon.died=g.clock
		if g.run.active:g.run.felled(best,dragon,{ranged=best.bow})
	if g.run.active:g.run.finish(won)
	else:
		g.outcome = "승리" if won else "패배"
		g.run.record_trial()
	g.run.notes.push_front(["부위 파괴 %d / 3   ·   회피 %d회"%[state.armor.count(0),state.avoided],won])
	if not won:g.run.notes.push_front(["%s   ·   남은 체력 %d"%["시간 초과" if front() else "전멸",state.life],false])

# Spend real seconds up to each cue, including frames straddling a rate
# change. The company strikes at full game speed. The dragon needs time
# to gather weight, sustain contact, then clear the board for orders.
func advance(at,seconds,speed):
	if speed==1:return at+seconds
	var sky=pattern==INFERNO
	var hit_at=impact()
	var limits=[CONTACT,hit_at-(.44 if sky else .24),hit_at+.25]
	var rates=[float(speed),1.65 if sky else 1.92,1.35]
	for i in limits.size():
		if at>=limits[i]:continue
		var cost=(limits[i]-at)/rates[i]
		if seconds<cost:return at+seconds*rates[i]
		seconds-=cost
		at=limits[i]
	return at+seconds*(1.7 if sky else 1.9)

func step(g,delta):
	if paused or g.outcome:return
	var seconds=delta/g.speed
	clock+=seconds
	if g.run.screen:return
	age+=seconds
	wait+=seconds
	if time<0:
		var ready=maxf(.84,1.82/g.speed) if pattern==INFERNO else maxf(.46,1.05/g.speed)
		if g.auto and wait>=ready:automate(g)
		return
	var before = time
	time=advance(time,seconds,g.speed)
	if before<CONTACT and time>=CONTACT:strike(g)
	if before<impact() and time>=impact():retaliation(g)
	if time<duration():return
	if not state.life or not party.any(func(u):return u.hp>0) or g.cycle>=MAX_ROUNDS:
		finish(g,state.life==0)
		return
	state.rally=0
	if not broken and pattern!=HEART and not threats:
		state.rally=2 if pattern==INFERNO else 1
	if pattern!=HEART:
		state.step+=1
		state.side=(state.side+1)%4
	state.opening=broken
	g.cycle+=1
	deploy()
	forecast(g)
	begin(g)

func tap(g,p):
	if paused:
		if View.CONTINUE.has_point(p):paused=false
		elif View.LEAVE.has_point(p):
			paused=false
			if g.run.active:g.run.withdraw()
			else:
				g.suspend.clear()
				g.run.screen=g.run.lobby()
		return
	if View.MENU.has_point(p):
		if g.run.screen=="deploy":
			if g.run.active:g.run.open_map()
			else:g.run.screen=g.run.lobby()
		else:paused=true
		return
	if View.SPEED.has_point(p):
		g.speed=g.speed%3+1
		return
	if View.AUTO.has_point(p):
		g.auto=not g.auto
		wait=0
		return
	if time>=0:return
	if View.GO.has_point(p):
		if g.run.screen=="deploy":g.run.fight()
		else:commit(g)
		return
	if View.AIM.has_point(p) or view.focus.distance_to(p)<56 and view.pick(p)<0:
		if pattern<HEART and state.armor[pattern]>0:aim=not aim
		return
	if View.UNDO.has_point(p):
		for u in front():u.raid_pos=origin[u.serial]
		feet_at.clear()
		chosen=-1
		return
	var cell = view.pick(p)
	if cell<0:return
	var unit = at(cell)
	if unit:
		chosen=-1 if chosen==cell else cell
		hint=""
	elif chosen>=0:
		var mover = at(chosen)
		if not can_move(mover,cell):
			report(g,"시작 위치에서 %d칸까지 이동 가능"%reach(mover))
			return
		move(g,mover,cell)
		g.foley.footstep(mover.art,false)
		chosen=-1
		hint=""
	else:report(g,"먼저 이동할 아군을 선택하세요")
