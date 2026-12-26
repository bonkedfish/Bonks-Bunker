# Gait probe - D-214: walks real Zombie bodies and people over flat ground, a 10 degree slope and 15 cm curbs (physics
# capsules, 60 fps) and measures the feet: how fast the standing foot moves over the ground, sole height over the
# ground, step length, knee bend, one-frame jumps. Prints one line per case; --csv=<dir> writes every frame.
# Run: Godot --headless --fixed-fps 60 --path . res://tests/gait_probe.tscn -- [--who=mx_ch10,mh_human] [--speeds=1,1.9]
#   [--floors=flat,slope,curb] [--csv=dir] [--seconds=8]. GaitTest (gait_test.gd) reuses walk(). Depends on: Zombie, CharacterAnimator.
extends Node3D

const ZOMBIE := "res://scenes/zombie.tscn"
const LANES := {"flat": 0.0, "slope": 60.0, "curb": 120.0}
const DT := 1.0 / 60.0

var args := {}


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if args.has("clips"):
		_clips(str(args.clips).split(","), str(args.get("who", "mx_ch10")))
		get_tree().quit()
		return
	if args.has("stance"):  # how wide the standing clips stand and how low their hips are
		for id: String in str(args.get("who", "mx_ch10")).split(","):
			var a := CharacterAnimator.new()
			add_child(a)
			a.set_model(id)
			var j := joints(a.skeleton())
			for c: String in ["idle", "idle_b", "idle_c", "idle_d", "attack", "stance"]:
				if not a._player.has_animation(c):
					continue
				a._player.play(c)
				var line_ := ""
				for i in 5:
					a._player.seek(a._player.current_animation_length * i / 5.0, true)
					var p := func(n: String) -> Vector3: return a.global_transform.affine_inverse() * (a.skeleton().global_transform * a.skeleton().get_bone_global_pose(j[n]).origin)
					line_ += " | %.2f apart %.2f ahead hips %.2f" % [absf(p.call("foot_l").x - p.call("foot_r").x), p.call("foot_l").z - p.call("foot_r").z, p.call("pelvis").y]
				print("%s %s %.1fs%s" % [id, c, a._player.current_animation_length, line_])
		get_tree().quit()
		return
	build_floors(self)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	await get_tree().physics_frame
	for id: String in str(args.get("who", "mx_warzombie,mx_zombiegirl,mx_ch10,mx_copzombie,mx_warrok,mx_parasite,raider_gunner_m,mh_human")).split(","):
		var z := id.begins_with("mx_") and not id in ["mx_bonk", "mx_hunter", "mx_evan", "mx_john_pork", "mx_meekachu"]
		var speeds := str(args.get("speeds", "1.0,1.9,4.4" if z else "1.4,3.4,6.0")).split(",")
		for fl: String in str(args.get("floors", "flat")).split(","):
			for s: String in speeds:
				args_poses = [] if args.has("csv") else null
				var r: Dictionary = await walk(self, id, z, float(s), fl, float(args.get("seconds", 8.0)), int(args.get("style", 7)))
				print(line(id, float(s), fl, r))
				if args.has("csv"):
					_csv(str(args.csv).path_join("%s_%s_%s.csv" % [id, s, fl]), r.rows)
	get_tree().quit()


# What each clip does by itself (StrideClip); a name with ".fbx" is a file of the Mixamo folder.
func _clips(names: Array, who: String) -> void:
	for id: String in who.split(","):
		var a := CharacterAnimator.new()
		add_child(a)
		a.set_model(id)
		var legs := FootPlant.legs_of(a.skeleton(), a)
		for n: String in names:
			var an: Animation = null
			if n.ends_with(".fbx"):
				var model := a.get_child(0) as Node3D
				var lib := HumanoidRetarget.library(id + n, model, a.skeleton(), "res://assets/characters/mixamo/animations/" + n, {"x": "*"})
				if lib.has_animation("x"):
					an = lib.get_animation("x")
					CharacterAnimator._flatten_root(an)
			elif a._player.has_animation(n):
				an = a._player.get_animation(n)
			if an == null:
				print(id, " no clip ", n)
				continue
			var s := StrideClip.of(an, a.skeleton(), legs, a.global_transform.affine_inverse() * a.skeleton().global_transform, FootPlant.track_path(a.skeleton(), a))
			print("%-14s %-24s %.2f s  stride %.2f m = %.2f m/s | pace %s | L %s | R %s" % [id, n, s.length, s.stride, s.speed(), _bar(s.pace, 2.0), _bar(s.stand_l, 1.0), _bar(s.stand_r, 1.0)])
		a.free()


static func _bar(c: PackedFloat32Array, top: float) -> String:
	var out := ""
	for k in range(0, c.size(), 2):
		out += " .:-=+*#%@"[clampi(int(c[k] / top * 9.0), 0, 9)]
	return out


static var args_poses: Variant = null  # tests: every frame's joints, for stick figures


static func line(id: String, s: float, fl: String, r: Dictionary) -> String:
	return "%-16s %.2f m/s %-5s | standing foot slides p50 %5.1f p90 %5.1f cm/s | sole low %5.1f high %4.1f cm | step %.2f m  %.2f/s | knee %3.0f..%3.0f deg | jump %.1f cm (%s) | went %.2f m/s | %s" % [
		id, s, fl, r.slide50 * 100, r.slide90 * 100, r.low * 100, r.high * 100, r.step, r.cadence, r.knee_min, r.knee_max, r.jump * 100, r.jump_of, r.went, r.clip]


static func _csv(path: String, rows: Array) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	var pf := FileAccess.open(path.replace(".csv", ".json"), FileAccess.WRITE)
	pf.store_string(JSON.stringify(args_poses.map(func(p: Dictionary) -> Dictionary:
		var o := {}
		for n: String in p:
			o[n] = [snappedf(p[n].x, 0.001), snappedf(p[n].y, 0.001), snappedf(p[n].z, 0.001)]
		return o)))
	f.store_line("t,x,y,z,heel_l,ball_l,heel_r,ball_r,speed_l,speed_r,knee_l,knee_r,pelvis,foot_z_l,foot_z_r,body_v")
	for r: Array in rows:
		f.store_line(",".join(r.map(func(v: float) -> String: return "%.4f" % v)))


static func build_floors(root: Node3D) -> void:
	_box(root, Vector3(40, 1, 120), Vector3(0, -0.5, 0), 0.0)
	_box(root, Vector3(40, 1, 120), Vector3(60, -0.5, 0), 10.0)  # uphill toward -Z
	_box(root, Vector3(40, 1, 120), Vector3(120, -0.5, 0), 0.0)
	for i in 8:  # 15 cm curbs, 2.2 m wide, every 4.4 m
		_box(root, Vector3(40, 0.15, 2.2), Vector3(120, 0.075, -3.5 - i * 4.4), 0.0)
		for sd: float in [-1.0, 1.0]:  # its ramp, 25 cm out: a capsule can't climb the bare edge
			_box(root, Vector3(40, 0.1, 0.35), Vector3(120, 0.075 - 0.0445, -3.5 - i * 4.4 + sd * 1.198), sd * 30.0)


static func _box(root: Node3D, size: Vector3, at: Vector3, deg: float) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	root.add_child(b)
	b.position = at
	b.rotation.x = deg_to_rad(deg)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	b.add_child(m)


static func ground(n: Node3D, at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 1.5, 1)
	var hit := n.get_world_3d().direct_space_state.intersect_ray(q)
	return at.y - 9.0 if hit.is_empty() else float(hit.position.y)


# A body of model `id`, standing on lane `fl` and facing -Z. Zombies are the real scene (held still: the probe moves it).
static func spawn(root: Node3D, id: String, zombie: bool, fl: String, style: int) -> CharacterBody3D:
	var at := Vector3(float(LANES[fl]), 0.0, 8.0 if fl != "slope" else 20.0)
	at.y = ground(root, Vector3(at.x, 0.0, at.z) + Vector3.UP * (0.0 if fl != "slope" else -3.0))
	if zombie:
		var z: CharacterBody3D = (load(ZOMBIE) as PackedScene).instantiate()
		z.name = "0"
		(z.get_script() as GDScript).set("frozen", true)
		var def: Dictionary = EnemyDB.get_enemy("zombie_shambler").duplicate()
		def.erase("scale")
		def.models = [id]
		root.add_child(z)
		z.setup(def, 5.0, 1.0)
		z.activate(at, 0.0)
		z.net_style = style
		return z
	var p := CharacterBody3D.new()
	p.collision_mask = 1
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.35
	s.height = 1.8
	c.shape = s
	c.position.y = 0.9
	p.add_child(c)
	var a := CharacterAnimator.new()
	a.name = "Body"
	p.add_child(a)
	root.add_child(p)
	p.global_position = at
	a.set_model(id)
	return p


static func joints(sk: Skeleton3D) -> Dictionary:
	var out := {}
	for i in sk.get_bone_count():
		var n := HumanoidRetarget.canon(sk.get_bone_name(i))
		if n in ["pelvis", "head", "hand_l", "hand_r", "thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r", "ball_l", "ball_r"]:
			out[n] = i
	return out


# Walks it `seconds` at `speed` and measures. Returns the numbers line() prints + rows (per frame).
static func walk(root: Node3D, id: String, zombie: bool, speed: float, fl: String, seconds: float, style: int, way := 0.0) -> Dictionary:
	var b := spawn(root, id, zombie, fl, style)
	var body := b.get_node("Body") as CharacterAnimator
	var sk := body.skeleton()
	var j := joints(sk)
	var scl := (sk.global_basis.get_scale() * 1.0).y
	var rest := {}
	for n: String in ["foot_l", "foot_r", "ball_l", "ball_r"]:
		rest[n] = (sk.global_transform * sk.get_bone_global_rest(j[n])).origin.y - body.global_position.y
	var cam := root.get_viewport().get_camera_3d()
	var rows: Array = []
	var last := {}
	var last_rel := {}
	var slides: Array[float] = []
	var out := {"low": INF, "high": -INF, "knee_min": INF, "knee_max": 0.0, "jump": 0.0, "jump_of": "", "clip": ""}
	var steps := 0
	var down := {"l": true, "r": true}
	var start := b.global_position
	var n_frames := int(seconds * 60.0)
	for k in n_frames + 45:
		var warm := k < 45
		if k == 45:
			start = b.global_position
			steps = 0
		await root.get_tree().physics_frame
		if k > 0:
			var row := [k * DT, b.global_position.x, b.global_position.y, b.global_position.z]
			var at := {}
			for n: String in j:
				at[n] = (sk.global_transform * sk.get_bone_global_pose(j[n])).origin
			var soles: Array[float] = []
			var speeds: Array[float] = []
			for sd: String in ["l", "r"]:
				var heel: Vector3 = at["foot_" + sd]
				var ball: Vector3 = at["ball_" + sd]
				var hh := heel.y - ground(root, heel) - float(rest["foot_" + sd])
				var hb := ball.y - ground(root, ball) - float(rest["ball_" + sd])
				row.append(hh)
				row.append(hb)
				var v := 0.0
				if last.has("foot_" + sd):
					var who := "ball_" + sd if hb < hh else "foot_" + sd
					v = Vector2(at[who].x - last[who].x, at[who].z - last[who].z).length() / DT
				soles.append(minf(hh, hb))
				speeds.append(v)
				if not warm:
					out.low = minf(out.low, minf(hh, hb))
					out.high = maxf(out.high, minf(hh, hb))
				var on := v < 0.45 * speed + 0.1
				if on and not down[sd]:
					steps += 1
				down[sd] = on
			if not warm:
				var still := INF
				for i in 2:
					var held: bool = body.get("_plant") != null and body._plant.feet[i].grip > 0.9
					if held if speed > 2.5 and body.get("_plant") != null else soles[i] < 0.05:  # running: the feet it holds
						still = minf(still, speeds[i])
				if still < INF:
					slides.append(still)
				for n: String in at:
					var rel: Vector3 = at[n] - b.global_position
					if last_rel.has(n):
						var d: Vector3 = rel - last_rel[n][0]
						var jump := (d - (last_rel[n][1] as Vector3)).length()  # change of one-frame movement
						if jump > out.jump:
							out.jump = jump
							out.jump_of = "%s %.1fs" % [n, k * DT]
			for n: String in at:
				var rel: Vector3 = at[n] - b.global_position
				last_rel[n] = [rel, rel - last_rel[n][0] if last_rel.has(n) else Vector3.ZERO]
			last = at
			if args_poses != null:
				args_poses.append(at.duplicate())
			row.append_array(speeds)
			for sd: String in ["l", "r"]:
				var bend := rad_to_deg(((at["calf_" + sd] - at["thigh_" + sd]) as Vector3).angle_to(at["foot_" + sd] - at["calf_" + sd]))
				row.append(bend)
				if not warm:
					out.knee_min = minf(out.knee_min, bend)
					out.knee_max = maxf(out.knee_max, bend)
			row.append(at.pelvis.y - b.global_position.y)
			row.append(at.foot_l.z - b.global_position.z)
			row.append(at.foot_r.z - b.global_position.z)
			row.append(Vector2(b.velocity.x, b.velocity.z).length())
			rows.append(row)
		var pace := body.pace(float(ZombieGait.tuning().gait.surge)) if zombie else 1.0
		b.velocity = Vector3(0, 0.0 if b.is_on_floor() else b.velocity.y - 9.8 * DT, -speed * pace).rotated(Vector3.UP, deg_to_rad(way))
		b.move_and_slide()
		if cam:
			cam.global_position = b.global_position + Vector3(4, 1.5, 0)
		if not zombie:
			body.update(DT, false, false, 100.0)
	out.clip = body._current
	slides.sort()
	out.slide50 = slides[slides.size() / 2] if slides.size() else 0.0
	out.slide90 = slides[int(slides.size() * 0.9)] if slides.size() else 0.0
	out.went = Vector2(b.global_position.x - start.x, b.global_position.z - start.z).length() / seconds
	out.step = out.went * seconds / maxf(steps, 1)
	out.cadence = steps / seconds
	out.rows = rows
	b.queue_free()
	await root.get_tree().physics_frame
	return out
