# CollectShaders - D-221 F: walks through the running game (every landmark, streets, night, rain, a gun fight's effects) and gathers one example of every different shader
# and vertex layout in use into scenes/warm/<number>.scn, a file per shader. Two things use that scene: the export (Godot's shader baker compiles the shaders of every material
# it finds in saved scenes, so also the ones our scripts make while playing), and ShaderWarm (builds the pipelines behind the start screen).
# Run on the PC in a window, about 5 min, after new shaders / materials / landmarks and before a release. No Vulkan / Direct3D difference.
# Also a report for "which materials make their own shader": tests/_look/shaders.txt (how many materials per shader, where from).
# Materials are copied without their pictures; meshes are one triangle. Depends on: tests/look_bench.gd, ShaderWarm (kinds), Graphics.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const OUT := "res://scenes/warm"
const REPORT := "res://tests/_look/shaders.txt"

var _shaders := {}  # code hash -> [material copy, materials seen, first place, short name]
var _pairs := {}    # "hash|format|primitive" -> [hash, format, primitive]
var _process := {}  # hash -> particle process material
var _seen := {}     # material instance ids
var _say := PackedStringArray()


func _ready() -> void:
	_files()
	await _saved()
	var b := Bench.new()
	add_child(b)
	await b.start("zz shaders", "shaders")
	_scan("start")
	var spots := ["street", "downtown", "mid", "country"]
	for s: String in spots:
		await b.spot(s)
		_scan(s)
	var marks: Array = DataLoader.load_json("res://data/map/landmarks.json").keys()
	for m: String in marks:
		var lm := get_tree().root.find_child(m, true, false) as Node3D
		if lm == null:
			continue
		await b.go(lm.global_transform * Vector3(0, 1.5, 0))
		await get_tree().create_timer(4.0).timeout
		_scan(m)
	b.hour(23.0)
	b.weather("storm", true)
	await b.spot("downtown")
	_scan("night and storm")
	for s: String in ["acid", "snow", "tornado"]:  # D-224 flakes, steam, the funnel
		b.weather(s, true)
		await get_tree().create_timer(3.0).timeout
		_scan(s)
	b.weather("clear", true)
	for tier: String in ["low", "medium", "high"]:
		Graphics.choice = tier
		Graphics._apply()
		await get_tree().create_timer(3.0).timeout
		_scan("tier " + tier)
	_save()
	_report()
	SaveStore.delete(b.main.saves.world_slug)
	get_tree().quit()


# Every shader file of the game, met or not.
func _files() -> void:
	for f in DirAccess.get_files_at("res://shaders"):
		if f.ends_with(".gdshader"):
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/" + f)
			_take(m, "shaders/" + f, 0, Mesh.PRIMITIVE_TRIANGLES)


# What saved scenes bring along: their own materials are loaded with them, also those that a script swaps for others a moment later
# (the vendors' stands, the casino's, people's). 88 ms each, every time.
func _saved() -> void:
	var list := []
	for dir: String in ["res://world/vendors", "res://world/landmarks", "res://world/landmarks/places", "res://world/landmarks/places/floors", "res://world/generated/landmark_shells", "res://world/generated/cells"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".scn") or f.ends_with(".tscn"):
				list.append(dir + "/" + f)
	var rx := RegEx.create_from_string("res://[^\"]+\\.(glb|fbx|scn|tscn|gltf)")
	for m in rx.search_all(FileAccess.get_file_as_string("res://data/art/character_models.json")):
		if not list.has(m.get_string()):
			list.append(m.get_string())
	for path: String in list:
		var before := _shaders.size()
		_step(path)
		var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene if ResourceLoader.exists(path) else null
		if ps == null:
			continue
		var n := ps.instantiate()
		_scan(path.get_file(), n, true)
		n.free()
		if _shaders.size() > before:
			_say.append("%-34s +%d shaders" % [path.get_file(), _shaders.size() - before])
		await get_tree().process_frame


# Where it is, for whoever waits (and which file it was, if it dies).
func _step(what: String) -> void:
	var f := FileAccess.open("res://tests/_look/shaders_progress.txt", FileAccess.WRITE)
	f.store_line("%s  %s  %d shaders" % [Time.get_time_string_from_system(), what, _shaders.size()])


func _scan(place: String, root: Node = null, quiet := false) -> void:
	if not quiet:
		_step(place)
	var before := _shaders.size()
	for n: Node in ([root] if root else []) + (root if root else get_tree().root).find_children("*", "", true, false):
		if n is MeshInstance3D and n.mesh:
			_mesh(n.mesh, n, place, func(i: int) -> Material: return n.get_active_material(i))
		elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
			_mesh(n.multimesh.mesh, n, place, func(i: int) -> Material: return n.material_override if n.material_override else n.multimesh.mesh.surface_get_material(i))
		elif n is GPUParticles3D:
			if n.process_material:
				_process[_code(n.process_material)] = _bare(n.process_material)
			for i in n.draw_passes:
				if n.get_draw_pass_mesh(i):
					var mesh: Mesh = n.get_draw_pass_mesh(i)
					_mesh(mesh, n, place, func(k: int) -> Material: return n.material_override if n.material_override else mesh.surface_get_material(k))
		elif n is CanvasItem and n.material:
			_take(n.material, place, 0, Mesh.PRIMITIVE_TRIANGLES)
	if quiet:
		return
	_say.append("%-24s +%d shaders, %d in all, %d with their vertex layouts" % [place, _shaders.size() - before, _shaders.size(), _pairs.size()])


func _mesh(mesh: Mesh, n: GeometryInstance3D, place: String, of: Callable) -> void:
	for i in mesh.get_surface_count():
		var am := mesh as ArrayMesh
		var format := int(am.surface_get_format(i)) if am else 0
		var prim := am.surface_get_primitive_type(i) if am else Mesh.PRIMITIVE_TRIANGLES
		_take(of.call(i), place, format, prim)
		_take(n.material_overlay, place, format, prim)


func _take(m: Material, place: String, format: int, prim: int) -> void:
	while m:
		var h := _code(m)
		if h != 0:
			if not _shaders.has(h):
				_shaders[h] = [_bare(m), 0, place, _label(m)]
			if not _seen.has(m.get_instance_id()):
				_seen[m.get_instance_id()] = true
				_shaders[h][1] += 1
			_pairs["%d|%d|%d" % [h, format, prim]] = [h, format, prim]
		m = m.next_pass


# Which shader a material runs on. Godot writes the shader of a StandardMaterial3D / ParticleProcessMaterial from its switches (on / off, kinds, channels), never
# from its numbers and colours; particles also from which curves they have.
func _code(m: Material) -> int:
	if m is ShaderMaterial:
		return m.shader.code.hash() if m.shader else 0
	var key := PackedStringArray([m.get_class()])
	for p: Dictionary in m.get_property_list():
		if not (p.usage & PROPERTY_USAGE_STORAGE) or p.name.begins_with("metadata/") or p.name in ["render_priority", "resource_local_to_scene", "heightmap_min_layers", "heightmap_max_layers"]:
			continue
		if p.type == TYPE_BOOL or p.type == TYPE_INT:
			key.append(str(m.get(p.name)))
		elif p.type == TYPE_OBJECT and m is ParticleProcessMaterial:
			key.append(str(m.get(p.name) != null))
	return ",".join(key).hash()


# A copy without pictures: the same shader, no memory.
func _bare(m: Material) -> Material:
	if m is ShaderMaterial:
		var s := ShaderMaterial.new()
		s.shader = m.shader
		return s
	var c := m.duplicate() as Material
	c.next_pass = null
	for p: Dictionary in c.get_property_list():
		if p.type == TYPE_OBJECT and p.usage & PROPERTY_USAGE_STORAGE and p.name != "script" and c.get(p.name) is Texture2D and not c is ParticleProcessMaterial:
			c.set(p.name, null)
	return c


func _label(m: Material) -> String:
	if m is ShaderMaterial:
		return m.shader.resource_path.get_file() if m.shader.resource_path != "" else "made by a script (%d letters)" % m.shader.code.length()
	var on := PackedStringArray([m.get_class()])
	var plain: Object = ClassDB.instantiate(m.get_class())
	for p: Dictionary in m.get_property_list():
		if (p.type == TYPE_BOOL or p.type == TYPE_INT) and p.usage & PROPERTY_USAGE_STORAGE and p.name != "render_priority" and m.get(p.name) != plain.get(p.name):
			on.append("%s %s" % [p.name, m.get(p.name)])
	return " ".join(on)


func _save() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for f in DirAccess.get_files_at(OUT):
		DirAccess.remove_absolute(OUT + "/" + f)
	var meshes := {}
	var i := 0
	for h: int in _shaders:
		var root := Node3D.new()
		root.name = "Warm"
		for k: String in _pairs:
			var p: Array = _pairs[k]
			if p[0] != h:
				continue
			var mk := "%d|%d" % [p[1], p[2]]
			if not meshes.has(mk):
				meshes[mk] = ShaderWarm.triangle(p[1], p[2])
			_add(root, ShaderWarm.holder(_shaders[h][0], meshes[mk]))
		i = _write(root, i)
	for h: int in _process:
		var root := Node3D.new()
		root.name = "Warm"
		_add(root, ShaderWarm.particles(_process[h]))
		i = _write(root, i)
	_say.append("%s: %d files" % [OUT, i])


func _write(root: Node, i: int) -> int:
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err == OK and root.get_child_count() > 0:
		err = ResourceSaver.save(ps, "%s/%03d.scn" % [OUT, i], ResourceSaver.FLAG_COMPRESS)
		i += 1
	if err != OK:
		_say.append("FAIL %d: %s" % [i, error_string(err)])
	root.free()
	return i


func _add(root: Node, n: Node) -> void:
	if n:
		root.add_child(n)
		n.owner = root


func _report() -> void:
	var rows := _shaders.values()
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var made := rows.filter(func(r: Array) -> bool: return not str(r[3]).ends_with(".gdshader")).size()
	_say.append("\n%d materials use %d shaders (%d from files, %d built by Godot or a script), %d particle shaders" % [_seen.size(), rows.size(), rows.size() - made, made, _process.size()])
	for r: Array in rows:
		_say.append("%6d  %-60s first at %s" % [r[1], r[3], r[2]])
	var f := FileAccess.open(REPORT, FileAccess.WRITE)
	f.store_string("\n".join(_say) + "\n")
	f.close()
	print("\n".join(_say.slice(-rows.size() - 60)))
