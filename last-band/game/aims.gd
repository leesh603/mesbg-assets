extends RefCounted
# How automatic play goes after the task of an expedition battle instead of only the nearest enemy.
# decide() asks steer() for a walk that comes before any fighting, lure() and prize() while it weighs blows,
# and goal() where to go when nobody can be reached.
const RULES = preload("res://rules.gd")
const ZERO = Vector2i(-99,-99)
var g
var r
var task = "" # of the fighter who is deciding, empty when he is on nobody's errand
var mark = ZERO
var foes = []
var men = []
var short = false # the marked tile needs him

func setup(run):
	r = run
	g = run.g

func at(list,c,far=1): return list.filter(func(v):return RULES.distance(v.cell,c)<=far)

# Once per decision.
func brief(u):
	task = ""
	mark = ZERO
	short = false
	if u.evil or not r.active or r.siege.on or r.order(u)!="free" and r.order(u)!="weak" and r.order(u)!="strong":
		return
	men = r.alive(false)
	foes = r.alive(true)
	match r.job.mission:
		"scouting","purge":
			mark = errand(u)
			if mark!=ZERO:
				task = "visit"
		"hold":
			task = "hold"
			mark = r.marked[0]
		"rescue":
			task = "outlast" if r.rescued else "hold"
			mark = r.marked[0]
		"escort":
			mark = r.cart
			var near = men.duplicate()
			near.sort_custom(func(a,b):return RULES.distance(a.cell,mark)*10+a.serial*.1<RULES.distance(b.cell,mark)*10+b.serial*.1)
			task = "ward" if near.slice(0,2).any(func(v):return is_same(v,u)) else "clear"
		"breakthrough":
			task = "through"
		"survive":
			task = "outlast"
	if task=="hold":
		var ours = r.near(men.filter(func(v):return not is_same(v,u)),mark)
		short = ours<=r.near(foes,mark)+(1 if r.job.mission=="hold" else 0)

# Each marked place gets the man with the shortest way; nobody walks alone into a crowd.
func errand(u):
	var pairs = []
	for c in r.marked:
		var crowd = at(foes,c,2).size()
		for v in men:
			if v.bound:
				continue
			pairs.append([RULES.distance(v.cell,c)-int(v.budget)*.4+4*maxi(0,crowd-1),c,v])
	pairs.sort_custom(func(a,b):return a[0]<b[0])
	var taken = []
	var busy = []
	for p in pairs:
		if p[1] in taken or p[2].serial in busy:
			continue
		taken.append(p[1])
		busy.append(p[2].serial)
		if is_same(p[2],u):
			return p[1] if at(foes,p[1],2).size()<=1 or foes.size()<=men.size() or p[1] in g.paths else ZERO
	return ZERO

func odds():
	var worth = func(list):return list.reduce(func(n,v):return n+(6.0+g.roster[v.id].points)*(.4+.6*v.hp/maxf(1,v.w)),0.0)
	return worth.call(men)/maxf(1,worth.call(foes)+6.0*r.pending.size())

# If control would be lost at round end, occupy the ring before chasing a
# distant enemy. Prefer cover and enough spare actions to strike this turn.
func secure(u):
	var best = []
	var least = INF
	for c in g.paths:
		if RULES.distance(c,mark)>1 or c in g.land.fires or g.omens.hot(c) or c in r.warning:continue
		var threats = at(foes,c)
		var score = g.spent[c]+2*threats.size()-2*int(c in g.land.woods)
		if threats and g.spent[c]+3<=g.ap:score -= 6
		if task=="ward":score -= 3*int(c.x>mark.x)
		if score<least:
			best = g.paths[c]
			least = score
	return best

func shelter(u):
	var best = []
	var safest = -INF
	for c in g.paths:
		if c in g.land.fires or g.omens.hot(c) or c in r.warning:continue
		var danger = 0
		var closest = 12
		for v in foes:
			var d = RULES.distance(v.cell,c)
			closest = mini(closest,d)
			danger += int(d<=v.reach)+int(d==1)
		var score = closest*3-danger*5+3*int(c in g.land.woods)-g.spent[c]*.18
		if score>safest:
			best = g.paths[c]
			safest = score
	return best

# The vanguard can pass through any open lane. Reachable goals take
# precedence, then outriders look for a safe full stride along a flank.
func break_line(u):
	var path = []
	var best = -INF
	var finish = g.BOARD.x-1
	var sprint = "mounted" in u.traits or "flying" in u.traits or u.budget>=7
	var released = u.get("crossed",false)
	if released and u.cell.x<finish:return []
	for c in g.paths:
		if c in g.land.fires or c in r.warning or g.omens.hot(c) or c==u.cell:continue
		var score = -g.spent[c]*.4
		if released:
			# Free the gap for those behind. We can hold at the edge
			# if leaving it would expose us to another blade.
			if c.x!=finish-1 or at(foes,c).size()>at(foes,u.cell).size():continue
		elif c.x==finish:
			score += 200
		elif sprint and c.x-u.cell.x>=3 and not u.moved:
			if at(foes,c):continue
			score += 4*c.x
		else:continue
		score -= 4*at(foes,c).size()+at(foes,c,2).size()
		if score>best:
			best = score
			path = g.paths[c]
	return path

func steer(u):
	if u.bound:
		return []
	if task=="outlast" and r.job.mission=="survive" and g.cycle>=r.LAST-2 and men.size()<=3 and not u.moved:
		return shelter(u)
	if task=="hold" and short and r.job.mission=="hold" and RULES.distance(u.cell,mark)>1:
		var adjacent = secure(u)
		if adjacent:return adjacent
	if task=="visit":
		if mark in g.paths and mark!=u.cell:
			return g.paths[mark]
		if at(foes,u.cell).is_empty():
			return toward([mark],u)
	if task=="ward" and RULES.distance(u.cell,mark)>1:
		var walk = secure(u)
		if walk:return walk
	if task=="through":return break_line(u)
	if r.active and u.evil:
		return r.sites.scheme(u)
	if not r.active or r.order(u)!="free" or task in ["hold","ward","clear"]:
		return []
	var side = r.sites.errand(u)
	return side if side else r.realms.errand(u)

# The free tile from which the way is shortest, keeping clear of blades.
func toward(goals,u):
	var way = {}
	for c in goals:
		var f = g.land.field(c,u)
		for k in f:
			way[k] = mini(way.get(k,999),f[k])
	var best = []
	var least = way.get(u.cell,999)-.5
	for c in g.paths:
		if c in g.land.fires or c in r.warning:
			continue
		var d = way.get(c,999)+1.4*at(foes,c).size()
		if d<least:
			least = d
			best = g.paths[c]
	return best

func lure(c,u):
	match task:
		"hold": return (-24 if r.job.mission=="hold" else -8)*int(RULES.distance(c,mark)<=1) if short else 0
		"ward":
			# Keep a guard on the cart while the others clear the road.
			var d = RULES.distance(c,mark)
			if d<=1:return -16-2*int(c.x>mark.x)
			return 8 if RULES.distance(u.cell,mark)<=1 else 0
		"clear":
			var lead = Vector2i(mini(16,mark.x+3),mark.y)
			return -5*int(RULES.distance(c,lead)<=1)
		"through": return 0 if u.get("crossed",false) else -.8*c.x-(10 if c.x>=16 else 0)
	return 0

func prize(v):
	match task:
		"hold": return -10*int(RULES.distance(v.cell,mark)<=1)
		"ward","clear": return -21*int(RULES.distance(v.cell,mark)<=1)-4*int(RULES.distance(v.cell,mark+Vector2i(2,0))<=1)
	return 0

# ZERO: the nearest enemy, as always. His own tile: stay.
func goal(u):
	match task:
		"visit":
			return mark
		"hold":
			if RULES.distance(u.cell,mark)<=1:
				return u.cell if short else ZERO
			return mark if short or at(foes,mark,3) else ZERO
		"ward":
			return u.cell if RULES.distance(u.cell,mark)<=1 else mark
		"clear":
			return Vector2i(mini(16,mark.x+3),mark.y)
		"through":
			return ZERO if u.get("crossed",false) else Vector2i(g.BOARD.x-1,u.cell.y)
		"outlast":
			return u.cell if odds()<1.0 else ZERO
	return ZERO

# A player may point out one foe while the company acts automatically.
# Keep only the serial in the suspended battle. No order survives a new field.
func commandable():
	return r.active and g.auto and r.screen=="" and not g.outcome and g.showcase_index<0 and g.phase not in ["dare","shield","might"]

func priority():
	if not r.active or not g.auto or not r.job.has("priority"):return null
	if r.siege.on and int(r.job.get("priority_wave",-1))!=r.siege.wave:return null
	var serial = int(r.job.priority)
	for u in g.units:
		if u.serial==serial and u.evil and u.hp>0:return u
	return null

func clear_priority():
	if r.active:
		r.job.erase("priority")
		r.job.erase("priority_wave")

func signal_foe(u):
	if not commandable() or not u or u.hp<=0 or not u.evil:return
	if is_same(priority(),u):
		clear_priority()
		g.note("집중 공격 해제")
	else:
		r.job.priority = int(u.serial)
		r.job.priority_wave = int(r.siege.wave)
		g.note("집중 공격  ·  "+u.name)
	g.sound(preload("res://ui_select.wav"),-11)
	g.ground.queue_redraw()

func target_button():
	var who = priority()
	if who:
		signal_foe(who)
		return
	var best = null
	for u in r.alive(true):
		if not best or score(u)>score(best):best = u
	signal_foe(best)

func score(u):
	return 10000*int(u.leader)+1000*int(u.hero)+int(u.points)-u.hp

func order_bonus(u,enemy):
	if u.evil or not r.active or not g.auto or r.order(u)!="free" or task in ["hold","ward","visit","through","outlast"]:return 0
	if not is_same(priority(),enemy) or r.lords.sealed(enemy):return 0
	return 32
