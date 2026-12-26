# LadderLook - D-219: pictures of climbing on a short piece of ladder: another player from the side and behind, and the own view (own body, hands on the
# rungs) at four heights. Writes <out>/ladder_<n>.png (--job=<json>: {"out": dir, "size": [w, h]}). Depends on: LadderRun, LadderPose, CharacterAnimator.
extends Node3D

const Run := preload("res://tools/landmarks/elevator/ladder_run.gd")


func _ready() -> void:
	var job := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.70, 0.78)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.75, 0.8)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.3
	add_child(sun)
	var mats := {}
	for m: Array in [["steel", Color(0.45, 0.45, 0.43)], ["cage", Color(0.62, 0.5, 0.14)], ["wall", Color(0.55, 0.53, 0.48)]]:
		mats[m[0]] = {"color": [m[1].r, m[1].g, m[1].b], "worn": ""}
	var k := LandmarkKit.new("LadderPiece", mats)
	k.block(Vector3(-4, 0, -1), Vector3(4, 14, 0), "wall")
	Run.build(k, Transform3D(), [0.0, 9.2, 12.0], "L", {"ladder": "steel", "cage": "cage", "rail": "cage", "grate": "steel", "frame": "steel"})
	k.save("user://ladder_piece.scn")
	add_child((load("user://ladder_piece.scn") as PackedScene).instantiate())
	await get_tree().process_frame
	var l := get_node("LadderPiece/L_1") as Ladder
	var other := CharacterAnimator.new()
	add_child(other)
	var look := AppearanceRules.default_look()
	other.set_model(AppearanceRules.model_of(look), false, AppearanceRules.dress(look))
	other.plant_feet = false
	var pose := LadderPose.new()
	pose.ladder = l
	other.climb_pose = pose
	var cam := Camera3D.new()
	cam.near = 0.05
	add_child(cam)
	cam.current = true
	var sz: Array = job.get("size", [480, 480])
	get_window().size = Vector2i(sz[0], sz[1])
	var out := str(job.get("out", "/tmp/ladder"))
	DirAccess.make_dir_recursive_absolute(out)
	var n := 0
	for s: Array in [[3.0, "side"], [3.15, "side"], [3.3, "back"], [3.45, "back"], [3.0, "own"], [3.2, "own"], [3.4, "own"], [3.6, "own"], [3.3, "own_down"]]:
		var h: float = s[0]
		var own: bool = str(s[1]).begins_with("own")
		var eye := l.foot_point(h) + Vector3.UP * 1.65
		other.global_position = l.foot_point(h) + (Vector3(0, 0, 0.14) if own else Vector3.ZERO)
		other.hide_head = own
		match str(s[1]):
			"side": cam.look_at_from_position(eye + Vector3(2.0, 0.0, 0.7), eye - Vector3(0, 0.6, 0))
			"back": cam.look_at_from_position(eye + Vector3(-1.1, 0.7, 2.0), eye - Vector3(0, 0.5, 0))
			"own": cam.look_at_from_position(eye, eye + Vector3(0, -0.10, -0.5))
			"own_down": cam.look_at_from_position(eye, eye + Vector3(0.05, -0.8, -0.35))
		cam.fov = 75.0 if own else 55.0
		for i in 4:
			other.update(1.0 / 60.0, false, false, 100.0, false, false)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "/ladder_%d.png" % n)
		print("SHOT %d %s error %.3f" % [n, s[1], pose.error])
		n += 1
	get_tree().quit()
