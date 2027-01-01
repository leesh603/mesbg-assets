extends SceneTree
# Run from game in an isolated user directory. One seeded fresh encounter per
# stage and difficulty. A load test of tactics, not a model of player purchases.
# --script ../measure-campaign.gd -- /tmp/battles.tsv [runs] [last] [level] [first] [missions,comma,separated or bosses]
const BANDS = [
	["aragorn","mt_swordshield","mt_spear","gondor_archer","gondor_archer","mt_swordshield","rohan_rider","boromir","mt_spear","legolas","dol_amroth_knight","rohan_rider"],
	["theoden","rohan_rider","rohan_rider","gondor_archer","rohan_rider","mt_spear","gondor_archer","imrahil_mounted","rohan_rider","gimli","mt_swordshield","mt_spear"],
	["glorfindel_mounted","mt_spear","gondor_archer","mt_swordshield","mt_spear","gondor_archer","legolas","rohan_rider","gimli","rohan_rider","mt_swordshield","mt_spear"]
]
var missions = []
var tried = 0
var g
var r
func _initialize():call_deferred("go")

func trial(level,stage,run):
	var salt = 20371+stage*523+run*9973
	seed(salt)
	r.state = {}
	r.fresh()
	r.state.merge({difficulty=level,sound=false,music=0,goal=70,draft=false,gold=0,cleared=stage},true)
	r.refresh()
	var room = r.journey.along(r.journey.ROOM,stage)
	r.state.bought = maxi(0,floori((room-r.data.limit)/r.data.step))
	var band = run%BANDS.size()
	var company = BANDS[band].duplicate()
	# Upgrade a ranker at a time once the field limit, not the purse, binds.
	if stage>=20:company.insert(2,["gimli","legolas","imrahil"][band])
	if stage>=35:company.insert(4,["theoden","aragorn","boromir"][band])
	if stage>=50:company.insert(5,"gandalf")
	for id in company:
		if r.field_count()>=r.MAX_ARMY:break
		if g.roster[id].points+r.points()<=r.limit_points():r.enlist(id)
	# Give each fixture the same training purse, leaving no unspent test gold.
	r.state.gold = 55*stage
	for stat in ["a","w","s","d","f"]:
		for m in r.state.army:
			if r.state.gold>=r.drill_cost(m):r.train(m,stat)
	r.state.gold = 0
	r.state.road.foiled = true
	r.refresh()
	if missions and r.job.mission not in missions and not ("bosses" in missions and r.job.boss):return []
	tried += 1
	r.camp()
	r.start()
	assert(r.screen=="deploy" and r.job.n==stage+1)
	var info = [level,stage+1,salt,band,r.job.mission,r.job.boss if r.job.boss else "-",int(r.job.get("elite",false)),r.points(),r.journey.worth(r.job.ids),r.field_count()]
	r.fight()
	g.auto = true
	var phase = [0,0]
	var telegraphs = []
	var seen = -1
	var last_risk = 0
	var last_move = ""
	for step in 8000:
		if r.boss and r.lords.kind():
			last_move = r.lords.kind()
			last_risk = r.lords.risk()
		g._process(2.0)
		if r.boss:
			for i in mini(2,r.rage):
				if not phase[i]:phase[i] = g.cycle
			# Last stable positions before the end-of-round resolution.
			if r.blast and r.blast.at!=seen:
				seen = r.blast.at
				telegraphs.append("%s:%d"%[last_move,last_risk])
		if g.outcome:break
	info.append_array([g.outcome if g.outcome else "timeout",g.cycle,r.alive(false).size(),r.state.gold])
	info.append_array([phase[0],phase[1],r.boss.hp if r.boss else 0,r.alive(false).filter(func(u):return u.hero).size(),",".join(telegraphs)])
	return info

func go():
	var args = OS.get_cmdline_user_args()
	if args.size()>5:missions = Array(args[5].split(",",false))
	var file = FileAccess.open(args[0],FileAccess.WRITE)
	file.store_line("level\tstage\tseed\tband\tmission\tboss\telite\tpoints\tfoe\tunits\tresult\trounds\tsurvivors\tgold\tphase1\tphase2\tboss_hp\theroes\texposure")
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	r = g.run
	r.file = "user://qa-measure.json"
	var runs = int(args[1]) if args.size()>1 else 1
	var stages = int(args[2]) if args.size()>2 else 70
	var levels = [args[3]] if args.size()>3 and args[3]!="all" else r.LEVELS
	var start = int(args[4])-1 if args.size()>4 else 0
	assert(start>=0 and start<stages and stages<=70 and runs>0)
	var stuck = 0
	for level in levels:
		assert(level in r.LEVELS)
		for run in runs:
			for stage in range(start,stages):
				var row = trial(level,stage,run)
				if not row:continue
				file.store_line("\t".join(row.map(func(x):return str(x))))
				if row[10]=="timeout":stuck += 1
				file.flush()
			print(level," complete ",run+1)
	file.close()
	print("Battles ",tried," stalled ",stuck)
	quit(int(stuck>0 or not tried))
