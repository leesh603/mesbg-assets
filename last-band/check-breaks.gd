extends SceneTree
# Every longer text at the width and size it is shown in: nothing lost, nothing too wide, no more lines than there is
# room for, no phrase cut in two and no short word left alone. -- list prints how each one is set.
const B = preload("res://breaks.gd")
var listing = "list" in OS.get_cmdline_user_args()
var bad = []
var count = 0
var broken = 0
var F
func _initialize(): call_deferred("go")

func plain(v): return str(v).replace("·"," ").split(" ",false)

# `list` marks effects, whose items are names and figures: there only the items themselves are held together.
func look(v,width,size,room,most=0,list=false):
	if not v: return
	var rows = B.rows(v,width,size,F,most)
	count += 1
	if plain(" ".join(rows))!=plain(v): bad.append("lost  %s"%v)
	if rows.size()>room: bad.append("%d lines  %s"%[rows.size(),v])
	for row in rows:
		if F.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width: bad.append("wide  %s"%row)
	if rows.size()<2: return
	broken += 1
	if listing: print(" / ".join(rows))
	if list: return
	for i in rows.size()-1:
		if B.gap(rows[i].split(" ")[-1],rows[i+1].split(" ")[0])>=B.CUT: bad.append("cut  %s / %s"%[rows[i],rows[i+1]])
	if not " " in rows[-1]: bad.append("alone  %s / %s"%[rows[-2],rows[-1]])

func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_process(false)
	var r = g.run; r.file = "user://breaks.json"; r.fresh(); F = g.hud.FONT
	# ---- the rule itself, on a width of so many letters
	var wide = func(t): return F.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+1
	assert(B.rows("짧은 글.",900,20,F)==["짧은 글."] and B.rows("",100,20,F)==[""])
	assert(B.rows("불 속에 들어갔다 나오면, 온 마을이 반긴다.",wide.call("불 속에 들어갔다 나오면, 온"),20,F)==["불 속에 들어갔다 나오면,","온 마을이 반긴다."])
	assert(B.rows("멀리 말한다. 맞을수록 군대가 발을 맞춘다.",wide.call("멀리 말한다. 맞을수록 군대가 발을"),20,F)==["멀리 말한다.","맞을수록 군대가 발을 맞춘다."])
	assert(B.rows("주변 1칸 아군 상처 1 회복",wide.call("주변 1칸 아군 상처 1"),20,F)==["주변 1칸 아군","상처 1 회복"])
	assert(B.rows("방어 +2  ·  밀림 · 넘어짐 무시",wide.call("밀림 · 넘어짐 무시"),20,F)==["방어 +2","밀림 · 넘어짐 무시"])
	assert(B.rows("충전  처치 2",900,20,F)==["충전  처치 2"]) # a name stands two spaces off
	assert(B.rows("one two three",1,20,F)==["one","two","three"])
	# ---- everything the game tells, in the places of road.gd, annals.gd and camp.gd
	var T = r.stories
	var acts = T.THIRD.values()
	for id in T.LIST:
		for part in T.LIST[id].parts:
			look(part.text,692,20,2)
			acts.append_array(part.acts)
	for act in acts:
		for key in ["t","x"]:
			look(act.get(key,""),692,21,2)
			look(act.get(key,""),416,18,2,2)
	for e in r.journey.TALES.LIST: look(e[1],692,20,2)
	for q in T.RIDDLES+T.TROLL+T.DOOR: look(q[0],692,25,3,3)
	for id in g.hud.menu.FABLES.OF: look(g.hud.menu.FABLES.OF[id],540,21,4,4)
	# ---- lists of effects
	for id in r.company.GEAR:
		look(r.company.effect(id),254,18,3,3,true)
		look(r.company.effect(id),428,19,2,2,true)
	for id in g.supplies.ITEMS: look(g.supplies.ITEMS[id][4],184,19,2,2,true)
	for id in g.deeds.LIST: look(g.deeds.LIST[id][1],310,18,2,2,true)
	for id in g.arts.LIST: look(g.arts.LIST[id][5],262,18,2,2,true)
	for id in r.data.relics: look(r.effect(id),304,18,3,3,true)
	for line in bad: print(line)
	print(("FAIL" if bad else "PASS")+" breaks: %d texts, %d on more than one line, %d faults"%[count,broken,bad.size()])
	assert(listing or bad.is_empty())
	quit()
