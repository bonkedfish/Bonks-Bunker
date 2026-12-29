# ChimneySmoke - D-227 a thin column of smoke over a stove pipe, so that one sees from far that somebody lives here. Presentation only, every peer its own, never synced.
# One GPUParticles3D, the same kind of material as the smoke of FxDirector and the crater (no new shader); gone past far_m and in the tiers without smoke (Graphics "fx_smoke").
# Used by landmarks ("nodes" of a place). Depends on: Graphics.
class_name ChimneySmoke
extends Node3D

@export var far_m := 380.0
@export var amount := 22
@export var tall_m := 11.0

static var _puff: ImageTexture


func _ready() -> void:
	if DisplayServer.get_name() == "headless" or not bool(Graphics.setting("fx_smoke", true)):
		return
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.fixed_fps = 15
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(16, tall_m + 6.0, 16))
	p.visibility_range_end = far_m
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.25, 1, 0.1)
	pm.spread = 7.0
	pm.initial_velocity_min = tall_m / 11.0
	pm.initial_velocity_max = tall_m / 8.0
	pm.gravity = Vector3(0.09, 0.0, 0.04)
	pm.angle_max = 360.0
	pm.angular_velocity_min = -9.0
	pm.angular_velocity_max = 9.0
	pm.scale_min = 0.8
	pm.scale_max = 1.2
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.16)); grow.add_point(Vector2(1, 1.0))
	var ct := CurveTexture.new(); ct.curve = grow
	pm.scale_curve = ct
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.08, 0.5, 1.0])
	g.colors = PackedColorArray([Color(0.52, 0.50, 0.47, 0.0), Color(0.52, 0.50, 0.47, 0.34), Color(0.60, 0.58, 0.55, 0.16), Color(0.66, 0.64, 0.61, 0.0)])
	var gt := GradientTexture1D.new(); gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _dot()
	var q := QuadMesh.new(); q.size = Vector2.ONE * 3.0; q.material = m
	p.draw_pass_1 = q
	add_child(p)


static func _dot() -> ImageTexture:  # a soft dot eaten by noise, made once
	if _puff == null:
		var n := FastNoiseLite.new(); n.seed = 11; n.frequency = 0.07
		var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
		for y in 48:
			for x in 48:
				var d := Vector2(x - 23.5, y - 23.5).length() / 23.5
				img.set_pixel(x, y, Color(1, 1, 1, smoothstep(0.0, 0.75, 1.0 - d) * clampf(0.75 + n.get_noise_2d(x, y), 0.0, 1.0)))
		_puff = ImageTexture.create_from_image(img)
	return _puff
