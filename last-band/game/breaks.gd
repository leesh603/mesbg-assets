extends RefCounted
# Where a text that needs more than one line is broken: after a sentence, a clause or a phrase, never between words
# that belong together (온 마을, 발을 맞춘다, 길이 없다), and without leaving one short word alone on a line.
# All longer texts go through rows().
const ROOM = 100.0 # what an empty line would cost; the gaps below are weighed against it
const CUT = 12.0 # from here on a gap parts words that belong together
const STOPS = ".?!…"
const PAUSES = ",;:"
const QUOTES = "\"'”’)」』"

# Words that only point at the next one.
const LEAN = ["온","언","빈","긴","먼","큰","흰","찬","센","한","두","세","네","첫","몇","그","이","저","새","옛","맨","각","매","전","총","약","단","내","제","네","더","덜","안","못","잘","꼭","딱","참","막","또","다","가장","모든","온갖","어느","어떤","무슨","여러","다른","아무","오랜","작은","서너","두어","스무","열두","아홉","여덟","일곱","여섯","다섯","하룻","매우","너무","아주","바로","다시","결코","겨우","거의","서로","끝내","다음","이번","인접","주변"]
# Endings of a word that describes the next one. 은/는 alone mark the topic, so these are spelt out.
const DESCRIBE = ["있는","없는","하는","되는","지는","가는","오는","나는","치는","보는","리는","르는","키는","우는","기는","이는","히는","추는","꾸는","주는","두는","서는","사는","아는","모르는","먹는","잡는","찾는","듣는","묻는","받는","앉는","걷는","남는","뜨는","쓰는","타는","트는","여는","부는","던","같은","많은","높은","깊은","낮은","젊은","늙은","붉은","검은","맑은","밝은","좁은","넓은","얇은","굵은","짧은","작은","좋은","싫은","얕은","묵은","닫은","죽은","찾은","받은","남은","잃은","놓은","앉은","묻은","얻은","심은","숨은","먹은","잡은","씻은","입은","벗은","웃은","찍은","적은","굳은","얼어붙은","낡은","옅은","짙은","뜯은","맞은","박은","꽂은","덮은","엎은","섞은","볶은"]
# Nouns with the same last consonant as a describing word.
const NOUNS = ["아군","마을","겨울","가을","하늘","거울","화살","비늘","노인","주인","인간","군인","왕관","칼","활","물","불","말","달","별","돌","길","술","굴","뿔","바늘","그늘","방울","이빨","눈물","계단","안개","시간","순간","원정","병사들","사람들","아이들","자들","이들","들"]
# Particles and endings after which a phrase is complete enough to part from the next.
const CLAUSE = ["고","며","면","니","서","도","만","데","나","자","듯","든","려","라","야","까","요"]
const TOPIC = ["은","는"]
const PLACE = ["에서","에게","으로","까지","부터","처럼","보다","마다","께서","한테","로서","로써","만큼","대로","에는","에도","로는","로도","에서는","까지는","부터는","에게는","한테는","인지는"]
const LOOSE = ["이","가","과","와","에","로","께"]
const OBJECT = ["을","를"]
# Words that mean nothing without the one before: 것, 수, 때 ..., with whatever particle follows.
const BOUND = ["시","것","거","게","걸","수","때","줄","뿐","채","적","듯","중","척","만큼","대로","뒤","후","동안","사이","위","아래","안","앞","옆","속","밖","곁","밑","끝","너머","쪽","곳","자","자리","전"]
const TAILS = ["","이","가","은","는","을","를","에","에서","에는","에도","로","으로","도","만","의","과","와","까지","부터","마다","처럼","이다","다","뿐","째","씩","라","이라","인","이며","보다","조차"]
const HELP = ["있","없","않","못","싶","한다","했다","하고","하며","하면","하는","하지","하자","할","해","된","될","됐","되어","되었","되는","되지","되고","보인","보였","준다","주었","줬","버리","버린","버렸","말았","말자","말고","둔다","두었","간다","온다","왔","갔","난다","낸다","모른","같","아니","돌아","나오","다닌","나간"]

static var kept = {}

static func bare(word):
	while word and word[-1] in QUOTES+STOPS+PAUSES:
		word = word.left(-1)
	while word and word[0] in "\"'“‘(「『":
		word = word.substr(1)
	return word

static func ends(word,list): return list.any(func(e):return word.ends_with(e))

# The last consonant of a syllable: 0 none, 4 ㄴ, 8 ㄹ.
static func coda(word):
	var c = word.unicode_at(word.length()-1)-0xAC00 if word else -1
	return c%28 if c>=0 and c<11172 else -1

static func leans_back(word):
	var w = bare(word)
	return BOUND.any(func(e):return w.begins_with(e) and w.substr(e.length()) in TAILS)

# What it costs to end a line with word a and begin the next with b: below zero is a good place.
static func gap(a,b):
	var last = a.rstrip(QUOTES)
	if not last: return 10.0
	if last[-1] in STOPS: return -34.0
	if last[-1] in PAUSES: return -20.0
	if a in ["/","·","→","—","-","+"]: return 14.0
	if b in ["/","·","→","—","-","+"] or b[0]=="(": return 4.0
	var w = bare(a)
	var next = bare(b)
	var shut = b.rstrip(QUOTES)[-1] in STOPS if b.rstrip(QUOTES) else false
	if w.is_valid_int() or w in LEAN: return 34.0
	if next and next[0]>="0" and next[0]<="9" or b.length()>1 and b[0] in "+-": return 30.0 # 상처 1, 힘 +1
	if leans_back(b): return 30.0
	var cost = 12.0 # two nouns side by side
	if (w.ends_with("의") or ends(w,DESCRIBE)) and not ends(w,PLACE) and w!="이는": return 28.0
	if HELP.any(func(e):return next.begins_with(e)) and (shut or next.length()<4) and (ends(w,CLAUSE+LOOSE+OBJECT+["다","지","게","어","아","은","는"]) or coda(w)==8):
		return 24.0
	if ends(w,OBJECT): cost = 9.0
	elif ends(w,PLACE): cost = 1.0
	elif ends(w,TOPIC): cost = -3.0
	elif ends(w,CLAUSE): cost = -10.0
	elif ends(w,LOOSE): cost = 2.0
	elif coda(w) in [4,8] and w.length()>1 and not ends(w,NOUNS): return 26.0 # 차가운, 지킬, 사라진
	# The verb that closes a sentence wants something in front of it.
	return cost+(14.0 if shut else 0.0)

# The lines of a text, none wider than asked. A list ("a  ·  b") is broken between its items where they fit, rather
# there than at the narrow dot inside one ("a · b"). `most` is the number of lines there is room for: a list gives up
# whole items before it runs over, and a text takes one more if that heals a cut phrase
# or lets every line end with a sentence or a comma. Without it a text takes no more lines than filling each one to the edge would.
static func rows(text,width,size,font,most=0,joint=" · "):
	var key = [str(text),width,size,font,most,joint]
	if kept.has(key): return kept[key]
	var span = func(t):return font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var words = []
	var price = [] # of a break after each word
	var glue = [] # what stands between it and the next when there is none
	var line = ""
	var whole = 1 # lines with every item kept together
	var tight = 1 # lines filled to the edge
	var full = ""
	for item in str(text).replace("  ·  "," · \n").split(" · "):
		var wide_dot = item.begins_with("\n")
		item = item.trim_prefix("\n")
		var fits = span.call(item)<=width
		var parts = item.split(" ",false)
		var seen = 0
		for i in parts.size():
			if i: glue[-1] = " ".repeat(item.find(parts[i],seen)-seen) # a name and what it brings stand two apart
			seen = item.find(parts[i],seen)+parts[i].length()
			if i==0 and words:
				price[-1] = -24.0 if wide_dot else 6.0
				glue[-1] = joint if wide_dot else " · "
			words.append(parts[i])
			price.append(gap(parts[i],parts[i+1])+(40.0 if fits else 0.0) if i+1<parts.size() else 0.0)
			glue.append(" ")
			var mark = "" if words.size()<2 else glue[-2]
			if full and span.call(full+mark+parts[i])>width:
				tight += 1
				full = parts[i]
			else: full += mark+parts[i]
			if not fits or i==0:
				var piece = item if fits else parts[i]
				if line and span.call(line+mark+piece)>width:
					whole += 1
					line = piece
				else: line += mark+piece
	var n = words.size()
	if n==0: return [""]
	var need = whole if most==0 or whole<=most else maxi(tight,most)
	var limit = mini(most,need+1) if need>1 and need<most else need
	# best[k][j]: the cheapest way to set the first j words in k lines, and where its last line begins.
	var best = [{0:[0.0,-1]}]
	for k in limit:
		var row = {}
		for from in best[k]:
			var run = ""
			for to in range(from,n):
				run += ("" if to==from else glue[to-1])+words[to]
				var wide = span.call(run)
				if wide>width and to>from: break
				var left = maxf(0,1-wide/float(width))
				var cost = best[k][from][0]+ROOM*left*left+(price[to] if to+1<n else 0.0)
				# One short word by itself, unless it is a sentence of its own.
				if to==from and n>1 and wide<width*.3 and not (from>0 and price[from-1]<=-30): cost += 30
				if not row.has(to+1) or cost<row[to+1][0]: row[to+1] = [cost,from]
		best.append(row)
	var at = need
	for k in range(1,need):
		if best[k].has(n) and best[k][n][0]<best[at][n][0]: at = k
	var cuts = starts(best,at,n)
	if limit>need:
		var more = starts(best,limit,n)
		var worst = func(list):return list.map(func(c):return price[c-1]).max()
		if worst.call(cuts)>=CUT and worst.call(more)<10 or worst.call(cuts)>-10 and worst.call(more)<=-20: cuts = more
	var out = []
	cuts.append(n)
	var from = 0
	for to in cuts:
		var run = ""
		for i in range(from,to): run += ("" if i==from else glue[i-1])+words[i]
		out.append(run)
		from = to
	if kept.size()>900: kept.clear()
	kept[key] = out
	return out

# The words the second and later of k lines begin with.
static func starts(best,k,n):
	var out = []
	while k>1 and best[k].has(n):
		n = best[k][n][1]
		out.push_front(n)
		k -= 1
	return out
