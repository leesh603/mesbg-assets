extends RefCounted
# Saves. In a browser the files live in memory and are copied to the page's database in the background: a file that is
# renamed or removed while that copy runs breaks off the whole copy ("Failed to save IDB file system") and the progress
# is lost with the page. So there a save is written in place and an ended one is emptied. Elsewhere a crash in the middle
# of a write must not spoil the old save, so the new one takes its place only when it is complete.
static var web = OS.has_feature("web")

static func write(file,data):
	var to = file if web else file+".tmp"
	var f = FileAccess.open(to,FileAccess.WRITE)
	if not f:
		return false
	if data is String:
		f.store_string(data)
	else:
		f.store_var(data)
	var whole = f.get_error()==OK
	f.close()
	if not whole:
		return false
	return web or DirAccess.rename_absolute(ProjectSettings.globalize_path(to),ProjectSettings.globalize_path(file))==OK

static func drop(file):
	if not FileAccess.file_exists(file):
		return
	if web:
		var f = FileAccess.open(file,FileAccess.READ)
		var empty = not f or f.get_length()==0
		if f:
			f.close()
		if not empty:
			FileAccess.open(file,FileAccess.WRITE).close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
