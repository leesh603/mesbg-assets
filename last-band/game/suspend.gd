extends RefCounted
# A battle in progress, kept on disk at the start of every turn the player takes.
# A phone may drop the page at any moment; the title then offers to go on from that turn.
const FORM = 2
const BATTLE = ["units","index","cycle","ap","spirit","lead","toss","support_used","history","team","commander","arena","omen"]
const VAULT = preload("res://vault.gd")
const RUN = ["trial","custom","faction","opponent","active","job","pending","marked","progress","rescued","cart","warning","rage","goal_met","notes","strength","later"]
const LAND = ["blocks","pits","hills","fires","theme","arena_id","chasm","woods","sky","plan","river","spans","stuff"]
const FORT = ["on","walls","works","stock","gate","gate_max","keep","keep_max","supply","gain","wave","waves","queue","total","ramp","fort","burns","leaked","lost_gate"]
var g
var on = DisplayServer.get_name()!="headless" # keeping a page touches the dice; tests ask for it
var file = "user://battle-v1.dat"
var kept = {}
var last = -9.0

func clear():
	kept = {}
	last = -9.0
	VAULT.drop(file)

# Another battle is begun while an expedition battle waits: the band leaves that field without its dead.
func desert():
	if waiting() and kept.run.active and g.run.state.army.size()>0:
		var r = g.run
		var army = r.state.army.duplicate()
		for i in kept.battle.units.size():
			var u = kept.battle.units[i]
			var k = kept.members[i]
			if k<0 or k>=army.size():
				continue
			var m = army[k]
			m.full = int(u.w)
			if u.hp>0:
				m.scar = maxi(0,int(u.w)-int(u.hp))
			elif u.get("borne",false) or u.safe:
				m.hurt = m.get("hurt",false) or u.get("borne",false)
				m.scar = maxi(0,int(u.w)-1)
			elif not u.fled and not (m.id in r.depot.db.mounts and not g.roster[m.id].hero):
				r.journey.bury(m)
			else:
				m.scar = maxi(0,int(u.w)-1)
		r.journey.lose_flag()
		r.save()
	clear()

func pick(from,names):
	var out = {}
	for n in names:
		out[n] = from.get(n)
	return out

func place(u): return g.units.find_custom(func(v):return is_same(u,v)) if u else -1

func is_unit(v): return v is Dictionary and v.has("serial") and v.has("hooks")

# Fighters remember one another. On paper such a memory is a number, not a second copy;
# `depth` counts the levels on which the fighters themselves are written out.
func seal(v,depth=0):
	if is_unit(v) and depth<=0:
		return {"@":v.serial}
	if v is Dictionary:
		var out = {}
		for key in v:
			if str(key)!="member" and not v[key] is Object:
				out[key] = seal(v[key],depth-1 if not is_unit(v) else 0)
		return out
	if v is Array:
		return v.map(func(e):return seal(e,depth-1))
	return v

func unseal(v,crew):
	if v is Dictionary:
		if v.has("@"):
			return crew.get(v["@"])
		for key in v:
			v[key] = unseal(v[key],crew)
	elif v is Array:
		for i in v.size():
			v[i] = unseal(v[i],crew)
	return v

# Called when a turn of the player's side begins.
func keep():
	var r = g.run
	if not on or r.screen!="" or g.outcome or g.current.evil or g.clock-last<1.0 or not r.active and r.faction<0:
		return
	last = g.clock
	# The same dice wait on the other side, however often the page is closed.
	var dice = randi()
	seed(dice)
	var army = r.state.army
	var page = {form=FORM,king_courage=true,dice=dice,omen_state=g.omens.dice.state,at=int(r.state.cleared),battle=seal(pick(g,BATTLE),3),run=seal(pick(r,RUN)),land=pick(g.land,LAND),fort=seal(pick(r.siege,FORT)),
		tally=seal(r.company.tally),fled=seal(r.company.fled),traps=seal(r.depot.traps),boss=place(r.boss),van=place(g.van),
		members=g.units.map(func(u):return army.find_custom(func(m):return is_same(m,u.get("member")))),
		allies=r.allies.map(func(a):return army.find_custom(func(m):return is_same(m,a))),
		map=r.map.resource_path if r.map else "",auto=g.auto}
	VAULT.write(file,page)

# What waits on disk, if this version of the game can still read it.
func waiting():
	if kept:
		return true
	if not FileAccess.file_exists(file):
		return false
	var f = FileAccess.open(file,FileAccess.READ)
	var page = f.get_var() if f and f.get_length()>8 else null
	if f:
		f.close()
	if not sound(page):
		clear()
		return false
	kept = page
	return true

func sound(page):
	if not page is Dictionary or page.get("form")!=FORM or page.at!=int(g.run.state.cleared) and page.run.active:
		return false
	for pair in [[page.battle,BATTLE],[page.run,RUN],[page.land,LAND],[page.fort,FORT]]:
		if not pair[0].has_all(pair[1]):
			return false
	if not page.battle.units or page.members.any(func(i):return i>=g.run.state.army.size()):
		return false
	var before = g.units
	g.units = []
	var fresh = g.make_unit("aragorn",Vector2i.ZERO)
	g.units = before
	for u in page.battle.units:
		# Older saves predate these transient fields. Resuming at a turn
		# boundary must never replay the previous blow or its landing.
		u.recoil = Vector2.ZERO
		u.landing_cue = false
		if u.id not in g.roster or not u.has_all(fresh.keys()):
			return false
	return page.map!="" and ResourceLoader.exists(page.map)

# The name under the button on the title.
func title():
	var p = kept.run
	var name = g.run.TASKS[p.job.mission] if p.active else (g.run.TRIALS.entry(g.run,int(p.trial)).name if p.trial>=0 else g.run.FACTIONS[p.faction].name)
	if kept.fort.on and kept.fort.fort:
		name = kept.fort.fort.name
	return "%s    ·    %d라운드"%[name,kept.battle.cycle]

# Old mid-battle saves include active buffs and curses. Add only the
# difference in the rider's base profile, once, before the next save.
func restore_courage(page):
	if page.get("king_courage",false):return
	for u in page.battle.units:
		if u.id in g.run.RIDES:
			var previous=3 if u.id=="witchking_fellbeast" else 7
			u.courage+=int(g.roster[u.id].courage)-previous
	page.king_courage=true

func resume():
	var page = kept
	restore_courage(page)
	kept = {}
	var r = g.run
	r.screen = ""
	r.refresh()
	var crew = {}
	for u in page.battle.units:
		crew[u.serial] = u
	for u in page.battle.units:
		for key in u:
			u[key] = unseal(u[key],crew)
		if u.id=="eomer_foot" and u.weapon=="spear":
			u.weapon=g.roster[u.id].weapon
			u.traits=u.traits.filter(func(t):return t!="spear")
		if u.get("unseated",false) and g.JAVELIN.active(u) and not u.bow:
			g.JAVELIN.arm(u,u.id)
	for key in ["run","fort","tally","fled","traps"]:
		page[key] = unseal(page[key],crew)
	for n in RUN:
		r.set(n,page.run[n])
	r.cart_departed = -10.0
	for n in LAND:
		if page.land.has(n): # a battle kept by an older version knows nothing of rivers
			g.land.set(n,page.land[n])
	for n in FORT:
		r.siege.set(n,page.fort[n])
	r.siege.maps = {}
	r.siege.placing = ""
	g.land.siege = r.siege
	r.company.tally = page.tally
	r.company.fled = page.fled
	r.depot.traps = page.traps
	r.map = load(page.map)
	r.blast = {}
	r.retreat = false
	r.allies = page.allies.filter(func(i):return i>=0).map(func(i):return r.state.army[i])
	r.screen = "deploy"
	g.units = []
	g.make_unit("aragorn",Vector2i.ZERO)
	g.prepare()
	# prepare() counts only the placeholder in a skirmish. Preserve the
	# original force sizes used for morale, including arriving reinforcements.
	r.strength = page.run.strength
	r.screen = ""
	for n in BATTLE:
		g.set(n,page.battle[n])
	for i in g.units.size():
		var u = g.units[i]
		if page.members[i]>=0:
			u.member = r.state.army[page.members[i]]
		if g.RANKS.eligible(u.id,u):
			if page.members[i]>=0:
				u.livery = posmod(int(u.member.get("livery",0)),g.RANKS.CUTS.size())
				u.coat = r.depot.appearance(u.member,u.id)
			elif not u.has("livery"):
				u.livery = g.RANKS.assign(g.units,u.id)
			else:
				u.livery = posmod(int(u.livery),g.RANKS.CUTS.size())
		# Times are measured on a clock that has started again.
		for key in u:
			if u[key] is float and (key.ends_with("_at") or key=="died"):
				u[key] = -9.0
	r.boss = g.units[page.boss] if page.boss>=0 else null
	g.van = g.units[page.van] if page.van>=0 else null
	g.current = g.units[g.index]
	g.auto = page.auto
	g.phase = "ready"
	r.curtain = -9.0
	r.ended = -1.0
	g.profile.stale = true
	g.clear_selection()
	g.rebuild()
	g.expect(g.units.map(func(u):return u.id)+r.pending.filter(func(id):return id in g.roster))
	# Ambush entry points and rockfalls draw from a separate stream.
	if page.has("omen_state"):g.omens.dice.state = page.omen_state
	else:g.omens.dice.seed = page.dice
	seed(page.dice)
	for u in g.units:
		if u.id=="smaug" and u.has("wyrm"):
			g.raid=g.WYRM.new()
			g.raid.setup(g,u,true)
			break
	last = g.clock
