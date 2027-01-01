extends RefCounted
# The eleven poses are whole drawings in 480x360 cells. Register the rider
# to the saddle in source pixels, independent of camera or animation speed.
# Stay low with the feet planted. The upright drawing is the lift-off
# and alert pose. Map both sword embers and the rider through the same cel.
const REST = 4
static func stance(frame):
	return REST if frame==0 else (0 if frame==4 else frame)

const FIELD = .58
const DUEL = .86
const HOOD_FIELD = .65
const HOOD_DUEL = .76
const HIPS = [
	Vector2(263,182),Vector2(286,163),Vector2(264,217),Vector2(241,183),
	Vector2(272,239),Vector2(244,173),Vector2(263,176),Vector2(254,167),
	Vector2(232,186),Vector2(269,237),Vector2(258,169)
]
# Each bridle path runs from the top edge down past the reins, stirrup,
# saddlecloth and near wing and back to the top edge. Outside it every
# vertex keeps its original position, including the saddle chain.
const PATHS = [
	[398,0, 395,90, 324,140, 307,164, 304,194, 284,201, 256,224, 250,194, 229,192, 208,181, 196,163, 193,133, 234,96, 250,0],
	[402,0, 396,137, 314,174, 299,178, 279,183, 252,184, 245,175, 223,158, 208,137, 208,121, 239,114, 257,101, 273,75, 292,64, 339,0],
	[467,0, 467,197, 390,209, 330,229, 290,226, 262,242, 244,234, 214,226, 186,208, 172,199, 130,181, 84,154, 88,0],
	[375,0, 349,119, 300,169, 290,190, 260,199, 243,208, 222,206, 191,201, 172,188, 150,162, 146,122, 168,0],
	[429,0, 419,227, 354,238, 310,251, 290,254, 264,263, 252,240, 225,229, 200,217, 160,179, 115,153, 87,0],
	[317,0, 307,89, 297,138, 300,175, 282,186, 260,211, 252,194, 222,185, 202,170, 185,133, 149,101, 65,27, 62,0],
	[465,0, 462,285, 419,275, 375,251, 326,227, 304,214, 266,212, 245,221, 237,202, 218,198, 202,181, 179,152, 159,100, 122,58, 109,40, 103,0],
	[397,0, 398,133, 319,171, 291,174, 269,184, 246,177, 223,183, 196,194, 158,207, 116,207, 103,0],
	[310,0, 291,68, 275,117, 272,143, 291,181, 287,191, 252,209, 220,207, 188,195, 180,164, 170,118, 159,0],
	[425,0, 416,273, 399,296, 369,295, 323,283, 300,280, 261,296, 248,264, 222,257, 199,249, 151,235, 104,222, 92,0],
	[403,0, 393,142, 339,155, 302,163, 290,175, 259,181, 245,178, 222,174, 192,164, 146,158, 99,141, 86,0]
]
static var meshes = {}
const BLEND = [
	[99,96,95,80,68,55,67,60,50,61,56,55,64,99],
	[99,96,80,65,65,55,52,52,60,59,65,92,83,83,55],
	[99,99,98,83,72,85,68,50,52,49,52,80,99],
	[99,95,82,75,66,62,58,48,59,59,88,99],
	[99,99,99,94,79,72,53,59,62,52,68,99],
	[99,98,94,68,68,60,66,60,60,66,83,88,99],
	[99,99,99,99,94,80,66,70,68,50,48,57,59,62,83,99],
	[99,98,88,70,68,65,59,52,68,81,99],
	[99,96,91,84,86,61,57,56,66,77,90,99],
	[99,99,98,94,91,82,69,68,59,56,55,73,99],
	[99,97,95,93,80,65,58,58,52,53,79,99]
]

static func rider(frame,p,scale):
	return HIPS[frame].lerp(p,scale)

# Hooded riders have their own saddle, sword and wing landmarks.
# Each row gives the hip pivot, outer boundary and inner blend percentages.
const WRAITH = [
	[Vector2(261,227),[310,128, 370,137, 309,218, 302,227, 285,245, 261,257, 230,249, 218,227, 224,203, 221,178, 230,152, 252,137],[79,99,96,81,64,52,57,48,61,55,73,89]],
	[Vector2(256,165),[285,70, 333,90, 355,108, 287,154, 273,165, 257,183, 227,188, 211,159, 211,131, 211,112, 231,95, 241,78],[87,99,99,99,80,58,54,61,65,60,74,93]],
	[Vector2(261,249),[323,163, 382,189, 384,209, 315,250, 282,270, 248,283, 228,259, 221,236, 194,211, 199,185, 234,182, 265,172],[88,99,99,94,57,54,47,55,48,52,69,90]],
	[Vector2(248,221),[293,132, 336,143, 360,153, 291,216, 275,235, 237,252, 215,229, 184,226, 158,207, 183,181, 219,160, 236,131],[90,99,99,96,62,48,56,59,53,57,61,78]],
	[Vector2(265,222),[312,150, 366,179, 312,228, 300,246, 262,269, 264,235, 234,224, 190,219, 186,141, 214,121],[99,99,96,65,53,40,70,65,68,99]],
	[Vector2(276,212),[367,40, 369,89, 316,162, 311,209, 294,230, 269,251, 237,244, 256,216, 224,197, 209,178, 215,143, 225,112, 229,50],[99,99,95,65,63,54,62,69,65,79,56,78,99]],
	[Vector2(279,204),[354,130, 376,199, 376,276, 366,275, 359,274, 334,258, 320,246, 306,246, 274,272, 239,280, 252,247, 225,228, 221,202, 186,164, 191,106],[99,99,99,99,99,99,99,76,58,53,64,65,66,78,99]],
	[Vector2(239,151),[339,56, 332,109, 286,153, 266,169, 238,190, 210,195, 223,160, 172,173, 133,136, 147,88, 178,34],[99,99,93,68,51,64,60,62,69,78,99]],
	[Vector2(218,172),[281,30, 262,96, 254,140, 273,163, 249,173, 232,216, 197,192, 177,172, 173,136, 192,87, 208,36],[99,99,70,73,55,59,54,67,67,99,99]],
	[Vector2(277,260),[368,196, 397,303, 308,289, 281,289, 263,272, 227,257, 178,235, 192,187],[99,99,91,65,58,67,62,99]],
	[Vector2(231,162),[313,59, 327,88, 274,157, 265,171, 239,184, 212,191, 191,175, 217,152, 196,122, 186,100, 200,52],[99,99,95,75,62,54,58,62,48,61,99]],
]

static func mesh(frame,scale,hood=false):
	var key = Vector3i(frame,roundi(scale*100),int(hood))
	if meshes.has(key):return meshes[key]
	var path = WRAITH[frame][1] if hood else PATHS[frame]
	var anchor = WRAITH[frame][0] if hood else HIPS[frame]
	var blend = WRAITH[frame][2] if hood else BLEND[frame]
	var border = PackedVector2Array()
	var inside = PackedVector2Array()
	var points = PackedVector2Array()
	var coords = PackedVector2Array()
	var tri = PackedInt32Array()
	var base = Vector2(frame%4,floori(frame/4.0))*Vector2(480,360)
	var count = path.size()>>1
	for j in count:
		var p = Vector2(path[j*2],path[j*2+1])
		border.append(p)
		inside.append(anchor.lerp(p,blend[j]*.01))
	# Fixed ring, including the corners of the atlas cell.
	border.append_array(PackedVector2Array([Vector2.ZERO,Vector2(0,360),Vector2(480,360),Vector2(480,0)]))
	points.append_array(border)
	coords.append_array(border)
	tri.append_array(Geometry2D.triangulate_polygon(border))
	if hood:
		# Close the top of the hood without dragging the far wing into the saddle.
		tri.append_array(PackedInt32Array([count,count-1,0,count,0,count+3]))
	var offset = points.size()
	for j in count:
		points.append(anchor.lerp(inside[j],scale))
		coords.append(inside[j])
		var k = (j+1)%count
		tri.append_array(PackedInt32Array([j,k,k+offset,j,k+offset,j+offset]))
	for idx in Geometry2D.triangulate_polygon(inside):
		tri.append(offset+idx)
	for j in points.size():
		points[j] = points[j]/3-Vector2(80,114)
		coords[j] = (base+coords[j])/Vector2(1920,1080)
	meshes[key] = [tri,points,coords]
	return meshes[key]

# The back hem lies behind the near wing. Define the seams in the posed
# cell so rider scale cannot pull a spike out of the cloth at the wing joint.
const CLOTH_ORIGIN = Vector2(70,70)
const HEMS = {
	0:[129,37, 168,23, 180,57, 159,70, 134,80, 121,75],
	4:[32,71, 201,71, 201,134, 183,135, 154,147, 128,143, 104,148, 78,155, 32,161],
	5:[-5,11, 100,16, 109,54, 71,54, 43,62, -5,64],
	6:[0,4, 210,12, 210,81, 170,83, 124,73, 87,61, 48,48, 27,42, 0,44]
}
const CLOSE_HEMS = {
	0:[129,37, 166,20, 173,49, 148,66, 121,74],
	4:[32,71, 200,71, 199,117, 176,118, 140,138, 109,146, 78,155, 32,161],
	5:[-5,11, 90,16, 100,45, 76,50, 43,62, -5,64],
	6:[0,4, 214,10, 214,61, 155,64, 98,59, 48,48, 27,42, 0,44]
}
# Tips underneath the raised wing in the two vertical poses.
const UNDER = {
	0:[64,165, 97,143, 118,138, 102,155, 112,154, 89,187, 61,193],
	1:[36,112, 53,109, 64,114, 60,126, 54,138, 33,149]
}
# The unarmoured saddle sits lower. Its hood and reins are fixed in the
# atlas, with only the free edge of the cloak exposed between wing and tail.
# Keys are original cells, before the standing/crouching swap.
const HOOD_HEMS = {
	0:[88,141, 103,141, 114,135, 135,136, 155,144, 163,150, 145,163, 133,178, 114,188, 87,190],
	1:[88,85, 98,74, 111,70, 134,74, 148,83, 122,100, 108,110, 88,112],
	2:[79,161, 94,154, 106,155, 124,166, 117,169, 91,175, 78,180],
	3:[81,131, 102,130, 114,125, 141,129, 154,134, 141,146, 120,153, 94,158, 81,156],
	4:[115,85, 192,85, 192,123, 178,131, 161,143, 144,148, 119,149],
	5:[141,73, 178,72, 182,97, 191,112, 166,121, 150,119, 141,116],
	6:[122,77, 213,77, 212,115, 185,127, 161,133, 149,121, 122,111],
	7:[53,16, 164,16, 159,46, 136,60, 124,76, 108,87, 90,103, 53,100],
	8:[102,59, 117,52, 131,68, 121,80, 102,89],
	9:[101,149, 218,141, 212,163, 194,173, 172,179, 126,179, 112,181],
	10:[97,95, 108,90, 122,85, 142,91, 133,99, 119,106, 97,110]
}
const HOOD_CLOSE_HEMS = {
	4:[115,84, 192,84, 192,116, 178,124, 161,140, 144,148, 119,149],
	5:[141,73, 175,72, 179,95, 188,108, 166,121, 150,119, 141,116],
	6:[122,77, 213,77, 212,109, 185,120, 161,130, 149,119, 122,111],
	7:[53,10, 164,10, 159,41, 136,55, 124,73, 108,87, 90,103, 53,100],
	9:[101,149, 218,141, 212,160, 194,170, 172,179, 126,179, 112,181]
}
# Tuck the loose sections behind the far wing on the upstroke. On
# recovery the bottom fold settles on the saddle just above the tail.
const HOOD_FOLDS = {
	0:[[104,179, 124,165, 132,175, 171,146, 19],[99,160, 122,150, 146,171, 171,146, 15],[125,146, 139,134, 149,155, 167,145, 12]],
	1:[[99,99, 116,79, 128,94, 154,79, 18],[106,80, 123,70, 133,88, 151,81, 14]],
	2:[[84,174, 99,155, 109,164, 133,166, 15],[100,157, 111,155, 120,161, 129,166, 9]],
	3:[[99,155, 124,149, 130,153, 164,126, 19],[87,131, 111,128, 146,151, 166,126, 17],[117,127, 136,120, 142,135, 164,125, 11]],
	4:[[135,149, 151,139, 171,146, 194,125, 17],[130,142, 150,121, 171,144, 196,124, 13],[152,128, 168,121, 176,129, 197,121, 10]],
	5:[[141,116, 162,116, 171,126, 197,105, 18],[150,99, 164,99, 170,112, 191,106, 15],[160,92, 171,92, 178,103, 187,104, 8]],
	6:[[145,129, 169,111, 188,137, 219,114, 20],[126,111, 159,104, 181,129, 218,114, 15],[171,107, 183,101, 197,116, 218,112, 12]],
	7:[[98,89, 121,80, 123,69, 165,49, 18],[65,74, 103,69, 118,81, 164,48, 20],[75,48, 106,63, 119,66, 167,47, 15],[121,49, 132,48, 143,58, 168,45, 12]],
	8:[[102,84, 113,73, 125,86, 138,70, 17],[101,68, 113,61, 125,77, 135,69, 12]],
	9:[[129,180, 156,168, 188,187, 215,164, 13],[164,173, 180,163, 200,174, 216,163, 11]],
	10:[[100,105, 116,87, 129,103, 151,87, 14],[111,91, 120,83, 135,96, 149,86, 10]]
}
const HOOD_CLOSE_FOLDS = {
	4:[[130,149, 152,134, 168,146, 195,120, 19],[126,136, 145,117, 166,141, 195,119, 16],[147,121, 164,116, 179,124, 197,114, 11]],
	5:[[141,116, 162,114, 171,122, 196,101, 20],[150,96, 164,96, 170,109, 191,101, 17],[159,88, 171,87, 177,100, 188,101, 9]],
	6:[[145,128, 169,110, 193,133, 219,109, 21],[124,110, 159,100, 187,125, 217,109, 17],[168,103, 181,97, 196,113, 220,108, 12]],
	7:[[98,89, 121,80, 123,64, 165,45, 18],[64,74, 101,67, 118,79, 164,43, 21],[73,44, 106,58, 119,62, 167,42, 17],[117,43, 132,44, 146,51, 167,39, 14]],
	9:[[129,180, 156,168, 187,185, 216,161, 14],[160,170, 180,160, 200,171, 216,160, 11]]
}
const HOOD_WOOL = [Color("020003"),Color("0c060c"),Color("190f16"),Color("271b25"),Color("30232e"),Color("483847"),Color("564251")]

static var draped = {}

static func drape(frame,scale,hood=false):
	var close = scale==(HOOD_DUEL if hood else DUEL)
	var key=Vector3i(frame,int(close),int(hood))
	if draped.has(key):return draped[key]
	var data=mesh(frame,scale,hood)
	var outlines=[]
	if hood:
		outlines=[HOOD_CLOSE_HEMS.get(frame,HOOD_HEMS[frame]) if close else HOOD_HEMS[frame]]
	else:
		outlines=[(CLOSE_HEMS if close else HEMS).get(frame,[]),UNDER.get(frame,[])]
	var cuts=[]
	for line in outlines:
		if not line:continue
		var cut=PackedVector2Array()
		for k in range(0,line.size(),2):cut.append(CLOTH_ORIGIN+Vector2(line[k],line[k+1]))
		cuts.append(cut)
	if not cuts:return data
	var indices=PackedInt32Array()
	var vertices=PackedVector2Array()
	var uv=PackedVector2Array()
	for i in range(0,data[0].size(),3):
		var src=PackedVector2Array()
		var dst=PackedVector2Array()
		for j in 3:
			var ix=data[0][i+j]
			src.append(data[2][ix])
			dst.append((data[1][ix]+Vector2(80,114))*3)
		var local=Transform2D(dst[1]-dst[0],dst[2]-dst[0],dst[0])
		var sample=Transform2D(src[1]-src[0],src[2]-src[0],src[0])*local.affine_inverse()
		var parts=[dst]
		for cut in cuts:
			var visible=[]
			for part in parts:visible.append_array(Geometry2D.clip_polygons(part,cut))
			parts=visible
		for part in parts:
			var offset=vertices.size()
			for n in Geometry2D.triangulate_polygon(part):indices.append(offset+n)
			for p in part:
				vertices.append(p/3-Vector2(80,114))
				uv.append(sample*p)
	draped[key]=[indices,vertices,uv]
	return draped[key]

# Curves are keyed from the free tip back to the shoulder. Depth in the
# last column includes the fabric that disappears behind the wing bone.
const FOLDS = {
	0:[[121,80, 144,72, 153,77, 183,64, 22],[132,66, 157,68, 164,51, 183,67, 11]],
	4:[[86,155, 135,130, 142,163, 201,135, 17],[114,142, 144,128, 158,151, 198,135, 12],[144,139, 169,137, 183,126, 202,136, 8]],
	5:[[16,64, 41,48, 70,68, 108,58, 15],[37,50, 58,42, 82,64, 105,57, 10]],
	6:[[51,50, 87,40, 117,89, 203,85, 19],[83,44, 116,43, 144,89, 200,82, 15],[132,61, 161,60, 175,77, 203,83, 11]]
}
const CLOSE_FOLDS = {
	0:[[121,74, 142,60, 157,73, 175,52, 23],[132,58, 154,57, 162,45, 175,51, 12]],
	4:[[83,154, 129,125, 144,154, 195,115, 22],[109,135, 142,115, 151,139, 198,115, 16],[141,121, 166,115, 176,110, 199,117, 9]],
	5:[[16,63, 46,50, 62,58, 104,54, 17],[34,49, 58,41, 72,55, 98,50, 11]],
	6:[[54,51, 98,36, 140,84, 211,63, 22],[73,32, 121,31, 152,77, 212,62, 18],[118,30, 158,35, 161,62, 214,61, 13]]
}
# Same ink, plum shadows and pale ridges as the folds beside the gorget.
const WOOL = [Color("070208"),Color("161017"),Color("211a22"),Color("2b252f"),Color("3f3640"),Color("4e434e"),Color("635257")]
const PHASES = 16
static var hems = {}

static func fabric(frame,close,beat,hood=false):
	var key=Vector4i(frame,int(close),beat,int(hood))
	if hems.has(key):return hems[key]
	var folds
	if hood:
		folds=HOOD_CLOSE_FOLDS.get(frame,HOOD_FOLDS[frame]) if close else HOOD_FOLDS[frame]
	else:
		folds=(CLOSE_FOLDS if close else FOLDS)[frame]
	var palette=HOOD_WOOL if hood else WOOL
	var phase=TAU*beat/PHASES
	var pixels=Image.create_empty(224,208,false,Image.FORMAT_RGBA8)
	for n in folds.size():
		var f=folds[n]
		var start=Vector2(f[0],f[1])
		var end=Vector2(f[6],f[7])
		var count=f[6]-f[0]
		var wind=1.5 if frame==REST else 3.25
		if hood and frame in [0,1,2,8,10]:wind=1.7
		if frame==9:wind=.7
		for x in range(f[0],f[6]+1):
			var t=float(x-f[0])/count
			var p=start.bezier_interpolate(Vector2(f[2],f[3]),Vector2(f[4],f[5]),end,t)
			var wave=phase+t*5.1+.58*n
			var y=p.y+wind*pow(1-t,1.4)*(sin(wave)+.28*sin(2*wave))
			var width=1+roundi(f[8]*pow(maxf(0,sin(PI*t)),.68))
			if hood:
				# Keep the cloth broad towards the collar. Stagger the worn
				# tips and carry a shallow ripple across adjacent folds.
				var ripple=sin(9*t+n*1.8)
				var fullness=clampf(1.36*sin(PI*pow(t,1.25)),0,1)
				width=1+roundi(f[8]*pow(fullness,.56)*(1.12+.10*ripple))
				y+=minf(2.6,count*.04)*ripple*(1-t)
			var crest=roundi(y-width*.45)
			var ridge=.28+.11*sin(t*6+n)
			var light=.54*cos(t*9+2*n)+.38*sin(x*.26)
			for j in width:
				var d=float(j)/width
				var edge=minf(d,1-d)
				var tooth=.32*sin(x*2.4+j*7.3)+.28*cos(x*.67-j*2.5)
				var value=roundi(2.7+2.3*exp(-36*(d-ridge)*(d-ridge))-1.6*d+tooth+light)
				var shade=0 if j==0 or j==width-1 else clampi(value,1,6)
				if edge<.12 and shade>1:shade-=1
				pixels.set_pixel(x,crest+j,palette[shade])
	# The atlas mesh draws the armoured shoulder and near wing over this strip.
	var area=pixels.get_used_rect()
	var offset=(CLOTH_ORIGIN+Vector2(area.position))/3-Vector2(80,114)
	hems[key]=[ImageTexture.create_from_image(pixels.get_region(area)),Rect2(offset,Vector2(area.size)/3)]
	return hems[key]

static func draw(on,texture,frame,scale,tint,hood=false,clock=0.0):
	if frame in (HOOD_FOLDS if hood else FOLDS):
		var beat=floori(clock*(7.0 if frame==REST else 12.0))%PHASES
		var hem=fabric(frame,scale==(HOOD_DUEL if hood else DUEL),beat,hood)
		on.draw_texture_rect(hem[0],hem[1],false,tint)
	var data = drape(frame,scale,hood)
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(),data[0],data[1],
		PackedColorArray([tint]),data[2],PackedInt32Array(),PackedFloat32Array(),texture.get_rid())
