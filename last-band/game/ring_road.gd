extends RefCounted

# New journeys follow the Ring to the Black Gate. The remaining ten
# chapters use the same source tables as journeys already on disk.
const LENGTHS = [[40,"반지전쟁","8막"],[60,"사우론","12막"],[90,"모르고스","18막"]]
# No names or crowns on the hill. Keep all nine entries, even with repeated art.
const FIRST = ["nazgul_sword","nazgul_sword_2","nazgul_mace"]
const SECOND = ["nazgul_sword_2","nazgul_mace","nazgul_sword"]
const THIRD = ["nazgul_mace","nazgul_sword","nazgul_sword_2"]
const NINE = FIRST+SECOND+THIRD
const HOST_NAME = "아홉 나즈굴"
# Title, vista, opening, lord, allies, support, campaign scheme.
const ACTS = [
	["아몬 술의 아홉 그림자","ruin","브리의 마구간으로 주인 잃은 말 아홉 필이 돌아왔다.",NINE[0],"mordor","wolves",""],
	["카자드둠의 다리","hall","발린의 무덤 아래서 북이 울렸다. 이번에는 더 가까웠다.","balrog","goblins","goblins","iron"],
	["아몬 헨의 뿔나팔","wood","강가에 작은 발자국 두 쌍과 부러진 검은 화살이 남았다.","lurtz","scouts","trackers","haste"],
	["아이센가드의 배신","tower","팡고른의 나무들이 오르상크로 뿌리를 옮긴다.","saruman","isengard","dunland","iron"],
	["무너지는 성문","field","봉화에 답한 기병들이 닿기 전에 성문이 먼저 흔들린다.","war_troll","mordor","trolls","levy"],
	["펠렌노르의 새벽","plain","성벽 위의 파수꾼이 북쪽 들판에서 첫 뿔나팔을 들었다.","witchking_fellbeast","mordor","harad","terror"],
	["키리스 웅골의 그물","stones","계단 끝에서 길잡이가 사라졌다. 어둠 속에 눈이 하나둘 뜨인다.","shelob","spiders","mordor","dark"],
	["검은 문 앞에서","gate","서쪽 군대가 문을 두드린다. 두 호빗이 걸을 시간을 벌기 위해.","mouth_of_sauron","mordor","easterling","hatred"]
]
# Each leg has a place, an arena, and a clue on the map. Side roads
# still choose their own objectives and weather.
const LEGS = [
	[["브리 외곽","mirkwood","여관에 남은 빈 침대가 칼에 찢겼다."],["쳇 숲","mirkwood","큰길을 버리고 빗속으로 든다."],["모기물 늪","amon_sul","늪을 건넌 발자국이 아홉이다."],["바람마루 기슭","amon_sul","폐허에서 흰 섬광이 번쩍였다."],["아몬 술","amon_sul","도보 나즈굴 아홉을 모두 몰아내라."]],
	[["브루이넨 여울","lothlorien","물살 너머에 깊은골의 등불이 보인다."],["붉은뿔 고개","erebor","눈사태가 동쪽 길을 막았다."],["모리아 서문","minas_morgul","호수에서 솟은 촉수가 문을 감싼다."],["마자르불의 방","erebor_hall","우물 속으로 쇠사슬이 떨어진다."],["모리아","erebor_hall","다리 건너편에서 불꽃이 솟는다."]],
	[["님로델 강","lothlorien","은빛 나뭇잎 아래서 잠시 숨을 돌린다."],["황금숲 변방","lothlorien","오르크가 숲의 경계를 넘었다."],["안두인 강변","lothlorien","검은 배 한 척이 뒤를 밟는다."],["파르스 갈렌","mirkwood","배는 세 척인데 노가 하나 모자란다."],["아몬 헨","mirkwood","러츠의 화살이 뿔나팔 소리를 끊었다."]],
	[["에도라스","dale","서쪽에서 횃불을 든 전령이 왔다."],["헬름 협곡","hornburg","성벽 아래 물길에서 쇳소리가 난다."],["팡고른","mirkwood","도끼 자국을 따라 나무들이 걷는다."],["아이센가드","isengard","댐 아래서 대장간 불이 꺼진다."],["오르상크","orthanc","목소리의 주인이 탑에서 내려온다."]],
	[["봉화 언덕","dale","산등성이를 따라 봉화에 불이 붙는다."],["람마스 초소","pelennor","동쪽 초소에서 전령이 달려온다."],["오스길리아스","amon_sul","강 건너 폐허에서 마지막 배가 떠났다."],["백색 성벽","gondolin","공성탑이 성벽 높이까지 다가왔다."],["미나스 티리스","gondolin","무너진 문 사이로 전쟁 트롤이 들어온다."]],
	[["성문 광장","gondolin","성을 지키던 병사들이 뒤로 밀린다."],["돌 암로스 진영","pelennor","백조 깃발이 부상자들을 감싼다."],["람마스 방벽","pelennor","무너진 방벽 너머로 기병이 쏟아진다."],["왕의 깃발","pelennor","들판에 왕의 말이 쓰러졌다."],["펠렌노르","pelennor","검은 날개가 왕의 주검 위를 돈다."]],
	[["죽음늪","amon_sul","늪 아래 불빛을 따라가지 마라."],["이실리엔","lothlorien","매복한 순찰대가 남쪽을 가리킨다."],["미나스 모르굴","minas_morgul","녹색 불빛에 돌다리가 드러났다."],["끝없는 계단","minas_morgul","벽에 달라붙은 실이 미세하게 떨린다."],["쉴롭의 굴","minas_morgul","쉴롭이 출구를 막았다. 거미줄을 피하라."]],
	[["키리스 웅골 탑","orthanc","탑 위에서 미스릴 갑옷이 사라졌다."],["고르고로스","gorgoroth","화산재 아래로 군화 소리가 지나간다."],["모란논 가도","black_gate","빈 물통을 버리고 북으로 향한다."],["잿더미 언덕","gorgoroth","서쪽 군대가 마지막 진을 쳤다."],["검은 문","black_gate","사우론의 입이 전리품을 내보인다."]]
]
const MEN = [
	["orc_sword","orc_spearman","orc_archer","wild_warg"],
	["moria_goblin","goblin_spear","goblin_shield","goblin_bow"],
	["uruk_scout","uruk_scout_archer","uruk_scout","uruk_scout_archer"],
	["uruk_swordshield","uruk_pike","uruk_crossbow","uruk_berserker"],
	["orc_sword","morannon_orc","orc_archer","orc_spearman"],
	["morannon_orc","haradrim_bow","orc_archer","haradrim_raider"],
	["mirkwood_spider","morgul_orc","mirkwood_spider","orc_archer"],
	["morannon_orc","orc_archer","orc_spearman","morgul_orc"]
]

# The first three hold the eastern slope. The next companies close
# the western escape and the northern ridge, in that order. Search the
# same flank first when the party has occupied the intended entry.
static func flank(g,north,count):
	var out=[]
	var lanes=[8,4,12,6,10,2,14,7,9,5,11,3,13,1,15,0,16] if north else [5,2,8,4,6,1,9,3,7,0,10]
	for depth in 4:
		for lane in lanes:
			if out.size()>=count:return out
			var c=Vector2i(lane,depth) if north else Vector2i(depth,lane)
			if c in g.land.blocks or c in g.land.pits or c in g.land.fires or g.occupant(c):continue
			out.append(c)
	return out

static func stage(source,index):
	if index>=40:
		var later=source[index-20].duplicate()
		later.n=index+1
		return later
	var act=int(index/5)
	var leg=index%5
	var place=LEGS[act][leg]
	var row=ACTS[act]
	var out=source[[0,0,1,1,2,2,3,3][act]*5+leg].duplicate()
	out.n=index+1
	out.name=place[0]
	out.map=place[1]
	out.story=place[2]
	out.scene=index
	out.people=[[row[4]],[row[5]]]
	out.ids=MEN[act].duplicate()
	if act==2 and leg==4:out.people=[["scouts"],["scouts"]] # Lurtz runs with his own and nobody else
	if act==1 and leg==3:out.ids.append("cave_troll")
	if leg==4:
		out.title=row[0]
		out.boss=row[3]
		if act==0:
			out.bossAll=NINE.duplicate()
			out.ids=NINE.duplicate()
			out.nine=true
		else:
			if act!=7:out.bossAll=[out.boss]
			out.ids=out.bossAll+out.ids
	else: # the old tables of the highest level keep lords of other ages in the middle of an act
		out.ids=out.ids.filter(func(id):return id!=out.boss)
		out.boss=null
		out.bossAll=null
	return out
