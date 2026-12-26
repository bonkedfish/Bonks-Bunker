# BedPlanter - D-219: fills garden beds with drifts of bedding plants (crossed cards of assets/yanney/flower_atlas.png, shaders/flower_bed.gdshader) into the kit's
# "bloom" meshes, one per `block_m` square so the far ones cull. What grows where: "species" and "mixes" in data/landmarks/yanney_beds.json.
# Tool time only. Depends on: LandmarkKit, data/landmarks/yanney_beds.json.
extends RefCounted

const MAT := "bloom"

var cfg: Dictionary
var count := 0
var _k: LandmarkKit
var _y: Callable
var _rng: RandomNumberGenerator
var _noise := FastNoiseLite.new()


func _init(k: LandmarkKit, ground: Callable, rng: RandomNumberGenerator) -> void:
	cfg = DataLoader.load_json("res://data/landmarks/yanney_beds.json")
	_k = k
	_y = ground
	_rng = rng
	_noise.seed = 219
	_noise.frequency = 1.0 / float(cfg.drift_m)
	k._worn[MAT] = ""  # not a worn material: its own shader
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/flower_bed.gdshader")
	m.set_shader_parameter("atlas", load("res://assets/yanney/flower_atlas.png"))
	k._mats[MAT] = m


# One plant of species `id` at (x, z): crossed cards, each its own size, tint and turn.
func plant(id: String, x: float, z: float, scale := 1.0, base := NAN) -> void:
	var sp: Dictionary = cfg.species[id]
	var i := int(sp.tile)
	var h := float(sp.h) * scale * _rng.randf_range(0.78, 1.18)
	var w := float(sp.w) * scale * _rng.randf_range(0.85, 1.15)
	var uv := Vector2(i % 4, i / 4) * 0.25
	var top := float(sp.top)  # share of the tile that is filled
	var y0: float = float(_y.call(x, z)) - 0.02 if is_nan(base) else base
	var g := _rng.randf_range(0.82, 1.08)
	var tint := Color(g * _rng.randf_range(0.94, 1.06), g, g * _rng.randf_range(0.9, 1.04), _rng.randf())
	if _rng.randf() < float(cfg.dry_share):
		tint = Color(tint.r * 0.86, tint.g * 0.66, tint.b * 0.45, tint.a)
	var turn := _rng.randf() * PI
	var n := int(sp.get("cards", 3))
	for c in n:
		var a := turn + PI * c / n
		var e := Vector3(cos(a), 0, sin(a)) * w * 0.5
		var nudge := Vector3(-e.z, 0, e.x).normalized() * w * _rng.randf_range(-0.1, 0.1)
		var flip := _rng.randf() < 0.5
		_card(Vector3(x, y0, z) + nudge, e, h, uv, top, flip, tint, h)
	count += 1


# Creeper hung flat on a wall: c = middle of its foot, right = along the wall, out = off the wall.
func creeper(c: Vector3, right: Vector3, out: Vector3, w: float, h: float) -> void:
	var nx := maxi(1, roundi(w / 0.75))
	var ny := maxi(1, roundi(h / 0.8))
	var reach := []
	for i in nx:
		reach.append(_rng.randf_range(0.25, 1.0))
	for i in nx:
		for j in ny:
			if float(j) / ny > float(reach[i]) or _rng.randf() < 0.12:
				continue
			var p := c + right * (w * ((i + 0.5) / nx - 0.5) + _rng.randf_range(-0.25, 0.25)) + Vector3.UP * maxf(-0.05, h * j / ny + _rng.randf_range(-0.35, 0.35)) + out * _rng.randf_range(0.03, 0.09)
			var g := _rng.randf_range(0.7, 1.05)
			_card(p, right * _rng.randf_range(0.42, 0.7), _rng.randf_range(0.9, 1.4), Vector2(0.75, 0.75), 1.0, _rng.randf() < 0.5, Color(g, g, g, 1), -1.0)


func _card(p: Vector3, e: Vector3, h: float, uv: Vector2, top: float, flip: bool, tint: Color, plant_h: float) -> void:
	var st: SurfaceTool = _k._st(MAT, p)
	var u0 := uv.x + 0.002
	var u1 := uv.x + 0.248
	if flip:
		var t := u0
		u0 = u1
		u1 = t
	var v1 := uv.y + 0.249
	var v0 := uv.y + 0.25 - 0.248 * top
	var up := Vector3.UP * h
	var n := (_k.frame.basis * e.cross(Vector3.UP)).normalized()
	for q: Array in [[p - e, u0, v1, 0.0], [p - e + up, u0, v0, h], [p + e + up, u1, v0, h], [p - e, u0, v1, 0.0], [p + e + up, u1, v0, h], [p + e, u1, v1, 0.0]]:
		st.set_normal(n)
		st.set_uv(Vector2(q[1], q[2]))
		st.set_uv2(Vector2(q[3], plant_h))
		st.set_color(tint)
		st.add_vertex(_k.frame * (q[0] as Vector3))
	_k._tris += 2


# Which species of a mix grows here: drifts (blobs of one kind) from slow noise.
func pick(mix: String, x: float, z: float) -> String:
	var l: Array = cfg.mixes[mix]
	var v := clampf(_noise.get_noise_2d(x, z) * 0.9 + 0.5 + _rng.randf_range(-0.07, 0.07), 0.0, 0.999)
	var w := clampf(_noise.get_noise_2d(x * 1.7 + 311.0, z * 1.7 - 97.0) * 0.9 + 0.5, 0.0, 0.999)
	return str(l[int(fposmod(v * 1.9 + w, 1.0) * l.size())])


# Plants a bed: every point of a jittered grid inside `inside` (Callable(x, z) -> mix id or ""), density per m2.
func fill(lo: Vector2, hi: Vector2, density: float, inside: Callable) -> void:
	var s := 1.0 / sqrt(density)
	var z := lo.y
	while z < hi.y:
		var x := lo.x
		while x < hi.x:
			var p := Vector2(x + _rng.randf() * s, z + _rng.randf() * s)
			var mix := str(inside.call(p.x, p.y))
			if mix != "":
				plant(pick(mix, p.x, p.y), p.x, p.y)
			x += s
		z += s
