# PushPreview - read-only look before a release or push (the repo is public): what `git add -A` would send, how big it is, files over GitHub's
# 100 MB, tracked asset files, the tags on GitHub, disk space, and a scan of the text files for mail addresses, keys and user folders.
# Changes nothing. Log: tests/_look/push_preview.txt. Depends on: git, gh.
extends Node

const GIT := "C:/Program Files/Git/cmd/git.exe"
const GH := "C:/Program Files/GitHub CLI/gh.exe"
const TEXT := ["gd", "json", "md", "tscn", "tres", "txt", "cfg", "gdshader", "py", "js", "godot", "csv", "sh"]
const SCAN := {"mail": "[A-Za-z0-9._%+-]+@(?!users\\.noreply|anthropic)[A-Za-z0-9-]+\\.[A-Za-z]{2,}", "github token": "gh[pousr]_[A-Za-z0-9]{20,}",
	"api key": "(sk-[A-Za-z0-9_-]{20,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30,})", "private key": "BEGIN [A-Z ]*PRIVATE KEY",
	"password": "(?i)(password|secret|api_?key|access_?token)\"?\\s*[:=]\\s*\"[^\"]{6,}\""}

var _log := PackedStringArray()
var _root := ""


func _ready() -> void:
	get_window().mode = Window.MODE_MINIMIZED
	await get_tree().process_frame
	_root = ProjectSettings.globalize_path("res://").trim_suffix("/")
	OS.set_environment("PATH", OS.get_environment("PATH") + ";C:\\Program Files\\Git\\cmd;C:\\Program Files\\GitHub CLI")
	_say("BRANCH " + _git(["status", "-sb", "--porcelain", "-uno"]).get_slice("\n", 0))
	_say("LAST " + _git(["log", "-4", "--format=%h %ad %s", "--date=short"]))
	_say("REMOTE " + _git(["remote", "-v"]))
	_say("TAGS " + ", ".join(Array(_git(["ls-remote", "--tags", "origin"]).split("\n")).map(func(l: String) -> String: return l.get_slice("refs/tags/", 1))))
	var out := []
	_say("GH LOGIN exit %d" % OS.execute(GH, ["auth", "status"], out, true))
	var free := DirAccess.open("C:/").get_space_left()
	_say("FREE DISK %.0f GB" % (free / 1e9))
	_say("AHEAD " + _git(["rev-list", "--count", "origin/main..HEAD"]))
	var by := {}
	var big := PackedStringArray()
	var found := PackedStringArray()
	var res := {}
	for k: String in SCAN:
		res[k] = RegEx.create_from_string(SCAN[k])
	var total := 0
	for line: String in _git(["-c", "core.quotepath=off", "status", "--porcelain", "-uall"]).split("\n", false):
		var kind := line.substr(0, 2).strip_edges()
		var path := line.substr(3).get_slice(" -> ", line.count(" -> ")).trim_prefix("\"").trim_suffix("\"")
		var size := 0
		var f := FileAccess.open(_root + "/" + path, FileAccess.READ)
		if f != null:
			size = f.get_length()
			if path.get_extension() in TEXT and size < 3_000_000:
				var s := f.get_as_text()
				for k: String in res:
					for m: RegExMatch in res[k].search_all(s).slice(0, 2):
						found.append("%s: %s  %s..." % [path, k, m.get_string().left(24)])
		total += size
		var bits := path.split("/")
		var key := kind + " " + "/".join(bits.slice(0, mini(3, bits.size() - 1)))
		var had: Array = by.get(key, [0, 0])
		by[key] = [had[0] + 1, had[1] + size]
		if size > 45_000_000:
			big.append("%s %.0f MB" % [path, size / 1e6])
	_say("TO SEND %.0f MB in all" % (total / 1e6))
	var keys := by.keys()
	keys.sort()
	for k: String in keys:
		_say("  %-60s %5d files %8.1f MB" % [k, by[k][0], by[k][1] / 1e6])
	_say("OVER 45 MB:\n  " + "\n  ".join(big))
	_say("SCAN HITS %d:\n  %s" % [found.size(), "\n  ".join(found.slice(0, 80))])
	var assets := {}
	for a: String in _git(["ls-files", "assets"]).split("\n", false):
		var d := "/".join(a.split("/").slice(0, 3))
		assets[d] = int(assets.get(d, 0)) + 1
	_say("ASSETS ALREADY IN GIT " + str(assets))
	_say("DONE")
	get_tree().quit()


func _git(args: Array) -> String:
	var full := ["-C", _root]
	full.append_array(args)
	var out := []
	OS.execute(GIT, full, out, false)
	return "\n".join(PackedStringArray(out)).strip_edges(false, true)


func _say(s: String) -> void:
	_log.append(s)
	var f := FileAccess.open("res://tests/_look/push_preview.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
