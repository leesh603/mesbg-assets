extends RefCounted
# The road of a hero: what the tales ask of him, and what he becomes. Some have another form (progression.json), the rest a name and a gift.
# m.path keeps what he has lived through: {lords:[ids], with:{family:n}}; m.fated is set when the road is done.
# need: any one of the conditions inside an entry will do. [kind, what, how many, words]
const LIST = {
	"aragorn":{to="form",name="돌아온 왕",need=[[["own",["narsil","anduril"],1,"나르실 · 안두릴"]],[["lord","",2,"결전 승리"]]],say="부러진 검이 다시 벼려졌다."},
	"gandalf":{to="return",name="백색의 간달프",need=[[["tale","monster",1,"괴수 처치"]]],last="전사 시 2전 뒤 백색으로 귀환",say="그는 아직 할 일이 남아 돌려보내졌다."},
	"pippin":{to="form",name="성채의 근위병",need=[[["with","gondor",4,"곤도르 영웅과 함께"]]],say="작은 검이 섭정의 발치에 놓였다."},
	"merry":{to="gift",name="로한의 기사 메리",need=[[["with","rohan",4,"로한 영웅과 함께"]]],mods={f=1,s=1,courage=1,rule="westernesse"},say="왕의 식탁에서 이야기를 들려줄 약속이었다."},
	"frodo":{to="gift",name="반지의 사자 프로도",need=[[["own",["one_ring"],1,"절대반지"]],[["lord","",1,"결전 승리"]]],mods={will=2,t=1,courage=1},say="길은 몰라도 가겠다고 했다."},
	"samwise":{to="gift",name="용감한 샘와이즈",need=[[["tale","monster",1,"괴수 처치"],["lost",["frodo"],1,"프로도 전사"]]],mods={s=1,a=1,w=1},say="정원사의 손에 요정의 칼이 들려 있었다."},
	"boromir":{to="gift",name="곤도르의 대장군 보로미르",need=[[["with","shire",4,"호빗과 함께"]]],mods={w=1,courage=1,rule="charm"},say="작은 이들 앞에 그의 방패가 섰다."},
	"legolas":{to="gift",name="드워프의 벗 레골라스",need=[[["with","gimli",5,"김리와 함께"]]],mods={a=1,rule="lethal"},say="셈은 아직 끝나지 않았다."},
	"gimli":{to="gift",name="요정의 벗 김리",need=[[["with","legolas",5,"레골라스와 함께"]]],mods={a=1,f=1},say="금빛 머리카락 세 올이 그의 품에 있었다."},
	"theoden":{to="gift",name="깨어난 왕 세오덴",need=[[["with","gandalf",3,"간달프와 함께"]]],mods={f=1,m=1,courage=2},say="왕의 손가락이 칼자루를 기억해 냈다."},
	"eomer":{to="gift",name="마크의 왕 에오메르",need=[[["lost",["theoden"],1,"세오덴 전사"],["lord","",3,"결전 승리"]]],mods={m=1,f=1,rule="standard"},say="깃발이 다음 손으로 넘어갔다."},
	"eowyn":{to="gift",name="방패 처녀 에오윈",need=[[["tale","shade",1,"공포 유발 적 처치"]]],mods={f=1,a=1,rule="fearless"},say="투구가 벗겨지고 금빛 머리가 쏟아졌다."},
	"faramir":{to="gift",name="곤도르의 섭정 파라미르",need=[[["lost",["boromir","denethor"],1,"보로미르 전사"],["lord","",3,"결전 승리"]]],mods={m=1,d=1,rule="citadel"},say="흰 지팡이가 그의 손에 놓였다."},
	"arwen":{to="gift",name="저녁별 아르웬",need=[[["with","aragorn",4,"아라곤과 함께"]]],mods={t=1,will=1,rule="foresight"},say="그녀는 필멸의 길을 골랐다."},
	"elrond":{to="gift",name="깊은골의 주인 엘론드",need=[[["own",["vilya"],1,"빌랴"]]],mods={will=1,rule="healer"},say="푸른 돌이 그의 손에서 빛났다."},
	"galadriel":{to="gift",name="황금 숲의 여주인 갈라드리엘",need=[[["own",["nenya","mirror"],1,"네냐 · 갈라드리엘의 거울"]]],mods={will=1,rule="foresight"},say="시험은 지나갔다."},
	"thorin":{to="gift",name="산 아래 왕 토린",need=[[["own",["arkenstone"],1,"아르켄스톤"],["beat",["smaug","azog"],1,"용 · 아조그 격파"]]],mods={w=1,m=1,rule="iron_lord"},say="황금 갑옷이 벗겨지고 왕이 걸어 나왔다."},
	"bard":{to="gift",name="너른골의 왕 바드",need=[[["beat",["smaug"],1,"스마우그 격파"],["tale","monster",3,"괴수 처치"]]],mods={m=1,f=1,rule="lethal"},say="검은 화살은 빗나간 적이 없었다."},
	"bilbo":{to="gift",name="수수께끼꾼 빌보",need=[[["own",["sting","mithril_shirt_eq","riddle_box","one_ring"],1,"스팅 · 미스릴 · 수수께끼 상자"]],[["live","",4,"전투 생존"]]],mods={t=2,rule="stalk ghost"},say="주머니에 무엇이 들었는지는 말하지 않았다."},
	"turin":{to="gift",name="운명의 주인 투린",need=[[["own",["gurthang","dragon_helm"],1,"구르상 · 용투구"]],[["tale","monster",2,"괴수 처치"]]],mods={a=1,s=1},say="검은 검이 대답했다."},
	"isildur":{to="gift",name="반지를 벤 자 이실두르",need=[[["own",["narsil"],1,"나르실"],["beat",["sauron"],1,"사우론 격파"]]],mods={a=1,m=1},say="부러진 날이 손가락을 스쳤다."},
	"dain":{to="gift",name="무쇠발 다인",need=[[["beat",["azog"],1,"아조그 격파"],["lost",["thorin"],1,"토린 전사"]]],mods={w=1,rule="iron_lord"},say="산은 다시 왕을 얻었다."}
}
var r
var s

func setup(run):
	r = run
	s = run.state

func root(m): return r.family(m.id)
func road(m): return LIST.get(root(m),{}) if r.g.roster[m.id].hero else {}
func done(m): return m.has("fated") or "white" in m.id or "blackgate" in m.id or m.id=="pippin_citadel"

func have(m,c):
	var path = m.get("path",{})
	match c[0]:
		"own": return int(c[1].any(func(id):return id in s.relics or id in m.get("gear",[])))
		"tale": return int(m.get("tale",{}).get(c[1],0))+int(m.get("hint",{}).get(c[1],0))
		"lord": return path.get("lords",[]).size()
		"beat": return int(c[1].any(func(id):return id in path.get("lords",[])))
		"with": return int(path.get("with",{}).get(c[1],0))
		"live": return int(m.get("battles",0))
		"lost": return int(c[1].any(func(id):return id in s.get("lost",[]) or s.get("graves",[]).any(func(x):return r.family(x.id)==id)))
	return 0

func met(m,c): return have(m,c)>=c[2]
func meets(m,entry): return entry.any(func(c):return met(m,c))
func ready(m):
	var e = road(m)
	return not e.is_empty() and not done(m) and e.need.all(func(entry):return meets(m,entry))

# [words, is it met] for every condition, the nearest alternative first
func lines(m):
	var out = []
	for entry in road(m).need:
		for i in entry.size(): # one line for each way
			var c = entry[i]
			out.append([c[3]+(" %d/%d"%[mini(have(m,c),c[2]),c[2]] if c[2]>1 else "")+(" 또는" if i<entry.size()-1 else ""),met(m,c)])
	if road(m).has("last"):
		out.append([road(m).last,false])
	return out

# After a battle: who stood beside whom, and which lord fell.
func march(win):
	var men = r.g.units.filter(func(u):return not u.evil and u.hp>0 and u.has("member") and not u.get("guest",false))
	for u in men:
		var m = u.member
		var e = road(m)
		if not e or done(m):
			continue
		if not m.has("path"):
			m.path = {lords=[],with={}}
		if win and r.job.get("boss"):
			m.path.lords.append(r.job.boss)
		for entry in e.need:
			for c in entry:
				if c[0]=="with" and men.any(func(v):return not is_same(v,u) and (r.family(v.member.id) in [c[1],c[1]+"_white"] or v.faction==c[1] and (v.hero or c[1]=="shire"))):
					m.path.with[c[1]] = int(m.path.with.get(c[1],0))+1

func fulfil(m):
	if not ready(m):
		return
	var e = road(m)
	match e.to:
		"return": return # his road goes through death, see returns()
		"form": m.id = r.depot.evolution(m).target
		"gift": m.call = e.name
	m.fated = root(m)
	m.x = -1
	r.notes.push_front(["운명  ·  "+e.name,true])
	r.annals.add(e.name,e.say,"hero",[m.id])

# Killed after his great fight, the grey one is sent back.
func returns(m):
	var e = road(m)
	if not e or e.to!="return" or done(m):
		return false
	for u in r.g.units: # what he slew in his last battle is not in the books yet
		if u.has("member") and is_same(u.member,m):
			m.hint = u.get("tale",{})
	var worthy = ready(m)
	m.erase("hint")
	if not worthy:
		return false
	s.away.append({m=m,to=r.depot.evolution(m).target,at=int(s.cleared)+3})
	r.notes.push_front(["%s 전사  ·  2전 뒤 귀환"%r.g.roster[m.id].name.split("(")[0],true])
	r.annals.add("%s의 추락"%r.g.roster[m.id].name.split("(")[0],"불과 어둠이 함께 떨어졌다.","hero",[m.id])
	return true

func bless(u,m):
	if m.has("fated") and LIST.has(m.fated) and LIST[m.fated].to=="gift":
		r.company.add(u,LIST[m.fated].mods)
