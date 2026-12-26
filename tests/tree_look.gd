# TreeLook — session 12-11 job 4b: do the trees look planted by nature or by a ruler. In the real world (LookBench)
# round home, mid-map and downtown: every tree instance (tree_* MultiMeshes) of the loaded cells - nearest-neighbour
# spacing spread (CV: ~0 = a perfect row, higher = natural), the share of trees standing in a line with their two
# nearest neighbours (angle > 170 deg), how many lean (> 1 deg) and carry their own shade (instance colours), and
# trees standing on paving (roads, sidewalks, driveways, parking, paths - must be 0). Shrubs are left out. Shots from the street and from
# 60 m up: tree_look_<tag>_<spot>[_above].png. Results tests/_look/tree_look_<tag>.txt (tag file
# tests/_look/tree_look_tag.txt: "before done" -> after). Depends on: tests/look_bench.gd, tests/sidewalk_grass.gd
# (paving triangles).
extends Node

const Bench := preload("res://tests/look_bench.gd")
const Paving := preload("res://tests/sidewalk_grass.gd")
const TAG_FILE := "res://tests/_look/tree_look_tag.txt"

var b: Node
var tag := "before"
var pav: Node


func _ready() -> void:
	if FileAccess.file_exists(TAG_FILE) and FileAccess.get_file_as_string(TAG_FILE).strip_edges() == "before done":
		tag = "after"
	b = Bench.new()
	add_child(b)
	await b.start("zz tree look", "tree_look_" + tag)
	b.hour(11.0)
	pav = Paving.new()  # only its paving helpers (not added to the tree)
	pav.b = b
	for s: String in ["street", "mid", "downtown"]:
		var v: Array = await b.spot(s)
		await b.shot(s, v[0], v[1])
		var up: Vector3 = v[0] + Vector3.UP * 60.0
		await b.shot(s + "_above", up, v[0] + (v[1] - v[0]).normalized() * 50.0)
		_measure(s, false)  # as the first (before) run counted: shrubs too, roofs as paving
		_measure(s, true)
	if tag == "before":
		var t := FileAccess.open(TAG_FILE, FileAccess.WRITE)
		t.store_string("before done")
		t.close()
	b.finish("tree_look_%s.txt" % tag)


func _measure(label: String, strict: bool) -> void:
	var pts := PackedVector2Array()
	var lean := 0
	var shaded := 0
	for cell: Node in b.streamer.near_loaded.values():
		for n: Node in cell.find_children("tree_*", "MultiMeshInstance3D", true, false):
			var mmi := n as MultiMeshInstance3D
			var nm := str(mmi.name)
			if mmi.visibility_range_begin > 0.0 or (strict and (nm.contains("bush") or nm.contains("juniper") or nm.contains("lilac"))):
				continue  # far-only / mid copies of the same trees, and shrubs
			for i in mmi.multimesh.instance_count:
				var xf := mmi.global_transform * mmi.multimesh.get_instance_transform(i)
				pts.append(Vector2(xf.origin.x, xf.origin.z))
				if xf.basis.y.normalized().dot(Vector3.UP) < cos(deg_to_rad(1.0)):
					lean += 1
				if mmi.multimesh.use_colors:
					shaded += 1
	var nn := PackedFloat32Array()
	var lined := 0
	for i in pts.size():
		var d1 := INF
		var d2 := INF
		var i1 := -1
		var i2 := -1
		for j in pts.size():
			if j == i:
				continue
			var d := pts[i].distance_to(pts[j])
			if d < d1:
				d2 = d1
				i2 = i1
				d1 = d
				i1 = j
			elif d < d2:
				d2 = d
				i2 = j
		if i1 < 0:
			continue
		nn.append(d1)
		if i2 >= 0 and d2 < 20.0 and (pts[i1] - pts[i]).normalized().dot((pts[i2] - pts[i]).normalized()) < cos(deg_to_rad(170.0)):
			lined += 1
	var mean := 0.0
	for d in nn:
		mean += d
	mean /= maxf(nn.size(), 1.0)
	var var_ := 0.0
	for d in nn:
		var_ += (d - mean) * (d - mean)
	var cv := sqrt(var_ / maxf(nn.size(), 1.0)) / maxf(mean, 0.01)
	pav._paving(not strict)  # strict: streets, sidewalks, driveways, parking, paths (not roofs: shrubs sit under eaves)
	var on := 0
	for p in pts:
		if pav._inside(p, 0.0) >= 0:
			on += 1
	b.lines.append("%s%s: %d trees, nearest-neighbour %.1f m mean, spread (CV) %.2f, in a line with both neighbours %.0f %%, leaning %d, own shade %d, on paving %d" % [
		label, " (trees only, street paving)" if strict else " (all, roofs too)", pts.size(), mean, cv, 100.0 * lined / maxf(pts.size(), 1.0), lean, shaded, on])
	if strict:
		b.check(on == 0, "%s: no tree on street paving" % label)
