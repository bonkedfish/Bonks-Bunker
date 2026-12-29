# SkyProbe - D-221 U: the "sky flashes white while moving" probe for a real GPU (D3D12). No arguments, about 110 s, quits by itself.
# In the real game the camera looks 24 degrees up at a fixed heading while it travels like a motorcycle; every frame the picture is
# shrunk and the top of it averaged (0..255). A step of more than JUMP between two frames is a flash: it is logged with place and
# time and the picture before and after is saved. Parts: 1 the answer of the exposure to a dark view and to one broken pixel (NaN),
# with the range as shipped and as it was before D-221; 2 rides by day, low sun and night, high and medium tier.
# Writes tests/_look/sky_probe.txt ("N failure(s)") and sky_probe_*.png. Depends on: tests/look_bench.gd, Atmosphere.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const JUMP := 9.0
const PITCH := 24.0
const RIDES := [["street", 13.0, "high"], ["downtown", 13.0, "high"], ["country", 13.0, "high"], ["country", 7.2, "high"],
	["downtown", 18.8, "high"], ["downtown", 13.0, "medium"], ["country", 23.0, "medium"]]

var b: Node
var bad: MeshInstance3D
var wall: MeshInstance3D
var saved := 0


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz sky", "sky_probe")
	b.main.get_node("UI").visible = false
	b.lines.append("%s, %s, %s" % [RenderingServer.get_video_adapter_name(), OS.get_name(), RenderingServer.get_current_rendering_driver_name()])
	bad = _quad(0.02, "ALBEDO = vec3(0.0 / z);")
	wall = _quad(9.0, "ALBEDO = vec3(0.0);")
	var at: Node = b.main.get_node("Atmosphere")
	var ea: Dictionary = at._a.eye_adapt
	b.hour(13.0)
	var v: Array = await b.spot("country")
	_aim(v[0], 40.0)
	await _wait(2.0)
	for case: Array in [["as shipped", ea.get("min_outdoors", ea.min_sensitivity)], ["old range (80)", 80.0]]:
		var keep: Variant = ea.get("min_outdoors", null)
		ea["min_outdoors"] = case[1]
		b.lines.append("%s, dark view 2.5 s then sky:  %s" % [case[0], await _answer(wall, 2.5)])
		b.lines.append("%s, one NaN speck, one frame:  %s" % [case[0], await _answer(bad, 0.0)])
		if keep == null:
			ea.erase("min_outdoors")
		else:
			ea["min_outdoors"] = keep
	await _wait(1.5)
	for r: Array in RIDES:
		await _ride(str(r[0]), float(r[1]), str(r[2]))
	b.finish("sky_probe.txt")


# The sky's brightness in the frames after `q` was in view: first the calm value, then every second frame, then the peak.
func _answer(q: MeshInstance3D, secs: float) -> String:
	var calm := await _sky()
	q.visible = true
	if secs > 0.0:
		await _wait(secs)
	else:
		await RenderingServer.frame_post_draw
	q.visible = false
	var row := PackedStringArray()
	var peak := 0.0
	for i in 40:
		var s := await _sky()
		peak = maxf(peak, s if i > 0 else 0.0)
		if i % 4 == 1:
			row.append("%.0f" % s)
	await _wait(1.0)
	return "calm %.0f, peak %.0f, then %s" % [calm, peak, " ".join(row)]


func _ride(spot: String, hour: float, tier: String) -> void:
	Graphics.choice = tier
	Graphics._apply()
	b.hour(hour)
	var v: Array = await b.spot(spot)
	var from: Vector3 = v[0]
	var dir := ((v[1] as Vector3) - from) * Vector3(1, 0, 1)
	dir = dir.normalized()
	_aim(from, rad_to_deg(atan2(-dir.x, -dir.z)))
	await _wait(1.5)
	var last := await _sky()
	var last_im := _im
	var worst := 0.0
	var lo := last
	var hi := last
	var jumps := 0
	var frames := 0
	var t0 := Time.get_ticks_msec()
	var y := from.y
	while Time.get_ticks_msec() - t0 < 7000:
		var t := (Time.get_ticks_msec() - t0) / 1000.0
		var p := from + dir * (t * 22.0)
		y = lerpf(y, b.ground_y(p) + 1.7, 0.2)
		b.me.global_position = Vector3(p.x, y + 0.5, p.z)
		b.me.velocity = Vector3.ZERO
		b.cam.global_position = Vector3(p.x, y, p.z)
		b.cam.rotation.x = deg_to_rad(PITCH if fmod(t, 2.0) > 0.5 else -20.0)  # a look down at the road now and then
		var s := await _sky()
		frames += 1
		if fmod(t, 2.0) < 0.6:  # looking down, or the first frames up again
			last = -1.0
			continue
		if last >= 0.0:
			worst = maxf(worst, absf(s - last))
			if absf(s - last) > JUMP:
				jumps += 1
				b.lines.append("  jump %.0f -> %.0f at t %.2f, %s, frame %.1f ms" % [last, s, t, b.cam.global_position.round(), get_process_delta_time() * 1000.0])
				if saved < 8:
					last_im.save_png(ProjectSettings.globalize_path("res://tests/_look/sky_probe_%d_a.png" % saved))
					_im.save_png(ProjectSettings.globalize_path("res://tests/_look/sky_probe_%d_b.png" % saved))
					saved += 1
		last = s
		last_im = _im
		lo = minf(lo, s)
		hi = maxf(hi, s)
	b.lines.append("RIDE %s %.1f h %s: %d frames, top of the picture %.0f..%.0f, worst step %.1f, %d jumps" % [spot, hour, tier, frames, lo, hi, worst, jumps])
	b.check(jumps <= 2, "%s %.1f h %s: no flashes (a roof or a wall sliding past may count once or twice: see the pictures)" % [spot, hour, tier])


var _im: Image


func _sky() -> float:
	await RenderingServer.frame_post_draw
	_im = get_viewport().get_texture().get_image()
	_im.convert(Image.FORMAT_RGB8)
	_im.resize(96, 54, Image.INTERPOLATE_BILINEAR)
	var s := 0.0
	for y in 14:
		for x in 96:
			s += _im.get_pixel(x, y).get_luminance()
	return s / (14.0 * 96.0) * 255.0


func _aim(at: Vector3, yaw: float) -> void:
	b.me.global_position = at + Vector3.UP * 0.5
	b.cam.make_current()
	b.cam.global_position = at
	b.cam.rotation = Vector3(deg_to_rad(PITCH), deg_to_rad(yaw), 0.0)


func _quad(size: float, code: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	m.mesh = q
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = "shader_type spatial; render_mode unshaded, fog_disabled, cull_disabled; uniform float z = 0.0; void fragment() { %s }" % code
	m.material_override = sm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	b.cam.add_child(m)
	m.position = Vector3(0.0, -0.1 if size < 1.0 else 0.0, -0.8)
	return m


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
