# FetchMhPacks - D-210: downloads MakeHuman community asset packs (zips) and unpacks them into the user's
# MakeHuman data folder (outside the repo) so new clothes show up in MakeHuman's Clothes tab. List: tests/_look/
# mh_packs.txt ("<name> <url>" per line). Every zip path is kept; paths not starting with a MakeHuman data folder
# go under clothes/. Log: tests/_look/fetch_mh_packs.txt. Zips are deleted after unpacking.
# Depends on: nothing (HTTPRequest, ZIPReader).
extends Node

const DATA := "C:/Users/Fishb/OneDrive/Documents/makehuman/v1py3/data"
const KNOWN := ["clothes", "hair", "skins", "eyebrows", "eyelashes", "poses", "proxymeshes", "targets", "materials"]

var _log := PackedStringArray()


func _ready() -> void:
	for line in FileAccess.get_file_as_string("res://tests/_look/mh_packs.txt").split("\n", false):
		var parts := line.strip_edges().split(" ", false)
		if parts.size() >= 2:
			await _fetch(parts[0], parts[1])
	var f := FileAccess.open("res://tests/_look/fetch_mh_packs.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


func _fetch(pack: String, url: String) -> void:
	var zip_path := "%s/_%s.zip" % [DATA, pack]
	var req := HTTPRequest.new()
	add_child(req)
	req.download_file = zip_path
	req.request(url)
	var res: Array = await req.request_completed
	req.queue_free()
	if int(res[0]) != HTTPRequest.RESULT_SUCCESS or int(res[1]) != 200:
		_log.append("%s: download failed (result %d, http %d)" % [pack, res[0], res[1]])
		return
	var mb := FileAccess.get_file_as_bytes(zip_path).size() / 1048576.0
	var z := ZIPReader.new()
	if z.open(zip_path) != OK:
		_log.append("%s: bad zip" % pack)
		return
	var files := z.get_files()
	var n := 0
	var items := {}
	for p in files:
		if p.ends_with("/"):
			continue
		var rel: String = p
		if not KNOWN.has(rel.split("/")[0].to_lower()):
			rel = "clothes/" + rel
		var out := "%s/%s" % [DATA, rel]
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		var w := FileAccess.open(out, FileAccess.WRITE)
		w.store_buffer(z.read_file(p))
		w.close()
		n += 1
		if rel.ends_with(".mhclo"):
			items[rel.get_base_dir()] = true
	z.close()
	DirAccess.remove_absolute(zip_path)
	_log.append("%s: %.1f MB, %d files, first path '%s'" % [pack, mb, n, files[0] if files.size() > 0 else ""])
	for k in items:
		_log.append("  " + k)
