extends RefCounted
# What stands on a fighter's profile in the tabletop game: which heroic actions he may declare and his special rules.
# A rule is [name, text, hooks]. A hook is [key, amount, against, when, how]: against uses valor.matches(),
# when names a situation (see fits), how is "m" melee, "s" shooting or "" both.
const ACTS = {"M":"march","S":"strike","D":"defence","G":"strength","C":"challenge","R":"resolve","A":"accuracy","H":"channel"}
const FOES = {"orc":"오크 · 고블린","elf":"요정","dwarf":"드워프","man":"인간","rohan":"로한","angmar":"앙그마르","mordor":"모르도르","gundabad":"군다바드"}
const RULES = {
	# ---- common rules
	"mighty":["위대한 영웅","차례마다 무료 권능 1",[["mighty",1]]],
	"wise":["마르지 않는 의지","차례마다 무료 의지 1",[["wise",1]]],
	"expert":["속사","사격 2회",[["shots",1]]],
	"sharp":["저격수","엄폐 무시",[["sure",1]]],
	"resist":["마법 저항","저항 주사위 +1",[["resist",1]]],
	"terror":["공포","용기 5 미만 적 결투 -1",[]],
	"harbinger":["악의 전조","주변 5칸 적 용기 -1",[["dread",5]]],
	"fearless":["두려움 없음","용기 판정 자동 통과",[["calm",1]]],
	"bodyguard":["근위대","대장 생존 시 용기 판정 자동 통과",[["guard",1]]],
	"burly":["괴력","양손 무기 결투 -1 무시",[["burly",1]]],
	"backstab":["배후 습격","포위된 적 부상 +1",[["wound",1,"","trapped","m"]]],
	"kings":["왕들의 파멸","실패한 부상 재굴림",[["again",2]]],
	"poison":["독","부상 1 재굴림",[["again",1]]],
	"venom":["맹독","실패한 부상 재굴림  ·  부상 6 피해 2",[["again",2],["six",2]]],
	"blades":["망자의 칼날","방어 대신 용기로 부상 판정",[["spectral",1,"","","m"]]],
	"blow":["강력한 일격","부상 1회당 피해 2",[["blow",2,"","","m"]]],
	"monstrous":["괴수 돌진","돌진 시 공격 +1  ·  결투 승리 시 넘어짐",[["edge",1,"","charge","m"],["knock",2,"","charge","m"]]],
	"horse":["기마 군주","기마 시 피해 6+ 무시",[["save",6,"","mounted"]]],
	"rider":["숙련 기수","1칸 이동으로 카발리 차지",[["rein",1]]],
	"woods":["숲의 주민","수풀 감속 없음",[["wood",1]]],
	"mount":["산의 주민","고지 감속 없음",[["hill",1]]],
	"cave":["동굴의 주민","어둠 무시  ·  성벽 등반 행동점 3",[["dark",1],["climb",1]]],
	"swift":["민첩한 이동","모든 지형 감속 없음  ·  성벽 등반 행동점 3",[["wood",1],["hill",1],["climb",1]]],
	"ghost":["유령 걸음","모든 지형 감속 없음",[["wood",1],["hill",1],["climb",1]]],
	"stalk":["은신","수풀 · 엄폐물 옆  ·  3칸 밖 사격 불가",[["stalk",1]]],
	"wall":["방패벽","방패벽 아군 2명 인접 시 방어 +1",[["wall",1]]],
	"survival":["생존 본능","피해 시 용기 판정  ·  실패 시 도주",[["flee",1]]],
	"stance":["부동의 자세","밀림 · 넘어짐 4+ 무시",[["stand",4]]],
	"hunter":["적장 사냥꾼","적 영웅 처치 시 권능 +1",[["prize",1,"hero"]]],
	"evilwill":["악의 의지","교전 라운드마다 의지 -1  ·  0이면 소멸",[["fade",1]]],
	"stones":["바위 투척","정지 시 힘 8 사격 6칸",[["toss",8]]],
	"pebbles":["돌팔매","정지 시 힘 1 사격 4칸",[["toss",1]]],
	"rend":["괴력","상대 방어 -2로 부상 판정",[["rend",1,"","","m"]]],
	"pain":["고통 무시","피해 6+ 무시",[["save",6]]],
	"rush":["야만적 돌격","돌진 시 공격 +1",[["edge",1,"","charge","m"]]],
	"brawl":["난전의 달인","적 2명 이상 교전 시 공격 +1",[["edge",1,"","crowded","m"]]],
	"cleave":["가르는 일격","부상 6 피해 2",[["six",2,"","","m"]]],
	"mob":["떼몰이","포위된 적 결투 +1",[["fight",1,"","trapped","m"]]],
	"volley":["일제 사격","궁수 아군 3칸 내 사격 부상 1 재굴림",[["again",1,"","near:shoot","s"]]],
	"oath":["에오를의 맹세","로한 영웅 3칸 내 부상 1 재굴림",[["again",1,"","near:f=rohan&hero","m"]]],
	"levy":["조국을 위하여","곤도르 영웅 3칸 내 결투 +1",[["fight",1,"","near:f=gondor&hero","m"]]],
	"axes":["도끼 돌격","돌진 시 힘 +1",[["force",1,"","charge","m"]]],
	"stout":["드워프의 뚝심","밀림 · 넘어짐 5+ 무시",[["stand",5]]],
	"shadow":["어둠의 부름","주변 3칸 아군 부상 1 재굴림",[["again",1,"","","m",3]]],
	"lake":["호수의 궁수","괴수 상대 사격 부상 +1",[["wound",1,"monster","","s"]]],
	"horde":["떼거리","창 없이 창 지원",[["prop",1]]],
	"voice12":["우렁찬 목소리","통솔 범위 6칸",[["voice",6]]],
	"banner":["군기","주변 3칸 아군 결투 주사위 +1",[["die",1,"","","m",3]]],
	# ---- lent by gear and relics
	# soldiers who matter more than their numbers: strike them first, or last
	"powder":["화약통","전사 시 주변 1칸 힘 7 폭발",[["burst",7]]],
	"drumbeat":["전투 북","라운드마다 4칸 내 동료 이동 +1  ·  전사 시 동료 용기 판정",[["drum",4],["heart",4]]],
	"colours":["군기","전사 시 4칸 내 동료 용기 판정",[["heart",4]]],
	"witchblood":["피의 주술","라운드마다 4칸 내 동료 1명 상처 1 회복",[["salve",4]]],
	"martyr":["순교","전사 시 4칸 내 동료 결투 +1",[["martyr",4]]],
	# what an elite host brings with it, see hosts.gd
	"bloodoath":["피의 맹세","전사 시 인접 동료 다음 행동점 +2",[["vow",2]]],
	"rot":["썩은 피","전사 시 4+ 주변 1칸 힘 4 폭발",[["burst",4]]],
	"thirst":["피의 갈증","피해를 주면 상처 1 회복",[["drink",1]]],
	"gloom":["어둠의 장막","피사격 명중 -1",[["shade",1]]],
	"thorns":["가시 갑주","근접 피격 시 4+ 힘 3 반격",[["thorns",3]]],
	"skinchange":["변신","상처 절반 이하 시 곰으로 변신  ·  상처 1 회복",[["skin",1]]],
	"skitter":["벽 타는 무리","고지 · 성벽 감속 없음  ·  포위된 적 결투 +1",[["hill",1],["climb",1],["fight",1,"","trapped","m"]]],
	"goldwall":["황금 방진","동료 2명 인접 시 방어 +1 · 밀림 4+ 무시",[["armour",1,"","ranked"],["stand",4,"","ranked"]]],
	"pack":["외톨이 사냥","2칸 내 동료 없는 적 상대 결투 +1 · 부상 +1",[["fight",1,"alone","","m"],["wound",1,"alone","","m"]]],
	"lashed":["채찍 아래","주변 3칸 병사 용기 판정 자동 통과",[["calm",1,"","","",3,"troop"]]],
	"hounded":["사냥감 지목","사냥감 상대 부상 재굴림",[["again",2,"prey","","m"]]],
	"flame":["서쪽의 불꽃","영웅적 전투 무료  ·  부상 판정 최대 4+",[["combat",1],["cap",4,"","","m"]]],
	"foehammer":["적을 치는 망치","힘 +1  ·  오크에게 공포",[["force",1,"","","m"],["awe",1,"r=orc"]]],
	"goblincleaver":["고블린을 베는 칼","오크 상대 피해 1~3  ·  오크에게 공포",[["cleft",1,"r=orc","","m"],["awe",1,"r=orc"]]],
	"spiderbane":["거미의 가시","힘 +1  ·  거미 상대 부상 재굴림",[["force",1,"","","m"],["again",2,"id=shelob|id=mirkwood_spider|id=spider_queen|id=ungoliant","","m"]]],
	"friendwar":["싸움의 벗","부상 6마다 추가 부상 판정",[["chain6",1,"","","m"]]],
	"kingscry":["왕의 함성","주변 3칸 로한 부상 1 재굴림",[["again",1,"","","m",3,"f=rohan"]]],
	"westernesse":["서쪽나라의 칼","망령 상대 부상 재굴림  ·  망령 방어 -2",[["again",2,"wraith","","m"],["rend",1,"wraith","","m"]]],
	"ironwall":["철벽","밀림 · 넘어짐 2+ 무시  ·  찢기 면역",[["stand",2],["tight",1]]],
	"oathstone":["서약돌","정지 시 방어 +2  ·  밀림 · 넘어짐 3+ 무시",[["armour",2,"","still"],["stand",3]]],
	"brego":["브레고의 충정","치명상 전투당 1회 버팀",[["cling",1]]],
	"icestar":["얼음의 별","피해 준 적 행동점 -3  ·  영웅 부상 6 피해 2",[["slow",1,"","","m"],["six",2,"hero","","m"]]],
	"dragonhelm":["도르로민의 용투구","공포 유발  ·  사격 피해 5+ 무시",[["save",5,"","","s"]]],
	"ironrift":["무쇠 가르기","방어 -2로 부상 판정  ·  피해 준 적 방어 -1",[["rend",1,"","","m"],["notch",1,"","","m"]]],
	"westernstar":["서쪽의 별","영웅적 행동 4+ 권능 무료",[["whip",4]]],
	"warhorn":["전쟁 뿔피리","주변 6칸 아군 용기 +1",[["nerve",1,"","","",6]]],
	"ironfoot":["쇠장화","밀림 · 넘어짐 3+ 무시",[["stand",3]]],
	"woodcraft":["숲의 기술","수풀 감속 없음  ·  은신",[["wood",1],["stalk",1]]],
	"looter":["약탈","처치 시 금화 +4",[["loot",4]]],
	"wolfheart":["늑대의 심장","처치 시 다음 행동점 +2",[["zest",2]]],
	"errand":["급보","1라운드 행동점 +3",[["eager",3]]],
	"frenzy":["광기","부상 중 공격 +1",[["edge",1,"","bleeding","m"]]],
	"slowing":["거미독","피해 준 적 행동점 -3",[["slow",1]]],
	"shieldbash":["룬방패","방어 태세 승리 시 적 넘어짐",[["bash",1]]],
	"tusk":["상아창","돌진 시 힘 +1",[["force",1,"","charge","m"]]],
	"galvorn":["갈보른","사격 피해 4+ 무시",[["save",4,"","","s"]]],
	"charm":["곤돌린의 부적","치명상 전투당 1회 버팀",[["cling",1]]],
	"lastring":["바라히르의 맹세","영웅 치명상 전투당 1회 버팀",[["cling",2]]],
	"bearheart":["곰의 심장","처치 시 상처 1 회복",[["feast",1]]],
	"nauglamir":["나우글라미르","적 영웅 처치 시 상처 1 회복",[["feast",1,"hero"]]],
	"healer":["약초의","차례마다 인접 아군 상처 1 회복",[["mend",1]]],
	"shroud":["고분의 냉기","상대 결투 -1",[["daze",1,"","","m"]]],
	"silverplume":["은깃","주변 2칸 아군 결투 +1",[["fight",1,"","","m",2]]],
	"boarspear":["멧돼지창","기병 상대 부상 +1",[["wound",1,"mounted","","m"]]],
	"bodkin":["송곳 화살촉","사격 부상 1 재굴림",[["again",1,"","","s"]]],
	"firearrow":["불화살","사격 피해 시 대상 공포",[["scare",1,"","","s"]]],
	"watchhorn":["경계","주변 2칸 아군 용기 판정 통과",[["calm",1],["calm",1,"","","",2]]],
	"brownstaff":["덩굴","결투 승리 시 5+ 마비",[["snare",5,"","","m"]]],
	"blackcloak":["검은 숨결","주변 4칸 적 용기 -1",[["dread",4]]],
	"maglor":["마글로르의 노래","주변 3칸 아군 부상 1 재굴림",[["again",1],["again",1,"","","",3]]],
	"ironbane":["무쇠를 베는 칼","상대 방어 -2로 부상 판정",[["rend",1,"","","m"]]],
	"bullroar":["황소울음","돌진 승리 시 4+ 넘어짐",[["knock",4,"","charge","m"]]],
	"treebark":["나무껍질","수풀 안 방어 +1",[["armour",1,"","inwood"]]],
	"bigame":["큰 사냥","괴수 상대 부상 +1",[["wound",1,"monster"]]],
	"bridle":["메아라스의 고삐","처치 시 다음 행동점 +2",[["zest",2]]],
	"sceptre":["안누미나스의 홀","처치 시 권능 1 회복",[["prize",1]]],
	"dragonscale":["용비늘","사격 피해 5+ 무시",[["save",5,"","","s"]]],
	"kingsword":["아란루스","결투 승리 시 다른 인접 적 타격",[["sweep",1]]],
	"men":["인간의 시대는 끝났다","인간 상대 결투 +1",[["fight",1,"r=man","","m"]]],
	# ---- Free Peoples
	"barahir":["바라히르의 반지","마법 저항 주사위 +1",[["resist",1]]],
	"anduril":["안두릴","부상 판정 최대 4+",[["cap",4,"","","m"]]],
	"elessar":["엘렛사르 왕","주변 3칸 아군 결투 주사위 +1",[["die",1,"","","m",3]]],
	"horn_gondor":["곤도르의 뿔나팔","적 2명 이상 교전 시 결투 주사위 +2",[["die",2,"","crowded","m"]]],
	"little_ones":["호빗 수호","호빗 인접 시 용기 판정 자동 통과  ·  결투 +1",[["fight",1,"","near:f=shire","m"]]],
	"deadly_shot":["치명적 연사","사격 3회",[["shots",2]]],
	"pinpoint":["정밀 사격","교전 중 사격 부상 +1",[["wound",1,"engaged","","s"]]],
	"count42":["마흔둘","김리보다 처치 적을 때 사격 부상 +1",[["wound",1,"","behind:gimli","s"]]],
	"count43":["마흔셋","레골라스보다 처치 적을 때 부상 +1",[["wound",1,"","behind:legolas","m"]]],
	"two_axes":["드워프의 도끼","공격 +1",[["edge",1,"","","m"]]],
	"glamdring":["글람드링","힘 +1",[["force",1,"","","m"]]],
	"narya":["나랴","운명 재굴림",[["fate",1]]],
	"nenya":["네냐","운명 재굴림",[["fate",1]]],
	"vilya":["빌랴","운명 재굴림",[["fate",1]]],
	"lord_west":["서방의 군주","결투 주사위 +1  ·  부상 1 재굴림",[["die",1,"","","m"],["again",1,"","","m"]]],
	"hadhafang":["하드하팡","공포 유발 적 부상 +1",[["wound",1,"terror","","m"]]],
	"demonbane":["곤돌린의 갑주","괴수 상대 부상 +1  ·  찢기 면역",[["wound",1,"monster","","m"],["tight",1]]],
	"curunir":["쿠루니르의 목소리","통솔 범위 6칸",[["voice",6]]],
	"deceit":["기만","대상 저항 주사위 -1",[["guile",1]]],
	"birds":["새들의 주인","시야 무시",[["farsee",1]]],
	"mithril":["미스릴 갑옷","운명 재굴림",[["fate",1]]],
	"sting":["스팅","힘 +1",[["force",1,"","","m"]]],
	"longshanks":["프로도를 놓아줘","프로도 3칸 내 공격 +1",[["edge",1,"","near:id=frodo","m"]]],
	"friend":["뜻밖의 우정","피핀 3칸 내 부상 재굴림",[["again",2,"","near:id=pippin","m"]]],
	"bear":["짓누르기","부상 1회당 피해 2",[["blow",2,"","","m"]]],
	# ---- Gondor, Arnor, Numenor
	"narsil":["나르실","영웅적 전투 무료",[["combat",1]]],
	"shards":["나르실의 파편","엘렌딜 전사 후 부상 +1",[["wound",1,"","lost:elendil","m"]]],
	"swan":["돌 암로스의 긍지","임라힐 3칸 내 결투 +1",[["fight",1,"","near:id=imrahil","m"]]],
	"swan_banner":["백조의 군기","주변 3칸 곤도르 결투 주사위 +1",[["die",1,"","","m",3,"f=gondor|f=dol_amroth"]]],
	"captains":["대장에 대한 충성","파라미르 · 보로미르 3칸 내 부상 1 재굴림",[["again",1,"","near:id=faramir|id=boromir","m"]]],
	"citadel":["성채 근위대장","주변 3칸 곤도르 부상 +1",[["wound",1,"","","m",3,"f=gondor&troop"]]],
	"warden":["열쇠의 수호자","부상 1 재굴림",[["again",1,"","","m"]]],
	"bold":["두려움을 모르는 자","공포 유발 적 상대 결투 +1",[["fight",1,"terror","","m"]]],
	"resolute":["굳건한 병사","주변 3칸 곤도르 밀림 4+ 무시",[["stand",4,"","","",3,"f=gondor"]]],
	"lossarnach":["로사르나흐의 뿔나팔","주변 3칸 곤도르 부상 1 재굴림",[["again",1,"","","m",3,"f=gondor"]]],
	"birdcall":["새소리 신호","주변 3칸 궁수 은신",[["stalk",1,"","","",3,"shoot"]]],
	"eyes":["눈을 노려라","괴수 사격 부상 +1  ·  피해 2",[["wound",1,"monster","","s"],["blow",2,"monster","","s"]]],
	"lethal":["치명적 조준","사격 명중 +1",[["hit",1]]],
	"arwen_banner":["아르웬의 군기","주변 3칸 아군 결투 주사위 +1  ·  동요 면역",[["die",1,"","","m",3]]],
	"foresight":["예지","주변 3칸 아군 피해 6+ 무시",[["save",6,"","","",3]]],
	"duellist":["검의 대가","적 영웅 상대 결투 +2",[["fight",2,"hero","","m"]]],
	"drain":["영혼 흡수","막지 못한 피해  ·  즉사",[["slay",1,"","","m"]]],
	# ---- Rohan
	"herugrim":["헤루그림","동률 결투 승리",[["tie",1]]],
	"arise":["일어나라 로한이여","로한 영웅 6칸 내 돌진 시 결투 +1",[["fight",1,"","charge&far:f=rohan&hero","m"]]],
	"guthwine":["구스위네","부상 6 피해 2",[["six",2,"","","m"]]],
	"grief":["비탄","세오덴 · 에오윈 전사 후 부상 재굴림",[["again",2,"","lost:theoden|eowyn","m"]]],
	"kill_you":["내가 널 죽이리라","나즈굴 · 괴수 상대 부상 재굴림",[["again",2,"terror|monster","","m"]]],
	"standard":["로한의 왕기","주변 3칸 로한 결투 주사위 +1",[["die",1,"","","m",3,"f=rohan"]]],
	"hammerhand":["해머핸드","영웅적 전투 무료  ·  처치마다 결투 +1",[["combat",1],["fight",1,"","kills:1","m"]]],
	"horn_helm":["해머핸드의 뿔나팔","주변 5칸 적 용기 -1",[["dread",5]]],
	"reckless":["무모한 돌격","돌진 시 부상 재굴림",[["again",2,"","charge","m"]]],
	"bride":["전사의 신부","돌진 시 부상 재굴림",[["again",2,"","charge","m"]]],
	"legend":["전설의 기수","차례마다 무료 권능 1",[["mighty",1]]],
	"doorward":["메두셀드의 문지기","세오덴 3칸 내 방어 +1",[["armour",1,"","near:id=theoden"]]],
	# ---- Elves
	"aeglos":["아이글로스","부상 +1",[["wound",1,"","","m"]]],
	"bladelord":["검의 군주","적 2명 이상 교전 시 부상 재굴림",[["again",2,"","crowded","m"]]],
	"elvenking":["요정왕의 분노","영웅적 전투 무료",[["combat",1]]],
	"wisdom":["전투의 지혜","주변 3칸 로스로리엔 부상 +1",[["wound",1,"","","m",3,"f=lothlorien&troop"]]],
	"last_blow":["최후의 일격","전사 시 주변 1칸 적 힘 4 타격",[["last",4]]],
	"twin_sons":["쌍둥이의 유대","형제 3칸 내 부상 1 재굴림",[["again",1,"","near:id=elladan|id=elrohir","m"]]],
	"twin_blades":["쌍검","공격 +1",[["edge",1,"","","m"]]],
	"elbereth":["엘베레스의 노래","주변 3칸 아군 마법 저항 +1",[["resist",1,"","","",3]]],
	"daggers":["놀도르의 단검","부상 1 재굴림",[["again",1,"","","m"]]],
	"parry":["빠른 받아넘기기","상대 결투 주사위 -1",[["cramp",1]]],
	"whirl":["칼날의 소용돌이","적 2명 이상 교전 시 타격 2배",[["edge",2,"","crowded","m"]]],
	"glaive":["엘프 글레이브","단독 교전 시 공격 +1",[["edge",1,"","single","m"]]],
	"kings_guard":["왕의 근위대","스란두일 3칸 내 결투 +1",[["fight",1,"","near:id=thranduil","m"]]],
	"elder":["장로의 위엄","주변 3칸 아군 결투 주사위 +1",[["die",1,"","","m",3]]],
	"left_hand":["왼손의 검","결투 주사위 +1",[["die",1,"","","m"]]],
	"fire":["불의 영혼","실패한 부상 재굴림  ·  영웅적 전투 무료",[["again",2,"","","m"],["combat",1]]],
	"beast":["짐승 사냥꾼","괴수 상대 부상 +1",[["wound",1,"monster"]]],
	"wyrm":["용 사냥꾼","괴수 상대 부상 +1  ·  피해 2",[["wound",1,"monster","","m"],["blow",2,"monster","","m"]]],
	"morning":["다시 날은 밝으리","적 2명 이상 교전 시 공격 +1  ·  밀림 4+ 무시",[["edge",1,"","crowded","m"],["stand",4]]],
	"valour":["용맹","영웅 · 괴수 상대 결투 +1",[["fight",1,"hero|monster","","m"]]],
	# ---- Dwarves
	"oaken":["참나무 방패","방어 +1",[["armour",1]]],
	"company":["토린의 원정대","주변 3칸 드워프 부상 1 재굴림",[["again",1,"","","m",3,"r=dwarf"]]],
	"iron_lord":["철산의 군주","주변 6칸 드워프 용기 판정 자동 통과",[["calm",1,"","","",6,"r=dwarf"]]],
	"headbutt":["박치기","결투 승리 시 5+ 넘어짐",[["knock",5,"","","m"]]],
	"mattock":["매톡","결투 승리 시 4+ 넘어짐",[["knock",4,"","","m"]]],
	"keeper":["그래스퍼와 키퍼","공격 +1  ·  부상 6 피해 2",[["edge",1,"","","m"],["six",2,"","","m"]]],
	"longbeard":["긴수염","주도권 굴림 +1",[["lead",1]]],
	"herbs":["치유의 약초","차례마다 인접 아군 상처 +1",[["mend",1]]],
	"sort":["착한 드워프","오리 · 노리 3칸 내 공격 +1",[["edge",1,"","near:id=ori|id=nori","m"]]],
	"synergy":["형제의 합","필리 · 킬리 3칸 내 결투 주사위 +1",[["die",1,"","near:id=fili|id=kili","m"]]],
	"spirits":["사기 진작","주변 3칸 드워프 용기 판정 자동 통과",[["calm",1,"","","",3,"r=dwarf"]]],
	"durin_axe":["두린의 도끼","결투 주사위 +1",[["die",1,"","","m"]]],
	"crown":["두린의 왕관","피해 6+ 무시",[["save",6]]],
	"arken":["아르켄스톤","운명 재굴림  ·  통솔 범위 6칸",[["fate",1],["voice",6]]],
	"black_arrow":["검은 화살","괴수 사격 부상 +1  ·  피해 2",[["wound",1,"monster","","s"],["blow",2,"monster","","s"]]],
	# ---- Hobbits, Istari and others
	"tuck":["턱버러를 위하여","주변 3칸 샤이어 부상 +1",[["wound",1,"","","",3,"f=shire"]]],
	"mayor":["미셸 델빙의 시장","주변 3칸 샤이어 결투 +1",[["fight",1,"","","m",3,"f=shire"]]],
	"umbrella":["우산 휘두르기","결투 승리 시 4+ 넘어짐",[["knock",4,"","","m"]]],
	"old_master":["가장 오래된 자","피해 3+ 무시",[["save",3]]],
	"hope":["희망은 있다","아라곤 3칸 내 공격 +1",[["edge",1,"","near:id=aragorn","m"]]],
	"stalker":["숲의 추적자","오크 상대 부상 +1",[["wound",1,"r=orc"]]],
	# ---- Mordor, Angmar and the Nine
	"morgul":["모르굴 검","전투당 1회  ·  피해 +2",[["morgul",1,"","","m"]]],
	"morgul_crown":["모르굴의 왕관","주변 3칸 적 용기 판정 자동 통과 무효",[["cow",3]]],
	"one_ring":["절대반지","최후의 피해 2+ 무시  ·  1회",[["ring",2]]],
	"unstoppable":["막을 수 없는 자","결투 승리 시 교전 중인 모든 적 타격",[["sweep",1,"","","m"]]],
	"age_orc":["오크의 시대","주변 3칸 모르도르 인간 상대 부상 +1",[["wound",1,"r=man","","m",3,"f=mordor"]]],
	"doom":["임박한 파멸","주변 3칸 적 용기 -1",[["dread",3]]],
	"sap":["의지 고갈","주변 3칸 적 영웅적 행동 권능 +1",[["tax",3]]],
	"worm":["뱀혓바닥","주변 3칸 적 영웅적 행동 권능 +1",[["tax",3]]],
	"leech":["정수 흡수","처치 시 의지 +1",[["souls",1]]],
	"fear_rule":["공포 통치","주변 3칸 아군 결투 주사위 +1",[["die",1,"","","m",3]]],
	"pall":["어둠의 장막","주변 3칸 아군 피사격 명중 -2",[["shade",2,"","","",3]]],
	"poisons":["독의 대가","주변 3칸 아군 부상 1 재굴림",[["again",1,"","","",3]]],
	"miasma":["역병의 기운","주변 3칸 적 영웅적 행동 권능 +1",[["tax",3]]],
	"eternal":["영원한 의지","의지를 운명으로 사용",[["soulfate",1]]],
	"mimic":["전투 모방","상대보다 낮은 결투 수치 보정",[["match",1]]],
	"power_death":["죽음의 힘","처치 시 의지 +1",[["souls",1]]],
	"whip":["주인의 채찍","주변 3칸 영웅적 행동 4+ 권능 무료",[["whip",4,"","","",3]]],
	"torturer":["고문 기술자","처치 후 부상 재굴림",[["again",2,"","kills:1","m"]]],
	"paralyse":["얼어붙는 손길","피해 시 마비",[["numb",1,"","","m"]]],
	"brutish":["교활한 야수","보병 상대 결투 주사위 +1",[["die",1,"foot","","m"]]],
	"by_example":["솔선수범","처치 후 주변 3칸 아군 결투 주사위 +1",[["die",1,"","kills:1","m",3]]],
	"hunger":["불멸의 허기","처치 시 상처 +1",[["feast",1]]],
	"hungry":["달콤한 고기","인간 · 요정 · 드워프 상대 공격 +1",[["edge",1,"r=man|r=elf|r=dwarf|f=shire","","m"]]],
	"dark_guard":["암흑 군주를 위하여","나즈굴 생존 시 용기 판정 자동 통과",[["sworn",1,"id=nazgul|id=witchking|id=sauron"]]],
	"feral":["야수의 돌진","돌진 결투 승리 시 넘어짐",[["knock",2,"","charge","m"]]],
	# ---- Isengard, Moria, Gundabad
	"shield_throw":["방패 투척","돌진 결투 승리 시 넘어짐",[["knock",3,"","charge","m"]]],
	"feint":["교활한 반격","상대 결투 주사위 -1",[["cramp",1]]],
	"unhinged":["광기의 돌격","돌진 시 결투 -1  ·  부상 재굴림",[["fight",-1,"","charge","m"],["again",2,"","charge","m"]]],
	"by_force":["공포의 통솔","주변 3칸 우르크 용기 판정 자동 통과",[["calm",1,"","","",3,"f=isengard"]]],
	"whirlwind":["광전사의 회전","결투 승리 시 교전 중인 모든 적 타격",[["sweep",1,"","","m"]]],
	"blubber":["비계 덩어리","피해 4+ 무시",[["save",4]]],
	"lash":["불꽃 채찍","영웅적 전투 무료  ·  부상 6 피해 2",[["combat",1],["six",2,"","","m"]]],
	"goblin_master":["고블린의 공포","주변 6칸 모리아 용기 판정 자동 통과",[["calm",1,"","","",6,"f=moria"]]],
	"iron_fist":["철권","통솔 범위 6칸  ·  주변 3칸 모리아 부상 +1",[["voice",6],["wound",1,"","","m",3,"f=moria&troop"]]],
	"flail":["돌 철퇴","부상 1회당 피해 2  ·  넘어짐 3+",[["blow",2,"","","m"],["knock",3,"","","m"]]],
	"master_azog":["내가 주인이다","적 영웅 부상 판정 최대 3+",[["cap",3,"hero","","m"]]],
	"bringer":["죽음을 부르는 자","2명 처치 후 부상 재굴림  ·  결투 +1",[["again",2,"","kills:2","m"],["fight",1,"","kills:2","m"]]],
	"hunt":["사냥의 명수","돌진 시 결투 +1",[["fight",1,"","charge","m"]]],
	"price":["실패의 대가","아조그 3칸 내 결투 주사위 +1",[["die",1,"","near:id=azog","m"]]],
	"reckless_fight":["무모한 싸움꾼","힘 +1  ·  방어 -1",[["force",1,"","","m"],["armour",-1]]],
	"girth":["두꺼운 뱃살","피해 5+ 무시",[["save",5]]],
	"blind":["눈먼 무리","교전 중인 적 결투 -2",[["daze",2]]],
	"web":["거미줄","결투 승리 시 4+ 마비",[["snare",4,"","","m"]]],
	"trample":["짓밟기","돌진 시 타격 +3",[["swing",3,"","charge","m"]]],
	"breath":["화염 숨결","사격 피해 2",[["blow",2,"","","s"]]],
	"hide":["질긴 가죽","피해 6+ 무시",[["save",6]]],
	"tentacles":["수많은 촉수","결투 승리 시 4+ 마비",[["snare",4,"","","m"]]],
	# ---- the South and the East
	"serpent":["뱀의 군기","주변 3칸 하라드 결투 주사위 +1",[["die",1,"","","m",3,"f=harad"]]],
	"throne":["황금 옥좌","주변 3칸 아군 결투 주사위 +1",[["die",1,"","","m",3]]],
	"agility":["초인적 민첩","포위 면역",[["slip",1]]],
	"blades_lord":["검의 군주","적 영웅 상대 결투 +1  ·  부상 최대 5+",[["fight",1,"hero","","m"],["cap",5,"hero","","m"]]],
	"phalanx":["방진","방패 아군 2명 인접 시 방어 +1  ·  창 지원",[["wall",1],["prop",1]]],
	"ironskin":["강철 피부","적 영웅과 교전 시 피격 부상 6+",[["shell",1,"hero"]]]
}
# hero (by family) -> heroic actions | rules
const HEROES = {
	"aragorn":"RMASGDC|horse mighty resist barahir","aragorn_blackgate":"RMSGDC|horse mighty resist anduril elessar","boromir":"SMGD|horn_gondor little_ones","legolas":"AS|deadly_shot sharp woods pinpoint count42",
	"gimli":"GS|two_axes count43","gandalf":"RHSD|glamdring narya","gandalf_white":"HDRS|glamdring narya","frodo":"D|mithril sting resist pebbles","samwise":"SG|longshanks resist pebbles","merry":"SM|resist pebbles",
	"pippin":"AD|resist pebbles","pippin_citadel":"D|resist pebbles wall","bilbo":"SRD|sting resist pebbles","glorfindel":"RCGS|demonbane lord_west resist rider horse terror woods","elrond":"RHSD|lord_west vilya hadhafang rider terror woods",
	"arwen":"RHD|hadhafang rider woods","elladan":"GS|twin_blades twin_sons woods","elrohir":"DS|twin_blades twin_sons woods","lindir":"H|elbereth woods","erestor":"S|daggers terror woods","gildor":"HDMR|terror woods",
	"galadriel":"RHD|nenya wise terror woods","celeborn":"SHD|wisdom wise terror woods","haldir":"ASG|expert sharp last_blow woods","rumil":"D|parry woods","orophin":"G|whirl woods","gil_galad":"RGC|aeglos lord_west voice12 terror woods",
	"cirdan":"HR|wise resist terror woods","thranduil":"RSG|bladelord elvenking rider woods","tauriel":"AS|expert sharp brawl woods","mirkwood_captain":"M|glaive woods","radagast":"DH|birds mount stalk woods","saruman":"HD|curunir deceit",
	"pallando":"HD|wise resist","alatar":"HD|wise resist","tom_bombadil":"R|old_master fearless resist woods","goldberry":"RH|wise resist woods",
	"imrahil":"RSGD|swan_banner voice12","faramir":"RASD|sharp resist woods","mt_captain":"M|wall","beregond":"A|bodyguard friend","denethor":"D|captains","isildur":"SGC|shards resist","forlong":"G|lossarnach","damrod":"A|sharp woods",
	"mablung":"A|birdcall woods","duinhir":"AD|eyes sharp mount","anborn":"A|lethal sharp woods","hirluin":"S|resolute","madril":"MA|stalk woods","irolas":"D|citadel bodyguard","hurin":"RSG|warden fearless","cirion":"RS|bold woods",
	"numenorean_captain":"M|resist wall","angbor":"SM|fearless blow","dervorin":"D|wall","duilin":"A|eyes mount","derufin":"D|mount","hirgon":"M|rider","ingold":"SD|resolute wall","earnur":"RSC|duellist fearless",
	"elendil":"SGC|narsil voice12 resist","elendur":"S|resist fearless","anarion":"SDR|resist wall","arpharazon":"SRC|resist voice12","halbarad":"AS|arwen_banner woods","arvedui":"SGD|hate:angmar voice12","malbeth":"R|foresight","arathorn":"SA|hate:orc voice12 woods",
	"theoden":"MSC|herugrim voice12 rider horse","eomer":"GS|guthwine grief rider horse","eowyn":"RSD|kill_you rider horse","gamling":"MD|standard sworn:theoden rider horse","erkenbrand":"MG|horn_helm rider horse","elfhelm":"ADM|warden rider horse",
	"theodred":"SC|reckless rider horse","hama":"D|doorward sworn:theoden rider","deorwine":"MS|sworn:theoden rider horse","grimbold":"G|blow","harding":"A|lethal rider horse","dunhere":"MS|rider horse","haleth":"D|hope",
	"eorl_the_young":"DRGS|legend rider horse","helm_hammerhand":"SGC|hammerhand horn_helm burly","hera":"SDC|bride fearless stance rider","frealaf":"RD|master:4 rider horse","eomund":"SG|reckless rider horse","guthlaf":"M|standard rider horse",
	"thorin":"SGMD|oaken company","dain":"MSGC|iron_lord headbutt burly fearless","dain_boar":"MSGC|iron_lord headbutt rush burly fearless","fili":"SG|synergy sworn:thorin","kili":"SAC|synergy sworn:thorin","balin":"RD|longbeard","dwalin":"SG|keeper burly fearless",
	"gloin":"SG|brawl","oin":"D|herbs","nori":"S|warden","ori":"A|cleave","dori":"RG|sort","bifur":"G|headbutt","bofur":"R|mattock","bombur":"D|spirits dominant:2","durin_vi":"CSD|durin_axe crown fearless","iron_hills_captain":"M|master:5 mattock wall",
	"azaghal":"SGC|wyrm burly fearless","nain":"SG|hate:orc burly","mim":"D|backstab mount","thrain":"SD|hate:gundabad voice12","thror":"SC|arken ancient:orc","bard":"AS|black_arrow sharp",
	"beorn":"GSD|skinchange burly fearless resist woods","beorn_bear":"GSD|bear monstrous fearless resist terror woods dominant:5","beorning":"SG|burly fearless woods","grimbeorn":"GSD|skinchange burly fearless resist woods",
	"gwaihir":"GD|monstrous terror dominant:4 voice12","landroval":"G|monstrous terror dominant:4","meneldor":"G|monstrous terror dominant:4","thorondor":"GDC|bear monstrous terror dominant:5 fearless","king_of_the_dead":"MS|drain blades terror ghost",
	"paladin_took":"A|tuck resist pebbles","farmer_maggot":"|burly resist pebbles","fredegar":"|dominant:2 resist pebbles","bandobras":"SG|cleave resist pebbles","lobelia":"|umbrella resist","will_whitfoot":"R|mayor resist pebbles",
	"fingolfin":"SGCR|mighty lord_west terror resist woods","turgon":"RSD|lord_west voice12 resist woods","fingon":"SCM|valour resist rider woods","ecthelion":"SC|wyrm demonbane resist woods","maedhros":"SGC|left_hand fearless resist woods","finrod_felagund":"RHS|elbereth resist woods",
	"celegorm":"AM|beast sharp rider woods","tuor":"SGC|wyrm resist mount","hurin_thalion":"SGD|morning blow fearless","huor":"SD|morning fearless","thingol":"RSC|elder resist woods","feanor":"SGCM|fire mighty resist woods","luthien":"RH|wise resist woods",
	"beren":"SD|beast stalk woods","barahir":"SD|barahir stalk woods","turin":"SGC|wyrm brawl fearless","beleg":"AS|expert sharp lethal woods","huan":"SG|beast swift resist fearless","mablung_sindar":"SD|beast resist woods","melian":"RHD|wise resist terror woods",
	"maglor":"SR|elbereth resist woods","gwindor":"S|hate:orc woods","celebrimbor":"RH|resist woods","daeron":"H|elbereth woods","earendil":"SRC|wyrm resist woods","maeglin":"SD|kings stalk woods","eol":"S|kings resist woods","galdor":"S|resist woods",
	"witchking":"RHSGC|morgul morgul_crown harbinger evilwill terror","nazgul":"H|morgul harbinger evilwill terror","khamul":"CHS|leech morgul harbinger evilwill terror","dwimmerlaik":"H|sap harbinger evilwill terror","dark_marshal":"H|fear_rule harbinger evilwill terror",
	"shadow_lord":"H|pall harbinger evilwill terror","betrayer":"H|poisons kings harbinger evilwill terror","tainted":"H|miasma harbinger evilwill terror","undying":"H|eternal harbinger evilwill terror","knight_of_umbar":"H|mimic harbinger evilwill terror","forsaken":"HS|kings harbinger terror",
	"gothmog":"MD|age_orc master:2","orc_captain":"M|men","orc_taskmaster":"M|whip","mouth_of_sauron":"MH|doom terror","shagrat":"SGC|hunter cleave","gorbag":"SC|brawl","grishnakh":"S|backstab","guritz":"M|men","ufthak":"S|brawl","orc_sergeant":"M|men",
	"numenorean_marshal":"M|terror wall","kardush":"H|leech","sauron":"GHSC|unstoppable one_ring wise harbinger resist terror dominant:10","sauron_wolf":"GS|monstrous venom harbinger resist terror","annatar":"HS|deceit wise resist terror","necromancer":"HGC|drain eternal harbinger ghost terror dominant:5",
	"barrow_wight":"|paralyse blades ghost terror","muzgur":"HD|power_death","castellan":"|morgul eternal terror","dungeon_keeper":"GSC|torturer burly","morgoth":"GHSC|unstoppable wise harbinger resist terror dominant:10","melkor":"GHSC|unstoppable wise harbinger resist terror dominant:10",
	"carcharoth":"GS|venom monstrous fearless terror","boldog":"GSC|hate:elf burly terror","lurtz":"SMGC|shield_throw pain sharp","ugluk":"SMG|by_force cleave","mauhur":"GM|unhinged","vrasku":"AM|expert sharp","sharku":"MS|feint rider","grima":"|worm","uruk_captain":"M|wall",
	"warg_chieftain":"MG|rush terror","targsh":"MG|rush rider","snaga":"C|backstab","goblin_king":"GCS|blubber cave resist burly terror","durburz":"SRD|iron_fist cave","golfimbul":"CS|girth cave","zagdush":"SG|reckless_fight cave",
	"azog":"MSGC|flail master_azog burly voice12","azog_warg_rider":"MSGC|flail master_azog burly rider","bolg":"MSGC|bringer ancient:elf ancient:dwarf burly","yazneg":"S|price rider","fimbul":"G|hunt rider","narzug":"A|expert poison lethal",
	"harad_chieftain":"M|poison","suladan":"RMSC|serpent poison voice12","mahud_chieftain":"GM|poison rush","far_harad_chieftain":"GM|poison","mahud_beastmaster":"M|whip","hasharin":"SD|kings backstab stalk agility hunter","golden_king":"R|throne burly","dalamyr":"DS|kings backstab stalk agility",
	"sangarunya":"SC|brawl","corsair_captain":"M|backstab","easterling_warlord":"MS|phalanx","amdur":"SC|blades_lord hunter stance","khandish_chieftain":"MS|brawl burly","ashrak":"H|venom cave terror",
	"thrydan":"GS|blow voice12","gorulf":"GSD|ironskin","wulf":"SG|hate:rohan burly"
}
const TROOPS = {
	"gondor_archer":"volley",
	"warrior_minas_tirith":"wall","mt_":"wall","mt_fountain_guard":"bodyguard wall","citadel_guard":"bodyguard","ithilien_ranger":"woods","gondor_knight":"wall","dol_amroth":"swan","osgiliath":"captains hate:mordor","lossarnach_axeman":"axes","blackroot_archer":"mount","pelennor_militia":"levy",
	"numenorean_":"resist","dead_":"blades terror ghost","rohan_rider":"arise rider","sons_of_eorl":"arise rider","rohan_outrider":"arise rider","rohan_royal_guard":"arise bodyguard","rohan_redshield":"arise rider","rohan_banner":"banner","rohan_helmingas":"stance","rohan_yeoman":"oath","rohan_swordshield":"oath","rohan_spear":"oath","rohan_archer":"oath volley",
	"dwarf_":"stout mount","dwarf_guardian":"stout bodyguard","dwarf_axeshield":"stout wall","dwarf_2haxe":"stout burly","dwarf_ranger":"mount","khazad_guard":"bodyguard burly","iron_guard":"bodyguard mount","dwarf_banner":"banner","vault_warden":"wall","dwarf_shieldbearers":"wall bodyguard","goat_rider":"rush mount","ironhills_warrior":"mattock","ironhills_spearshield":"wall","ironhills_crossbow":"mount",
	"elf_":"woods","elf_glaive":"glaive woods","elf_knight":"rider woods","elven_lancer":"rider woods","elf_seer":"elbereth resist woods","mirkwood_sentinel":"elbereth woods","palace_guard":"kings_guard bodyguard woods","noldor_warrior":"resist woods","silvan_archer":"woods","galadhrim_":"woods","galadhrim_knight":"rider woods",
	"galadhrim_elite_bow":"sharp bodyguard woods","mirkwood_ranger":"sharp brawl woods","doriath_warrior":"stalk woods","falathrim_archer":"woods","nargothrond_ranger":"stalk woods","gondolin_guard":"wall woods","edain_warrior":"fearless",
	"ranger_north":"hate:angmar woods","arnor_":"hate:angmar","arnor_ranger":"hate:angmar woods","hobbit_":"resist pebbles","hobbit_bounder":"resist woods","esgaroth_archer":"lake volley","dale_":"wall","great_eagle":"monstrous terror dominant:3","ent":"stones rend fearless woods dominant:3","quickbeam":"stones rend fearless woods hate:orc dominant:3","leaflock":"stones rend fearless woods dominant:3",
	"beechbone":"stones rend fearless woods hate:orc dominant:3","huorn":"rend woods stalk","ghan_buri_ghan":"stalker poison stalk woods","butterbur":"herbs","war_hound":"rush","rhosgobel_rabbit":"rush woods",
	"orc_":"mob","orc_archer":"volley","orc_bow":"volley","orc_swordshield":"mob wall","orc_tracker":"stalk","orc_elite_tracker":"sharp stalk","orc_drummer":"banner drumbeat","orc_shaman":"shadow witchblood","morannon_":"men","warg_rider":"rider","morgul_knight":"terror dark_guard","black_numenorean":"terror","black_guard":"dark_guard","morgul_stalker":"stalk backstab","morgul_rat":"stalk backstab","morgul_orc":"dark_guard","morgul_duellist":"brawl dark_guard","mordor_uruk":"cleave",
	"cave_troll":"stones rend dominant:3 cave","mountain_troll":"stones rend dominant:3 mount","war_troll":"rend dominant:3","olog_hai":"rend cleave dominant:3","isengard_troll":"stones rend dominant:3","hill_troll":"brutish stones rend dominant:3","stone_troll":"brutish stones rend dominant:3","troll_shaman":"rend resist witchblood","buhrdur":"brutish by_example hunter stones rend dominant:4","half_troll":"rend dominant:2",
	"shelob":"venom hungry web survival swift monstrous dominant:4","mirkwood_spider":"poison web swift","spider_queen":"venom web swift monstrous dominant:3","ungoliant":"venom hungry web swift monstrous rend dominant:10","werewolf":"feral stalk","gulavhar":"hunger rend monstrous harbinger resist dominant:5",
	"balrog":"lash goblin_master rend harbinger fearless resist dominant:10","gothmog_balrog":"lash rend harbinger fearless resist dominant:10","smaug":"breath hide rend harbinger resist survival dominant:10","glaurung":"breath hide rend harbinger resist survival dominant:10","ancalagon":"breath hide rend harbinger resist dominant:10","scatha":"hide rend monstrous harbinger survival dominant:5",
	"cave_drake":"rend monstrous resist woods mount cave dominant:4","watcher_in_the_water":"tentacles rend harbinger resist dominant:6","draugluin":"feral rend monstrous","thuringwethil":"hunger stalk","nazgul_fellbeast":"rend monstrous harbinger","fellbeast":"rend monstrous","stone_giant":"stones rend blow dominant:5","great_beast_gorgoroth":"trample rend dominant:6","mumakil":"trample rend banner dominant:10",
	"moria_goblin":"cave","goblin_":"cave","goblin_prowler":"cave backstab stalk","goblin_mercenary":"cave horde","goblin_drummer":"cave banner drumbeat","goblin_shaman":"cave witchblood","goblin_scribe":"cave","gollum":"cave mount stalk","bat_swarm":"blind","crebain_swarm":"blind",
	"uruk_":"","uruk_swordshield":"wall","uruk_pike":"wall","uruk_crossbow":"wall","uruk_scout":"woods","uruk_berserker":"whirlwind pain","uruk_banner":"banner colours","uruk_sapper":"blow powder","wild_warg":"rush","warg":"rush","ruffian":"backstab","dunlending_":"hate:rohan","dunlending_shaman":"hate:rohan witchblood","dunlending_huscarl":"bodyguard hate:rohan","dunlending_berserker":"pain hate:rohan",
	"hunter_orc":"rush","gundabad_orc":"ancient:dwarf ancient:elf","gundabad_warg_rider":"rush rider ancient:dwarf","haradrim_":"poison","haradrim_priest":"poison martyr","serpent_guard":"poison bodyguard","mahud_":"poison","camel_rider":"trample","mahud_camel_raider":"poison rush","corsair_":"backstab","corsair_bosun":"banner colours","corsair_crossbowman":"wall","abrakhan_guard":"burly","watcher_karna":"pain stalk",
	"easterling_":"phalanx","easterling_kataphrakt":"phalanx rider","easterling_priest":"fearless martyr","easterling_archer":"volley","easterling_mounted_archer":"rider","dragon_knight":"hunter stance phalanx","variag_":"brawl","variag_horseman":"rush rider","khandish_warrior":"burly","khandish_horseman":"rider","khandish_chariot":"trample dominant:3","bill_ferny":"backstab"
}
const GEAR = {"shield":["방패","근접 피격 시 결투 주사위 2배  ·  반격 없음"],"spear":["창","아군 뒤에서 결투 지원"],"heavy":["양손 무기","결투 -1  ·  부상 +1"],"elven":["요정 무기","동률 결투 유리"],"lance":["랜스","돌진 부상 +1"],"bow":["활","사격 %d칸"]}
var g
var auras = [] # [bearer, hook] for everyone who shares a rule
var stale = true

func find(table,id):
	if table.has(id):
		return table[id]
	var best = ""
	for key in table:
		if id.begins_with(key) and key.length()>best.length():
			best = key
	return table[best] if best else ""

func family(u): return u.unique if u.unique else u.id

func names(u):
	var text = ""
	if u.hero:
		text = HEROES.get(u.id,"")
		if not text:
			text = find(HEROES,family(u))
		text = (text if text else "M|").split("|")[1]
		if "fellbeast" in u.id:
			text += " monstrous rend"
	else:
		text = find(TROOPS,u.id)
	return Array(text.split(" ",false))

func acts(u):
	var text = HEROES.get(u.id,"")
	if not text:
		text = find(HEROES,family(u))
	return Array((text if text else "M|").split("|")[0].split("")).filter(func(k):return k in ACTS).map(func(k):return ACTS[k])

# Rules with a parameter are written name:value.
func info(id):
	var bits = id.split(":")
	var x = bits[1] if bits.size()>1 else ""
	match bits[0]:
		"feud": return g.run.feuds.rule(x)
		"avenge": return ["복수","%s 상대 부상 1 재굴림"%g.companies.FACTIONS.get(x,x),[["again",1,"f="+x,"","m"]]]
		"hate": return ["증오","%s 상대 부상 +1"%FOES[x],[["wound",1,word(x),"","m"]]]
		"ancient": return ["숙적","%s 상대 부상 1 재굴림"%FOES[x],[["again",1,word(x),"","m"]]]
		"sworn": return ["수호 맹세","%s 생존 시 용기 판정 자동 통과"%g.roster.get(x,g.roster.get(x+"_foot",{name=x})).name.split("(")[0],[["sworn",1,"id="+x]]]
		"master": return ["전투의 대가","적 영웅적 행동에 %s+ 무료 대응"%x,[["master",int(x)]]]
		"dominant": return ["위압","거점 점거 %s명 취급"%x,[["mass",int(x)]]]
	return RULES[id]

func word(x): return "r="+x if x in ["orc","elf","dwarf","man"] else "f="+x

func race(u):
	if u.faction in ["elf","rivendell","lothlorien","mirkwood","doriath"]: return "elf"
	if u.faction in ["dwarf","iron_hills"]: return "dwarf"
	if u.mm>=50 and not "mounted" in u.traits or "terror" in u.traits and u.faction!="dead": return "other"
	if u.faction in ["moria","gundabad","isengard","mordor","angmar","dol_guldur"] and not "numenorean" in u.id and u.id not in ["saruman","grima","ruffian","mouth_of_sauron","annatar"]: return "orc"
	if u.faction in ["gondor","rohan","arnor","men","dale","numenor","harad","easterling","rhun","umbar","dunland","bree","dol_amroth"]: return "man"
	return "other"

func ready(u):
	u.traits = u.traits.duplicate()
	u.rules = names(u)
	u.kin = race(u)
	if "terror" in u.traits and "terror" not in u.rules:
		u.rules.append("terror")
	elif "terror" in u.rules and "terror" not in u.traits:
		u.traits.append("terror")
	u.hooks = {}
	for id in u.rules:
		hang(u,id)
	u.gift = 0 # free Might not yet spent
	u.boon = 0 # free Will
	u.rush = 0 # carried forward by a heroic charge
	u.focus = 0 # next spell cannot fail
	u.sure = 0
	u.volley = 0
	u.fought = false
	u.stabbed = false
	u.saved = false
	u.cowed = -1 # refused a challenge from this hero
	if u.id=="orc_captain" and u.m==0: # the old tables left him without a captain's points
		u.m = 2
		u.will = 1
		u.t = 1
	if u.hooks.has("toss") and not u.bow:
		u.bow = true
		u.toss = true
		u.pull = int(u.hooks.toss[0][1])
		u.shootValue = 5 if u.pull>1 else 3
		u.reach = 6 if u.pull>1 else 4
	else:
		u.toss = false
	stale = true

func hang(u,id):
	for h in info(id)[2]:
		var full = h+["","","",0,""].slice(h.size()-2)
		var key = "aura" if full[5] else h[0]
		if not u.hooks.has(key):
			u.hooks[key] = []
		u.hooks[key].append(full)

# A rule lent by what he carries.
func grant(u,id):
	for one in str(id).split(" "):
		if one not in u.rules:
			u.rules.append(one)
			hang(u,one)
			stale = true
			if one=="dragonhelm" and "terror" not in u.traits:
				u.traits = u.traits+["terror"]

# Struck to death he may yet hold on, once. Returns the damage that is left.
func cling(v,n):
	if v.has("floor"):
		n = clampi(n,0,maxi(0,v.hp-v.floor))
	var shield = g.run.fellows.ward(v) if n>=v.hp else null
	if shield:
		v.clung = true
		g.say(shield,"엄호",g.GOLD)
		return int(v.hp)-1
	if n<v.hp or not v.hooks.has("cling") or v.get("clung",false):
		return n
	v.clung = true
	if v.hooks.cling.all(func(h):return int(h[1])==2): # the ring keeps one of them only
		for u in g.units:
			if u.evil==v.evil and u.hooks.has("cling") and u.hooks.cling.all(func(h):return int(h[1])==2):
				u.clung = true
	return int(v.hp)-1

func refresh():
	stale = false
	auras = []
	for u in g.units:
		if u.hp>0:
			for h in u.hooks.get("aura",[]):
				auras.append([u,h])

# ---- the situation a rule asks for
func near(a,filter,far): return g.units.any(func(v):return v!=a and v.hp>0 and v.evil==a.evil and RULES_.distance(a.cell,v.cell)<=far and g.valor.matches(a,v,filter))
const RULES_ = preload("res://rules.gd")

func when(a,b,text):
	if not text:
		return true
	if text.contains("&far:"):
		var cut = text.split("&far:")
		return when(a,b,cut[0]) and near(a,cut[1],6)
	var bits = text.split(":")
	match bits[0]:
		"charge": return a.charge or a.rush>0
		"mounted": return "mounted" in a.traits
		"bleeding": return a.hp<a.w
		"still": return not a.moved
		"ranked": return g.units.filter(func(v):return v!=a and v.hp>0 and v.evil==a.evil and RULES_.distance(a.cell,v.cell)==1).size()>=2
		"inwood": return a.cell in g.land.woods
		"trapped": return b!=null and b.caught
		"crowded": return g.valor.foes(a,1).size()>1
		"single": return g.valor.foes(a,1).size()<2
		"near": return near(a,bits[1],3)
		"kills": return a.kills>=int(bits[1])
		"lost": return g.units.any(func(v):return v.evil==a.evil and v.hp<=0 and Array(bits[1].split("|")).any(func(id):return g.valor.kin(v,id)))
		"behind": return g.units.any(func(v):return v.evil==a.evil and v.hp>0 and g.valor.kin(v,bits[1]) and v.kills>a.kills)
	return true

func fits(h,a,b,shoot):
	return (h[4]=="" or h[4]==("s" if shoot else "m")) and (h[2]=="" or b!=null and g.valor.matches(a,b,h[2])) and when(a,b,h[3])

# Every hook of one kind that works for a against b, his own and those shared by companions.
func hooks(key,a,b=null,shoot=false):
	var out = []
	for h in a.hooks.get(key,[]):
		if fits(h,a,b,shoot):
			out.append(h)
	if stale:
		refresh()
	for e in auras:
		var u = e[0]
		var h = e[1]
		if h[0]==key and u.evil==a.evil and (u!=a or key in ["save","stalk"]) and u.hp>0 and RULES_.distance(u.cell,a.cell)<=h[5] and (h[6]=="" or g.valor.matches(u,a,h[6])) and (h[4]=="" or h[4]==("s" if shoot else "m")) and when(u,b,h[3]):
			out.append(h)
	return out

func sum(key,a,b=null,shoot=false):
	var n = 0
	for h in hooks(key,a,b,shoot):
		n += int(h[1])
	return n

func top(key,a,b=null,shoot=false):
	var n = 0
	for h in hooks(key,a,b,shoot):
		n = maxi(n,int(h[1]))
	return n

# Smallest target number, 0 when there is none.
func best(key,a,b=null,shoot=false):
	var n = 0
	for h in hooks(key,a,b,shoot):
		n = int(h[1]) if n==0 else mini(n,int(h[1]))
	return n

func has(u,key): return u.hooks.has(key)

# ---- courage
func nerve(u):
	var n = int(u.courage)+top("nerve",u)
	if not u.evil and u.get("muster",0)>0 and u.get("pals",[]).any(func(p):return p.size()>=3 and p[2]=="courage" and preload("res://bonds.gd").close(u,p)):
		n+=2
	for v in g.units:
		if v.hp>0 and v.evil!=u.evil and v.hooks.has("dread") and RULES_.distance(u.cell,v.cell)<=int(v.hooks.dread[0][1]):
			return n-1
	return n

func dauntless(u):
	if g.units.any(func(v):return v.hp>0 and v.evil!=u.evil and v.hooks.has("cow") and RULES_.distance(u.cell,v.cell)<=int(v.hooks.cow[0][1])):
		return false
	if hooks("calm",u):
		return true
	if u.hooks.has("guard") and g.legion.lead(u):
		return true
	for h in u.hooks.get("sworn",[]):
		if g.units.any(func(v):return v.hp>0 and v.evil==u.evil and g.valor.matches(u,v,h[2])):
			return true
	return false

# ---- Might and Will that come back every turn and are lost when unused
func wake(u):
	u.m -= u.gift
	u.will -= u.boon
	u.gift = top("mighty",u)
	u.boon = top("wise",u)
	u.m += u.gift
	u.will += u.boon
	u.volley = top("shots",u) if u.bow else 0
	if u.hooks.has("combat"):
		g.valor.lend(u,u,"chain",1)
	if u.hooks.has("mend"):
		for v in g.circle(u,1):
			if v.hp<v.w:
				v.hp += 1
				g.say(v,"+1",g.GREEN)
				g.glow.at_unit(g.glow.HEAL,v)
				break

func pay(u,n):
	u.m -= n
	u.gift = maxi(0,u.gift-n)

func pay_will(u,n):
	if g.run.plays.r and g.run.plays.free_spell(u):
		return
	u.will -= n
	u.boon = maxi(0,u.boon-n)

# What a heroic action costs here: whips make it free, leeches make it dearer.
func tax(u):
	return 1+int(g.units.any(func(v):return v.hp>0 and v.evil!=u.evil and v.hooks.has("tax") and RULES_.distance(u.cell,v.cell)<=int(v.hooks.tax[0][1])))

# ---- shields locked together
func armour(u):
	var n = sum("armour",u)
	if u.hooks.has("wall") and ("shield" in u.weapon or u.kin!="orc" or true):
		var mates = 0
		for v in g.units:
			if v!=u and v.hp>0 and v.evil==u.evil and v.hooks.has("wall") and RULES_.distance(u.cell,v.cell)==1:
				mates += 1
		n += int(mates>=2)
	return n

func veiled(b,from):
	if RULES_.distance(from,b.cell)<=3 or not hooks("stalk",b):
		return false
	return b.cell in g.land.woods or RULES_.neighbours(b.cell).any(func(c):return g.land.blocks.get(c,-1)>=0)

# ---- after a duel is won
func won(striker,victim,res):
	var shoot = res.ranged
	striker.fought = true
	victim.fought = victim.fought or not shoot
	if victim.hp>0 and not shoot:
		var knock = best("knock",striker,victim)
		if knock and victim.mm<60 and randi_range(1,6)>=knock and not stands(victim):
			g.topple(victim,true)
		var web = best("snare",striker,victim)
		if web and not victim.bound and randi_range(1,6)>=web or res.damage and hooks("numb",striker,victim) and not victim.bound:
			victim.bound = 1
			g.glow.at_unit(g.glow.SNARE,victim)
			g.say(victim,"마비",g.RED)
	if victim.hp>0 and res.damage and hooks("slow",striker,victim) and not victim.stun:
		victim.stun = true
		g.say(victim,"중독",g.GREEN)
	if res.damage and hooks("drink",striker,victim) and striker.hp>0 and striker.hp<striker.w:
		striker.hp += 1
		g.say(striker,"+1",g.RED if striker.evil else g.GREEN)
	if res.damage and not shoot and victim.hooks.has("thorns") and striker.hp>0 and randi_range(1,6)>=4:
		g.say(victim,"가시",g.RED)
		g.supplies.strike(striker,victim,int(victim.hooks.thorns[0][1]))
	if victim.hp>0 and res.damage and hooks("notch",striker,victim) and victim.d>2:
		victim.d -= 1
		g.say(victim,"방어 -1",g.RED)
	if victim.hp>0 and res.damage and hooks("scare",striker,victim,shoot) and victim.calm<=0 and not victim.shaken:
		victim.shaken = true
		g.say(victim,"공포",g.RED)
	if res.get("block",false) and hooks("bash",striker,victim):
		g.topple(victim,true)
	if not shoot and hooks("sweep",striker,victim):
		for v in g.valor.foes(striker,1):
			if v!=victim:
				g.supplies.strike(v,striker,int(striker.s))
	if victim.hp<=0:
		if hooks("zest",striker,victim):
			striker.rally += top("zest",striker,victim)
			g.say(striker,"다음 행동점 +%d"%top("zest",striker,victim),g.GREEN)
		if hooks("loot",striker,victim) and g.run.active and not striker.evil:
			g.run.state.gold += top("loot",striker,victim)
			g.say(striker,"금화 +%d"%top("loot",striker,victim),g.GOLD)
		if hooks("feast",striker,victim) and striker.hp<striker.w:
			striker.hp += 1
			g.say(striker,"+1",g.GREEN)
		if hooks("souls",striker,victim):
			striker.will += 1
			g.say(striker,"의지 +1",g.GREEN)
		if hooks("prize",striker,victim) and striker.m<striker.m0:
			striker.m += 1
			g.say(striker,"권능 +1",g.GOLD)

func stands(u):
	var n = best("stand",u)
	if n and randi_range(1,6)>=n:
		g.say(u,"부동",g.GREEN)
		return true
	return false

# Someone was hurt, by whatever means.
func hurt(u):
	if u.hp>0 and u.hooks.has("skin") and u.hp*2<=u.w:
		var was = {}
		for key in ["name","relics","rank","perks","captain","standard","fellow"]:
			if u.has(key):
				was[key] = u[key]
		g.run.lords.become(u,"beorn_bear")
		u.hp = mini(int(u.w),int(u.hp)+1)
		u.merge(was,true)
		g.glow.burn(u,1.6)
		g.foley.play("howl",-6)
		g.say(u,"곰으로 변신",g.GOLD)
		stale = true
	if u.hp>0 and u.hooks.has("flee") and not g.valor.steady(u):
		g.legion.flee(u)

func fell(u):
	stale = true
	if g.run.active and g.run.boss:
		g.run.lords.fell(u)
	if g.run.active:
		g.run.hosts.felled(u)
	parting(u)
	if u.hooks.has("last"):
		for v in g.valor.foes(u,1):
			g.supplies.strike(v,u,int(u.hooks.last[0][1]))

const NOTABLE = ["powder","drumbeat","colours","witchblood","martyr"]
func notable(u): return not u.hero and u.rules.any(func(id):return id in NOTABLE)

# What a man leaves behind him when he falls.
func parting(u):
	var mates = func(far):return g.units.filter(func(v):return v!=u and v.hp>0 and v.evil==u.evil and RULES_.distance(u.cell,v.cell)<=far)
	if u.hooks.has("burst") and not u.fled:
		var force = int(u.hooks.burst[0][1])
		if force>4 or randi_range(1,6)>=4:
			g.glow.at_cell(g.glow.BLAST if force>4 else g.glow.VENOM,u.cell,1.5 if force>4 else 1.0)
			if force>4:
				g.glow.scar(u.cell,"scorch")
				g.foley.play("rockfall",-5)
				g.omens.jolt(7.0)
			for v in g.units.duplicate():
				if v!=u and v.hp>0 and RULES_.distance(u.cell,v.cell)==1:
					g.supplies.strike(v,u,force)
	if u.hooks.has("heart"):
		for v in mates.call(int(u.hooks.heart[0][1])):
			if not v.hero and v.calm<=0 and not g.valor.steady(v):
				v.shaken = true
				g.say(v,"동요",g.GOLD if v.evil else g.RED)
	if u.hooks.has("martyr"):
		for v in mates.call(int(u.hooks.martyr[0][1])):
			if not v.hero:
				v.f += 1
				g.say(v,"결투 +1",g.RED if v.evil else g.GREEN)
	if u.hooks.has("vow"):
		for v in mates.call(1):
			v.rally += 2
			g.say(v,"피의 맹세",g.RED)

# Drums and blood-magic, once a round.
func beat():
	for u in g.units:
		if u.hp<=0:
			continue
		for key in ["drum","salve"]:
			if not u.hooks.has(key):
				continue
			var near_ = g.units.filter(func(v):return v!=u and v.hp>0 and v.evil==u.evil and RULES_.distance(u.cell,v.cell)<=int(u.hooks[key][0][1]))
			if key=="drum":
				for v in near_:
					v.rally += 1
			else:
				var hurt_ = near_.filter(func(v):return v.hp<v.w and not v.has("floor"))
				if hurt_:
					hurt_.sort_custom(func(a,b):return a.w-a.hp>b.w-b.hp)
					hurt_[0].hp += 1
					g.say(hurt_[0],"+1",g.GREEN)
					g.glow.at_unit(g.glow.HEAL,hurt_[0])

# Evil spirits burn their will to stay in the fight.
func round_end():
	beat()
	for u in g.units:
		if u.hp>0 and u.hooks.has("fade") and u.fought and not u.get("stout",0):
			u.will -= 1
			if u.will<=0:
				g.say(u,"소멸",g.PALE)
				u.hp = 0
				u.died = g.clock
				g.valor.undo(u)
				g.legion.fall(u)
		u.fought = false

# ---- words for the interface
func lines(u):
	var out = []
	for id in u.rules:
		var e = info(id)
		out.append([e[0],e[1]])
	for e in gear(u):
		out.append(e)
	return out

func gear(u):
	var out = []
	if RULES_.bears(u): out.append(GEAR.shield)
	if "spear" in u.traits or "pike" in u.traits or u.weapon in ["spear","pike","spear_shield"]: out.append(GEAR.spear)
	if RULES_.heavy(u): out.append(GEAR.heavy)
	if RULES_.elven(u): out.append(GEAR.elven)
	if u.weapon=="lance": out.append(GEAR.lance)
	if u.shootRange>0: out.append([GEAR.bow[0],GEAR.bow[1]%u.reach])
	return out

# Names of the rules that change this blow, for the forecast.
func at_work(a,b,shoot):
	var out = []
	for id in a.rules:
		for h in info(id)[2]:
			var full = h+["","","",0,""].slice(h.size()-2)
			if h[0] in ["wound","again","cap","six","blow","fight","edge","die","swing","spectral","rend","slay","knock","snare","sweep","force","hit","tie","match"] and not full[5] and fits(full,a,b,shoot):
				out.append(info(id)[0])
				break
	return out
