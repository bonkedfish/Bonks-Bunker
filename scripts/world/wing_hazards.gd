# WingHazards - D-227 live cables, a gas leak and an acid puddle inside a building: a node of the place's scene (plan key "nodes"), on every peer. data/tuning/<file>.json "hazards":
#   [{id, kind: arc | gas | acid, rect [x0, z0, x1, z1] (the place's frame), y [low, high], dps, effect?, off: quest flag that ends it, at: [[x, y, z], ...] where it sparks / steams, say}]
# Host: whoever stands in one loses health twice a second. Every peer: sparks with a blue flicker, or a yellow haze, while its camera is near; a line the first time you step in.
# The flags are the party's, so a joining player sees at once what is off. "Reduce flashing lights": no flicker.
# Depends on: DataLoader, QuestDirector (group "quests"), QuestRules, FlashSetting, DropZone.toast (HUD), Sfx.
class_name WingHazards
extends Node3D

const TICK_S := 0.5
const SEE_M := 34.0

@export var file := "res://data/tuning/college.json"

var list: Array = []
var _on: Array[bool] = []
var _nodes: Array = []             # per hazard: [CPUParticles3D, ...]
var _light: OmniLight3D            # one light for all arcs: it jumps to the one that sparks
var _told := {}
var _tick := 0.0
var _spark := 0.0
var _quests: Node
static var _meshes := {}


func _ready() -> void:
	add_to_group("wing_hazards")
	list = DataLoader.load_json(file).get("hazards", [])
	for h: Dictionary in list:
		_on.append(true)
		_nodes.append([])
	_light = OmniLight3D.new()
	_light.light_color = Color(0.55, 0.75, 1.0)
	_light.omni_range = 7.0
	_light.visible = false
	add_child(_light)


# "" or what is wrong with a hazard (tests).
static func check(h: Dictionary) -> String:
	for key: String in ["id", "kind", "rect", "y", "dps", "off", "at"]:
		if not h.has(key):
			return "has no %s" % key
	if not str(h.kind) in ["arc", "gas", "acid"]:
		return "is of no known kind"
	return "" if (h.rect as Array).size() == 4 and float(h.rect[0]) < float(h.rect[2]) and float(h.rect[1]) < float(h.rect[3]) else "has a crooked rect"


static func inside(h: Dictionary, p: Vector3) -> bool:
	return p.x > float(h.rect[0]) and p.z > float(h.rect[1]) and p.x < float(h.rect[2]) and p.z < float(h.rect[3]) and p.y > float(h.y[0]) and p.y < float(h.y[1])


func _physics_process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK_S
	if _quests == null:
		_quests = get_tree().get_first_node_in_group("quests")
	for i in list.size():
		_on[i] = _quests == null or not QuestRules.flag_met(_quests.flags, str(list[i].off))
	var back := global_transform.affine_inverse()
	var host := multiplayer.has_multiplayer_peer() and multiplayer.is_server()
	for p: Node3D in get_tree().get_nodes_in_group("players"):
		if int(p.get("peer_id")) <= 0 or p.health.is_dead():
			continue
		var at := back * p.global_position
		for i in list.size():
			if not _on[i] or not inside(list[i], at):
				continue
			if host:
				p.health.apply_inner_damage(float(list[i].dps) * TICK_S)
				if "effects" in p and list[i].has("effect"):
					p.effects.host_add(str(list[i].effect))
			if p.is_in_group("local_player") and not _told.has(i):
				_told[i] = true
				DropZone.toast(self, str(list[i].say), 5.0)
	_show(back)


# The clouds and the sparks exist only near a camera.
func _show(back: Transform3D) -> void:
	var cam := get_viewport().get_camera_3d()
	for i in list.size():
		var h: Dictionary = list[i]
		var near := false
		if cam and _on[i]:
			var c := back * cam.global_position
			near = Vector2(c.x - clampf(c.x, h.rect[0], h.rect[2]), c.z - clampf(c.z, h.rect[1], h.rect[3])).length() < SEE_M
		if near and (_nodes[i] as Array).is_empty():
			for q: Array in h.at:
				var n := _haze(h) if str(h.kind) == "gas" else _sparks(str(h.kind))
				n.position = Vector3(q[0], q[1], q[2])
				add_child(n)
				_nodes[i].append(n)
		elif not near and not (_nodes[i] as Array).is_empty():
			for n: Node in _nodes[i]:
				n.queue_free()
			_nodes[i].clear()


func _process(delta: float) -> void:
	_spark -= delta
	if _light.visible:
		_light.light_energy = maxf(0.0, _light.light_energy - delta * 26.0)
		_light.visible = _light.light_energy > 0.05
	if _spark > 0.0:
		return
	_spark = randf_range(0.25, 1.1)
	var live: Array = []
	for i in list.size():
		if str(list[i].kind) == "arc":
			live.append_array(_nodes[i])
	if live.is_empty():
		return
	var n: CPUParticles3D = live[randi() % live.size()]
	n.restart()
	_light.global_position = n.global_position + Vector3.UP * 0.25
	_light.light_energy = 1.2 if FlashSetting.reduced() else randf_range(2.5, 5.0)
	_light.visible = true
	Sfx.play_at("breaker_buzz", n.global_position, randf_range(1.1, 1.7), -9.0)


func _sparks(kind: String) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = kind == "arc"
	p.emitting = kind != "arc"
	p.amount = 18 if kind == "arc" else 8
	p.lifetime = 0.6 if kind == "arc" else 1.6
	p.explosiveness = 0.9 if kind == "arc" else 0.0
	p.direction = Vector3.UP
	p.spread = 75.0 if kind == "arc" else 20.0
	p.initial_velocity_min = 1.2 if kind == "arc" else 0.1
	p.initial_velocity_max = 3.6 if kind == "arc" else 0.3
	p.gravity = Vector3(0, -9.0 if kind == "arc" else 0.2, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.08 if kind == "arc" else 0.9
	p.mesh = _dot("spark" if kind == "arc" else "drop")
	p.visibility_range_end = SEE_M + 10.0
	return p


# A thin yellow haze that hangs over the floor of the whole rect.
func _haze(h: Dictionary) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 22
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.direction = Vector3(1, 0, 0)
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.22
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3((float(h.rect[2]) - float(h.rect[0])) * 0.42, 0.45, (float(h.rect[3]) - float(h.rect[1])) * 0.42)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0)); fade.add_point(Vector2(0.4, 1)); fade.add_point(Vector2(1, 0))
	p.scale_amount_curve = fade
	p.mesh = _dot("haze")
	p.visibility_range_end = SEE_M + 10.0
	return p


static func _dot(kind: String) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var out: PrimitiveMesh
	if kind == "haze":   # a soft round card
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		g.width = 64; g.height = 64
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color(0.72, 0.78, 0.30, 0.13), Color(0.72, 0.78, 0.30, 0.0)])
		g.gradient = ramp
		m.albedo_texture = g
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		out = QuadMesh.new()
		(out as QuadMesh).size = Vector2(1.9, 1.9)
	else:
		m.albedo_color = Color(0.80, 0.92, 1.0) if kind == "spark" else Color(0.62, 0.74, 0.14)
		out = BoxMesh.new()
		(out as BoxMesh).size = Vector3(0.014, 0.014, 0.04) if kind == "spark" else Vector3(0.03, 0.03, 0.03)
	out.material = m
	_meshes[kind] = out
	return out
