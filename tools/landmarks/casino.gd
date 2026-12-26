# Casino - builds the Golden Loper Casino (D-200, rebuilt D-216) into a LandmarkKit from data/landmarks/casino.json: the building's solids here,
# every room piece in tools/landmarks/casino/*.gd (shell, centre, islands, pit, bar, cage, salt_lick, entrance, lounge, outside, lights, wear), then the
# game nodes (scenes/casino/*.tscn) at their spots and scripts/casino/casino_room.gd, which runs the turntable, the wheel, sound and the probe.
# Local frame: origin = middle of the footprint at ground level, -z = the front. Depends on: LandmarkKit, CasinoRoomMesh, SignMaker, PropStream.
extends RefCounted

const DIR := "res://tools/landmarks/casino/"
const T := 0.35
const FAR := {"out": 260.0, "in": 45.0}


static func build(k: LandmarkKit, d: Dictionary) -> Dictionary:
	var hw := float(d.w) * 0.5
	var hd := float(d.d) * 0.5
	var h := float(d.h)
	var fy := float(d.floor_y)
	var dx := float(d.door[0])
	var dw := float(d.door[1]) * 0.5
	var wear := wear_of(d)   # D-217
	var mats: Dictionary = (load(DIR + "casino_materials.gd") as GDScript).make(d.materials, wear, fy)
	for id: String in mats:
		k._mats[id] = mats[id]
	k.block(Vector3(-hw, -0.4, -hd), Vector3(hw, fy, hd), "")   # solid only: the shell draws the carpet right on it
	k.block(Vector3(-hw - 0.2, h, -hd - 0.2), Vector3(hw + 0.2, h + 0.35, hd + 0.2), "roof")
	_wall_x(k, -hd, -hw, hw, h, [[dx - dw, dx + dw, float(d.door[2])]])
	_wall_x(k, hd, -hw, hw, h, [])
	for xs: float in [-1.0, 1.0]:
		k.block(Vector3(xs * hw - T * 0.5, -0.4, -hd), Vector3(xs * hw + T * 0.5, h, hd), "wall_out")
	for xs: float in [-1.0, 1.0]:  # door jambs through the wall
		k.block(Vector3(dx + xs * dw - 0.02, 0.0, -hd - 0.2), Vector3(dx + xs * dw + 0.02, float(d.door[2]), -hd + 0.2), "brass", false)
	var r := CasinoRoomMesh.new()
	if wear > 0.0:
		r.dead_share = 0.02 * minf(wear, 1.5)
		for id: String in mats:
			if mats[id] is ShaderMaterial and d.materials[id.trim_suffix("_out")].has("worn"):
				r.edge_mats[id] = true
	var props := PropStream.new()
	props.name = "Props"
	for part: String in ["shell", "centre", "islands", "pit", "bar", "cage", "salt_lick", "entrance", "lounge", "outside"]:
		if not FileAccess.file_exists(DIR + part + ".gd"):
			continue
		var s := load(DIR + part + ".gd") as GDScript
		r.frame = Transform3D.IDENTITY
		r.col = Color.WHITE
		r.uv2 = Vector2.ZERO
		match part:
			"shell":
				s.build(r, d)
			"centre":
				s.build(r, k, d, mats)
			_:
				s.build(r, k, d, props)
	var lights: int = (load(DIR + "lights.gd") as GDScript).build(r, k, d)
	if wear > 0.0:
		(load(DIR + "wear.gd") as GDScript).build(r, d, wear)
	var opts := {}
	for id: String in r.sts:
		opts[id] = {"visible_m": FAR.out if id.ends_with("_out") else FAR.in, "shadows": id.ends_with("_out") and not id.begins_with("glow")}
	var n_mesh := r.finish(k.root, mats, opts)
	k.root.add_child(props)
	var n := 0
	var themes: Array = d.slot_themes
	var slot := 0
	for t: Array in d.tables:
		var scene := load("res://scenes/casino/%s.tscn" % str(t[0])) as PackedScene
		var node := k.place(scene, Transform3D(Basis(Vector3.UP, deg_to_rad(float(t[3]))), Vector3(t[1], fy, t[2])), {}, "%s_%d" % [str(t[0]).to_pascal_case(), n])
		if str(t[0]) == "slot_machine":
			node.set_meta("theme", str(themes[slot % themes.size()]))
			node.set_meta("wear", wear)
			slot += 1
		n += 1
	if ResourceLoader.exists("res://scripts/casino/casino_room.gd"):
		var room := Node3D.new()
		room.name = "Room"
		room.set_script(load("res://scripts/casino/casino_room.gd"))
		k.root.add_child(room)
	print("casino: %d meshes, %d tris, %d bulbs, %d props" % [n_mesh, r.tris, r.bulb_n, props.props.size()])
	return {"tables": n, "lights": lights}


# D-217 strength of the light wear: data "wear".strength, 0 (as new) .. 2; anything else is an error and becomes 1.
static func wear_of(d: Dictionary) -> float:
	var v: Variant = d.get("wear", {}).get("strength", 0.0)
	if not (v is float or v is int) or float(v) < 0.0 or float(v) > 2.0:
		push_error("casino.json: wear.strength must be a number from 0 to 2, not %s" % str(v))
		return 1.0
	return float(v)


# A model from data/art/prop_catalog.json standing at `at` (its base on at.y), turned to yaw (radians), into the prop stream.
static func prop(ps: PropStream, id: String, at: Vector3, yaw := 0.0, sc := 1.0, vis := 32.0, shadows := false) -> void:
	var m: Dictionary = DataLoader.load_json("res://data/art/prop_catalog.json").models.get(id, {})
	if m.is_empty():
		push_warning("casino: no prop '%s'" % id)
		return
	var b := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc)
	var c: Array = m.centre
	ps.add(str(m.path), Transform3D(b.scaled(Vector3.ONE * float(m.get("base", 1.0))), at - b * Vector3(c[0], c[1], c[2])), shadows, vis)


static func _wall_x(k: LandmarkKit, at: float, x0: float, x1: float, y1: float, holes: Array) -> void:
	var s := x0
	for hl: Array in holes:
		k.block(Vector3(s, -0.4, at - T * 0.5), Vector3(float(hl[0]), y1, at + T * 0.5), "wall_out")
		k.block(Vector3(float(hl[0]), float(hl[2]), at - T * 0.5), Vector3(float(hl[1]), y1, at + T * 0.5), "wall_out")
		s = float(hl[1])
	k.block(Vector3(s, -0.4, at - T * 0.5), Vector3(x1, y1, at + T * 0.5), "wall_out")
