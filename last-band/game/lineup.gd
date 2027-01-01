extends RefCounted
# The order in which the camp shows the band. Only what is seen changes:
# the army itself keeps its order, because its first fighter commands and
# a battle put aside knows its people by their place.
# state.lineup = {by, back}
const WAYS = [["join","합류"],["field","출전"],["hero","영웅"],["points","점수"],["folk","세력"],["role","병과"],["kills","처치"],["wound","부상"]]
const ROLES = ["infantry","archer","support","beast","monster"]

static func by(s): return s.get("lineup",{}).get("by","join")
static func back(s): return s.get("lineup",{}).get("back",false)
static func label(way): return WAYS.filter(func(e):return e[0]==way)[0][1]

# The same way once more turns it round.
static func choose(s,way):
	s.lineup = {by=way,back=not back(s) if by(s)==way else false}

# Places in the army, in the order they are shown.
static func order(r):
	var s = r.state
	var way = by(s)
	var folks = r.g.companies.FACTIONS.keys()
	var keys = []
	for i in s.army.size():
		var m = s.army[i]
		var u = r.g.roster[m.id]
		var hero = -int(u.hero)
		var cost = -r.depot.points(m)
		keys.append({"join":[i],"field":[-int(m.field)],"hero":[hero,cost],"points":[cost],"folk":[folks.find(u.faction),hero,cost],
			"role":[ROLES.find(u.role) if not u.hero else -2,cost],"kills":[-int(m.get("kills",0)),cost],
			"wound":[-int(m.get("hurt",false))*10-r.journey.scars(m)]}[way]+([m.id] if way!="join" and way!="field" else [])+[i])
	var list = range(s.army.size())
	list.sort_custom(func(a,b):
		for k in keys[a].size():
			if keys[a][k]!=keys[b][k]:
				return keys[a][k]<keys[b][k]
		return false)
	if back(s):
		list.reverse()
	return list
