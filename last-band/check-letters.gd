extends SceneTree
# Reads every page the way a phone shows it: how large the smallest words are, and whether any run into each other.
# --list prints what is small or collides instead of failing.
const LEAST = 18
var g
var r
var bad = 0
var pages = 0
var listing = "list" in OS.get_cmdline_user_args()
func _initialize(): call_deferred("go")

func read(name):
	var h = g.hud
	h.wiped = -9.0
	for i in 2:
		g._process(.4)
		h.ledger = []
		h.queue_redraw()
		await process_frame
		await process_frame
	var all = h.ledger
	h.ledger = null
	pages += 1
	assert(all.size()>1,name+" is empty")
	var seen = {}
	var boxes = []
	var keys = []
	for e in all:
		if e.has("box"):
			boxes.append(e.box)
			if e.has("button"): keys.append(e.box)
			continue
		if e.has("lost"):
			if not seen.has(e.lost): tell(name,"lost  "+e.lost)
			seen[e.lost] = null
			continue
		var key = "%s%s"%[e.text,e.rect.position]
		if seen.has(key) or not e.text.strip_edges():
			continue
		seen[key] = e
	var list = seen.values().filter(func(e):return e!=null)
	for b in g.hud.menu.buttons if r.screen not in ["","sheet"] else []:
		var box = b[0].grow(-3)
		if box.size.x>330 or box.size.y>110: continue
		for e in list:
			var o = e.rect.intersection(box)
			if o.size.x>3 and o.size.y>4 and not b[0].grow(5).encloses(e.rect):
				tell(name,"button %s  %s"%[b[1],e.text])
	# In a battle nothing is a menu button; words that begin beside a button must not run onto it.
	for box in keys if r.screen=="" else []:
		for e in list:
			var o = e.rect.intersection(box)
			if o.size.x>3 and o.size.y>4 and not box.has_point(e.rect.position+Vector2(2,e.rect.size.y/2)) and not box.grow(5).encloses(e.rect):
				tell(name,"onto %dx%d of a button  %s"%[o.size.x,o.size.y,e.text])
	for e in list:
		if e.size<LEAST:
			tell(name,"small %d  %s"%[e.size,e.text])
		if e.width and e.rect.size.x>e.width+2:
			tell(name,"cut %d>%d  %s"%[e.rect.size.x,e.width,e.text])
		if e.rect.end.x>h.R+2 or e.rect.position.x<h.L-2:
			tell(name,"outside  %s"%e.text)
		# The smallest board or button it begins on has to hold all of it.
		var on = null
		for b in boxes:
			if b.has_point(e.rect.position+Vector2(2,e.rect.size.y/2)) and (on==null or b.get_area()<on.get_area()):
				on = b
		if on!=null and (e.rect.end.x>on.end.x+1 or e.rect.end.y>on.end.y+3 or e.rect.position.y<on.position.y-3):
			tell(name,"spills %d,%d  %s"%[e.rect.end.x-on.end.x,maxf(e.rect.end.y-on.end.y,on.position.y-e.rect.position.y),e.text])
	for i in list.size():
		for k in i:
			var o = list[i].rect.intersection(list[k].rect)
			if o.size.x>3 and o.size.y>4:
				tell(name,"over %dx%d  %s  |  %s"%[o.size.x,o.size.y,list[k].text,list[i].text])

	return list

func tell(name,what):
	bad += 1
	print("%-12s %s"%[name,what])

func act(a,arg=null): g.hud.menu.handle(a,arg)

# The foot of the battle at one shape of the screen: every bond, everything that can be at work on a fighter, the longest names.
func foot(size,shape):
	root.size = size
	await process_frame
	var u = g.units.filter(func(v):return not v.evil and v.hero)[0]
	var v = g.units.filter(func(w):return not w.evil and w.serial!=u.serial)[0]
	var was = [u.cell,u.name,u.pals,g.current,g.inspect]
	u.cell = v.cell+Vector2i(1,0)
	g.current = u
	g.rebuild()
	var tale = g.valor.lore.bonds.map(func(b):return b[2])+g.hud.menu.BONDS.EXTRA.map(func(b):return b[2])
	var known = {}
	for title in tale:
		if known.has(title): continue
		known[title] = true
		u.pals = [[v,title,"f"]]
		u.tie = 1
		g.inspect = null if known.size()%2 else u # with and without the button that walks on
		await read(shape+" bond")
	g.inspect = u
	var marks = {down=true,bound=1,foe=v.serial,bulwark=1,van=1,rush=1,focus=1,shielded=1,guard=true,watch=true,stun=true,shaken=true,reroll=1,hold=1,calm=1,veil=1,aimed=1,chain=1,tie=1,cover=true,edge=1,tough=1,safe=true,stout=2,open=true,soft=3,foul=1}
	var calm = {}
	for key in marks: calm[key] = u.get(key)
	for key in marks: u[key] = type_convert(0,typeof(marks[key]))
	u.foe = -1
	for key in marks:
		var old = u[key]
		u[key] = marks[key]
		await read(shape+" "+key)
		u[key] = old
	for key in marks: u[key] = marks[key]
	await read(shape+" all at once")
	r.screen = "sheet"; g.hud.sheet = u; await read(shape+" sheet"); r.screen = ""
	for key in marks:
		if calm[key]==null: u.erase(key)
		else: u[key] = calm[key]
	var names = g.roster.values().map(func(e):return e.name)
	names.sort_custom(func(a,b):return g.hud.span(a,20)>g.hud.span(b,20))
	for i in 12:
		u.name = names[i]
		await read(shape+" name")
	u.cell = was[0]; u.name = was[1]; u.pals = was[2]; g.current = was[3]; g.inspect = was[4]
	g.rebuild()

func go():
	root.size = Vector2i(915,412)
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	r = g.run; r.file = "user://letters.json"; seed(12)
	r.fresh(); r.state.sound = false; r.refresh(); r.camp()
	r.screen = "title"; await read("title")
	for p in ["new","factions","trial_menu","saga_menu","fort_menu","honours","graves","settings"]:
		act(p); await read(p)
		if p=="settings":
			act("audition"); await read("audition"); act("audition")
	# doctrines and what is told at the end
	r.camp(); r.state.relics = ["horseshoe","one_ring","elessar"]; r.state.banner = "few"; act("plays"); await read("doctrines"); r.state.banner = ""
	r.state.banner = "seek"; r.state.vows = ["wrath","swift","star"]
	r.annals.add("에오윈드, 복수를 마치다","에오윈드의 몫이었다.","duel",["rohan_rider"])
	for m in r.state.graves: m.by = "검은 누메노르 사령관"; m.battles = 12
	g.hud.menu.recalled = ""; r.screen = "finale"; g.clock += 9; await read("memory"); act("recalled"); await read("finale told")
	g.hud.menu.recalled = ""; r.screen = "over"; g.clock += 9; await read("memory over"); r.state.banner = ""; r.state.vows = []
	# standards and vows: all shut, all open with records, only read
	r.screen = "new"; act("oaths"); await read("oaths shut")
	r.state.legacy.count = {charge=99,shot=99,act=9,win=99,relic=9,hero=99}
	r.state.legacy.banners = {}
	for b in r.oaths.BANNERS: r.state.legacy.banners[b] = [99,2,3,70]
	r.oaths.vows = ["wrath","star","swift"]; r.oaths.flag = "seek"; await read("oaths"); act("new"); await read("new sworn")
	r.oaths.begin(); r.camp(); act("oaths"); await read("oaths read"); r.oaths.vows = []; r.oaths.flag = "free"
	r.screen = "rules"
	for k in 6:
		act("rulepage",k); await read("rules%d"%k)
		for j in r.chronicle.book.parts(k).size():
			act("rulepart",j); await read("rules%d.%d"%[k,j])
	r.screen = "title"
	for id in ["aragorn","theoden","morgoth","dol_amroth_knight","ungoliant"]:
		r.screen = "title"; g.open_stage(g.SHOWCASE.find(id),false,true); await read("gallery "+id)
	g.directory = true; await read("directory"); g.directory = false
	g.compare = true; await read("side by side")
	g.stage_input(g.hud.GALLERY.PROFILE.get_center()); assert(r.screen=="sheet"); await read("profile")
	g.hud.press_sheet(g.hud.book_box().get_center()); assert(r.screen=="" and g.showcase_index>=0)
	g.stage_input(g.CLOSE.get_center()); assert(r.screen=="title")
	act("fort",0)
	for k in 3:
		r.siege.tab = k; await read("fort%d"%k)
	r.siege.on = false; r.faction = -1; r.trial = -1
	r.recruits.open(); await read("draft"); r.recruits.advise(); await read("draft+")
	r.state.draft = false; r.state.gold = 900; r.state.cleared = 11; r.state.bought = 7; r.refresh()
	for id in ["aragorn","legolas","gimli","rohan_rider","mt_spear","gondor_archer","mt_spear","gondor_archer","mt_swordshield","osgiliath_veteran","gandalf","ithilien_ranger"]:
		if g.roster.has(id): r.enlist(id)
	var army = r.state.army
	army[3].hurt = true; army[4].xp = 60; army[4].battles = 6; army[0].xp = 90; army[0].kills = 9; army[5].scar = 1
	r.state.relics = ["phial","elessar","cart","narya","palantir"]; r.state.stash = ["glamdring","erebor_plate","elven_cloak","sting","orcrist"].filter(func(i):return r.company.GEAR.has(i))
	r.state.support = null if r.state.get("support")==null else r.state.support
	r.fellows.setup(r) # two sworn comrades, one who grieves, one with a score to settle
	army[3].fellow = army[8].no; army[8].fellow = army[3].no; army[3].shared = 6; army[8].shared = 6
	army[4].merge({fellow=99,lost="에오윈드",grief=2,avenge="dol_guldur"}); army[6].merge({fellow=98,lost="에오윈드",grief=0,avenge="dol_guldur",blood=2})
	r.state.graves.append({id="mt_spear",no=99,call="에오윈드",battles=3}); r.state.graves.append({id="mt_spear",no=98,call="에오윈드",battles=3})
	r.journey.generate(); r.refresh(); r.camp(); await read("camp")
	act("council"); await read("council"); act("camp")
	for tab in [false,true]:
		act("bonds",tab)
		var count = g.valor.lore.bonds.size() if tab else g.hud.menu.BONDS.groups(g.hud.menu,[]).size()
		for i in ceili(count/6.0):
			if i:act("page",1)
			await read("bonds%s%d"%[tab,i])
		act("camp")
	act("page",1); await read("camp2"); act("page",-1)
	for i in [0,3,4,5,6]:
		r.camp(); act("member",i); await read("member%d"%i)
	r.camp(); act("gear",0)
	for k in 5:
		g.hud.menu.shelf = k; await read("shelf%d"%k)
	r.camp(); act("relics"); await read("relics")
	r.camp(); act("hire"); await read("hire")
	# A rare recruit can be a minor hero. Read the actual combat tier for every
	# card and check the narrow second-line layout on the longest titles.
	var old_market = r.state.market_units
	var heroes = g.roster.keys().filter(func(id):return g.roster[id].hero)
	for i in range(0,heroes.size(),6):
		var batch = heroes.slice(i,i+6)
		r.state.market_units = old_market.duplicate(true)
		r.state.market_units.ids = batch
		r.state.market_units.qty = {batch[0]:1}
		var content = await read("ranks%d"%i)
		for j in batch.size():
			var unit = g.roster[batch[j]]
			var rank = g.legion.tier(unit)[1]
			var card = Rect2(30+j%3*410,169+int(j/3)*196,398,185)
			assert(content.any(func(e):return e.text==rank and card.encloses(e.rect)),unit.name)
	r.state.market_units = old_market
	r.annals.add("오래된 막사  ·  이름을 부르며 문을 두드림","아무도 없었다. 벽에 새긴 숫자는 스물셋에서 멈춰 있었다. 문은 안에서 잠겨 있었다.","tale")
	r.annals.battle(true,[["에오윈드","로한 기병.  오크에게 쓰러지다.  처치 4","rohan_rider"],["하드렌","","mt_spear"],["오로딜","","mt_spear"],["사이론","","gondor_archer"]]) if g.units else null
	r.annals.battle(false,[["에오윈드","로한 기병.  검은 누메노르 사령관에게 쓰러지다.  처치 14","rohan_rider"]]) if g.units else null
	r.fellows.tell(army[1],army[3],"생사의 전우"); r.front.turn_page()
	r.camp(); act("annals"); await read("annals")
	r.camp(); act("auto"); await read("auto")
	r.state.opened = -1; r.screen = "map"; await read("opening"); r.state.opened = r.journey.chapter(); await read("map")
	var done = {}
	for round in 14:
		r.journey.generate()
		var cols = r.state.road.cols
		for col in cols.size():
			for lane in cols[col].size():
				var k = cols[col][lane].kind
				if k in ["trade","rest","event"] and done.get(k,0)<(16 if k=="event" else 1):
					done[k] = done.get(k,0)+1
					r.state.road.col = col; r.state.road.lane = lane; r.state.road.pick = lane; r.state.stop = {}
					r.journey.enter(); r.screen = "stop"
					await read("%s%d"%[k,done[k]])
	r.state.stop = {}
	r.state.cleared = 15; r.journey.generate(); r.refresh(); r.screen = "route"; await read("route")
	if r.front.waiting(): r.front.take(r.front.choose_from()[0])
	r.camp(); r.start(); await read("deploy"); r.fight(); g._process(3.0)
	await read("battle")
	g.phase = "ready"; g.auto = false; g.current = g.units.filter(func(u):return not u.evil)[0]; g.rebuild(); await read("turn")
	for u in [g.units.filter(func(v):return not v.evil and v.hero)[0],g.units.filter(func(v):return v.evil)[0]]:
		g.hud.sheet = u; r.screen = "sheet"; await read("sheet")
	r.screen = ""
	await foot(Vector2i(1280,720),"desk"); await foot(Vector2i(844,390),"phone")
	root.size = Vector2i(915,412); await process_frame
	r.screen = "pause"; await read("pause"); r.screen = "log"; await read("log"); r.screen = ""
	g.auto = true
	for i in 9000:
		g._process(1.0)
		if g.outcome: break
	for i in 12: g._process(.4)
	await read("result")
	if g.outcome=="승리":
		r.state.stop = {}; r.screen = "reward"; await read("reward")
	print(("FAIL" if bad else "PASS")+" letters: %d pages, %d faults"%[pages,bad])
	assert(listing or bad==0)
	quit()
