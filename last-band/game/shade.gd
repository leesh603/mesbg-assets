extends RefCounted
# Hope and shadow: one scale for a whole expedition, 0 bright to 10 dark.
# Dark help is always at hand and always counted; light costs something at once.
# s.shade = {n, used:{act:chapter}, might, told}
const START = 4
const FULL = 10
# from, name, colour, what it does (one line for each)
const TIERS = [
	[0,"희망","9fe8ff",["아군 용기 +1","영웅 운명 +1"]],
	[3,"황혼","d9c79a",["변화 없음"]],
	[6,"그림자","b58bff",["3라운드 검은 기수 습격","승리 금화 +30%"]],
	[9,"어둠","ff6a6a",["3라운드 검은 기수 2기","적 결투 +1","승리 금화 +60%"]]
]
# name, picture, change of the scale, words; once in every act
const ACTS = {
	"call":["망자의 부름","res://gear/barrow_shroud.png",3,"마지막 전사자 귀환"],
	"coin":["검은 금화","res://gear/thief_pouch.png",2,"금화 +80"],
	"might":["어둠의 힘","res://gear/angmar_mace.png",2,"다음 전투 아군 힘 +1"],
	"song":["별의 노래","res://gear/galadriel_phial.png",-2,"금화 -40"],
	"fire":["불에 던짐","res://gear/miner_lamp.png",-4,""]
}
const TOLL = 40
var r
var s

func setup(run):
	r = run
	s = run.state
	if not s.has("shade"):
		s.shade = {n=START,used={},might=false}

func level(): return int(s.shade.n)
func tier():
	var k = 0
	for i in TIERS.size():
		if level()>=TIERS[i][0]:
			k = i
	return k
func title(): return TIERS[tier()][1]
func tone(): return Color(TIERS[tier()][2])

func shift(n,why=""):
	if not n:
		return
	var was = tier()
	var old = level()
	s.shade.n = clampi(old+n,0,FULL)
	if level()==old:
		return
	if why:
		r.notes.append(["%s  ·  그림자 %+d"%[why,level()-old],n<0])
	if tier()!=was:
		r.notes.append(["%s의 때"%title(),tier()<2])

# ---- what moves the scale by itself
func won(last):
	var fallen = r.g.units.filter(func(u):return not u.evil and u.hp<=0 and not u.get("safe",false) and not u.get("fled",false) and not u.get("guest",false))
	var ours = r.g.units.filter(func(u):return not u.evil and not u.get("guest",false))
	if last.boss:
		shift(-2,"적장 격파")
	elif not fallen:
		shift(-1,"무사 귀환")
	if fallen.any(func(u):return u.hero):
		shift(1,"영웅 전사")
	elif fallen.size()*2>=ours.size() and fallen.size()>2:
		shift(1,"큰 희생")
	if "one_ring" in s.relics:
		shift(1,"반지의 무게")
	s.shade.might = false
	if int(s.cleared)>=r.front.last():
		var end = ["새벽이 오다","살아남은 자들의 노래가 강을 건넜다."] if tier()==0 else ["잿빛 승리","이긴 자들은 오래 말이 없었다."] if tier()<2 else ["왕좌의 그림자","적은 사라졌으나 어둠은 새 주인을 찾았다."]
		r.annals.add(end[0],end[1],"road")

func lost(): s.shade.might = false
func hired(ids):
	if ids.any(func(id):return r.g.roster[id].side!="good"):
		shift(1,"어둠의 병사")

# ---- in the fight
func friend(u):
	if tier()==0:
		u.courage = int(u.courage)+1
		u.t = int(u.t)+int(u.hero)
	if s.shade.might:
		u.s += 1
func foe(u):
	if tier()==3:
		u.f += 1
func gold(n): return n+int(n*[0,0,.3,.6][tier()])
func riders(): return [0,0,1,2][tier()] if not r.siege.on and not r.job.boss else 0
func third(): # in the third round they come
	if r.active and riders():
		r.hoard.ride("nazgul_mounted",riders(),true)
# The ground itself darkens under their feet.
func ground():
	if not r.active or tier()<2:
		return
	var a = .11 if tier()==2 else .19
	for c in r.g.cells:
		if c not in r.g.land.blocks:
			r.g.hex(c,Color("3a0f5c"),a+.035*sin(r.g.clock*.8+c.x*.7+c.y),.0,1)

# ---- bargains
func dead():
	var list = s.graves.filter(func(m):return not r.owns(m.id) or not r.g.roster[m.id].hero)
	return list[-1] if list else null
func fuel(): # what goes into the fire: the Ring before anything else, then what is cursed, then the last found
	if "one_ring" in s.relics:
		return "one_ring"
	var bad = s.relics.filter(func(id):return id in r.hoard.CURSED)
	return bad[-1] if bad else (s.relics[-1] if s.relics else "")
func change(id): return -FULL if id=="fire" and fuel()=="one_ring" else ACTS[id][2]
func words(id):
	match id:
		"call": return r.company.called(dead())+" 귀환" if dead() else "전사자 없음"
		"fire": return r.company.label(fuel()) if r.company.GEAR.has(fuel()) else (r.data.relics[fuel()].name if fuel() and r.data.relics.has(fuel()) else "유물 없음")
	return ACTS[id][3]
func spent(id): return int(s.shade.used.get(id,-1))==r.journey.chapter()
func why(id):
	if spent(id):return "이번 막 완료"
	if ACTS[id][2]>0 and level()+ACTS[id][2]>FULL:return "어둠 한계"
	if ACTS[id][2]<0 and level()==0:return "그림자 없음"
	match id:
		"call": if not dead():return "전사자 없음"
		"song": if s.gold<TOLL:return "금화 부족"
		"fire": if not fuel():return "유물 없음"
	return ""

func act(id):
	if not ACTS.has(id) or why(id):
		return false
	var by = change(id)
	match id:
		"call":
			var m = dead()
			if not r.journey.raise_dead({missing=int(m.no)}):
				return false
		"coin": s.gold += 80
		"might": s.shade.might = true
		"song": s.gold -= TOLL
		"fire":
			var burnt = fuel()
			s.relics.erase(burnt)
			if burnt=="one_ring":
				r.annals.add("반지가 녹다","금빛 글자가 붉게 타올랐다가 사라졌다.","road")
	s.shade.used[id] = r.journey.chapter()
	shift(by)
	r.notes = []
	r.save()
	return true

# ---- the page and the mark on the map
func pips(h,x,y,size,gap):
	for i in FULL:
		var c = Vector2(x+i*gap,y)
		var on = i<level()
		var hue = Color(TIERS[3 if i>=8 else 2 if i>=5 else 1 if i>=2 else 0][2])
		for k in [[size,Color("1a0f0a")],[size-2,hue if on else Color("4a3a30")]]:
			h.draw_colored_polygon(PackedVector2Array([c+Vector2(-k[0],0),c+Vector2(0,-k[0]),c+Vector2(k[0],0),c+Vector2(0,k[0])]),k[1])

func badge(m,h):
	var box = Rect2(318,100,300,46)
	h.plate(box,tone(),Color("120d18"))
	m.text(title(),box.position.x+12,box.position.y+31,22,tone())
	pips(h,box.position.x+100,box.position.y+23,9,20)
	m.buttons.append([box.grow(6),"shade",null])

func page(road):
	var m = road.m
	var h = road.h
	h.hall()
	road.header("희망과 그림자")
	h.plate(Rect2(20,98,1240,64),tone(),Color("120d18"))
	m.text(title(),44,140,30,tone())
	m.text("%d / %d"%[level(),FULL],1130,139,24,tone(),110,HORIZONTAL_ALIGNMENT_RIGHT)
	pips(h,190,130,19,92)
	for i in TIERS.size():
		var e = TIERS[i]
		var here = i==tier()
		var box = Rect2(20+i*313,174,301,150)
		h.plate(box,Color(e[2]) if here else m.LINE,Color("241a33") if here else m.INK)
		m.text(e[1]+"   %d~%d"%[e[0],(TIERS[i+1][0]-1) if i+1<TIERS.size() else FULL],box.position.x+18,box.position.y+34,23,Color(e[2]) if here else m.GRAY)
		for k in e[3].size():
			m.text(e[3][k],box.position.x+18,box.position.y+66+k*28,h.fit(e[3][k],268,20),m.TEXT if here else m.GRAY)
	var i = 0
	for id in ACTS:
		var e = ACTS[id]
		var by = change(id)
		var hue = Color("b58bff") if by>0 else Color("9fe8ff")
		var no = why(id)
		var box = Rect2(20+i*250,340,240,354)
		h.plate(box,hue if not no else m.LINE,m.INK)
		h.draw_texture_rect(m.texture(e[1]),Rect2(box.get_center().x-48,box.position.y+16,96,96),false,Color.WHITE if not no else Color(.45,.45,.5))
		m.text(e[0],box.position.x,box.position.y+146,25,hue if not no else m.GRAY,240)
		m.text(words(id),box.position.x+8,box.position.y+182,h.fit(words(id),224,20),m.TEXT if not no else m.GRAY,224)
		m.text("그림자 %+d"%by,box.position.x,box.position.y+218,22,hue,240)
		m.text("막마다 1회" if not no else no,box.position.x,box.position.y+250,19,m.GRAY,240)
		m.button(Rect2(box.position.x+16,box.end.y-86,208,70),"선택","shade_act",id,by>0,no=="")
		i += 1
