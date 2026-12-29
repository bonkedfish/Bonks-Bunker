# FrameTest - D-221 F: EyeSmoother (even steps on the screen, the real place untouched, corrections and teleports kept), SmoothGuard and
# RenderDriver rules, how many poses 30 bodies round the camera work out per frame, and a crash note from a left-over run file.
# Result: tests/_look/frame_test.txt, "N failure(s)". Runs headless too, about 15 s. Depends on: those classes, CharacterAnimator.
extends Node3D


class Bike:
	var mounted := false


class Dummy extends Node3D:
	var bike := Bike.new()
	var speed := 0.0
	var teleport := 0.0

	func _physics_process(delta: float) -> void:
		global_position.x += speed * delta + teleport
		rotation.y += (1.5 * delta) if bike.mounted else 0.0
		teleport = 0.0


# Runs right after the smoother: what the picture would show this frame.
class Eye extends Node:
	var who: Node3D
	var xs := PackedFloat64Array()
	var ts := PackedFloat64Array()

	func _process(_d: float) -> void:
		xs.append(who.global_position.x)
		ts.append(Time.get_ticks_usec() / 1000000.0)


var _out := PackedStringArray()
var _fails := 0


func _ready() -> void:
	_rules()
	await _eye()
	await _poses()
	_note()
	_out.append("%d failure(s)" % _fails)
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	var f := FileAccess.open("res://tests/_look/frame_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_out))
	f.close()
	print("\n".join(_out))
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	_fails += int(not ok)
	_out.append(("PASS " if ok else "FAIL ") + what)


func _rules() -> void:
	var g: Dictionary = GraphicsRules.load_data()
	_check(not g.is_empty(), "graphics.json is valid")
	var t: Dictionary = g.smooth_guard
	_check(SmoothGuard.next_step(0, 5.0, 0.0, t) == 1 and SmoothGuard.next_step(0, 4.0, 0.0, t) == 0, "guard: down after down_after_s")
	_check(SmoothGuard.next_step((t.steps as Array).size() - 1, 99.0, 0.0, t) == 0, "guard: stops at the last step")
	_check(SmoothGuard.next_step(2, 0.0, 60.0, t) == -1 and SmoothGuard.next_step(0, 0.0, 99.0, t) == 0, "guard: back up after a calm minute")
	var a: Dictionary = g.auto
	var f := "user://frame_test_driver.cfg"
	_check(RenderDriver.read(f) == "vulkan", "driver: Vulkan without a choice")
	RenderDriver.write(f, "d3d12")
	_check(RenderDriver.read(f) == "d3d12" and FileAccess.get_file_as_string(f).contains('rendering_device/driver.windows="d3d12"'), "driver: Direct3D 12 is written the way Godot reads it")
	RenderDriver.write(f, "vulkan")
	_check(not FileAccess.file_exists(f), "driver: back to the default leaves no file")
	_check(str(ProjectSettings.get_setting("rendering/rendering_device/driver.windows")) == RenderDriver.DEFAULT and bool(ProjectSettings.get_setting("rendering/rendering_device/fallback_to_d3d12", true)), "project.godot: Vulkan, falling back to Direct3D 12")
	_check(GraphicsRules.pick_tier("NVIDIA GeForce GTX 1080", false, a) == "medium", "GTX 1080: tier medium")
	_check(str(ProjectSettings.get_setting("application/config/project_settings_override", "")) == RenderDriver.OVERRIDE, "project.godot reads the driver file")


func _eye() -> void:
	var d := Dummy.new()
	add_child(d)
	var e := EyeSmoother.new()
	d.add_child(e)
	var eye := Eye.new()
	eye.who = d
	eye.process_priority = 100001
	add_child(eye)
	Engine.max_fps = 144
	d.speed = 50.0
	await get_tree().create_timer(0.5).timeout
	eye.xs.clear()
	eye.ts.clear()
	await get_tree().create_timer(2.0).timeout
	# How far each frame's step is from what its own time says: unsmoothed 60 Hz steps on 144 Hz are off by 0.35-0.5 m at 50 m/s.
	var worst := 0.0
	var sum := 0.0
	var still := 0
	for i in range(1, eye.xs.size()):
		var step := eye.xs[i] - eye.xs[i - 1]
		var err := absf(step - 50.0 * (eye.ts[i] - eye.ts[i - 1]))
		worst = maxf(worst, err)
		sum += err
		still += int(step < 0.001)
	var mean := sum / maxf(eye.xs.size() - 1, 1)
	_check(still == 0, "50 m/s at 144 fps: %d of %d frames stood still" % [still, eye.xs.size()])
	_check(mean < 0.12, "steps fit their frame's time: %.3f m off on average, worst %.3f" % [mean, worst])
	d.speed = 0.0
	await get_tree().create_timer(0.2).timeout
	await get_tree().physics_frame
	var x0 := d.global_position.x
	await get_tree().create_timer(0.3).timeout
	await get_tree().physics_frame
	_check(absf(d.global_position.x - x0) < 0.0001, "standing still doesn't drift (%.6f m)" % (d.global_position.x - x0))
	d.speed = 50.0  # a correction from the host in the middle of a frame stays
	await get_tree().create_timer(0.1).timeout
	d.speed = 0.0
	d.global_position.x += 0.2
	await get_tree().create_timer(0.1).timeout
	await get_tree().physics_frame
	var x1 := d.global_position.x
	d.teleport = 500.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	eye.xs.clear()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not eye.xs.is_empty() and absf(eye.xs[-1] - x1 - 500.0) < 0.01, "a teleport is not smeared")
	d.bike.mounted = true
	await get_tree().create_timer(0.3).timeout
	d.bike.mounted = false
	await get_tree().create_timer(0.1).timeout
	await get_tree().physics_frame
	var y := d.rotation.y
	await get_tree().create_timer(0.2).timeout
	_check(absf(d.rotation.y - y) < 0.0001, "the bike's heading ends where it is")
	d.queue_free()
	eye.queue_free()
	Engine.max_fps = 0


# 30 bodies in a ring of 8-40 m, the camera in the middle, 60 fps: poses worked out per frame before (no "unseen") and now.
func _poses() -> void:
	var cam := Camera3D.new()
	cam.position.y = 1.7
	add_child(cam)
	cam.make_current()
	var bodies: Array[CharacterAnimator] = []
	for i in 30:
		var a := CharacterAnimator.new()
		add_child(a)
		a.position = Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * (8.0 + 32.0 * i / 30.0)
		if not a.set_model("zombie_basic" if i % 2 else "survivor_matt"):
			_out.append("no body in this copy")
			return
		bodies.append(a)
	await get_tree().process_frame
	var lod: Dictionary = bodies[0]._unseen
	for off: bool in [true, false]:
		for a in bodies:
			a._unseen = {} if off else lod
		var n := 0
		var t0 := Time.get_ticks_usec()
		for f in 120:
			for a in bodies:
				a.update(1.0 / 60.0, false, false, 100.0)
				n += int(a.advanced)
		_out.append("30 bodies, %s: %.1f poses a frame, %.2f ms a frame" % ["before" if off else "now", n / 120.0, (Time.get_ticks_usec() - t0) / 120000.0])
	for a in bodies:
		a.queue_free()


func _note() -> void:
	DirAccess.make_dir_recursive_absolute(SessionNote.DIR)
	var p := SessionNote.DIR + "/run_1.txt"
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string("test card\n  12.0  16.7 ms\n")
	f.close()
	var n := SessionNote.new()
	n._collect_old()  # seconds old: another copy of the game may be running
	_check(FileAccess.file_exists(p), "a running copy's file is left alone")
	OS.execute("touch", ["-d", "2020-01-02 03:04:05", ProjectSettings.globalize_path(p)])
	if Time.get_unix_time_from_system() - FileAccess.get_modified_time(p) > 60.0:  # no "touch" on Windows: only checked in the cloud
		n._collect_old()
		var note := SessionNote.DIR + "/" + str(Array(SessionNote.crash_notes()).filter(func(x: String) -> bool: return x.begins_with("crash_2020")).pop_back())
		_check(not FileAccess.file_exists(p) and FileAccess.get_file_as_string(note).contains("test card"), "a left-over run file becomes a crash note")
		DirAccess.remove_absolute(note)
	DirAccess.remove_absolute(p)
	n.free()
