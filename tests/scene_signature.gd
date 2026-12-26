# SceneSignature - D-218 prints one hash of everything in a saved landmark (nodes, places, groups, metas, meshes, materials, shapes, exported values), without
# the random ids Godot writes into .scn files: two builds that look and behave the same give the same line.
# Run: Godot --headless --path . res://tests/scene_signature.tscn -- --scene=<path> [--scene=<path> ...]. Depends on: nothing.
extends Node


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			var path := a.trim_prefix("--scene=")
			var n := (load(path) as PackedScene).instantiate()
			var out := PackedStringArray()
			_node(n, "", out)
			print("SIGNATURE %s %d lines %s" % ["\n".join(out).sha256_text().left(20), out.size(), path])
			n.free()
	get_tree().quit()


func _node(n: Node, at: String, out: PackedStringArray) -> void:
	out.append("%s/%s %s %s %s" % [at, _name(n), n.get_class(), n.get_groups(), n.get_meta_list().map(func(m: StringName) -> String: return "%s=%s" % [m, n.get_meta(m)])])
	_values(n, at, out)
	for c in n.get_children():
		_node(c, at + "/" + _name(n), out)


# Unnamed nodes get a running number that depends on what was built before.
func _name(n: Node) -> String:
	return str(n.name).get_slice("@", 1) if str(n.name).begins_with("@") else str(n.name)


func _values(o: Object, at: String, out: PackedStringArray) -> void:
	for p: Dictionary in o.get_property_list():
		if not (int(p.usage) & PROPERTY_USAGE_STORAGE) or str(p.name) in ["resource_path", "resource_scene_unique_id", "owner", "name", "script"]:
			continue
		out.append("%s.%s=%s" % [at, p.name, _text(o.get(p.name), at + "." + str(p.name))])


func _text(v: Variant, at: String) -> String:
	if v is Resource:
		if v is Mesh:
			var h := HashingContext.new()
			h.start(HashingContext.HASH_SHA256)
			for i in (v as Mesh).get_surface_count():
				h.update(var_to_bytes((v as Mesh).surface_get_arrays(i)))
			return h.finish().hex_encode()
		if str(v.resource_path) != "" and not str(v.resource_path).contains("::"):
			return str(v.resource_path)
		var sub := PackedStringArray()
		_values(v, at, sub)
		return "\n".join(sub).sha256_text()
	if v is Array:
		return str((v as Array).map(func(x: Variant) -> String: return _text(x, at)))
	return var_to_str(v) if not v is Object else str((v as Object).get_class())
