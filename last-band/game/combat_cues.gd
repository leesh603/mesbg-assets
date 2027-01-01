extends RefCounted
# Seconds in the action clock. The painted windup, strike and recovery are
# held intact. Only the position on the ground moves between those poses.
# windup end, strike end, settle, reach, weight shift, sound lead
const BEATS = {
	"orc_spearman":        [.285,.505,.685,.149,.062,.091],
	"warg_rider":          [.26,.49,.69,.128,.02,.104],
	"aragorn":             [.26,.48,.69,.178,.078,.126],
	"boromir":             [.28,.51,.72,.128,.046,.117],
	"legolas":             [.24,.46,.62,.066,.032,.081],
	"gimli":               [.32,.48,.76,.122,.081,.148],
	"gandalf":             [.29,.52,.73,.107,.052,.103],
	"dain_boar":           [.31,.50,.75,.084,.022,.144],
	"glorfindel_foot":     [.24,.47,.63,.154,.054,.104],
	"glorfindel_mounted":  [.25,.48,.67,.094,.012,.113],
	"theoden_foot":        [.27,.51,.71,.136,.052,.121],
	"theoden":             [.28,.51,.73,.089,.017,.119],
	"imrahil":             [.25,.49,.67,.148,.044,.108],
	"imrahil_mounted":     [.29,.54,.74,.054,.000,.093],
	"dol_amroth_knight_foot":[.28,.50,.70,.131,.051,.116],
	"dol_amroth_knight":   [.30,.53,.76,.062,.000,.098],
	"mt_swordshield":      [.27,.49,.72,.142,.063,.111],
	"gondor_archer":       [.26,.46,.64,.073,.031,.082],
	"witchking_foot":      [.32,.53,.78,.105,.065,.152],
	"witchking_mounted":   [.30,.51,.75,.086,.014,.135],
	"witchking_fellbeast": [.31,.54,.79,.044,.023,.157],
	"nazgul_fellbeast":    [.29,.52,.77,.051,.019,.141],
	"orc_sword":           [.23,.46,.66,.182,.096,.112],
	"orc_archer":          [.25,.47,.65,.085,.041,.092],
	"cave_troll":          [.33,.51,.80,.081,.049,.166],
	"balrog":              [.32,.55,.79,.064,.038,.171]
}

static func lead(id):
	return BEATS[id][5] if id in BEATS else .12

static func frame(id,t):
	var b = BEATS[id]
	return 5 if t<b[0] else (2 if t<b[1] else (6 if t<b[2] else 0))

static func travel(id,t,charge):
	var b = BEATS[id]
	var forward = smoothstep(.02 if charge else b[0]-.062,.385,t)
	var brace = 0.0 if charge else b[4]*smoothstep(0,b[0]-.07,t)
	return (b[3]*forward-brace*(1-forward))*(1-smoothstep(b[1],b[2],t))

static func recoil(life,mass,heavy,damage):
	var strength = (21.0 if heavy else 13.0) if damage else 5.0
	return strength*clampf(32.0/mass,.36,1.0)*smoothstep(0,.075,life)*(1-smoothstep(.09,.34,life))

# A drawn string or quarrel belongs only to a shot. Use the low carry and
# planted stride for a shoulder check. Riders drive through with the mount.
static func close_frame(id,t,extended,rider):
	var wind = BEATS[id][0] if id in BEATS else (.29 if rider else .27)
	var end = BEATS[id][1] if id in BEATS else (.53 if rider else .49)
	if t<.10 or t>=end:return 0
	return 8-extended if t<wind else extended

static func close_travel(t,rider,charge):
	var reach = .112 if rider else .186
	var advance = smoothstep(.05 if charge else .205,.386,t)
	var shift = 0.0 if rider else .046*smoothstep(.03,.18,t)*(1-advance)
	return reach*advance*(1-smoothstep(.47,.68,t))-shift

# Arrow or bolt tips relative to the planted foot. On mounts the nose can
# reach past the arrow. The scout releases from his fifth indexed cel.
const ARROW_TIP = {
	"gondor_archer": Vector2(41,-55),
	"orc_archer": Vector2(37,-46),
	"ithilien_ranger": Vector2(37,-47),
	"legolas": Vector2(48,-42),
	"mt_bowman": Vector2(37,-53),
	"orc_bow": Vector2(40,-43),
	"dwarf_ranger": Vector2(39,-42),
	"elf_bow": Vector2(42,-55),
	"uruk_crossbow": Vector2(39,-54),
	"haradrim_bow": Vector2(50,-51),
	"rohan_archer": Vector2(44,-52),
	"rohan_outrider": Vector2(40,-82),
	"goblin_bow": Vector2(43,-33),
	"uruk_scout_archer": Vector2(43,-51),
	"hobbit_bounder": Vector2(34,-30),
	"faramir": Vector2(40,-60),
	"lurtz": Vector2(40,-52),
	"beleg": Vector2(49,-46),
	"bard": Vector2(52,-48),
	"kili": Vector2(39,-44),
	"hunter_orc": Vector2(53,-51),
	"ghan_buri_ghan": Vector2(43,-41),
	"silvan_archer": Vector2(41,-44),
	"blackroot_archer": Vector2(40,-39),
	"damrod": Vector2(44,-64),
	"duinhir": Vector2(40,-52),
	"vrasku": Vector2(41,-56),
	"warg_rider_bow": Vector2(31,-64),
	"anborn": Vector2(43,-54),
	"harding": Vector2(41,-54),
	"easterling_archer": Vector2(51,-47),
	"dunlending_archer": Vector2(50,-49),
	"numenorean_archer": Vector2(52,-50),
	"narzug": Vector2(52,-45),
	"falathrim_archer": Vector2(39,-59),
	"nargothrond_ranger": Vector2(43,-52),
	"corsair_crossbowman": Vector2(52,-46),
	"easterling_mounted_archer": Vector2(55,-77),
	"arnor_archer": Vector2(49,-47),
	"duilin": Vector2(45,-57),
	"esgaroth_archer": Vector2(51,-44),
	"harding_mounted": Vector2(40,-77),
	"citadel_guard_bow": Vector2(40,-59),
	"osgiliath_bow": Vector2(43,-55),
	"ironhills_crossbow": Vector2(36,-40),
	"galadhrim_bow": Vector2(48,-58),
	"galadhrim_elite_bow": Vector2(46,-60),
	"mirkwood_ranger": Vector2(54,-51),
	"arnor_ranger": Vector2(54,-51),
	"orc_elite_tracker": Vector2(42,-37),
}

static func arrow_origin(id,feet,face,scale):
	return feet+ARROW_TIP[id]*Vector2(face,1)*scale
