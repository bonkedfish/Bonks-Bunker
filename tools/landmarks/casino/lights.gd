# CasinoLights - D-216 the hall's real lights (few, small, warm; data "lights"), its own reflection probe (interior ambient, so the day sky never
# leaks in and brass has something to mirror; scripts/casino/casino_room.gd shows it only near), haze and lamp cones. Depends on: CasinoRoomMesh.
extends RefCounted

const Shell := preload("res://tools/landmarks/casino/shell.gd")


static func build(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary) -> int:
	var n := 0
	for l: Dictionary in d.lights:
		var at := Vector3(l.at[0], l.at[1], l.at[2])
		var li: Light3D
		if l.kind == "spot":
			var sp := SpotLight3D.new()
			sp.spot_range = float(l.range)
			sp.spot_angle = float(l.angle)
			sp.spot_angle_attenuation = 0.8
			sp.spot_attenuation = 0.8
			var to := Vector3(l.to[0], l.to[1], l.to[2])
			sp.basis = Basis.looking_at(to - at, Vector3.UP if absf((to - at).normalized().y) < 0.98 else Vector3.FORWARD)
			li = sp
		else:
			var o := OmniLight3D.new()
			o.omni_range = float(l.range)
			o.omni_attenuation = 1.2
			li = o
		li.name = "Light_" + str(l.id)
		li.position = at
		li.light_color = Color(l.color[0], l.color[1], l.color[2])
		li.light_energy = float(l.energy)
		li.shadow_enabled = bool(l.get("shadow", false))
		li.shadow_caster_mask = 0xFFFFF & ~(1024 | 2048)  # not the people: a still shadow map costs nothing
		li.light_size = 0.0
		li.distance_fade_enabled = true
		li.distance_fade_begin = 90.0 if l.has("out") else 40.0
		li.distance_fade_length = 10.0
		if not l.has("out"):
			li.add_to_group("casino_inside_lights", true)
		k.root.add_child(li)
		n += 1
	var p: Dictionary = d.probe
	var rp := ReflectionProbe.new()
	rp.name = "HallProbe"
	rp.interior = true
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	rp.size = Vector3(29.9, 7.2, 39.9)
	rp.position = Vector3(0, 3.4, 0)
	rp.origin_offset = Vector3(1.0, -0.6, -9.0)
	rp.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	rp.ambient_color = Color(p.ambient[0], p.ambient[1], p.ambient[2])
	rp.ambient_color_energy = float(p.energy)
	rp.intensity = float(p.intensity)
	rp.blend_distance = 0.1
	rp.max_distance = 60.0
	k.root.add_child(rp)
	# Smoke that hangs about.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for at: Array in d.get("smoke", []):
		Shell.puff(r, Vector3(at[0], at[1], at[2]), float(at[3]), Color(1.0, 0.62, 0.36, float(at[4])))
	return n
