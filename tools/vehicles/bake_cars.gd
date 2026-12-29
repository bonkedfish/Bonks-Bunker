# BakeCars (D-225) - turns the raw meshes of tools/vehicles/cars/build_cars.py into assets/cars/<body>_<state>_{near,mid,far}.res (near = solid + glass) and data/vehicles/car_shapes.json (length and collision boxes of each). Run: godot --headless --path . res://tools/vehicles/bake_cars.tscn -- --from=<dir>
# Depends on: shaders/car.gdshader, shaders/car_glass.gdshader, assets/cars/{car,car_glass}.tres (made here if they are missing).
extends Node

const OUT := "res://assets/cars"


func _ready() -> void:
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from = a.trim_prefix("--from=")
	var mat := _material("car", {"mask": "res://assets/textures/w_mask/mask.png", "leather": "res://assets/textures/w_leather/arm.jpg", "tread": "res://assets/bikes/tread.png",
		"letters": OUT + "/letters.png"})
	var glass := _material("car_glass", {"mask": "res://assets/textures/w_mask/mask.png"})
	var path := "res://data/vehicles/car_shapes.json"
	var shapes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	shapes["note"] = "D-225 written by tools/vehicles/bake_cars.tscn: length_m, bounds and collision boxes [centre, size] of every car mesh (x left, y up, front +z). Do not edit by hand."
	var n := 0
	for f in DirAccess.get_files_at(from):
		if not f.ends_with(".json"):
			continue
		var key := f.get_basename()
		var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/" + f))
		var raw := FileAccess.get_file_as_bytes(from + "/" + key + ".bin")
		var stem := OUT + "/" + key.replace(".", "_")
		var mid := _mesh(raw, [meta.parts.mid], [mat])
		ResourceSaver.save(mid, stem + "_mid.res", ResourceSaver.FLAG_COMPRESS)
		ResourceSaver.save(_mesh(raw, [meta.parts.far], [mat]), stem + "_far.res", ResourceSaver.FLAG_COMPRESS)
		var near := _mesh(raw, [meta.parts.near, meta.parts.glass] if meta.parts.has("glass") else [meta.parts.near], [mat, glass])
		var err := ResourceSaver.save(near, stem + "_near.res", ResourceSaver.FLAG_COMPRESS)
		shapes[key] = {"length_m": snappedf(meta.info.length, 0.01), "min": meta.info.min.map(func(v: float) -> float: return snappedf(v, 0.001)),
			"max": meta.info.max.map(func(v: float) -> float: return snappedf(v, 0.001)), "boxes": meta.info.boxes.map(func(b: Array) -> Array:
				return b.map(func(v: Array) -> Array: return v.map(func(x: float) -> float: return snappedf(x, 0.001)))),
			"tris": [int(meta.parts.near.tris), int(meta.parts.mid.tris), int(meta.parts.far.tris)]}
		n += 1
		if err != OK:
			print("FAILED to save ", stem)
	var w := FileAccess.open(path, FileAccess.WRITE)
	w.store_string(JSON.stringify(shapes, "\t") + "\n")
	w.close()
	print("baked %d cars" % n)
	get_tree().quit()


func _material(id: String, tex: Dictionary) -> ShaderMaterial:
	var path := "%s/%s.tres" % [OUT, id]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % id)
	for k: String in tex:
		m.set_shader_parameter(k, load(tex[k]))
	ResourceSaver.save(m, path)
	m.take_over_path(path)
	return m


func _mesh(raw: PackedByteArray, parts: Array, mats: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for i in parts.size():
		var r: Dictionary = parts[i]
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
		for k in n:
			col[k] = Color8(raw[at + k * 4], raw[at + k * 4 + 1], raw[at + k * 4 + 2], raw[at + k * 4 + 3])
		a[Mesh.ARRAY_COLOR] = col
		at += n * 4
		a[Mesh.ARRAY_INDEX] = raw.slice(at, at + int(r.tris) * 12).to_int32_array()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		mesh.surface_set_material(i, mats[i])
	return mesh
