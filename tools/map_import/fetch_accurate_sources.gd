# FetchAccurateSources - D-196: downloads the sources for the accurate site rebuilds listed in
# data/map/accurate_sites.json into data/map/source/accurate/ (git-ignored): the USGS 3DEP LiDAR tiles (.laz), a
# USGS NAIP aerial photo of each site (PNG, + .json with its bbox), and everything OpenStreetMap has in each bbox
# (Overpass, out geom). Skips files already there. Log: tests/_look/fetch_accurate_sources.txt. Depends on: DataLoader.
extends Node

const OUT := "res://data/map/source/accurate"
var log := PackedStringArray()


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var cfg: Dictionary = DataLoader.load_json("res://data/map/accurate_sites.json")
	for site: String in cfg.sites:
		var s: Dictionary = cfg.sites[site]
		var b: Array = s.bbox  # south, west, north, east
		for t: String in s.lidar:
			await _fetch(str(cfg.lidar_base) % t, "%s/%s.laz" % [OUT, t])
		var lat0 := (float(b[0]) + float(b[2])) * 0.5
		var w_m := (float(b[3]) - float(b[1])) * 111320.0 * cos(deg_to_rad(lat0))
		var h_m := (float(b[2]) - float(b[0])) * 110950.0
		var px := Vector2i(int(w_m / float(s.naip_m)), int(h_m / float(s.naip_m)))
		var q := "?bbox=%s,%s,%s,%s&bboxSR=4326&imageSR=4326&size=%d,%d&format=png&f=image" % [b[1], b[0], b[3], b[2], px.x, px.y]
		await _fetch(str(cfg.naip_url) + q, "%s/%s_naip.png" % [OUT, site])
		var meta := FileAccess.open("%s/%s_naip.json" % [OUT, site], FileAccess.WRITE)
		meta.store_string(JSON.stringify({"bbox": b, "size": [px.x, px.y], "source": "USGS NAIP ImageServer"}))
		meta.close()
		var oq := "[out:json][timeout:120];(nwr(%s,%s,%s,%s););out geom;" % [b[0], b[1], b[2], b[3]]
		await _fetch(str(cfg.overpass_url) + "?data=" + oq.uri_encode(), "%s/%s.osm.json" % [OUT, site])
	var f := FileAccess.open("res://tests/_look/fetch_accurate_sources.txt", FileAccess.WRITE)
	f.store_string("\n".join(log) + "\nDONE\n")
	f.close()
	get_tree().quit()


# Retries (5 tries, 5 / 10 / 20 / 40 s apart) when the answer is an HTML page instead of the file: rockyweb first
# answers with a "please wait" page, NAIP and Overpass time out when busy.
func _fetch(url: String, path: String) -> void:
	if _size(path) > 1000 and not _is_html(path):
		log.append("have %s" % path)
		return
	var wait := 5.0
	for attempt in 5:
		var req := HTTPRequest.new()
		add_child(req)
		req.download_file = ProjectSettings.globalize_path(path)
		req.timeout = 900.0
		var t0 := Time.get_ticks_msec()
		req.request(url, PackedStringArray(["User-Agent: KearneyRPG-map-import/0.1 (personal Godot game project)"]))
		var res: Array = await req.request_completed
		req.queue_free()
		var ok: bool = res[0] == HTTPRequest.RESULT_SUCCESS and res[1] == 200 and not _is_html(path)
		log.append("%s try %d: result %d http %d, %d bytes, %.0f s%s" % [path.get_file(), attempt + 1, res[0], res[1], _size(path), (Time.get_ticks_msec() - t0) / 1000.0, "" if ok else " (retry)"])
		if ok:
			break
		await get_tree().create_timer(wait).timeout
		wait *= 2.0
	await get_tree().create_timer(1.0).timeout


func _is_html(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var head := f.get_buffer(64).get_string_from_ascii().strip_edges().to_lower()
	return head.begins_with("<") or head.begins_with("#")


func _size(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f else 0
