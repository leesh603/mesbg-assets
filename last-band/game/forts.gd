extends RefCounted
# Standing defences. men and heroes can be called up between waves; foe draws up the attackers.
# foe: men from common to rare, lords from lesser to greater, beasts, and the lords of every fifth wave.
const LIST = [
	{name="헬름 협곡",when="제3시대 3019년",map="helms_deep",weather="rain",people="로한",rival="아이센가드",swell=1.55,
		army=["theoden_foot","gamling","rohan_swordshield","rohan_archer","rohan_archer","rohan_spear"],
		men=["rohan_swordshield","rohan_archer","rohan_spear","rohan_royal_guard","galadhrim_bow"],heroes=["aragorn","legolas","gimli","haldir","eomer"],
		gift={10:["gandalf_white_mounted"]},
		foe={men=["uruk_scout","uruk_swordshield","uruk_pike","uruk_crossbow","uruk_berserker","uruk_swordshield2","uruk_sapper","uruk_scout_archer"],lords=["uruk_captain","ugluk","lurtz"],beasts=["isengard_troll"],boss=["lurtz","saruman"]}},
	{name="미나스 티리스",when="제3시대 3019년",map="pelennor",weather="dark",people="곤도르",rival="모르도르",
		army=["faramir","pippin","warrior_minas_tirith","warrior_minas_tirith","gondor_archer","gondor_archer"],
		men=["warrior_minas_tirith","gondor_archer","mt_spear","citadel_guard","ithilien_ranger"],heroes=["gandalf_white","imrahil","beregond","aragorn","legolas"],
		gift={10:["theoden","eomer"]},
		foe={men=["orc_sword","orc_archer","orc_spearman","morannon_orc","haradrim_bow","mordor_uruk","morgul_orc","morgul_knight"],lords=["orc_captain","gothmog","nazgul_sword"],beasts=["war_troll","mountain_troll"],boss=["gothmog","witchking_fellbeast"]}},
	{name="에레보르 정문",when="제3시대 2941년",map="erebor",weather="snow",people="드워프",rival="군다바드",
		army=["thorin","balin","dwarf_axeshield","dwarf_guardian","ironhills_crossbow","dwarf_ranger"],
		men=["dwarf_axeshield","dwarf_guardian","ironhills_crossbow","dwarf_2haxe","dwarf_ranger"],heroes=["dwalin","dain","kili","fili","bard","thranduil"],
		gift={10:["beorn_bear"]},
		foe={men=["gundabad_orc","hunter_orc","moria_goblin","goblin_bow","orc_twohanded","gundabad_warg_rider","bat_swarm"],lords=["orc_captain","azog"],beasts=["cave_troll","stone_giant"],boss=["bolg","azog"]}},
	{name="황금숲의 경계",when="제3시대 3019년",map="lothlorien",weather="fog",people="로스로리엔",rival="돌 굴두르",
		army=["celeborn","haldir","galadhrim_warrior","galadhrim_warrior","galadhrim_bow","galadhrim_bow"],
		men=["galadhrim_warrior","galadhrim_bow","galadhrim_elite_bow","elf_glaive","elf_seer"],heroes=["galadriel","legolas","glorfindel_foot","radagast"],
		gift={10:["gwaihir"]},
		foe={men=["mirkwood_spider","orc_sword","orc_archer","goblin_prowler","bat_swarm","morgul_orc"],lords=["orc_captain","spider_queen","khamul"],beasts=["cave_troll","hill_troll"],boss=["khamul","necromancer"]}},
	{name="곤돌린의 성문",when="제1시대 510년",map="gondolin",weather="clear",people="곤돌린",rival="앙그반드",
		army=["tuor","gondolin_guard","gondolin_guard","elf_bow","elf_bow","gondolin_guard"],
		men=["gondolin_guard","elf_bow","elf_glaive","noldor_warrior","nargothrond_ranger"],heroes=["ecthelion","glorfindel_foot"],
		gift={10:["thorondor"]},
		foe={men=["orc_sword2","orc_bow","orc_spear2","orc_twohanded","mirkwood_spider","warg_rider"],lords=["orc_captain","draugluin"],beasts=["hill_troll","cave_troll","stone_troll"],boss=["gothmog_balrog","glaurung"]}},
	{name="오르상크",when="제3시대 3019년",map="orthanc",weather="clear",people="아이센가드",rival="팡고른",
		army=["saruman","ugluk","uruk_swordshield","uruk_pike","uruk_crossbow","uruk_crossbow"],
		men=["uruk_swordshield","uruk_pike","uruk_crossbow","uruk_berserker","warg"],heroes=["lurtz","uruk_captain","grima"],
		gift={10:["isengard_troll"]},
		foe={men=["rohan_swordshield","rohan_archer","rohan_spear","hobbit_militia","rohan_rider","rohan_royal_guard","huorn"],lords=["merry","pippin","quickbeam"],beasts=["huorn","ent","beechbone"],boss=["quickbeam","gandalf_white_mounted"]}}
]

# ---- the list of strongholds
static func menu(m):
	var h = m.h
	var g = m.g
	var S = m.r.siege
	m.text("요새 방어",38,131,29,m.GOLD)
	m.text("웨이브마다 정비  ·  성채 함락 시 종료",206,130,19,m.GRAY)
	for i in LIST.size():
		var e = LIST[i]
		var box = Rect2(32+(i%3)*408,155+int(i/3)*269,394,254)
		m.buttons.append([box,"fort",i])
		if h.sunk(box):
			box.position.y += 3
		var done = S.best(e.name)
		h.plate(box,m.GOLD if done>=10 else m.LINE,m.INK)
		var bg = m.texture("res://expedition/%s.jpg"%e.map)
		var size = bg.get_size()
		var view = Rect2(box.position+Vector2(4,4),Vector2(386,150))
		h.draw_texture_rect_region(bg,view,Rect2(size.x*.12,size.y*.28,size.x*.76,size.x*.76*150/386),Color(.66,.67,.74))
		var ramp = S.STONE.get(e.map,0)
		h.draw_texture_rect_region(S.SHEET,Rect2(view.position+Vector2(145,40),Vector2(96,110)),Rect2(96*2,ramp*120,96,110))
		m.portrait(e.army[0],view.position+Vector2(72,84),118,126)
		m.portrait(e.foe.boss[0],view.position+Vector2(312,84),118,126)
		m.text(e.name,box.position.x+16,box.position.y+190,25,m.GOLD)
		m.text(e.when,box.position.x,box.position.y+189,16,m.GRAY,378,HORIZONTAL_ALIGNMENT_RIGHT)
		m.text("%s  대  %s"%[e.people,e.rival],box.position.x+16,box.position.y+229,19,m.TEXT)
		m.text("최고  %d웨이브"%done if done else "기록 없음",box.position.x,box.position.y+229,19,m.TEAL if done else m.GRAY,378,HORIZONTAL_ALIGNMENT_RIGHT)
