extends RefCounted
# The fourth field in the legacy bond table distinguishes martial and courage pairs.
const EXTRA = [
	["aragorn","legolas","세 추적자 · 활과 검","f"],
	["aragorn","gimli","세 추적자 · 도끼와 검","f"],
	["eowyn","merry","펠렌노르의 맹세","courage"],
	["faramir","eowyn","치유의 집","courage"],
	["gil_galad","elendil","최후의 동맹","f"],
	["gandalf","thorin","에레보르 원정","courage"],
	["thorin","dwalin","산 아래의 충성","f"],
	["boromir","pippin","마지막 나팔","courage"],
	["imrahil","faramir","백조와 흰 나무","f"],
	["azog","bolg","두린 가문의 숙적","f"],
	["azog","yazneg","창백한 오크의 사냥개","f"],
	["bolg","fimbul","북방의 추격자","f"],
	["saruman","grima","백색의 속삭임","courage"],
	["saruman","lurtz","아이센가드의 명령","f"],
	["ugluk","mauhur","흰 손의 강행군","f"],
	["ugluk","grishnakh","위태로운 동맹","courage"],
	["shagrat","gorbag","키리스 웅골의 감시자","f"],
	["witchking","khamul","아홉의 선봉","f"],
	["gothmog","guritz","펠렌노르의 군세","f"],
	["sauron","mouth_of_sauron","검은 문의 전령","courage"],
	["sauron","witchking","반지의 지배","courage"],
	["morgoth","carcharoth","앙그반드의 문지기","f"],
]
const RULES = preload("res://rules.gd")

static func group_size(list,roster,faction):
	var n = 0
	for m in list:
		if roster[m.id].faction==faction:
			n += 1
	return n

static func close(u,p):
	return p[0].hp>0 and RULES.distance(p[0].cell,u.cell)<=3

static func bonus(g,u):
	if not g.run.active or g.run.screen or u.evil or u.bound or u.hp<=0:
		return 0
	var extra = 0
	if u.get("muster",0)>=6 and g.units.any(func(v):return v.hp>0 and not v.evil and v.serial!=u.serial and v.get("muster",0)>=6 and v.faction==u.faction and RULES.distance(u.cell,v.cell)<=2):
		extra += 1
		if g.cycle==1:g.say(u,"진영 6인  +1 행동",g.GREEN)
	for p in u.pals:
		if p.size()<3 or not close(u,p):continue
		if p[2]=="f" and not u.get("bond_used",false):
			u.bond_used = true
			extra += 1
			g.say(u,p[1]+"  +1 행동",g.GOLD)
			g.glow.at_unit(g.glow.BLESS,u)
			break
	return extra

static func title(u):
	for p in u.pals:
		if p.size()>=3 and close(u,p):
			return p[1]
	return "유대" if u.hero else "전우"

# Match the actual version on the roster, including a dismounted or evolved hero.
static func heroes(g):
	var table = {}
	for id in g.SHOWCASE:
		var u = g.roster[id]
		if not u.hero:continue
		var key = u.unique if u.unique else id
		if not table.has(key) or key==id:table[key]=id
	return table

static func matches(m,list):
	var out = []
	var pool = heroes(m.g)
	for b in m.g.valor.lore.bonds:
		var pair = []
		var count = 0
		for key in b.slice(0,2):
			var id = pool.get(key,key)
			var found = list.filter(func(u):return m.g.roster[u.id].hero and m.kin(u.id,key))
			if found:
				count+=1
				id=found[0].id
			pair.append([id,not found.is_empty()])
		out.append({data=b,pair=pair,count=count})
	out.sort_custom(func(a,b):return a.count>b.count)
	return out

static func groups(m,list):
	var rows = {}
	for id in m.g.SHOWCASE:
		var f = m.g.roster[id].faction
		if not rows.has(f):rows[f]={id=id,f=f,count=0}
	for u in list:
		var row = rows[m.g.roster[u.id].faction]
		if not row.count:row.id=u.id
		row.count+=1
	var out = rows.values()
	out.sort_custom(func(a,b):return a.count>b.count)
	return out

static func badge(m,id,x,y,on):
	var box=Rect2(x,y,64,64)
	var art=m.g.SHOWCASE.find(id)
	m.h.face({art=art,evil=m.g.roster[id].side=="evil"},box,m.GOLD if on else m.LINE)
	if not on:m.h.draw_rect(box,Color("090d1488"))

static func page(m,tab):
	var list=m.s.army.filter(func(u):return u.field)
	var rows=m.once("links"+str(tab),func():return matches(m,list) if tab else groups(m,list))
	var pages=ceili(rows.size()/6.0)
	m.page=clampi(m.page,0,pages-1)
	m.button(Rect2(30,101,178,56),"진영 세트","bonds",false,not tab)
	m.button(Rect2(214,101,178,56),"영웅 유대","bonds",true,tab)
	var note="출전 인원 기준   ·   2명  용기 +1     4명  진영 특성     6명  협동" if not tab else "두 영웅이 3칸 안에 있으면 결투 +1   ·   같은 효과는 중첩되지 않습니다"
	m.text(note,416,137,20,m.TEXT)
	for j in mini(rows.size()-m.page*6,6):
		var row=rows[m.page*6+j]
		var x=30+j%2*616
		var y=175+int(j/2)*133
		var n=row.count
		var on=n>=2
		var ink=m.GOLD if on else m.GRAY
		m.h.plate(Rect2(x,y,602,123),ink if on else m.LINE,Color("172b2af8") if on else m.INK)
		if tab:
			var names=[]
			for k in 2:
				var p=row.pair[k]
				badge(m,p[0],x+14+64*k,y+29,p[1])
				names.append(m.g.roster[p[0]].name.split("(")[0])
			var line="  ×  ".join(names)
			m.text(row.data[2],x+160,y+35,22,ink)
			m.text("결성" if on else "%d / 2"%n,x+493,y+35,20,m.TEAL if on else m.GRAY,95)
			m.text(line,x+160,y+70,m.h.fit(line,427,21),m.TEXT)
			m.text("근처에서 차례 시작 시 행동점 +1  ·  각자 1회" if row.data[3]=="f" else "함께 있는 동안 용기 +2",x+160,y+100,18,m.TEAL if on else m.GRAY)
		else:
			badge(m,row.id,x+18,y+28,n>0)
			var rule=m.r.company.TIES.get(row.f,m.r.company.TIE)
			m.text(m.g.companies.FACTIONS.get(row.f,row.f),x+101,y+36,22,ink)
			m.text("출전 %d명"%n,x+308,y+34,18,m.TEAL if on else m.GRAY,112)
			for k in 6:
				m.h.draw_rect(Rect2(x+432+k*25,y+19,20,13),m.TEAL if n>k else Color("39434c"))
			var line="4인   "+rule[0]+"   ·   "+rule[1]
			m.text(line,x+101,y+69,m.h.fit(line,485,20),m.TEXT if n>=4 else m.GRAY)
			m.text("6인   같은 진영 2칸 내에서 차례 시작 시 행동점 +1",x+101,y+101,18,m.TEAL if n>=6 else m.GRAY)
	m.button(Rect2(32,606,182,70),"부대 편성","camp")
	m.button(Rect2(430,606,144,70),"이전","page",-1,false,m.page>0)
	m.text("%d / %d"%[m.page+1,pages],574,651,21,m.TEXT,132)
	m.button(Rect2(706,606,144,70),"다음","page",1,false,m.page+1<pages)
	m.button(Rect2(1065,606,184,70),"병력 영입","hire",null,true)

static func gains(m,joiners):
	if not joiners:return ""
	var now=m.s.army.filter(func(u):return u.field)
	var later=now+joiners
	var out=[]
	for group in groups(m,later):
		if group.count<2:break
		var old=group_size(now,m.g.roster,group.f)
		for target in [2,4,6]:
			if old<target and target<=group.count:
				out.append("%s %d인"%[m.g.companies.FACTIONS.get(group.f,group.f),target])
	var known=matches(m,now).filter(func(row):return row.count==2).map(func(row):return row.data[2])
	for row in matches(m,later):
		if row.count<2:break
		if row.data[2] not in known:out.push_front(row.data[2])
	if not out:return ""
	return "결성 예정   "+"   ·   ".join(out.slice(0,3))+("  외 %d건"%(out.size()-3) if out.size()>3 else "")

# Show only the selected fighter's connections, behind the miniatures.
static func links(g,u):
	if u.evil or u.hp<=0 or not u.hero:return
	for p in u.pals:
		if p[0].hp<=0:continue
		var a=g.pos(u.cell)
		var b=g.pos(p[0].cell)
		if close(u,p):
			var c=Color("75ebcf")
			g.ground.draw_line(a,b,Color(c,.35),2)
			g.ground.draw_circle(a.lerp(b,fmod(g.clock*.64,1.0)),3,c)
			g.hex(p[0].cell,c,.07,.82,2)
		elif g.run.screen=="deploy":
			g.ground.draw_dashed_line(a,b,Color(g.GOLD,.6),1.5,7)

static func label(h,u):
	var parts=[]
	var n=int(u.get("muster",0))
	if n>=2:
		var rule=h.g.run.company.TIES.get(u.faction,h.g.run.company.TIE)
		parts.append(("6인 " if n>=6 else "4인 ")+rule[0] if n>=4 else "2인 용기 +1")
	for p in u.pals:
		if close(u,p):
			parts.append(p[1]+" · 결투 +1")
			break
	if not parts:return
	var box=Rect2(h.L+10,h.card().position.y-38,344,36)
	h.draw_rect(box,Color("091618de"))
	h.draw_rect(Rect2(box.position,Vector2(3,36)),h.TEAL)
	var line="  ·  ".join(parts)
	if h.span(line,18)>335:line=("진영 %d인"%mini(n,6)+"  ·  " if n>=2 else "")+"유대  결투 +1"
	h.write(line,box.position.x+4,box.position.y+25,h.fit(line,335,18),h.TEAL,335)
