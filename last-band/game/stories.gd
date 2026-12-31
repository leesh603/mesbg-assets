extends RefCounted
# Tales in several parts that remember what was chosen, companions who know a third way, and riddles.
# An act is {a=name, c=gold, e=effects, p=chance, f=effects when it fails, n=who must be in the band, t=what came of it, x=when it failed}.
# A part may ask `when`: {flag: value} for acts that only open after an earlier choice.
var r
var s

const WHO = {"dwarf":"드워프","elf":"요정","shire":"호빗","rohan":"로한","gondor":"곤도르","ranger":"순찰자","wizard":"마법사","wild":"숲과 하늘의 벗"}

const LIST = {
	"smeagol":{name="진흙 위의 발자국",ages=[0],parts=[
		{text="밤마다 누군가 부대를 따라온다. 모닥불 너머에서 창백한 눈 한 쌍이 비쳤다가 사라진다.",acts=[
			{a="밧줄로 사로잡음",e=[["flag","smeagol","bound"],["next","good","budget",1]],t="매듭 아래에서 가는 숨소리가 샌다. 그는 길을 안다."},
			{a="먹을 것을 남김",c=10,e=[["flag","smeagol","fed"],["morale",1]],t="아침이 되자 생선 가시만 가지런히 남았다."},
			{a="옛 이름을 부름",n="shire",e=[["flag","smeagol","friend"],["stat","hero","t",1]],t="스메아골. 오랫동안 아무도 부르지 않은 이름이다."}]},
		{text="동굴 호수. 물 위의 작은 배에서 목소리가 건너온다. 답을 맞히면 길이 열리고, 틀리면 값을 치른다.",acts=[
			{a="수수께끼에 응함",e=[["riddle",2,[["relic"]],[["hurt",1],["gold",-15]]]],t="호수가 조용해졌다."},
			{a="횃불을 들고 지나감",e=[["xp",3]],t="물소리만 뒤따라왔다."}]},
		{text="두 갈래 길. 앞장선 그가 좁고 어두운 계단을 가리킨다.",acts=[
			{a="따라감",e=[["gold",60],["next","evil","budget",-1],["next","good","f",1]],p=.45,odds={"friend":1.0,"fed":.75,"bound":.3},f=[["foe","mirkwood_spider",3],["hurt",1]],t="계단 끝에서 적진의 등이 보였다.",x="끈적한 어둠 속에서 다리가 여덟 개인 것이 내려왔다."},
			{a="놓아줌",e=[["morale",1],["stat","hero","will",1]],t="그는 뒤돌아보지 않고 바위틈으로 사라졌다."}]}]},
	"moria":{name="발린의 원정대",ages=[0,1],parts=[
		{text="달빛을 받은 절벽에 은빛 문양이 떠오른다. 손잡이도 열쇠 구멍도 없는 문이 말을 기다린다.",acts=[
			{a="문의 글을 풀이함",e=[["riddle",1,[["flag","moria","open"],["supply",2]],[["gold",20]],"door"]],t="물결이 문턱을 핥는다."},
			{a="문양을 어루만짐",n="dwarf",e=[["flag","moria","open"],["stat","any","d",1]],t="선조의 망치 자국이 손끝에 닿자 돌이 스스로 물러났다."},
			{a="고개로 돌아감",e=[["hurt",1],["gold",30]],t="눈보라 속에서 버려진 짐마차를 찾았다."}]},
		{text="무너진 기록실. 마지막 장의 글씨가 갈수록 흐트러진다. 깊은 곳에서 북이 울린다.",acts=[
			{a="책을 거둠",e=[["treasure","mazarbul"],["foe","cave_troll",1]],t="책을 품에 넣는 순간 문밖의 발소리가 커졌다."},
			{a="물러남",e=[["gold",40],["next","good","budget",1]],t="북소리가 멀어질 때까지 아무도 말하지 않았다."},
			{a="이름을 돌에 새김",n="dwarf",e=[["stat","any","f",1],["morale",1],["xp",3]],t="발린의 이름 곁에 새 이름 하나가 더해졌다."}]},
		{text="좁은 돌다리 앞. 등 뒤의 전당이 붉게 달아오르고, 불길을 두른 그림자가 몸을 일으킨다.",acts=[
			{a="다리에 홀로 섬",n="id=gandalf",e=[["fall","gandalf","gandalf_white",3],["treasure","balrog_whip"]],t="다리가 무너졌다. 잿빛 옷자락이 불과 함께 어둠으로 떨어졌다."},
			{a="다리를 끊고 달림",e=[["treasure","durin_crown"]],p=.55,f=[["hurt",3]],t="무너지는 돌 너머로 채찍이 허공을 갈랐다.",x="화염의 채찍이 후미를 휩쓸었다."},
			{a="옆 갱도로 빠짐",e=[["gold",35],["morale",-1]],t="살아 나왔으나 누구도 자랑하지 않았다."}]}]},
	"dead":{name="맹세를 깬 자들",ages=[0],parts=[
		{text="검은 돌이 언덕에 반쯤 묻혀 있다. 이 돌 앞에서 맹세한 자들은 끝내 싸우러 오지 않았다.",acts=[
			{a="뿔을 붊",e=[["flag","dead","called"],["morale",-1],["next","good","courage",2]],t="바람이 멎었다. 어디선가 창끝 부딪는 소리가 났다."},
			{a="왕의 기를 세움",n="id=aragorn|isildur|elendil",e=[["flag","dead","king"],["stat","hero","courage",1]],t="검은 돌 아래에서 수천의 숨이 대답했다."},
			{a="꽃을 놓고 떠남",e=[["xp",3]],t="맹세는 아직 풀리지 않았다."}]},
		{text="산 밑의 문. 차가운 숨이 새어 나온다. 길은 막혔고, 막은 자들은 그림자가 없다.",acts=[
			{a="들어감",e=[["flag","dead","sworn"],["ally","dead_soldier",3]],p=.5,odds={"king":1.0,"called":.7},f=[["hurt",2]],t="녹슨 창들이 일제히 고개를 숙였다.",x="차가운 손이 어깨를 짚었다. 두 사람이 다시 일어나지 못했다."},
			{a="돌아섬",e=[["gold",25]],t="문은 닫히지 않은 채 남았다."}]},
		{text="강가에 검은 돛의 배들이 묶여 있다. 죽은 자들이 물 위에 서서 마지막 말을 기다린다.",acts=[
			{a="맹세를 풀어 줌",e=[["morale",2],["raise",1],["stat","hero","t",1]],t="긴 한숨이 강을 건넜다. 물 위에는 아무도 없었다."},
			{a="한 번 더 부림",e=[["ally","dead_soldier",4],["ally","dead_rider",1],["morale",-1]],t="그들은 말없이 따랐다. 산 자들도 말을 잃었다."},
			{a="왕관을 거둠",n="id=aragorn|isildur|elendil",e=[["treasure","dead_crown"]],t="망자의 왕이 스스로 관을 벗어 내밀었다."}]}]},
	"rohan":{name="황금궁의 병든 왕",ages=[0],parts=[
		{text="불탄 마을에서 온 피란민들. 왕은 궁에서 나오지 않고, 조언자의 목소리만 문밖으로 들린다.",acts=[
			{a="피란민을 호위",e=[["flag","rohan","shield"],["next","good","budget",-1],["morale",1]],t="아이 하나가 끝까지 깃대를 놓지 않았다."},
			{a="적의 뒤를 쫓음",e=[["xp",5],["gold",20]],p=.7,f=[["hurt",1]],t="강가에서 약탈자들을 따라잡았다.",x="불빛은 미끼였다."},
			{a="말을 내어 줌",n="rohan",e=[["flag","rohan","kin"],["troop",1]],t="늙은 기수가 안장을 어루만지더니 스스로 따라나섰다."}]},
		{text="연기 자욱한 황금궁. 왕의 귀에 창백한 입술이 붙어 있다. 문지기가 무기를 내려놓으라 한다.",acts=[
			{a="무기를 내려놓음",e=[["flag","rohan","guest"],["gold",40]],t="왕의 눈이 잠깐 깊은 물에서 떠올랐다가 가라앉았다."},
			{a="지팡이를 짚고 들어감",n="wizard",e=[["flag","rohan","healed"],["morale",2]],t="어둠이 걷히자 왕이 제 발로 계단을 내려왔다."},
			{a="조언자를 고발",e=[["flag","rohan","healed"]],p=.5,f=[["morale",-1],["gold",20]],t="창백한 자가 계단 아래로 굴렀다.",x="문은 등 뒤에서 닫혔다."}]},
		{text="언덕마다 뿔이 운다. 창끝이 새벽빛을 받아 길게 일렁인다.",acts=[
			{a="함께 달림",e=[["ally","rohan_rider",3],["next","good","courage",2]],odds={"healed":1.0},p=1,t="땅이 먼저 울렸고, 그다음에 함성이 왔다."},
			{a="기수 한 명을 청함",e=[["join","eomer_foot"]],p=.35,odds={"healed":.9,"kin":.6},f=[["troop",1]],t="에오메르가 투구를 쓰고 대열에 섰다.",x="왕의 조카 대신 젊은 창병이 왔다."},
			{a="술잔을 나눔",e=[["treasure","feast_cup"]],odds={"healed":1.0,"guest":.7},p=.4,f=[["cure",3]],t="왕이 제 잔을 건넸다.",x="잔은 비었으나 화로는 따뜻했다."}]}]},
	"ents":{name="나무들의 회의",ages=[0],parts=[
		{text="밑동만 남은 숲. 베인 나무들 사이에서 땅이 천천히 숨 쉰다.",acts=[
			{a="불씨를 끔",e=[["flag","ents","mercy"],["supply",1]],t="이끼 낀 눈 두 개가 열렸다."},
			{a="장작을 거둠",e=[["flag","ents","axe"],["gold",50]],t="밤새 숲이 삐걱거렸다."},
			{a="어린 나무를 심음",n="shire|elf",e=[["flag","ents","friend"],["stat","any","t",1]],t="흙을 다독이는 손을 누군가 높은 곳에서 내려다보았다."}]},
		{text="사흘째 이어지는 낮은 울림. 늙은 나무들은 인사말만 하루가 걸린다.",acts=[
			{a="기다림",e=[["cure",99],["flag","ents","patient"]],t="샘물에서 흙과 햇빛 맛이 났다."},
			{a="베인 숲을 보여 줌",e=[["flag","ents","roused"]],p=.5,odds={"mercy":.8,"friend":1.0,"axe":.15},f=[["gold",15]],t="회의가 멎었다. 그리고 땅이 흔들렸다.",x="늙은 나무는 고개를 젓고 다시 느리게 말했다."}]},
		{text="숲이 걷는다. 돌담과 쇠수레가 뿌리 아래에서 부서진다.",acts=[
			{a="함께 나아감",e=[["ally","ent",1]],p=.45,odds={"roused":1.0,"patient":.7},f=[["next","evil","f",-1]],t="나무목자 하나가 대열 곁에서 걸음을 맞췄다.",x="숲은 제 길로 갔다. 적은 그 길 위에 있었다."},
			{a="껍질 조각을 받음",e=[["treasure","ent_bark"]],t="손바닥만 한 껍질에 천 년의 나이테가 있었다."},
			{a="물길을 엶",n="wild|wizard",e=[["next","evil","budget",-1],["next","evil","d",-1],["gold",40]],t="둑이 터지고 적의 창고가 떠내려왔다."}]}]},
	"ithilien":{name="꿈속의 목소리",ages=[0],parts=[
		{text="두 병사가 같은 꿈을 꾸었다. 부러진 검을 찾으라는 목소리가 서쪽에서 들렸다.",acts=[
			{a="꿈을 기록",e=[["flag","ithilien","dream"],["stat","hero","will",1]],t="먹이 마르기 전에 세 번째 병사가 같은 말을 중얼거렸다."},
			{a="검의 조각을 꺼냄",n="id=aragorn|elendil|isildur",e=[["flag","ithilien","sword"],["treasure","narsil"]],t="달빛이 금 간 날을 따라 흘렀다."},
			{a="보초를 바꿈",e=[["xp",3]],t="새벽까지 아무도 꿈꾸지 않았다."}]},
		{text="폭포 뒤의 동굴. 초록 옷의 사내들이 활을 겨눈 채 눈가리개를 건넨다.",acts=[
			{a="눈을 가림",e=[["flag","ithilien","trust"],["next","good","budget",1]],t="물소리가 사방에서 울렸다. 손이 어깨를 이끌었다."},
			{a="같은 길의 신호를 보냄",n="ranger",e=[["flag","ithilien","trust"],["ally","ithilien_ranger",2]],t="활들이 내려갔다. 누군가 웃었다."},
			{a="다른 길을 찾음",e=[["gold",30]],t="바위 아래에 순찰자의 은닉처가 있었다."}]},
		{text="강 건너 도시가 불탄다. 섭정의 아들이 돌아올 수 없는 명을 받고 말에 오른다.",acts=[
			{a="곁에서 달림",e=[["join","faramir"]],p=.4,odds={"trust":.85},f=[["hurt",2],["xp",4]],t="그는 돌아왔다. 그리고 떠나지 않았다.",x="성문이 닫히기 전에 화살이 비처럼 내렸다."},
			{a="퇴로를 지킴",e=[["troop",2],["morale",1]],t="마지막 기수가 지나갈 때까지 방패는 내려가지 않았다."},
			{a="아버지를 설득",n="wizard",e=[["join","faramir"],["morale",-1]],t="늙은 섭정은 답하지 않았다. 아들은 그 침묵을 허락으로 들었다."}]}]},
	"mountain":{name="외로운 산의 열쇠",ages=[1],parts=[
		{text="낡은 양피지. 빈 여백이 초승달 아래에서만 글자를 드러낸다.",acts=[
			{a="달빛을 기다림",e=[["flag","mountain","moon"],["next","good","f",1]],t="가는 은빛 글씨가 문이 열릴 날을 말했다."},
			{a="룬을 읽음",n="dwarf|elf",e=[["flag","mountain","moon"],["treasure","thrain_key"]],t="지도의 접힌 귀퉁이에서 작은 열쇠가 떨어졌다."},
			{a="지도를 팖",e=[["gold",60]],t="상인은 값을 치르고 서둘러 떠났다."}]},
		{text="숲왕의 지하 창고. 빈 술통들이 수문 위에 줄지어 있다. 간수는 포도주에 취했다.",acts=[
			{a="통 속에 숨음",e=[["flag","mountain","barrel"],["treasure","esgaroth_barrel"]],p=.7,f=[["hurt",1],["gold",20]],t="물살이 거칠었다. 호수에 닿을 때까지 아무도 숨을 크게 쉬지 않았다.",x="통 하나가 바위에 부딪혀 깨졌다."},
			{a="왕에게 술을 청함",n="elf",e=[["cure",99],["supply",2]],t="왕은 웃지 않았으나 문을 열어 주었다."},
			{a="간수의 열쇠를 훔침",n="shire",e=[["flag","mountain","barrel"],["gold",45]],t="열쇠 꾸러미가 작은 주머니 속으로 사라졌다."}]},
		{text="회색 바위 앞. 늙은 지빠귀가 달팽이를 두드린다. 해의 마지막 빛이 벽을 비춘다.",acts=[
			{a="열쇠를 돌림",e=[["treasure","thrush"],["next","evil","d",-1]],p=.5,odds={"moon":1.0},f=[["gold",30]],t="새가 산을 넘어 날아갔다. 용의 왼쪽 가슴 이야기를 물고.",x="빛이 먼저 스러졌다."},
			{a="황금 잔을 훔침",e=[["treasure","dragon_gold"],["foe","cave_drake",1]],t="산이 깨어났다."},
			{a="문을 닫고 기다림",e=[["xp",5],["morale",1]],t="밤새 산 밑에서 숨 쉬는 소리가 났다."}]}]},
	"trolls":{name="돌이 된 셋",ages=[1],parts=[
		{text="숲속의 큰 모닥불. 트롤 셋이 고기 굽는 법을 두고 다툰다. 동이 트기까지는 한참 남았다.",acts=[
			{a="말씨름을 붙임",e=[["riddle",2,[["flag","trolls","stone"],["gold",45]],[["hurt",2]],"troll"]],t="불똥이 튀었다."},
			{a="목소리를 흉내 냄",n="wizard",e=[["flag","trolls","stone"],["xp",5]],t="첫 햇살이 셋의 등을 비췄다. 새들이 돌 위에 앉았다."},
			{a="지갑을 노림",n="shire",e=[["treasure","troll_purse"],["flag","trolls","stone"]],p=.65,f=[["hurt",1]],t="지갑이 소리치기 전에 손이 빠져나왔다.",x="지갑이 비명을 질렀다."}]},
		{text="썩은 내 나는 동굴. 거미줄 아래에 이 시대 것이 아닌 강철이 빛난다.",acts=[
			{a="긴 검을 집음",e=[["arms","glamdring"]],t="날에 옛 도시의 문장이 새겨져 있었다."},
			{a="휜 검을 집음",e=[["arms","orcrist"]],t="칼집에서 바람 가르는 소리가 났다."},
			{a="작은 칼을 집음",e=[["arms","sting"]],t="호빗의 손에 꼭 맞는 크기였다."}]},
		{text="숨은 골짜기의 저녁. 주인이 칼날을 등불에 비추어 보며 오래 침묵한다.",acts=[
			{a="검의 내력을 들음",e=[["stat","hero","f",1],["stat","hero","courage",1]],t="잃어버린 도시의 이름을 아는 이가 아직 있었다."},
			{a="쉼을 청함",e=[["cure",99],["morale",1]],t="강물 소리에 섞인 노래가 밤새 그치지 않았다."},
			{a="길을 물음",e=[["next","good","budget",1],["next","evil","courage",-2]],t="지도 위의 손가락이 산맥의 틈을 짚었다."}]}]},
	"necromancer":{name="숲속의 그림자",ages=[1],parts=[
		{text="나무마다 거미줄. 고치 하나가 아직 꿈틀거린다.",acts=[
			{a="고치를 가름",e=[["troop",1],["flag","necromancer","web"]],p=.75,f=[["hurt",1]],t="숨이 붙어 있었다. 그는 검은 언덕의 탑을 보았다고 했다.",x="고치 안에는 아무도 없었다. 거미가 기다리고 있었다."},
			{a="불을 놓음",e=[["xp",4],["gold",15]],t="불길 속에서 수백 개의 다리가 오그라들었다."},
			{a="나비를 부름",n="wild|wizard",e=[["flag","necromancer","moth"],["ally","great_eagle",1]],t="갈색 날개가 바람을 타고 높이 올라갔다."}]},
		{text="무너진 요새. 열쇠 구멍마다 다른 비명이 샌다. 가장 깊은 방에 늙은 드워프가 갇혀 있다.",acts=[
			{a="문을 부숨",e=[["flag","necromancer","freed"],["treasure","thror_ring"]],p=.5,odds={"web":.8},f=[["foe","warg_rider",2]],t="떨리는 손이 반지와 지도를 건넸다.",x="쇠문 소리에 요새가 깨어났다."},
			{a="기억에 새기고 물러남",e=[["next","evil","f",-1],["xp",3]],t="탑의 주인은 이름을 바꾸었을 뿐이었다."}]},
		{text="백색 회의가 모였다. 검은 탑 위로 구름이 소용돌이친다.",acts=[
			{a="앞장섬",e=[["treasure","mirror"],["hurt",1]],p=.7,odds={"freed":1.0},f=[["hurt",3]],t="그림자가 동쪽으로 달아났다. 이긴 것인지는 아무도 몰랐다.",x="그림자가 이름을 하나씩 불렀다."},
			{a="둘레를 지킴",e=[["gold",55],["next","good","d",1]],t="달아나는 오크들의 짐이 길에 널렸다."}]}]},
	"luthien":{name="실마릴의 서약",ages=[2],parts=[
		{text="달빛 아래 헴록 사이에서 누군가 춤춘다. 겨울이 그 발밑에서 끝난다.",acts=[
			{a="이름을 부름",e=[["flag","luthien","love"],["stat","hero","t",1]],t="티누비엘. 나이팅게일이 대답했다."},
			{a="말없이 바라봄",e=[["cure",99]],t="꽃이 피었고, 상처가 아물었다."},
			{a="피리로 화답",n="elf",e=[["flag","luthien","love"],["treasure","elven_feather"]],t="노래가 끝났을 때 별이 자리를 옮겨 있었다."}]},
		{text="강철 지옥의 문. 붉은 눈의 늑대가 문턱에 엎드려 있다.",acts=[
			{a="잠의 노래",n="id=luthien|melian|daeron|finrod_felagund|maglor",e=[["flag","luthien","inside"],["treasure","luthien_cloak"]],t="붉은 눈이 감겼다. 어둠이 코를 골았다."},
			{a="박쥐 가죽을 두름",e=[["flag","luthien","inside"]],p=.5,odds={"love":.75},f=[["hurt",2]],t="문지기가 냄새를 맡더니 고개를 돌렸다.",x="문지기의 이빨은 가죽을 알아보았다."},
			{a="물러남",e=[["next","good","courage",2]],t="그날 본 것을 누구도 다시 말하지 않았다."}]},
		{text="강철 왕관이 바닥에 구른다. 세 보석 중 하나가 칼끝에서 흔들린다.",acts=[
			{a="하나만 떼어 냄",e=[["treasure","silmaril"]],p=.35,odds={"inside":.9},f=[["treasure","morgul_shard"],["hurt",1]],t="손바닥이 타지 않았다. 빛이 손뼈를 비췄다.",x="칼이 부러졌다. 조각이 잠든 자의 뺨을 그었다."},
			{a="셋 다 탐냄",e=[["treasure","silmaril"],["treasure","iron_crown"]],p=.2,odds={"inside":.35},f=[["hurt",4],["morale",-1]],t="지옥이 깨어나기 전에 문을 지났다.",x="욕심이 칼보다 먼저 부러졌다."},
			{a="그대로 둠",e=[["morale",2],["xp",6]],t="맹세하지 않은 자들은 자유로웠다."}]}]},
	"gondolin":{name="숨은 도시",ages=[2],parts=[
		{text="폭풍의 해안. 물이 사람의 형상으로 일어서 낡은 갑옷을 가리킨다.",acts=[
			{a="갑옷을 입음",e=[["flag","gondolin","herald"],["stat","hero","d",1]],t="오래전에 맞춰 둔 것처럼 꼭 맞았다."},
			{a="파도에 절함",e=[["raise",1],["morale",1]],t="물러가는 파도가 한 사람을 모래 위에 내려놓았다."}]},
		{text="산속의 일곱 문. 나무, 돌, 청동, 쇠, 은, 금, 강철. 문마다 창이 기다린다.",acts=[
			{a="전갈을 외침",e=[["flag","gondolin","inside"],["ally","gondolin_guard",3]],p=.5,odds={"herald":1.0},f=[["gold",20]],t="일곱 번째 문이 열리자 하얀 탑이 눈에 들어왔다.",x="첫 문에서 돌려보내졌다. 눈은 가려진 채였다."},
			{a="독수리를 뒤쫓음",n="wild",e=[["flag","gondolin","inside"],["arms","gondolin_charm"]],t="날개 그림자가 샛길을 그렸다."},
			{a="표식을 지움",e=[["xp",5]],t="숨은 것은 숨은 채로 남았다."}]},
		{text="한여름 새벽의 축제. 북쪽 하늘이 붉다. 왕의 조카가 왕의 눈을 피한다.",acts=[
			{a="배신자를 막음",e=[["morale",2],["treasure","mithril"]],p=.5,odds={"inside":.8},f=[["hurt",3]],t="성벽 위의 몸싸움이 새벽보다 먼저 끝났다.",x="문은 안에서 열렸다."},
			{a="샛길로 백성을 이끎",e=[["troop",3],["gold",-20]],t="아이들이 먼저, 창이 나중에 산을 넘었다."},
			{a="왕의 탑을 지킴",e=[["join","ecthelion"]],p=.3,odds={"inside":.55},f=[["hurt",2],["xp",6]],t="샘의 영주가 은빛 투구를 고쳐 썼다.",x="탑이 무너질 때 종이 울렸다."}]}]},
	"turin":{name="검은 검의 운명",ages=[2],parts=[
		{text="비 내리는 무덤가. 이름을 여러 번 바꾼 사내가 울지 않고 앉아 있다.",acts=[
			{a="곁에 앉음",e=[["flag","turin","friend"],["morale",1]],t="동이 틀 때 그가 처음 입을 열었다."},
			{a="검을 권함",e=[["flag","turin","blade"],["arms","gurthang"],["morale",-1]],t="검이 먼저 그를 알아보았다."},
			{a="활을 돌려줌",n="id=beleg|elf",e=[["flag","turin","friend"],["stat","any","f",1]],t="그는 벗의 활을 받아 오래 안고 있었다."}]},
		{text="강 위의 새 다리. 군대를 부르기 좋고, 적도 건너기 좋다.",acts=[
			{a="다리를 무너뜨림",e=[["flag","turin","broken"],["next","evil","budget",-1]],t="돌이 물살에 가라앉았다. 누군가 원망했다."},
			{a="다리에서 맞섬",e=[["xp",8],["gold",30]],p=.55,odds={"friend":.75},f=[["hurt",2]],t="좁은 돌 위에서 수가 뜻을 잃었다.",x="용이 먼저 건너왔다."}]},
		{text="골짜기에 엎드린 용. 눈꺼풀 없는 눈이 이름을 부른다.",acts=[
			{a="눈을 피하고 찌름",e=[["treasure","smaug_scale"]],p=.4,odds={"friend":.7,"broken":.6},f=[["hurt",3]],t="검은 피가 돌을 녹였다. 그는 살아서 골짜기를 나왔다.",x="거짓이 칼보다 깊이 들어왔다."},
			{a="귀를 막고 물러남",e=[["cure",3],["stat","hero","will",1]],t="들리지 않는 말은 힘이 없었다."}]}]}
}

# Third ways for the single events of tales.gd, by title. {n, a, e, t}
const THIRD = {
	"버려진 수레":{n="shire",a="짐칸 밑을 더듬음",e=[["supply",2]],t="감춘 음식을 찾는 일에는 따를 이가 없다."},
	"옛 무덤":{n="dwarf",a="룬을 해독",e=[["relic"]],p=.8,f=[["gold",20]],t="돌이 옳은 말을 듣고 비켜섰다.",x="글자가 닳아 있었다."},
	"패잔병":{n="gondor",a="깃발을 다시 세움",e=[["troop",2]],t="하얀 나무를 보자 둘이 일어섰다."},
	"험한 지름길":{n="ranger",a="숨은 길을 찾음",e=[["gold",50],["next","good","budget",1]],t="이끼가 덜 밟힌 쪽이었다."},
	"떠돌이 엘프 치유사":{n="elf",a="옛말로 인사",e=[["cure",99],["stat","hero","t",1]],t="같은 별을 부르는 말이 달랐다."},
	"병사들의 노름판":{n="shire",a="판을 이어받음",e=[["gold",35]],t="주머니가 가장 깊은 이는 가장 작은 이였다."},
	"꺼진 봉화대":{n="gondor",a="다음 봉우리까지 신호",e=[["troop",1],["morale",1]],t="세 번째 불빛에서 답이 왔다."},
	"드워프 대장장이":{n="dwarf",a="함께 망치를 듦",e=[["stat","any","d",1],["stat","any","f",1]],t="박자가 맞자 쇠가 노래했다."},
	"오크 정찰대":{n="elf",a="나무 위에서 쏨",e=[["xp",6]],t="세 발이면 충분했다."},
	"나무들의 속삭임":{n="wild",a="느리게 대답",e=[["ally","huorn",1]],t="그림자 하나가 뿌리를 뽑고 일어섰다."},
	"헬름 협곡의 메아리":{n="rohan",a="기수를 풀어놓음",e=[["gold",45],["next","evil","budget",-1]],t="마차는 굴러왔고 마부는 달아났다."},
	"톰 봄바딜의 오두막":{n="shire",a="반지를 보여 줌",e=[["treasure","riddle_box"]],t="그는 웃으며 반지 너머로 눈을 찡긋했다."},
	"발린의 무덤":{n="dwarf",a="장송가를 부름",e=[["morale",1],["stat","any","f",1]],t="돌이 노래를 기억했다."},
	"갈라드리엘의 거울":{n="shire",a="반지를 내밂",e=[["stat","hero","will",1],["treasure","phial"]],t="그녀는 시험을 지났고, 별빛을 건넸다."},
	"저녁별의 부적":{n="elf",a="주인에게 보냄",e=[["stat","hero","t",1],["morale",1]],t="서쪽에서 흰 새가 답을 물고 왔다."},
	"누메노르의 유물":{n="gondor",a="왕가의 문양을 읽음",e=[["gear",1]],t="사슬이 끊기기 전의 강철이었다."},
	"스메아골의 발자국":{n="ranger",a="바람을 등지고 쫓음",e=[["next","evil","f",-1],["gold",25]],t="늪의 샛길 하나를 더 알게 되었다."},
	"방랑 음유시인":{n="wizard",a="잊힌 구절을 채움",e=[["xp",5],["morale",1]],t="노래가 끝까지 불린 것은 백 년 만이었다."},
	"회색 속삭임":{n="wizard",a="지팡이로 땅을 침",e=[["morale",1]],t="속삭임이 풀벌레 소리로 돌아갔다."},
	"우루크 포로":{n="rohan",a="말발굽 소리를 들려줌",e=[["next","evil","courage",-2]],t="그는 묻지 않은 것까지 말했다."},
	"쉘롭의 동굴":{n="shire",a="유리병을 높이 듦",e=[["gear",0],["xp",3]],t="수많은 눈이 빛 앞에서 뒷걸음쳤다."},
	"하라드림 첩자":{n="ranger",a="남쪽 말로 대화",e=[["next","evil","budget",-1],["gold",15]],t="그도 고향의 우물 이야기를 했다."},
	"베오른의 식탁":{n="wild",a="곰의 말로 인사",e=[["ally","beorn_bear",1]],t="밤새 바깥에서 무거운 발소리가 돌았다."},
	"밤의 엘프 하프":{n="elf",a="함께 연주",e=[["stat","hero","m",1]],t="사라진 시대가 한 곡만큼 돌아왔다."},
	"로한 기사의 맹세":{n="rohan",a="앞에서 맹세를 이끎",e=[["next","good","f",1],["ally","rohan_rider",1]],t="칼 위에 손 하나가 더 얹혔다."},
	"모르굴 안개":{n="wizard",a="흰빛을 밝힘",e=[["next","evil","courage",-2]],t="안개가 갈라졌다."},
	"곤도르의 신호":{n="rohan",a="화답의 뿔",e=[["ally","rohan_rider",2]],t="평원 끝에서 먼지가 일었다."},
	"무덤의 칼":{n="shire",a="작은 손으로 뽑음",e=[["arms","barrow_blade"]],t="그 칼은 마술사왕을 미워하던 이들이 벼렸다."},
	"독수리의 둥지":{n="wizard",a="옛 은혜를 말함",e=[["ally","great_eagle",1]],t="바람의 왕족이 날개를 폈다."},
	"드워프 금고":{n="dwarf",a="문의 이름을 댐",e=[["gold",70]],t="주인의 후손에게 문은 묻지 않는다."},
	"로한의 전쟁 뿔":{n="rohan",a="고향의 곡조로 답함",e=[["next","good","s",1],["troop",1]],t="젊은 기수 하나가 언덕을 내려왔다."},
	"잊힌 제단":{n="elf",a="별의 이름을 부름",e=[["stat","hero","will",1],["cure",3]],t="물 위에 별이 먼저 떴다."},
	"와르그의 사냥":{n="ranger",a="불의 고리를 침",e=[["xp",5],["gold",20]],t="노란 눈이 하나씩 꺼졌다."},
	"산꼭대기의 응답":{n="wild",a="바람에게 물음",e=[["next","evil","budget",-1],["cure",3]],t="산 너머의 창 숫자가 돌아왔다."},
	"레인저의 옛길":{n="ranger",a="순찰자의 표식을 이음",e=[["ally","ranger_north",2]],t="돌 셋을 쌓자 돌 넷이 되어 있었다."},
	"드워프 양조가":{n="dwarf",a="술 내기",e=[["next","good","courage",2],["supply",2]],t="먼저 쓰러진 쪽이 통을 두고 갔다."},
	"미스릴 광맥":{n="dwarf",a="결을 따라 팜",e=[["gold",80]],t="돌은 때릴 곳을 아는 이에게 순하다."},
	"폭풍 전야":{n="wizard",a="구름을 붙잡음",e=[["next","good","f",1]],t="번개는 다른 언덕을 골랐다."},
	"누메노르의 석판":{n="gondor",a="왕들의 말로 낭독",e=[["stat","hero","will",1],["stat","hero","courage",1]],t="가라앉은 땅의 발음이 아직 남아 있었다."},
	"고블린 정찰병":{n="dwarf",a="모리아의 길을 물음",e=[["gold",35],["next","evil","courage",-1]],t="갱도의 이름을 대자 그가 떨었다."},
	"로한 상인 행렬":{n="rohan",a="고향 소식을 나눔",e=[["supply",2],["next","good","budget",1]],t="편지 한 장과 마른 고기가 건너왔다."},
	"철언덕 용병단":{n="dwarf",a="친족의 이름을 댐",e=[["ally","ironhills_warrior",2]],t="계약서는 다시 말렸다. 값은 술 한 잔이었다."},
	"팔란티르의 꿈":{n="wizard",a="꿈을 거꾸로 따라감",e=[["next","evil","d",-1]],t="보는 자가 보였다."},
	"난쟁이 상회":{n="dwarf",a="에레보르의 값으로",c=45,e=[["gear",1]],t="깎는 데 한나절, 웃는 데 잠깐이 걸렸다."},
	"폐허의 보초탑":{n="gondor",a="벽 속의 함을 찾음",e=[["relic"]],p=.7,f=[["gold",25]],t="보초들은 늘 같은 곳에 숨겼다.",x="함은 비어 있었다."},
	"야간 행군":{n="elf",a="별을 따라 앞장섬",e=[["next","good","f",1],["next","good","budget",1]],t="발소리가 풀잎보다 작았다."},
	"만도스의 전당":{n="elf",a="이름을 노래함",e=[["raise",1]],t="문 너머의 침묵이 한 번 끊겼다."},
	"왕의 손":{n="id=aragorn",a="손을 얹음",e=[["raise",1],["cure",99]],t="왕의 손은 치유자의 손이다."},
	"사자의 길":{n="id=aragorn|isildur|elendil",a="왕의 이름으로 명함",e=[["raise",2]],t="창들이 길을 열었다."},
	"회색 항구":{n="elf",a="배 만드는 이를 찾음",e=[["raise",1],["stat","any","t",1]],t="수염 흰 요정이 말없이 밧줄을 풀었다."}
}

# question, answer, two others. All written for this game.
const RIDDLES = [
	["입이 없어도 온 산을 울리고, 발이 없어도 고개를 넘는다.","바람","메아리","천둥"],
	["주인이 서 있으면 발밑에 눕고, 해가 누우면 산만큼 자란다.","그림자","나무","안개"],
	["보름을 굶어 사라지고, 보름을 먹어 둥글어진다.","달","늑대","밀물"],
	["먹일수록 커지는데, 물 한 모금에 죽는다.","불","용","강"],
	["줄 때는 가볍고 지킬 때는 무겁다. 깨져도 소리가 없다.","맹세","방패","왕관"],
	["많이 걸을수록 많이 두고 간다.","발자국","재산","친구"],
	["주인은 꼼짝하지 않는데, 침대는 하루도 쉬지 않고 바다로 간다.","강바닥","배","별"],
	["하나가 품으면 지켜지고, 셋이 나누면 이미 없다.","비밀","황금","불씨"],
	["하늘에서 소리 없이 태어나, 발밑에서만 운다.","눈","비","깃털"],
	["혀가 있어도 말하지 못하고, 매달려야 노래한다.","종","검","거미"],
	["모두가 기다리지만 닿는 순간 이름이 바뀐다.","내일","봄","적"],
	["이가 하나뿐인데 천 명을 물었다.","검","뱀","도끼 자루"],
	["살아서는 산에 서고, 죽어서는 바다를 달린다.","배의 돛대","돌고래","구름"],
	["왕도 그 앞에서는 투구를 벗고, 거지도 그 안에서는 왕이 된다.","잠","무덤","술집"],
	["부르면 대답하지만 먼저 말하는 법이 없다.","메아리","그림자","망자"],
	["아침에 옷을 벗고 겨울에 벌거벗는다. 새들이 세 들어 산다.","나무","탑","곰"]
]
const DOOR = [["문은 벗에게만 열린다. 문양 아래의 글은 벗에게 한 마디를 청한다.","친구","열쇠","두린"]]
const TROLL = [["첫째 트롤이 침을 삼킨다. \"구워 먹자.\" 셋을 다시 다투게 할 말은.","저번에는 삶아야 맛있다더니","좋은 생각이다","빨리 먹어라"],["둘째 트롤이 솥을 건다. 셋을 다시 다투게 할 말은.","막내가 제일 큰 것을 숨겼다","솥이 참 크다","불을 더 때라"],["셋째 트롤이 하늘을 본다. 셋을 다시 다투게 할 말은.","누가 너더러 대장이라 했나","동이 트는 것 같다","이제 조용히 자라"]]

func setup(run):
	r = run
	s = run.state
	for key in [["tale",{}],["told",[]],["flags",{}],["guests",[]],["away",[]]]:
		if not s.has(key[0]):
			s[key[0]] = key[1]

func age(): return 0 if r.journey.chapter()<4 else (1 if r.journey.chapter()<8 else 2)

# ---- which tale
# Tells whether this stop carries a tale on or begins one. Sets stop.tale = [id, part].
func draw(stop):
	var now = s.tale
	if not now:
		var fresh = LIST.keys().filter(func(id):return id not in s.told and age() in LIST[id].ages.map(func(v):return int(v)))
		if not fresh or randf()>.7:
			return false
		now = {id=fresh.pick_random(),part=0}
		s.tale = now
		s.told.append(now.id)
	stop.tale = [now.id,int(now.part)]
	return true

func waiting(): return not s.tale.is_empty()
func label(): return LIST[s.tale.id].name if waiting() else ""

# [title, text, acts] of what is being told at this stop, single events included.
func scene(stop):
	if stop.has("tale"):
		var t = LIST[stop.tale[0]]
		var part = t.parts[int(stop.tale[1])]
		return [t.name,part.text,part.acts]
	var e = r.journey.TALES.LIST[int(stop.event)]
	var acts = e.slice(2).map(func(a):return {a=a[0],c=a[1],e=a[2],p=a[3],f=a[4]})
	if THIRD.has(e[0]):
		acts.append(THIRD[e[0]])
	return [e[0],e[1],acts]

# ---- who knows the third way
func fits(m,key):
	var u = r.g.roster[m.id]
	match key:
		"dwarf": return u.faction in ["dwarf","iron_hills"]
		"elf": return u.faction in ["rivendell","elf","lothlorien","doriath","mirkwood"]
		"shire": return u.faction=="shire"
		"rohan": return u.faction=="rohan"
		"gondor": return u.faction in ["gondor","dol_amroth","numenor"]
		"ranger": return u.faction=="arnor" or "ranger" in m.id or u.unique in ["aragorn","faramir","damrod","anborn","mablung","madril"]
		"wizard": return u.faction=="maiar"
		"wild": return u.faction in ["ent","eagle","beorning","fangorn"] or u.unique in ["radagast","tom_bombadil","goldberry"]
	if key=="gandalf" and "white" in m.id:
		return false # he has been through the fire already
	return u.unique==key or m.id==key or m.id.begins_with(key+"_")

func helper(need):
	var keys = need.trim_prefix("id=").split("|")
	var list = s.army.filter(func(m):return Array(keys).any(func(k):return fits(m,k)))
	list.sort_custom(func(a,b):return int(r.g.roster[a.id].hero)*100+int(a.get("kills",0))>int(r.g.roster[b.id].hero)*100+int(b.get("kills",0)))
	return list[0] if list else null

func who(need): # what to call the missing one
	return "  ·  ".join(Array(need.trim_prefix("id=").split("|")).slice(0,2).map(func(k):return WHO[k] if WHO.has(k) else r.g.roster.get(k,r.g.roster.get(k+"_foot",{name=k})).name.split("(")[0]))

func odds(act):
	var known = act.get("odds",{}).keys().filter(func(k):return k in s.flags.values()).map(func(k):return float(act.odds[k]))
	return known.max() if known else float(act.get("p",1))

# The chance as a die shows it: what has to be thrown, 0 when nothing is left to luck.
func need(act):
	var p = odds(act)
	return 0 if p>=1 else clampi(roundi(7-6*p),2,6)

func open(act): return (not act.has("n") or helper(act.n)!=null) and s.gold>=int(act.get("c",0))

# What an act promises, for the page. [text, is it bad]
func rows(act):
	var out = []
	if act.get("c",0):
		out.append(["금화 -%d"%act.c,true])
	var p = odds(act)
	for e in act.e:
		var w = word(e)
		if w:
			out.append([("%d+  "%need(act) if p<1 and out.size()==int(act.get("c",0)>0) else "")+w,e[0]=="foe" or e[0]=="hurt" or e[0]=="fall" or e.size()>1 and e[0] in ["morale","gold"] and int(e[1])<0])
	if not out:
		out.append(["변화 없음",false])
	if p<1:
		var bad = act.get("f",[]).map(word).filter(func(w):return w!="")
		out.append(["실패  "+("없음" if not bad else "  ·  ".join(bad)),true])
	return out

func word(e):
	match e[0]:
		"flag": return ""
		"riddle": return "수수께끼 %d개"%e[1]
		"treasure": return "유물  "+r.data.relics[e[1]].name if e[1] not in s.relics else "금화 +40"
		"arms": return "장비  "+r.company.label(e[1]) if not r.company.owned(e[1]) else "금화 +40"
		"supply": return "소모품 %d개"%e[1]
		"ally": return "다음 전투 아군 %s %d"%[r.g.roster[e[1]].name,e[2]]
		"foe": return "다음 전투 적 %s %d"%[r.g.roster[e[1]].name,e[2]]
		"join": return "합류  "+r.g.roster[e[1]].name.split("(")[0] if not here(e[1]) and not r.slain(e[1]) else "금화 +60"
		"fall": return "%s 이탈  ·  %d전 뒤 귀환"%[r.g.roster[e[1]].name,e[3]]
	return r.journey.TALES.word(e)

func here(id): return s.army.any(func(m):return r.g.roster[m.id].unique==r.g.roster[id].unique)

# ---- choosing
func choose(i):
	var stop = s.stop
	var act = scene(stop)[2][i]
	if not stop.done.is_empty() or stop.has("riddle"):
		return
	if act.has("n") and not helper(act.n):
		r.alert = who(act.n)+" 필요"
		return
	if s.gold<int(act.get("c",0)):
		r.alert = "금화 부족"
		return
	s.gold -= int(act.get("c",0))
	stop.act = i
	for e in act.e:
		if e[0]=="riddle":
			ask(stop,e)
			r.save()
			return
	var mark = need(act)
	var luck = randi_range(1,6) if mark else 0
	var good = luck>=mark
	stop.erase("die")
	if mark: # thrown before everybody's eyes
		stop.die = [luck,mark]
	settle(act.e if good else act.get("f",[]),act.get("t","") if good else act.get("x",""),good)

func settle(effects,tale,good):
	var stop = s.stop
	stop.done.append(int(stop.act))
	var notes = []
	for e in effects:
		var note = happen(e)
		if note:
			notes.append(note)
	stop.text = "\n".join(notes) if notes else ("변화 없음" if good else "빈손")
	stop.tail = tale
	var view = scene(stop)
	r.annals.add("%s  ·  %s"%[view[0],view[2][int(stop.act)].a],tale if tale else "  ·  ".join(notes),"tale",[],"m:event")
	if stop.has("tale"):
		if int(stop.tale[1])+1>=LIST[stop.tale[0]].parts.size():
			s.tale = {}
			s.flags = {}
		else:
			s.tale.part = int(stop.tale[1])+1
	r.save()

func happen(e):
	match e[0]:
		"flag":
			s.flags[e[1]] = e[2]
			return ""
		"treasure":
			if e[1] in s.relics:
				s.gold += 40
				return "금화 +40"
			s.relics.append(e[1])
			return r.data.relics[e[1]].name+" 획득"
		"arms":
			if r.company.owned(e[1]):
				s.gold += 40
				return "금화 +40"
			s.stash.append(e[1])
			return r.company.label(e[1])+" 획득"
		"supply":
			var got = []
			for k in int(e[1]):
				var id = r.g.supplies.ITEMS.keys().pick_random()
				if r.g.supplies.gain(id):
					got.append(r.g.supplies.ITEMS[id][0])
				else:
					s.gold += 15
					got.append("금화 +15")
			return "  ·  ".join(got)
		"ally","foe":
			s.guests.append([e[1],int(e[2]),e[0]=="foe"])
			return word(e)
		"join":
			if here(e[1]) or r.slain(e[1]):
				s.gold += 60
				return "금화 +60"
			r.enlist(e[1])
			r.annals.add("%s 합류"%r.g.roster[e[1]].name.split("(")[0],"","hero",[e[1]])
			return r.g.roster[e[1]].name+" 합류"
		"fall":
			var k = s.army.find_custom(func(m):return fits(m,e[1]))
			if k<0:
				return ""
			var m = s.army[k]
			s.army.remove_at(k)
			for id in m.gear:
				s.stash.append(id)
			m.gear = []
			m.x = -1
			s.away.append({m=m,to=e[2],at=int(s.cleared)+int(e[3])})
			return r.g.roster[m.id].name+" 이탈"
	return r.journey.happen(e)

# Whoever went into the dark comes back changed.
func returned():
	for a in s.away.duplicate():
		if int(s.cleared)>=int(a.at):
			s.away.erase(a)
			var m = a.m
			m.id = a.to
			m.hurt = false
			m.scar = 0
			m.field = false
			s.army.append(m)
			m.field = r.field_count()<r.MAX_ARMY and r.points()+r.depot.points(m)<=r.limit_points()
			r.notes.push_front([r.g.roster[m.id].name+"  귀환",true])
			r.annals.add(r.g.roster[m.id].name+" 귀환","떠난 자가 아니라 돌아온 자였다.","hero",[m.id])

# ---- riddles
func ask(stop,e):
	var bank = {"door":DOOR,"troll":TROLL}.get(e[3+1] if e.size()>4 else "",RIDDLES)
	var order = range(bank.size())
	order.shuffle()
	var turns = []
	for k in order.slice(0,int(e[1])):
		var seats = [1,2,3]
		seats.shuffle()
		turns.append([k,seats])
	stop.riddle = {bank=e[4] if e.size()>4 else "",turns=turns,at=0,good=e[2],bad=e[3]}

func riddle():
	var q = s.stop.riddle
	var bank = {"door":DOOR,"troll":TROLL}.get(q.bank,RIDDLES)
	var turn = q.turns[int(q.at)]
	var e = bank[int(turn[0])]
	return [e[0],turn[1].map(func(k):return e[int(k)])]

func answer(i):
	var stop = s.stop
	var q = stop.riddle
	var right = int(q.turns[int(q.at)][1][i])==1
	if right and int(q.at)+1<q.turns.size():
		q.at = int(q.at)+1
		r.save()
		return true
	var act = scene(stop)[2][int(stop.act)]
	stop.erase("riddle")
	stop.solved = right
	settle(q.good if right else q.bad,act.t if right else "틀린 답이었다. "+act.t,right)
	return right

# ---- those who were called to the next battle
func arrive():
	if not r.active or r.siege.on:
		return
	var g = r.g
	for e in s.guests:
		var evil = bool(e[2])
		var spots = g.cells.filter(func(c):return (c.x>=14 if evil else c.x<=3) and not g.occupant(c) and c not in g.land.blocks and c not in g.land.fires)
		spots.shuffle()
		for c in spots.slice(0,int(e[1])):
			var u = r.hoard.guest(e[0],c,evil)
			g.glow.at_cell(g.glow.SMOKE,c,1.1)
			g.say(u,"매복" if evil else "합세",g.RED if evil else g.GREEN)
