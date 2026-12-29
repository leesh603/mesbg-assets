extends RefCounted
# Names for common soldiers, by people. Heroes, beasts and trees keep the name they have.
const PEOPLE = {
	"gondor":"gondor","dol_amroth":"gondor","numenor":"gondor","arnor":"gondor","rohan":"rohan","rivendell":"elf","elf":"elf","lothlorien":"elf","doriath":"elf","mirkwood":"elf",
	"dwarf":"dwarf","iron_hills":"dwarf","shire":"shire","bree":"shire","dale":"dale","men":"dale"
}
const NAMES = {
	"gondor":["하르단","미나르딜","베르길","타르곤","이오를라스","발라드","다므로드","에라딜","보론딜","칼리온","두르실","아란길","에르노스","말란드","에스텔단","린디르","아르킬","바란노르","길로스","하드렌","타란돌","오로딜","벨라드","에카르딜","론도르","모르단","누르길","사이론","아밀란","벨레그단","두르노스","에레기온","칼렌딜","이스트란","바르단","길미스"],
	"rohan":["에오윈드","그림헤레","레오프릭","가르문드","프레다","월프헬름","덴윈","고드윈드","에오헬름","헤레볼드","게알문드","브레고윈","둔헬름","에오레드","그림윈","홀드레드","레오문드","윈프리트","펜골드","에드힐드","군드레드","아엘프문드","헤레문드","프레아헬름","가르윈","레오드윈","월드레드","헬름헤레","에르문드","고드헤레","브라이트윈","스톤헬름"],
	"elf":["갈라드온","에레그시르","미스론드","누이노르","칼렌디르","아에그로스","실마론","로스림","에델로스","마이레노르","타우론딜","에이레노르","켈레브론","라에로스","님로스","엘레미르","파엘론","오로시르","하에론","루인딜","아이나론","멜리로스","에를리노스","길미르","탈리노르","레나로스","이스틸론","엘라노르딜","모리시르","카에론"],
	"dwarf":["하르그림","보르단","스카피드","두르긴","그로르문드","프라그","노르비","토르단","브룬드","기믈로르","로니르","스토리","다그린","보르기","하나르","프룬딘","그림니르","알비스","두라그","스키르피르","나이닌","게르킨","브로카르","투르스트","할로인","모트소그","드루핀","하우그스포리","오르발드","그란딘"],
	"shire":["톨만","하프레드","윌코","로빈","다도","포스코","할팍스","멘토","코티","도디나스","핀갈","바르도","모스코","폴로","안드와이즈","토비","고르불락","일버릭","세드락","멜리로트","마르마두크","로디","홉슨","캐러독"],
	"dale":["브란드릭","에이나르","시그먼드","토르발","하콘","아르비드","올레그","이바르","스벤","로딘","에르릭","할가르","군나르","레이프","요른","비다르","토르스텐","구드문","라그닐","울프릭","하랄드","크누트","아스문드","에길"]
}

static func people(u):
	if u.hero or u.mm>=60 or u.role in ["civil","beast","monster"]:
		return ""
	return PEOPLE.get(u.faction,"")

# A name nobody living carries, and if possible none of the dead either.
static func pick(u,taken,luck):
	var list = NAMES.get(people(u),[])
	if not list:
		return ""
	var free = list.filter(func(n):return n not in taken)
	return (free if free else list)[posmod(luck,(free if free else list).size())]
