extends RefCounted
# A single litter is available to the company in a field battle. Touching
# the hex is not enough: the walker has to survive traps and stop there.
const GREEN = Color("93f5a9")
const DARK = Color("0b231d")
const ROOT = Color("367156")

static func fallen(r,v):
	if not r.active or r.siege.on or r.job.get("carried",false):return
	if v.evil or v.hp>0 or v.safe or v.fled or v.get("guest",false):return
	if not v.has("member") or not r.among(v.member,r.state.army):return
	# A dismounted trooper will already come back on foot.
	if not v.hero and v.member.id in r.depot.db.mounts:return
	var rank = 1000*int(v.hero)+r.worth(v.member)
	var old = r.job.get("litter",{})
	if old and old.until>=r.g.cycle and old.rank>=rank:return
	r.job.litter = {at=v.cell,until=r.g.cycle+1,who=v.serial,rank=rank}
	r.g.say(v,"전우 구조",GREEN)

static func mark(r):
	if not r.active or not r.job.has("litter") or r.g.outcome:return null
	var e = r.job.litter
	return e if e.until>=r.g.cycle else null

static func patient(r,e):
	for u in r.g.units:
		if u.serial==e.who and u.hp<=0 and not u.safe and not u.fled and u.cell==e.at:return u
	return null

static func carry(r,u):
	var e = mark(r)
	if not e or u.cell!=e.at or u.hp<=0 or u.evil:return false
	var v = patient(r,e)
	if not v:return false
	r.job.erase("litter")
	r.job.carried = true
	v.safe = true
	v.borne = true
	var g = r.g
	g.memo.clear()
	g.say(u,"구조 성공",GREEN)
	g.glow.at_cell(g.glow.BLESS,e.at,.85)
	g.foley.play("seal",-13,.92)
	var event = "%s → %s 구조"%[u.name.split("(")[0],v.name.split("(")[0]]
	g.history.push_front(event)
	g.history = g.history.slice(0,10)
	r.notes.append([event+"  ·  치료 필요",true])
	return true

# A leaf of kingsfoil. A second light on the stalk goes out after
# round one. Keep the hex and the stem visible beneath the fallen man.
static func leaf(canvas,p,k,lights):
	p = p.round()
	var rows = [
		"       ###", "     ##++#", "   ##+**+#", "  #+***=+#",
		" #+***=++#", " #+**=++# ", " #+*=+++# ", " #+=++##  ",
		" #=###    ", "#=#       "]
	var inks = {"#":DARK,"+":GREEN,"*":Color("edf9cc"),"=":ROOT}
	for y in rows.size():
		var row = rows[y]
		for x in row.length():
			if row[x]!=" ":canvas.draw_rect(Rect2(p+Vector2(x-5,y-5)*k,Vector2.ONE*k),inks[row[x]])
	for i in 2:
		var dot = Rect2(p+Vector2(i*4-3.5,5.5)*k,Vector2(3,2)*k)
		canvas.draw_rect(dot.grow(k*.5),DARK)
		canvas.draw_rect(dot,GREEN if i<lights else ROOT)

static func ground(r):
	var e = mark(r)
	if not e or r.screen!="":return
	var g = r.g
	g.hex(e.at,GREEN,.22+.1*sin(g.clock*5),.96,3)
	leaf(g.ground,g.pos(e.at)+Vector2(0,-14+roundi(2*sin(g.clock*4))),3,1+e.until-g.cycle)
