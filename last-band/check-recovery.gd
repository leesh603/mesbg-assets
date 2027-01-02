extends SceneTree
# A lost battle on the Ring's road: who is saved, what the enemy has paid, and what stands when the act begins anew.
# The old road keeps its own numbers.
var g
var r
var s
func _initialize():call_deferred("go")

func band(stage,level,ring=true):
	r.state = {}
	r.fresh(ring)
	s = r.state
	s.merge({goal=40,draft=false,cleared=stage,difficulty=level,sound=false,gold=0,bought=9},true)
	r.refresh()
	for id in ["aragorn","mt_swordshield","mt_spear","gondor_archer","mt_swordshield","mt_spear","gondor_archer","mt_swordshield","mt_spear","mt_swordshield","gondor_archer","mt_spear","mt_swordshield","mt_spear","mt_swordshield","gondor_archer"]:r.enlist(id)
	r.journey.generate()
	s.road.foiled = true
	r.camp()

func rout(part):
	r.start()
	r.fight()
	var foes = r.alive(true)
	for u in foes.slice(0,int(foes.size()*part)):u.hp = 0
	for u in r.alive(false):u.hp = 0
	r.check()
	assert(g.outcome=="패배")

func said(words): return r.notes.any(func(n):return words in str(n[0]))

func go():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.suspend.on = false
	r = g.run
	r.file = "user://qa-recovery.json"
	seed(77)
	var J = r.journey
	var fights = 0
	for level in r.LEVELS:
		for stage in [7,22,37]:
			band(stage,level)
			var men = r.field_count()
			var cap = r.rescue_limit()
			assert(cap==maxi({"easy":4,"normal":3}.get(level,0),int(men*r.SAVED[level])))
			var whole = J.target(r.threat(stage))
			rout(.6)
			assert(s.army.size()==cap and s.army.all(func(m):return m.hurt) and r.rescue_limit()==0)
			assert(J.worn()>0 and J.worn()<=.6 and said("적 전력 손실"))
			assert(s.cleared==stage and is_equal_approx(J.target(r.threat(stage)),whole*(1-J.worn())))
			# A save made now remembers it.
			var part = J.worn()
			r.save()
			r.state = JSON.parse_string(FileAccess.get_file_as_string(r.file))
			s = r.state
			r.refresh()
			assert(is_equal_approx(J.worn(),part))
			# The next victory settles it.
			if s.army:
				r.camp()
				r.auto_pick()
				r.start()
				r.fight()
				r.finish(true)
				assert(J.worn()==0.0 and s.dent.is_empty() and s.cleared==stage+1)
			# The last flag: back to the start of the act with a band that can fight for it.
			band(stage,level)
			s.morale = 1
			rout(.5)
			assert(s.cleared==stage/5*5 and s.grit==1 and s.dent.is_empty() and not said("적 전력 손실"))
			var due = r.limit_points()*J.RALLY[level]
			var have = s.army.reduce(func(sum,m):return sum+r.depot.points(m),0)
			assert(have>=due*.85 or s.army.size()==24,"%s %d: %d of %d"%[level,stage,have,due])
			assert(r.field_count()>0 and r.points()<=r.limit_points() and J.reserve()<=2)
			fights += 2
		# Nobody left and no money: the page promises what then comes.
		band(22,level)
		s.army = []
		s.graves = [{id="boromir",no=900,x=-1,y=-1,xp=0,battles=0,drills=[],gear=[],hurt=false,scar=0,drill=0}]
		s.gold = 0
		r.camp()
		assert(r.screen=="rally")
		var terms = r.muster_terms()
		assert(r.rally("line") and s.army.size()==terms[0] and terms[0]>=5)
		# An act has one lord, at its end.
		for stage in 40:
			var job = r.RING.stage(r.data.stages[level],stage)
			assert((job.boss!=null and job.boss!="")==(stage%5==4),"%s %d %s"%[level,stage,job.boss])
		band(37,level,false)
		assert(J.reserve()==0 and r.rescue_limit()=={"easy":4,"normal":3}.get(level,0))
		rout(.6)
		assert(not s.has("dent") or s.dent.is_empty())
		assert(J.worn()==0.0 and not said("적 전력 손실"))
	print("PASS ",fights," routs on the Ring's road, saves, last flags, musters, lords in their place, the old road as it was")
	g.free()
	quit()
