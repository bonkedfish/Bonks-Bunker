# CasinoKit - D-200 shared pieces of the casino tables: the card quad + atlas material (shaders/casino_card.gdshader),
# chip sizes and denominations (ChipPile, TableChips), small seat tags, felt / wood / brass
# materials, seat spots for E, and the host's chip bookkeeping on a player's inventory (item casino_chip).
# Visual helpers only touch nodes; chip calls are host-only (they change inventories).
# Depends on: InventoryHolder (Player child "inventory"), shaders/casino_card.gdshader, assets/casino/*.png.
class_name CasinoKit
extends RefCounted

const CHIP := "casino_chip"
const CARD_W := 0.063
const CARD_H := 0.088
const CHIP_R := 0.02
const CHIP_H := 0.0034
const DENOMS := [100, 25, 5, 1]
const DENOM_COLORS := [Color(0.1, 0.1, 0.11), Color(0.1, 0.5, 0.24), Color(0.78, 0.1, 0.12), Color(0.92, 0.92, 0.9)]

static var _card_mat: ShaderMaterial
static var _card_mesh: QuadMesh
static var _mats := {}


static func card_mesh() -> QuadMesh:
	if _card_mesh == null:
		_card_mesh = QuadMesh.new()
		_card_mesh.size = Vector2(CARD_W, CARD_H)
		_card_mat = ShaderMaterial.new()
		_card_mat.shader = load("res://shaders/casino_card.gdshader")
		_card_mat.set_shader_parameter("atlas", load("res://assets/casino/cards.png"))
		_card_mesh.material = _card_mat
	return _card_mesh


# A card lying flat (face up on the table's +Y), long side along local z.
static func make_card(parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = card_mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 25.0
	mi.rotation.x = -PI * 0.5
	parent.add_child(mi)
	return mi


static func set_card(mi: MeshInstance3D, c: int) -> void:
	mi.set_instance_shader_parameter("card", c)


# JSON numbers arrive as floats: the same list as ints (so has() / find() with ints work).
static func ints(a: Array) -> Array:
	var out := []
	for v in a:
		out.append(int(v))
	return out


static func mat(id: String) -> Material:
	if _mats.has(id):
		return _mats[id]
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	match id:
		"felt":
			m.albedo_texture = load("res://assets/casino/felt.png")
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.8
			m.roughness = 1.0
		"felt_blue":
			m.albedo_texture = load("res://assets/casino/felt.png")
			m.albedo_color = Color(0.45, 0.6, 1.4)
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.8
			m.roughness = 1.0
		"print_blackjack", "print_holdem":  # D-216 printed felt: the texture is the table's own xz rectangle
			var holdem := id == "print_holdem"
			m.albedo_texture = load("res://assets/casino/felt_holdem.png" if holdem else "res://assets/casino/felt_blackjack.png")
			var size := Vector2(2.7, 1.7) if holdem else Vector2(2.56, 1.6)
			m.uv1_scale = Vector3(1.0 / size.x, 1.0 / size.y, 1.0)
			m.uv1_offset = Vector3(0.5, 0.5 if holdem else 0.25, 0.0)
			m.roughness = 0.95
			m.metallic_specular = 0.2
		"print_roulette":
			m.albedo_texture = load("res://assets/casino/roulette_layout.png")
			m.albedo_color = Color(0.40, 0.40, 0.39)  # D-216 C: under the lamp the print went lime and pink
			m.metallic_specular = 0.15
			m.roughness = 1.0
		"wheel_face":
			m.albedo_texture = load("res://assets/casino/roulette_wheel.png")
			m.roughness = 0.3
			m.metallic = 0.1
		"rail":
			m.albedo_color = Color(0.13, 0.05, 0.035)
			m.roughness = 0.38
		"leather":
			m.albedo_color = Color(0.32, 0.06, 0.06)
			m.roughness = 0.42
			if ResourceLoader.exists("res://assets/casino/tufted_normal.png"):  # the room's own upholstery
				m.normal_enabled = true
				m.normal_texture = load("res://assets/casino/tufted_normal.png")
				m.normal_scale = 0.7
				m.uv1_triplanar = true
				m.uv1_scale = Vector3.ONE * 3.2
		"drink":
			m.albedo_color = Color(0.72, 0.36, 0.08)
			m.roughness = 0.08
			m.emission_enabled = true
			m.emission = Color(0.5, 0.2, 0.03)
			m.emission_energy_multiplier = 0.25
		"wood":
			m.albedo_color = Color(0.36, 0.18, 0.09)
			m.roughness = 0.35
			if ResourceLoader.exists("res://assets/casino/walnut.png"):
				m.albedo_color = Color.WHITE
				m.albedo_texture = load("res://assets/casino/walnut.png")
				m.uv1_triplanar = true
				m.uv1_scale = Vector3.ONE * 0.8
		"brass":
			m.albedo_color = Color(0.85, 0.65, 0.25)
			m.metallic = 0.9
			m.roughness = 0.3
		"chrome":
			m.albedo_color = Color(0.85, 0.85, 0.88)
			m.metallic = 1.0
			m.roughness = 0.15
		"black":
			m.albedo_color = Color(0.05, 0.05, 0.06)
			m.roughness = 0.4
		"cabinet":
			m.albedo_color = Color(0.55, 0.06, 0.08)
			m.metallic = 0.4
			m.roughness = 0.35
		"glow":
			m.albedo_color = Color(1.0, 0.85, 0.4)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.75, 0.3)
			m.emission_energy_multiplier = 2.0
		"ball":
			m.albedo_color = Color(0.96, 0.96, 0.94)
			m.roughness = 0.2
		_:
			m.albedo_color = Color(0.5, 0.5, 0.5)
	_mats[id] = TableWear.worn(id, m) if TableWear.has(id) else m  # D-218
	return _mats[id]


# --- chips ---------------------------------------------------------------------------------------------------

# D-216 small text over the felt or the rail: always the same modest size, only near enough to read.
static func tag(parent: Node3D, at: Vector3, height := 0.026, range_m := 7.0) -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 40
	l.pixel_size = height / 40.0
	l.outline_size = 10
	l.outline_modulate = Color(0, 0, 0, 0.75)
	l.no_depth_test = false
	l.position = at
	l.visibility_range_end = range_m
	parent.add_child(l)
	return l


# --- seats -----------------------------------------------------------------------------------------------------

# An E spot (group sport_spots) at local `pos` of `target`; target.request_use(index) answers.
static func spot(target: Node3D, pos: Vector3, index: int, text: String, size := Vector3(0.8, 1.6, 0.8)) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Spot_%d" % index
	body.collision_layer = 8
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	body.position = pos + Vector3(0.0, size.y * 0.5, 0.0)
	body.add_to_group("sport_spots")
	body.set_meta("target", target)
	body.set_meta("index", index)
	body.set_meta("display_name", text)
	target.add_child(body)
	return body


# --- host: chips on a player's inventory ---------------------------------------------------------------------

static func chips(p: Node) -> int:
	return int(p.inventory.count(CHIP)) if p else 0


# Takes n chips; false (nothing taken) if they don't have them.
static func take(p: Node, n: int) -> bool:
	if p == null or n <= 0 or chips(p) < n:
		return false
	return int(p.inventory.host_remove(CHIP, n)) == n


static func give(p: Node, n: int) -> void:
	if p and n > 0:
		p.inventory.host_add(CHIP, n)


static func player(tree: SceneTree, peer: int) -> Node:
	for p in tree.get_nodes_in_group("players"):
		if int(p.peer_id) == peer:
			return p
	return null


static func local_player(tree: SceneTree) -> Node:
	return tree.get_first_node_in_group("local_player")


static func name_of(tree: SceneTree, peer: int) -> String:
	var p := player(tree, peer)
	if p == null:
		return "Player"
	return str(p.net_name) if str(p.net_name) != "" else "Player %d" % peer
