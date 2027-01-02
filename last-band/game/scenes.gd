extends RefCounted
# What the tale remembers of every stop between Bree and the Black Gate. ring_road.stage() numbers them (chapter*5+stop).
# land: the lasting thing of the place instead of the one its map would give (realms.gd): [name, kind], or [] for none.
# beats: [round, kind, name, who, how many, where or strength]. Each is told a round ahead; what it strikes is marked.
# State lies in r.job.scene_at {n: beats done, cells, rung, name, wait}, so a resumed battle knows it.
const LIST = [
	# I
	{land=["달리는 조랑말의 등불","fire"]},
	{land=[],beats=[[2,"help","북부의 순찰자",["ranger_north"],2]]},
	{land=["모기물의 수렁","mire"]},
	{land=[],beats=[[2,"bolt","정상의 흰 섬광",[],2,6],[4,"bolt","정상의 흰 섬광",[],2,6]]},
	{land=["바람마루의 불씨","fire"]},
	# II
	{land=[],beats=[[3,"wave","브루이넨의 분노",[],3,6],[6,"wave","브루이넨의 분노",[],3,6]]},
	{land=["카라드라스의 분노","slide"]},
	{land=[],beats=[[2,"grasp","물속의 감시자",[],3,5],[4,"grasp","물속의 감시자",[],4,5],[6,"grasp","물속의 감시자",[],5,6]]},
	{land=["마자르불의 서","hoard"],beats=[[2,"foe","깊은 곳의 북소리",["moria_goblin","goblin_spear"],3,"rear"],[4,"foe","동굴 트롤",["cave_troll"],1,"flank"]]},
	{land=["크하잣둠의 미스릴","hoard"],beats=[[3,"rout","심연의 불꽃",["goblins"]]]},
	# III
	{land=["님로델의 물소리","heal"]},
	{land=[],beats=[[2,"volley","할디르의 궁수",["galadhrim_bow"],3,4],[4,"volley","할디르의 궁수",["galadhrim_bow"],3,4],[6,"volley","할디르의 궁수",["galadhrim_bow"],3,4]]},
	{land=["동쪽 기슭의 화살","shafts"]},
	{land=[],beats=[[2,"help","메리와 피핀",["merry","pippin"],2],[3,"foe","흩어진 원정대",["uruk_scout"],3,"rear"]]},
	{land=["보는 자리","fire"],beats=[[3,"foe","아몬 헨의 비탈",["uruk_scout","uruk_scout_archer"],3,"flank"]]},
	# IV
	{land=["메두셀드의 불","fire"],beats=[[3,"help","에도라스의 기병",["rohan_rider"],2]]},
	{land=["뿔나팔 성의 봉화","fire"],beats=[[3,"blast","오르상크의 불",[],2,8],[5,"dawn","다섯째 날의 새벽",["rohan_rider"],3]]},
	{land=[],beats=[[3,"help","엔트의 행진",["ent"],1,3]]},
	{land=[],beats=[[3,"wave","터진 댐",[],5,7]]},
	{land=["오르상크의 증기","steam"]},
	# V
	{land=["아몬 딘의 봉화","fire"],beats=[[4,"help","봉화의 응답",["gondor_knight"],2]]},
	{land=[],beats=[[2,"swoop","나즈굴의 급강하",["nazgul_fellbeast"],1,6],[4,"swoop","나즈굴의 급강하",["nazgul_fellbeast"],2,6],[6,"swoop","나즈굴의 급강하",["nazgul_fellbeast"],2,7]]},
	{land=[],beats=[[2,"foe","안두인을 건넌 배",["orc_sword","orc_archer"],3,"flank"],[4,"foe","안두인을 건넌 배",["morannon_orc"],3,"flank"]]},
	{land=[],beats=[[3,"foe","공성탑",["morannon_orc"],4,"near"]]},
	{land=["샘의 뜰","heal"],beats=[[3,"blast","그론드",[],2,8]]},
	# VI
	{land=[],beats=[[3,"rout","섀도팩스의 흰 빛",[]]]},
	{land=[],beats=[[3,"help","백조의 기사",["dol_amroth_knight"],2]]},
	{land=[],beats=[[2,"foe","하라드 기병",["haradrim_raider"],3,"flank"],[4,"foe","하라드 기병",["haradrim_raider"],3,"rear"]]},
	{land=[],beats=[[3,"charge","로히림의 돌격",["rohan_rider"],3,6],[5,"charge","로히림의 돌격",["rohan_rider"],3,6]]},
	{land=["투석기 포격","barrage"],beats=[[3,"help","데른헬름",["eowyn","merry"],2]]},
	# VII
	{land=["죽은 자의 등불","whisper"]},
	{land=[],beats=[[2,"volley","파라미르의 순찰대",["ithilien_ranger"],3,5],[4,"volley","파라미르의 순찰대",["ithilien_ranger"],3,5],[6,"volley","파라미르의 순찰대",["ithilien_ranger"],3,5]]},
	{land=["모르굴의 빛","whisper"]},
	{land=["끝없는 계단의 실","web"]},
	{land=["쉴로브의 실","web"],beats=[[3,"star","에아렌딜의 별빛",[]],[6,"star","에아렌딜의 별빛",[]]]},
	# VIII
	{land=[],beats=[[2,"strife","샤그랏과 고르바그",[],3,5],[4,"strife","샤그랏과 고르바그",[],3,5],[6,"strife","샤그랏과 고르바그",[],3,5]]},
	{land=["운명의 산의 불","lava"]},
	{land=["붉은 눈의 시선","gaze"]},
	{land=[],beats=[[2,"foe","포위망",["morannon_orc"],3,"rear"],[4,"foe","포위망",["warg_rider"],3,"flank"]]},
	{land=["붉은 눈의 시선","gaze"],beats=[[4,"eagles","독수리가 온다",[],2,7],[7,"ring","반지의 최후",[]]]}
]
const TEXT = {
	"help":"%s %d명 참전","dawn":"적 용기 판정  ·  %s %d명 참전","foe":"표시 칸 적 출현  ·  점유 시 차단","wave":"표시 줄 힘 %d 타격  ·  밀림","charge":"표시 줄의 적 힘 %d 타격  ·  넘어짐",
	"bolt":"강적 %d명 힘 %d 타격","volley":"적 %d명 힘 %d 사격","blast":"표시 칸 힘 %d 타격  ·  불길","grasp":"표시 칸 힘 %d 타격  ·  마비","swoop":"표시 칸 아군 힘 %d 타격  ·  넘어짐",
	"rout":"적 병사 용기 판정  ·  실패 시 공포","star":"적장 다음 행동점 -3","strife":"인접한 적끼리 타격  ·  힘 %d","eagles":"강적 %d명 힘 %d 타격 2회","ring":"적 전원 용기 판정  ·  실패 시 도주"
}
const OURS = ["help","dawn","charge","bolt","volley","rout","star","strife","eagles","ring"]
const SOUND = {"help":"host","dawn":"radiance","foe":"host","wave":"flood","charge":"gallop","bolt":"radiance","volley":"volley","blast":"quake","grasp":"flood","swoop":"screech","rout":"dread","star":"radiance","strife":"smite","eagles":"eagle","ring":"collapse"}
const HIT = .26 # from the cue to the blow in the picture
var r
var g
var dice = RandomNumberGenerator.new()
var seen = {} # what is playing on the board: {kind, at, cells, who}

func setup(run):
	r = run
	g = run.g

static func of(job): return LIST[int(job.scene)] if job.has("scene") and job.scene!=null and not job.has("raid") else {}
func now(): return of(r.job) if r.active and not r.siege.on and r.trial<0 else {}
func page(): return r.job.get("scene_at",{})
func beats(): return now().get("beats",[])
func next(): return beats()[int(page().n)] if page() and int(page().n)<beats().size() else []
func due(): return not next().is_empty() and int(next()[0])+int(page().get("wait",0))<=g.cycle+1 and page().get("rung",false)
func cells(): return page().get("cells",[]).map(func(c):return Vector2i(int(c[0]),int(c[1])))
func title(): return next()[2]
func text(): return words(next())
func tone(): return Color("f3c767") if next()[1] in OURS else Color("ff7a5c")
func hot(c): return due() and next()[1] in ["wave","blast","grasp","swoop"] and [c.x,c.y] in page().cells

func words(b):
	var t = TEXT[b[1]]
	match b[1]:
		"help","dawn":
			return t%[g.roster[b[3][0]].name.split("(")[0],b[4]] if b[3].size()==1 else "%s 참전"%(" · ".join(b[3].map(func(id):return g.roster[id].name.split("(")[0])))
		"bolt","volley","eagles": return t%[b[4],b[5]]
		"wave","charge","blast","grasp","swoop","strife": return t%b[5]
	return t

# On the map and before the fight: every different thing the place has in store.
func plan(job):
	var out = []
	var e = of(job)
	if not e or job.mission=="defense":
		return out
	for b in e.get("beats",[]):
		if out.all(func(o):return o[0]!=b[2]):
			out.append([b[2],words(b),b[1] in OURS])
	return out

func lay():
	seen = {}
	if not now():
		return
	r.job.scene_at = {n=0,cells=[],rung=false,wait=0}
	var who = []
	for b in beats():
		who += b[3].filter(func(id):return g.roster.has(id))
	if who:
		g.sheets.ask(g.companies.names(who,g,false),true)

func alive(evil): return g.units.filter(func(u):return u.hp>0 and u.evil==evil)
func bare(c): return c in g.cells and c not in g.land.blocks and c not in g.land.fires and not g.occupant(c)
func put(list): r.job.scene_at.cells = list.map(func(c):return [c.x,c.y])

# At the start of a round: what was told comes, then the next one is told if its round is near.
func turn():
	if not page() or not next():
		return
	if due():
		strike(next())
	if next() and not page().rung and int(next()[0])+int(page().wait)==g.cycle+1:
		tell(next())
	elif next() and not page().rung and int(next()[0])+int(page().wait)<=g.cycle: # two at once: the second a round later
		r.job.scene_at.wait = g.cycle+1-int(next()[0])
		tell(next())

func tell(b):
	r.job.scene_at.rung = true
	dice.seed = hash([r.job.get("twist",""),int(r.job.scene),int(page().n)]) # the same after a battle was put away
	put(mark(b))
	g.foley.play("drums" if b[1]=="foe" else SOUND[b[1]],-16,.8)

func mark(b):
	var out = []
	match b[1]:
		"foe": return doors(b[5],int(b[4]))
		"wave","charge": # rows where most of them stand; for the riders, most of the enemy
			var best = [-999,0]
			var n = int(b[4])
			for y in range(0,g.BOARD.y-n+1):
				var score = dice.randf()
				for u in g.units:
					if u.hp>0 and u.cell.y>=y and u.cell.y<y+n:
						score += 2.0 if u.evil else (1.6 if b[1]=="wave" else 0.0)
				if score>best[0]:
					best = [score,y]
			return g.cells.filter(func(c):return c.y>=best[1] and c.y<best[1]+n and c not in g.land.blocks)
		"blast": # where the wall is held: two of ours, and the ground around them
			for u in pick(alive(false),int(b[4])):
				for c in [u.cell]+g.RULES.neighbours(u.cell):
					if c in g.cells and c not in g.land.blocks and c not in out:
						out.append(c)
		"grasp":
			for side in [false,true]:
				for u in pick(alive(side),int(ceil(b[4]/2.0))):
					out.append(u.cell)
			for u in pick(alive(false),2): # and a tile beside, so standing still is not the only danger
				var near = g.RULES.neighbours(u.cell).filter(func(c):return bare(c) and c not in out)
				if near:
					out.append(near[dice.randi()%near.size()])
		"swoop":
			for u in pick(alive(false),int(b[4])):
				out.append(u.cell)
				for c in g.RULES.neighbours(u.cell).slice(0,2):
					if c in g.cells and c not in g.land.blocks and c not in out:
						out.append(c)
	return out

func pick(list,n):
	var out = []
	var left = list.duplicate()
	while left and out.size()<n:
		out.append(left.pop_at(dice.randi()%left.size()))
	return out

func doors(where,n):
	var men = alive(false)
	if not men:
		return []
	var mid = men.reduce(func(sum,u):return sum+Vector2(u.cell),Vector2.ZERO)/men.size()
	var spots = []
	match where:
		"rear":
			for y in range(1,10): spots.append(Vector2i(0,y))
		"near": # right in the line, over the wall
			for c in g.cells:
				if men.any(func(u):return g.RULES.distance(u.cell,c)==2): spots.append(c)
		_:
			var y = 0 if dice.randf()<.5 else 10
			for x in range(clampi(int(mid.x)-3,0,10),clampi(int(mid.x)+4,4,14)): spots.append(Vector2i(x,y))
	spots = spots.filter(bare)
	if not spots:
		return []
	var root = spots[dice.randi()%spots.size()]
	spots.sort_custom(func(a,b):return g.RULES.distance(a,root)<g.RULES.distance(b,root))
	return spots.slice(0,n)

func first(list): return list[0] if list else null
func strong(n):
	var foes = alive(true)
	foes.sort_custom(func(a,b):return a.points+30*int(a.hero)>b.points+30*int(b.hero))
	return foes.slice(0,n)
func blow(v,by,s):
	if v.hp>0:
		g.supplies.strike(v,by if by and by.hp>0 else v,s)

# The rules run at once, the picture follows: a battle put away in between must not lose a blow.
func wait(_t,what): what.call()

func strike(b):
	var F = g.glow
	var marked = cells()
	var kind = b[1]
	r.job.scene_at.n = int(page().n)+1
	r.job.scene_at.rung = false
	put([])
	seen = {kind=kind,at=g.clock,cells=marked,name=b[2],ours=kind in OURS,who=b[3],aims=[]}
	g.history.push_front(b[2]+"   "+words(b))
	g.history = g.history.slice(0,10)
	if kind in ["help","dawn"] and b[3].any(func(id):return "rohan" in id):
		g.foley.great_horn("rohan")
	elif kind=="charge":
		g.foley.great_horn("rohan")
		g.foley.later(.3,"gallop",-2)
	else:
		g.foley.play(SOUND[kind],-3)
	var ours = first(alive(false))
	var foe = first(alive(true))
	match kind:
		"help": arrive(b[3],int(b[4]),int(b[5]) if b.size()>5 else 0)
		"dawn":
			F.flash(Color("ffe6a0"),.55)
			g.land.sky = "clear"
			g.omens.shaken(true)
			arrive(b[3],int(b[4]),0)
		"foe":
			var came = 0
			for i in marked.size():
				var c = marked[i]
				if g.occupant(c):
					g.say(g.occupant(c),"차단",g.GREEN)
					F.at_cell(F.WARD,c,1.0)
					continue
				var u = g.make_unit(b[3][i%b[3].size()],c)
				u.evil = true
				u.facing = 1
				F.at_cell(F.SMOKE,c,1.2)
				came += 1
			if came:
				r.strength[1] += came
				F.flash(Color("2a0f0c"),.4)
				g.omens.jolt(5.0)
		"wave":
			F.flash(Color("9fd8ff"),.25)
			for c in marked:
				if c in g.land.fires:
					g.land.fires.erase(c)
			for u in g.units.duplicate():
				if u.hp>0 and u.cell in marked and not "flying" in u.traits:
					wait(.15+u.cell.x*.045,func():
						if u.hp<=0:return
						blow(u,foe if not u.evil else ours,int(b[5]))
						if u.hp>0:
							g.arts.push(u,u,1,1)
							g.topple(u))
			g.omens.jolt(8.0)
		"charge":
			for u in g.units.duplicate():
				if u.hp>0 and u.evil and u.cell in marked:
					wait(.35+u.cell.x*.05,func():
						if u.hp<=0:return
						F.at_unit(F.RUSH,u,1.0)
						blow(u,ours,int(b[5]))
						g.topple(u))
			g.omens.jolt(7.0)
		"bolt":
			F.flash(Color("f2f6ff"),.6)
			for u in strong(int(b[4])):
				F.at_unit(F.BOLT,u,1.3)
				blow(u,ours,int(b[5]))
		"volley":
			var foes = alive(true)
			foes.sort_custom(func(a,c):return a.cell.x<c.cell.x)
			for u in pick(foes.slice(0,8),int(b[4])):
				seen.aims.append(u.cell)
				F.scar(u.cell,"arrow")
				wait(HIT,func():blow(u,ours,int(b[5])))
		"blast":
			F.flash(Color("ffb060"),.5)
			g.omens.jolt(14.0)
			for i in marked.size():
				var c = marked[i]
				if i%2==0:
					F.at_cell(F.BLAST,c,.95,(i%4)*.05)
				F.scar(c,"scorch")
				var u = g.occupant(c)
				if u and not "flying" in u.traits:
					blow(u,foe,int(b[5]))
				elif not u and i%4==1 and c not in r.marked and c not in g.land.spans and c not in g.land.woods and c not in g.land.hills:
					g.land.fires[c] = true
		"grasp":
			for c in marked:
				var u = g.occupant(c)
				if u:
					wait(HIT,func():
						if u.hp<=0 or u.cell!=c:return
						blow(u,foe if not u.evil else ours,int(b[5]))
						if u.hp>0 and u.mm<60:
							u.bound = maxi(1,u.bound)
							F.at_unit(F.SNARE,u))
			g.omens.jolt(4.0)
		"swoop":
			F.flash(Color("15151c"),.45)
			for c in marked:
				var u = g.occupant(c)
				if u and not u.evil:
					wait(HIT,func():
						F.at_unit(F.DREAD,u,1.1)
						blow(u,foe,int(b[5]))
						g.topple(u))
		"rout":
			F.flash(Color("ff8a3a") if b[3] else Color("f4f4ff"),.45)
			for u in alive(true):
				if not u.hero and u.mm<60 and u.calm<=0 and not g.dice.courage(u,g.profile.nerve(u)):
					u.shaken = true
					g.say(u,"공포",g.RED)
		"star":
			F.flash(Color("dff2ff"),.6)
			for u in strong(1):
				u.rally -= 3
				F.at_unit(F.BLESS,u,1.6)
				g.say(u,"행동점 -3",g.GREEN)
		"strife":
			var done = []
			for u in alive(true):
				if done.size()>=2*int(b[4]) or u in done or u.hero or u.mm>=60:
					continue
				for v in alive(true):
					if v!=u and v not in done and not v.hero and v.mm<60 and g.RULES.distance(u.cell,v.cell)==1:
						done += [u,v]
						F.at_unit(F.FINISH,v,.9)
						g.say(u,"내분",g.GOLD)
						blow(v,ours,int(b[5]))
						break
		"eagles":
			for u in strong(int(b[4])):
				seen.aims.append(u.cell)
				wait(HIT,func():
					F.at_unit(F.FINISH,u,1.3)
					for i in 2: blow(u,ours,int(b[5]))
					if u.hp>0: g.topple(u,true))
			g.omens.jolt(6.0)
		"ring":
			F.flash(Color("ff5a20"),.8)
			g.omens.jolt(18.0)
			g.land.sky = "clear"
			for u in alive(true):
				if u==r.boss or u.mm>=60:
					u.rally -= 4
					F.at_unit(F.QUAKE,u,1.2)
				elif not g.dice.courage(u,g.profile.nerve(u)):
					wait(.3+.04*(u.cell.x%7),func():
						if u.hp>0: g.legion.flee(u))
	g.profile.stale = true

# Friends of the tale come in from the west. Whoever is already of the company does not come twice.
func arrive(who,n,stay):
	var came = 0
	for i in n:
		var id = who[i%who.size()]
		if g.roster[id].hero and g.units.any(func(u):return r.family(u.id)==r.family(id) and not u.evil):
			continue
		for y in [5,4,6,3,7,2,8,1,9,0,10]:
			var c = first([0,1,2].map(func(x):return Vector2i(x,y)).filter(bare))
			if c==null:
				continue
			var u = r.hoard.guest(id,c,false)
			u.slide = {from=Vector2(-90-90*came,g.pos(c).y),at=g.clock+.2+.18*came,span=.9}
			g.glow.at_cell(g.glow.SMOKE,c,1.2,.95+.18*came)
			g.say(u,"참전",g.GREEN)
			if stay:
				u.leaves = g.cycle+stay
			came += 1
			break

# ---- drawing
func playing(): return not seen.is_empty() and g.clock-seen.at<1.9

func ground():
	if not due() or r.screen!="":
		return
	var tint = {"wave":Color("7cc8ff"),"charge":Color("f3c767"),"grasp":Color("6fd0b0")}.get(next()[1],Color("ff6a4a"))
	for c in cells():
		g.hex(c,tint,.14+.07*sin(g.clock*5),.85,2)

func block(at,size,color): g.draw_rect(Rect2((at/2).round()*2,size),color)
func fighter(id,at,frame,tint=Color.WHITE,flip=false):
	var art = g.SHOWCASE.find(id)
	if art<0 or g.sheet(art)==null:
		return
	g.draw_set_transform(at.round(),0,Vector2(-1 if flip else 1,1))
	g.draw_texture_rect_region(g.sheet(art),Rect2(-g.FOOT,g.FRAME),g.region(art,frame),tint)
	g.draw_set_transform(Vector2.ZERO)

func air():
	if not playing():
		seen = {}
		return
	var t = g.clock-seen.at
	match seen.kind:
		"wave": surge(t)
		"charge": riders(t)
		"grasp":
			for c in seen.cells: arm(g.pos(c),t,c.x+c.y*3)
		"volley":
			for i in seen.aims.size(): arrows(g.pos(seen.aims[i])+Vector2(0,-30),t,i)
		"swoop": shadow(t,first(seen.cells),Color(0,0,0,.5),"nazgul_fellbeast")
		"eagles": shadow(t,first(seen.aims),Color(0,0,0,.35),"great_eagle")
		"ring": embers(t)

# The river gets up: a crest of foam with the heads of white horses in it.
func surge(t):
	if t>1.3 or not seen.cells:
		return
	var rows = {}
	for c in seen.cells: rows[c.y] = true
	var fade = 1-smoothstep(.95,1.3,t)
	for y in rows:
		var base = g.pos(Vector2i(0,y))
		var x = base.x-60+t*1250-[0,92,44][int(y)%3]
		for k in 26: # the water behind the crest
			var back = k*22.0
			var up = 10+6*sin(k*1.3+t*14+y)
			block(Vector2(x-back,base.y-up),Vector2(24,up+16),Color(.30,.58,.80,(.62-.022*k)*fade))
			block(Vector2(x-back,base.y-up-4),Vector2(14,4),Color(.86,.96,1,(.9-.03*k)*fade))
		var neck = Vector2(x-34,base.y-62+4*sin(t*18+y))
		for v in HORSE.size():
			for u in HORSE[v].length():
				var ink = HORSE[v][u]
				if ink!=".":
					block(neck+Vector2(u,v)*4,Vector2(4,4),Color({"m":Color("8fc0e0"),"o":Color("2c5a78"),"s":Color("c6e4f4")}.get(ink,Color("f6fcff")),fade))
		for k in 7:
			block(Vector2(x+14+(k*13)%34,base.y-8-(k*29+int(t*300))%48),Vector2(4,4),Color(1,1,1,.8*fade))
const HORSE = [
	"......#.#.......",
	"....m####.......",
	"...mm######.....",
	"..mmm##o####....",
	"..mm#########...",
	".mmm##########..",
	".mm####ss######.",
	"mmm####s..####s.",
	"mm#####....ss...",
	"mm######........",
	"m#######s.......",
	"m########s......",
	"##########s.....",
	"###########s...."]

# A line of horsemen from edge to edge.
func riders(t):
	var rows = {}
	for c in seen.cells: rows[c.y] = true
	var ys = rows.keys()
	ys.sort()
	for y in ys:
		for k in 2:
			var x = -120+t*1150-k*190-(int(y)%2)*70
			if x>1400:
				continue
			var at = Vector2(x,g.pos(Vector2i(0,y)).y)
			for d in 4:
				block(at+Vector2(-50-d*18,-4-((d*17+int(t*90))%12)),Vector2(10,6),Color(.72,.62,.46,.5-.1*d))
			fighter(seen.who[0],at+Vector2(0,-4*absf(sin(t*16+k))),3)

# An arm out of the lake.
func arm(p,t,i):
	var up = smoothstep(0,.3,t)*(1-smoothstep(1.2,1.6,t))
	if up<=0:
		return
	for k in 4:
		block(p+Vector2(-26+k*14,2+(k%2)*4),Vector2(12,4),Color(.55,.78,.80,.7*up))
	var n = int(22*up)
	for k in n: # dark rim, wet skin, pale suckers on the inner side
		var w = 24-k*.8
		var at = p+Vector2(sin(k*.24+t*5+i)*(3+k*1.3)-w/2,-k*4)
		block(at-Vector2(2,0),Vector2(w+4,4),Color("10201d"))
		block(at,Vector2(w,4),Color("3f6f60") if k%4 else Color("588a74"))
		block(at+Vector2(2,0),Vector2(maxf(2,w*.3),4),Color("7fb096"))
		if k%3==0 and w>10:
			block(at+Vector2(w-6,0),Vector2(4,4),Color("d8c8b0"))

func arrows(p,t,i):
	for k in 5:
		var s = (t-.05*k)/HIT
		if s<0 or s>1.0:
			continue
		var at = p+Vector2((k-2)*13,(k*11)%17-8)+Vector2(-330,-300)*(1-s)
		var way = Vector2(.74,.67)
		for d in 6:
			block(at-way*d*5,Vector2(4,4),Color("e8dcc0") if d<5 else Color("8fb0a0"))

func shadow(t,c,tint,id):
	if c==null:
		return
	var p = g.pos(c)
	var at = p+Vector2(1,-.18)*(-900+t*2100)
	if t<HIT:
		at = p+Vector2(-900,-420)*(1-t/HIT)
	else:
		at = p+Vector2(1100,-620)*(t-HIT)
	var ground_ = Vector2(at.x,p.y+6)
	g.draw_set_transform(ground_,0,Vector2(1,.35))
	g.draw_circle(Vector2.ZERO,46,tint)
	g.draw_set_transform(Vector2.ZERO)
	fighter(id,at+Vector2(0,-16),3)

func embers(t):
	for k in 90:
		var x = fposmod(k*211.0,1280)
		var y = 90+fposmod(k*97.0+t*(160+k%5*60),520)
		block(Vector2(x+sin(t*3+k)*12,y),Vector2(6,6) if k%4==0 else Vector2(4,4),Color([Color("ff8a3a"),Color("c8c0b8"),Color("7a7068")][k%3],1-smoothstep(1.3,1.9,t)))
