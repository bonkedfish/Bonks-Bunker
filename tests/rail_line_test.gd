# RailLineTest - D-227: the railway's lines and heights: continuous, no steep places, tracks that meet are equally high, no landmark on them. Prints "N failure(s)".
# Run: godot --headless --path . res://tests/rail_line_test.tscn   Depends on: tools/map_import/rail_line.gd, road_net.gd.
extends Node

const RailLine := preload("res://tools/map_import/rail_line.gd")
const RoadNet := preload("res://tools/map_import/road_net.gd")

var _bad := 0


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var line: RefCounted = RailLine.load_map()
	print("tracks: %d in %d ms" % [line.tracks.size(), Time.get_ticks_msec() - t0])
	var total := {"main": 0.0, "side": 0.0, "old": 0.0}
	for tr: Dictionary in line.tracks:
		total[tr.kind] += tr.s[-1]
		var steep := 0.0
		var jump := 0.0
		for i in tr.pts.size() - 1:
			var d: float = tr.pts[i].distance_to(tr.pts[i + 1])
			jump = maxf(jump, d)
			steep = maxf(steep, absf(tr.y[i + 1] - tr.y[i]) / maxf(d, 0.1))
		var most := 0.011 if tr.kind == "main" else (0.045 if tr.kind == "side" else 0.25)
		_check(jump < 3.0 and steep < most, "track %s %s %s: %d m, step %.2f m, steepest %.4f" % [tr.id, tr.kind, tr.name, tr.s[-1], jump, steep])
	print(total)
	_check(line.tracks[0].kind == "main" and line.tracks[2].kind == "main" and line.tracks[3].kind != "main", "three main tracks")
	var worst := 0.0
	for t in range(3, line.tracks.size()):  # tracks lying on one another are equally high
		if line.tracks[t].kind == "old":
			continue
		for i in line.tracks[t].pts.size():
			var p: Vector2 = line.tracks[t].pts[i]
			var n: Array = line.nearest(p.x, p.y, 2.0, false, t)
			if not n.is_empty() and absf(n[4] - line.tracks[t].y[i]) > worst:
				worst = absf(n[4] - line.tracks[t].y[i])
				print("  meets %.3f at %s: %s / %s" % [worst, p, line.tracks[t].id, line.tracks[n[0]].id])
	_check(worst < 0.03, "tracks at a switch differ by %.3f m at most" % worst)
	var c := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(c.center_lat), float(c.center_lon))
	var streets := DataLoader.load_json("res://data/art/streets.json")
	line.set_roads(RoadNet.read(DataLoader.load_json(str(c.source_path)), proj), streets.sidewalk_kinds, 3.5)
	for x: Dictionary in line.crossings:
		print("  crossing %s (%s) over %s at %s" % [x.name, x.kind, line.tracks[x.track].id, x.at])
	_check(line.crossings.size() >= 12, "%d level crossings" % line.crossings.size())
	print("ground at 5th Avenue: %s" % [range(0, 60, 4).map(func(d: int) -> float: return snappedf(line.ground(1266, -1306 + d, 1.0), 0.01))])
	var o: float = line.raw.call(3430.0, -2102.2)
	for z in range(-2175, -2030, 16):
		var n: Array = line.nearest(3420.9, z, 6.0, false)
		print("bunge spur z %d: top %.2f over the elevator's floor, x %.1f" % [z, n[4] - o if not n.is_empty() else NAN, line.at(n[0], n[1])[0].x if not n.is_empty() else NAN])
	t0 = Time.get_ticks_msec()
	for i in 20000:
		line.ground(randf_range(1024, 1280), randf_range(-1536, -1280), 0.0)
	print("20000 ground() in %d ms" % (Time.get_ticks_msec() - t0))
	print("%d failure(s)" % _bad)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
	print(("ok   " if ok else "FAIL ") + what)
