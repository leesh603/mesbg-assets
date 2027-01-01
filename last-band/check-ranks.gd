extends SceneTree
# Run with a graphics device to also exercise every alternate cel in both
# directions. Optional argument after -- is an existing screenshot folder.
const Rank = preload("res://ranks.gd")
var g
var panel
var lineup = []
var action = 0
var face = 1
var folder = ""

func _initialize():call_deferred("check")

func check():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.reset()
	var n = 0
	var stances = 0
	for id in g.roster:
		var unit = g.roster[id]
		if not Rank.eligible(id,unit):continue
		assert(not unit.hero)
		n+=1
		g.units.clear()
		for j in 6:
			var u = g.make_unit(id,Vector2i(j,1))
			assert(u.livery==j,id)
			assert(u.art>=0,id)
		if Rank.waiting(id,2) or Rank.waiting(id,1):stances+=1
	for id in Rank.PAINTED+Rank.LOW+Rank.READY:
		assert(Rank.eligible(id,g.roster[id]),id)
		if id in Rank.PAINTED:
			var strip = g.sheets.strip("rank_"+id)
			assert(strip.get_size()==Vector2(3200,240))
			var img = strip.get_image()
			var images = {}
			for j in 10:
				var cell = img.get_region(Rect2i(320*j,0,320,240))
				var box = cell.get_used_rect()
				assert(box.size.y>44 and box.end.y==228 and box.position.x>0 and box.end.x<320,id+str(box))
				images[hash(cell.get_data())]=1
			assert(images.size()==10,id)
	var r = g.run
	r.file = "user://rank-check.json"
	r.state = {}
	r.fresh()
	r.state.sound = false
	r.state.draft = false
	r.enlist("aragorn")
	assert(not r.state.army[0].has("livery"))
	for j in 4:
		r.enlist("rohan_rider")
		r.state.army.back().field = true
		assert(r.state.army.back().livery==j)
	r.state.army.remove_at(2)
	r.enlist("rohan_rider")
	assert(r.state.army.back().livery==1)
	r.state.army.back().erase("livery")
	r.refresh()
	assert(r.state.army.back().livery==1)
	r.camp()
	r.start()
	r.fight()
	var riders = g.units.filter(func(u):return u.id=="rohan_rider" and not u.evil)
	assert(riders.size()>=2)
	for u in riders:
		assert(u.livery==u.member.livery)
		assert(u.coat==r.depot.appearance(u.member))
		assert(u.coat.begins_with("rank_")==Rank.painted(u.id,u.livery))
	var v = g.online
	v.g = g
	v.state = {units=[]}
	for i in 3:
		v.state.units.append({id="mt_swordshield",side=0})
		v.state.units.append({id="orc_sword",side=1})
	var snapshot = v.state.duplicate(true)
	v.fx.remember(v)
	assert(v.fx.looks.map(func(l):return l.livery)==[0,0,1,1,2,2])
	v.fx.remember(v)
	assert(v.state==snapshot and v.fx.looks[3].livery==1)
	print("PASS %d troop types, %d additional stances, %d painted rows, roster, field and duel"%[n,stances,Rank.PAINTED.size()])
	if DisplayServer.get_name()=="headless":
		quit()
		return
	if OS.get_cmdline_user_args():folder=OS.get_cmdline_user_args()[0]
	g.reset()
	g.units.clear()
	for k in 6:
		for side in 2:
			for j in 2:
				var id = Rank.PAINTED[k+6*side]
				g.make_unit(id,Vector2i((0 if not side else 9)+j*2+(k%2)*4,1+floori(k/2.0)*4))
	g.prepare()
	g.clock = 2.35
	g.hud.hide()
	g.queue_redraw()
	await RenderingServer.frame_post_draw
	capture("battle")
	g.hide()
	panel = Node2D.new()
	root.add_child(panel)
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.draw.connect(draw_pairs)
	for ids in [Rank.PAINTED,["mt_spear","dwarf_ranger","elf_bow","rohan_spear","iron_guard","numenorean_warrior","orc_spearman","goblin_shield","uruk_berserker","uruk_pike","black_guard","cave_troll"]]:
		g.units.clear()
		lineup.clear()
		for id in ids:
			for j in 3:lineup.append(g.make_unit(id,Vector2i(j,0)))
		for j in (10 if ids==Rank.PAINTED else 1):
			action=j
			for d in [1,-1]:
				face=d
				panel.queue_redraw()
				await RenderingServer.frame_post_draw
				if d==1 and j in [0,2]:capture(("troops" if ids==Rank.PAINTED else "stances")+str(j))
	print("PASS rendered comparison of all 120 new poses in both directions")
	quit()

func capture(label):
	if folder:assert(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK)

func draw_pairs():
	panel.draw_rect(Rect2(0,0,1280,720),Color("141e26"))
	for i in lineup.size():
		var u = lineup[i]
		var at = Vector2(72+(i%9)*140,166+floori(i/9.0)*178)
		if i%3==0:
			panel.draw_rect(Rect2(at-Vector2(68,157),Vector2(413,166)),Color("233139"))
		panel.draw_set_transform(at,0,Vector2(1,.2))
		panel.draw_circle(Vector2.ZERO,45,Color("111b21"))
		panel.draw_set_transform(Vector2.ZERO)
		u.size = (.97 if action else 1.25)/g.GIANT.scale_for(g,u.art)
		g.body(panel,u,action,at,face,Color.WHITE,0,0,false,u.serial if not action else -1)
