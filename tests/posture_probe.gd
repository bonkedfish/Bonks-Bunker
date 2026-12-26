# Posture probe - D-212: prints side-view posture numbers (degrees from vertical, + = tilted toward the way the
# character faces) of rigs at rest and in clips, plus ear-shoulder-hip-ankle offsets, stance width and arm hang.
# Run: Godot --headless --path . --script res://tests/posture_probe.gd -- [--files] [--models=mh_human,mx_bonk]
#   [--clips=idle,walk,run,idle_gun] [--feet] [--pop] [--gaze] [--grip]. Depends on: CharacterAnimator, HumanoidRetarget (bone names), AppearanceRules.
extends SceneTree

const SEG := [["pelvis", "spine_01"], ["spine_01", "spine_02"], ["spine_02", "spine_03"], ["spine_03", "neck_01"], ["neck_01", "head"]]
const FILES := {
	"UAL": "res://assets/characters/ual/UAL1_Standard.glb",
	"MxIdle": "res://assets/characters/mixamo/animations/Idle.fbx",
	"MxWalk": "res://assets/characters/mixamo/animations/Walking human.fbx",
	"MxRun": "res://assets/characters/mixamo/animations/Running.fbx",
	"MxTalk1": "res://assets/characters/mixamo/animations/Talking1.fbx",
	"MxTalk2": "res://assets/characters/mixamo/animations/Talking2.fbx",
	"MxFutsal": "res://assets/characters/mixamo/animations/futsal/Offensive Idle.fbx",
	"MHmale": "res://assets/characters/makehuman_parts/outfit_casual_male_avg.fbx",
	"MHmaleH": "res://assets/characters/makehuman_parts/outfit_casual_male_heavy.fbx",
	"MHfemale": "res://assets/characters/makehuman_parts/outfit_casual_female_avg.fbx",
	"MHfemaleH": "res://assets/characters/makehuman_parts/outfit_casual_female_heavy.fbx",
	"dancer1": "res://assets/characters/makehuman_dancers/dancer_1.fbx",
	"UBCm": "res://assets/characters/ubc/Superhero_Male_FullBody.gltf",
	"UBCf": "res://assets/characters/ubc/Superhero_Female_FullBody.gltf",
	"Bonk": "res://assets/characters/mixamo/characters/Ch31_nonPBR.fbx",
	"Meek": "res://assets/characters/mixamo/characters/Ch12_nonPBR.fbx",
	"Evan": "res://assets/characters/mixamo/characters/Remy.fbx"}


var args := {}


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if args.has("files"):
		for k: String in FILES:
			_file(k, FILES[k], str(args.get("srcclips", "")))
	for id: String in str(args.get("models", "")).split(",", false):
		_model(id, str(args.get("clips", "idle,walk,jog,run,idle_gun")).split(","))
	quit()


func _file(label: String, path: String, clips: String) -> void:
	var inst := (load(path) as PackedScene).instantiate() as Node3D
	root.add_child(inst)
	var sk := inst.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	sk.reset_bone_poses()
	print(row(label + " REST", sk, 1.0))
	var aps := inst.find_children("*", "AnimationPlayer", true, false)
	if aps.size() > 0:
		var ap := aps[0] as AnimationPlayer
		var names: Array = Array(ap.get_animation_list())
		if label == "UAL":
			print("UAL clips: ", names)
			names = ["Idle", "Walk", "Jog_Fwd", "Sprint", "Pistol_Idle", "Crouch_Idle"]
		elif not label.begins_with("Mx"):
			names = []
		for n: String in names:
			if n == "RESET" or not ap.has_animation(n):
				continue
			ap.play(n)
			var sum := PackedFloat64Array()
			for i in 12:
				ap.seek(ap.get_animation(n).length * i / 12.0, true)
				sum = _acc(sum, nums(sk, 1.0))
			print(fmt("%s %s (mean, %.2fs)" % [label, n, ap.get_animation(n).length], sum, 12))
	inst.free()


func _model(id: String, clips: Array) -> void:
	var looks := [""]
	if id == "mh_human":
		looks = ["male_avg", "male_heavy", "female_avg", "female_heavy"]
	for l: String in looks:
		var a := CharacterAnimator.new()
		root.add_child(a)
		if l != "":
			var look := AppearanceRules.default_look()
			look["body"] = l
			look["outfit"] = "casual"
			a.set_model(AppearanceRules.model_of(look), false, AppearanceRules.dress(look))
		else:
			a.set_model(id)
		var sk := a.skeleton()
		var ap := a._player
		for c: String in clips:
			var clip := str(a._def.clips.get(c, ""))
			if not ap.has_animation(clip):
				print("  %s has no %s" % [id, c])
				continue
			ap.play(clip)
			var sum := PackedFloat64Array()
			for i in 12:
				ap.seek(ap.get_animation(clip).length * i / 12.0, true)
				sum = _acc(sum, nums(sk, -1.0))
			print(fmt("%s %s %s %.2fs" % [id, l, c, ap.get_animation(clip).length], sum, 12))
			if args.has("gaze"):
				var hb := bone(sk, "head")
				var lo := INF
				var hi := -INF
				for i in 12:
					ap.seek(ap.get_animation(clip).length * i / 12.0, true)
					var d := (sk.get_bone_global_pose(hb).basis * sk.get_bone_global_rest(hb).basis.inverse()).orthonormalized() * Vector3.BACK
					var down := -rad_to_deg(asin(clampf(d.y, -1.0, 1.0)))
					lo = minf(lo, down)
					hi = maxf(hi, down)
				print("    gaze: %.0f..%.0f deg down" % [lo, hi])
			if args.has("feet"):
				_feet(a, sk, ap, clip)
		if args.has("pop"):
			_pop(a, sk)
		if args.has("grip"):
			_grip(a)
		a.free()


# Hands on the weapon: the worst distance (cm) of right / left hand tip from its grip while standing, walking, running.
func _grip(a: CharacterAnimator) -> void:
	for w: Array in [["Pistol", "pistol_9mm"], ["Rifle", "rifle_ar"], ["Shotgun", "shotgun_pump"], ["WoodenBat_Barbed", "bat_baseball"]]:
		a.set_weapon(w[0], w[1])
		for i in 90:
			a.update(1.0 / 60.0, false, false, 100.0, true, false)  # drawn
		var held: bool = a._held != null and a._held.visible
		var hand := (a.global_transform.affine_inverse() * a._skeleton.global_transform) * a._ik.hand_tip(a._skeleton) if a._ik else Vector3.INF
		var gun := a.global_transform.affine_inverse() * (a._held.global_transform * a._grip_local) if held else Vector3.INF
		var line := "    grip %-13s %s hand-to-grip %.1f cm (hand %s)" % [w[1], "held" if held else "NOT HELD", hand.distance_to(gun) * 100.0, hand]
		for v: float in [0.0, 1.6, 4.5, 7.0]:
			var r := 0.0
			var l := 0.0
			for i in 90:
				a.global_position.z -= v / 60.0
				a.update(1.0 / 60.0, false, false, 100.0, true, false)
				r = maxf(r, a.grip_error_r * 100.0)
				l = maxf(l, a.grip_error_l * 100.0)
			line += "  %.1f m/s: R %.1f L %.1f" % [v, r, l]
		print(line)
	a.set_weapon("", "")


# Drives update() through stand -> walk -> jog -> run -> stand at 60 fps: the biggest one-frame jump (cm, in the
# character's frame) of head / hands / feet per stretch, and how far a planted sole slides over the ground (m/s, median).
func _pop(a: CharacterAnimator, sk: Skeleton3D) -> void:
	a.global_position = Vector3.ZERO
	var line := "    pop / slide:"
	var last := {}
	var rest_y := (sk.global_transform * sk.get_bone_global_rest(bone(sk, "ball_l"))).origin.y
	for leg: Array in [["stand", 0.0], ["walk", 1.6], ["player walk", 4.5], ["sprint", 7.0], ["stop", 0.0]]:
		var jump := 0.0
		var slides: Array[float] = []
		for i in 120:
			a.global_position.z -= float(leg[1]) / 60.0
			a.update(1.0 / 60.0, false, false, 100.0, false, false)
			for n: String in ["head", "hand_l", "hand_r", "foot_l", "foot_r", "ball_l", "ball_r"]:
				var at := (sk.global_transform * sk.get_bone_global_pose(bone(sk, n))).origin
				var own := at - a.global_position
				if last.has(n):
					jump = maxf(jump, own.distance_to(last[n][0]) * 100.0)
					if i > 60 and n.begins_with("ball") and at.y - rest_y < 0.015:
						var d: Vector3 = at - last[n][1]
						slides.append(Vector2(d.x, d.z).length() * 60.0)
				last[n] = [own, at]
		slides.sort()
		line += "  %s %.1f cm / %.2f" % [leg[0], jump, slides[slides.size() / 2] if not slides.is_empty() else 0.0]
	print(line)


# Foot contact: how fast the planted foot moves backward (= the speed the clip is made for), how unsteady that is,
# and the sole's lowest / highest planted height against the rest pose (ball and ankle).
func _feet(a: CharacterAnimator, sk: Skeleton3D, ap: AnimationPlayer, clip: String) -> void:
	var len := ap.get_animation(clip).length
	var rest := {}
	for n: String in ["ball_l", "ball_r", "foot_l", "foot_r"]:
		rest[n] = (sk.global_transform * sk.get_bone_global_rest(bone(sk, n))).origin.y
	var steps := 60
	var pos := {"ball_l": [], "ball_r": [], "foot_l": [], "foot_r": []}
	for i in steps + 1:
		ap.seek(len * minf(i / float(steps), 0.9999), true)
		for n: String in pos:
			(pos[n] as Array).append((sk.global_transform * sk.get_bone_global_pose(bone(sk, n))).origin)
	var speeds: Array[float] = []
	var low := INF
	var lows: Array[float] = []
	for i in steps:
		var best := INF
		var bn := ""
		for n: String in pos:
			var h: float = (pos[n][i] as Vector3).y - float(rest[n])
			if h < best:
				best = h
				bn = n
		low = minf(low, best)
		lows.append(best)
		if best < 0.03:
			speeds.append(((pos[bn][i + 1] as Vector3).z - (pos[bn][i] as Vector3).z) / (len / steps))
	speeds.sort()
	var med := speeds[speeds.size() / 2] if not speeds.is_empty() else 0.0
	print("    feet: planted %.0f%% of the clip, made for %.2f m/s (10-90%%: %.2f..%.2f), lowest sole %.1f cm, mean lowest %.1f cm" % [
		100.0 * speeds.size() / steps, med, speeds[int(speeds.size() * 0.1)] if med else 0.0, speeds[int(speeds.size() * 0.9)] if med else 0.0,
		low * 100.0, lows.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / steps * 100.0])


func _acc(a: PackedFloat64Array, b: PackedFloat64Array) -> PackedFloat64Array:
	if a.is_empty():
		return b
	for i in a.size():
		a[i] += b[i]
	return a


static func bone(sk: Skeleton3D, want: String) -> int:
	for i in sk.get_bone_count():
		if HumanoidRetarget.canon(sk.get_bone_name(i)) == want:
			return i
	return -1


# `frame`: the character node, so a turned character still reads in its own axes.
static func row(label: String, sk: Skeleton3D, fwd: float, frame := Transform3D.IDENTITY) -> String:
	return fmt(label, nums(sk, fwd, frame), 1)


# [segment tilts x5, then: ear(head)-ankle, shoulder-ankle, hip-ankle fore-aft as % of height; ankle gap / hip gap %;
#  upper arm out (deg from down, sideways) l r, upper arm fwd l r, elbow bend l r, foot yaw out l r, knee l r, foot pitch, clavicle up / forward]
static func nums(sk: Skeleton3D, fwd: float, frame := Transform3D.IDENTITY) -> PackedFloat64Array:
	var g := frame.affine_inverse() * sk.global_transform.orthonormalized()
	var p := func(n: String) -> Vector3:
		var i := bone(sk, n)
		var v := (g * sk.get_bone_global_pose(i)).origin if i >= 0 else Vector3.ZERO
		return Vector3(v.x * fwd, v.y, v.z * fwd)  # x = the character's left, z = ahead
	var out := PackedFloat64Array()
	for s: Array in SEG:
		var d: Vector3 = p.call(s[1]) - p.call(s[0])
		out.append(rad_to_deg(atan2(d.z, d.y)))
	var an: Vector3 = (p.call("foot_l") + p.call("foot_r")) * 0.5
	var h: float = (p.call("head") as Vector3).y - an.y
	var hip: Vector3 = (p.call("thigh_l") + p.call("thigh_r")) * 0.5
	var sh: Vector3 = (p.call("upperarm_l") + p.call("upperarm_r")) * 0.5
	for v: Vector3 in [p.call("head"), sh, hip]:
		out.append((v.z - an.z) / h * 100.0)
	out.append(absf((p.call("foot_l") as Vector3).x - (p.call("foot_r") as Vector3).x) / h * 100.0)
	for side: String in ["l", "r"]:
		var k := 1.0 if side == "l" else -1.0
		var u: Vector3 = p.call("lowerarm_" + side) - p.call("upperarm_" + side)
		var f: Vector3 = p.call("hand_" + side) - p.call("lowerarm_" + side)
		var t: Vector3 = p.call("calf_" + side) - p.call("thigh_" + side)
		var c: Vector3 = p.call("foot_" + side) - p.call("calf_" + side)
		var b: Vector3 = p.call("ball_" + side) - p.call("foot_" + side)
		var cl: Vector3 = p.call("upperarm_" + side) - p.call("clavicle_" + side)
		out.append(rad_to_deg(atan2(u.x * k, -u.y)))
		out.append(rad_to_deg(atan2(u.z, -u.y)))
		out.append(rad_to_deg(u.angle_to(f)))
		out.append(rad_to_deg(t.angle_to(c)))
		out.append(rad_to_deg(atan2(b.x * k, b.z)))
		out.append(rad_to_deg(atan2(-b.y, Vector2(b.x, b.z).length())))
		out.append(rad_to_deg(atan2(cl.y, absf(cl.x))))
		out.append(rad_to_deg(atan2(cl.z, absf(cl.x))))
	return out


static func fmt(label: String, n: PackedFloat64Array, div: int) -> String:
	var s := "%-38s spine " % label
	for i in 5:
		s += "%6.1f" % (n[i] / div)
	s += " | ear %5.1f sh %5.1f hip %5.1f | gap %4.1f | L out/fwd/elb/knee/toe/pitch/clavup/clavfwd" % [n[5] / div, n[6] / div, n[7] / div, n[8] / div]
	for i in range(9, 25):
		s += "%5.0f" % (n[i] / div) + (" R" if i == 16 else "")
	return s
