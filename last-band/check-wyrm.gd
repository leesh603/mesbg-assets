extends SceneTree

var g
var r
func _initialize():call_deferred("go")

# A player who reads the warning. Use real controls, including turns where
# saving a swordsman costs his entire attack.
func evade(a):
	for u in a.front():
		var target=u.raid_pos
		var best=-200
		for c in a.TILES:
			if c!=u.raid_pos and not a.can_move(u,c):continue
			var n=a.power(u,c)*3-int(c in a.danger)*100
			if n>best or (n==best and c==u.raid_pos):
				best=n
				target=c
		if target!=u.raid_pos:
			g.tap(a.view.point(u.raid_pos))
			g.tap(a.view.point(target))
			assert(u.raid_pos==target)
	if a.aim and a.force()>=a.state.life:g.tap(a.View.AIM.get_center())
	g.tap(a.View.GO.get_center())

func play(manual,s):
	var a=g.raid
	g.speed=s
	g.auto=not manual
	for tick in 240:
		if manual and a.time<0:evade(a)
		g._process(.4)
		if g.outcome:break
	assert(g.outcome)
	return [g.outcome,g.cycle,a.state.life,a.state.armor,a.front().size()]

func check_cadence():
	var a=preload("res://wyrm.gd").new()
	for blast in [false,true]:
		a.pattern=a.INFERNO if blast else a.FIRE
		for hz in [15,30,60,120]:
			var dt=1./hz
			var anim=0.
			var real=0.
			var impact_time=0.
			while anim<a.duration() and real<4.:
				var prev=anim
				anim=a.advance(prev,dt,3)
				real+=dt
				if prev<a.CONTACT and anim>=a.CONTACT:assert(absf(real-.24)<=dt+.0001)
				if prev<a.impact() and anim>=a.impact():impact_time=real
			assert(impact_time>(1.1 if blast else .7))
			assert(real>(1.75 if blast else 1.2) and real<(2.16 if blast else 1.5))
			assert(is_equal_approx(anim,a.advance(0,real,3)))
		assert(is_equal_approx(a.advance(0,a.duration(),1),a.duration()))
		assert(is_equal_approx(a.advance(a.advance(0,.24,3),.1,1),a.CONTACT+.1))
		print("PASS 3x contact, windup, counter, recovery at 15–120 Hz, blast=",blast)

func go():
	check_cadence()
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.suspend.on=false
	r=g.run
	r.file="user://test-smaug.json"
	r.fresh()
	r.state.sound=false
	r.refresh()
	seed(7631)
	var wins=[0,0]
	for manual in [true,false]:
		for side in 4:
			r.skirmish(0,2,4)
			var a=g.raid
			assert(g.raiding() and a.front().size()==6)
			a.state.side=side
			a.forecast(g)
			g.tap(a.View.GO.get_center())
			var end=play(manual,1)
			wins[int(manual)]+=int(end[0]=="승리")
			if manual:assert(end[3].count(0)>=2)
			r.skirmish(0,2,4)
			g.raid.state.side=side
			g.raid.forecast(g)
			r.fight()
			assert(end==play(manual,3))
	print("Trial victories, auto / evade out of four ",wins)
	assert(wins[0]<=1 and wins[1]==4)
	g.speed=1
	g.suspend.file="user://test-wyrm-suspend.dat"
	g.suspend.on=true
	r.skirmish(0,2,4)
	var raid=g.raid
	var u=raid.front()[0]
	var source=u.raid_pos
	var target=source-1
	var go=raid.View.GO.get_center()
	g.tap(raid.view.point(source))
	g.tap(raid.view.point(target))
	assert(u.raid_pos==target)
	g.tap(raid.View.UNDO.get_center())
	assert(u.raid_pos==source)
	g.tap(go)
	g.tap(raid.View.MENU.get_center())
	g.tap(go)
	g._process(5.)
	assert(raid.time<0 and g.cycle==1)
	g.tap(raid.View.CONTINUE.get_center())
	evade(raid)
	g._process(2.6)
	assert(g.cycle==2 and raid.state.armor[0]<raid.state.cap[0])
	var save=raid.state.duplicate(true)
	var places=raid.front().map(func(v):return v.raid_pos)
	assert(g.suspend.waiting())
	g.suspend.resume()
	assert(g.raiding() and g.cycle==2 and g.raid.pattern==raid.BITE)
	assert(g.raid.state==save and g.raid.front().map(func(v):return v.raid_pos)==places)
	# Play to the first inferno. A suspended inferno must restore the exact
	# attack mask, charge, HP and positions rather than roll new shelter.
	while g.raid.pattern!=raid.INFERNO and g.cycle<7:
		evade(g.raid)
		g._process(3.)
	assert(g.raid.pattern==raid.INFERNO)
	save=g.raid.state.duplicate(true)
	var mask=g.raid.danger.duplicate()
	assert(g.suspend.waiting())
	g.suspend.resume()
	assert(g.raid.pattern==raid.INFERNO and g.raid.state==save and g.raid.danger==mask)
	assert(play(true,3)[0]=="승리" and not g.suspend.waiting())
	g.suspend.on=false
	check_routes()
	g.suspend.on=true
	seed(11)
	r.fresh()
	r.refresh()
	r.state.sound=false
	r.state.draft=false
	r.state.gold=99999
	r.state.goal=70
	r.state.cleared=34
	r.state.bought=9
	for id in ["aragorn","legolas","gimli","mt_spear","mt_swordshield","gondor_archer","rohan_rider","mt_spear"]:
		if g.roster.has(id):r.enlist(id)
	r.journey.generate()
	r.state.road.col=6
	r.state.road.lane=0
	r.state.road.foiled=true
	r.refresh()
	r.camp()
	r.auto_pick()
	r.start()
	r.fight()
	assert(g.raiding())
	print("campaign ",g.raid.force()," hp ",g.raid.state.life," army ",g.raid.party.size())
	var first=g.raid
	assert(g.suspend.waiting())
	g.suspend.resume()
	assert(g.raid!=first and is_same(g.raid.dragon,r.boss))
	assert(play(true,3)[0]=="승리")
	assert(not g.suspend.waiting())
	assert(r.state.cleared==35)
	print("PASS Smaug")
	quit()

func check_routes():
	g.speed=1
	r.skirmish(0,2,4)
	r.fight()
	var a=g.raid
	var sword=a.front().filter(func(u):return not u.bow)[0]
	var archer=a.front().filter(func(u):return u.bow)[0]
	var attacks={}
	for i in a.ROUTE.size():
		a.state.step=i
		a.forecast(g)
		attacks[a.pattern]=true
		assert(a.view.offset==a.View.ANCHOR)
		for c in a.TILES:
			assert(a.view.pick(a.view.point(c))==c)
			assert(a.power(archer,c)>0)
			var near=c%6>=3 and a.pattern!=a.INFERNO
			assert((a.power(sword,c)>0)==near)
		if a.pattern==a.INFERNO:
			assert(a.danger.size()==16 and not a.aim and a.reach(sword)==3)
			g.tap(a.View.AIM.get_center())
			assert(not a.aim)
	assert(attacks.size()==4)
	# Resolve a deliberately exposed formation across the impact threshold.
	a.state.step=3
	a.state.side=0
	a.forecast(g)
	var starting={}
	for u in a.front():starting[u.serial]=u.hp
	var exposed=a.front().filter(func(u):return u.raid_pos in a.danger)
	assert(exposed.size()>0 and exposed.size()<6)
	g.tap(a.View.GO.get_center())
	g._process(a.impact()-.01)
	for u in a.party:assert(u.hp==starting[u.serial])
	g._process(.02)
	g._process(.18)
	for u in a.party:
		var loss=3 if u in exposed else 0
		assert(u.hp==maxi(0,starting[u.serial]-loss))
	g._process(1.5)
	assert(a.pattern==a.BITE and a.state.rally==0)
	print("PASS fixed board, breath shelter, range, one damage pulse, bite")
