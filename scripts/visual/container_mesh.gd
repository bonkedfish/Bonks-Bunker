# ContainerMesh — session 12-11 job 3: the look of a loot container (every LootContainer with a Mesh child), built
# in code from its kind and size instead of a flat-coloured box. Kinds, the keywords in a container's name that pick
# them, colours, wear ranges and sounds: data/art/containers.json (by string ID). Every kind is a few panels with
# believable parts - hollow bodies with shelves, doors / lids / drawers on hinges or slides, handles, latches, vents,
# hasps, corner bands, a dial - and some have contents you can see (cans and boxes on shelves, bottles in a fridge,
# tools in a toolbox, junk in a bin). One shared shaders/prop_wear.gdshader material for all of them (they batch);
# the placement's seed picks its paint from the kind's palette and its wear / rust / dirt (instance uniforms) and one
# of four content layouts. Meshes are cached per kind + size + layout, so repeated containers share one mesh.
# build() returns {body: ArrayMesh, parts: [{mesh, pivot, axis, angle} | {mesh, pivot, slide}]}; the model's front
# is +Z, its base at y 0. Vertex layout for the shader: COLOR.rgb part colour, COLOR.a part kind (0 painted metal,
# 0.33 wood, 0.66 plastic / fabric, 1 bare metal), UV2.x 1 on panel border bands, UV2.y 1 = takes the paint colour.
# Depends on: DataLoader, shaders/prop_wear.gdshader.
class_name ContainerMesh
extends RefCounted

const DATA_PATH := "res://data/art/containers.json"
const PAINTED := 0.0
const WOOD := 0.33
const SOFT := 0.66
const METAL := 1.0

static var _data: Dictionary = {}
static var _cache: Dictionary = {}
static var _material: ShaderMaterial

var _st: SurfaceTool
var _body: SurfaceTool  # the body's tool; a part's _end() goes back to it
var _rng := RandomNumberGenerator.new()


static func data() -> Dictionary:
	if _data.is_empty():
		_data = DataLoader.load_json(DATA_PATH)
	return _data


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://shaders/prop_wear.gdshader")
	return _material


# The kind a container's name asks for (first kind in order with a keyword among the name's words), else the default.
static func kind_for(display_name: String) -> String:
	var n := " "
	for ch in display_name.to_lower():  # whole words only ("bin" is not in "cabinet")
		n += ch if (ch >= "a" and ch <= "z") or ch == "&" else " "
	n += " "
	var d := data()
	for k: String in d.get("order", []):
		for w: String in (d.kinds[k] as Dictionary).get("words", []):
			if n.contains(" " + w + " "):
				return k
	return str(d.get("default", "cabinet"))


static func build(kind: String, size: Vector3, layout: int) -> Dictionary:
	var key := "%s|%d|%d|%d|%d" % [kind, roundi(size.x * 100), roundi(size.y * 100), roundi(size.z * 100), layout]
	if _cache.has(key):
		return _cache[key]
	var b := ContainerMesh.new()
	b._rng.seed = hash(key)
	var out := b._build(kind, size, layout)
	_cache[key] = out
	return out


func _build(kind: String, s: Vector3, layout: int) -> Dictionary:
	var parts: Array = []
	_begin()
	_body = _st
	match kind:
		"locker":
			parts = _locker(s)
		"fridge":
			parts = _fridge(s, layout)
		"toolbox":
			parts = _toolbox(s, layout)
		"crate":
			parts = _crate(s, layout)
		"safe":
			parts = _safe(s)
		"shelf":
			_shelf(s, layout)
		"desk":
			parts = _desk(s)
		"machine":
			_machine(s, layout)
		"bin":
			parts = _bin(s, layout)
		"bag":
			_bag(s)
		"cabinet":
			parts = _cabinet(s, layout)
		_:
			_box(Vector3(0, s.y * 0.5, 0), s, Color.WHITE, PAINTED, true)
	_st = _body
	return {"body": _end(), "parts": parts}


# --- kinds (front +Z, base y 0) ---------------------------------------------------------------------

func _locker(s: Vector3) -> Array:
	var n := maxi(1, roundi(s.x / 0.38))
	var dw := s.x / n
	var t := 0.018
	_hollow(s, t, PAINTED, true)
	for i in n - 1:  # partitions between the bays
		var x := -s.x * 0.5 + dw * (i + 1)
		_box(Vector3(x, s.y * 0.5, 0), Vector3(t, s.y - 2 * t, s.z - t), Color.WHITE, PAINTED, true)
	_box(Vector3(0, 0.05, s.z * 0.5 - 0.01), Vector3(s.x, 0.1, 0.02), Color(0.12, 0.12, 0.12), PAINTED, false)  # kick plate
	for i in n:  # a shelf and a hook rail in each bay
		var cx := -s.x * 0.5 + dw * (i + 0.5)
		_box(Vector3(cx, s.y * 0.8, 0), Vector3(dw - t * 2, t, s.z - 2 * t), Color.WHITE, PAINTED, true)
	for i in range(1, n):  # the other bays' doors stay shut (part of the body - one draw)
		_locker_door(Vector3(-s.x * 0.5 + dw * i, 0, s.z * 0.5), dw, s, t)
	_begin()
	_locker_door(Vector3.ZERO, dw, s, t)
	return [{"mesh": _end(), "pivot": Vector3(-s.x * 0.5, 0, s.z * 0.5), "axis": Vector3.UP, "angle": -1.75}]


func _locker_door(o: Vector3, dw: float, s: Vector3, t: float) -> void:
	var door := Vector3(dw - 0.006, s.y - 0.14, t)
	_box(o + Vector3(dw * 0.5, 0.11 + door.y * 0.5, t * 0.5), door, Color.WHITE, PAINTED, true)
	for v in 4:  # vent slits
		_box(o + Vector3(dw * 0.5, s.y - 0.22 - v * 0.035, t + 0.002), Vector3(dw * 0.5, 0.012, 0.004), Color(0.05, 0.05, 0.05), PAINTED, false)
	_box(o + Vector3(dw - 0.06, s.y * 0.52, t + 0.012), Vector3(0.025, 0.12, 0.02), Color(0.7, 0.7, 0.72), METAL, false)  # latch
	_box(o + Vector3(dw * 0.5, s.y - 0.12, t + 0.003), Vector3(0.06, 0.03, 0.004), Color(0.85, 0.82, 0.7), SOFT, false)  # number


func _fridge(s: Vector3, layout: int) -> Array:
	var t := 0.05
	_hollow(s, t, PAINTED, true)
	var liner := Color(0.86, 0.87, 0.85)
	_box(Vector3(0, s.y * 0.5, -s.z * 0.5 + t + 0.003), Vector3(s.x - 2 * t, s.y - 2 * t, 0.006), liner, SOFT, false)
	var freezer := s.y > 1.3
	var split := s.y * 0.68 if freezer else s.y
	if freezer:
		_box(Vector3(0, split, 0), Vector3(s.x - 2 * t, 0.04, s.z - t), liner, SOFT, false)
	for k in 2:  # wire shelves
		var y := (split - t) * (0.35 + 0.3 * k) + t
		_box(Vector3(0, y, 0), Vector3(s.x - 2 * t, 0.008, s.z - 2 * t), Color(0.75, 0.75, 0.76), METAL, false)
		_contents(Vector3(0, y + 0.004, 0), Vector2(s.x - 2 * t - 0.04, s.z - 2 * t - 0.06), 0.22, layout * 7 + k, "bottles")
	_box(Vector3(0, 0.03, s.z * 0.5 - 0.02), Vector3(s.x - 0.04, 0.06, 0.03), Color(0.1, 0.1, 0.1), SOFT, false)  # grille
	var parts: Array = []
	_begin()
	var dh := split - 0.08
	_box(Vector3(s.x * 0.5, 0.07 + dh * 0.5, 0.025), Vector3(s.x - 0.004, dh, 0.05), Color.WHITE, PAINTED, true)
	_box(Vector3(s.x * 0.5, 0.07 + dh * 0.5, -0.004), Vector3(s.x - 0.06, dh - 0.06, 0.008), Color(0.2, 0.2, 0.2), SOFT, false)  # gasket
	_box(Vector3(s.x - 0.05, 0.07 + dh * 0.62, 0.07), Vector3(0.025, minf(0.5, dh * 0.45), 0.03), Color(0.72, 0.72, 0.74), METAL, false)
	parts.append({"mesh": _end(), "pivot": Vector3(-s.x * 0.5, 0, s.z * 0.5), "axis": Vector3.UP, "angle": -1.9})
	if freezer:
		_begin()
		var fh := s.y - split - 0.02
		_box(Vector3(s.x * 0.5, split + 0.01 + fh * 0.5, 0.025), Vector3(s.x - 0.004, fh - 0.01, 0.05), Color.WHITE, PAINTED, true)
		_box(Vector3(s.x - 0.05, split + fh * 0.35, 0.07), Vector3(0.025, minf(0.22, fh * 0.5), 0.03), Color(0.72, 0.72, 0.74), METAL, false)
		parts.append({"mesh": _end(), "pivot": Vector3(-s.x * 0.5, 0, s.z * 0.5), "axis": Vector3.UP, "angle": 0.0})
	return parts


func _toolbox(s: Vector3, layout: int) -> Array:
	var lid_h := s.y * 0.32
	var body := Vector3(s.x, s.y - lid_h, s.z)
	_open_box(body, 0.012, PAINTED, true)
	_box(Vector3(0, body.y * 0.78, 0), Vector3(s.x - 0.03, 0.006, s.z - 0.03), Color(0.25, 0.25, 0.26), PAINTED, false)  # tray
	_contents(Vector3(0, body.y * 0.78 + 0.003, 0), Vector2(s.x - 0.06, s.z - 0.05), 0.05, layout, "tools")
	for sx in [-1.0, 1.0]:  # latches
		_box(Vector3(sx * s.x * 0.3, body.y - 0.015, s.z * 0.5 + 0.006), Vector3(0.035, 0.05, 0.012), Color(0.72, 0.72, 0.74), METAL, false)
	_begin()
	_box(Vector3(0, lid_h * 0.5, s.z * 0.5), Vector3(s.x + 0.004, lid_h, s.z + 0.004), Color.WHITE, PAINTED, true)
	var hw := minf(s.x * 0.45, 0.25)
	_box(Vector3(0, lid_h + 0.035, s.z * 0.5), Vector3(hw, 0.015, 0.025), Color(0.12, 0.12, 0.12), SOFT, false)  # handle grip
	for sx in [-1.0, 1.0]:
		_box(Vector3(sx * hw * 0.5, lid_h + 0.018, s.z * 0.5), Vector3(0.012, 0.035, 0.02), Color(0.7, 0.7, 0.72), METAL, false)
	return [{"mesh": _end(), "pivot": Vector3(0, body.y, -s.z * 0.5), "axis": Vector3.RIGHT, "angle": -1.45}]


func _crate(s: Vector3, layout: int) -> Array:
	var lid_t := minf(0.05, s.y * 0.15)
	var body := Vector3(s.x, s.y - lid_t, s.z)
	var wood := Color(0.55, 0.42, 0.28) if layout % 2 == 0 else Color(0.42, 0.44, 0.3)
	_open_box(body, 0.022, WOOD, false, wood)
	var slats := maxi(2, roundi(body.y / 0.12))
	for i in slats:  # slat gaps on the long sides
		var y := body.y * (i + 0.5) / slats
		for sz in [-1.0, 1.0]:
			_box(Vector3(0, y + body.y * 0.5 / slats - 0.004, sz * (s.z * 0.5 + 0.001)), Vector3(s.x - 0.02, 0.008, 0.004), wood * 0.45, WOOD, false)
	for cx in [-1.0, 1.0]:  # metal corner bands
		for cz in [-1.0, 1.0]:
			_box(Vector3(cx * (s.x * 0.5 - 0.02), body.y * 0.5, cz * (s.z * 0.5 + 0.002)), Vector3(0.05, body.y, 0.006), Color(0.3, 0.3, 0.3), PAINTED, false)
	_contents(Vector3(0, 0.022, 0), Vector2(s.x - 0.07, s.z - 0.07), body.y * 0.45, layout, "boxes")
	_begin()
	_box(Vector3(0, lid_t * 0.5, s.z * 0.5), Vector3(s.x + 0.006, lid_t, s.z + 0.006), wood, WOOD, false)
	for cx in [-0.3, 0.3]:  # battens
		_box(Vector3(cx * s.x, lid_t + 0.008, s.z * 0.5), Vector3(0.06, 0.016, s.z - 0.02), wood * 0.85, WOOD, false)
	_box(Vector3(0, lid_t * 0.4, s.z + 0.006), Vector3(0.05, 0.05, 0.01), Color(0.6, 0.6, 0.6), METAL, false)  # hasp
	return [{"mesh": _end(), "pivot": Vector3(0, body.y, -s.z * 0.5), "axis": Vector3.RIGHT, "angle": -1.45}]  # stops short of the wall


func _safe(s: Vector3) -> Array:
	var t := minf(0.08, s.x * 0.15)
	_hollow(s, t, PAINTED, true)
	_box(Vector3(0, s.y * 0.45, 0), Vector3(s.x - 2 * t, 0.01, s.z - 2 * t), Color(0.3, 0.3, 0.3), PAINTED, false)
	_contents(Vector3(0, s.y * 0.45 + 0.005, 0), Vector2(s.x - 2 * t - 0.04, s.z - 2 * t - 0.04), 0.1, 3, "boxes")
	_begin()
	_box(Vector3(s.x * 0.5, s.y * 0.5, t * 0.5), Vector3(s.x - 0.01, s.y - 0.01, t), Color.WHITE, PAINTED, true)
	_box(Vector3(s.x * 0.5, s.y * 0.6, t + 0.015), Vector3(0.09, 0.09, 0.03), Color(0.75, 0.74, 0.7), METAL, false)  # dial
	_box(Vector3(s.x * 0.5, s.y * 0.6, t + 0.032), Vector3(0.05, 0.05, 0.006), Color(0.1, 0.1, 0.1), PAINTED, false)
	_box(Vector3(s.x * 0.75, s.y * 0.42, t + 0.03), Vector3(0.14, 0.022, 0.022), Color(0.75, 0.74, 0.7), METAL, false)  # handle
	return [{"mesh": _end(), "pivot": Vector3(-s.x * 0.5, 0, s.z * 0.5), "axis": Vector3.UP, "angle": -1.6}]


func _shelf(s: Vector3, layout: int) -> void:
	var post := 0.035
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			_box(Vector3(cx * (s.x * 0.5 - post * 0.5), s.y * 0.5, cz * (s.z * 0.5 - post * 0.5)), Vector3(post, s.y, post), Color.WHITE, PAINTED, true)
	var n := maxi(2, roundi(s.y / 0.4))
	for i in n:
		var y := 0.08 + (s.y - 0.1) * i / (n - 1)
		_box(Vector3(0, y, 0), Vector3(s.x - 0.01, 0.018, s.z - 0.01), Color.WHITE, PAINTED, true)
		if i < n - 1:
			_contents(Vector3(0, y + 0.009, 0), Vector2(s.x - 0.08, s.z - 0.05), minf(0.3, (s.y - 0.1) / (n - 1) - 0.04), layout * 5 + i, "goods")


func _desk(s: Vector3) -> Array:
	var top := 0.035
	_box(Vector3(0, s.y - top * 0.5, 0), Vector3(s.x + 0.02, top, s.z + 0.02), Color.WHITE, WOOD, true)
	var ped := minf(s.x * 0.38, 0.42)
	_box(Vector3(-s.x * 0.5 + 0.02, (s.y - top) * 0.5, 0), Vector3(0.03, s.y - top, s.z), Color.WHITE, WOOD, true)
	_box(Vector3(s.x * 0.5 - ped * 0.5, (s.y - top) * 0.5, 0), Vector3(ped, s.y - top, s.z), Color.WHITE, WOOD, true)
	_box(Vector3(0, s.y * 0.6, -s.z * 0.5 + 0.015), Vector3(s.x - 0.04, s.y * 0.6, 0.02), Color.WHITE, WOOD, true)  # modesty panel
	var dn := maxi(2, roundi((s.y - top) / 0.22))
	var dh := (s.y - top - 0.04) / dn
	for i in range(1, dn):  # lower drawer fronts
		var y := 0.02 + dh * (i - 1) + dh * 0.5
		_drawer_front(Vector3(s.x * 0.5 - ped * 0.5, y, s.z * 0.5), Vector2(ped - 0.02, dh - 0.012))
	_begin()  # the top drawer slides out
	var y0 := 0.02 + dh * (dn - 1) + dh * 0.5
	_drawer_front(Vector3(0, 0, 0), Vector2(ped - 0.02, dh - 0.012))
	_box(Vector3(0, -dh * 0.1, -s.z * 0.4), Vector3(ped - 0.06, dh * 0.6, s.z * 0.75), Color(0.6, 0.5, 0.38), WOOD, false)
	_contents(Vector3(0, -dh * 0.35, -s.z * 0.4), Vector2(ped - 0.1, s.z * 0.65), dh * 0.35, 2, "papers")
	return [{"mesh": _end(), "pivot": Vector3(s.x * 0.5 - ped * 0.5, y0, s.z * 0.5), "slide": Vector3(0, 0, minf(0.32, s.z * 0.6))}]


func _drawer_front(c: Vector3, sz: Vector2) -> void:
	_box(c + Vector3(0, 0, 0.008), Vector3(sz.x, sz.y, 0.018), Color.WHITE, WOOD, true)
	_box(c + Vector3(0, sz.y * 0.15, 0.024), Vector3(minf(0.12, sz.x * 0.4), 0.014, 0.014), Color(0.65, 0.62, 0.55), METAL, false)


func _machine(s: Vector3, layout: int) -> void:
	var t := 0.05
	_hollow(s, t, PAINTED, true)
	_contents(Vector3(-s.x * 0.12, s.y * 0.25, s.z * 0.1), Vector2(s.x * 0.6, s.z * 0.5), 0.12, layout, "goods")
	for r in 4:  # product spirals
		_contents(Vector3(-s.x * 0.12, s.y * (0.4 + r * 0.13), s.z * 0.1), Vector2(s.x * 0.6, s.z * 0.5), 0.1, layout * 3 + r, "goods")
		_box(Vector3(-s.x * 0.12, s.y * (0.4 + r * 0.13), 0), Vector3(s.x * 0.62, 0.01, s.z - 2 * t), Color(0.7, 0.7, 0.7), METAL, false)
	_box(Vector3(-s.x * 0.12, s.y * 0.58, s.z * 0.5 - 0.01), Vector3(s.x * 0.66, s.y * 0.6, 0.01), Color(0.1, 0.12, 0.13), METAL, false)  # dark glass
	_box(Vector3(s.x * 0.33, s.y * 0.6, s.z * 0.5), Vector3(s.x * 0.22, s.y * 0.4, 0.02), Color(0.15, 0.15, 0.16), PAINTED, false)  # coin panel
	_box(Vector3(s.x * 0.33, s.y * 0.68, s.z * 0.5 + 0.012), Vector3(s.x * 0.12, 0.05, 0.006), Color(0.2, 0.5, 0.3), SOFT, false)
	_box(Vector3(-s.x * 0.12, s.y * 0.16, s.z * 0.5 + 0.005), Vector3(s.x * 0.5, 0.12, 0.03), Color(0.08, 0.08, 0.08), SOFT, false)  # flap


func _bin(s: Vector3, layout: int) -> Array:
	var t := 0.02
	_open_box(s, t, PAINTED, true)
	_box(Vector3(0, s.y - 0.015, s.z * 0.5 + 0.012), Vector3(s.x + 0.02, 0.03, 0.025), Color.WHITE, PAINTED, true)  # rim
	_contents(Vector3(0, s.y * 0.35, 0), Vector2(s.x - 0.08, s.z - 0.08), s.y * 0.35, layout, "junk")
	if s.x < 1.2:
		return []
	_begin()  # big bins (dumpsters) get a lid
	_box(Vector3(0, 0.01, s.z * 0.5), Vector3(s.x - 0.02, 0.02, s.z), Color(0.12, 0.12, 0.12), SOFT, false)
	return [{"mesh": _end(), "pivot": Vector3(0, s.y, -s.z * 0.5), "axis": Vector3.RIGHT, "angle": -1.4}]


func _bag(s: Vector3) -> void:
	var c := Color(0.32, 0.3, 0.24)
	_box(Vector3(0, s.y * 0.4, 0), Vector3(s.x * 0.95, s.y * 0.8, s.z * 0.9), c, SOFT, true)
	_box(Vector3(s.x * 0.08, s.y * 0.75, -s.z * 0.05), Vector3(s.x * 0.7, s.y * 0.45, s.z * 0.75), c * 0.95, SOFT, true)
	_box(Vector3(0, s.y * 0.95, 0), Vector3(s.x * 0.4, 0.03, 0.04), Color(0.1, 0.1, 0.1), SOFT, false)  # strap


func _cabinet(s: Vector3, layout: int) -> Array:
	var t := 0.02
	var wood := layout % 2 == 1
	var cls := WOOD if wood else PAINTED
	_hollow(s, t, cls, true)
	var n := maxi(1, roundi(s.y / 0.45))
	for i in range(1, n):
		var y := s.y * i / n
		_box(Vector3(0, y, 0), Vector3(s.x - 2 * t, t, s.z - 2 * t), Color.WHITE, cls, true)
	for i in n:
		_contents(Vector3(0, s.y * i / n + t * 0.5 + (0.0 if i > 0 else t), 0), Vector2(s.x - 0.08, s.z - 0.06), minf(0.3, s.y / n - 0.06), layout * 3 + i, "goods")
	var two := s.x > 0.7
	var dw := s.x * (0.5 if two else 1.0)
	var parts: Array = []
	for side in ([-1.0, 1.0] if two else [-1.0]):
		_begin()
		var cx := dw * 0.5 if side < 0.0 else -dw * 0.5
		_box(Vector3(cx, s.y * 0.5, 0.009), Vector3(dw - 0.006, s.y - 0.02, 0.018), Color.WHITE, cls, true)
		_box(Vector3(cx + (dw * 0.4 if side < 0.0 else -dw * 0.4), s.y * 0.55, 0.03), Vector3(0.015, 0.1, 0.015), Color(0.7, 0.68, 0.6), METAL, false)
		var px := -s.x * 0.5 if side < 0.0 else s.x * 0.5
		parts.append({"mesh": _end(), "pivot": Vector3(px, 0, s.z * 0.5), "axis": Vector3.UP, "angle": -1.7 if side < 0.0 else 1.7})
	return parts


# The Meepo dock's stand (MeepoDock, looks only - its slots and use are its own): base plate on rubber feet, back
# panel with vent slits and a cable conduit, a rubber-padded cradle and contact plate in each slot, a capped top.
# Front -Z like the dock. Built once (cached).
static func dock_stand(width: float, slots: int, gap: float) -> ArrayMesh:
	var key := "dock|%d|%d|%d" % [roundi(width * 100), slots, roundi(gap * 100)]
	if _cache.has(key):
		return _cache[key]
	var b := ContainerMesh.new()
	b._begin()
	b._body = b._st
	var trim := Color(0.1, 0.45, 0.55)
	var rubber := Color(0.08, 0.08, 0.08)
	b._box(Vector3(0, 0.05, 0), Vector3(width, 0.08, 0.5), Color.WHITE, PAINTED, true)  # base plate
	for fx in [-1.0, 1.0]:
		for fz in [-1.0, 1.0]:
			b._box(Vector3(fx * (width * 0.5 - 0.08), 0.005, fz * 0.18), Vector3(0.1, 0.012, 0.08), rubber, SOFT, false)
	b._box(Vector3(0, 0.6, 0.18), Vector3(width, 1.1, 0.1), Color.WHITE, PAINTED, true)  # back panel
	for v in 5:  # vent slits on the back
		b._box(Vector3(0, 0.3 + v * 0.05, 0.232), Vector3(width * 0.6, 0.014, 0.006), rubber, PAINTED, false)
	b._box(Vector3(width * 0.5 - 0.06, 0.55, 0.245), Vector3(0.05, 1.0, 0.04), Color(0.2, 0.2, 0.2), SOFT, false)  # conduit
	b._box(Vector3(0, 1.17, 0.12), Vector3(width + 0.06, 0.06, 0.26), trim, PAINTED, false)  # top cap
	for i in slots + 1:  # dividers
		var x := (i - slots * 0.5) * gap
		b._box(Vector3(x, 0.35, -0.05), Vector3(0.04, 0.5, 0.34), trim, PAINTED, false)
		b._box(Vector3(x, 0.6, -0.2), Vector3(0.05, 0.02, 0.04), Color(0.75, 0.75, 0.77), METAL, false)  # rail cap
	for i in slots:  # cradle pads and contacts
		var cx := (i - slots * 0.5 + 0.5) * gap
		b._box(Vector3(cx, 0.105, -0.12), Vector3(gap - 0.08, 0.02, 0.12), rubber, SOFT, false)
		b._box(Vector3(cx, 0.5, 0.125), Vector3(0.08, 0.12, 0.01), Color(0.72, 0.62, 0.3), METAL, false)
		b._box(Vector3(cx, 0.85, 0.125), Vector3(gap * 0.6, 0.06, 0.008), Color(0.85, 0.85, 0.8), SOFT, false)  # label
	var m := b._end()
	_cache[key] = m
	return m


# --- contents: small boxes / bottles / tools seeded by layout ------------------------------------------

func _contents(base: Vector3, area: Vector2, max_h: float, layout: int, what: String) -> void:
	if max_h < 0.03 or area.x < 0.06 or area.y < 0.06:
		return
	var r := RandomNumberGenerator.new()
	r.seed = layout * 7919 + hash(what)
	var palette: Array = data().get("contents", {}).get(what, [[0.6, 0.5, 0.4]])
	var x := -area.x * 0.5
	while x < area.x * 0.5 - 0.04:
		if r.randf() < 0.3:  # gaps - things already taken
			x += r.randf_range(0.04, 0.12)
			continue
		var w := r.randf_range(0.04, 0.14) if what != "bottles" else r.randf_range(0.05, 0.08)
		var h := r.randf_range(0.35, 1.0) * max_h
		var d := minf(area.y, r.randf_range(0.05, 0.2))
		var col: Array = palette[r.randi() % palette.size()]
		var cls := METAL if what == "tools" else SOFT
		if what == "tools":
			h = r.randf_range(0.01, 0.025)
			d = r.randf_range(0.12, minf(0.3, area.y))
			w = r.randf_range(0.015, 0.04)
		_box(base + Vector3(x + w * 0.5, h * 0.5, r.randf_range(-0.3, 0.3) * (area.y - d)), Vector3(w, h, d), Color(col[0], col[1], col[2]), cls, false)
		x += w + r.randf_range(0.005, 0.03)


# --- panels ---------------------------------------------------------------------------------------------

# Back, sides, top and bottom of a cabinet whose front is open (doors are parts).
func _hollow(s: Vector3, t: float, cls: float, paint: bool) -> void:
	_box(Vector3(0, s.y * 0.5, -s.z * 0.5 + t * 0.5), Vector3(s.x, s.y, t), Color.WHITE, cls, paint)
	for sx in [-1.0, 1.0]:
		_box(Vector3(sx * (s.x * 0.5 - t * 0.5), s.y * 0.5, t * 0.5), Vector3(t, s.y, s.z - t), Color.WHITE, cls, paint)
	_box(Vector3(0, s.y - t * 0.5, t * 0.5), Vector3(s.x - 2 * t, t, s.z - t), Color.WHITE, cls, paint)
	_box(Vector3(0, t * 0.5, t * 0.5), Vector3(s.x - 2 * t, t, s.z - t), Color.WHITE, cls, paint)


# Four walls and a floor (a lid, if any, is a part).
func _open_box(s: Vector3, t: float, cls: float, paint: bool, col := Color.WHITE) -> void:
	_box(Vector3(0, t * 0.5, 0), Vector3(s.x, t, s.z), col, cls, paint)
	for sz in [-1.0, 1.0]:
		_box(Vector3(0, s.y * 0.5, sz * (s.z * 0.5 - t * 0.5)), Vector3(s.x, s.y, t), col, cls, paint)
	for sx in [-1.0, 1.0]:
		_box(Vector3(sx * (s.x * 0.5 - t * 0.5), s.y * 0.5, 0), Vector3(t, s.y, s.z - 2 * t), col, cls, paint)


func _begin() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func _end() -> ArrayMesh:
	var m := _st.commit()
	if m.get_surface_count() > 0:
		m.surface_set_material(0, material())
	_st = _body
	return m


# A box as six faces; each face an inner panel plus a border band (UV2.x 1 on its outer edge) where wear starts.
func _box(c: Vector3, s: Vector3, col: Color, cls: float, paint: bool) -> void:
	var h := s * 0.5
	var band := clampf(minf(s.x, minf(s.y, s.z)) * 0.25, 0.002, 0.02)
	var faces := [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
		[Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT],
		[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]
	for f: Array in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var hu := absf(u.dot(h))
		var hv := absf(v.dot(h))
		var o := c + n * absf(n.dot(h))
		var bu := minf(band, hu * 0.5)
		var bv := minf(band, hv * 0.5)
		var outer := [o - u * hu - v * hv, o + u * hu - v * hv, o + u * hu + v * hv, o - u * hu + v * hv]
		var inner := [o - u * (hu - bu) - v * (hv - bv), o + u * (hu - bu) - v * (hv - bv), o + u * (hu - bu) + v * (hv - bv), o - u * (hu - bu) + v * (hv - bv)]
		_quad(inner[0], inner[1], inner[2], inner[3], n, [0.0, 0.0, 0.0, 0.0], col, cls, paint)
		for k in 4:
			var k2 := (k + 1) % 4
			_quad(outer[k], outer[k2], inner[k2], inner[k], n, [1.0, 1.0, 0.0, 0.0], col, cls, paint)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, e: Array, col: Color, cls: float, paint: bool) -> void:
	var pts := [a, b, c, d]
	var ccw := (b - a).cross(c - a).dot(n) > 0.0  # wind so the face points out (measured: these want a, b, c
	var order := [0, 1, 2, 0, 2, 3] if ccw else [0, 2, 1, 0, 3, 2]  # counter-clockwise seen from outside)
	for i: int in order:
		_st.set_color(Color(col.r, col.g, col.b, cls))
		_st.set_uv2(Vector2(e[i], 1.0 if paint else 0.0))
		_st.set_normal(n)
		_st.add_vertex(pts[i])
