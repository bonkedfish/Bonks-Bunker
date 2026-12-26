# ChipPile - D-216 an amount of casino chips as real chips: one MultiMesh (one draw), stacked by denomination (100 black,
# 25 green, 5 red, 1 white), each chip a hair off the one below. `tidy` stacks stand in a neat row (a player's own chips, the
# rack), others are a bet. Looks only. Depends on: CasinoKit (sizes, colours), shaders/casino_chip.gdshader.
class_name ChipPile
extends MultiMeshInstance3D

const MAX := 60
const HIGH := 14   # chips in one stack

static var _chip: CylinderMesh

var amount := -1
var tidy := false
var _rng := RandomNumberGenerator.new()


func _init(neat := false, seed_v := 1) -> void:
	tidy = neat
	_rng.seed = seed_v
	if _chip == null:
		_chip = CylinderMesh.new()
		_chip.top_radius = CasinoKit.CHIP_R
		_chip.bottom_radius = CasinoKit.CHIP_R
		_chip.height = CasinoKit.CHIP_H * 0.94
		_chip.radial_segments = 18
		_chip.rings = 0
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/casino_chip.gdshader")
		m.set_shader_parameter("radius", CasinoKit.CHIP_R)
		_chip.material = m
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _chip
	multimesh.instance_count = MAX
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 22.0
	visible = false


func show_amount(n: int) -> void:
	if n == amount:
		return
	amount = n
	visible = n > 0
	if n <= 0:
		return
	var counts := split(n, tidy)
	var k := 0
	var stack := 0
	var r := CasinoKit.CHIP_R
	for i in counts.size():
		var many := counts[i]
		while many > 0 and k < MAX:
			var here := mini(many, HIGH)
			many -= here
			var at := Vector2((stack % 4) * r * 2.1, (stack / 4) * r * 2.1) if tidy else _spot(stack) * r * 2.08
			stack += 1
			var off := Vector2.ZERO
			for c in here:
				if k >= MAX:
					break
				off = (off + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * (0.0006 if tidy else 0.0016)).limit_length(0.004)
				multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU),
					Vector3(at.x + off.x, (c + 0.5) * CasinoKit.CHIP_H, at.y + off.y)))
				multimesh.set_instance_color(k, CasinoKit.DENOM_COLORS[i])
				k += 1
	multimesh.visible_instance_count = k


# Round the first stack, like chips put down by hand.
func _spot(i: int) -> Vector2:
	if i == 0:
		return Vector2.ZERO
	var a := deg_to_rad(60.0 * ((i - 1) % 6) + 20.0)
	return Vector2(cos(a), sin(a)) * (1.0 + (i - 1) / 6)


# How many of each denomination: the fewest for a bet; a player's own stacks keep change (5s and 1s to bet with).
static func split(n: int, change := false) -> PackedInt32Array:
	var out := PackedInt32Array([0, 0, 0, 0])
	if not change:
		for i in 4:
			out[i] = n / int(CasinoKit.DENOMS[i])
			n -= out[i] * int(CasinoKit.DENOMS[i])
		return out
	out[3] = n % 5 + (10 if n >= 40 else 0)
	var fives := (n - out[3]) / 5
	out[2] = mini(fives % 5 + 10, fives) if fives >= 15 else fives
	if (fives - out[2]) % 5 != 0:
		out[2] = fives
	var quarters := (fives - out[2]) / 5
	out[1] = quarters if quarters < 12 else quarters % 4 + 8
	out[0] = (quarters - out[1]) / 4
	return out
