extends RefCounted

const PAGE_ROWS = 8
const MAX_RESIDENT = 24
var seen = {} # frame in which a page was last drawn
const FACTIONS = {
	"original":"원화", "gondor":"곤도르","rohan":"로한","mordor":"모르도르","isengard":"아이센가드",
	"rivendell":"리븐델","elf":"엘프","lothlorien":"로스로리엔","dwarf":"드워프","moria":"모리아",
	"harad":"하라드","angmar":"앙그마르","maiar":"마이아","angband":"앙그반드","arnor":"아르노르",
	"dead":"망자의 군대","men":"인간","numenor":"누메노르","dol_guldur":"돌 굴두르","shire":"샤이어",
	"gundabad":"군다바드","dunland":"던랜드","easterling":"동부인","rhun":"룬","eagle":"독수리",
	"beorning":"베오른 일족","ent":"엔트","fangorn":"팡고른","doriath":"도리아스","umbar":"움바르",
	"bree":"브리","dale":"데일","other":"기타","dragon":"용","mirkwood":"머크우드","erebor":"에레보르",
	"iron_hills":"철산","dol_amroth":"돌 암로스","valinor":"발리노르"
}
const FLYERS = ["bat","eagle","wyvern","dragon"]
const HEAVY = ["troll","giant","mammoth","bear","oak","firelord","water","dragon"]
const RIDERS = ["knight","rider","steed","wargRider","lancer","horseBow","blackHorse","camel","highKing","goat","boar","cart","hare","marshal","scoutHorse","whiteHorse"]
const POLES = ["spear","footpike","orcPike","standard","orcSpear","greenSpear","sunSpear"]
const SETS = {
	"forestBow":"숲 장궁","sunSpear":"남부 창병","greenSpear":"방패창","lady":"귀족검",
	"scoutHorse":"유격기병","whiteHorse":"마법 기병","orcSpear":"오크 창병",
	"ranger":"유격검","ranger2":"경보병","prince":"왕실검","spear":"장창","shield":"검방",
	"round":"원형 방패","captain":"기사검","shieldLord":"방패검","axe":"전투도끼","dwarf":"드워프 도끼","hill":"양손도끼",
	"small":"단검","hood":"숲궁수","woods":"수렵궁","longbow":"엘프궁","bow":"중궁수","cross":"석궁",
	"orc":"곡도","orcPike":"장창병","orcBow":"오크궁","uruk":"중보병","brute":"광전사","chief":"오크 대장",
	"goblin":"고블린","south":"남부 곡도","footpike":"창병","standard":"기수","elf":"엘프검","gold":"엘프 장검",
	"king":"왕실 근위","grey":"지팡이","mage":"마법","wraith":"망령","mace":"철퇴","rider":"기마검",
	"steed":"백마","knight":"기마창","marshal":"기마 장창","horseBow":"기마궁","blackHorse":"흑마",
	"lancer":"돌격창","wargRider":"와르그 기병","highKing":"왕실 기병","camel":"낙타","goat":"산양",
	"boar":"멧돼지","cart":"전차","hare":"토끼","troll":"갑옷 트롤","giant":"거인","wolf":"늑대","oak":"나무거인",
	"spider":"거미","mammoth":"전투 코끼리","wyvern":"펠비스트","firelord":"화염 악마","bear":"곰",
	"eagle":"맹금","bat":"박쥐","dragon":"용","water":"심해 괴수"
}
var rows = JSON.parse_string(FileAccess.get_file_as_string("res://field/catalog.json"))
var first: int
var cache = {}
var sheets
var groups = {}
var factions = []

func register(g):
	first = g.ORIGINAL.size()
	g.SHOWCASE.assign(g.ORIGINAL)
	for row in rows:
		g.SHOWCASE.append(row.id)
		g.HEIGHTS.append(int(row.height))
		g.TRAIL.append(Color(row.trail).lightened(.44))
	groups.original = range(first)
	for faction in FACTIONS:
		if faction!="original":
			groups[faction]=[]
	for i in g.SHOWCASE.size():
		groups[g.roster[g.SHOWCASE[i]].faction].append(i)
	factions = groups.keys()

func kit(i):
	return rows[i-first].kit if i>=first else ""

func page(i):
	var key = int((i-first)/float(PAGE_ROWS))
	var tex = cache.get(key)
	if tex:
		cache.erase(key)
	else:
		tex = sheets.open("page%d"%key)
		if not tex:
			return sheets.blank
	# The least recently drawn page goes, but never one that belongs to the frame being drawn.
	var now = Engine.get_process_frames()
	if cache.size()>=MAX_RESIDENT:
		var old = cache.keys()[0]
		if now-seen.get(old,-9)>4 or cache.size()>=MAX_RESIDENT*2:
			cache.erase(old)
			seen.erase(old)
	cache[key] = tex
	seen[key] = now
	return tex

func local_row(i):
	return (i-first)%PAGE_ROWS if i>=first else i

# Symmetric footprint around the foot pivot, measured on the idle frame.
const WIDTHS = [66,62,48,62,40,48,62,76,90,40,48,88,94,80,52,90,62,74,56]

func width(i):
	return rows[i-first].width if i>=first else WIDTHS[i]

# Sheets these fighters stand on: every pose first, orders and falls after.
func names(ids,g,extra=true):
	var out = []
	for id in ids:
		var i = g.SHOWCASE.find(id)
		if i>=first and "page%d"%int((i-first)/float(PAGE_ROWS)) not in out:
			out.append("page%d"%int((i-first)/float(PAGE_ROWS)))
	if extra:
		for id in ids:
			for kind in ["fallen","actions"]:
				var name = kind+str(floori(g.SHOWCASE.find(id)/100.0))
				if name not in out:
					out.append(name)
	return out
