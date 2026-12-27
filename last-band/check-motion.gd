extends SceneTree

func _initialize():
	call_deferred("verify")

func verify():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.run.state.sound=false
	var start=JSON.stringify(g.run.state)
	assert("dain_boar" in g.sheets.details)
	for id in g.sheets.details:
		assert(id in g.SHOWCASE)
		var texture = g.sheets.closeup(id)
		# Freshly drawn entries remain protected until two frames have passed.
		for attempt in 4:
			if texture != null:
				break
			await process_frame
			texture = g.sheets.closeup(id)
		assert(texture != null, id)
		assert(texture.get_size()==Vector2(g.FRAME.x*20,g.FRAME.y*2))
		assert(g.sheets.closeups.size()<=g.sheets.LIMIT)
	assert(g.open_link("?unit=balin&compare=dain"))
	assert(g.compare and g.style_pair)
	g.stage_input(g.CLOSE.get_center())
	assert(g.open_link("?unit=balin&compare=1"))
	assert(g.compare and not g.style_pair)
	g.stage_input(g.CLOSE.get_center())
	for archer in ["mablung","haldir","tauriel","celegorm","celegorm_mounted"]:
		assert(archer in g.BOW_POSES and g.roster[archer].shootRange>0)
	for art in g.SHOWCASE.size():
		var id=g.SHOWCASE[art]
		var unit=g.roster[id]
		if id in ["glorfindel_foot","glorfindel_mounted"]:
			assert(g.DETAILED_POSES[id].get_size()==Vector2(g.FRAME.x*20,g.FRAME.y*2))
		if id in g.BOW_POSES:
			assert(g.BOW_POSES[id].get_size()==Vector2(g.FRAME.x*5,g.FRAME.y))
			var cycle = []
			for t in [0.0,.1,.22,.4,.7]:
				cycle.append(g.BOW_COLUMNS[g.attack_frame(art,t,true)])
			assert(cycle==[4,0,1,2,3])
		assert(g.open_link("?unit="+id+"&pose=special"))
		assert(g.showcase_index==art and g.special_only)
		g.stage_input(g.CLOSE.get_center())
		assert(g.showcase_index==-1 and g.run.screen=="title")
		assert(JSON.stringify(g.run.state)==start)
		var air=g.GIANT.flies(g,art)
		var step=g.GIANT.stride(g,art)
		assert(step>0 and step<=2)
		var poses={}
		var highest=0
		for i in range(61):
			var t=i/60.0
			var frame=g.GIANT.walk_frame(g,art,t*step)
			poses[frame]=true
			var lift=g.GIANT.float_height(g,art,t*step,step)
			highest=maxf(highest,lift)
			assert(lift>=0 and lift<=93)
			if i==0 or i==60:
				assert(is_zero_approx(lift))
			if t<=.8:
				var action=g.attack_frame(art,t,unit.shootRange>0 or art==14)
				assert(action>=0 and action<=7)
				if t>=.38 and t<=.4 and unit.shootRange==0 and art!=14:
					assert(action==2)
		if id in g.GIANT.FELL:
			assert(poses.size()==3 and poses.has(g.GIANT.GLIDE))
			assert(g.GIANT.mount_sheet(id).get_size()==g.GIANT.FELL_CELL*Vector2(4,3))
			assert(g.signals.has_pose(art) and g.signals.has_fall(art))
			for i in 4:
				assert(g.GIANT.walk_frame(g,art,(i+.5)*step/4.0)==[1,10,7,10][i])
		elif id in g.GIANT.EAGLE_LIFT:
			assert(poses.size()==3 and poses.has(6))
			assert(g.GIANT.flight_offset(g,art,1)<0 and g.GIANT.flight_offset(g,art,7)>0)
		else:
			assert(poses.size()==2)
		assert(poses.has(1) and poses.has(7))
		assert(highest>55 if air else highest<=3)
		if id==g.GIANT.WATCHER:
			assert(highest==0)
		else:
			assert(highest>0)
		var salute=g.signals.frame(g,art,.44)
		assert(salute==2 if id==g.GIANT.WATCHER else salute==8)
		assert(g.signals.frame(g,art,.92)==0)
		assert(g.attack_frame(art,.82,unit.shootRange>0 or art==14)==0)
		var count=g.GIANT.preview_strides(g,art)
		assert(count in [2,3])
		assert(is_zero_approx(g.GIANT.float_height(g,art,count*step,count*step)))
	# Check contact and suspension on both generations of mounted art.
	for id in ["glorfindel_mounted","rohan_rider","theoden","eomer","dol_amroth_knight"]:
		var art=g.SHOWCASE.find(id)
		var half=g.GIANT.stride(g,art)*.5
		assert(g.GIANT.walk_frame(g,art,half)==(7 if art<g.ORIGINAL.size() else 1))
		assert(g.GIANT.float_height(g,art,half,half*2)>2.9)
	for id in ["glaurung","scatha","cave_drake"]:
		assert(not g.GIANT.flies(g,g.SHOWCASE.find(id)))
	for id in ["witchking_fellbeast","nazgul_fellbeast","fellbeast","thorondor","smaug"]:
		assert(g.GIANT.flies(g,g.SHOWCASE.find(id)))
	assert(g.GIANT.scale_for(g,g.SHOWCASE.find("ancalagon"))>2)
	assert(g.GIANT.scale_for(g,g.SHOWCASE.find("mumakil"))>2)
	assert(g.HEIGHTS[g.SHOWCASE.find("frodo")]<g.HEIGHTS[g.SHOWCASE.find("gimli")])
	assert(g.HEIGHTS[g.SHOWCASE.find("gimli")]<g.HEIGHTS[7] and g.HEIGHTS[7]<g.HEIGHTS[8])
	print("PASS ",g.SHOWCASE.size()," motion profiles, special cues, attack timing, height and gallery deep links")
	quit()
