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

static func mesh(frame,scale):
	var key = Vector2i(frame,int(scale*100))
	if meshes.has(key):return meshes[key]
	var path = PATHS[frame]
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
		inside.append(rider(frame,p,BLEND[frame][j]*.01))
	# Fixed ring, including the corners of the atlas cell.
	border.append_array(PackedVector2Array([Vector2.ZERO,Vector2(0,360),Vector2(480,360),Vector2(480,0)]))
	points.append_array(border)
	coords.append_array(border)
	tri.append_array(Geometry2D.triangulate_polygon(border))
	var offset = points.size()
	for j in count:
		points.append(rider(frame,inside[j],scale))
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

# Back edge of the cloak in the unscaled saddle drawing. Keep the short
# folds over the shoulder, tuck the lower strips behind the near wing.
# Each path bounds the fabric hidden by the fold, in 480 x 360 coordinates.
const TUCKS = [
	[[214,105, 248,94, 246,108, 227,117, 233,116, 211,136, 224,132, 202,157, 212,153, 201,174, 196,155, 196,130],
	 [140,230, 161,208, 195,207, 175,221, 189,216, 171,238, 190,232, 161,271, 135,265]],
	[[0,178, 117,178, 140,180, 148,186, 135,194, 147,194, 126,213, 0,208]],
	[[84,91, 238,90, 236,158, 199,163, 214,167, 163,182, 184,183, 163,187, 129,174, 84,170]],
	[[145,110, 190,118, 186,149, 164,165, 179,161, 156,187, 145,172]],
	[[61,115, 256,110, 255,165, 224,177, 237,178, 190,193, 211,193, 171,219, 148,225, 86,229]],
	[[46,67, 135,72, 152,103, 149,110, 162,110, 134,123, 144,125, 119,134, 71,130]],
	[[46,54, 242,38, 230,101, 198,109, 214,111, 166,124, 185,126, 165,133, 130,115, 95,106, 55,118]],
	[[93,83, 222,79, 223,122, 193,138, 204,137, 167,168, 185,161, 159,194, 134,203, 100,205]],
	[[165,137, 192,126, 199,139, 181,153, 192,152, 171,173, 160,157]],
	[[128,168, 246,179, 243,205, 217,215, 228,216, 184,238, 167,239, 126,229]],
	[[117,95, 227,87, 224,126, 196,141, 207,139, 170,165, 156,159, 125,151]]
]
static var draped = {}

# Clip only the cape portion of the cached saddle rig. Interpolate each new
# vertex within its original triangle to leave the armour and wing registered.
static func drape(frame,scale):
	var key=Vector2i(frame,int(scale*100))
	if draped.has(key):return draped[key]
	var data=mesh(frame,scale)
	var size=Vector2(1920,1080)
	var origin=Vector2(frame%4,floori(frame/4.))*Vector2(480,360)
	var cuts=[]
	for line in TUCKS[frame]:
		var cut=PackedVector2Array()
		for k in range(0,line.size(),2):cut.append(Vector2(line[k],line[k+1]))
		cuts.append(cut)
	var indices=PackedInt32Array()
	var vertices=PackedVector2Array()
	var uv=PackedVector2Array()
	for i in range(0,data[0].size(),3):
		var src=PackedVector2Array()
		var dst=PackedVector2Array()
		for j in 3:
			var ix=data[0][i+j]
			src.append(data[2][ix]*size-origin)
			dst.append(data[1][ix])
		var local=Transform2D(src[1]-src[0],src[2]-src[0],src[0])
		var pose=Transform2D(dst[1]-dst[0],dst[2]-dst[0],dst[0])*local.affine_inverse()
		var parts=[src]
		for cut in cuts:
			var visible=[]
			for part in parts:visible.append_array(Geometry2D.clip_polygons(part,cut))
			parts=visible
		for part in parts:
			var offset=vertices.size()
			for n in Geometry2D.triangulate_polygon(part):indices.append(offset+n)
			for p in part:
				vertices.append(pose*p)
				uv.append((origin+p)/size)
	draped[key]=[indices,vertices,uv]
	return draped[key]

static func draw(on,texture,frame,scale,tint):
	var data = drape(frame,scale)
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(),data[0],data[1],
		PackedColorArray([tint]),data[2],PackedInt32Array(),PackedFloat32Array(),texture.get_rid())
