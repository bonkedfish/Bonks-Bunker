# RagdollTest - D-214 bodies fall believably (headless, no map): every rig family (Mixamo, MakeHuman, kit) dies on flat
# ground, a slope, against a wall, over a curb and on stairs, from the front, the back and mid-run. Checks: it settles in
# time, joints stay together, nothing ends up under the ground or far away, it lies down, limbs keep their length, and
# what a launch and a step cost. Prints "N failure(s)" and writes tests/_look/ragdoll_test.txt.
# Depends on: tests/fall_yard.gd, Corpses, CharacterAnimator.
extends Node3D

const Yard := preload("res://tests/fall_yard.gd")
const RIGS := ["mx_ch10", "mx_warzombie", "mx_parasite", "mx_warrok", "raider_gunner_m", "zombie_basic", "dead_farmer", "dead_clerk", "dead_nurse", "dead_student", "dead_waitress",
	"dead_grandpa", "dead_trucker", "dead_coed", "dead_bloater", "dead_runner"]

var _log := PackedStringArray()
var _fails := 0
var _seed := 1


func _ready() -> void:
	var yard := Yard.new()
	add_child(yard)
	for i in 3:
		await get_tree().physics_frame
	var c := Corpses.new()
	add_child(c)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rig="):
			only = a.trim_prefix("--rig=")
		if a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
	for id: String in RIGS:
		if only != "" and id != only:
			continue
		if not ResourceLoader.exists(str(CharacterAnimator.model_def(id).get("path", "res://data/art/character_models.json"))):
			continue
		for kind: String in Yard.KINDS:
			for how in 3:
				await _one(c, yard, id, kind, how)
	_log.append("%d failure(s)" % _fails)
	print("\n".join(_log))
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	var f := FileAccess.open("res://tests/_look/ragdoll_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


func _one(c: Corpses, yard: Node3D, id: String, kind: String, how: int) -> void:
	seed(hash([id, kind, how, _seed]))  # the same falls every run; another --seed=N gives others
	var a := CharacterAnimator.new()
	add_child(a)
	a.set_model(id)
	a.global_position = yard.ground(kind)
	var fwd := -a.global_basis.z
	var vel := Vector3.ZERO
	if how == 2:
		a.loco_key = "run"
		vel = fwd * 5.0
	for i in 20:
		a.update(1.0 / 60.0, false, false, 100.0)
	var h := a.height_m()
	var at := a.global_position + Vector3.UP * h * 0.72 - fwd * 0.2 * (1 if how == 1 else -1)
	var dir := fwd if how == 1 else -fwd
	var t0 := Time.get_ticks_usec()
	var ok := c.fall(a, h, vel, at, dir, "pellets" if how == 1 else "shot", 0.25, false)
	var launch := Time.get_ticks_usec() - t0
	_check(ok, "%s: has a ragdoll" % id)
	var r := c.ragdoll_of(a)
	if r == null:
		a.queue_free()
		return
	var gap := 0.0
	var part := ""
	var cost := 0
	var rest_gap := 0.0
	var rest_part := ""
	var steps := 0
	var wild := 0.0
	var last := Vector3.INF
	while r.active and r.skel == a.skeleton() and steps < 600:
		await get_tree().physics_frame
		if not r.active:
			break
		steps += 1
		cost += r.cost_us
		var ck := r.check()
		rest_gap = ck.gap
		rest_part = ck.part
		if ck.gap > gap:
			gap = ck.gap
			part = "%s at %.2f s" % [ck.part, r.age]
		var hd := _bone(a, r._rig, "head")
		if last != Vector3.INF:
			wild = maxf(wild, hd.distance_to(last) * 60.0)
		last = hd
	var rig := BodyRig.of(a._model_id, a.skeleton())
	var worst := 0.0
	var in_wall := 0.0
	var high := 0.0
	for n: String in rig.by_name:
		var p := _bone(a, rig, n)
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.6, p + Vector3.DOWN * 5.0, 1)
		q.hit_from_inside = true
		var g := get_world_3d().direct_space_state.intersect_ray(q)
		if g.is_empty():
			worst = 9.0
		elif kind == "wall" and (g.normal as Vector3).length() < 0.5:  # the ray starts inside the wall: how deep is the joint in it
			in_wall = maxf(in_wall, -0.85 - p.z)
		else:
			worst = maxf(worst, (g.position as Vector3).y - p.y)
			high = maxf(high, p.y - (g.position as Vector3).y)
	var trunk: Array = (BodyRig.tuning().trunks.get(id, {}) as Dictionary).get("pelvis", [0.11, 0.14])
	var fat: float = float(trunk[0]) + float(trunk[1]) - 0.25  # a fat one lies higher
	var hips := _bone(a, rig, "pelvis")
	var hq := PhysicsRayQueryParameters3D.create(hips, hips + Vector3.DOWN * 4.0, 1)
	var hg := get_world_3d().direct_space_state.intersect_ray(hq)
	var hips_up: float = hips.y - (hg.position as Vector3).y if not hg.is_empty() else 0.0
	_check(hips_up < (9.0 if kind == "stairs" else 0.5 + fat if kind == "wall" else 0.46 + fat) * a.height_m() / 1.8, "%s %s %d <- hips held up %.2f m" % [id, kind, how, hips_up])
	var far := _bone(a, rig, "pelvis").distance_to(a.global_position)
	var line := "%-16s %-7s %-5s settled %.1f s, joints %.3f m apart (%s; lying %.3f %s), under ground %.3f, highest %.2f, went %.2f m, head %.1f m/s, launch %.2f ms, step %.3f ms" % [
		id, kind, ["front", "back", "run"][how], steps / 60.0, gap, part, rest_gap, rest_part, worst, high, far, wild, launch / 1000.0, cost / 1000.0 / maxi(steps, 1)]
	_log.append(line)
	line = "%s %s %d" % [id, kind, how]
	_check(steps < 425, line + " <- too long")
	_check(gap < 0.2, line + " <- comes apart")
	_check(in_wall < 0.06, line + " <- %.2f m into the wall" % in_wall)
	_check(worst < (0.09 if float(BodyRig.tuning().widths.get(id, 1.0)) > 1.3 else 0.045), line + " <- sinks")
	_check(high < fat + h / 2.1 * (1.2 if kind == "stairs" else 0.9 if kind == "wall" else 0.75), line + " <- not lying")
	_check(far < 4.5, line + " <- flew")
	_check(wild < 14.0, line + " <- exploded")
	a.queue_free()
	await get_tree().physics_frame


func _bone(a: CharacterAnimator, rig: BodyRig, n: String) -> Vector3:
	return a.skeleton().global_transform * a.skeleton().get_bone_global_pose(rig.bone(n)).origin


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		_log.append("FAIL " + what)
