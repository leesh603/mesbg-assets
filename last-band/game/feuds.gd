extends RefCounted
# Those whose stories belong together. When they meet on the field ours fights with all he has,
# and heroes have a few words of their own for the start, for such a meeting and for a lord brought down.
const PAIRS = {
	"witchking":{foes=["witchking"],ours=["eowyn","merry","gandalf","earnur"],say={"eowyn":"그 그림자 앞에 서는 이는 나다","merry":"나를 잊었구나, 그림자야","gandalf":"이 문은 네게 열리지 않는다","earnur":"내 도시의 빚을 받으러 왔다"},back="누가 감히 나와 사냥감 사이에 서는가"},
	"nazgul":{foes=["nazgul_sword","nazgul_mace","nazgul_mounted","khamul","dwimmerlaik","shadow_lord","betrayer","tainted","undying","dark_marshal","forsaken"],ours=["aragorn","glorfindel","frodo","arwen"],say={"aragorn":"불이 무엇을 하는지 기억하느냐","glorfindel":"너희가 두려워하는 빛이 왔다","frodo":"깊은골의 별 아래로 물러가라","arwen":"그를 원하면 나를 지나라"},back="반지는 우리를 부른다"},
	"azog":{foes=["azog"],ours=["thorin","dain","dwalin","balin","nain","thrain","thror"],say={"thorin":"떡갈나무 방패는 아직 부러지지 않았다","dain":"네 목은 문 앞에 걸릴 것이다","dwalin":"아자눌비자르를 갚는다","balin":"그 골짜기의 이름을 잊지 않았다","nain":"나와라, 아조그","thrain":"아버지의 이마에 새긴 이름이 너냐","thror":"이곳은 내 전당이다"},back="왕의 핏줄은 여기서 마른다"},
	"bolg":{foes=["bolg"],ours=["beorn","grimbeorn","thorin","dain","legolas","fili","kili"],say={"beorn":"뼈까지 부수어 주마","grimbeorn":"아버지의 발톱을 기억하느냐","thorin":"아비 곁으로 보내 주마","dain":"철산의 도끼를 받아라","legolas":"화살이 떨어지면 칼이 있다","fili":"형제는 등을 보이지 않는다","kili":"형, 왼쪽은 내가 맡는다"},back="북쪽의 산은 내 것이다"},
	"smaug":{foes=["smaug"],ours=["bard","thorin","bilbo","dain"],say={"bard":"검은 화살아, 한 번만 더","thorin":"내 산에서 나와라","bilbo":"왼쪽 가슴을 보여 주시지요","dain":"불은 대장간에서 충분히 보았다"},back="산이 통째로 내 숨이다"},
	"balrog":{foes=["balrog","gothmog_balrog"],ours=["gandalf","ecthelion","glorfindel","tuor","fingon","feanor"],say={"gandalf":"이 다리는 네 것이 아니다","ecthelion":"샘이 불을 끈다","glorfindel":"함께 떨어질 뿐이다","tuor":"일곱 문의 이름으로","fingon":"왕의 투구를 부술 수는 있어도","feanor":"불꽃은 내 이름이다"},back="채찍이 네 뼈를 셀 것이다"},
	"uruks":{foes=["lurtz","ugluk","uruk_captain","mauhur"],ours=["boromir","aragorn","eomer","merry","pippin"],say={"boromir":"작은 이들에게서 손을 떼라","aragorn":"여기까지다","eomer":"나의 땅에 발자국을 남겼구나","merry":"이번에는 묶이지 않는다","pippin":"브로치 하나 값은 치러야지"},back="하얀 손이 너희를 짓이긴다"},
	"saruman":{foes=["saruman","grima"],ours=["gandalf","theoden","eomer","treebeard","quickbeam"],say={"gandalf":"그대의 지팡이는 부러졌다","theoden":"그 목소리는 더 듣지 않는다","eomer":"뱀의 혀를 자르겠다"},back="어리석은 자들의 왕이 왔구나"},
	"gothmog":{foes=["gothmog"],ours=["faramir","imrahil","denethor","beregond","aragorn"],say={"faramir":"도시는 아직 서 있다","imrahil":"바다의 기사를 막아 보아라","denethor":"섭정이 문을 지킨다","beregond":"성채의 맹세는 끝나지 않았다"},back="인간의 저녁이 왔다"},
	"mouth":{foes=["mouth_of_sauron"],ours=["aragorn","gandalf","eomer","imrahil"],say={"aragorn":"말은 끝났다","gandalf":"그 외투를 돌려받겠다"},back="가져온 선물이 마음에 들었느냐"},
	"sauron":{foes=["sauron","annatar","sauron_wolf","necromancer"],ours=["elendil","isildur","gil_galad","elrond","luthien","huan","finrod_felagund","celebrimbor","gandalf","galadriel"],say={"elendil":"서쪽의 별이 너를 비춘다","isildur":"아버지의 검은 부러지지 않는다","gil_galad":"아이글로스 앞에 얼음도 불도 없다","elrond":"나는 그날 그곳에 있었다","luthien":"네 탑의 열쇠를 내놓아라","finrod_felagund":"노래로 겨루자","celebrimbor":"셋은 끝내 네 것이 아니다","gandalf":"숨은 이름을 안다","galadriel":"네 눈은 나를 보지 못한다"},back="무릎 꿇는 법을 가르쳐 주마"},
	"glaurung":{foes=["glaurung"],ours=["turin","azaghal","fingon","hurin_thalion"],say={"turin":"이번에는 눈을 보지 않는다","azaghal":"가면 뒤의 눈은 겁내지 않는다","fingon":"황금 벌레를 활로 쫓은 적이 있다"},back="안녕한가, 후린의 자식"},
	"carcharoth":{foes=["carcharoth"],ours=["huan","beren","luthien","thingol","beleg","mablung_sindar"],say={"beren":"내 손을 돌려받겠다","luthien":"다시 잠들어라","thingol":"숲에서 물러가라"},back=""},
	"ancalagon":{foes=["ancalagon"],ours=["earendil","thorondor","gwaihir"],say={"earendil":"별은 산보다 높이 난다"},back=""},
	"morgoth":{foes=["morgoth","melkor"],ours=["fingolfin","hurin_thalion","luthien","beren","feanor","turin"],say={"fingolfin":"문을 열어라. 홀로 왔다","hurin_thalion":"낮은 다시 온다","luthien":"노래 한 곡을 바치러 왔다","beren":"왕관에서 하나를 가져가겠다","feanor":"도둑의 이름을 부른다","turin":"마지막 싸움이 내 몫이라 들었다"},back="땅은 내 발의 받침이다"},
	"spider":{foes=["shelob","ungoliant"],ours=["samwise","frodo","earendil"],say={"samwise":"주인에게서 떨어져라","frodo":"별빛이 너를 태운다"},back=""},
	"goblins":{foes=["goblin_king","golfimbul"],ours=["thorin","gandalf","bandobras","dwalin","bilbo"],say={"bandobras":"머리를 조심하게","gandalf":"이 칼의 이름을 아느냐","thorin":"오르크리스트를 보아라"},back="두드려라, 부수어라"},
	"men":{foes=["wulf","thrydan"],ours=["helm_hammerhand","hera","frealaf","eorl_the_young"],say={"helm_hammerhand":"맨주먹이면 충분하다","hera":"나는 누구의 신부도 아니다","frealaf":"겨울은 끝났다"},back="황금궁은 내 아버지의 것이다"}
}
const CRIES = {
	"aragorn":["별은 아직 지지 않았다","왕의 빚은 갚았다"],"gandalf":["희망은 어리석은 자의 외투다","어둠이 하나 걷혔다"],"legolas":["바람이 화살 편이다","쓰러졌다. 다음"],"gimli":["바루크 카자드!","내 셈에 넣겠다"],
	"boromir":["곤도르의 뿔이 운다","성벽은 무너지지 않는다"],"faramir":["칼이 아니라 지킬 것을 위하여","강은 우리 것이다"],"theoden":["새벽까지 달린다","선조들 앞에 부끄럽지 않다"],"eomer":["창을 낮추어라","평원이 붉다"],
	"eowyn":["두려움은 두고 왔다","방패가 기억할 것이다"],"imrahil":["백조의 깃이 앞장선다","파도는 물러서지 않는다"],"frodo":["끝까지 간다","아직 갈 길이 있다"],"samwise":["곁에 있겠습니다","집에 가서 할 이야기가 늘었다"],
	"merry":["리다르마르크의 종자가 왔다","아침은 걸렀지만"],"pippin":["툭 집안을 위하여","성채가 보고 있을까"],"bilbo":["모험은 저녁 식사에 늦게 한다","이 대목은 꼭 적어야겠군"],"elrond":["깊은골의 문은 열려 있다","오래된 싸움이 하나 끝났다"],
	"arwen":["저녁별 아래에서","빛은 옮겨 갔을 뿐이다"],"glorfindel":["한 번 죽은 자는 서두르지 않는다","황금꽃은 다시 핀다"],"galadriel":["긴 패배를 함께 싸운다","거울에서 본 그대로다"],"celeborn":["숲이 우리를 안다","나뭇잎 하나 떨어졌다"],
	"haldir":["경계를 넘었구나","로리엔은 잠들지 않는다"],"thranduil":["숲의 왕은 두 번 경고하지 않는다","내 숲에서 치워라"],"tauriel":["숲 밖에도 별은 있다","빛이 닿았다"],"thorin":["카자드 아이메누!","산은 주인을 기억한다"],
	"dain":["철산의 발이 왔다","맥주가 식기 전에 끝났다"],"dwalin":["망치부터 인사한다","단단한 놈이었다"],"balin":["셈을 치를 때다","책에 적어 두어라"],"fili":["형제여, 앞으로","함께 해냈다"],"kili":["내가 먼저 간다","보았어, 형?"],
	"bard":["호수의 이름으로","화살은 빗나가지 않았다"],"beorn":["냄새가 난다","고기는 먹지 않는다"],"treebeard":["서두르지 말자","돌은 부서진다"],"tom_bombadil":["노란 장화가 간다","이제 노래하자"],
	"radagast":["새들이 다 보았다","숲이 숨을 쉰다"],"elendil":["바다를 건너온 맹세다","서쪽의 왕국은 서 있다"],"isildur":["아버지의 칼 곁에서","잊지 마라, 이날을"],"gil_galad":["별빛을 창끝에","마지막 왕이 여기 있다"],
	"fingolfin":["홀로라도 문을 두드린다","일곱 번째 상처다"],"feanor":["불꽃은 묻지 않는다","맹세가 하나 가벼워졌다"],"fingon":["밤이 물러가리라","낮이 왔다"],"turgon":["숨은 도시의 창이 왔다","탑은 아직 희다"],"ecthelion":["샘물처럼 고요히","피리 소리가 멎었다"],
	"tuor":["물의 주인이 보냈다","바닷소리가 들린다"],"beren":["손 하나면 충분하다","숲으로 돌아가자"],"luthien":["겨울을 끝내러 왔다","노래가 닿았다"],"turin":["검은 검이 목마르다","이름이 하나 더 늘었다"],"hurin_thalion":["낮은 다시 온다","아우레 엔툴루바"],
	"huor":["새 별을 위하여","형, 아직 서 있다"],"earendil":["돛을 올려라","하늘이 열렸다"],"maedhros":["왼손으로도 충분하다","맹세는 쉬지 않는다"],"thingol":["회색 망토의 왕이다","장막은 걷히지 않는다"],"beleg":["활의 이름은 벨스론딩","발자국이 끊겼다"],
	"helm_hammerhand":["뿔이 울면 헬름이 온다","주먹이 얼지 않았다"],"denethor":["백탑이 명한다","아들들이 보았기를"],"halbarad":["북쪽은 아직 깨어 있다","그림자 속의 빚을 갚았다"],"king_of_the_dead":["맹세를 지키러 왔다","이제 쉬게 하라"],"ghan_buri_ghan":["북소리 들었다","나쁜 자 갔다"]
}
const PEOPLE = {
	"gondor":"곤도르를 위하여","rohan":"에오를의 아들들아","dwarf":"도끼가 왔다","iron_hills":"도끼가 왔다","elf":"별빛 아래로","rivendell":"별빛 아래로","lothlorien":"황금 숲을 위하여","doriath":"장막을 지켜라","mirkwood":"숲을 위하여",
	"shire":"샤이어, 기상!","arnor":"북왕국은 잊지 않는다","dale":"호수를 위하여","men":"에다인이여","dead":"맹세를 다한다","ent":"숲이 걷는다","maiar":"빛을 지켜라","eagle":"바람이 온다","beorning":"곰이 깨어났다","numenor":"서녘을 위하여","dol_amroth":"암로스를 위하여"
}
const LONG = 2.4 # seconds a line stays
var r
var g
var voice = {} # {unit, text, at}

func setup(run):
	r = run
	g = run.g

func rule(key):
	var e = PAIRS[key]
	var name = g.roster.get(e.foes[0],g.roster.get(e.foes[0]+"_foot",{name="숙적"})).name.split("(")[0]
	var who = "|".join(e.foes.map(func(id):return "id="+id))
	return ["숙명의 대결","%s 상대 결투 +1  ·  부상 1 재굴림"%name,[["fight",1,who],["again",1,who]]]

func pair(ours,foe):
	for key in PAIRS:
		if PAIRS[key].foes.any(func(id):return g.valor.kin(foe,id)) and PAIRS[key].ours.any(func(id):return g.valor.kin(ours,id)):
			return key
	return ""

# Whoever finds his old enemy on the field.
func look():
	for u in g.units:
		if u.evil:
			continue
		for v in g.units:
			if v.evil:
				var key = pair(u,v)
				if key:
					g.profile.grant(u,"feud:"+key)

func speak(u,text):
	if text:
		voice = {unit=u,text=text,at=g.clock}

func word(u,i):
	for id in CRIES:
		if g.valor.kin(u,id):
			return CRIES[id][i]
	return "" if i else PEOPLE.get(u.faction,"")

# The battle opens: the captain calls out, or whoever sees his enemy.
func open():
	voice = {}
	look()
	var men = g.units.filter(func(u):return not u.evil and u.hp>0)
	if not men:
		return
	var lead = men.filter(func(u):return u.hero)
	lead.sort_custom(func(a,b):return a.points>b.points)
	var u = lead[0] if lead else men[0]
	speak(u,word(u,0))

# Blades cross for the first time.
func meet(a,b):
	if a.evil==b.evil:
		return
	var ours = b if a.evil else a
	var foe = a if a.evil else b
	var met = ours.get("feud",[])
	var key = pair(ours,foe)
	if not key or key in met:
		return
	ours.feud = met+[key]
	g.profile.grant(ours,"feud:"+key)
	var e = PAIRS[key]
	var text = e.back if a.evil else ""
	if not text:
		for id in e.say:
			if g.valor.kin(ours,id):
				text = e.say[id]
	g.show_cutin(ours,"숙명의 대결")
	g.arts.stir(false,1)
	if text:
		speak(foe if a.evil and e.back else ours,text)
		voice.at = g.clock+1.3

func ended(killer,victim):
	if killer.evil==victim.evil:
		return
	var ours = victim if killer.evil else killer
	var foe = killer if killer.evil else victim
	var key = pair(ours,foe)
	if key and not killer.evil:
		g.show_cutin(killer,"숙원 성취")
		g.arts.stir(false,2)
		for u in g.units:
			if u.hp>0 and not u.evil:
				u.rally += 1
	if key and r.active:
		r.annals.add("숙명의 대결  ·  %s, %s"%[ours.name.split("(")[0],foe.name.split("(")[0]],"%s 쓰러지다."%(victim.name.split("(")[0]),"duel",[ours.id,foe.id])
	if not killer.evil and killer.hero and (victim.hero or victim.mm>=60):
		var line = word(killer,1)
		if line and not voice:
			speak(killer,line)
			voice.at = g.clock+(1.3 if key else .5)
