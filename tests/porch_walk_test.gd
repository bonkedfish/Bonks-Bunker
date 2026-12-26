# PorchWalkTest - D-214: can a body without step-up walk up the front steps of the generated houses? Players (walk, sprint)
# and zombies (1, 3 m/s) walk from the ground 3 m out straight and slanting (35 deg, landings up to 0.6 m) to the landing, then back down. Also:
# are the drawn steps and porch decks solid. Writes tests/_look/porch_walk.txt, "N failure(s)" (under 97 % get up / down, or
# drawn steps with nothing solid). Args --dir= --cells= as in ground_gap_test. Fences and props are left out.
# Depends on: tools/map_import/porch_steps.gd, MovementRules, data/tuning/player_movement.json.
extends Node3D

const PorchSteps := preload("res://tools/map_import/porch_steps.gd")
const DT := 1.0 / 60.0
const MOVERS := {"walk": 4.5, "sprint": 7.0, "zombie slow": 1.0, "zombie": 3.0}

var _t: Dictionary
var _stat := {}   # mover + way -> [tries, made it]
var _bad := PackedStringArray()


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var dir := "res://world/generated/cells"
	var cells := "cell_1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cells="):
			cells = a.trim_prefix("--cells=")
		if a.begins_with("--dir="):
			dir = a.trim_prefix("--dir=")
	_t = DataLoader.load_json("res://data/tuning/player_movement.json")
	var tops := [0, 0]
	var n := 0
	for f in DirAccess.get_files_at(dir):
		if f.begins_with(cells) and f.ends_with(".scn") and not f.ends_with("_far.scn") and n < 40:
			n += 1
			await _cell(dir + "/" + f, tops)
	var out := PackedStringArray(["PORCH WALK (%s, %d cells)" % [dir, n], "%d of %d drawn steps and decks are solid" % [tops[1], tops[0]]])
	var fails := int(tops[1] < tops[0])
	for k: String in _stat:
		var ok: bool = _stat[k][1] >= _stat[k][0] * 0.97
		fails += int(not ok)
		out.append("%s %-24s %d of %d" % ["ok  " if ok else "FAIL", k, _stat[k][1], _stat[k][0]])
	out.append_array(_bad.slice(0, 15))
	out.append("%d failure(s)" % fails)
	print("\n".join(out))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var log_file := FileAccess.open("res://tests/_look/porch_walk.txt", FileAccess.WRITE)
	log_file.store_string("\n".join(out))
	log_file.close()
	get_tree().quit()


func _cell(path: String, tops: Array) -> void:
	var cell := (ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
	var b := PorchSteps.boxes(cell)
	for c in cell.get_children():
		if not str(c.name) in ["Terrain", "Paving", "Buildings"]:
			c.free()
	add_child(cell)
	for i in 3:
		await get_tree().physics_frame
	for s: Dictionary in b.step + b.deck:
		var hit := _down(s.c + Vector3.UP * 0.3, 0.6)
		if hit.is_empty() or hit.position.y < s.c.y - 0.6:
			hit = {}
		tops[0] += 1
		if not hit.is_empty() and hit.position.y > s.c.y - 0.01:
			tops[1] += 1
	for i in range(0, mini(b.step.size() - 1, 16), 2):
		var s: Dictionary = b.step[i]
		for m: String in MOVERS:
			for deg: float in [0.0, 35.0]:
				_walk(m, s, deg, path.get_file())
	cell.free()


func _down(at: Vector3, far: float) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * far, 1))


func _walk(m: String, s: Dictionary, deg: float, where: String) -> void:
	var out: Vector3 = (s.out as Vector3).rotated(Vector3.UP, deg_to_rad(deg))
	var goal: Vector3 = s.c + s.out * 0.2  # a body's radius off the door
	var hit := _down(goal + out * 3.0 + Vector3.UP * 1.5, 4.0)
	if hit.is_empty() or hit.position.y > goal.y - 0.05 or (hit.collider as Node).name == "Buildings":
		return  # another house, or the ground is as high as the landing
	if deg > 0.0 and goal.y - hit.position.y > 0.6:
		return  # a long flight on a hillside: from the side you meet its flank, as with any stair
	var b := CharacterBody3D.new()
	b.collision_layer = 2
	var c := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	c.shape = cap
	c.position.y = 0.9
	b.add_child(c)
	add_child(b)
	b.global_position = hit.position + Vector3.UP * 0.02
	var up := _go(b, m, goal, goal.y)
	_count("%s up %.0f deg" % [m, deg], up)
	if up:
		_count("%s down %.0f deg" % [m, deg], _go(b, m, hit.position, -INF))
	else:
		_bad.append("%s stopped at %s, wanted x %.2f y %.2f z %.2f, %s" % [m, b.global_position.snappedf(0.01), goal.x, goal.y, goal.z, where])
	b.free()


func _go(b: CharacterBody3D, m: String, to: Vector3, min_y: float) -> bool:
	var speed: float = MOVERS[m]
	for i in ceili(6.0 / speed / DT) + 60:
		var way := to - b.global_position
		way.y = 0.0
		if way.length() < 0.25 and b.global_position.y > min_y - 0.12:
			return true
		var dir := way.normalized()
		if m.begins_with("zombie"):
			b.velocity = Vector3(dir.x * speed, 0.0 if b.is_on_floor() else b.velocity.y - 9.8 * DT, dir.z * speed)
		else:
			b.velocity = MovementRules.step_velocity(b.velocity, dir, m == "sprint", false, false, b.is_on_floor(), 9.8, _t, DT)
		b.move_and_slide()
	return false


func _count(k: String, ok: bool) -> void:
	if not _stat.has(k):
		_stat[k] = [0, 0]
	_stat[k][0] += 1
	_stat[k][1] += int(ok)
