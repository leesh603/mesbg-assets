extends SceneTree

func _initialize():
	call_deferred("verify")

func verify():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.run.state.sound=false
	check_blade(g)
	check_saddle(g.GIANT.SEAT)
	check_saddle(g.GIANT.SEAT,true)
	check_cloak(g.GIANT.SEAT)
	var large=g.SHOWCASE.filter(func(id):return g.large_detail(g.SHOWCASE.find(id)))
	for id in ["balrog","gothmog_balrog","ancalagon","scatha","glaurung","cave_drake","smaug","morgoth","war_troll","cave_troll"]:
		assert(id in large,id)
	for id in g.GIANT.FELL:assert(id not in large,id)
	print("PASS ",large.size()," large actors use the detail strip at normal zoom")
	var versus=preload("res://versus_view.gd").new()
	for art in g.SHOWCASE.size():
		if g.mounted(art):assert(is_equal_approx(versus.scale_for(g,art),g.GIANT.scale_for(g,art)),g.SHOWCASE[art])
	var start=JSON.stringify(g.run.state)
	var scout = g.SHOWCASE.find("uruk_scout")
	var scout_bow = g.SHOWCASE.find("uruk_scout_archer")
	var berserker = g.SHOWCASE.find("uruk_berserker2")
	var sapper = g.SHOWCASE.find("uruk_sapper")
	assert(g.attack_frame(scout_bow,g.LOOSE-.001,true)==5)
	assert(g.attack_frame(scout_bow,g.LOOSE,true)==2)
	assert(g.attack_frame(scout_bow,.35,true)==6)
	# The release should match the hand on both sides, including riders and
	# short archers. Never leave the nocked cel up once the missile moves.
	assert(g.CUES.ARROW_TIP.size()==50)
	for name in g.CUES.ARROW_TIP:
		var archer = g.SHOWCASE.find(name)
		assert(archer>=0 and g.roster[name].shootRange>0,name)
		var feet = Vector2(100,133)
		var right = g.CUES.arrow_origin(name,feet,1,1.5)-feet
		assert(g.CUES.arrow_origin(name,feet,-1,1.5)==feet+Vector2(-right.x,right.y))
		assert(right.x>0 and right.y<0)
		var nocked = 5 if name=="uruk_scout_archer" else 2
		assert(g.attack_frame(archer,g.LOOSE-.005,true)==nocked,name)
		assert(g.attack_frame(archer,g.LOOSE+.005,true)!=nocked,name)
		var tex = load("res://details/%s.png"%name).get_image()
		var point = Vector2i((g.FOOT+g.CUES.ARROW_TIP[name])*2)+Vector2i(320*nocked,0)
		var found = false
		for y in range(point.y-3,point.y+4):
			for x in range(point.x-3,point.x+4):
				if tex.get_pixel(x,y).a>.5:found = true
		assert(found,"Arrow tip fell outside drawing of "+name)
	for tick in 81:
		assert(g.attack_frame(scout_bow,tick*.01,false)!=5)
	assert(g.attack_frame(scout,.27,false)==2 and g.attack_frame(berserker,.27,false)==5)
	assert(g.attack_frame(scout,.67,false)==0 and g.attack_frame(berserker,.67,false)==6)
	assert(g.attack_frame(sapper,.52,false)==2 and g.attack_frame(sapper,.60,false)==6)
	assert(g.STRIKES.TORCH.size()==g.POSES.size())
	assert(g.STRIKES.style({id="uruk_sapper"})==g.STRIKES.IGNITE)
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
			# Keep the drawn low guard for defence, never as a 55ms shot wind-up.
			assert(cycle==[0,0,1,2,3])
			assert(g.BOW_COLUMNS[4]==4)
		assert(g.open_link("?unit="+id+"&pose=special"))
		assert(g.showcase_index==art and g.special_only)
		g.stage_input(g.CLOSE.get_center())
		assert(g.showcase_index==-1 and g.run.screen=="title")
		assert(JSON.stringify(g.run.state)==start)
		for frame in [1,7]:
			var right=g.GIANT.step_offset(g,art,frame,1)
			assert(g.GIANT.step_offset(g,art,frame,-1)==Vector2(-right.x,right.y))
		if unit.shootRange>0:
			var u=g.make_unit(id,Vector2i(0,0))
			g.current=u
			g.phase="ready"
			g.target={cell=Vector2i(1,0)}
			assert(g.waiting_pose(u)==0)
			g.target.cell=Vector2i(3,0)
			if id in g.BOW_POSES:
				assert(g.waiting_pose(u)==5)
			g.units.pop_back()
			g.target=null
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
				if id!=g.GIANT.WATCHER and g.companies.kit(art) not in ["spider","wolf","bat","eagle","bear"]:
					assert(g.attack_frame(art,t,false)!=4,str(id))
					assert(action!=4,str(id))
				if t>=.38 and t<=.4 and unit.shootRange==0 and art!=14:
					assert(action in [1,7] if g.STRIKES.close_weapon(unit) else action==2)
		if id in g.GIANT.FELL:
			assert(poses.size()==3 and poses.has(g.GIANT.GLIDE))
			assert(g.GIANT.mount_sheet(id).get_size()==g.GIANT.FELL_CELL*Vector2(4,3))
			assert(g.signals.has_pose(art) and g.signals.has_fall(art))
			for i in 4:
				assert(g.GIANT.walk_frame(g,art,(i+.5)*step/4.0)==[1,10,7,10][i])
		elif id in g.GIANT.EAGLE_LIFT:
			assert(not g.GIANT.hovers(g,art))
			for p in [0.0,.03,.97,1.0]:
				assert(g.GIANT.travel_frame(g,art,g.GIANT.route_step(g,art,p,1),p)==0)
				assert(g.GIANT.float_height(g,art,p,1)==0)
			for f in [0,4,9]:assert(g.GIANT.flight_offset(g,art,f)==0)
			assert(g.GIANT.float_height(g,art,.5,1)>60)
			for tick in 101:
				var progress = tick*.01
				var stride = g.GIANT.route_step(g,art,progress,1)
				var wing = g.GIANT.travel_frame(g,art,stride,progress)
				var lift = g.GIANT.route_lift(g,art,progress,1,stride)
				assert(g.GIANT.travel_offset(g,art,wing,1,4.0,lift).y<=lift)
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
		assert(salute==8)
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
	for id in ["glorfindel_mounted","dol_amroth_knight","imrahil_mounted","rohan_rider"]:
		var rider = g.make_unit(id,Vector2i.ZERO)
		rider.charge = true
		var travel = 0.0
		for i in range(40):
			var advance = g.attack_step(rider,i*.01)
			assert(advance>=travel and advance<=.12)
			travel = advance
		assert(travel>0 and is_zero_approx(g.attack_step(rider,.81)))
		g.units.pop_back()
	for id in ["smaug","ancalagon","glaurung"]:
		var dragon = g.SHOWCASE.find(id)
		assert(g.attack_frame(dragon,g.CONTACT,true)==2)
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

# Validate the actual painted edge, including the steep upward special.
func check_blade(g):
	var img = Image.load_from_file("res://flight/witchking_fellbeast.png")
	var cell = Vector2i(g.GIANT.FELL_CELL)
	check_crown(g,img,cell)
	assert(g.GIANT.FLAMES.size()==g.GIANT.GLIDE+1)
	for frame in g.GIANT.FLAMES.size():
		var line = g.GIANT.FLAMES[frame]
		if frame==9:
			assert(line==Vector4.ZERO)
			continue
		var base = Vector2i(frame%4,frame/4)*cell
		for i in 4:
			var p = Vector2(line.x,line.y).lerp(Vector2(line.z,line.w),(i+.5)/4.0)
			var found = false
			for dx in range(-3,4):
				for dy in range(-3,4):
					var c = img.get_pixelv(base+Vector2i(p.round())+Vector2i(dx,dy))
					if c.a>.9 and c.r>.7 and c.g<.73 and c.b<.34:found=true
			assert(found,"Detached blade embers on pose %d"%frame)

# The crown leans with the rider. Check for lit steel at the painted brow
# of each complete pose and measure the saddle chain across the wing beat.
func check_crown(g,img,cell):
	var brow = [
		Vector2i(278,109),Vector2i(289,124),Vector2i(292,175),
		Vector2i(216,132),Vector2i(304,201),Vector2i(236,109),
		Vector2i(310,146),Vector2i(277,124),Vector2i(246,136),
		Vector2i(298,214),Vector2i(282,124)
	]
	assert(brow.size()==g.GIANT.GLIDE+1)
	var flight = []
	for f in brow.size():
		var base = Vector2i(f%4,f/4)*cell
		var glints = 0
		for y in range(-12,5):
			for x in range(-9,8):
				var c = img.get_pixelv(base+brow[f]+Vector2i(x,y))
				if c.a>.9 and c.b>.45 and c.g>.60:glints+=1
		assert(glints>5,"Missing crown on pose %d"%f)
		if f not in [1,7,g.GIANT.GLIDE]:continue
		var bottom = 0
		for y in range(196,221):
			for x in range(240,252):
				var c = img.get_pixelv(base+Vector2i(x,y))
				if c.a>.9 and c.g>.58:bottom=y
		assert(bottom>205)
		flight.append(bottom)
	assert(flight.max()-flight.min()<=4,"Saddle jumps in flight")

func check_saddle(seat,hood=false):
	# Each pose must still cover one whole cell, without folded triangles.
	for frame in 11:
		for factor in ([seat.HOOD_FIELD,seat.HOOD_DUEL] if hood else [seat.FIELD,seat.DUEL]):
			var data=seat.mesh(frame,factor,hood)
			var area=0.0
			for j in range(0,data[0].size(),3):
				var a=data[1][data[0][j]]
				var b=data[1][data[0][j+1]]
				var c=data[1][data[0][j+2]]
				area+=absf((b-a).cross(c-a))*.5
			assert(absf(area-160*120)<.1,"saddle frame %d" % frame)

func check_cloak(seat):
	assert(seat.HOOD_FOLDS.size()==11)
	for hood in [false,true]:
		var folds=seat.HOOD_FOLDS if hood else seat.FOLDS
		assert(seat.REST in folds)
		for close in [false,true]:
			var scale=seat.DUEL if close else seat.FIELD
			if hood:scale=seat.HOOD_DUEL if close else seat.HOOD_FIELD
			for frame in 11:
				if hood:assert(frame in folds)
				var mesh=seat.drape(frame,scale,hood)
				assert(mesh[0].size()>0 and mesh[1].size()==mesh[2].size())
				for index in mesh[0]:assert(index>=0 and index<mesh[1].size())
				if frame not in folds:continue
				for i in seat.PHASES:
					var hem=seat.fabric(frame,close,i,hood)
					assert(hem[0].get_size().is_equal_approx(hem[1].size*3))
					assert(Rect2(-80,-114,160,120).encloses(hem[1]))
					assert(seat.fabric(frame,close,i,hood)[0]==hem[0])
	assert(seat.hems.size()==2*(seat.FOLDS.size()+seat.HOOD_FOLDS.size())*seat.PHASES)
