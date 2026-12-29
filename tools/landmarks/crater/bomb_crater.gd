# BombCrater - D-224 C: puts the crater together from data/landmarks/bomb_crater.json: ground (crater_ground.gd) with its boulders, the pool, the convoy, the bomber,
# the field station, bent poles and fallen trees, signs, loot, lair markers, the boss's marker, two lamps, and the CraterPlace node that runs steam and
# sound. One mesh per material and zone (rim, high ledge, low ledge, floor, field). Tool time only. Depends on: the files beside it, SignMaker, PropStream.
extends RefCounted

const Ground := preload("res://tools/landmarks/crater/crater_ground.gd")
const CraterMesh := preload("res://tools/landmarks/crater/crater_mesh.gd")
const Truck := preload("res://tools/landmarks/crater/army_truck.gd")
const Bomber := preload("res://tools/landmarks/crater/bomber.gd")
const Camp := preload("res://tools/landmarks/crater/camp.gd")
const LOOT := preload("res://scenes/loot_container.tscn")
const PLACE := preload("res://scripts/world/crater_place.gd")
const FIGHT := preload("res://scripts/ai/bosses/crater_fight.gd")
const Rocks := preload("res://tools/landmarks/crater/rocks.gd")
const ZONE_M := {"rim": 420.0, "tail": 1200.0, "high": 260.0, "low": 220.0, "floor": 200.0, "field": 330.0, "wire": 130.0}
const SMALL_M := 0.7           # boulders bigger than this are solid

var d: Dictionary
var root := Node3D.new()
var body := StaticBody3D.new()
var k: RefCounted
var g: RefCounted
var shape: CraterShape
var frames := {}               # part -> its frame, for loot "in"
var props := PropStream.new()
var _mask: PackedVector2Array  # places taken: [x, z] with radius in _mask_r
var _mask_r := PackedFloat32Array()


func build(data: Dictionary, field: Callable, paint: ShaderMaterial) -> Node3D:
	d = data
	root.name = "BombCrater"
	body.name = "Collision"
	root.add_child(body)
	shape = CraterShape.new(d)
	g = Ground.new(shape, field)
	k = CraterMesh.new()
	k.body = body
	_trucks()
	_plane()
	_camp()
	_covers()
	_scatter()
	_field()
	g.build(root, paint)
	_pool()
	_things()
	k.finish(root, _materials(), _ranges())
	for mi: MeshInstance3D in root.find_children("Mesh_*", "MeshInstance3D", false, false):
		mi.name = str(mi.name).replace("@", "_")
	props.name = "Props"
	root.add_child(props)
	_lamps()
	var place := Node3D.new()
	place.name = "CraterPlace"
	place.set_script(PLACE)
	root.add_child(place)
	_protos()
	var fight := Node3D.new()
	fight.name = "CraterFight"
	fight.set_script(FIGHT)
	root.add_child(fight)
	return root


static func polar(a: Array) -> Vector2:
	return Vector2.from_angle(deg_to_rad(float(a[0]))) * float(a[1])


func _turned(xf: Transform3D, o: Dictionary) -> Transform3D:
	return xf * Transform3D(Basis.from_euler(Vector3(deg_to_rad(-float(o.get("pitch", 0.0))), 0.0, deg_to_rad(float(o.get("roll", 0.0))))), Vector3.ZERO)


func _spot(o: Dictionary, tilt: float, r: float) -> Transform3D:
	var p := polar(o.at)
	return _turned(g.on(p.x, p.y, deg_to_rad(float(o.get("yaw", 0.0))), tilt, r, float(o.get("lift", 0.0))), o)


func _take(p: Vector2, r: float) -> void:
	_mask.append(p)
	_mask_r.append(r)


func _free(p: Vector2, r: float) -> bool:
	for i in _mask.size():
		if _mask[i].distance_to(p) < _mask_r[i] + r:
			return false
	return true


func _zone_at(p: Vector2) -> String:
	var r := p.length()
	return "floor" if r < 48.0 else ("low" if r < 69.0 else ("high" if r < 88.0 else "rim"))


# --- the wrecks ----------------------------------------------------------------------------------------------------

func _trucks() -> void:
	var i := 0
	for t: Dictionary in d.trucks:
		var p := polar(t.at)
		k.zone = _zone_at(p)
		var xf := _spot(t, 0.9, 2.5)
		Truck.build(k, xf, t)
		frames["truck_%d" % i] = xf
		_take(p, 4.2)
		i += 1


func _plane() -> void:
	var a: Dictionary = d.plane
	k.rng.seed = 77
	for part: String in ["tail", "bay", "nose"]:
		var o: Dictionary = a[part]
		var p := polar(o.at)
		k.zone = "tail" if part == "tail" else _zone_at(p)
		var xf := _spot(o, 0.0 if part == "tail" else 0.35, 4.0)
		frames[part] = xf
		var was: Transform3D = k.place(xf)
		match part:
			"tail":
				Bomber.tail(k)
				k.solid(Transform3D(Basis(), Vector3(0, 0.2, -3.0)), Vector3(3.6, 3.4, 6.0))
				k.solid(Transform3D(Basis(), Vector3(0, 0.8, -8.6)), Vector3(1.8, 2.0, 5.4))
			"bay":
				Bomber.bay(k)
				_take(p, 7.8)
			"nose":
				Bomber.nose(k)
				_take(p + Vector2(xf.basis.z.x, xf.basis.z.z) * 3.0, 4.5)
		k.place(was)
		_take(p, 4.0)
	var w: Dictionary = a.wing
	var p0 := polar(w.from)
	var p1 := polar(w.to)
	var from := Vector3(p0.x, g.y(p0.x, p0.y) + float(w.from[2]), p0.y)
	var to := Vector3(p1.x, g.y(p1.x, p1.y) + float(w.to[2]), p1.y)
	var x := (to - from).normalized()
	var z := x.cross(Vector3.UP).normalized()
	k.zone = "low"
	var was: Transform3D = k.place(Transform3D(Basis(x, z.cross(x), z), from))
	Bomber.wing(k)
	k.place(was)
	_take(p0, 5.0)
	_take((p0 + p1) * 0.5, 5.0)
	for e: Dictionary in a.engines:
		var p := polar(e.at)
		k.zone = _zone_at(p)
		was = k.place(_spot(e, 0.8, 1.6))
		Bomber.engine(k, bool(e.get("single", false)))
		k.place(was)
		_take(p, 2.4)
	k.zone = "floor"
	was = k.place(_spot(a.bomb, 0.6, 1.5))
	Bomber.bomb(k)
	k.solid(Transform3D(Basis(), Vector3.ZERO), Vector3(0.9, 0.9, 3.2))
	k.place(was)
	_take(polar(a.bomb.at), 2.2)


# --- the field station ---------------------------------------------------------------------------------------------

func _camp() -> void:
	var c: Dictionary = d.camp
	k.zone = "rim"
	k.rng.seed = 31
	var base := func(at: Array, yaw: float) -> Transform3D:
		var turn := Basis(Vector3.UP, deg_to_rad(float(c.yaw)))
		var o: Vector3 = turn * Vector3(at[0], 0, at[1]) + Vector3(c.at[0], 0, c.at[1])
		return g.on(o.x, o.z, deg_to_rad(float(c.yaw) + yaw), 0.4, 2.5)
	frames["camp"] = base.call([0, 0], 0.0)
	var was: Transform3D = k.frame
	for t: Dictionary in c.tents:
		k.place(base.call(t.at, float(t.yaw)))
		Camp.tent(k, float(t.size[0]), float(t.size[1]), float(t.size[2]), float(t.size[3]), float(t.torn), float(t.down))
	frames["lab"] = base.call(c.lab.at, float(c.lab.yaw))
	k.place(frames.lab)
	Camp.lab(k)
	k.place(base.call(c.mast.at, 0.0))
	Camp.mast(k, float(c.mast.h), float(c.mast.lean))
	for l: Array in c.lamps:
		k.place(base.call(l, 35.0 * l[0]))
		Camp.lamps(k)
	k.place(base.call(c.generator.at, float(c.generator.yaw)))
	Camp.generator(k)
	for f: Dictionary in c.fence:
		k.place(base.call(f.at, float(f.yaw)))
		Camp.fence(k, int(f.n), float(f.lean))
	for p: Array in c.props:
		var xf: Transform3D = base.call([p[1], p[2]], float(p[3]))
		_prop(str(p[0]), xf.translated(Vector3.UP * (float(p[4]) if p.size() > 4 else 0.0)), float(p[5]) if p.size() > 5 else 1.0)
	_take(Vector2(c.at[0], c.at[1]), 17.0)
	var o: Dictionary = d.overlook
	k.place(g.on(o.at[0], o.at[1], deg_to_rad(float(o.yaw)), 0.0, 1.0, 0.0))
	frames["overlook"] = k.frame
	Camp.overlook(k, float(o.w), float(o.d))
	_take(Vector2(o.at[0], o.at[1]), 5.0)
	k.place(was)


func _prop(id: String, xf: Transform3D, sc: float) -> void:
	var m: Dictionary = DataLoader.load_json("res://data/art/prop_catalog.json").models.get(id, {})
	if m.is_empty():
		push_warning("crater: no prop '%s'" % id)
		return
	var c: Array = m.centre
	var b := xf.basis.orthonormalized().scaled(Vector3.ONE * sc)
	props.add(str(m.path), Transform3D(b.scaled(Vector3.ONE * float(m.get("base", 1.0))), xf.origin - b * Vector3(c[0], c[1], c[2])), true, 60.0)
	var s: Array = m.size
	if float(s[1]) * sc > 0.45 and maxf(float(s[0]), float(s[2])) * sc > 0.4:
		k.place(xf)
		k.solid(Transform3D(Basis(), Vector3(0, float(s[1]) * sc * 0.5, 0)), Vector3(s[0], s[1], s[2]) * sc)
		k.place(Transform3D.IDENTITY)


# --- boulders ------------------------------------------------------------------------------------------------------

func _covers() -> void:
	var i := 0
	for c: Array in d.arena.covers:
		var p := polar(c)
		var h := float(c[2])
		var b := Basis(Vector3.UP, i * 1.9)
		g.boulder(Transform3D(b, Vector3(p.x, g.y(p.x, p.y) + h * 0.36, p.y)), Vector3(3.9, h * 1.3, 2.9), 500 + i, 3, body)
		for q in 2:   # what broke off it
			var o := p + Vector2.from_angle(i * 2.1 + q * 2.6) * 2.7
			g.boulder(Transform3D(Basis(Vector3.UP, q + i), Vector3(o.x, g.y(o.x, o.y) + 0.15, o.y)), Vector3(1.1, 0.8, 0.9) * (1.0 - 0.3 * q), 540 + i * 2 + q, 2, body)
		_take(p, 3.4)
		i += 1


func _scatter() -> void:
	var o: Dictionary = d.boulders
	var rng := RandomNumberGenerator.new()
	rng.seed = int(o.seed)
	var made := 0
	for tries in 4000:
		if made >= int(o.big) + int(o.small):
			break
		var big: bool = made < int(o.big)
		var r := rng.randf_range(24.0, 146.0) if not big else rng.randf_range(44.0, 138.0)
		var p := Vector2.from_angle(rng.randf() * TAU) * r
		var size := rng.randf_range(1.3, 3.1) if big else rng.randf_range(0.25, 1.3) * rng.randf_range(0.5, 1.0)
		if not shape.owns(p.x, p.y) or shape.stuff(p.x, p.y).b > 0.02 or not _free(p, size * 0.7 + 0.4):
			continue
		if shape.off_track(p.x, p.y) < size * 0.6 + (0.3 if size > SMALL_M else 0.0):
			continue
		var n: Vector3 = g.normal(p.x, p.y, 1.5)
		if n.y < (0.86 if big else 0.7):
			continue
		var dims := Vector3(size, size * rng.randf_range(0.55, 0.9), size * rng.randf_range(0.7, 1.0))
		g.boulder(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))), Vector3(p.x, g.y(p.x, p.y) + dims.y * 0.22, p.y)), dims, made + 1,
			3 if size > 1.2 else (2 if size > 0.6 else 1), body if size > SMALL_M else null)
		_take(p, size * 0.4)
		made += 1


# --- the field round it --------------------------------------------------------------------------------------------

func _field() -> void:
	k.zone = "field"
	var was: Transform3D = k.frame
	var last := PackedVector3Array()
	for p: Array in d.poles:
		var out := atan2(float(p[0]), float(p[1]))
		var xf: Transform3D = g.on(p[0], p[1], out, 0.0)
		k.place(xf)
		var lean := deg_to_rad(float(p[2]))
		Camp.pole(k, 9.5, lean, bool(p[3]))
		k.place(was)
		var top := xf * (Basis(Vector3.RIGHT, lean) * Vector3(0, 9.3 if not bool(p[3]) else 4.0, 0))
		if not last.is_empty():   # the wires lie in the field between them
			k.zone = "wire"
			k.col = Color(0.05, 0.05, 0.05)
			for w: float in [-0.9, 0.9]:
				var line := PackedVector3Array()
				for i in 13:
					var f := i / 12.0
					var q := last[0].lerp(top, f) + Vector3(w * (1.0 - f * 0.4), 0, w * 2.0 * sin(f * PI))
					q.y = maxf(lerpf(last[0].y, top.y, f) - 11.0 * sin(f * PI), g.y(q.x, q.z) + 0.03)
					line.append(q)
				k.tube(line, 0.014, "metal", 3)
			k.zone = "field"
		last = PackedVector3Array([top])
	var rng := RandomNumberGenerator.new()
	for spec: Array in [["fallen_trees", true], ["snags", false]]:
		var t: Dictionary = d[spec[0]]
		rng.seed = int(t.seed)
		var made := 0
		for tries in 3000:
			if made >= int(t.n):
				break
			var a := rng.randf() * TAU
			var r := lerpf(float(t.from_m), float(t.to_m), pow(rng.randf(), 0.8))
			var p := Vector2.from_angle(a) * r
			if (r < 152.0 and not shape.owns(p.x, p.y)) or (r < 150.0 and shape.stuff(p.x, p.y).b > 0.01) or not _free(p, 3.5) or shape.near_keep(p.x, p.y, 14.0):
				continue
			var h := rng.randf_range(5.0, 11.5)
			if spec[1]:
				k.place(g.on(p.x, p.y, atan2(p.x, p.y) + rng.randf_range(-0.28, 0.28), 0.8, 3.0, -0.12))
				Camp.fallen_tree(k, h, made * 7 + 1, true)
			else:
				k.place(g.on(p.x, p.y, atan2(p.x, p.y) + rng.randf_range(-0.2, 0.2), 0.0))
				Camp.snag(k, h * 0.75, rng.randf_range(0.1, 0.45), made + 60)
			_take(p, 3.0)
			made += 1
	k.place(was)


# --- pool, signs, loot, markers ------------------------------------------------------------------------------------

func _pool() -> void:
	var y := float(d.pool.y)
	var r := float(d.pool.r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var rings := 12
	var segs := 56
	var at := func(i: int, j: int) -> Vector3:
		var q := Vector2.from_angle(TAU * j / segs) * r * i / rings
		return Vector3(q.x, y, q.y)
	for i in rings:
		for j in segs:
			var q: Array = [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)]
			if q.all(func(p: Vector3) -> bool: return g.y(p.x, p.z) > y + 0.25):
				continue
			for t: int in [0, 1, 2, 0, 2, 3]:
				var p: Vector3 = q[t]
				var depth: float = y - g.y(p.x, p.z)
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(p.x, p.z))
				st.set_color(Color(clampf(1.0 - depth / 0.55, 0.0, 1.0), 0, 0))
				st.add_vertex(p)
				faces.append(p)
	st.index()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/crater_pool.gdshader")
	mat.set_shader_parameter("mask", load("res://assets/textures/w_mask/mask.png"))
	var mi := MeshInstance3D.new()
	mi.name = "Pool"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var water := StaticBody3D.new()   # wading, as in the map's lakes
	water.name = "WaterSurface"
	water.collision_layer = 32
	water.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(faces)
	c.shape = s
	water.add_child(c)
	root.add_child(water)


func _things() -> void:
	var i := 0
	for s: Dictionary in d.signs:
		var p := polar(s.polar)
		var o := s.duplicate()
		o["pos"] = [p.x, g.y(p.x, p.y) + float(s.h), p.y]
		o["mount"] = "free"
		SignMaker.make(root, o, "Sign_%d" % i, "warning")
		k.zone = "rim" if p.length() > 60.0 else "floor"
		k.col = Color(0.3, 0.3, 0.29)
		var n := Vector3(sin(deg_to_rad(float(s.yaw_deg))), 0, cos(deg_to_rad(float(s.yaw_deg))))
		var side := n.cross(Vector3.UP)
		for e: float in ([-0.55, 0.55] if s.has("sub") else [0.0]):
			var a := Vector3(p.x, 0, p.y) + side * e - n * 0.05
			k.tube(PackedVector3Array([Vector3(a.x, g.y(a.x, a.z) - 0.3, a.z), Vector3(a.x, g.y(p.x, p.y) + float(s.h) + 0.3, a.z)]), 0.03, "metal", 6)
		i += 1
	for l: Dictionary in d.loot:
		var sz: Array = l.size
		var xf: Transform3D
		if l.has("in"):
			xf = (frames[l.in] as Transform3D) * Transform3D(Basis(), Vector3(l.at[0], l.at[1], l.at[2]))
			xf.basis = Basis(Vector3.UP, atan2(xf.basis.z.x, xf.basis.z.z))
		else:
			var p := polar(l.polar)
			xf = g.on(p.x, p.y, deg_to_rad(float(l.polar[0]) * 3.0), 0.0)
		var n := LOOT.instantiate() as Node3D
		n.name = "Loot_" + str(l.id)
		n.set("container_id", "crater_" + str(l.id))
		n.set("display_name", str(l.name))
		n.set("loot_table", str(l.table))
		n.set("kind", str(l.kind))
		n.set("size", Vector3(sz[0], sz[1], sz[2]))
		n.transform = xf
		root.add_child(n)
	var list: Array = (d.spawns as Array).duplicate()
	list.append([d.boss.marker, d.boss.enemy, d.boss.at[0], d.boss.at[1]])
	for s: Array in list:
		var p := polar([s[2], s[3]])
		var m := Marker3D.new()
		m.name = str(s[0]) if str(s[0]).begins_with("crater") else "crater_" + str(s[0])
		m.position = Vector3(p.x, g.y(p.x, p.y) + 0.08, p.y)
		m.rotation.y = atan2(p.x, p.y)
		m.set_meta("enemy", str(s[1]))
		if str(s[0]) == str(d.boss.marker):
			m.set_meta("wake_m", float(d.boss.wake_m))
		m.add_to_group("lair_spawns", true)
		root.add_child(m)


func _lamps() -> void:
	for l: Array in [["PoolLight", Vector3(0, float(d.pool.y) + 7.0, 0), Color(0.45, 1.0, 0.25), 2.6, 78.0], ["LabLight", (frames.lab as Transform3D) * Vector3(0, 2.2, 0.4), Color(0.55, 1.0, 0.6), 0.7, 6.5]]:
		var o := OmniLight3D.new()
		o.name = l[0]
		o.position = l[1]
		o.light_color = l[2]
		o.light_energy = l[3]
		o.omni_range = l[4]
		o.omni_attenuation = 1.0
		o.shadow_enabled = false
		o.distance_fade_enabled = true
		o.distance_fade_begin = 220.0 if l[0] == "PoolLight" else 45.0
		o.distance_fade_length = 40.0
		root.add_child(o)


# Meshes the fight borrows (CraterLooks): a boulder, and a bunch of crystals of fused sand. Never drawn themselves.
func _protos() -> void:
	var ground_mat: Material = (root.get_node("Ground").get_child(0) as MeshInstance3D).material_override
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Rocks.add(st, Rocks.points(Vector3(2.3, 1.9, 2.1), 71, 3), 3, Transform3D.IDENTITY, Color(0.7, 0.5, 0.0, 0.2), shape.map)
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 9:   # six-sided splinters out of one root
		var out := Vector3(rng.randf_range(-0.75, 0.75), 1.0, rng.randf_range(-0.75, 0.75)).normalized()
		var h := rng.randf_range(0.35, 1.05)
		var r := h * rng.randf_range(0.10, 0.17)
		var u := out.cross(Vector3.RIGHT).normalized()
		var w := out.cross(u)
		var foot := Vector3(rng.randf_range(-0.2, 0.2), -0.12, rng.randf_range(-0.2, 0.2))
		for k in 6:
			var a := TAU * k / 6.0
			var b := TAU * (k + 1) / 6.0
			var p := foot + (u * cos(a) + w * sin(a)) * r * 0.7
			var q := foot + (u * cos(b) + w * sin(b)) * r * 0.7
			var p2 := foot + out * h * 0.72 + (u * cos(a) + w * sin(a)) * r
			var q2 := foot + out * h * 0.72 + (u * cos(b) + w * sin(b)) * r
			var tip := foot + out * h + u * r * 0.3
			var n := (u * cos((a + b) * 0.5) + w * sin((a + b) * 0.5)).normalized()
			for v: Array in [[p, 0.0], [q, 0.0], [q2, 0.8], [p, 0.0], [q2, 0.8], [p2, 0.8], [p2, 0.8], [q2, 0.8], [tip, 1.0]]:
				glass.set_normal(n)
				glass.set_color(Color(0.13, 0.22, 0.12).lerp(Color(0.035, 0.075, 0.045), float(v[1])))
				glass.add_vertex(v[0])
	var gm := StandardMaterial3D.new()
	gm.vertex_color_use_as_albedo = true
	gm.roughness = 0.18
	gm.emission_enabled = true
	gm.emission = Color(0.35, 1.0, 0.15)
	gm.emission_energy_multiplier = 0.035
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	for e: Array in [["ThrownRock", st, ground_mat], ["Crystals", glass, gm]]:
		var mi := MeshInstance3D.new()
		mi.name = e[0]
		(e[1] as SurfaceTool).index()
		mi.mesh = (e[1] as SurfaceTool).commit()
		mi.material_override = e[2]
		mi.visible = false
		root.add_child(mi)


func _materials() -> Dictionary:
	var out := {}
	var looks := {
		"metal": {"worn": "paint_metal", "color": [1, 1, 1], "rust": 0.62, "peel": 0.35, "grime": 0.6, "dust": 0.75, "drips": 0.4, "roughness": 0.75, "under": [0.33, 0.25, 0.19]},
		"cloth": {"worn": "canvas", "color": [1, 1, 1], "grime": 0.7, "rings": 0.5, "dust": 0.6},
		"wood": {"worn": "wood", "color": [1, 1, 1], "grime": 0.4, "dust": 0.5, "cracks": 0.4}}
	for id: String in looks:
		var m := WornMaterials.make(str(looks[id].worn), looks[id], [-40.0], 1.15)
		m.shader = load("res://shaders/worn_tint.gdshader")
		for zone: String in ZONE_M:
			out[id + "@" + zone] = m
	return out


func _ranges() -> Dictionary:
	var out := {}
	for id: String in k.sts:
		var zone := id.get_slice("@", 1)
		out[id] = {"visible_m": ZONE_M[zone] * (0.75 if id.begins_with("cloth") and zone != "rim" else 1.0), "shadows": zone != "wire"}
	return out
