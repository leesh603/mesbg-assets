extends SceneTree
# One name for one person: on foot and mounted alike, and the same spelling in every text of the game.
func _initialize(): call_deferred("go")

# Two units that share a name although they differ. Known and left as they are; a new pair needs a name of its own.
const TWINS = ["uruk_swordshield2","haradrim_spear","wild_warg","wild_warg_alpha","mablung_sindar"]
# Spellings that were replaced, so that none of them comes back with a new text.
const FORMER = ["트란두일","에르켄브란트","다크 마샬","섀도 로드","테인티드","언다잉","포세이큰","맷돼지","앵보르","기창기병","여맨","우룩하이","우루크","이센가드 트롤:아이센가드 트롤","움바 ","철언덕","아이언 힐즈","죽은자","소린","톨론도르","이틸리엔","셀로브","쉘롭","쉴롭","발록","카르하로스","바리악","물 속의","바라드두르","헬밍가 ","앙마르","로사르나크","아에글로스","시리스 웅골:키리스 웅골","구르탕","헤르구림","엘레사르","리다르마르크","아셀라스","에오르의","니르에나스","프론","바룩","데인","모란논","크레반","이센 여울:아이센 여울","해로우데일","러츠","카자드둠","오르크:오르크리스트","판고른","샤그라트"]

func go():
	var roster = JSON.parse_string(FileAccess.get_file_as_string("res://roster.json"))
	var bad = []
	var by = {}
	var seen = {}
	for id in roster:
		var u = roster[id]
		var plain = u.name.split("(")[0].strip_edges()
		if u.unique:
			if by.get(u.unique,plain)!=plain: bad.append("%s: %s / %s"%[u.unique,by[u.unique],plain])
			by[u.unique] = plain
		if seen.has(u.name) and id not in TWINS: bad.append("%s and %s are both %s"%[seen[u.name],id,u.name])
		seen[u.name] = id
	if roster.dain.name.split("(")[0]!=roster.dain_boar.name.split("(")[0]: bad.append("dain")
	var texts = 0
	for file in DirAccess.get_files_at("res://"):
		if file.get_extension() not in ["gd","json"]: continue
		var text = FileAccess.get_file_as_string("res://"+file)
		texts += 1
		for word in FORMER:
			# "a:b" looks for a wherever it is not part of b
			var pair = word.split(":")
			if pair.size()>1: text = text.replace(pair[1],"")
			if pair[0] in text: bad.append("%s in %s"%[pair[0],file])
	for line in bad: print(line)
	print("%s names: %d fighters, %d heroes, %d texts"%["FAIL" if bad else "PASS",roster.size(),by.size(),texts])
	assert(bad.is_empty())
	quit()
