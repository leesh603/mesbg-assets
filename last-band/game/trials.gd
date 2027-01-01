extends RefCounted

# Short standalone battles that use the same terrain, duel and movement
# logic as the expedition. Only the best round count goes to the save.
const COURTS = ["lakeside","meadow","embers","webs","summit","furnace"]

static func entry(run,i):
	if i>=run.siege.FIRST:
		return run.siege.FORTS[i-run.siege.FIRST]
	if i>=run.sagas.FIRST:
		return run.sagas.LIST[i-run.sagas.FIRST]
	return LIST[i] if i<LIST.size() else (run.chronicle.daily() if i==LIST.size() else run.custom)

static func ground(i):
	return load("res://trials/%s.png"%COURTS[i])

const LIST = [
	{
		name="물속의 감시자",map="amon_sul",weather="rain",goal="촉수 1  ·  고블린 무리",
		army=["aragorn","gimli","legolas","frodo","boromir","samwise"],
		enemy=["watcher_in_the_water","goblin_bow","goblin_spear","goblin_prowler","moria_goblin","cave_troll","goblin_shaman"]
	},
	{
		name="나즈굴의 날개",map="pelennor",weather="gale",goal="펠비스트  ·  모르굴 기사",
		army=["eowyn_mounted","theoden","eomer","rohan_spear","rohan_archer","merry"],
		enemy=["witchking_fellbeast","morgul_knight","morannon_orc","orc_tracker","haradrim_raider","black_guard","orc_spearman"]
	},
	{
		name="불과 그림자",score="10-khazad-dum",map="erebor_hall",weather="clear",goal="발로그  ·  지하 전당",
		army=["gandalf_white","glorfindel_foot","dwalin","gimli","thorin","dwarf_ranger","dwarf_guardian","dain","ironhills_crossbow"],
		enemy=["balrog","goblin_spear","goblin_bow"]
	},
	{
		name="그물에 갇힌 숲",map="mirkwood",weather="fog",goal="쉴로브  ·  거미 떼",
		army=["glorfindel_foot","arwen","mirkwood_ranger","tauriel","elf_glaive","legolas"],
		enemy=["shelob","mirkwood_spider","bat_swarm","spider_queen","mirkwood_spider","goblin_bow"]
	},
	{
		name="에레보르의 재앙",map="erebor_hall",weather="clear",goal="스마우그  ·  부위 파괴",
		army=["bard","thorin","dwalin","kili","fili","bilbo"],
		enemy=["smaug"]
	},
	{
		name="거인들의 행진",map="isengard",weather="rain",goal="거인  ·  우루크 군단",
		army=["ent","quickbeam","leaflock","beechbone","huorn"],
		enemy=["stone_giant","isengard_troll","uruk_pike","uruk_crossbow","uruk_berserker","saruman","olog_hai","lurtz"]
	}
]
static func menu(m):
	var h=m.h
	var g=m.g
	var best = int(m.s.legacy.day.get(m.r.chronicle.today(),0))
	var date = m.r.chronicle.today().split("-")
	m.text("적 전멸  ·  편성 고정",36,132,20,m.GRAY)
	m.button(Rect2(842,95,398,52),"오늘의 전투   %d월 %d일%s"%[int(date[1]),int(date[2]),"   %dR"%best if best else ""],"trial",LIST.size(),true)
	for i in LIST.size():
		var test=LIST[i]
		var x=32+(i%3)*408
		var y=155+floori(i/3.0)*269
		var box=Rect2(x,y,394,254)
		var record=m.s.get("records",{}).get(test.name,0)
		h.plate(box,m.GOLD if record else m.LINE,m.INK)
		var art=g.SHOWCASE.find(test.enemy[0])
		var bg=m.texture("res://trials/%s.png"%COURTS[i])
		h.draw_texture_rect_region(bg,Rect2(x+4,y+4,386,149),Rect2(Vector2.ZERO,bg.get_size()),Color(.77,.78,.83))
		var zoom=minf(1.65,(94.0 if i==1 else 128.0)/g.GIANT.display_height(g,art))
		if test.enemy[0]=="smaug":
			h.draw_texture_rect_region(m.texture("res://wyrm/maw.png"),Rect2(x+145,y+5,245,149),Rect2(8,520,736,490))
		else:
			g.pose(art,0,Vector2(x+262,y+(105 if i==1 else 136)),-1,Color.WHITE,zoom,0,0,h)
		for j in 2:
			var a=g.SHOWCASE.find(test.army[j])
			g.pose(a,0,Vector2(x+44+64*j,y+143-j*8),1,Color.WHITE,minf(1,82.0/g.HEIGHTS[a]),0,0,h)
		m.text(test.name,x+14,y+185,23,m.GOLD)
		m.text(test.goal,x+14,y+220,19,m.GRAY)
		m.text("%dR"%record if record else "미정복",x+270,y+182,19,m.TEAL if record else m.GRAY,102)
		m.button(Rect2(x+252,y+192,130,53),"도전","trial",i,true)
		m.buttons.append([box,"trial",i])
