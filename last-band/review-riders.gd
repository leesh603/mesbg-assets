extends SceneTree
# Each row shows two hire cards and both combat poses at the same battlefield zoom.
const PAIRS = [
	["mt_swordshield","gondor_knight",false],
	["dol_amroth_knight_foot","dol_amroth_knight",false],
	["rohan_spear","rohan_rider",false],
	["rohan_archer","rohan_outrider",false],
	["rohan_royal_guard","rohan_royal_guard_mounted",false],
	["rohan_swordshield","rohan_redshield",false],
	["ironhills_spearshield","goat_rider",false],
	["elf_swordshield","elf_knight",false],
	["elf_spear","elven_lancer",false],
	["galadhrim_warrior","galadhrim_knight",false],
	["arnor_warrior","arnor_knight",false],
	["orc_spearman","warg_rider",false],
	["black_numenorean","black_numenorean_mounted",false],
	["black_numenorean","morgul_knight",false],
	["orc_spearman","warg_rider_spear",false],
	["orc_archer","warg_rider_bow",false],
	["gundabad_orc","gundabad_warg_rider",false],
	["haradrim_spear","haradrim_raider",false],
	["mahud_raider","mahud_camel_raider",false],
	["mahud_raider","camel_rider",false],
	["easterling_swordshield","easterling_kataphrakt",false],
	["easterling_archer","easterling_mounted_archer",false],
	["khandish_warrior","khandish_horseman",false],
	["khandish_warrior","khandish_chariot",false],
	["variag_warrior","variag_horseman",false],
	["dunlending_warrior","dunlending_horseman",false],
	["dead_soldier","dead_rider",false],
	["numenorean_warrior","numenorean_knight",false],
	["glorfindel_foot","glorfindel_mounted",false],
	["aragorn","aragorn_mounted",false],
	["boromir","boromir_mounted",false],
	["gandalf","gandalf_mounted",false],
	["elrond","elrond_mounted",false],
	["turgon","turgon_mounted",false],
	["fingon","fingon_mounted",false],
	["ecthelion","ecthelion_mounted",false],
	["maedhros","maedhros_mounted",false],
	["finrod_felagund","finrod_felagund_mounted",false],
	["celegorm","celegorm_mounted",false],
	["tuor","tuor_mounted",false],
	["hurin_thalion","hurin_thalion_mounted",false],
	["thingol","thingol_mounted",false],
	["witchking_foot","witchking_mounted",false],
	["witchking_foot_mace","witchking_mounted",false],
	["eowyn","eowyn_mounted",false],
	["dwimmerlaik","dwimmerlaik_mounted",false],
	["faramir","faramir_mounted",false],
	["gamling","gamling_mounted",false],
	["khamul","khamul_mounted",false],
	["fingolfin","fingolfin_mounted",false],
	["imrahil","imrahil_mounted",false],
	["elendil","elendil_mounted",false],
	["bolg","bolg_mounted",false],
	["thranduil","thranduil_mounted",false],
	["feanor","feanor_mounted",false],
	["turin","turin_mounted",false],
	["beleg","beleg_mounted",false],
	["dain","dain_boar",false],
	["azog","azog_warg_rider",false],
	["halbarad","halbarad_mounted",false],
	["gil_galad","gil_galad_mounted",false],
	["cirdan","cirdan_mounted",false],
	["erkenbrand","erkenbrand_mounted",false],
	["dark_marshal","dark_marshal_mounted",false],
	["shadow_lord","shadow_lord_mounted",false],
	["betrayer","betrayer_mounted",false],
	["tainted","tainted_mounted",false],
	["undying","undying_mounted",false],
	["isildur","isildur_mounted",false],
	["gandalf_white","gandalf_white_mounted",false],
	["theoden_foot","theoden",false],
	["eomer_foot","eomer",false],
	["elfhelm","elfhelm_mounted",false],
	["aragorn_blackgate","aragorn_blackgate_mounted",false],
	["azog_foot","azog_warg_rider",false],
	["cirion","cirion_mounted",false],
	["deorwine","deorwine_mounted",false],
	["grimbold","grimbold_mounted",false],
	["harding","harding_mounted",false],
	["arvedui","arvedui_mounted",false],
	["forsaken","forsaken_mounted",false],
	["thrydan","thrydan_mounted",false],
	["arathorn","arathorn_mounted",false],
	["dunhere","dunhere_mounted",false],
	["guritz","guritz_mounted",false],
	["hera","hera_mounted",false],
	["frealaf","frealaf_mounted",false],
	["earnur","earnur_mounted",false],
	["anarion","anarion_mounted",false],
	["maeglin","maeglin_mounted",false],
	["guthlaf","guthlaf_mounted",false],
	["rohan_royal_guard","sons_of_eorl",true],
	["theoden_foot","theodred",true],
	["eomer_foot","eorl_the_young",true],
	["eomer_foot","eomund",true],
	["eomer_foot","eorl_the_young_mounted",true],
	["black_numenorean","mouth_of_sauron",true],
	["orc_captain","sharku",true],
	["orc_captain","warg_chieftain",true],
	["witchking_foot","witchking_mounted_sheet",false],
	["nazgul_sword","nazgul_mounted",false],
	["radagast","rhosgobel_rabbit",true],
	["easterling_warlord","dragon_knight",true],
	["khandish_warrior","khandish_chieftain",true],
]
var g
var panel = Node2D.new()
var page = 0

func _initialize(): call_deferred("go")

func go():
	var path = OS.get_cmdline_user_args()[0]
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g.hide()
	g.hud.hide()
	g.run.screen = "hire"
	g.hud.menu.h = panel
	g.hud.menu.g = g
	var ids = {}
	for row in PAIRS:
		assert(row[0] in g.SHOWCASE and row[1] in g.SHOWCASE)
		assert(not g.mounted(g.SHOWCASE.find(row[0])),row[0])
		ids[row[1]] = true
	for art in g.SHOWCASE.size():
		assert(g.mounted(art)==ids.has(g.SHOWCASE[art]),g.SHOWCASE[art])
	root.add_child(panel)
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.draw.connect(render)
	for j in ceili(PAIRS.size()/12.0):
		page = j
		panel.queue_redraw()
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(path+"/row%d.png"%j)==OK)
	print("PASS ",ids.size()," mounts / ",PAIRS.size()," pairs")
	quit()

func render():
	panel.draw_rect(Rect2(0,0,1280,720),Color("1c2d34"))
	for i in 12:
		var index = page*12+i
		if index>=PAIRS.size(): break
		var row = PAIRS[index]
		var at = Vector2(426*(i%3),180*floori(i/3.0))
		for j in 2:
			var id = row[j]
			var art = g.SHOWCASE.find(id)
			var box = Rect2(at+Vector2(4+j*114,6),Vector2(112,130))
			panel.draw_rect(box,Color("10131a"))
			g.hud.menu.stand(id,box.position+Vector2(55,126),1.42,box)
			g.pose(art,0,at+Vector2(266+94*j,134),1,Color.WHITE,g.GIANT.scale_for(g,art)*1.02,0,0,panel)
		var label = "%d  %s%s   /   %s"%[index+1,"* " if row[2] else "",g.roster[row[0]].name,g.roster[row[1]].name]
		panel.draw_string(g.hud.FONT,at+Vector2(8,165),label,HORIZONTAL_ALIGNMENT_LEFT,414,16,Color("efcc92"))
