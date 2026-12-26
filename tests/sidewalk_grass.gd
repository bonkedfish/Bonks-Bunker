# SidewalkGrass — session 12-11 job 4a: does grass grow on paving. In the real world (LookBench) at the street in
# front of bonk_house, downtown, mid-map and four sidewalk spots near home, it waits for the 3D grass (GrassField) to
# build, then tests every grass clump against the paving triangles of the loaded cells (Street_* meshes: roads,
# sidewalks, driveways, parking, paths; building roofs): clumps on paving, clumps on a sidewalk, and clumps within
# 0.3 m of paving (the buffer). Same for the decay crack weeds (crack_weeds*) - reported, they belong at edges.
# Shots sidewalk_grass_<tag>_<spot>.png looking along a sidewalk at eye level.
# Results: tests/_look/sidewalk_grass_<tag>.txt (tag file tests/_look/sidewalk_grass_tag.txt: "before done" -> after).
# Depends on: tests/look_bench.gd, GrassField (group "grass").
extends Node

const Bench := preload("res://tests/look_bench.gd")
const TAG_FILE := "res://tests/_look/sidewalk_grass_tag.txt"
const CELL := 4.0

var b: Node
var tag := "before"
var _tris := {}  # Vector2i -> Array of [a, b, c (Vector2), is_sidewalk]


func _ready() -> void:
	if FileAccess.file_exists(TAG_FILE) and FileAccess.get_file_as_string(TAG_FILE).strip_edges() == "before done":
		tag = "after"
	b = Bench.new()
	add_child(b)
	await b.start("zz sidewalk grass", "sidewalk_grass_" + tag)
	b.hour(12.0)
	var totals := [0, 0, 0, 0]
	var spots: Array = ["street", "downtown", "mid"]
	for s: String in spots:
		await b.spot(s)
		totals = _add(totals, await _measure(s))
		var sw := _sidewalk_view(b.me.global_position, 0)
		if not sw.is_empty():
			await b.shot(s, sw[0], sw[1])
	var home: Vector3 = (await b.spot("street"))[0]
	for k in 4:  # sidewalks round home, 60-150 m out
		var sw := _sidewalk_view(home + Vector3(cos(k * 1.7) * (60 + k * 30), 0, sin(k * 1.7) * (60 + k * 30)), k)
		if sw.is_empty():
			continue
		await b.go(sw[0] + Vector3.UP * 2.0)
		totals = _add(totals, await _measure("sidewalk %d" % k))
		await b.shot("sidewalk_%d" % k, sw[0], sw[1])
	b.lines.append("TOTAL: %d clumps checked, %d on paving (%d on sidewalks), %d within 0.3 m of paving" % totals)
	b.check(totals[1] == 0, "no grass clump on paving")
	b.check(totals[3] <= totals[0] / 1000, "almost no grass within 0.3 m of paving (%d)" % totals[3])
	if tag == "before":
		var t := FileAccess.open(TAG_FILE, FileAccess.WRITE)
		t.store_string("before done")
		t.close()
	b.finish("sidewalk_grass_%s.txt" % tag)


func _add(a: Array, c: Array) -> Array:
	return [a[0] + c[0], a[1] + c[1], a[2] + c[2], a[3] + c[3]]


func _measure(label: String) -> Array:
	var g := get_tree().get_first_node_in_group("grass")
	for k in 40:  # let the grass chunks round the camera build
		await get_tree().create_timer(0.25).timeout
		if g and not g.busy():
			break
	_paving()
	var n := 0
	var on := 0
	var on_sw := 0
	var near := 0
	for mmi: MultiMeshInstance3D in (g.active.values() if g else []):
		if not mmi.visible:
			continue
		for i in mmi.multimesh.instance_count:
			var p := mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin
			var q := Vector2(p.x, p.z)
			n += 1
			var hit := _inside(q, 0.0)
			if hit >= 0:
				on += 1
				if hit == 1:
					on_sw += 1
			elif _inside(q, 0.3) >= 0:
				near += 1
	var weeds := 0
	var weeds_on := 0
	for cell: Node in b.streamer.near_loaded.values():
		for mm: Node in cell.find_children("crack_weeds*", "MultiMeshInstance3D", true, false):
			var mmi := mm as MultiMeshInstance3D
			for i in mmi.multimesh.instance_count:
				var p := mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin
				weeds += 1
				if _inside(Vector2(p.x, p.z), -0.35) >= 0:
					weeds_on += 1
	b.lines.append("%s: %d grass clumps, %d on paving (%d on sidewalks), %d within 0.3 m; crack weeds %d, %d more than 35 cm inside paving" % [
		label, n, on, on_sw, near, weeds, weeds_on])
	return [n, on, on_sw, near]


# Paving triangles (x / z) of the loaded cells, hashed by CELL m.
func _paving(roofs := true) -> void:
	_tris.clear()
	for cell: Node in b.streamer.near_loaded.values():
		for mi: MeshInstance3D in cell.find_children("*", "MeshInstance3D", true, false):
			var nm := str(mi.name)
			if not (nm.begins_with("Street_") or (roofs and (nm == "Roofs" or nm == "PitchedRoofs"))):
				continue
			var sw := 1 if nm == "Street_sidewalk" else 0
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				var cnt := idx.size() if not idx.is_empty() else v.size()
				for t in range(0, cnt - 2, 3):
					var pa := mi.global_transform * v[idx[t] if not idx.is_empty() else t]
					var pb := mi.global_transform * v[idx[t + 1] if not idx.is_empty() else t + 1]
					var pc := mi.global_transform * v[idx[t + 2] if not idx.is_empty() else t + 2]
					var a := Vector2(pa.x, pa.z)
					var bb := Vector2(pb.x, pb.z)
					var c := Vector2(pc.x, pc.z)
					if absf((bb - a).cross(c - a)) < 1e-5:
						continue
					var lo := Vector2i((a.min(bb).min(c) / CELL).floor()) - Vector2i.ONE
					var hi := Vector2i((a.max(bb).max(c) / CELL).floor()) + Vector2i.ONE
					for gx in range(lo.x, hi.x + 1):
						for gz in range(lo.y, hi.y + 1):
							var key := Vector2i(gx, gz)
							if not _tris.has(key):
								_tris[key] = []
							(_tris[key] as Array).append([a, bb, c, sw])


# 1 inside a sidewalk triangle, 0 inside other paving, -1 not; pad > 0 also counts points within pad of a
# triangle, pad < 0 only points at least -pad inside one.
func _inside(q: Vector2, pad: float) -> int:
	var best := -1
	for tri: Array in _tris.get(Vector2i((q / CELL).floor()), []):
		var a: Vector2 = tri[0]
		var bb: Vector2 = tri[1]
		var c: Vector2 = tri[2]
		var inside := Geometry2D.point_is_inside_triangle(q, a, bb, c)
		var d := minf(q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, bb)),
			minf(q.distance_to(Geometry2D.get_closest_point_to_segment(q, bb, c)), q.distance_to(Geometry2D.get_closest_point_to_segment(q, c, a))))
		var ok := (inside and (pad >= 0.0 or d >= -pad)) or (not inside and pad > 0.0 and d <= pad)
		if ok:
			best = maxi(best, int(tri[3]))
	return best


# An eye-level view along the sidewalk nearest `near`: [from, to] or [].
func _sidewalk_view(near: Vector3, k: int) -> Array:
	var best := Vector3.INF
	var dir := Vector3.FORWARD
	for cell: Node in b.streamer.near_loaded.values():
		var mi := cell.get_node_or_null("Street_sidewalk") as MeshInstance3D
		if mi == null:
			continue
		var v: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0, v.size() - 1, 2):
			var w := mi.global_transform * v[i]
			if best == Vector3.INF or w.distance_to(near) < best.distance_to(near):
				best = w
				var w2 := mi.global_transform * v[i + 1]
				var d := (w2 - w) * Vector3(1, 0, 1)
				dir = d.normalized() if d.length() > 0.5 else Vector3.FORWARD
	if best == Vector3.INF:
		return []
	var along := dir.rotated(Vector3.UP, PI * 0.5) if k % 2 == 0 else dir
	return [best + Vector3.UP * 1.6 - along * 2.0, best + along * 12.0 + Vector3.UP * 0.2]
