extends RefCounted

# Attachment points in a 160 x 140 window starting at (100,40) on the
# 320 x 240 rider. Both atlases and every horse colour share this registration.
const ORIGIN = Vector2(100,40)
const SIZE = Vector2(320,240)
const IDS = ["theoden","gondor_knight","theodred","boromir_mounted","erkenbrand_mounted",
	"isildur_mounted","earnur_mounted","arvedui_mounted","thrydan_mounted","hera_mounted"]

var canvas: CanvasItem
var strip: Texture2D
var frame_origins: Array[Vector2]
var cell: Vector2
var colors: PackedColorArray

func draw(g, on, art, f, tint, detail=null):
	var id = g.SHOWCASE[art]
	if id not in IDS:
		return
	canvas = on
	strip = detail if detail != null else g.sheet(art)
	if strip == null or strip.get_width()<SIZE.x/2:
		canvas = null
		strip = null
		return
	cell = SIZE if detail != null else SIZE/2
	frame_origins.clear()
	for i in 8:
		frame_origins.append(Vector2(i*SIZE.x,0) if detail != null else g.region(art,i).position)
	colors = PackedColorArray([tint])
	match id:
		"theoden": king(f)
		"gondor_knight": knight(f)
		"theodred": prince(f)
		"boromir_mounted": captain(f)
		"erkenbrand_mounted": marshal(f)
		"isildur_mounted","earnur_mounted","arvedui_mounted": high_kings(id,f)
		"thrydan_mounted","hera_mounted": axes(id,f)
	canvas = null
	strip = null

# Clip a rigid part from the rider's own animation. Keep all layers in the
# current pose transform, including recoil, facing, tint and the foot pivot.
func part(frame, points, pivot, target, scale=Vector2.ONE, angle=0.0):
	var screen = PackedVector2Array()
	var uv = PackedVector2Array()
	var tex_size = strip.get_size()
	for p in points:
		var v = target + ((p-pivot)*scale).rotated(angle)
		screen.append((v+ORIGIN)*.5-Vector2(80,114))
		uv.append((frame_origins[frame]+(p+ORIGIN)*cell/SIZE)/tex_size)
	canvas.draw_polygon(screen,colors,uv,strip)

func panel(frame, xy, x, y, sx=1.0, sy=1.0, angle=0.0):
	var points = PackedVector2Array()
	for i in range(0,xy.size(),2):
		points.append(Vector2(xy[i],xy[i+1]))
	part(frame,points,points[0],Vector2(x,y),Vector2(sx,sy),angle)

func shield(frame, cx, cy, rx, ry, x, y, w, h, angle=0.0, tilt=0.0):
	var points = PackedVector2Array()
	var origin = Vector2(cx,cy)
	for i in 28:
		points.append(origin+(Vector2.from_angle(i*TAU/28)*Vector2(rx,ry)).rotated(tilt))
	part(frame,points,origin,Vector2(x,y),Vector2(float(w)/rx,float(h)/ry),angle-tilt)

# The far hand moves with the reins. Restore the revealed mail from the
# raised-sword pose. The thrust passes in front of the top of the shield.
const KING_HAND = [[86,57],[91,60],[102,68],[73,55],[84,79],[94,58],[103,67],[75,73],[60,63],[82,88]]
func king(f):
	if f==5:
		return
	var at = KING_HAND[f]
	var chest = [[49,32],[55,35],[73,52],[40,31],[51,53],[68,36],[81,47],[32,48],[30,41],[48,63]][f]
	panel(5,[50,40,62,39,67,41,66,61,57,64,45,60,47,49],chest[0],chest[1],1.57,1.54)
	if f==2:
		panel(0,[64,80,76,79,83,86,82,100,72,105,66,96],71,82,1.12,1.0)
	if f in [0,1,4,7,9]:
		var arm = {0:[31,36],1:[41,40],4:[35,55],7:[32,47],9:[48,62]}[f]
		panel(0,[31,36,46,34,48,42,43,48,40,61,43,70,35,75,27,66,28,50],arm[0],arm[1])
	shield(0,69,53,20.5,22,at[0],at[1],17,22,[-.08,.02,.15,-.18,.16,0,.07,.06,-.18,.25][f])
	if f==7:
		panel(6,[69,53,83,61,97,74,106,77,99,94,91,92,78,82,69,73],36,60)
	if f==2:
		panel(2,[68,37,100,34,104,48,67,51],68,37)
	if f==6:
		panel(6,[78,68,94,77,102,80,98,91,90,92,77,82],78,68)

# In the lance extension the shield used to cover the rider's entire thigh.
# Keep the knee planted at the stirrup and carry the shield under the wrist.
func knight(f):
	if f!=2:
		return
	panel(5,[41,44,65,50,64,76,83,94,78,128,45,128,46,103,28,97,32,76],49,50,1.0,1.0)
	panel(0,[69,43,88,27,95,39,96,60,91,88,77,70,71,56],79,56,1.13,.96,.18)
	panel(2,[56,53,69,54,105,60,106,69,85,69,63,63],56,53)

# A shield on the off arm must not jump to the outside of the sword
# shoulder during the single extended frame. Use the rider's own mantle.
func high_kings(id,f):
	if id=="isildur_mounted" and f==2:
		panel(6,[1,75,30,67,46,58,31,84,13,90,5,86],19,58,.96,1.58)
		panel(5,[17,60,34,45,51,50,56,66,49,71,32,90,9,94],34,60,1.12,1.03)
		panel(5,[42,45,57,44,62,63,65,72,44,81,31,89,40,68],56,48,1.11,1.12)
		panel(2,[23,43,47,31,62,29,75,35,69,45,49,41,24,53],23,43)
		panel(0,[53,46,74,29,83,37,85,61,81,94,69,82,58,64],86,57,1.02,.94,.12)
		panel(2,[79,40,109,40,122,36,128,48,99,53,82,54],79,40)
	if id=="earnur_mounted":
		if f==2:
			panel(5,[26,60,42,48,60,52,63,67,50,78,31,88,19,88],28,70,1.12,1.2)
			panel(5,[26,60,42,48,60,52,63,67,50,78,31,88,19,88],29,58,1.08,1.17)
			panel(5,[47,48,62,53,65,65,61,74,33,85,41,66],59,56,.96,1.08)
		if f in [2,4]:
			if f==2:
				panel(2,[26,54,53,41,68,42,62,48,44,55,26,67],26,54)
			var at = [84,62] if f==2 else [83,81]
			panel(0,[54,46,72,30,85,46,85,68,73,91,58,77],at[0],at[1],.94,.89,.09)
			if f==2:
				panel(2,[72,48,117,45,119,58,76,61],72,48)
			else:
				panel(4,[42,88,101,88,113,92,102,97,43,97],42,88)
	if id=="arvedui_mounted" and f==2:
		# Only the upper edge shows behind the white mane.
		panel(0,[87,41,104,24,118,35,119,53,107,58,95,67,88,62],84,58,.91,.84,.07)
		panel(2,[74,49,118,49,118,62,75,64],74,49)

func axes(id,f):
	if id=="thrydan_mounted" and f==2:
		panel(0,[89,26,92,13,99,6,110,6,119,15,123,32,121,47,99,53,92,45],87,44,.94,.81,.1)
		panel(2,[79,33,126,33,127,47,79,51],79,33)
	if id=="hera_mounted" and f==4:
		panel(1,[78,52,81,42,89,36,99,38,105,47,106,60,97,66,87,76,81,72],86,74,.86,.78,.15)

func prince(f):
	# Theodred: uncover the sword arm that was behind the horse device.
	var hands = [[79,52],[85,58],[92,62],[70,45],[91,68],[79,48],[91,68],[75,55],[55,48],[93,93]]
	var center = [[52,47],[67,54],[59,57],[31,40],[64,62],[72,48],[51,62],[75,55],[46,47],[93,93]][f]
	var x = center[0]
	var y = center[1]
	if f in [0,1,2,3,4,6]:
		panel(5,[11,55,34,42,43,57,34,79,11,79,6,67],x-21,y-11,1.22,1.0)
		if f==6:
			panel(5,[11,55,34,42,43,57,34,79,11,79,6,67],x-16,y-9,1.42,1.12)
		panel(5,[39,34,53,31,52,61,51,74,33,83,24,79,33,60],x-1,y-24,1.8,1.03)
		if f==1:
			panel(1,[23,71,31,57,43,57,42,71,34,79],23,71)
		if f==6:
			panel(7,[40,37,50,34,59,39,55,47,49,54,58,65,51,72,39,63,33,55,34,45],67,44,1.08,1.04,-.49)
		if f in [0,1,3,4]:
			var shoulder = {0:[42,32],1:[44,32],3:[19,28],4:[51,47]}[f]
			panel(7,[40,37,50,34,59,39,55,47,49,54,58,65,51,72,39,63,33,55,34,45],shoulder[0],shoulder[1],1.1,1.1,.42 if f==1 else 0.0)
	var at = hands[f]
	if f in [0,1,2,3,4,6]:
		shield(0,52,47,22,26,at[0],at[1],17,24,.08 if f in [2,4,6] else -.05)
	if f==2:
		panel(2,[70,33,114,29,119,42,75,48],70,33)
	if f==4:
		panel(4,[66,71,81,70,109,76,109,84,68,84],66,71)
	if f==6:
		panel(6,[78,60,116,74,122,79,122,91,109,91,81,75],78,60)
	if f in [0,3]:
		var x0 = 46 if f==0 else 22
		panel(0,[45,70,57,63,62,72,50,81,42,78],x0,69 if f==0 else 61)

# During the crouch and the fall the shield had been painted over both
# arms. Keep the sword on the near side even when the rider doubles over.
func captain(f):
	var old = [[28,78],[36,78],[53,77],[39,70],[77,85],[54,84],[56,90],[30,82],[45,71],[63,116]][f]
	var knee = [[64,92],[77,96],[74,95],[70,77],[85,104],[70,102],[77,108],[70,92],[66,87],[80,128]][f]
	var x = old[0]
	var y = old[1]
	# Sash under a round shield slung from the rear of the saddle.
	# Free up the near arm for the sword, never move it to the other side.
	if f in [0,1,7]:
		return
	var offset = {2:[37,79],3:[24,78],4:[56,87],5:[40,85],6:[39,90],8:[32,78],9:[44,117]}[f]
	# The flat lining sits underneath the textured outer folds.
	var lining = PackedVector2Array()
	for i in 28:
		var radius = Vector2(34,37) if f==4 else Vector2(29,32)
		var p = Vector2(x,y)+(Vector2.from_angle(i*TAU/28)*radius).rotated(.28)
		lining.append((p+ORIGIN)*.5-Vector2(80,114))
	canvas.draw_colored_polygon(lining,Color("171727")*colors[0])
	if f!=9:
		panel(1,[66,81,76,83,85,97,75,117,71,130,60,133,55,125,63,101,57,98],knee[0]-10,knee[1]-13)
	panel(0,[53,27,74,28,79,60,71,74,51,71,51,59,58,44],x-5,y-24,1.25,1.11)
	panel(6,[4,56,20,51,42,41,27,51,16,58,4,59],x-27,y-17,1.13,1.14)
	shield(5,54,84,22.5,25,offset[0],offset[1],20,25,.25)
	if f==4:
		var grip = [79,90]
		var swing = -.59
		panel(0,[45,26,54,30,55,40,50,51,52,65,59,75,49,81,41,68,40,61,36,45,31,43,34,33],grip[0]-2,grip[1]-42)
		panel(0,[48,70,57,65,62,71,70,80,92,112,57,85,49,84],grip[0],grip[1],1,1,swing)
	if f in [3,6,9]:
		var wrist = {3:[63,63],6:[84,89],9:[90,127]}[f]
		var shoulder = {3:[16,23],6:[54,46],9:[63,75]}[f]
		panel(0,[37,30,47,27,53,30,55,42,49,54,39,52,33,41],shoulder[0],shoulder[1],1.09,1.06)
		var start = Vector2(shoulder[0]+5,shoulder[1]+18)
		var delta = Vector2(wrist[0],wrist[1])-start
		panel(2,[76,48,80,44,98,43,108,42,108,51,94,53,78,54],start.x,start.y,delta.length()/33,1.26,delta.angle())
		panel(7,[63,62,67,63,71,69,66,75,58,73,56,68],wrist[0]-3,wrist[1]-7)
	if f==2:
		panel(2,[44,46,64,43,111,39,116,52,79,55,59,52],44,46)

func marshal(f):
	# The shield was outside the sword elbow, hiding the hand entirely.
	var old = [[38,59],[49,67],[58,71],[14,52],[47,81],[43,61],[49,78],[45,70],[31,46],[50,94]][f]
	var hand = [[81,55],[88,60],[93,69],[61,49],[82,74],[87,57],[94,76],[84,62],[61,50],[83,97]][f]
	var x = old[0]
	var y = old[1]
	shield(1,15,65,9,9,x,y,25,28,.41)
	panel(1,[0,53,28,43,41,39,27,54,19,76,0,83],x-26,y-14,1.15,1.1)
	panel(5,[65,37,75,37,79,50,70,71,64,70,67,49],x-1,y-23,2.1,1.41)
	shield(0,38,59,23,28,hand[0],hand[1],19,26,.38,.36)
	if f==2:
		panel(2,[66,39,124,33,126,48,80,55],66,39)
	elif f in [0,1,3,4,6,7,9]:
		# Bring the hilt to the original blade.
		var grip = {0:[49,78],1:[59,85],3:[34,65],4:[58,88],6:[72,92],7:[59,78],9:[73,107]}[f]
		var elbow = Vector2(grip[0]-21,grip[1]-12)
		var delta = elbow-Vector2(x-3,y-19)
		panel(2,[89,46,90,40,107,40,108,52,92,54],x-3,y-19,delta.length()/16,1.25,delta.angle())
		shield(0,72,89,7,7,x-3,y-18,10,9,-.66)
		panel(2,[111,46,108,53,96,53,89,51,89,41,103,40,112,42],grip[0],grip[1],1.19,1.19,.55)
		shield(0,72,89,6,6,elbow.x,elbow.y,7,7)
		if f!=9:
			var blade = {0:[49,83],1:[55,89],3:[41,69],4:[57,93],6:[74,94],7:[59,83]}[f]
			panel(f,[blade[0]-4,blade[1]-3,blade[0]+9,blade[1]-10,blade[0]+14,blade[1]+2,blade[0]+44,blade[1]+26,blade[0]+37,blade[1]+31,blade[0]+2,blade[1]+7],blade[0]-4,blade[1]-3)
