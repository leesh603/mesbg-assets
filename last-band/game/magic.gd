extends RefCounted
# Magic: pick how many dice of Will to throw, beat the difficulty, then the target may throw his own Will against it.
const RULES = preload("res://rules.gd")
const PRICE = 2
# id -> [name, difficulty, range, aim, text]
const LIST = {
	"bind":["마비",3,6,"foe","다음 차례 이동만 2칸  ·  타격 불가"],
	"command":["명령",4,6,"foe","2칸 강제 이동"],
	"blast":["마력 폭발",5,6,"foe","2칸 밀침 · 넘어짐  ·  힘 5 타격"],
	"dart":["검은 화살",4,6,"foe","힘 9 타격"],
	"chill":["영혼 냉기",5,6,"foe","피해 1"],
	"flame":["화염구",4,6,"foe","힘 5 타격  ·  불길 생성"],
	"flood":["브루이넨의 분노",4,6,"foe","대상과 주변 적 힘 4 타격  ·  넘어짐"],
	"wrath":["자연의 분노",4,3,"self","주변 3칸 적 1칸 밀침  ·  넘어짐"],
	"light":["눈부신 빛",3,3,"self","주변 3칸 아군 피사격 명중 -2  ·  공포 면역"],
	"fury":["격노",3,3,"self","주변 3칸 아군 공포 면역  ·  피격 부상 -1"],
	"heal":["회복",3,6,"ally","상처 +1"],
	"will":["의지 강화",3,6,"ally","의지 +1"],
	"dread":["용기 흡수",2,6,"foe","용기 -D3"],
	"sap":["의지 고갈",3,6,"foe","의지 0"],
	"curse":["저주",3,6,"foe","운명 0"],
	"wither":["쇠약",3,6,"foe","힘 -1"],
	"banish":["추방",4,6,"foe","공포 유발 적 피해 1"]
}
const WRAITH = ["bind","command","dart","dread","sap"]
const BOOK = {
	"gandalf":["bind","command","blast","will"], "saruman":["bind","command","blast","dread"], "radagast":["bind","wrath","heal"], "galadriel":["bind","light","banish","heal"],
	"elrond":["flood","heal"], "arwen":["flood"], "cirdan":["light","will"], "gildor":["bind","light"], "celeborn":["bind"], "luthien":["bind","heal","light"], "melian":["bind","wrath","light"],
	"goldberry":["wrath","heal"], "malbeth":["fury"], "daeron":["bind"], "pallando":["bind","command","flame"], "alatar":["bind","command","flame"], "elf_seer":["light","wrath"],
	"witchking":WRAITH, "nazgul":WRAITH, "khamul":WRAITH, "dark_marshal":WRAITH, "shadow_lord":WRAITH, "betrayer":WRAITH, "tainted":["bind","command","dart","wither"], "undying":["bind","command","dart","sap"],
	"knight_of_umbar":WRAITH, "dwimmerlaik":["bind","command","curse","sap"], "forsaken":["bind","command","dart","curse"],
	"necromancer":["bind","command","chill","curse"], "annatar":["bind","command","sap"], "morgoth":["command","chill","curse"], "mouth_of_sauron":["bind","dread"], "barrow_wight":["bind"],
	"orc_shaman":["fury","bind"], "goblin_shaman":["fury","bind"], "troll_shaman":["fury","wither"], "haradrim_priest":["fury","sap"], "hasharin":["curse","dread"], "kardush":["flame","wither"],
	"muzgur":["fury","bind"], "dunlending_shaman":["fury","flame"], "glorfindel":["light"], "sauron":["command","chill","sap"]
}
var g

func ready(u):
	u.spells = []
	u.bound = 0 # cannot strike, one duel die
	u.standard = 0
	u.casts = 0
	var best = ""
	for key in BOOK:
		if (u.id==key or u.id.begins_with(key+"_") or u.id.begins_with(key) and key in ["witchking","nazgul"]) and key.length()>best.length():
			best = key
	if best and u.will>0 and u.id!="sauron_wolf":
		u.spells = BOOK[best]

func can(u): return u.spells and u.will>0 and u.casts==0 and g.ap>=PRICE and not g.valor.engaged(u)

func why(u):
	return "사용 완료" if u.casts else ("의지 부족" if u.will<1 else ("행동점 부족" if g.ap<PRICE else "교전 중"))

func cells(u,id):
	var out = {}
	var e = LIST[id]
	if e[3]=="self":
		out[u.cell] = true
		return out
	for v in g.units:
		if v.hp<=0 or RULES.distance(v.cell,u.cell)>e[2] or not g.land.sight(u.cell,v.cell):
			continue
		if e[3]=="ally":
			if v.evil==u.evil and (id=="will" and v.hero and v!=u or id=="heal" and v.hp<v.w):
				out[v.cell] = true
		elif v.evil!=u.evil:
			if id=="banish" and not "terror" in v.traits or id=="sap" and v.will<1 or id=="curse" and v.t<1 or id=="bind" and v.bound or id in ["blast","command"] and (g.arts.firm(v) or v.mm>=60):
				continue
			out[v.cell] = true
	return out

func success(id,n): return 1-pow((LIST[id][1]-1)/6.0,n)

# The spell must beat its difficulty and then the target's best die of Will.
func odds(id,n,v):
	var w = ward(v,g.current) if v else 0
	var p = 0.0
	if g.current.focus:
		return pow(5/6.0,w)
	for k in range(LIST[id][1],7):
		p += RULES.odds_of(n,k)*(pow((k-1)/6.0,w) if w else 1.0)
	return p

# Where a command leads: into a pit or fire when one is near, otherwise toward the caster.
func march(u,v):
	var best = 0
	var top = -INF
	for k in 6:
		var t = g.arts.throw(v,k,2)
		var end = t[0].back() if t[0] else v.cell
		var worth = {"fall":30,"fire":18,"drop":14,"hit":4}.get(t[1],0)-RULES.distance(end,u.cell)*.5+t[0].size()
		if worth>top:
			top = worth
			best = k
	return best

func outlook(u,id,v):
	if id=="command":
		return g.arts.throw(v,march(u,v),2)
	if id=="blast":
		return g.arts.throw(v,g.arts.way(u.cell,v.cell),2)
	return []

# Dice an enemy will throw against a spell.
func ward(v,by=null):
	var bonus = int(v.shielded)+g.profile.sum("resist",v)
	return maxi(0,mini(int(v.will),2 if v.will>=4 else 1)+bonus-(g.profile.sum("guile",by) if by else 0))

func cast(u,id,c,n):
	var e = LIST[id]
	var v = g.occupant(c)
	n = clampi(n,1,int(u.will))
	g.profile.pay_will(u,n)
	u.casts += 1
	if "feats" in g: g.feats.add(u,"cast")
	g.ap -= PRICE
	g.memo = []
	g.phase = "art"
	g.elapsed = 0
	g.route = []
	g.arts.over = false
	g.arts.at = g.pos(c)
	if v and v!=u:
		u.facing = 1 if g.pos(c).x>g.pos(u.cell).x else -1
	u.order_at = g.clock
	var roll = 6 if u.focus else RULES.best_roll(n)
	var need = e[1]
	if not u.focus:
		g.dice.cast(u,RULES.thrown,need,"시전",roll>=need or roll+1==need and u.m>0 and (u.evil or g.hands_off(u)))
	u.focus = 0
	# A wizard short by a point reaches for Might.
	if roll<need and u.m>0 and need-roll==1 and (u.evil or g.hands_off(u)):
		g.profile.pay(u,1)
		roll += 1
		g.say(u,"권능",g.GOLD)
	var line = "%s   %s   시전 %d / %d+"%[u.name,e[0],roll,need]
	g.clear_picks()
	if roll<need:
		g.foley.skill("spell_fail",-6)
		g.say(u,e[0]+" 실패",g.PALE)
		note(line+"   실패")
		return false
	if v and v.evil!=u.evil:
		var w = ward(v,u)
		if w:
			var own = mini(int(v.will),mini(w,2 if v.will>=4 else 1))
			var answer = RULES.best_roll(w)
			g.dice.cast(v,RULES.thrown,roll,"저항",answer>=roll)
			v.will -= own
			if answer>=roll:
				if answer==6 and own>0:
					v.will += 1
				g.foley.skill("spell_resist")
				g.say(v,"저항",g.BLUE)
				g.glow.at_unit(g.glow.WARD,v)
				note(line+"   저항 %d"%answer)
				return false
	g.foley.skill("spell_"+id)
	g.glow.sign_cue = {at=g.clock,key=id,point=g.pos(c)-Vector2(0,36)}
	note(line)
	g.say(u,e[0],g.BLUE)
	land(u,id,v)
	return true

func note(text):
	g.history.push_front(text)
	g.history = g.history.slice(0,10)

func land(u,id,v):
	var F = g.glow
	match id:
		"bind":
			v.bound = 1
			v.brace = false
			F.at_unit(F.SNARE,v,1.1)
			g.say(v,"마비",g.RED)
		"command":
			F.at_unit(F.DREAD,v)
			g.say(v,"명령",g.RED)
			g.arts.push(v,u,march(u,v),2)
		"blast":
			F.at_unit(F.BOLT,v,1.5)
			F.flash(Color("bfe6ff"),.22)
			shake(8)
			var k = g.arts.way(u.cell,v.cell)
			g.supplies.strike(v,u,5)
			if v.hp>0 and g.arts.push(v,u,k,2) and not v.fell:
				g.topple(v,true)
		"dart":
			F.at_unit(F.VENOM,v,1.1)
			shake(4)
			g.supplies.strike(v,u,9)
		"chill":
			F.at_unit(F.DREAD,v,1.3)
			g.hurt(v,u,1)
		"flame":
			F.at_unit(F.BLAST,v,1.4)
			shake(6)
			g.supplies.strike(v,u,5)
			if v.cell not in g.land.hills and v.cell not in g.land.woods:
				g.land.fires[v.cell] = true
		"flood":
			F.at_unit(F.BOLT,v,1.2)
			F.flash(Color("9fd8ff"),.25)
			shake(9)
			for w in g.units.filter(func(w):return w.hp>0 and w.evil!=u.evil and RULES.distance(w.cell,v.cell)<2):
				F.at_unit(F.FLARE,w)
				g.supplies.strike(w,u,4)
				g.topple(w)
		"wrath":
			F.at_unit(F.QUAKE,u,2.6)
			shake(9)
			for w in g.valor.foes(u,3):
				if w.hp>0 and w.mm<60 and g.arts.push(w,u,g.arts.way(u.cell,w.cell),1) and not w.fell:
					g.topple(w,true)
		"light","fury":
			for w in g.circle(u,3):
				g.valor.lend(u,w,"calm",1)
				if id=="light":
					g.valor.lend(u,w,"veil",1)
				else:
					g.valor.lend(u,w,"tough",1)
				F.at_unit(F.BLESS if id=="light" else F.MIGHT,w)
			if id=="light":
				F.flash(Color("fffbe0"),.35)
		"heal":
			v.hp = mini(int(v.w),v.hp+1)
			F.at_unit(F.HEAL,v)
			g.say(v,"+1",g.GREEN)
			g.sound(preload("res://heal.wav"),-10)
		"will":
			v.will += 1
			F.at_unit(F.BLESS,v)
			g.say(v,"의지 +1",g.GREEN)
		"dread":
			var n = randi_range(1,3)
			v.courage = maxi(1,v.courage-n)
			F.at_unit(F.DREAD,v)
			g.say(v,"용기 -%d"%n,g.RED)
		"sap":
			v.will = 0
			F.at_unit(F.DREAD,v)
			g.say(v,"의지 0",g.RED)
		"curse":
			v.t = 0
			F.at_unit(F.DREAD,v)
			g.say(v,"운명 0",g.RED)
		"wither":
			v.s = maxi(1,v.s-1)
			F.at_unit(F.VENOM,v)
			g.say(v,"힘 -1",g.RED)
		"banish":
			F.at_unit(F.BOLT,v,1.3)
			g.hurt(v,u,1)

func shake(n):
	if g.run.state.get("shake",true):
		g.shake = n
		g.kick = Vector2.DOWN

# The computer's choice, or nothing.
func think(u):
	if not u.spells or not can(u) or u.hooks.has("fade") and u.will<=3 or randf()<.15:
		return false
	var pick = []
	var top = 2.2
	for id in u.spells:
		for c in cells(u,id):
			var v = g.occupant(c)
			var rank = 1.7 if v.hero or v.leader else 1.0
			var hold = pow(.62,ward(v)) if v.evil!=u.evil else 1.0
			var worth = 0.0
			match id:
				"bind": worth = (1.5+v.f*.45+v.a)*rank*(1.0 if v.hero or v.mm>=50 else .45)
				"command","blast":
					var t = outlook(u,id,v)
					worth = {"fall":12.0 if g.arts.dies(v) else 8.0,"hit":3.0,"drop":4.5,"fire":3.5}.get(t[1],.6)*rank+(2.4*rank if id=="blast" else 0.0)
				"dart": worth = 4.2*rank*(1.5 if v.hp<=1 else 1.0)
				"chill": worth = 5.0*rank*(1.5 if v.hp<=1 else 1.0)
				"flame": worth = 3.4*rank*(1.4 if v.hp<=1 else 1.0)
				"banish": worth = 5.5*rank
				"flood": worth = 2.6*g.units.filter(func(w):return w.hp>0 and w.evil!=u.evil and RULES.distance(w.cell,v.cell)<2).size()
				"wrath": worth = 2.3*g.valor.foes(u,3).size()
				"light": worth = 1.1*g.circle(u,3).size()*int(g.units.filter(func(w):return w.hp>0 and w.evil!=u.evil and w.bow).size()>=3)
				"fury": worth = .9*g.circle(u,3).size()
				"heal": worth = 4.5*rank
				"will": worth = 1.0
				"dread": worth = 1.4*rank*int(v.courage>3 and v.hero)
				"sap": worth = 3.0 if v.will>=3 else 1.0
				"curse": worth = 3.0 if v.t>=2 else 1.0
				"wither": worth = 1.8*rank*int(v.hero)
			if not u.evil and v.evil and g.run.order(u)=="free" and is_same(v,g.run.aims.priority()) and not g.run.lords.sealed(v):
				worth *= 1.6
			worth *= success(id,2 if u.will>=4 else 1)*hold
			if worth>top:
				top = worth
				pick = [id,c]
	if not pick:
		return false
	if g.deeds.taste(u,"channel")>0 and u.m>=g.deeds.spare(u)+g.deeds.cost(u) and g.deeds.can(u,"channel"):
		g.deeds.perform(u,"channel")
	cast(u,pick[0],pick[1],2 if u.will>=4 else 1)
	return true
