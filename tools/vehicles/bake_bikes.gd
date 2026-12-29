# BakeBikes (D-223) - turns the raw meshes of tools/vehicles/build_bikes.py into assets/bikes/<id>.res (one BikeMeshes: every part's ArrayMesh) and
# data/vehicles/bike_points.json (axles, steering axis, grips, pegs, seat ... of every bike). Run: godot --headless --path . res://tools/vehicles/bake_bikes.tscn -- --from=<dir>
# Depends on: scripts/vehicles/bike_meshes.gd.
extends Node


func _ready() -> void:
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from = a.trim_prefix("--from=")
	var path := "res://data/vehicles/bike_points.json"
	var points: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	points["note"] = "D-223 written by tools/vehicles/bake_bikes.tscn from tools/vehicles/bike_list.py: where the parts of each motorcycle sit (metres in the bike's frame: x right, y up, front -z). Do not edit by hand."
	for f in DirAccess.get_files_at(from):
		if not f.ends_with(".json"):
			continue
		var id := f.get_basename()
		var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/" + f))
		var raw := FileAccess.get_file_as_bytes(from + "/" + id + ".bin")
		var out := BikeMeshes.new()
		for part: String in meta.parts:
			out.parts[part] = _mesh(raw, meta.parts[part])
		var err := ResourceSaver.save(out, "res://assets/bikes/%s.res" % id, ResourceSaver.FLAG_COMPRESS)
		points[id] = meta.points
		print("baked %s (%d parts) err %d" % [id, out.parts.size(), err])
	var w := FileAccess.open(path, FileAccess.WRITE)
	w.store_string(JSON.stringify(points, "\t") + "\n")
	w.close()
	get_tree().quit()


func _mesh(raw: PackedByteArray, r: Dictionary) -> ArrayMesh:
	var n := int(r.n)
	var at := int(r.at)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = raw.slice(at, at + n * 12).to_vector3_array()
	at += n * 12
	a[Mesh.ARRAY_NORMAL] = raw.slice(at, at + n * 12).to_vector3_array()
	at += n * 12
	a[Mesh.ARRAY_TEX_UV] = raw.slice(at, at + n * 8).to_vector2_array()
	at += n * 8
	a[Mesh.ARRAY_TEX_UV2] = raw.slice(at, at + n * 8).to_vector2_array()
	at += n * 8
	var col := PackedColorArray()
	col.resize(n)
	for i in n:
		col[i] = Color8(raw[at + i * 4], raw[at + i * 4 + 1], raw[at + i * 4 + 2], raw[at + i * 4 + 3])
	a[Mesh.ARRAY_COLOR] = col
	at += n * 4
	a[Mesh.ARRAY_INDEX] = raw.slice(at, at + int(r.tris) * 12).to_int32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)  # 16-bit places: 0.04 mm on a bike, 40 % less memory
	return m
