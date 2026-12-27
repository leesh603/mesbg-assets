extends RefCounted
# Short names and buttons speak English in the Ringbearer letters; rules and descriptions stay Korean.
# The font only has letters and figures, so a text is taken over only when every part of it has a word here.
const WORDS = {
	"원정 시작":"Begin the Quest","원정 계속":"Continue","원정 완수":"Quest Complete","전투 계속":"Resume Battle","역사 전투":"Legends","진영 전투":"Factions","요새 방어":"Strongholds","시련의 장":"Trials","도트 도감":"Gallery","규칙":"Lore","업적":"Honours","설정":"Settings",
	"부대 편성":"Warband","자동 편성":"Auto Pick","자동 전투":"Auto Battle","선호":"Prefer","금지":"Never","위력 배분":"Might","굴림 우선":"Dice First","균형":"Balanced","행동 우선":"Deeds First","초기화":"Reset","고유 행동":"Own Deed","병력 영입":"Muster","원정대 결성":"Fellowship","병력 정보":"Companion","전투단 유물":"Relics","유물":"Relics","상점":"Market","프랜싱 포니":"The Prancing Pony","출전 배치":"Deploy","전리품":"Spoils","특기":"Gifts","야영":"Camp","상인":"Trader","사건":"Tidings","새 원정":"New Quest","한도 +50":"More Men",
	"위협":"Threat","기록":"Log","지원":"Aid","자동":"Auto","공격":"Attack","사격":"Shoot","방어":"Defend","방패":"Shield","방패 막기":"Blocked","방패를 든다":"Raise Shield","맞선다":"Fight Back","마법":"Magic","영웅":"Heroic","소모품":"Items","대기":"Wait","무르기":"Undo","차례 종료":"End Turn",
	"이동":"Move","돌진":"Charge","사용":"Use","발동":"Invoke","시전":"Cast","행동점":"Action","기세":"Spirit","승률":"Win","명중":"Hit","처치":"Kill","피격":"Risk","수락":"Accept","거절":"Refuse","유지":"Keep","결투":"Duel","피해 +1":"One More Wound","의지":"Will",
	"승리":"Victory","패배":"Defeat","빗나감":"Miss","동점 승리":"Tie Won","동점 패배":"Tie Lost","피해 없음":"No Wound","주도권":"Priority","아군 주도권":"Our Priority","적 주도권":"Enemy Priority",
	"밀치기":"Shove","창벽":"Spearwall","휩쓸기":"Sweep","강타":"Smash","연격":"Flurry","은밀":"Stealth","제압":"Pin","차지":"Charge","카발리 차지":"Cavalry Charge","프론":"Prone","경계":"Watch","밀어붙이기":"Barge","찢기":"Rend","기립":"Stand","던지기":"Hurl","충격파":"Blast","고무":"Rally","도약":"Leap",
	"방패 밀치기":"Shield Shove","연속 베기":"Flurry of Blows","제압 사격":"Pinning Shot","내던지기":"Hurl",
	"영웅적 이동":"Heroic Move","영웅적 돌격":"Heroic Charge","영웅적 전투":"Heroic Combat","영웅적 사격":"Heroic Shoot","영웅적 행군":"Heroic March","영웅적 일격":"Heroic Strike","영웅적 방어":"Heroic Defence","영웅적 힘":"Heroic Strength","영웅적 도전":"Heroic Challenge","영웅적 결의":"Heroic Resolve","영웅적 조준":"Heroic Accuracy","영웅적 집중":"Heroic Channel",
	"영웅적 행동":"Heroic Actions","특별 규칙":"Special Rules","도감":"Gallery","닫기":"Close","다음":"Next","이전":"Back","취소":"Cancel","계속":"Continue","일시 정지":"Paused","전투 포기":"Leave Battle","효과음":"Sound","음악":"Music","켜짐":"On","꺼짐":"Off","작게":"Low","전투 속도":"Speed","위력 사용":"Might","직접 선택":"By Hand","흔들림 · 진동":"Shake","쉬움":"Easy","보통":"Normal","어려움":"Hard","절망":"Despair","새 원정 시작":"Begin Anew",
	"전투 시작":"To Battle","원정 지도":"Open the Map","도전":"Challenge","선택":"Choose","선택 취소":"Unchoose","프로필":"Profile","입장":"Enter","출발":"Depart","건너뛰기":"Skip","나중에":"Later","야영지":"Camp","다시 도전":"Try Again","진영 선택":"Factions","다른 전장":"Another Field","나가기":"Leave","시설":"Works","병력":"Men","정비":"Repair",
	"후보 교체":"New Faces","상품 교체":"New Wares","치료":"Heal","부상 치료":"Heal","편성 변경":"Reshuffle","고갯길 전투":"The Pass","마구간":"Stable","군마 구입":"Buy Horse","탈것 구입":"Buy Mount","예비대로":"To Reserve","출전 편성":"To the Field","장비 정비":"Gear","지원군":"Allies","함정":"Traps","장착":"Equip","보관":"Store","판매":"Sell","재구매":"Buy Back","해제":"Remove","안장 해제":"Remove Saddle","영입 확정":"Muster Them","구입":"Buy","구매":"Buy","계약":"Hire","탑승":"Mount","하마":"Dismount","오늘의 전투":"Battle of the Day",
	"기본":"Basics","영웅 · 마법":"Heroes and Magic","기술 · 지형":"Arts and Ground","요새 · 전투단":"Forts and Warbands","전투 기록":"Battle Log","원정 난이도":"Difficulty","라운드":"Round","생존":"Standing","금화":"Gold","군기":"Morale","장비":"Gear","출전":"In the Field","정예":"Elite","결전":"Final Battle","전투":"Battle","휴식":"Rest",
	"곤돌린의 몰락":"The Fall of Gondolin","최후의 동맹":"The Last Alliance","고블린 마을 탈출":"Goblin Town","다섯 군대 전투":"The Five Armies","아몬 술의 밤":"Night on Amon Sul","마자르불의 방":"Chamber of Mazarbul","크하잣둠의 다리":"Bridge of Khazad Dum","아몬 헨":"Amon Hen","헬름 협곡":"Helms Deep","오스길리아스 퇴각":"Retreat from Osgiliath","펠렌노르 평원":"The Pelennor Fields","검은 문":"The Black Gate"
}
static var made = {}

static func latin(t):
	if t=="" or not (t.unicode_at(0)>=65 and t.unicode_at(0)<=90):
		return false
	for i in t.length():
		var c = t.unicode_at(i)
		if not (c==32 or c>=48 and c<=57 or c>=65 and c<=90 or c>=97 and c<=122):
			return false
	return true

static func tongue(text):
	text = str(text)
	if made.has(text):
		return made[text]
	var out = say(text)
	if made.size()>900:
		made.clear()
	made[text] = out
	return out

static func say(text):
	if WORDS.has(text):
		return WORDS[text]
	if text.ends_with("라운드") and text.trim_suffix("라운드").is_valid_int():
		return "Round "+text.trim_suffix("라운드")
	if text.ends_with("웨이브 시작"):
		return "Wave "+text.trim_suffix("웨이브 시작")
	var parts = text.replace("금화","금").split(" ",false)
	# "name  12금", "name   on", "name   ×2"
	for cut in range(parts.size()-1,0,-1):
		var head = " ".join(parts.slice(0,cut))
		if not WORDS.has(head):
			continue
		var tail = " ".join(parts.slice(cut))
		if WORDS.has(tail):
			return WORDS[head]+" "+WORDS[tail]
		if tail.trim_suffix("금").strip_edges().is_valid_int():
			return WORDS[head]+" "+tail.trim_suffix("금").strip_edges()+("g" if tail.ends_with("금") else "")
		if tail.begins_with("×"):
			return WORDS[head]+" x"+tail.substr(1)
	return ""
