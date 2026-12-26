# InteriorLightProbe - D-207 finds what draws the bright strip along interior floors / ceilings: the same room view in
# Bonk's house and Kenwood with (a) everything on, (b) the sun off, (c) SSAO off, (d) the interior reflection probes
# off, (e) the sun's shadow biases at 0, (f) no fog, (g) no lamps, (h) no glow. Found (D-207): the rooms' reflection
# probes blended into the sky ambient over 0.4 m inside the room - the strip; (d) can't show it (InteriorLook re-ranks
# the probes on). Shots tests/_look/ilp_<site>_<case>.png; notes ilp_result.txt.
# Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const SITES := ["bonk_house", "kenwood"]

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz interior light", "ilp")
	b.hour(13.0)
	var sun: DirectionalLight3D = get_tree().root.find_children("*", "DirectionalLight3D", true, false)[0]
	var env: Environment = (get_tree().root.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	b.lines.append("sun %s: normal_bias %.2f bias %.3f, ssao %s, sdfgi %s, ssil %s" % [sun.name, sun.shadow_normal_bias,
		sun.shadow_bias, env.ssao_enabled, env.sdfgi_enabled, env.ssil_enabled])
	for s: String in SITES:
		var lm := get_tree().root.find_child(s, true, false) as Node3D
		await b.go(lm.global_transform * Vector3(0, 0.2, 0))
		await get_tree().create_timer(2.0).timeout
		var v: Array = b._room_view(lm)
		var probes := get_tree().root.find_children("*", "ReflectionProbe", true, false)
		b.lines.append("%s: %d reflection probes in the scene" % [s, probes.size()])
		await _case(s, "a_all", v)
		var cam := get_viewport().get_camera_3d()
		var space := cam.get_world_3d().direct_space_state
		for px: Vector2 in [Vector2(150, 565), Vector2(150, 350), Vector2(150, 80), Vector2(380, 470), Vector2(600, 80), Vector2(700, 300)]:
			var o := cam.project_ray_origin(px)
			var q := PhysicsRayQueryParameters3D.create(o, o + cam.project_ray_normal(px) * 30.0)
			var hit := space.intersect_ray(q)
			b.lines.append("%s px %s: %s" % [s, px, "none" if hit.is_empty() else "%s at %s (local y %.2f) n %s" % [
				(hit.collider as Node).get_path(), hit.position, (lm.global_transform.affine_inverse() * (hit.position as Vector3)).y, hit.normal]])
		sun.visible = false
		await _case(s, "b_nosun", v)
		sun.visible = true
		var ao := env.ssao_enabled
		env.ssao_enabled = false
		await _case(s, "c_nossao", v)
		env.ssao_enabled = ao
		for p: Node in probes:
			(p as Node3D).visible = false
		await _case(s, "d_noprobes", v)
		for p: Node in probes:
			(p as Node3D).visible = true
		var fe := env.fog_enabled
		env.fog_enabled = false
		var vf := env.volumetric_fog_enabled
		env.volumetric_fog_enabled = false
		await _case(s, "f_nofog", v)
		env.fog_enabled = fe
		env.volumetric_fog_enabled = vf
		var lights := get_tree().root.find_children("*", "OmniLight3D", true, false) + get_tree().root.find_children("*", "SpotLight3D", true, false)
		var on: Array = []
		for l: Node in lights:
			on.append((l as Light3D).visible)
			(l as Light3D).visible = false
		b.lines.append("%s: %d omni / spot lights" % [s, lights.size()])
		await _case(s, "g_nolights", v)
		for k in lights.size():
			(lights[k] as Light3D).visible = on[k]
		var gl := env.glow_enabled
		env.glow_enabled = false
		await _case(s, "h_noglow", v)
		env.glow_enabled = gl
		var nb := sun.shadow_normal_bias
		var sb := sun.shadow_bias
		sun.shadow_normal_bias = 0.0
		sun.shadow_bias = 0.0
		await _case(s, "e_nobias", v)
		sun.shadow_normal_bias = nb
		sun.shadow_bias = sb
	b.finish("ilp_result.txt")


func _case(site: String, case_name: String, v: Array) -> void:
	b.look(v[0], v[1])
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/ilp_%s_%s.png" % [site, case_name]))
