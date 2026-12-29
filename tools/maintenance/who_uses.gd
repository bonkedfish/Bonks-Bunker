# WhoUses - D-227: which of some files does nobody in the project name any more? Looks for "res://..." and "uid://..." in every text file and inside every saved scene and
# resource (also compressed ones, also paths kept as plain strings), and follows it on: a file named only by files that are themselves unused is unused too.
# Which files: lines in tests/_look/who_uses_in.txt, a folder (all in it) or a path with * ; empty or missing = the old cars of D-116 / D-150 / D-163 (OLD_CARS).
# Writes tests/_look/who_uses.txt (each used one with its users; folders whose files are put together by scripts are listed with those lines, to be read by a person)
# and tests/_look/who_uses_delete.txt: "delete <path>" lines for tools/maintenance/clean_up.tscn (copy them into clean_up_in.txt, "go" as the last line).
# Backup folders (*_before_*) don't count as users; they are named at the end. 5 to 10 minutes for the whole map. Runs --headless. Depends on: nothing.
extends Node

const OLD_CARS := ["res://assets/models/vehicles", "res://assets/vehicles", "res://world/generated/clutter/car_*", "res://world/generated/clutter/story_car_door*",
	"res://world/generated/cells/shared/car_*", "res://world/generated/cells/shared/story_car_door*"]
const STILL_NEEDED := ["car_near_", "car_mid_", "car_far_", "car_shade_"]   # the fleet of D-225 has names like that too
const LOOK := "res://tests/_look/"
const TEXTS := ["gd", "json", "tscn", "tres", "cfg", "godot", "gdshader", "gdshaderinc", "py", "import", "txt", "csv"]
const SAVED := ["scn", "res"]

var _log := PackedStringArray()
var _asked := {}      # path -> true
var _uid := {}        # uid -> path of an asked file
var _users := {}      # asked path -> {user path: true}
var _old_users := {}  # the same, only by backups
var _files := {"read": 0, "failed": 0}


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(LOOK)
	var t0 := Time.get_ticks_msec()
	var want := Array(FileAccess.get_file_as_string(LOOK + "who_uses_in.txt").split("\n", false)).map(func(l: String) -> String: return l.strip_edges()).filter(func(l: String) -> bool: return l != "") \
		if FileAccess.file_exists(LOOK + "who_uses_in.txt") else []
	var all: Array[String] = []
	_list("res://", all)
	for w: String in (want if not want.is_empty() else OLD_CARS):
		for f in all:
			var hit := f.match(w) if w.contains("*") else (f == w or f.begins_with(w.trim_suffix("/") + "/"))
			if hit and not STILL_NEEDED.any(func(n: String) -> bool: return f.get_file().begins_with(n)) and not f.get_extension() in ["import", "uid"]:
				_asked[f] = true
	for f: String in _asked:
		var id := _uid_of(f)
		if id != "":
			_uid[id] = f
	_log.append("%d files asked about, %d in the project" % [_asked.size(), all.size()])
	var n := 0
	for f in all:
		var by := f.trim_suffix(".import").trim_suffix(".uid")
		_look_in(f, by)
		n += 1
		if n % 200 == 0:
			_say("working: %d of %d, %s" % [n, all.size(), f])
			await get_tree().process_frame
	_report(all)
	_log.append("DONE in %.0f s: %d files read, %d could not be read\n%d failure(s)" % [(Time.get_ticks_msec() - t0) / 1000.0, _files.read, _files.failed, 1 if _files.failed > 0 else 0])
	_say("")
	print("\n".join(_log.slice(-12)))
	get_tree().quit()


func _list(dir: String, out: Array[String]) -> void:
	if dir.ends_with("/.godot") or dir.ends_with("/.git") or dir.trim_suffix("/") == LOOK.trim_suffix("/") or dir == "res://build":
		return
	for f in DirAccess.get_files_at(dir):
		out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_list(dir.path_join(d), out)


func _uid_of(path: String) -> String:
	for side: String in [path + ".import", path + ".uid"]:
		if FileAccess.file_exists(side):
			var at := FileAccess.get_file_as_string(side).find("uid://")
			if at >= 0:
				return FileAccess.get_file_as_string(side).substr(at).split("\"")[0].strip_edges()
	var id := ResourceLoader.get_resource_uid(path) if path.get_extension() in SAVED + ["tres", "tscn"] else -1
	return ResourceUID.id_to_text(id) if id != -1 else ""


# f: the file to read; by: whom its words count for (a picture's .import speaks for the picture).
func _look_in(f: String, by: String) -> void:
	var ext := f.get_extension()
	if ext in TEXTS:
		_files.read += 1
		var text := FileAccess.get_file_as_string(f)
		for start: String in ["res://", "uid://"]:
			var at := text.find(start)
			while at >= 0:
				_named(_word(text.substr(at, 240)), by)
				at = text.find(start, at + 6)
	elif ext in SAVED:
		var b := _bytes(f)
		if b.is_empty():
			_files.failed += 1
			_log.append("FAIL cannot read %s" % f)
			return
		_files.read += 1
		var at := b.find(58)
		while at >= 0:   # "://" with res or uid before it
			if at >= 3 and at + 3 < b.size() and b[at + 1] == 47 and b[at + 2] == 47:
				var word := b.slice(at - 3, mini(at + 240, b.size())).get_string_from_ascii()
				if word.begins_with("res") or word.begins_with("uid"):
					_named(_word(word), by)
			at = b.find(58, at + 1)


static func _word(s: String) -> String:
	for i in s.length():
		if s[i] in ["\"", "'", "\n", "\r", "\t", ">", "<", ",", ")", "]"] or s.unicode_at(i) < 32:
			return s.left(i).get_slice("::", 0)
	return s.get_slice("::", 0)


# The content of a saved scene or resource. Godot packs them as "RSCC", which is its usual compressed file under another name.
func _bytes(f: String) -> PackedByteArray:
	var b := FileAccess.get_file_as_bytes(f)
	if b.size() < 4 or b.slice(0, 4).get_string_from_ascii() != "RSCC":
		return b
	var gcpf := "GCPF".to_ascii_buffer()
	for i in 4:
		b[i] = gcpf[i]
	var tmp := "user://who_uses.tmp"
	var out := FileAccess.open(tmp, FileAccess.WRITE)
	out.store_buffer(b)
	out.close()
	var p := FileAccess.open_compressed(tmp, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	return p.get_buffer(p.get_length()) if p else PackedByteArray()


func _named(what: String, by: String) -> void:
	var path := str(_uid.get(what, "")) if what.begins_with("uid://") else what
	if not _asked.has(path) or path == by:
		return
	var into := _old_users if by.contains("_before_") else _users
	(into.get_or_add(path, {}) as Dictionary)[by] = true


func _report(all: Array[String]) -> void:
	var used := {}   # asked files that something outside the asked ones needs, and all they need
	var grew := true
	while grew:
		grew = false
		for f: String in _asked:
			if not used.has(f) and (_users.get(f, {}) as Dictionary).keys().any(func(u: String) -> bool: return not _asked.has(u) or used.has(u)):
				used[f] = true
				grew = true
	var jobs := PackedStringArray()
	var bytes := 0
	var folders := {}
	for f: String in _asked:
		folders[f.get_base_dir()] = true
		if used.has(f):
			_log.append("USED   %s by %s" % [f, ", ".join((_users[f] as Dictionary).keys().slice(0, 4))])
			continue
		bytes += FileAccess.open(f, FileAccess.READ).get_length()
		for side: String in [f, f + ".import", f + ".uid"]:
			if side == f or FileAccess.file_exists(side):
				jobs.append("delete " + side)
	_log.append("%d of %d are used by nobody (%.1f MB)" % [_asked.size() - used.size(), _asked.size(), bytes / 1048576.0])
	_log.append("--- lines that put a path in one of these folders together (read them: does one still make a name of an unused file?)")
	for f in all:
		if f.get_extension() in ["gd", "json", "py"]:
			var lines := FileAccess.get_file_as_string(f).split("\n")
			for i in lines.size():
				for d: String in folders:
					if lines[i].contains(d.trim_prefix("res://")) or lines[i].contains(d):
						_log.append("  %s:%d  %s" % [f, i + 1, lines[i].strip_edges().left(160)])
						break
	if not _old_users.is_empty():
		var by := {}
		for f: String in _old_users:
			for u: String in _old_users[f]:
				by[u.get_base_dir()] = true
		_log.append("--- named in backups (putting those back would need the files again): %s" % ", ".join(by.keys()))
	FileAccess.open(LOOK + "who_uses_delete.txt", FileAccess.WRITE).store_string("\n".join(jobs) + "\n")


func _say(last: String) -> void:
	var f := FileAccess.open(LOOK + "who_uses.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log) + ("\n" + last if last != "" else ""))
	f.close()
