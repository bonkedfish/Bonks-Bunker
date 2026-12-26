# FpMotion - D-213: drives the first-person Viewmodel on a stand-in body with recorded inputs (look flick, walk start /
# stop, strafe, sprint, jump + landing, crouch, aim, reload, switch, swings, idle) and writes, per drawn frame, where
# the held weapon is in camera space to a csv; with shots it also saves frames of a small lit room (the game's sky and
# sun). User args: --out=<csv path>  --script=<name in SCRIPTS>  --weapon=<id>  --shots=<dir>  --times=<t,t,...>
# (seconds, frames to save)  --size=WxH. Run headless with --fixed-fps 30 / 60 / 144 for curves (no --shots); tests/
# fp_motion_plot.py draws and checks them. The body moves on physics ticks only, like the real one.
# Depends on: Viewmodel, CharacterAnimator, WeaponDB, Atmosphere, DayNight.
extends Node3D

# [seconds, what, value]: weapon id | flick [yaw, pitch deg, seconds] | move [x, z] | sprint / aim / crouch 0-1 | jump |
# fire | reload | swing | hit | crouch | riding 0-1
const SCRIPTS := {
	"all": [[0.0, "weapon", ""], [2.0, "flick", [60.0, 0.0, 0.15]], [3.0, "flick", [0.0, 25.0, 0.12]], [3.6, "flick", [0.0, -25.0, 0.3]],
		[4.5, "move", [0, -1]], [7.0, "move", [0, 0]], [8.0, "move", [1, 0]], [9.2, "move", [-1, 0]], [10.4, "move", [0, 0]],
		[11.5, "move", [0, -1]], [11.5, "sprint", 1], [15.5, "sprint", 0], [15.5, "move", [0, 0]], [18.0, "jump", 0], [20.0, "crouch", 1],
		[21.0, "crouch", 0], [22.0, "aim", 1], [24.0, "flick", [20.0, 0.0, 0.2]], [25.0, "aim", 0], [26.0, "fire", 0], [27.0, "reload", 0],
		[27.5, "move", [0, -1]], [29.0, "move", [0, 0]], [31.0, "weapon", "bat_baseball"], [33.0, "swing", 0], [33.2, "hit", 0],
		[34.0, "swing", 0], [36.0, "weapon", "rifle_ar"], [58.0, "move", [0, -1]], [59.0, "end", 0]],
	"melee": [[0.0, "weapon", ""], [1.5, "swing", 0], [1.75, "hit", 0], [2.8, "swing", 0], [4.5, "move", [0, -1]], [6.0, "sprint", 1],
		[8.0, "sprint", 0], [8.0, "move", [0, 0]], [9.0, "end", 0]],
	"cancel": [[0.0, "weapon", ""], [31.6, "aim", 1], [32.5, "end", 0]],  # sights up in the middle of an idle fidget
	"idle": [[0.0, "weapon", ""], [48.0, "end", 0]],
}

var body: Body
var vm: Node3D
var cam: Camera3D
var _script: Array = []
var _i := 0
var _t := 0.0
var _weapon := "pistol_9mm"
var _csv := PackedStringArray()
var _out := ""
var _shots := ""
var _times := PackedFloat32Array()
var _shot_i := 0
var _flick := Vector3.ZERO  # yaw, pitch (rad) per s, seconds left
var _busy := false


# Moves like Player on foot: only inside the physics step, `velocity` readable any time.
class Body:
	extends Node3D
	var riding := false
	var crouched := false
	var cutscene := false
	var want := Vector2.ZERO
	var sprint := false
	var velocity := Vector3.ZERO
	var _floor := true

	func is_on_floor() -> bool:
		return _floor

	func jump() -> void:
		velocity.y = 4.6
		_floor = false

	func _physics_process(delta: float) -> void:
		var sp := 2.2 if crouched else (7.0 if sprint else 4.5)
		var wish := global_basis * Vector3(want.x, 0.0, want.y) * sp
		var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(wish, 12.0 * 4.0 * delta)
		velocity = Vector3(flat.x, 0.0 if _floor else velocity.y - 9.8 * delta, flat.z)
		var p := position + velocity * delta
		if p.y <= 0.0 and velocity.y <= 0.0:
			p.y = 0.0
			_floor = true
		position = p


func _ready() -> void:
	process_priority = -10
	var size := Vector2i(960, 600)
	var which := "all"
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--out": _out = v
			"--weapon": _weapon = v
			"--script": which = v
			"--nobob": HeadBob._enabled = 0  # Settings "Camera bob" off, for this run only
			"--shots": _shots = v
			"--times": _times = PackedFloat32Array(Array(v.split_floats(",")))
			"--size": size = Vector2i(int(v.get_slice("x", 0)), int(v.get_slice("x", 1)))
	_script = SCRIPTS[which]
	body = Body.new()
	add_child(body)
	var head := Node3D.new()
	body.add_child(head)
	head.position.y = 1.68
	cam = Camera3D.new()
	cam.near = 0.05
	cam.fov = 75.0
	head.add_child(cam)
	vm = Node3D.new()
	vm.position = Vector3(0.22, -0.2, -0.42)
	vm.set_script(load("res://scripts/player/viewmodel.gd"))
	for n: Array in [["Arms", CharacterAnimator.new(), vm], ["Pistol", MeshInstance3D.new(), vm], ["Bat", Node3D.new(), vm]]:
		(n[1] as Node).name = n[0]
		vm.add_child(n[1])
	(vm.get_node("Arms") as Node3D).position = -vm.position
	var mz := Marker3D.new()
	mz.name = "Muzzle"
	vm.get_node("Pistol").add_child(mz)
	cam.add_child(vm)
	vm.owner = body
	var look := AppearanceRules.default_look()
	vm.set_arms_model(AppearanceRules.model_of(look), AppearanceRules.dress(look))
	cam.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	seed(7)
	RenderingServer.render_loop_enabled = false  # only the frames that are saved get drawn
	if _shots != "":
		get_window().size = size
		DirAccess.make_dir_recursive_absolute(_shots)
		_room()
	_csv.append("t,px,py,pz,rx,ry,rz,gx,gy,gz,bx,by,bz,ux,uy,uz,sight_deg,speed,act")


func _room() -> void:
	var we := WorldEnvironment.new(); we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	var sun := DirectionalLight3D.new(); sun.name = "Sun"; add_child(sun)
	var at := Node.new(); at.name = "Atmosphere"; at.set_script(load("res://scripts/world/atmosphere.gd")); add_child(at)
	var dn := DayNight.new(); dn.name = "DayNight"; add_child(dn)
	dn.hour = 15.0
	Graphics.choice = "medium"; Graphics._apply()
	for b: Array in [[Vector3(400, 0.1, 400), Vector3(0, -0.05, 0), Color(0.33, 0.32, 0.3)], [Vector3(30, 5, 0.3), Vector3(0, 2, -60), Color(0.52, 0.45, 0.36)]]:
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = b[0]; m.mesh = bm
		var mat := StandardMaterial3D.new(); mat.albedo_color = b[2]; mat.roughness = 0.95
		m.material_override = mat; m.position = b[1]; add_child(m)
	var ui := CanvasLayer.new(); add_child(ui)
	var dot := ColorRect.new(); dot.color = Color(1, 1, 1, 0.8); dot.size = Vector2(5, 5)
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER); ui.add_child(dot)


func _process(delta: float) -> void:
	if _busy:
		return
	if _t > 0.0:
		_record()
		if _shots != "" and _shot_i < _times.size() and _t >= _times[_shot_i]:
			_grab()
	_t += delta
	while _i < _script.size() and _t >= float(_script[_i][0]):
		_event(str(_script[_i][1]), _script[_i][2])
		_i += 1
	if _flick.z > 0.0:
		var d := minf(delta, _flick.z)
		body.rotate_y(_flick.x * d)
		(cam.get_parent() as Node3D).rotate_x(_flick.y * d)
		_flick.z -= d


# Saves the last drawn pose: everything stands still while the frame renders.
func _grab() -> void:
	_busy = true
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n: Node in [body, vm]:
		n.process_mode = Node.PROCESS_MODE_PAUSABLE
	var name_ := "%s/%02d_%05.2f.png" % [_shots, _shot_i, _times[_shot_i]]
	_shot_i += 1
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(name_)
	print("SHOT ", name_)
	RenderingServer.render_loop_enabled = false
	get_tree().paused = false
	_busy = false
	if _shot_i >= _times.size():
		_end()


func _event(what: String, v: Variant) -> void:
	match what:
		"weapon":
			var id := _weapon if str(v) == "" else str(v)
			var w := WeaponDB.get_weapon(id)
			vm.show_weapon(str(w.get("mesh", "")), str(w.get("kind", "")) == "gun", id)
			_weapon = id
		"flick": _flick = Vector3(deg_to_rad(float(v[0])) / float(v[2]), deg_to_rad(float(v[1])) / float(v[2]), float(v[2]))
		"move": body.want = Vector2(float(v[0]), float(v[1]))
		"sprint":
			body.sprint = v == 1
			if v == 1: Input.action_press("sprint")
			else: Input.action_release("sprint")
		"aim": vm.set_aim(v == 1)
		"crouch":
			body.crouched = v == 1
			(cam.get_parent() as Node3D).position.y = 0.98 if v == 1 else 1.68
		"jump": body.jump()
		"fire": vm.kick(WeaponDB.get_weapon(_weapon).get("feel", {}))
		"reload": vm.reload(float(WeaponDB.get_weapon(_weapon).get("reload_time", 2.0)))
		"swing": vm.swing(float(WeaponDB.get_weapon(_weapon).get("windup", 0.1)))
		"hit":
			if vm.has_method("hit_jolt"): vm.hit_jolt()
		"end": _end()


func _record() -> void:
	var arms: CharacterAnimator = vm.get_node("Arms")
	var p := arms.fp_place
	var r := p.basis.get_euler() * (180.0 / PI)
	var to_cam := cam.global_transform.affine_inverse()
	var g := Vector3.ZERO
	var bar := Vector3.ZERO
	var up := Vector3.ZERO
	if arms._held and arms._held.visible:
		var h := to_cam * arms._held.global_transform
		g = h * arms._grip_local
		bar = (h.basis * arms._barrel_ax).normalized()
		up = (h.basis * arms._up_ax).normalized()
	elif "fp_fists_on" in arms and arms.fp_fists_on:
		g = arms.fp_fist_r.origin
		bar = arms.fp_fist_l.origin
	var s: Vector3 = vm.sight_point()
	var err := rad_to_deg((to_cam * s).angle_to(Vector3.FORWARD)) if s != Vector3.INF else -1.0
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	_csv.append("%.4f,%.5f,%.5f,%.5f,%.4f,%.4f,%.4f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.4f,%.3f,%s" % [_t, p.origin.x, p.origin.y,
		p.origin.z, r.x, r.y, r.z, g.x, g.y, g.z, bar.x, bar.y, bar.z, up.x, up.y, up.z, err, speed, arms.gun_action_playing()])


func _end() -> void:
	_print_grips()
	var t0 := Time.get_ticks_usec()
	for i in 1000:
		vm._place(0.00001)
	print("COST Viewmodel._place %.1f us a call" % ((Time.get_ticks_usec() - t0) / 1000.0))
	if _out != "":
		var f := FileAccess.open(_out, FileAccess.WRITE)
		f.store_string("\n".join(_csv))
		f.close()
	print("DONE ", _csv.size(), " frames")
	get_tree().quit()


# The way each hand points on the weapon (wrist -> knuckles, and out of the palm) in fp_place's axes, for
# tools/weapons/build_fp_swings.py.
func _print_grips() -> void:
	var arms: CharacterAnimator = vm.get_node("Arms")
	var canon := Basis(arms._side_ax, arms._up_ax, -arms._barrel_ax).transposed()
	for side: String in ["right", "left"]:
		var g := HandPose.grip(_weapon, side)
		if g:
			print("GRIP %s %s at %s knuckles %s palm %s" % [_weapon, side, canon * (g.at - arms._grip_local), canon * (g.rot * Vector3.UP), canon * (g.rot * Vector3.BACK)])
