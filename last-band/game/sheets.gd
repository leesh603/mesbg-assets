extends Node
# Character sheets. Desktop builds read them from the pack. The web build leaves
# them outside and fetches each one the first time somebody on it is needed.
const AT_ONCE = 4
var bytes = {} # compressed copies, so a sheet dropped from memory comes back without the network
var line = [] # names in order of need
var busy = {}
var failed = {}
var blank
var root = ""
var versions = {}

func _ready():
	blank = ImageTexture.create_from_image(Image.create(4,4,false,Image.FORMAT_RGBA8))
	if OS.has_feature("web"):
		versions = JSON.parse_string(FileAccess.get_file_as_string("res://field/versions.json"))
		root = str(JavaScriptBridge.eval("new URL('field/',location.href).href"))

# Alternate strips are small in the pack. Stream their textures through
# the existing LRU instead of pinning every 3200 x 240 row on mobile.
# Asked for every fighter in every painting. In a browser each look for a file
# that is not there costs an exception, so the answer is kept.
var inside = {}
func packed(name):
	if not inside.has(name):
		inside[name] = name.trim_prefix("rank_") in preload("res://ranks.gd").PAINTED if name.begins_with("rank_") else ResourceLoader.exists("res://field/%s.png"%name)
	return inside[name]

func ready_for(name):
	return packed(name) or bytes.has(name)

# The sheet itself, or null while it travels.
func open(name):
	if packed(name):
		if name.begins_with("rank_"):return load("res://ranks/%s.png"%name.trim_prefix("rank_"))
		return load("res://field/%s.png"%name)
	if bytes.has(name):
		var img = Image.new()
		if img.load_webp_from_buffer(bytes[name])==OK:
			return ImageTexture.create_from_image(img)
		bytes.erase(name)
	ask([name],true)
	return null

func ask(names,urgent=false):
	for name in names:
		if ready_for(name) or busy.has(name):
			continue
		line.erase(name)
		if urgent:
			line.push_front(name)
		else:
			line.append(name)
	pump()

func pump():
	while busy.size()<AT_ONCE and line:
		var name = line.pop_front()
		if ready_for(name) or busy.has(name):
			continue
		var web = HTTPRequest.new()
		add_child(web)
		busy[name] = web
		web.request_completed.connect(arrived.bind(name,web))
		var version = "?v="+versions[name] if versions.has(name) else ""
		if web.request(root+name+".webp"+version)!=OK:
			arrived(1,0,[],PackedByteArray(),name,web)

func arrived(result,code,_headers,body,name,web):
	busy.erase(name)
	web.queue_free()
	if result==HTTPRequest.RESULT_SUCCESS and code==200 and body.size()>100:
		bytes[name] = body
		failed.erase(name)
	else:
		# Wait longer after each failure, then try again.
		failed[name] = failed.get(name,0)+1
		await get_tree().create_timer(minf(8,failed[name]*1.5)).timeout
		if name not in line:
			line.append(name)
	pump()

# How many of these are here, for the loading note.
func progress(names):
	var here = names.filter(ready_for).size()
	return [here,names.size()]

# A rider on another horse: ten poses in one strip, kept while somebody rides it.
var strips = {}
var worn = {}
func strip(name):
	var now = Engine.get_process_frames()
	if not strips.has(name):
		if not ready_for(name):
			ask([name])
			return null
		var tex = open(name)
		if not tex:
			return null
		for old in strips.keys():
			if strips.size()>=8 and now-worn[old]>4:
				strips.erase(old)
				worn.erase(old)
		strips[name] = tex
	worn[name] = now
	return strips[name]

# Ten 320x240 poses, shared with the web inspector. Keep the normal
# atlas visible while loading or when a close-up cannot be decoded.
const LIMIT = 8
var details = JSON.parse_string(FileAccess.get_file_as_string("res://details.json"))
var closeups = {}
var used = {}
var fetching = ""
var unavailable = {}

# Warm the largest actors before their introduction. Keep this optional:
# no request for detail can hold up deployment or the ordinary page queue.
var priority=[]
func prepare_details(ids):
	# Reserve at least half of the cache for zoom and newly summoned units.
	priority=ids.slice(0,LIMIT >> 1)
	for id in priority:unavailable.erase(id)
	warm_next()

func warm_next():
	if fetching:return
	for id in priority:
		if id not in closeups and id not in unavailable:
			closeup(id)
			return

func closeup(id):
	if id not in details or id in unavailable:
		return null
	var now = Engine.get_process_frames()
	if id in closeups:
		used[id] = now
		return closeups[id]
	if fetching or (id not in priority and (busy.size()>=AT_ONCE or line)):
		return null
	if closeups.size()>=LIMIT:
		# A full zoomed infantry formation must not starve a newly
		# appearing boss. Drop an ordinary strip first, still within LIMIT.
		var oldest=""
		for key in used:
			if key in priority:continue
			if oldest=="" or used[key]<used[oldest]:oldest=key
		if oldest=="" or (now-used[oldest]<2 and id not in priority):
			return null
		closeups.erase(oldest)
		used.erase(oldest)
	if not OS.has_feature("web"):
		closeups[id] = load("res://details/%s.png"%id)
		used[id] = now
		return closeups[id]
	fetching = id
	var web = HTTPRequest.new()
	web.timeout = 15
	add_child(web)
	web.request_completed.connect(closeup_ready.bind(id,web))
	if web.request(root+"../moves/%s.webp?v=%s"%[id,details[id]])!=OK:
		closeup_ready(1,0,[],PackedByteArray(),id,web)
	return null

func closeup_ready(result,code,_headers,body,id,web):
	web.queue_free()
	fetching = ""
	var img = Image.new()
	if result==HTTPRequest.RESULT_SUCCESS and code==200 and img.load_webp_from_buffer(body)==OK and img.get_size()==Vector2i(3200,240):
		closeups[id] = ImageTexture.create_from_image(img)
		used[id] = Engine.get_process_frames()
	else:
		unavailable[id] = true
	warm_next()
