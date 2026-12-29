# BuildViaductCamps - D-227: what lies under the overpasses (run build_viaduct_camps.tscn directly, no internet): data/landmarks/viaduct_camps.json + the map's
# elevation -> world/landmarks/viaduct_<name>.scn, one per site: tents, tarps between the piers, wrecks of the car fleet, furniture, carts, signs, loot,
# lair markers, a dim lamp, and the truck that hangs over the edge of 2nd Avenue. Each must stand in data/map/landmarks.json at the same place (checked here;
# the lines to insert are printed). Run it before the cells are built: their walk map goes round what stands here. Log: tests/_look/viaduct_camps.txt.
# Depends on: CraterMesh, crater/camp.gd (tent), CarFleet, PropStream, SignMaker, viaduct_plan.gd (heights of the ground and of the decks).
extends Node

const DATA := "res://data/landmarks/viaduct_camps.json"
const Pen := preload("res://tools/landmarks/crater/crater_mesh.gd")
const Camp := preload("res://tools/landmarks/crater/camp.gd")
const RoadNet := preload("res://tools/map_import/road_net.gd")
const ViaductPlan := preload("res://tools/map_import/viaduct_plan.gd")
const LOOT := preload("res://scenes/loot_container.tscn")

var _field: HeightField
var _plan: ViaductPlan
var _root: Node3D
var _body: StaticBody3D
var _pen: Pen
var _props: PropStream
var _at := Vector2.ZERO
var _y0 := 0.0
var _bad := PackedStringArray()


func _ready() -> void:
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var tif := TiffReader.read_f32(FileAccess.get_file_as_bytes(str(cfg.elevation_path)))
	_field = HeightField.new(tif.width, tif.height, tif.values, DataLoader.load_json(str(cfg.elevation_path) + ".json").bbox, proj)
	var src := DataLoader.load_json(str(cfg.source_path))
	ViaductPlan.retag(src)
	_plan = ViaductPlan.new(RoadNet.read(src, proj), _field)
	_field.works = _plan
	var marks := DataLoader.load_json("res://data/map/landmarks.json")
	var d := DataLoader.load_json(DATA)
	var said := PackedStringArray()
	for id: String in d.sites:
		var s: Dictionary = d.sites[id]
		_at = Vector2(s.map[0], s.map[1])
		_y0 = snappedf(_field.sample(_at.x, _at.y), 0.001)
		var ll := proj.to_lat_lon(_at.x, _at.y)
		if not marks.has(id) or proj.to_local(float(marks[id].lat), float(marks[id].lon)).distance_to(_at) > 0.05:
			_bad.append("landmarks.json needs \"%s\": {\"lat\": %.9f, \"lon\": %.9f, \"rotation_deg\": 0.0, \"scene\": \"%s\"}" % [id, ll.x, ll.y, s.out_path])
		_build(id, s)
		_own(_root, _root)
		var packed := PackedScene.new()
		var err := packed.pack(_root)
		if err == OK:
			err = ResourceSaver.save(packed, str(s.out_path), ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			_bad.append("%s: %s" % [id, error_string(err)])
		said.append("%s: %d triangles, %d shapes, %d loot, %d enemies" % [id, _pen.tris, _body.get_child_count(), s.loot.size(), s.spawns.size()])
		_root.free()
	var out := "%s\n%s\n%d failure(s)" % ["\n".join(said), "\n".join(_bad), _bad.size()]
	print("CAMPS: " + out)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/viaduct_camps.txt", FileAccess.WRITE)
	f.store_string(out)
	f.close()
	get_tree().quit()


# A place on the ground, x / z from the origin; the frame leans with the slope when lean is set.
func _on(x: float, z: float, yaw: float, lift := 0.0, lean := false) -> Transform3D:
	var y := func(a: float, b: float) -> float: return _field.sample(_at.x + a, _at.y + b) - _y0
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	if lean:
		var n := Vector3(float(y.call(x - 1.2, z)) - float(y.call(x + 1.2, z)), 2.4, float(y.call(x, z - 1.2)) - float(y.call(x, z + 1.2))).normalized()
		b = Basis(Quaternion(Vector3.UP, n)) * b
	return Transform3D(b, Vector3(x, float(y.call(x, z)) + lift, z))


func _build(id: String, s: Dictionary) -> void:
	_root = Node3D.new()
	_root.name = id.to_pascal_case()
	_body = StaticBody3D.new()
	_body.name = "Collision"
	_root.add_child(_body)
	_pen = Pen.new()
	_pen.body = _body
	_pen.rng.seed = hash(id)
	_props = PropStream.new()
	for t: Array in s.tents:
		_pen.place(_on(t[0], t[1], t[2], 0.0, true))
		Camp.tent(_pen, t[3], t[4], t[5], t[6], t[7], t[8])
	for t: Array in s.tarps:
		_tarp(t)
	_pen.place(Transform3D.IDENTITY)
	var i := 0
	for c: Array in s.cars:
		_car(str(c[0]), c.slice(4), _on(c[1], c[2], c[3], 0.02, true), "v%d" % i)
		i += 1
	if s.has("hang"):
		_hang(s.hang)
	for p: Array in s.props:
		_prop(str(p[0]), _on(p[1], p[2], p[3], float(p[5]) if p.size() > 5 else 0.0), float(p[4]))
	i = 0
	for g: Array in s.signs:
		var y := _on(g[2], g[4], 0.0).origin.y
		SignMaker.make(_root, {"text": str(g[1]), "pos": [g[2], y + float(g[3]), g[4]], "yaw_deg": float(g[5]), "size": int(g[6]), "mount": "free" if str(g[0]) != "scrawl_plank" else "free", "visible_m": 40.0}, "Sign_%d" % i, str(g[0]))
		if str(g[0]) == "scrawl_plank":
			_pen.col = Color(0.33, 0.27, 0.21)
			_pen.tube(PackedVector3Array([Vector3(g[2], y - 0.3, g[4]), Vector3(g[2], y + float(g[3]) + 0.2, g[4])]), 0.04, "wood", 6)
		i += 1
	for l: Array in s.loot:
		var n := LOOT.instantiate() as Node3D
		n.name = "Loot_" + str(l[0])
		n.set("container_id", "%s_%s" % [id, l[0]])
		n.set("display_name", str(l[1]))
		n.set("loot_table", str(l[2]))
		n.set("kind", str(l[7]))
		n.set("size", Vector3(l[5][0], l[5][1], l[5][2]))
		n.transform = _on(l[3], l[4], l[6])
		_root.add_child(n)
	i = 0
	for e: Array in s.spawns:
		var m := Marker3D.new()
		m.name = "%s_%d" % [id, i]
		m.transform = _on(e[1], e[2], 0.0, 0.08)
		m.set_meta("enemy", str(e[0]))
		m.add_to_group("lair_spawns", true)
		_root.add_child(m)
		i += 1
	i = 0
	for l: Array in s.lamps:  # a storm lantern somebody keeps filled
		var o := OmniLight3D.new()
		o.name = "Lamp_%d" % i
		o.position = Vector3(l[0], _on(l[0], l[2], 0.0).origin.y + float(l[1]), l[2])
		o.light_color = Color(1.0, 0.72, 0.42)
		o.light_energy = 1.1
		o.omni_range = 7.0
		o.shadow_enabled = false
		o.distance_fade_enabled = true
		o.distance_fade_begin = 40.0
		o.distance_fade_length = 15.0
		_root.add_child(o)
		i += 1
	_props.name = "Props"
	_root.add_child(_props)
	_pen.finish(_root, _materials(), {"*": {"visible_m": 140.0, "shadows": true}})


# A tarp on two poles, tied down at the back.
func _tarp(t: Array) -> void:
	var w := float(t[3]) * 0.5
	var dep := float(t[4]) * 0.5
	_pen.place(_on(t[0], t[1], t[2]))
	_pen.col = Color(0.20, 0.30, 0.42) if _pen.rng.randf() < 0.5 else Color(0.34, 0.35, 0.24)
	var rows := []
	for i in 5:
		var z := lerpf(-dep, dep, i / 4.0)
		var row := []
		for j in 7:
			var x := lerpf(-w, w, j / 6.0)
			var sag := sin(PI * j / 6.0) * 0.28 * sin(PI * (i * 0.8 + 0.4) / 4.0)
			row.append(Vector3(x * (1.0 - 0.02 * i), lerpf(float(t[5]), float(t[6]), i / 4.0) - sag, z))
		rows.append(row)
	_pen.sheet(rows, "cloth")
	_pen.col = Color(0.35, 0.29, 0.22)
	for x: float in [-w, w]:
		_pen.stick(PackedVector3Array([Vector3(x, -0.2, -dep), Vector3(x * 1.01, float(t[5]) + 0.08, -dep)]), 0.05, 0.035, "wood")
		_pen.stick(PackedVector3Array([Vector3(x, -0.2, dep), Vector3(x * 1.01, float(t[6]) + 0.08, dep)]), 0.045, 0.035, "wood")
		_pen.solid_box(Vector3(x - 0.06, 0.0, -dep - 0.06), Vector3(x + 0.06, float(t[5]), -dep + 0.06))


func _car(key: String, look: Array, xf: Transform3D, label: String) -> void:
	for m in CarFleet.nodes(CarFleet.fixed(look, key), xf, label):
		_root.add_child(m)
	for b: CollisionShape3D in CarFleet.colliders(key, xf, label):
		_body.add_child(b)


# Nose first through the parapet: it lies on the edge of the deck, hind wheels in the air.
func _hang(h: Array) -> void:
	var v: Dictionary = _plan.all.filter(func(e: Dictionary) -> bool: return e.id == str(h[0]))[0]
	var p: Array = ViaductPlan.point(v, float(h[1]))
	var east := Vector2(-(p[1] as Vector2).y, (p[1] as Vector2).x)
	var out := Vector3(east.x, 0, east.y).rotated(Vector3.UP, 0.12)
	var edge: Vector2 = p[0] + east * float(h[2])
	var y := ViaductPlan.top(v, float(h[1])) + 0.26 - _y0
	var tip := deg_to_rad(23.0)
	var fwd := (out * cos(tip) - Vector3.UP * sin(tip)).normalized()
	var right := Vector3.UP.cross(out).normalized()
	var xf := Transform3D(Basis(right, fwd.cross(right).normalized(), fwd), Vector3(edge.x - _at.x, y, edge.y - _at.y) + fwd * 0.9)
	_car(str(h[3]), h.slice(4), xf, "hang")
	_pen.place(Transform3D.IDENTITY)
	_pen.col = Color(0.30, 0.19, 0.13)
	for k in 5:  # what is left of the rail, bent out under it
		var a := Vector3(edge.x - _at.x, y - 0.1, edge.y - _at.y) + right * lerpf(-2.6, 2.6, k / 4.0)
		var c := a + out * _pen.rng.randf_range(0.6, 1.7) + Vector3.DOWN * _pen.rng.randf_range(0.3, 1.5) + right * _pen.rng.randf_range(-0.6, 0.6)
		_pen.tube(PackedVector3Array([a - out * 0.2, a + out * 0.35, c]), 0.03, "metal", 5)


func _prop(id: String, xf: Transform3D, sc: float) -> void:
	var m: Dictionary = DataLoader.load_json("res://data/art/prop_catalog.json").models.get(id, {})
	if m.is_empty():
		_bad.append("no prop '%s'" % id)
		return
	var c: Array = m.centre
	var b := xf.basis.orthonormalized().scaled(Vector3.ONE * sc)
	_props.add(str(m.path), Transform3D(b.scaled(Vector3.ONE * float(m.get("base", 1.0))), xf.origin - b * Vector3(c[0], c[1], c[2])), true, 60.0)
	var s: Array = m.size
	if float(s[1]) * sc > 0.45 and maxf(float(s[0]), float(s[2])) * sc > 0.4:
		_pen.place(xf)
		_pen.solid(Transform3D(Basis(), Vector3(0, float(s[1]) * sc * 0.5, 0)), Vector3(s[0], s[1], s[2]) * sc)
		_pen.place(Transform3D.IDENTITY)


func _materials() -> Dictionary:
	var out := {}
	var looks := {
		"metal": {"worn": "paint_metal", "color": [1, 1, 1], "rust": 0.6, "peel": 0.3, "grime": 0.6, "dust": 0.6, "drips": 0.4, "roughness": 0.8, "under": [0.33, 0.25, 0.19]},
		"cloth": {"worn": "canvas", "color": [1, 1, 1], "grime": 0.7, "rings": 0.5, "dust": 0.5},
		"wood": {"worn": "wood", "color": [1, 1, 1], "grime": 0.4, "dust": 0.5, "cracks": 0.4}}
	for id: String in looks:
		var m := WornMaterials.make(str(looks[id].worn), looks[id], [-40.0], 1.15)
		m.shader = load("res://shaders/worn_tint.gdshader")
		out[id] = m
	return out


func _own(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		if c.scene_file_path == "":
			_own(c, owner_node)
