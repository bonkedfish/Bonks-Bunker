# CellWeigh - D-213: what a saved world cell is made of (bytes per resource kind and node). Args: --cell=<res path>.
# Output tests/_look/cell_weigh.txt. Depends on: nothing.
extends Node


func _ready() -> void:
	var path := "res://world/generated/cells/cell_18_3.scn"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cell="):
			path = a.trim_prefix("--cell=")
	var ps := load(path) as PackedScene
	var root := ps.instantiate()
	var by := {}
	var seen := {}
	_walk(root, root, by, seen)
	var rows: Array = []
	for k: String in by:
		rows.append([by[k][1], by[k][0], k])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var f := FileAccess.open("res://tests/_look/cell_weigh.txt", FileAccess.WRITE)
	for r: Array in rows.slice(0, 40):
		f.store_line("%8.0f KB raw  x%d  %s" % [r[0] / 1024.0, r[1], r[2]])
	f.close()
	get_tree().quit()


func _walk(n: Node, root: Node, by: Dictionary, seen: Dictionary) -> void:
	var where := str(root.get_path_to(n)).get_slice("/", 0) + "/" + n.get_class()
	for p in n.get_property_list():
		if p.usage & PROPERTY_USAGE_STORAGE == 0:
			continue
		var v: Variant = n.get(p.name)
		if v is Resource and not seen.has(v):
			seen[v] = true
			_nested(v, where, by, seen)
			_add(by, where + " " + v.get_class() + (" (external)" if v.resource_path != "" and not "::" in v.resource_path else ""), _bytes(v))
		elif typeof(v) >= TYPE_PACKED_BYTE_ARRAY:
			_add(by, where + " ." + p.name, var_to_bytes(v).size())
	for c in n.get_children():
		_walk(c, root, by, seen)


func _nested(r: Resource, where: String, by: Dictionary, seen: Dictionary) -> void:
	for p in r.get_property_list():
		if p.usage & PROPERTY_USAGE_STORAGE == 0:
			continue
		var v: Variant = r.get(p.name)
		if v is Resource and not seen.has(v):
			seen[v] = true
			var ext: bool = v.resource_path != "" and not "::" in v.resource_path
			if not ext:
				_nested(v, where, by, seen)
				_add(by, where + " > " + r.get_class() + "." + p.name + " " + v.get_class(), _bytes(v))
		elif typeof(v) >= TYPE_DICTIONARY and r is ArrayMesh:
			_add(by, where + " mesh raw ." + p.name, var_to_bytes(v).size())


func _bytes(r: Resource) -> int:
	if r is ArrayMesh:
		var s := 0
		for i in (r as ArrayMesh).get_surface_count():
			for a in (r as ArrayMesh).surface_get_arrays(i):
				if a != null:
					s += var_to_bytes(a).size()
		return s
	var t := 0
	for p in r.get_property_list():
		if p.usage & PROPERTY_USAGE_STORAGE and not p.name in ["resource_path", "script"]:
			var v: Variant = r.get(p.name)
			if not v is Object:
				t += var_to_bytes(v).size()
			elif v is Image:
				t += (v as Image).get_data().size()
	return t


func _add(by: Dictionary, k: String, b: int) -> void:
	var r: Array = by.get_or_add(k, [0, 0])
	r[0] += 1
	r[1] += b
