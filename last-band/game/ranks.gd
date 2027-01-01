extends RefCounted
# Cosmetic only. Allocate once, independent of combat rolls, draw order or
# network timing. Fill gaps left by departing soldiers before repeating.
const CUTS = [
	# breadth, height, lean towards the foe, light on cloth and armour
	[1.0,1.0,0.0,Color.WHITE],
	[1.038,.977,.066,Color("ffeed7")],
	[.967,1.027,-.045,Color("d9e9ff")],
	[.98,1.014,.026,Color("e2f0fb")],
	[1.052,1.007,.035,Color("f4dac0")],
	[1.007,.97,-.027,Color("ece1d3")]
]
const PAINTED = [
	"mt_swordshield","elf_spear","rohan_archer","rohan_rider","dol_amroth_knight",
	"goat_rider","gundabad_orc","gundabad_warg_rider","moria_goblin","orc_sword","mirkwood_spider","warg_rider"
]
# A few named characters are listed as regular troops in the old roster.
const EXCEPTIONS = ["bill_ferny","ghan_buri_ghan","gollum"]
const CREATURES = ["mirkwood_spider","cave_troll","wild_warg","warg","warg_alpha","werewolf",
	"hill_troll","mountain_troll","stone_troll","war_troll","isengard_troll",
	"olog_hai","half_troll","war_hound","ent","huorn","cave_drake"]

static func eligible(id,unit):
	if unit.hero or unit.get("unique","") or id in EXCEPTIONS:return false
	return unit.role in ["infantry","cavalry","support"] or id in CREATURES

static func assign(others,id,start=0):
	var counts = [0,0,0,0,0,0]
	for other in others:
		if other.id==id and other.has("livery"):
			counts[posmod(int(other.livery),CUTS.size())]+=1
	var least = counts.min()
	for offset in CUTS.size():
		var slot = posmod(start+offset,CUTS.size())
		if counts[slot]==least:return slot
	return 0

static func painted(id,slot):
	if id=="rohan_rider":return slot in [1,5] # keep the original three coats in a full file
	return slot%2==1 and id in PAINTED

# Only poses with planted feet and a held weapon. Never hold an arrow at
# full draw, a horse mid-stride, or the block frame used to signal defence.
const READY = [
	"gondor_archer","orc_archer","mt_spear","ithilien_ranger","dwarf_guardian",
	"haradrim_spearman","mt_spearshield","mt_bowman","orc_spear2","orc_bow","dwarf_axeshield",
	"dwarf_ranger","elf_bow","uruk_pike","uruk_crossbow","haradrim_spear","rohan_swordshield",
	"rohan_spear","rohan_archer","orc_tracker","black_guard","goblin_spear","goblin_bow",
	"hobbit_shirriff","hobbit_bounder","mirkwood_sentinel","silvan_archer","blackroot_archer",
	"numenorean_spearman","easterling_archer","dol_amroth_man_at_arms","vault_warden",
	"falathrim_archer","nargothrond_ranger","gondolin_guard","rohan_yeoman","mahud_blowpipe",
	"arnor_archer","esgaroth_archer","osgiliath_spearshield","osgiliath_bow",
	"ironhills_spearshield","ironhills_crossbow","galadhrim_bow","galadhrim_elite_bow",
	"mirkwood_ranger","orc_elite_tracker","mirkwood_spider","dwarf_banner","rohan_banner"
]
const LOW = [
	"warg_alpha","werewolf","war_hound","warrior_minas_tirith","orc_sword","citadel_guard",
	"elf_swordsman","moria_goblin","uruk_berserker","orc_spearman","uruk_swordshield",
	"morannon_orc","rohan_royal_guard","mt_swordshield","mt_fountain_guard","orc_sword2",
	"orc_swordshield","orc_twohanded","dwarf_2haxe","khazad_guard","iron_guard","elf_swordshield",
	"elf_glaive","galadhrim_warrior","uruk_swordshield2","uruk_scout","uruk_berserker2",
	"easterling_phalanx","easterling_swordshield","osgiliath_veteran","lossarnach_axeman",
	"pelennor_militia","black_numenorean","goblin_shield","dunlending_warrior",
	"dunlending_huscarl","ranger_north","dead_soldier","gundabad_orc","noldor_warrior",
	"numenorean_warrior","arnor_warrior","variag_warrior","morgul_stalker","dunlending_berserker",
	"dead_spearman","palace_guard","abrakhan_guard","doriath_warrior","edain_warrior",
	"mordor_uruk","morgul_orc","morgul_rat","serpent_guard","khandish_warrior","dale_warrior",
	"mahud_raider","citadel_guard_bow","dol_amroth_swordshield","dol_amroth_knight_foot",
	"rohan_helmingas","ironhills_warrior","morannon_swordshield","dale_guard","cave_troll",
	"mountain_troll","war_troll","warg","ent","olog_hai","hill_troll","half_troll","cave_drake",
	"stone_troll","huorn","isengard_troll","dunlending_shaman","dwarf_shieldbearers"
]

static func waiting(id,slot):
	if slot in [0,5] or painted(id,slot):return 0
	if slot==2 and id not in PAINTED:return 0
	if id in READY:return 5
	if id in LOW:return 6
	return 0

static func stance(slot,idle,riding):
	var cut = CUTS[slot]
	var lean = -cut[2] if idle else 0.0
	if riding:lean*=.42
	return Transform2D(Vector2(cut[0],0),Vector2(lean,cut[1]),Vector2.ZERO)
