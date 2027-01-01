extends RefCounted
# Horses can be struck too. Whoever wins a duel or hits with a shot chooses between the rider and the beast under him;
# a rider who loses it falls, and fights the rest of the battle on foot. The enemy chooses with his head.
const RULES = preload("res://rules.gd")
const HIDE = {"boar":6,"warg":4,"goat":4,"camel":4,"chariot":6}
const BARDED = ["gondor_knight","dol_amroth_knight","easterling_kataphrakt","morgul_knight","rohan_royal_guard_mounted","numenorean_knight","black_numenorean_mounted"]
const CRAFT = {"easy":.35,"normal":.7,"hard":.9,"despair":1.0}
const NUMBERS = ["f","s","d","a","w","courage","shootValue","budget"]
const NAMES = ["id","name","art","kit","token","mm","weapon","traits","shootRange","bow","reach","role"]
var g
var aimed = false # the player has pointed at the horse

func foot(id):
	var db = g.run.depot.db
	var on = db.rides.find_key(id)
	return on if on else db.mounts.get(id,{}).get("foot","")

func rides(u): return u!=null and "mounted" in u.traits and foot(u.id)!="" and g.roster.has(foot(u.id)) and not u.has("floor") and u.mm<60 and not is_same(u,g.run.boss)

func hide(u):
	var kind = g.run.depot.db.mounts.get(u.id,{}).get("kind","horse")
	var named = u.get("member") is Dictionary and u.member.has("steed")
	return int(HIDE.get("boar" if u.kit=="boar" else ("warg" if u.kit=="wargRider" else kind),4))+int(u.id in BARDED)+int(named)

func need(a,b,shoot): return clampi(RULES.wound(a.pull+a.lit if shoot else a.s,hide(b))-(0 if shoot else RULES.heavy(a)),2,RULES.WORST)
func swings(a,b,shoot,charge): return RULES.shots(a) if shoot else RULES.blows(a,b,charge)
func odds(a,b,shoot,charge): return 1-pow(1-RULES.share(need(a,b,shoot)),swings(a,b,shoot,charge))

# Is the horse the better mark? The rider's life first, then what he loses without it.
func wiser(a,b,shoot,charge):
	var n = float(swings(a,b,shoot,charge))
	var bite = minf(1,RULES.bite(a,b,shoot,charge))*maxi(1,g.profile.top("blow",a,b,shoot))
	var hurt = minf(b.hp,n*bite*(.55 if b.t>0 else 1.0))
	if hurt>=b.hp*.75: # he is as good as dead
		return false
	return odds(a,b,shoot,charge)*(1.15 if b.hero else .5)>hurt*(1.0 if b.hero else 1.3)

func choose(a,b,shoot,charge):
	if not rides(b):
		return false
	if not a.evil and not g.hands_off(a):
		return is_same(a,g.current) and aimed
	return (not a.evil or randf()<CRAFT.get(g.run.state.get("difficulty","normal"),.7)) and wiser(a,b,shoot,charge)

# The wound dice of a blow at the beast.
func strike(a,b,r):
	r.steed = true
	r.threshold = need(a,b,r.ranged)
	r.hits = 0
	r.short = 99
	if a.bound or not r.wins and (r.ranged or b.guard or b.down):
		return
	for i in swings(a,b,r.ranged,r.charge):
		var roll = randi_range(1,6)
		if roll>=r.threshold:
			r.hits += 1
		else:
			r.short = mini(r.short,r.threshold-roll)

# Down he comes: badly on a one, on his feet on a six.
func unhorse(u,by):
	var old = g.roster[u.id]
	var kit = u.kit
	var id = foot(u.id)
	var kept = g.units
	g.units = []
	var was = g.make_unit(u.id,u.cell)
	var now = g.make_unit(id,u.cell)
	g.units = kept
	for key in NUMBERS:
		u[key] = maxi(1,int(u[key])+int(now[key])-int(was[key])) if key!="shootValue" else now[key]
	u.hp = mini(int(u.hp),int(u.w))
	var reach = int(u.reach)-int(was.reach)
	for key in NAMES:
		u[key] = now[key]
	u.reach = maxi(1,int(now.reach)+(reach if now.bow else 0))
	# Apply the optional throwing spear after the base profile swap.
	if g.JAVELIN.active(u):g.JAVELIN.arm(u,id)
	if u.skill==was.skill:
		u.skill = now.skill
		u.powers = now.powers
	if u.get("member") is Dictionary and u.member.has("id"):
		u.coat = g.run.depot.coat(u.member,id) if not g.RANKS.painted(id,int(u.member.get("livery",0))) else "rank_"+id
		if u.coat:
			g.sheets.ask([u.coat])
	else:
		u.coat = ""
	u.charge = false
	u.unseated = true
	g.sheets.ask(g.companies.names([id],g,false),true)
	g.profile.stale = true
	g.memo = []
	var roll = mini(6,randi_range(1,6)+int(g.profile.has(u,"rein")))
	g.dice.cast(u,[roll],2,"착지",roll>=2)
	g.say(u,"낙마",g.RED if not u.evil else g.GOLD)
	g.glow.at_unit(g.glow.SMOKE,u,1.5)
	g.glow.scar(u.cell,"crack")
	g.heard = float(u.cell.x)
	g.foley.play("unseat",-2)
	if kit not in ["wargRider","boar"]:
		g.foley.call_once("horse",-8,2.0)
	g.omens.jolt(7.0)
	if roll<6:
		g.topple(u,true)
	if roll==1 and u.hp>0:
		g.supplies.strike(u,by,3)
	g.history.push_front("%s   낙마"%old.name)
	g.history = g.history.slice(0,10)
