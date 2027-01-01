extends RefCounted

# One race in each five-battle chapter. The waiting fire lives on the field
# (and in a suspended battle). Only a win turns it into a choice on the road.
const LIMIT = 3
const LABEL = ["동맹의 봉화","3라운드 내 선점 후 승리 → 2명 지원",0,""]
# Regional allies, shield line or ranged escort. The last roads go further
# back in time, so do not call up a garrison from the Third Age there.
const WATCHES = [
	["북방 순찰대","아몬 술 너머, 무너진 망루에서 불빛이 돌아왔다.","arnor_warrior","arnor_ranger"],
	["황금 궁전의 파수꾼","말발굽 소리가 밤새 들판을 울렸다.","rohan_rider","rohan_archer"],
	["백색 탑의 수비대","백색 산맥의 봉우리마다 하나씩 불이 올랐다.","mt_spearshield","ithilien_ranger"],
	["황금숲의 경계병","나무 위 초소에서 은빛 등불이 세 번 깜박였다.","galadhrim_warrior","galadhrim_bow"],
	["외로운 산의 동맹","산 아래의 종이 울리고 너른골의 성문이 열렸다.","ironhills_spearshield","esgaroth_archer"],
	["서녘의 전령","바다에서 불어오는 바람에 푸른 깃발이 나부꼈다.","numenorean_spearman","numenorean_archer"],
	["북부 변경의 감시대","오래된 산길을 따라 요정들의 등불이 가까워졌다.","gondolin_guard","falathrim_archer"]
]
const ORDER = [0,1,2,3,4,4,4,5,6,6,6,6,6,6]
const FLAME = preload("res://tiles.png")
var r
var g

func setup(run):
	r = run
	g = run.g
	if not r.state.has("watch"):reset(r.state)

static func reset(s):
	s.watch = {offer=-1,escort=""}

func available():
	return int(r.state.cleared)%5==1 and r.job.mission!="defense" and not r.job.boss

func lay(spots):
	if not available():return
	var candidates = []
	for near in [3,2]: # a river with its crossings leaves little room: then a step nearer to the next landmark will do
		for c in spots:
			if c.x<3+near or c.x>11-near or c in g.land.spans or c in g.land.pits or c in g.land.river:continue
			if r.job.mission=="escort" and c.y==5:continue
			if r.marked.any(func(q):return g.RULES.distance(c,q)<2):continue
			if r.sites.list().any(func(e):return g.RULES.distance(c,r.sites.cell(e))<near):continue
			if g.RULES.neighbours(c).filter(func(q):return q in g.cells and q not in g.land.blocks and q not in g.land.pits and q not in g.land.fires).size()>=4:
				candidates.append(c)
		if candidates:break
	if not candidates:return
	# Lane-specific, so returning to deployment doesn't move the objective.
	var key = r.job.get("twist","")
	candidates.sort_custom(func(a,b):return hash([key,a])<hash([key,b]))
	var spot = candidates.front()
	r.job.sites.push_front({k="beacon",x=spot.x,y=spot.y,gone=false,lit=false})

func expire():
	if g.cycle<LIMIT:return
	for e in r.sites.list():
		if e.k=="beacon" and not e.gone:
			e.gone = true
			g.memo = []
			g.glow.at_cell(g.glow.SMOKE,r.sites.cell(e),.75)
			g.history.push_front("봉화  ·  파수꾼이 망루를 떠났다")
			g.history = g.history.slice(0,10)

func visit(e,u):
	e.lit = not u.evil and g.cycle<=LIMIT
	var line = "봉화 점화" if e.lit else "봉화 파괴"
	g.say(u,line,g.GOLD if e.lit else g.RED)
	g.glow.at_cell(g.glow.BLESS if e.lit else g.glow.SMOKE,u.cell,1.15)
	if e.lit:g.sound(g.foley.PYRE,-3,1.0,1)
	else:g.foley.play("rattle",-10,.78)
	g.history.push_front("%s   %s"%[line,u.name])
	g.history = g.history.slice(0,10)
	if e.lit:r.annals.add(line+"  ·  "+u.name.split("(")[0],"승리하면 동맹이 응답한다.","road",[u.id])

func won():
	if not r.state.loot:return
	if r.sites.list().any(func(e):return e.k=="beacon" and e.get("lit",false)):
		r.state.watch.offer = ORDER[clampi((int(r.state.cleared)-1)/5,0,ORDER.size()-1)]
		r.notes.push_front(["봉화에 답한 동맹  ·  "+watch()[0],true])

func watch():
	var index = int(r.state.watch.offer)
	return WATCHES[index] if index>=0 and index<WATCHES.size() and r.state.loot else []

func choose(i):
	if not watch() or i not in [0,1]:return false
	var house = watch()
	var id = house[2+i]
	r.state.watch.escort = id
	r.state.watch.offer = -1
	r.annals.add(house[0],"다음 전투에 %s 2명 합류"%g.roster[id].name,"road",[id])
	return true

func deploy():
	var id = r.state.watch.escort
	if not r.active or not id or id not in g.roster:return
	for u in guests(id,2):u.beacon = true

func guests(id,count):
	var arrived = []
	var spots = g.cells.filter(func(c):return c.x<=4 and c!=r.cart and c not in r.marked and not g.occupant(c) and c not in g.land.blocks and c not in g.land.pits and c not in g.land.fires)
	spots.sort_custom(func(a,b):return absi(a.y-5)-a.x<absi(b.y-5)-b.x)
	for c in spots.slice(0,count):
		arrived.append(r.hoard.guest(id,c,false))
	return arrived

# A bound stack of pitchwood, drawn at integral pixel steps at board zoom.
func stack(canvas,p,k,e):
	var lit = e.get("lit",false)
	var dull = e.gone and not lit
	var shade = Color(.48,.5,.53) if dull else Color.WHITE
	var put = func(x,y,w,b,color):
		canvas.draw_rect(Rect2((p+Vector2(x,y)*k).round(),Vector2(w,b)*k),Color(color)*shade)
	for j in 3:
		var y = -j*7
		put.call(-24+j*3,y-6,48-j*6,10,"19131a")
		put.call(-22+j*3,y-5,44-j*6,6,"66352a")
		put.call(-21+j*3,y-5,42-j*6,2,"ce8340")
		for x in [-18+j*3,14-j*3]:put.call(x,y-4,4,4,"efb470")
	for d in [-1,1]:
		for j in 8:
			put.call(d*(15-j*2)-4,-21-j*4,8,6,"21181d")
			put.call(d*(15-j*2)-2,-21-j*4,4,5,"ac5c2e")
			put.call(d*(15-j*2)-2,-21-j*4,2,4,"ffa93c")
	put.call(-13,-35,26,5,"271e20")
	put.call(-12,-34,24,2,"ffce68")
	if lit:
		canvas.draw_texture_rect_region(FLAME,Rect2(p-Vector2(40,93)*k,Vector2(80,88)*k),Rect2(int(g.clock*8)%4*80,FLAME.get_height()-88,80,88))
	elif not dull:
		var y = -72+roundi(2*sin(g.clock*4))
		for j in 5:put.call(j*4-19,y+j*4,38-8*j,7,"101a24")
		for j in 4:put.call(j*4-14,y+j*4+3,28-8*j,4,"72ffed")
