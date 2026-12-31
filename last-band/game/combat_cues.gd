extends RefCounted
# Seconds in the action clock. The painted windup, strike and recovery are
# held intact. Only the position on the ground moves between those poses.
# windup end, strike end, settle, reach, weight shift, sound lead
const BEATS = {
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
