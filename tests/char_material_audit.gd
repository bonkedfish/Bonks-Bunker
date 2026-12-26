# Purpose (D-212): prints every material each character model really draws with (after CharacterAnimator dressed it):
# class / shader, colour texture, mean + 5..95 % linear luminance, mean saturation, roughness, specular, metallic,
# rim, normal map. Read-only. Run: godot --headless --path . res://tests/char_material_audit.tscn [-- --ids=a,b]
# Depends on: CharacterAnimator, AppearanceRules, ZombieLook.
extends Node3D

var _lum := {}


func _ready() -> void:
	var ids := ["mh_human", "mx_bonk", "mx_meekachu", "mx_evan", "mx_john_pork", "mx_dancer_1", "mx_dancer_2", "mx_dancer_3",
		"ubc_scavenger_m", "ubc_ranger_f", "survivor_lis", "survivor_sam", "mx_warzombie", "mx_zombiegirl", "mx_parasite",
		"mx_copzombie", "mx_warrok", "mx_ch10", "zombie_basic"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ids="):
			ids = Array(a.trim_prefix("--ids=").split(","))
	for id: String in ids:
		if id == "mh_human":
			for b: Array in [["male_avg", "casual", "short"], ["male_avg", "work", "slicked"], ["female_avg", "casual", "long"],
					["female_heavy", "shorts", "ponytail"]]:
				var look := AppearanceRules.default_look()
				look.body = b[0]; look.outfit = b[1]; look.hair = b[2]
				_dump("mh " + " ".join(b), AppearanceRules.model_of(look), AppearanceRules.dress(look))
		else:
			_dump(id, id, {})
	get_tree().quit()


func _dump(title: String, id: String, over: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	var a := CharacterAnimator.new()
	add_child(a)
	a.set_model(id, false, over)
	print("## %s (%d ms)" % [title, Time.get_ticks_msec() - t0])
	for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.visible:
			continue
		for si in mi.mesh.get_surface_count():
			var n: int = mi.mesh.surface_get_array_len(si) if mi.mesh is ArrayMesh else 0
			print("  %s[%d] v%d %s" % [mi.name, si, n, _mat(mi.get_active_material(si))])
	a.free()


func _mat(m: Material) -> String:
	if m is ShaderMaterial:
		var sm := m as ShaderMaterial
		var s := sm.shader.resource_path.get_file() + " "
		for k: String in ["roughness", "specular", "sheen", "rim", "tint", "albedo_tint", "has_normal"]:
			var v: Variant = sm.get_shader_parameter(k)
			if v != null:
				s += "%s=%s " % [k, v]
		return s + _tex(sm.get_shader_parameter("albedo_tex"))
	if m is BaseMaterial3D:
		var b := m as BaseMaterial3D
		return "std col=%s rough=%.2f spec=%.2f metal=%.2f rim=%s nrm=%s alpha=%d cull=%d rtex=%s em=%s %s" % [b.albedo_color.to_html(), b.roughness,
			b.metallic_specular, b.metallic, b.rim if b.rim_enabled else "-", b.normal_scale if b.normal_enabled else "-",
			b.transparency, b.cull_mode, b.roughness_texture != null, b.emission_enabled, _tex(b.albedo_texture)]
	return str(m)


func _tex(t: Variant) -> String:
	if not t is Texture2D:
		return "tex=-"
	if _lum.has(t):
		return _lum[t]
	var img := (t as Texture2D).get_image()
	if img == null:
		return "tex=%s (no image)" % (t as Texture2D).resource_path.get_file()
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	var size := img.get_size()
	img.resize(64, 64, Image.INTERPOLATE_NEAREST)
	var ls: Array[float] = []
	var sat := 0.0
	for y in 64:
		for x in 64:
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var l := c.srgb_to_linear()
			ls.append(l.r * 0.2126 + l.g * 0.7152 + l.b * 0.0722)
			sat += c.s
	ls.sort()
	var out := "tex=%s %s" % [(t as Texture2D).resource_path.get_file(), size]
	if ls.size() > 0:
		var mean := 0.0
		for v in ls: mean += v
		out += " lin %.3f (%.3f..%.3f) sat %.2f" % [mean / ls.size(), ls[int(ls.size() * 0.05)], ls[int(ls.size() * 0.95)], sat / ls.size()]
	_lum[t] = out
	return out
