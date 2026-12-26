# FetchKenney - D-192: downloads Kenney 3D kits (CC0) and unpacks only their .glb models into
# res://assets/props/kenney/<kit>/. Kenney hands out signed, short-lived links, so the list is read from
# tests/_look/kenney_urls.txt ("<kit> <url>" per line, got from each kit page's download button). Log:
# tests/_look/fetch_kenney.txt. The zips are deleted after unpacking. D-205: also the GLB models' texture atlas
# (Models/GLB format/Textures/*.png -> <kit>/Textures/): without it those kits' models drew plain white.
# Depends on: nothing (HTTPRequest, ZIPReader).
extends Node

const OUT := "res://assets/props/kenney"

var _log := PackedStringArray()


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var lines := FileAccess.get_file_as_string("res://tests/_look/kenney_urls.txt").split("\n", false)
	for line in lines:
		var parts := line.strip_edges().split(" ", false)
		if parts.size() < 2:
			continue
		await _fetch(parts[0], parts[1])
	var f := FileAccess.open("res://tests/_look/fetch_kenney.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


func _fetch(kit: String, url: String) -> void:
	var zip_path := ProjectSettings.globalize_path("%s/_%s.zip" % [OUT, kit])
	var req := HTTPRequest.new()
	add_child(req)
	req.download_file = zip_path
	req.request(url)
	var res: Array = await req.request_completed
	req.queue_free()
	if int(res[0]) != HTTPRequest.RESULT_SUCCESS or int(res[1]) != 200:
		_log.append("%s: download failed (result %d, http %d)" % [kit, res[0], res[1]])
		return
	var bytes := FileAccess.get_file_as_bytes(zip_path).size()
	var z := ZIPReader.new()
	if z.open(zip_path) != OK:
		_log.append("%s: bad zip" % kit)
		return
	var dir := "%s/%s" % [OUT, kit]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var n := 0
	for p in z.get_files():
		if not p.to_lower().ends_with(".glb"):
			continue
		var w := FileAccess.open("%s/%s" % [dir, p.get_file()], FileAccess.WRITE)
		w.store_buffer(z.read_file(p))
		w.close()
		n += 1
	for p in z.get_files():  # D-205: the colour atlas the .glb files point at (Textures/colormap.png)
		if p.to_lower().contains("glb") and p.get_base_dir().get_file().to_lower() == "textures" and p.to_lower().ends_with(".png"):
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir + "/Textures"))
			var tw := FileAccess.open("%s/Textures/%s" % [dir, p.get_file()], FileAccess.WRITE)
			tw.store_buffer(z.read_file(p))
			tw.close()
			n += 1000
	for p in z.get_files():  # licence text travels with the models
		if p.get_file().to_lower().begins_with("license"):
			var w := FileAccess.open("%s/%s" % [dir, p.get_file()], FileAccess.WRITE)
			w.store_buffer(z.read_file(p))
			w.close()
	z.close()
	DirAccess.remove_absolute(zip_path)
	_log.append("%s: %.1f MB zip, %d models, %d textures -> %s" % [kit, bytes / 1048576.0, n % 1000, n / 1000, dir])
