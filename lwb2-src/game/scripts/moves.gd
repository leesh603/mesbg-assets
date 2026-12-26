class_name Moves
## Hand-keyed poses. Hands are given from the shoulder in arm lengths, feet from
## their rest spot in leg lengths, so one move fits every body size.
const FF := Figure.F
static var st := {}; static var an := {}
static func put(p: PackedFloat32Array, d: Dictionary) -> PackedFloat32Array:
	for k in d:
		var o: int = FF[k]; var v = d[k]
		if v is Array: for i in v.size(): p[o+i] = deg_to_rad(v[i]) if k in ["hipr","spine","chest","head","wr","wl","root"] or (k in ["fr","fl"] and i>2) else v[i]
		else: p[o] = v
	return p
static func blank() -> PackedFloat32Array:
	var p := PackedFloat32Array(); p.resize(Figure.N); p[FF.g2] = -9.0
	return put(p,{hr=[-.22,-.86,.12],hl=[.22,-.86,.12],pr=[-.55,-.35,-.75],pl=[.55,-.35,-.75],fr=[-.05,0,-.10,0,-28],fl=[.03,0,.13,0,12]})
static func group(k: String) -> String: return {soldier="spear",archer="bow",orcbow="bow",dwarf="axe",captain="sword",rider="lance",wolfrider="lance",orc="blade",troll="club",revenant="glaive"}[k]
static func stride(k: String) -> float: return {troll=.34,dwarf=.36,orc=.33}.get(k,.30)
const HUNCH := {orc=[14,10,-22],orcbow=[12,8,-18],wolfrider=[12,8,-18],troll=[14,14,-24],dwarf=[3,2,-4],revenant=[6,6,-8]}
static func stance(k: String) -> PackedFloat32Array:
	if st.has(k): return st[k]
	var p := blank(); var h: Array = HUNCH.get(k,[2,0,0])
	put(p,{hip=[0,-.025,0],hipr=[0,-14,0],spine=[h[0],4,0],chest=[h[1],4,0],head=[h[2],8,0]})
	match group(k):
		"spear": put(p,{hr=[-.30,-.60,.34],wr=[6,0,4],hl=[.10,-.50,.52],wl=[-4,24,0]})
		"bow": put(p,{hl=[.22,-.74,.40],wl=[22,-10,-14],hr=[-.20,-.84,.14],wr=[0,0,0]})
		"axe": put(p,{hr=[-.02,-.66,.50],wr=[8,0,34],g2=.40,pl=[.7,-.5,-.3]})
		"sword": put(p,{hr=[-.30,-.58,.48],wr=[34,-8,8],hl=[.34,-.66,.10],wl=[0,0,0],fr=[-.06,0,-.16,0,-34],fl=[.04,0,.17,0,8]})
		"lance": put(p,{hr=[-.34,-.62,.30],wr=[10,0,8],hl=[.16,-.52,.48],wl=[-4,22,0],hipr=[0,0,0]})
		"blade": put(p,{hip=[0,-.09,0],hr=[-.46,-.46,.42],wr=[16,-20,24],hl=[.16,-.48,.56],wl=[-6,22,0],fr=[-.10,0,-.16,0,-36],fl=[.08,0,.18,0,18]})
		"glaive": put(p,{hip=[0,-.07,0],hr=[-.26,-.44,.36],wr=[-10,0,40],g2=-.50,pl=[.8,-.5,-.3],fr=[-.10,0,-.20,0,-38],fl=[.07,0,.22,0,14]})
		"club": put(p,{hip=[0,-.09,0],hr=[-.30,-.80,.28],wr=[128,14,0],hl=[.32,-.86,.24],wl=[0,0,0],fr=[-.08,0,-.12,0,-30],fl=[.07,0,.15,0,22]})
	st[k] = p; return p
# clip: [time, ease, pose]; events: [time,name]
static func clip(k: String, a: String) -> Dictionary:
	var key := k+a; if an.has(key): return an[key]
	var g := group(k); var K := []; var E := []; var h: Array = HUNCH.get(k,[2,0,0]); var x: float = h[0]; var y: float = h[1]
	match a:
		"attack":
			match g:
				"spear":
					K=[[.26,"io",{hr=[-.52,-.10,-.30],wr=[84,6,0],hipr=[0,-34,0],chest=[-4,-16,0],hip=[0,-.05,-.07],hl=[.08,-.34,.60],head=[4,38,0]}],
					[.36,"in",{hr=[-.02,-.12,.92],wr=[90,0,0],hipr=[4,12,0],chest=[8,18,0],hip=[0,-.12,.20],hl=[.34,-.42,.34],fl=[.03,0,.40,0,4],head=[-8,-18,0]}],
					[.52,"out",{hr=[-.04,-.13,.94],wr=[91,0,0],hipr=[4,14,0],chest=[9,18,0],hip=[0,-.125,.21],hl=[.34,-.42,.34],fl=[.03,0,.40,0,4],head=[-8,-18,0]}],[.86,"io",{}]]; E=[[.36,"hit"]]
				"sword":
					K=[[.28,"io",{hr=[-.24,.52,-.12],wr=[-52,-24,-16],hipr=[0,-38,0],chest=[-8,-24,0],hip=[0,-.03,-.08],hl=[.30,-.30,.52],head=[6,44,0]}],
					[.38,"in",{hr=[.10,-.12,.82],wr=[74,24,0],hipr=[6,14,0],chest=[14,16,0],hip=[0,-.12,.18],hl=[.42,-.62,-.10],fl=[.03,0,.38,0,4],head=[-12,-18,0]}],
					[.48,"out",{hr=[.42,-.62,.52],wr=[118,52,0],hipr=[8,26,0],chest=[18,28,0],hip=[0,-.14,.20],hl=[.46,-.66,-.18],fl=[.03,0,.38,0,4],head=[-14,-36,0]}],
					[.60,"out",{hr=[.44,-.64,.50],wr=[122,54,0],hipr=[8,27,0],chest=[18,29,0],hip=[0,-.14,.20],hl=[.46,-.66,-.18],fl=[.03,0,.38,0,4],head=[-14,-36,0]}],[.94,"io",{}]]; E=[[.38,"hit"]]
				"blade":
					K=[[.24,"io",{hr=[-.62,.16,-.36],wr=[4,-70,-60],hipr=[0,-40,0],chest=[y-6,-30,0],hip=[0,-.06,-.06],hl=[.10,-.24,.66],head=[-16,56,0]}],
					[.34,"in",{hr=[-.06,-.06,.88],wr=[86,-6,70],hipr=[4,12,0],chest=[y+6,18,0],hip=[0,-.16,.18],hl=[.52,-.50,.06],fl=[.08,0,.40,0,10],head=[-24,-16,0]}],
					[.44,"out",{hr=[.56,-.20,.50],wr=[92,66,80],hipr=[6,28,0],chest=[y+8,34,0],hip=[0,-.17,.19],hl=[.58,-.50,-.08],fl=[.08,0,.40,0,10],head=[-26,-40,0]}],
					[.54,"out",{hr=[.58,-.22,.48],wr=[94,70,82],hipr=[6,29,0],chest=[y+8,35,0],hip=[0,-.17,.19],hl=[.58,-.50,-.08],fl=[.08,0,.40,0,10],head=[-26,-40,0]}],[.86,"io",{}]]; E=[[.34,"hit"]]
				"axe":
					K=[[.34,"io",{hr=[.02,.72,-.02],wr=[-66,0,-8],hipr=[-4,-14,0],spine=[-8,0,0],chest=[-10,-8,0],hip=[0,.0,-.10],head=[10,18,0],g2=-.36}],
					[.46,"in",{hr=[.24,-.16,.86],wr=[82,0,0],hipr=[10,4,0],spine=[16,0,0],chest=[16,4,0],hip=[0,-.16,.18],fl=[.03,0,.40,0,4],head=[-22,-4,0],g2=-.36}],
					[.52,"out",{hr=[.24,-.48,.70],wr=[112,0,0],hipr=[14,4,0],spine=[22,0,0],chest=[18,4,0],hip=[0,-.20,.20],fl=[.03,0,.40,0,4],head=[-30,-4,0],g2=-.36}],
					[.70,"out",{hr=[.24,-.50,.69],wr=[114,0,0],hipr=[14,4,0],spine=[22,0,0],chest=[18,4,0],hip=[0,-.20,.20],fl=[.03,0,.40,0,4],head=[-30,-4,0],g2=-.36}],[1.06,"io",{g2=.42}]]; E=[[.47,"hit"]]
				"club":
					K=[[.46,"io",{hr=[-.30,.62,-.30],wr=[-58,-20,-14],hipr=[-4,-30,0],spine=[2,-6,0],chest=[0,-26,0],hip=[0,-.02,-.10],hl=[.30,-.30,.62],head=[-14,50,0]}],
					[.60,"in",{hr=[.10,-.20,.88],wr=[84,8,0],hipr=[10,12,0],spine=[26,0,0],chest=[24,16,0],hip=[0,-.18,.18],hl=[.60,-.60,-.20],fl=[.07,0,.40,0,14],head=[-44,-16,0]}],
					[.68,"out",{hr=[.16,-.72,.62],wr=[116,8,0],hipr=[14,14,0],spine=[34,0,0],chest=[28,18,0],hip=[0,-.24,.20],hl=[.62,-.60,-.26],fl=[.07,0,.40,0,14],head=[-52,-18,0]}],
					[.92,"out",{hr=[.16,-.73,.61],wr=[118,8,0],hipr=[14,14,0],spine=[34,0,0],chest=[28,18,0],hip=[0,-.24,.20],hl=[.62,-.60,-.26],fl=[.07,0,.40,0,14],head=[-52,-18,0]}],[1.45,"io",{}]]; E=[[.62,"hit"]]
				"glaive":
					K=[[.36,"io",{hr=[-.50,.10,-.20],wr=[24,-60,56],hipr=[0,-44,0],spine=[-2,-8,0],chest=[-4,-28,0],hip=[0,-.05,-.10],head=[0,62,0],g2=-.50}],
					[.50,"in",{hr=[.10,-.24,.80],wr=[88,6,60],hipr=[4,10,0],spine=[12,4,0],chest=[14,16,0],hip=[0,-.15,.20],fl=[.05,0,.42,0,4],head=[-16,-20,0],g2=-.50}],
					[.62,"out",{hr=[.50,-.44,.46],wr=[96,64,80],hipr=[8,32,0],spine=[16,8,0],chest=[18,30,0],hip=[0,-.18,.22],fl=[.05,0,.42,0,4],head=[-20,-50,0],g2=-.50}],
					[.84,"out",{hr=[.52,-.46,.44],wr=[98,68,82],hipr=[8,33,0],spine=[16,8,0],chest=[18,31,0],hip=[0,-.18,.22],fl=[.05,0,.42,0,4],head=[-20,-52,0],g2=-.50}],[1.3,"io",{}]]; E=[[.50,"hit"]]
				"lance":
					K=[[.24,"io",{hr=[-.44,-.06,-.36],wr=[92,4,0],chest=[y-4,-30,0],spine=[x-4,-10,0],head=[h[2],38,0]}],[.36,"in",{hr=[-.06,-.24,.90],wr=[102,0,0],chest=[y+12,20,0],spine=[x+10,8,0],head=[h[2]-14,-26,0]}],[.50,"out",{hr=[-.06,-.26,.90],wr=[104,0,0],chest=[y+13,20,0],spine=[x+10,8,0],head=[h[2]-14,-26,0]}],[.85,"io",{}]]; E=[[.36,"hit"]]
				"bow":
					K=[[.22,"io",{hr=[-.40,-.20,.60],wr=[60,20,0],hl=[.30,-.40,.60],wl=[10,0,20],chest=[y+2,-6,0]}],[.32,"in",{hr=[.40,-.18,.72],wr=[90,40,0],hl=[.40,-.46,.40],wl=[10,0,30],chest=[y+6,26,0]}],[.48,"out",{hr=[.44,-.20,.68],wr=[90,46,0],hl=[.42,-.46,.36],wl=[10,0,30],chest=[y+6,28,0]}],[.75,"io",{}]]; E=[[.32,"hit"]]
		"shoot":
			var ch := -58.0
			K=[[.22,"io",{hr=[-.10,.50,-.42],wr=[0,0,0],hipr=[0,-30,0],chest=[y*.4,-20,0],spine=[x*.4,-8,0],head=[h[2]*.4,50,0],pr=[-1,.5,-.2]}],
			[.50,"io",{hl=[.44,.02,.84],wl=[0,0,4],hr=[.24,-.02,.80],wr=[90,0,0],hipr=[0,-40,0],spine=[x*.3,-12,0],chest=[y*.3,-24,0],head=[h[2]*.35,72,0],draw=1.0,pr=[-1,.1,-.3],pl=[.4,-1,-.2],fr=[-.08,0,-.16,0,-62]}],
			[.86,"out",{hl=[.72,.04,.66],wl=[0,0,3],hr=[.22,.06,.24],wr=[90,0,0],hipr=[0,-52,0],spine=[x*.3,-10,0],chest=[y*.3,-16,0],head=[h[2]*.35,76,0],draw=1.0,pr=[-1,.12,-.4],pl=[.4,-1,-.2],fr=[-.08,0,-.16,0,-70],fl=[.03,0,.15,0,-4]}],
			[1.04,"lin",{hl=[.72,.05,.66],wl=[0,0,3],hr=[.20,.06,.22],wr=[90,0,0],hipr=[0,-52,0],spine=[x*.3,-10,0],chest=[y*.3,-16,0],head=[h[2]*.35,76,0],draw=1.0,pr=[-1,.12,-.4],pl=[.4,-1,-.2],fr=[-.08,0,-.16,0,-70],fl=[.03,0,.15,0,-4]}],
			[1.09,"out",{hl=[.74,.02,.66],wl=[14,0,3],hr=[-.22,.10,.02],wr=[80,0,0],hipr=[0,-52,0],spine=[x*.3,-10,0],chest=[y*.3,-18,0],head=[h[2]*.35,76,0],pr=[-1,.12,-.4],pl=[.4,-1,-.2],fr=[-.08,0,-.16,0,-70],fl=[.03,0,.15,0,-4]}],
			[1.30,"out",{hl=[.72,-.02,.64],wl=[18,0,3],hr=[-.26,.06,.0],wr=[70,0,0],hipr=[0,-50,0],spine=[x*.3,-10,0],chest=[y*.3,-18,0],head=[h[2]*.35,74,0],pr=[-1,.12,-.4],pl=[.4,-1,-.2],fr=[-.08,0,-.16,0,-70],fl=[.03,0,.15,0,-4]}],[1.70,"io",{}]]; E=[[1.05,"loose"]]
		"block":
			var b := {hip=[0,-.12,-.08],hipr=[-2,8,0],spine=[x+4,0,0],chest=[y+6,6,0],head=[h[2]-6,-10,0]}
			match g:
				"spear","blade","lance": b.merge({hl=[.02,-.12,.66],wl=[-10,8,0]})
				"sword": b.merge({hr=[.10,.02,.62],wr=[10,20,70],hl=[.30,-.30,.40]})
				"glaive": b.merge({hr=[-.10,-.02,.64],wr=[0,0,66],g2=-.56})
				"axe": b.merge({hr=[.34,.02,.66],wr=[0,0,72],g2=.46})
				"club": b.merge({hr=[.06,.10,.62],wr=[10,0,76],hl=[.30,.0,.60]})
				"bow": b.merge({hl=[.0,-.05,.62],wl=[0,0,64],hr=[-.10,-.10,.50]})
			K=[[.10,"out",b],[.34,"out",b],[.62,"io",{}]]
		"hit":
			K=[[.07,"out",{hip=[0,-.08,-.14],hipr=[-10,-10,0],spine=[-10,0,6],chest=[-14,-14,8],head=[-18,10,8],fr=[-.05,0,-.34,0,-30]}],[.20,"out",{hip=[0,-.10,-.16],hipr=[-8,-10,0],spine=[-4,0,6],chest=[-6,-14,8],head=[10,6,6],fr=[-.05,0,-.34,0,-30]}],[.55,"io",{}]]
		"die":
			K=[[.10,"out",{hip=[0,-.06,-.12],hipr=[-10,-10,0],spine=[-14,0,0],chest=[-16,-10,0],head=[-24,0,0],hl=[.50,-.10,.40],hr=[-.50,-.20,.30]}],
			[.42,"in",{hip=[0,-.42,-.20],hipr=[-26,-10,4],spine=[4,0,0],chest=[6,0,6],head=[20,0,8],hl=[.60,.10,.40],hr=[-.70,.0,.20],wr=[70,-60,0],fl=[.08,.02,.30,-20,14],fr=[-.08,0,.10,0,-24]}],
			[.66,"in",{root=[-88,0,0],rooty=.13,hip=[0,-.10,.02],hipr=[0,0,0],spine=[-2,0,0],chest=[-4,0,0],head=[6,18,0],hl=[.86,.30,-.05],hr=[-.82,.10,-.05],wr=[4,0,60],wl=[-10,0,-50],fl=[.10,.10,.12,30,24],fr=[-.12,.02,.0,34,-26],g2=-9.0}],
			[.74,"out",{root=[-86,0,0],rooty=.15,hip=[0,-.08,.02],hipr=[2,0,0],spine=[2,0,0],chest=[0,0,0],head=[0,18,0],hl=[.86,.34,.0],hr=[-.82,.14,.0],wr=[6,0,60],wl=[-10,0,-50],fl=[.10,.14,.16,30,24],fr=[-.12,.04,.02,34,-26],g2=-9.0}],
			[.86,"io",{root=[-90,0,0],rooty=.12,hip=[0,-.10,.02],hipr=[0,0,0],spine=[-2,0,0],chest=[-4,0,0],head=[4,24,0],hl=[.88,.28,-.06],hr=[-.84,.08,-.06],wr=[4,0,60],wl=[-10,0,-50],fl=[.10,.10,.12,30,24],fr=[-.12,.02,.0,34,-26],g2=-9.0}]]
		"cheer":
			var u := {hr=[-.20,.84,.16],wr=[-6,0,-6],hip=[0,.0,0],spine=[-6,0,0],chest=[-6,0,0],head=[-14,0,0]}; var d := u.duplicate(); d.hr=[-.24,.56,.24]
			if g in ["axe","glaive"]: u.hr=[.10,.80,.20]; d.hr=[.16,.55,.35]; u.wr=[0,0,66]; d.wr=[0,0,66]; u.g2=.40; d.g2=.40
			if g=="bow": u.erase("hr"); d.erase("hr"); u.hl=[.20,.84,.16]; d.hl=[.24,.56,.24]; u.wl=[0,0,0]; d.wl=[0,0,0]; u.erase("wr"); d.erase("wr")
			K=[[.22,"out",u],[.42,"io",d],[.62,"out",u],[.82,"io",d],[1.02,"out",u],[1.5,"io",{}]]
	if a=="die" and g=="lance": K=[[.12,"out",{spine=[-10,0,0],chest=[-14,0,0],head=[-20,0,0]}],[.6,"in",{spine=[30,0,20],chest=[20,0,20],head=[20,0,20],hr=[-.4,-.8,.2],hl=[.4,-.8,.2]}]]
	var out := {k=[[0.0,"lin",stance(k)]],e=E,l=0.0}
	for q in K: out.k.append([q[0],q[1],put(stance(k).duplicate(),q[2])]); out.l = q[0]
	an[key] = out; return out
static func length(k: String, a: String) -> float: return 0.0 if a in ["idle","walk","ready"] else clip(k,a).l
static func events(k: String, a: String) -> Array: return clip(k,a).e
static func ease_(e: String, x: float) -> float:
	match e:
		"in": return x*x
		"out": return 1.0-(1.0-x)*(1.0-x)
		"io": return x*x*(3.0-2.0*x)
	return x
static func sample(f: Figure, a: String, t: float) -> PackedFloat32Array:
	var k := f.kind; var p: PackedFloat32Array
	if a in ["idle","ready","walk"]:
		p = stance(k).duplicate(); var b := sin(t*1.9+f.seed_)
		p[FF.hip+1] += b*.006; p[FF.chest] += b*.018; p[FF.head] -= b*.012; p[FF.hr+1] += b*.012; p[FF.hl+1] += b*.012; p[FF.head+1] += sin(t*.55+f.seed_*3.0)*.12; p[FF.hip] += sin(t*.7+f.seed_)*.010
		if a=="walk":
			var S := stride(k); var ph := fposmod(f.phase,1.0); var c := cos(ph*TAU); var heavy := 1.6 if k=="troll" else 1.0
			if f.rider_of: p[FF.spine] += .05; p[FF.chest] += sin(f.rider_of.phase*TAU*2.0)*.035; return p
			for s in 2:
				var o: int = FF.fr if s==0 else FF.fl; var q := fposmod(ph+.5*s,1.0); var side := -1.0 if s==0 else 1.0
				p[o] = side*(.02 if k!="troll" else .03); p[o+4] = side*deg_to_rad(9)
				if q < .5: var u := q/.5; p[o+2] = lerpf(S,-S,u); p[o+1] = maxf(0,(u-.72)/.28)*.05; p[o+3] = lerpf(-.28,0,minf(1,u*5.0)) + maxf(0,(u-.66)/.34)*.62
				else: var u := (q-.5)/.5; var e := u*u*(3.0-2.0*u); p[o+2] = lerpf(-S,S,e); p[o+1] = .05*(1.0-u)+sin(u*PI)*.135; p[o+3] = lerpf(.62,-.28,e)
			p[FF.hip+1] = p[FF.hip+1]-.035+cos(ph*TAU*2.0+PI)*.022*heavy; p[FF.hip] = -sin(ph*TAU)*.022*heavy; p[FF.hipr+1] = -c*.13; p[FF.hipr+2] = sin(ph*TAU)*.035*heavy; p[FF.hipr] = .05
			p[FF.chest+1] = c*.20*heavy; p[FF.chest] += .03; p[FF.chest+2] = -sin(ph*TAU)*.03*heavy; p[FF.head+1] = -c*.06
			var g := group(k); if g in ["sword","club"]: p[FF.hl+2] += c*.42; p[FF.hl+1] += absf(c)*.05; p[FF.hr+2] -= c*.10
			elif g=="bow": p[FF.hr+2] -= c*.40; p[FF.hl+2] += c*.10
			else: p[FF.hr+2] -= c*.08; p[FF.hl+2] += c*.05
		return p
	var cl := clip(k,a); var K: Array = cl.k; var n := K.size()
	if t >= K[n-1][0]: return (K[n-1][2] as PackedFloat32Array).duplicate()
	var i := 1
	while K[i][0] < t: i += 1
	var x := ease_(K[i][1],(t-K[i-1][0])/(K[i][0]-K[i-1][0])); var A: PackedFloat32Array = K[i-1][2]; var B: PackedFloat32Array = K[i][2]; p = A.duplicate()
	for j in Figure.N: p[j] = lerpf(A[j],B[j],x)
	if A[FF.g2] < -5.0 or B[FF.g2] < -5.0: p[FF.g2] = B[FF.g2]
	p[FF.draw] = B[FF.draw]
	return p
