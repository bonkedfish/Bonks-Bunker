# GearWobble — D-164 simple springy wobble (Main child "GearWobble", every peer, presentation only):
#   gear   every worn gear mesh in group "wobble" (CharacterAnimator: backpack, bedroll, pouches, holster from
#          player_gear.json, zombie rags) lags behind its bone's motion on a damped spring, turning up to max_deg
#   hair   long hair (hair_recolor.gdshader) of the players and Bonk swings: per-instance sway_push from the body's
#          motion on a damped spring, only the hair below the ears moves
# Only within range_m of the camera, at most max_bodies bodies' hair; graphics tier cloth_wobble (low: off, all at
# rest). Nothing networked: each peer springs what it sees. Depends on: data/art/character_wear.json "wobble",
# Graphics.
class_name GearWobble
extends Node

const HAIR_SHADER_PATH := "res://shaders/hair_recolor.gdshader"

var _w: Dictionary
var _on := true
var _gear := {}  # node id -> {n, rest: Basis, prev: Vector3, vel: Vector3, off: Vector2, ov: Vector2}
var _hair := {}  # body id -> {b, meshes: Array, prev, vel, push: Vector3, pv: Vector3, h}


func _ready() -> void:
	_w = DataLoader.load_json("res://data/art/character_wear.json").get("wobble", {})
	var g := get_node_or_null("/root/Graphics")
	if g:
		_on = bool(g.setting("cloth_wobble", true))
		g.tier_changed.connect(func(_t: String) -> void: _on = bool(g.setting("cloth_wobble", true)))


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or delta <= 0.0:
		return
	var range_sq := float(_w.get("range_m", 35.0)) * float(_w.get("range_m", 35.0))
	for n: Node in get_tree().get_nodes_in_group("wobble"):
		var m := n as Node3D
		var id := m.get_instance_id()
		if not _gear.has(id):
			_gear[id] = {"n": m, "rest": m.basis, "prev": m.global_position, "vel": Vector3.ZERO, "off": Vector2.ZERO, "ov": Vector2.ZERO}
		var s: Dictionary = _gear[id]
		if not _on or m.global_position.distance_squared_to(cam.global_position) > range_sq:
			if s.off != Vector2.ZERO:
				s.off = Vector2.ZERO
				m.basis = s.rest
			s.prev = m.global_position
			continue
		var p := m.global_position
		var v: Vector3 = (p - (s.prev as Vector3)) / delta
		var acc: Vector3 = (v - (s.vel as Vector3)) / delta
		s.prev = p
		s.vel = v
		var pb := (m.get_parent() as Node3D).global_transform.basis.orthonormalized()
		var la := pb.inverse() * acc  # in the bone's frame
		var wb: Array = m.get_meta("wobble")
		var k := float(wb[0])
		var c := float(wb[1])
		var mx := deg_to_rad(float(wb[2]))
		var force := Vector2(la.z, -la.x) * 0.02  # lag: pitch with fore / aft, roll with side to side
		s.ov += (force * k - (s.off as Vector2) * k - (s.ov as Vector2) * c) * delta
		s.off = ((s.off as Vector2) + (s.ov as Vector2) * delta).clamp(Vector2(-mx, -mx), Vector2(mx, mx))
		m.basis = (s.rest as Basis) * Basis.from_euler(Vector3(s.off.x, 0.0, s.off.y))
	_hair_step(delta, cam)
	for id: int in _gear.keys():
		if not is_instance_valid(_gear[id].n):
			_gear.erase(id)


func _hair_step(delta: float, cam: Camera3D) -> void:
	var bodies: Array = get_tree().get_nodes_in_group("players")
	for c in get_tree().get_nodes_in_group("companions"):
		if c.visible and not c.is_in_group("players"):  # at home (D-217)
			bodies.append(c)
	var done := 0
	var range_sq := float(_w.get("range_m", 35.0)) * float(_w.get("range_m", 35.0))
	for body: Node in bodies:
		var b := body as Node3D
		if b == null or not b.is_inside_tree():
			continue
		var id := b.get_instance_id()
		if not _hair.has(id):
			var meshes: Array = []
			var top := 0.0
			for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
				var mat := mi.material_override if mi.material_override else mi.get_active_material(0)
				if mat is ShaderMaterial and (mat as ShaderMaterial).shader and (mat as ShaderMaterial).shader.resource_path == HAIR_SHADER_PATH:
					meshes.append(mi)
				if mi.skin and mi.mesh:
					top = maxf(top, mi.mesh.get_aabb().end.y)
			_hair[id] = {"b": b, "meshes": meshes, "prev": b.global_position, "vel": Vector3.ZERO, "push": Vector3.ZERO,
				"pv": Vector3.ZERO, "h": top if top > 0.0 else 1.8}
		var s: Dictionary = _hair[id]
		if (s.meshes as Array).is_empty():
			continue
		var far := b.global_position.distance_squared_to(cam.global_position) > range_sq
		if not _on or far or done >= int(_w.get("max_bodies", 12)):
			s.prev = b.global_position
			continue
		done += 1
		var v: Vector3 = (b.global_position - (s.prev as Vector3)) / delta
		var acc: Vector3 = (v - (s.vel as Vector3)) / delta
		s.prev = b.global_position
		s.vel = v
		var k := float(_w.hair_stiffness)
		var c := float(_w.hair_damping)
		var local := b.global_transform.basis.orthonormalized().inverse() * (-acc * 0.01)
		s.pv += (local * k - (s.push as Vector3) * k - (s.pv as Vector3) * c) * delta
		var mx := float(_w.hair_max_m)
		s.push = ((s.push as Vector3) + (s.pv as Vector3) * delta).clamp(Vector3(-mx, -mx, -mx), Vector3(mx, mx, mx))
		var unit := float(s.h) / 1.8  # model units per metre (Mixamo skeletons are in centimetres)
		for m: Variant in s.meshes:  # untyped: a re-dressed body frees its old hair meshes
			if not is_instance_valid(m):
				_hair.erase(id)  # rebuilt next frame with the new meshes
				break
			var mi := m as MeshInstance3D
			mi.set_instance_shader_parameter("sway_push", (s.push as Vector3) * unit)
			mi.set_instance_shader_parameter("body_h", s.h)
	for id: int in _hair.keys():
		if not is_instance_valid(_hair[id].b):
			_hair.erase(id)
