# Studio - D-212: a small render room for judging characters without the whole map: the game's own Atmosphere /
# DayNight sky, sun and exposure, an asphalt floor and a plaster wall. Reads a job file (user arg --job=<path>, json):
# {"size":[w,h], "out":"<dir>", "shots":[{"name","who":[...],"hour","yaw","anim","t","cam":[x,y,z],"look":[x,y,z],"fov","gap","room"}]}
# who: a model id, or {"body","outfit","skin","hair","height","top_color"...} (AppearanceRules look).
# Grey / world-albedo balls stand at x -3 and brick / plaster / wood blocks at x +3 (D-212 neutral references).
# anim: any clip key of the model (idle default; walk / jog / run / idle_gun / crouch / dance_* ...). room: true = no
# sun, one warm lamp. D-212 posture extras: "t": 0..1 freezes the clip there; "armed": "rifle" (a weapon id of
# weapon_anims.json; "mesh" = its kit mesh) puts it in hand; "bones": true draws the skeleton over the body + a
# plumb line up from the ankles; "print": true prints PostureProbe numbers; "self": {"hide_head","hide_arms","lean"}
# (first-person own-body switches); D-213 first person: "fp": {"weapon": id ("" none), "look": {body, outfit, skin ...},
# "ads": bool, "act": clip kind, "act_t": 0..1 into it, "wait": s simulated first, "free_cam": true keeps cam / look (else
# the player's eye), "disc": style, "charge": 0..1} puts the player's Viewmodel on the camera; "lod_px": mesh LOD threshold (0 = full meshes). Depends on: CharacterAnimator, AppearanceRules, ZombieLook, Atmosphere, DayNight.
extends Node3D

const Posture := preload("res://tests/posture_probe.gd")

var people: Array[CharacterAnimator] = []
var speed := 0.0
var cam: Camera3D
var dn: DayNight
var lamp: OmniLight3D
var torch: SpotLight3D
var last := ""
var armed := false
var frozen := false
var vm: Node3D       # D-213 the player's Viewmodel on the camera
var vm_key := ""
var overlay: MeshInstance3D


func _ready() -> void:
	var we := WorldEnvironment.new(); we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	var sun := DirectionalLight3D.new(); sun.name = "Sun"; sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	var at := Node.new(); at.name = "Atmosphere"; at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	dn = DayNight.new(); dn.name = "DayNight"; add_child(dn)
	Graphics.choice = "high"; Graphics._apply()  # D-212 the user's tier (the CPU renderer auto-picked medium); not saved
	_box(Vector3(40, 0.1, 40), Vector3(0, -0.05, 0), Color(0.33, 0.32, 0.3), 0.95)
	_box(Vector3(14, 4, 0.3), Vector3(0, 2, -3.0), Color(0.52, 0.45, 0.36), 0.9)
	_refs()
	lamp = OmniLight3D.new(); lamp.position = Vector3(1.0, 2.6, 1.6); lamp.omni_range = 8.0
	lamp.light_color = Color(1, 0.82, 0.6); lamp.light_energy = 1.6; lamp.shadow_enabled = true; lamp.visible = false
	add_child(lamp)
	cam = Camera3D.new(); add_child(cam); cam.current = true
	torch = SpotLight3D.new(); torch.spot_range = 28.0; torch.spot_angle = 26.0; torch.light_energy = 6.0  # D-214 "torch": true
	torch.position = Vector3(0.2, -0.25, 0); torch.visible = false; torch.shadow_enabled = true; cam.add_child(torch)
	overlay = MeshInstance3D.new(); overlay.mesh = ImmediateMesh.new(); add_child(overlay)
	var om := StandardMaterial3D.new(); om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	om.no_depth_test = true; om.vertex_color_use_as_albedo = true; overlay.material_override = om
	var job_path := "res://tests/_look/studio.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job_path = a.trim_prefix("--job=")
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(job_path))
	var sz: Array = job.get("size", [900, 700])
	get_window().size = Vector2i(sz[0], sz[1])
	var out := str(job.get("out", "/tmp/studio"))
	DirAccess.make_dir_recursive_absolute(out)
	if job.has("strips"):  # D-213 first-person gun strips
		await load("res://tests/gun_strip.gd").new().run(self, job, out)
	if job.has("walks"):  # D-214 walk strips
		await load("res://tests/gait_strip.gd").new().run(self, job, out)
	if job.has("fight"):  # D-214 F falls, hits, attacks
		await load("res://tests/fight_strip.gd").new().run(self, job, out)
	if job.has("sky"):  # D-221 U brightness of the sky while the camera moves
		await load("res://tests/sky_lab.gd").new().run(self, job, out)
	for path: String in job.get("shaders", []):  # D-221 U does it compile? (errors in the log)
		var q := MeshInstance3D.new(); q.mesh = QuadMesh.new(); q.position = cam.position + Vector3(0, 0, -2)
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % path); q.material_override = m; add_child(q)
		for i in 3:
			await get_tree().process_frame
		print("shader ", path, " drawn"); q.queue_free()
	if job.has("captions"):  # D-221 U
		cam.position = Vector3(0, 1.7, 8); cam.rotation = Vector3(0.25, 1.0, 0)
		await load("res://tests/caption_look.gd").new().run(self, job, out)
	for s: Dictionary in job.get("shots", []):
		await _shot(s, out)
	get_tree().quit()


func _box(size: Vector3, at: Vector3, col: Color, rough: float) -> void:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; m.mesh = b
	var mat := StandardMaterial3D.new(); mat.albedo_color = col; mat.roughness = rough
	m.material_override = mat; m.position = at; add_child(m)


# D-212 neutral references at the left: an 18 % grey ball, a ball at the world's mean albedo, and brick / plaster /
# wood sample blocks at the mean brightness of the game's own photo textures (1 / "gain" in surface_textures.json).
func _refs() -> void:
	for b: Array in [[Color(0.46, 0.46, 0.46), 0.25], [Color(0.43, 0.39, 0.34), 0.8]]:
		var m := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.2; sp.height = 0.4; m.mesh = sp
		var mat := StandardMaterial3D.new(); mat.albedo_color = b[0]; mat.roughness = 0.9
		m.material_override = mat; m.position = Vector3(-3.0, float(b[1]) - 0.05, 0.0); add_child(m)
	var kinds := [[Color(0.45, 0.32, 0.27), Vector3(3, 14, 3)], [Color(0.51, 0.48, 0.43), Vector3(2, 2, 2)], [Color(0.43, 0.36, 0.29), Vector3(12, 1, 12)]]
	for i in 3:
		var n := FastNoiseLite.new(); n.frequency = 0.02
		var img := n.get_seamless_image(256, 256); var tx := ImageTexture.create_from_image(img)
		var nt := NoiseTexture2D.new(); nt.noise = n; nt.as_normal_map = true; nt.seamless = true; nt.bump_strength = 6.0
		var m2 := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(0.45, 0.6, 0.45); m2.mesh = bx
		var mt := StandardMaterial3D.new(); mt.albedo_texture = tx; mt.albedo_color = kinds[i][0] * 1.6; mt.uv1_triplanar = true
		mt.uv1_scale = kinds[i][1]; mt.roughness = 0.88; mt.normal_enabled = true; mt.normal_texture = nt
		m2.material_override = mt; m2.position = Vector3(3.0, 0.3 + i * 0.6, 0.0); add_child(m2)


func _process(delta: float) -> void:
	dn.hour = dn.get_meta("h", 12.5)
	for p in people:
		p.update(0.0 if frozen else delta, false, false, 100.0, armed, false)


func _shot(s: Dictionary, out: String) -> void:
	dn.set_meta("h", float(s.get("hour", 12.5)))
	var room := bool(s.get("room", false))
	lamp.visible = room
	(get_node("Sun") as Light3D).visible = not room
	var key := JSON.stringify([s.get("who"), s.get("parts"), s.get("seeds"), s.get("tint")])
	if key != last:
		last = key
		for p in people:
			p.queue_free()
		people.clear()
		var who: Array = s.who
		var gap := float(s.get("gap", 0.9))
		for i in who.size():
			var a := CharacterAnimator.new()
			add_child(a)
			a.position = Vector3((i - (who.size() - 1) * 0.5) * gap, 0, 0)
			if who[i] is Dictionary:
				var look := AppearanceRules.default_look()
				look.height = 3 if str(who[i].get("body", "")).begins_with("female") else 5
				for k: String in who[i]:
					look[k] = who[i][k]
				a.set_model(AppearanceRules.model_of(look), false, AppearanceRules.dress(look))
			else:
				var zed: bool = str(who[i]) in s.get("zombies", []) or str(who[i]).begins_with("zombie") or str(who[i]).begins_with("dead_")
				var bt: Dictionary = ZombieGait.tuning()
				a.set_model(str(who[i]), false, {"extra_gear": bt.presence.rags_mixamo + bt.presence.rags_kit} if zed
						else PeopleLook.variant(str(who[i]), int((s.get("seeds", []) as Array)[i]) if s.has("seeds") else 0))  # D-216
				if zed:  # dressed as scripts/ai/zombie.gd does it; "seeds": [..] picks the look per body
					a.set_proportions(bt.proportions)
					ZombieLook.vary(ZombieLook.dress(a), int((s.get("seeds", []) as Array)[i]) if s.has("seeds") else 100 + i, s.get("tint", []))
					if s.has("parts"):  # D-214 force hair / hat / hands (bits)
						for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
							mi.set_instance_shader_parameter("parts", int(s.parts))
					EyeShine.attach(a.skeleton(), DataLoader.load_json("res://data/tuning/scare.json").eyes, str(who[i]))
			people.append(a)
			for f in 2:  # one body at a time: many new materials in one frame can lock up the software renderer
				await get_tree().process_frame
	var key_anim := {"aim": "idle_gun"}.get(str(s.get("anim", "idle")), str(s.get("anim", "idle"))) as String
	armed = s.has("armed")
	frozen = false
	var sv: Dictionary = s.get("self", {})
	for p in people:
		p.loco_key = "" if key_anim == "idle" else key_anim
		p.set_weapon(str(s.get("mesh", "Rifle")) if armed else "", str(s.get("armed", "")))
		p.hide_head = bool(sv.get("hide_head", false)); p.hide_arms = bool(sv.get("hide_arms", false))
		p.lean_back = deg_to_rad(float(sv.get("lean", 0.0)))
		p.rotation.y = PI + deg_to_rad(float(s.get("yaw", 0.0)))
	torch.visible = bool(s.get("torch", false))
	EyeShine.set_night(1.0 if float(s.get("hour", 12.5)) > 20.5 else 0.0, {})
	get_viewport().mesh_lod_threshold = float(s.get("lod_px", 1.0))
	cam.fov = float(s.get("fov", 40.0))
	var c: Array = s.get("cam", [0, 1.25, 4.6]); var l: Array = s.get("look", [0, 0.95, 0])
	cam.look_at_from_position(Vector3(c[0], c[1], c[2]), Vector3(l[0], l[1], l[2]))
	_first_person(s)
	for i in int(s.get("frames", 12)):
		await get_tree().process_frame
	if s.has("t"):
		frozen = true
		for p in people:
			var ap := p._player
			ap.seek(ap.current_animation_length * float(s.t), false)
		await get_tree().process_frame
		await get_tree().process_frame
	if s.has("hood"):  # D-227 Old Flux's welding hood on everybody, opened by so many degrees
		for p in people:
			if not p.has_meta("hood"):
				var ml := MaskLooks.new()
				add_child(ml)
				ml._dress(p)
				ml.set_process(false)
				p.set_meta("hood", ml)
			(p.get_meta("hood") as MaskLooks)._hinge.rotation.x = deg_to_rad(float(s.hood))
		await get_tree().process_frame
	_overlay(bool(s.get("bones", false)))
	if bool(s.get("print", false)):
		for p in people:
			print(Posture.row("%s %s" % [s.name, p._current], p.skeleton(), -1.0, p.global_transform))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(str(s.name) + ".png"))
	(overlay.mesh as ImmediateMesh).clear_surfaces()
	print("SHOT ", s.name, " ", Time.get_ticks_msec())


# D-213 the game's own Viewmodel (taken out of player.tscn) at the camera, dressed and holding what the job says.
func _first_person(s: Dictionary) -> void:
	if vm:
		vm.visible = s.has("fp")
		vm.process_mode = Node.PROCESS_MODE_DISABLED
	if not s.has("fp"):
		return
	var f: Dictionary = s.fp
	cam.near = 0.05
	var w := WeaponDB.get_weapon(str(f.get("weapon", "")))
	if not bool(f.get("free_cam", false)):
		cam.position = Vector3(0, 1.68, float(f.get("z", 1.6)))
		cam.rotation = Vector3(deg_to_rad(float(f.get("pitch", -4.0))), 0, 0)
		cam.fov = 75.0 / (float(w.get("feel", {}).get("ads_zoom", 1.0)) if bool(f.get("ads", false)) else 1.0)
	if vm == null:
		var pl := (load("res://scenes/player.tscn") as PackedScene).instantiate()
		vm = pl.get_node("Head/Camera3D/Viewmodel")
		vm.get_parent().remove_child(vm)
		vm.owner = null
		cam.add_child(vm)
		vm.set_process(false)
		pl.free()
	if bool(f.get("free_cam", false)) and vm.get_parent() == cam:
		cam.remove_child(vm)
		var eye := Node3D.new()
		add_child(eye)
		eye.position = Vector3(0, 1.68, 1.6)
		eye.add_child(vm)
	elif not bool(f.get("free_cam", false)) and vm.get_parent() != cam:
		vm.get_parent().remove_child(vm)
		cam.add_child(vm)
	var look := AppearanceRules.default_look()
	for k: String in f.get("look", {}):
		look[k] = f.look[k]
	if JSON.stringify(look) != vm_key:
		vm_key = JSON.stringify(look)
		vm.set_arms_model(AppearanceRules.model_of(look), AppearanceRules.dress(look))
	if vm._disc_out and not f.has("disc"):
		vm.hide_weapon(false)
	vm.set_aim(bool(f.get("ads", false)))
	vm.show_weapon(str(w.get("mesh", "")), str(w.get("kind", "")) == "gun", str(f.get("weapon", "")))
	for i in int(float(f.get("wait", 1.5)) / 0.05):
		vm._process(0.05)
	if f.has("act"):
		vm.arms.gun_action(str(f.act), 1.0)
		if str(f.act) == "kick":
			vm.kick(w.get("feel", {}))
		if str(f.act) == "swing":
			vm.swing(0.2)
		for i in int(float(f.get("act_t", 0.5)) / 0.025):
			vm._process(0.025)
	if f.has("disc"):
		vm.hide_weapon(true)
		vm.arms.pose_throw(str(f.disc), "disc_golden_ace", float(f.get("charge", 0.0)))
		vm._process(0.05)
	vm.arms.set_charge(float(f.get("rail", 0.0)))  # D-219 how far a railgun is charged
	vm.visible = true
	var fa: Object = vm.arms.get("_fp_arms")
	if fa:
		print("FP ", s.name, " arm triangles ", fa.triangles())


func _overlay(on: bool) -> void:
	var im := overlay.mesh as ImmediateMesh
	im.clear_surfaces()
	if not on or people.is_empty():
		return
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for p in people:
		var sk := p.skeleton()
		var g := sk.global_transform
		var feet := Vector3.ZERO
		for i in sk.get_bone_count():
			var n := HumanoidRetarget.canon(sk.get_bone_name(i))
			var at := (g * sk.get_bone_global_pose(i)).origin
			if n.begins_with("foot_"):
				feet += at * 0.5
			var par := sk.get_bone_parent(i)
			if par < 0 or HumanoidRetarget.canon(sk.get_bone_name(par)) == "root":
				continue
			var spine := n.begins_with("spine") or n.begins_with("neck") or n == "head"
			im.surface_set_color(Color(1, 0.1, 0.1) if spine else Color(0.1, 0.9, 1))
			im.surface_add_vertex((g * sk.get_bone_global_pose(par)).origin)
			im.surface_add_vertex(at)
		im.surface_set_color(Color(1, 1, 0))
		im.surface_add_vertex(feet)
		im.surface_add_vertex(feet + Vector3.UP * p.height_m())
	im.surface_end()
