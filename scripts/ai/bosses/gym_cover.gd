# GymCover - one thing on the gym floor to hide behind (D-218): an overturned cafeteria table, stood-up wrestling mats, a cart of balls, a
# vaulting horse. Placed in the school's scene by tools/landmarks/khs_gym.gd as GymCover_<index> (so the navmesh goes round it); the
# fight (DetentionFight) says how many hits it still takes: show_hits() tilts and holes it, 0 = a heap of pieces without collision.
# Depends on: GymLook, Sfx.
class_name GymCover
extends StaticBody3D

const SIZES := {"table": Vector3(2.7, 1.3, 0.45), "mat": Vector3(2.8, 1.4, 0.7), "cart": Vector3(1.9, 1.32, 0.95), "horse": Vector3(1.8, 1.36, 0.8)}

@export var index := 0
@export var kind := "table"

var _whole: MeshInstance3D
var _broken: MeshInstance3D
var _holes: MeshInstance3D
var _full := 0
var _hits := -1


static func size_of(what: String) -> Vector3:
	return SIZES.get(what, SIZES.table)


func _ready() -> void:
	add_to_group("no_merge")
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size_of(kind)
	cs.shape = b
	cs.position.y = b.size.y * 0.5
	add_child(cs)
	_whole = _mesh(_build())
	_broken = _mesh(_rubble())
	_broken.visible = false


func setup(_fight: Node) -> void:
	pass


func show_hits(hits: int) -> void:
	if hits == _hits:
		return
	var first := _hits < 0
	_full = maxi(_full, hits)
	var was := _hits
	_hits = hits
	_whole.visible = hits > 0
	_broken.visible = hits <= 0
	(get_child(0) as CollisionShape3D).set_deferred("disabled", hits <= 0)
	var worn := 1.0 - float(hits) / maxf(_full, 1.0)
	_whole.rotation = Vector3(deg_to_rad(5.0 * worn), deg_to_rad(3.0 * worn * (1.0 if index % 2 else -1.0)), deg_to_rad(-3.0 * worn))
	_show_holes(_full - hits)
	if first or hits >= was or not is_inside_tree():
		return
	Sfx.play_at("cover_break" if hits <= 0 else "cover_hit", global_position + Vector3.UP * 0.8, 0.9 if kind == "mat" else 1.0)
	if hits > 0:  # it jumps
		var tw := create_tween()
		tw.tween_property(_whole, "position:y", 0.07, 0.05)
		tw.tween_property(_whole, "position:y", 0.0, 0.12).set_ease(Tween.EASE_IN)


func _mesh(m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.visibility_range_end = 95.0
	add_child(mi)
	return mi


func _show_holes(n: int) -> void:
	if _holes:
		_holes.queue_free()
		_holes = null
	if n <= 0 or _hits <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 91 + index
	var dark := GymLook.mat("", Color(0.02, 0.018, 0.015), 1.0, 1.0)
	var torn := GymLook.mat("planks_weathered", Color(0.95, 0.8, 0.6), 0.4)
	var p := GymLook.Parts.new()
	var s := size_of(kind)
	for i in n:
		var at := Vector3(rng.randf_range(-0.32, 0.32) * s.x, rng.randf_range(0.45, 0.85) * s.y, 0.0)
		for side: float in [-1.0, 1.0]:
			var z := side * (s.z * 0.5 if kind != "table" else 0.045)
			p.tube(at + Vector3(0, 0, z), at + Vector3(0, 0, z + side * 0.006), 0.075, dark, 7)
			for k in 7:
				var a := TAU * k / 7.0 + rng.randf()
				p.box(at + Vector3(cos(a) * 0.1, sin(a) * 0.1, z + side * 0.02), Vector3(0.11, 0.018, 0.012), torn, Vector3(0, -side * 25.0, rad_to_deg(a)))
	_holes = MeshInstance3D.new()
	_holes.mesh = p.mesh()
	_whole.add_child(_holes)


# --- the pieces -------------------------------------------------------------------------------------------------------

func _build() -> Mesh:
	var p := GymLook.Parts.new()
	var s := size_of(kind)
	var steel := GymLook.mat("metal_panel", Color(0.62, 0.63, 0.65), 0.8, 0.8, 0.7)
	var rubber := GymLook.mat("", Color(0.03, 0.03, 0.03), 1.0, 0.9)
	match kind:
		"table":  # on its long edge, top towards you, legs and stools behind
			var top := GymLook.mat("plaster_wall", Color(0.95, 0.86, 0.68) if index % 2 else Color(0.5, 0.78, 0.8), 1.9, 0.6)
			p.box(Vector3(0, s.y * 0.5, 0), Vector3(s.x - 0.04, s.y - 0.04, 0.045), top)
			for y: float in [0.02, s.y - 0.02]:
				p.box(Vector3(0, y, 0), Vector3(s.x, 0.04, 0.06), steel)
			for x: float in [-s.x * 0.5 + 0.02, s.x * 0.5 - 0.02]:
				p.box(Vector3(x, s.y * 0.5, 0), Vector3(0.04, s.y, 0.06), steel)
			for x: float in [-0.8, 0.8]:
				p.tube(Vector3(x, 0.12, 0.03), Vector3(x, 0.12, 0.72), 0.022, steel)
				p.tube(Vector3(x, s.y - 0.12, 0.03), Vector3(x, s.y - 0.12, 0.72), 0.022, steel)
				p.tube(Vector3(x, 0.05, 0.72), Vector3(x, s.y - 0.05, 0.72), 0.022, steel)
			p.tube(Vector3(-0.8, s.y * 0.5, 0.34), Vector3(0.8, s.y * 0.5, 0.34), 0.018, steel)
			for x: float in [-1.0, -0.35, 0.35, 1.0]:
				p.tube(Vector3(x, s.y + 0.16, 0.42), Vector3(x, s.y + 0.16, 0.46), 0.16, GymLook.mat("", Color(0.75, 0.2, 0.1), 1.0, 0.55), 14)
				p.tube(Vector3(x, s.y - 0.1, 0.44), Vector3(x, s.y + 0.16, 0.44), 0.016, steel, 6)
		"mat":  # two folded crash mats side by side, strapped, a slab leaning on them
			var blue := GymLook.mat("mattress_linen", Color(0.13, 0.22, 0.52), 1.4, 0.75)
			var gold := GymLook.mat("mattress_linen", Color(0.78, 0.56, 0.12), 1.4, 0.75)
			for i in 4:
				var z := -s.z * 0.5 + 0.09 + i * 0.172
				p.box(Vector3(-0.72, 0.68 + (i % 2) * 0.02, z), Vector3(1.34, 1.34, 0.155), blue if i % 3 else gold, Vector3(0, 0, 0.8 * (i - 1.5)))
				p.box(Vector3(0.7, 0.66 + (i % 3) * 0.02, z), Vector3(1.36, 1.3, 0.155), blue if i % 2 else gold, Vector3(0, 0, -0.7 * (i - 1.5)))
			for x: float in [-1.05, -0.4, 0.38, 1.0]:
				p.box(Vector3(x, 0.7, 0), Vector3(0.05, 1.4, s.z + 0.05), rubber)
			for x: float in [-0.72, 0.7]:  # silver tape over old splits
				p.box(Vector3(x + 0.2, 0.9, -s.z * 0.5 - 0.004), Vector3(0.42, 0.07, 0.012), GymLook.mat("", Color(0.55, 0.56, 0.56), 1.0, 0.45, 0.3), Vector3(0, 0, 14))
		"cart":  # a wire cage on wheels full of old balls
			for x: float in [-s.x * 0.5 + 0.03, 0.0, s.x * 0.5 - 0.03]:
				for z: float in [-s.z * 0.5 + 0.03, s.z * 0.5 - 0.03]:
					p.tube(Vector3(x, 0.14, z), Vector3(x, s.y, z), 0.02, steel, 6)
			for y: float in [0.18, 0.45, 0.72, 1.0, s.y - 0.02]:
				for z: float in [-s.z * 0.5 + 0.03, s.z * 0.5 - 0.03]:
					p.tube(Vector3(-s.x * 0.5, y, z), Vector3(s.x * 0.5, y, z), 0.012, steel, 6)
				for x: float in [-s.x * 0.5 + 0.03, s.x * 0.5 - 0.03]:
					p.tube(Vector3(x, y, -s.z * 0.5), Vector3(x, y, s.z * 0.5), 0.012, steel, 6)
			p.box(Vector3(0, 0.16, 0), Vector3(s.x - 0.05, 0.03, s.z - 0.05), steel)
			for x: float in [-0.8, 0.8]:
				for z: float in [-0.36, 0.36]:
					p.tube(Vector3(x, 0.07, z - 0.02), Vector3(x, 0.07, z + 0.02), 0.07, rubber, 12)
			var rng := RandomNumberGenerator.new()
			rng.seed = 7 + index
			var skins := [GymLook.mat("plaster_wall", Color(0.72, 0.28, 0.08), 0.35, 0.85), GymLook.mat("plaster_wall", Color(0.6, 0.12, 0.1), 0.35, 0.85), GymLook.mat("plaster_wall", Color(0.8, 0.78, 0.7), 0.35, 0.85)]
			for y in 4:
				for x in 6:
					for z in 3:
						var r := 0.13 if (x + y * 2 + z) % 3 else 0.115
						p.ball(Vector3(-0.75 + x * 0.29 + rng.randf_range(-0.03, 0.03), 0.31 + y * 0.245, -0.28 + z * 0.28 + rng.randf_range(-0.02, 0.02)), r, skins[rng.randi() % 3], rng.randf_range(0.8, 1.0))
		_:  # vaulting horse: wooden sections, a leather top
			var wood := GymLook.mat("wood_floor", Color(0.95, 0.76, 0.5), 1.1)
			for i in 4:
				var k := 1.0 - i * 0.07
				p.box(Vector3(0, 0.15 + i * 0.27, 0), Vector3(s.x * k, 0.255, s.z * k), wood)
				for x: float in [-1.0, 1.0]:
					p.box(Vector3(x * (s.x * k * 0.5 + 0.004), 0.17 + i * 0.27, 0), Vector3(0.012, 0.05, 0.2), rubber)
			p.box(Vector3(0, 1.2, 0), Vector3(s.x * 0.8, 0.2, s.z * 0.78), GymLook.mat("mattress_linen", Color(0.4, 0.2, 0.1), 0.7, 0.6))
			p.tube(Vector3(-s.x * 0.4, 1.28, 0), Vector3(s.x * 0.4, 1.28, 0), 0.12, GymLook.mat("mattress_linen", Color(0.4, 0.2, 0.1), 0.7, 0.6), 12)
	return p.mesh()


func _rubble() -> Mesh:
	var p := GymLook.Parts.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 400 + index
	var s := size_of(kind)
	var main := {"table": GymLook.mat("wood_floor", Color(0.8, 0.72, 0.58), 1.6), "mat": GymLook.mat("mattress_linen", Color(0.13, 0.22, 0.52), 1.4, 0.75),
		"cart": GymLook.mat("metal_panel", Color(0.62, 0.63, 0.65), 0.8, 0.8, 0.7), "horse": GymLook.mat("wood_floor", Color(0.95, 0.76, 0.5), 1.1)}[kind] as Material
	for i in 14:
		var big := i < 5
		var size := Vector3(rng.randf_range(0.3, 0.8), rng.randf_range(0.03, 0.09), rng.randf_range(0.12, 0.4)) * (1.0 if big else 0.45)
		p.box(Vector3(rng.randf_range(-0.6, 0.6) * s.x, size.y * 0.5 + rng.randf_range(0.0, 0.05), rng.randf_range(-1.0, 1.0)), size, main,
			Vector3(rng.randf_range(-7, 7), rng.randf() * 360.0, rng.randf_range(-9, 9)))
	if kind == "cart":
		for i in 9:
			p.ball(Vector3(rng.randf_range(-1.6, 1.6), 0.12, rng.randf_range(-1.5, 1.5)), 0.12, GymLook.mat("plaster_wall", Color(0.72, 0.28, 0.08), 0.35, 0.85))
	if kind == "mat":
		for i in 12:  # foam
			p.box(Vector3(rng.randf_range(-1.5, 1.5), 0.05, rng.randf_range(-1.2, 1.2)), Vector3(0.18, 0.1, 0.13), GymLook.mat("plaster_wall", Color(0.85, 0.75, 0.45), 0.3), Vector3(0, rng.randf() * 360.0, 0))
	return p.mesh()
