extends RefCounted
# Only the great cries of a battle are English, in the Ringbearer letters. Every other short name is Korean,
# in the letters of letters.py.
# The font only has letters and figures, so a text is taken over only when every part of it has a word here.
const WORDS = {"승리":"Victory","패배":"Defeat","전투 시작":"Battle"}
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
		# The letters have no sign for plus or minus: "결투 +1" stays Korean.
		if tail.trim_suffix("금").strip_edges().is_valid_int() and not tail[0] in ["+","-"]:
			return WORDS[head]+" "+tail.trim_suffix("금").strip_edges()+("g" if tail.ends_with("금") else "")
		if tail.begins_with("×"):
			return WORDS[head]+" x"+tail.substr(1)
	return ""
