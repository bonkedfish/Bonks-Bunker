# BakeRail (D-227) - turns the raw meshes of tools/rail/build_stock.py into assets/rail/<name>_{near,mid,far}.res with the one railway material (assets/rail/train.tres), makes the
# ballast material (assets/rail/bed.tres) and writes data/map/rail_stock.json (length, bounds, collision boxes of each). Run: godot --headless --path . res://tools/rail/bake_rail.tscn -- --from=<dir>
# Depends on: shaders/train.gdshader, shaders/rail_bed.gdshader, assets/rail/{letters, graffiti}.png, assets/textures/ballast.
extends Node

const OUT := "res://assets/rail"
const JSON_PATH := "res://data/map/rail_stock.json"


func _ready() -> void:
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from = a.trim_prefix("--from=")
	var mat := _material("train", {"mask": "res://assets/textures/w_mask/mask.png", "letters": OUT + "/letters.png", "graffiti": OUT + "/graffiti.png"})
	_material("bed", {"mask": "res://assets/textures/w_mask/mask.png", "stones": "res://assets/textures/ballast/albedo.jpg", "detail": "res://assets/textures/ballast/detail.png"}, "rail_bed")
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(JSON_PATH)) if FileAccess.file_exists(JSON_PATH) else {}
	all["note"] = "D-227 written by tools/rail/bake_rail.tscn: length_m, bounds, collision boxes [centre, size] (y from the rail top, z along the car) and the distance from its middle to the coupling of every railway model. Do not edit by hand."
	var n := 0
	for f in DirAccess.get_files_at(from):
		if not f.ends_with(".json"):
			continue
		var key := f.get_basename()
		var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/" + f))
		var raw := FileAccess.get_file_as_bytes(from + "/" + key + ".bin")
		for lv: String in ["near", "mid", "far"]:
			var err := ResourceSaver.save(_mesh(raw, meta.parts[lv], mat), "%s/%s_%s.res" % [OUT, key, lv], ResourceSaver.FLAG_COMPRESS)
			if err != OK:
				print("FAILED to save ", key)
		var e := {"length_m": snappedf(meta.info.length, 0.01), "min": meta.info.min, "max": meta.info.max, "tris": [int(meta.parts.near.tris), int(meta.parts.mid.tris), int(meta.parts.far.tris)]}
		for k: String in ["boxes", "cyl", "solid", "coupled"]:
			if meta.info.has(k):
				e[k] = _snap(meta.info[k])
		all[key] = e
		n += 1
	var keys := all.keys()
	keys.sort()
	var lines := PackedStringArray()
	for k: String in keys:
		lines.append("\t%s: %s" % [JSON.stringify(k), JSON.stringify(all[k])])
	var w := FileAccess.open(JSON_PATH, FileAccess.WRITE)
	w.store_string("{\n" + ",\n".join(lines) + "\n}\n")
	w.close()
	print("baked %d railway models" % n)
	get_tree().quit()


func _snap(v: Variant) -> Variant:
	if v is Array:
		return (v as Array).map(_snap)
	return snappedf(v, 0.001)


func _material(id: String, tex: Dictionary, shader := "") -> ShaderMaterial:
	var path := "%s/%s.tres" % [OUT, id]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % (id if shader == "" else shader))
	for k: String in tex:
		m.set_shader_parameter(k, load(tex[k]))
	ResourceSaver.save(m, path)
	m.take_over_path(path)
	return m


func _mesh(raw: PackedByteArray, r: Dictionary, mat: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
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
	mesh.surface_set_material(0, mat)
	return mesh
