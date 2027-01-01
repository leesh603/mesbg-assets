extends SceneTree
func _initialize():call_deferred("play")

var g
var r
var s
var args
func draw(label):
	for i in 6:
		g.clock += .22
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0]+"/"+label+".png")

func fallen(difficulty,stage,purse):
	r.state = {}
	r.fresh()
	s = r.state
	s.goal = 70
	s.difficulty = difficulty
	s.cleared = stage
	s.draft = false
	s.sound = false
	s.gold = purse
	r.refresh()
	s.tally.fights = stage+1
	r.enlist("boromir")
	r.journey.bury(s.army[0])
	assert(r.slain("boromir"))
	r.camp()

func play():
	args = OS.get_cmdline_user_args()
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	r = g.run
	r.file = "user://qa-rally.json"
	g.suspend.on = false
	seed(13)
	for level in r.LEVELS:
		for stage in [1,14,34,69]:
			for plan in ["line","captain"]:
				fallen(level,stage,87)
				assert(r.screen=="rally" and r.can_rally())
				var n = r.front.tries()
				var terms = r.muster_terms()
				assert(not r.rally("typo"))
				if args and stage==14 and level=="normal" and plan=="captain":
					await draw("banner")
					g.tap(Vector2(820,568))
				else:assert(r.rally(plan))
				assert(not r.rally(plan))
				assert(s.cleared==stage/5*5 and r.front.tries()==n-1 and int(s.grit)==1)
				assert(s.morale==r.journey.MORALE and s.graves.size()==1 and r.slain("boromir"))
				if plan=="line":
					assert(r.screen=="camp" and s.army.size()==terms[0] and r.field_count()>0 and not s.draft)
					assert(s.gold==87+terms[1])
				else:
					assert(r.screen=="hire" and not s.army and s.draft and s.gold==87+terms[1]+terms[2])
					var ids = s.market_units.ids.duplicate()
					r.state = JSON.parse_string(FileAccess.get_file_as_string(r.file))
					s = r.state
					r.refresh()
					assert(r.slain("boromir"))
					if args and stage==14 and level=="normal":
						r.screen = "title"
						await draw("banner-resume")
						g.tap(Vector2(200,324))
					else:r.camp()
					assert(r.screen=="hire" and s.market_units.ids==ids)
					r.recruits.advise()
					r.recruits.confirm()
					assert(r.screen=="camp" and r.field_count()>0 and not s.draft)
				assert(r.points()<=r.limit_points())
				assert(not r.can_rally() and not r.rally(plan))
	fallen("normal",4,r.LEVY)
	assert(r.screen=="hire" and not r.can_rally())
	fallen("normal",4,0)
	s.beaten = r.front.tries()
	r.fold()
	assert(r.screen=="over" and not r.rally("line"))
	print("PASS 32 remusters, kept graves, one retry, old solvent draft, no retries, saved hires")
	g.free()
	quit()
