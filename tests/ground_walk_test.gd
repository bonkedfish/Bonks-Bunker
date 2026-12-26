# GroundWalkTest - D-214: real CharacterBody3D runs over the solid paving. The player's own rules (MovementRules at walk
# and sprint speed, the Meepo's cruise and boost, BikeRider's velocity step at 8 / 15 / 28 m/s) and a zombie's step
# (1, 3 and 6 m/s) cross curbs, sidewalks and road edges at right (90), slanting (45) and shallow (15 deg) angles, both ways,
# and run along roads and sidewalks. Each run is done over the bare ground too (paving off) and compared. Per mover: runs
# that got stuck, launches (over 0.2 m higher than on the bare ground), way lost, time off the floor, jolts. Buildings and props are left out: only the ground is tested.
# Prints and writes tests/_look/ground_walk.txt with "N failure(s)". Options as in ground_gap_test (--cells= --dir=).
# Depends on: tools/map_import/ground_tris.gd, MovementRules, MeepoRules, BikeRules, data/tuning.
extends Node3D

const GroundTris := preload("res://tools/map_import/ground_tris.gd")
const SNAP_RIDING := 0.35  # = Player.SNAP_RIDING
const DT := 1.0 / 60.0
const PAVING_ONLY := 1 << 19
const RUNS := 18           # places per cell
const MOVERS := {
	"walk": ["player", 4.5], "crouch": ["player", 2.2], "sprint": ["player", 7.0], "zombie slow": ["zombie", 1.0], "zombie": ["zombie", 3.0],
	"zombie runner": ["zombie", 6.0], "longboard": ["board", 15.0], "longboard boost": ["board", 20.0],
	"bike 8 m/s": ["bike", 8.0], "bike 15 m/s": ["bike", 15.0], "bike 28 m/s": ["bike", 28.0]}

var _dir := "res://world/generated/cells"
var _cells := "cell_1"
var _t: Dictionary
var _ride: Dictionary
var _gravity := 9.8
var _stat := {}
var _bad: Array = []


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cells="):
			_cells = a.trim_prefix("--cells=")
		if a.begins_with("--dir="):
			_dir = a.trim_prefix("--dir=")
	_t = DataLoader.load_json("res://data/tuning/player_movement.json")
	_ride = MeepoRules.ride_movement(_t, MeepoRules.tuning())
	_gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
	var done := 0
	for f in DirAccess.get_files_at(_dir):
		if f.begins_with(_cells) and f.ends_with(".scn") and not f.ends_with("_far.scn") and done < 12:
			if await _cell(_dir + "/" + f):
				done += 1
	_report()
	get_tree().quit()


func _cell(path: String) -> bool:
	var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var cell := ps.instantiate()
	var pav := GroundTris.paving(cell)
	var look := GroundTris.new()
	for k: String in pav:
		look.add(pav[k], k)
	look.add(GroundTris.terrain(cell), "terrain")
	var holder := Node3D.new()
	add_child(holder)
	for b in ["Terrain", "Paving"]:
		var body := cell.get_node_or_null(b)
		if body:
			cell.remove_child(body)
			body.owner = null
			holder.add_child(body)
			if b == "Paving":
				(body as StaticBody3D).collision_layer = PAVING_ONLY  # so a run without it can be compared
	cell.free()
	if not pav.has("curb"):
		holder.free()
		return false
	await get_tree().physics_frame
	await get_tree().physics_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(path.get_file())
	var id := path.get_file().trim_prefix("cell_").trim_suffix(".scn").split("_")
	var rect := CellGrid.from_config(DataLoader.load_json("res://data/map/import_config.json")).rect_of(Vector2i(int(id[0]), int(id[1])))
	for i in RUNS:
		var kind: String = ["curb", "curb", "sidewalk", "curb", "sidewalk", "asphalt" if pav.has("asphalt") else "concrete"][i % 6]
		var v: PackedVector3Array = pav[kind]
		var k := rng.randi_range(0, v.size() / 3 - 1) * 3
		var long := v[k + 1] - v[k]  # the triangle's longest side that isn't the diagonal ~ along the street
		for e: Vector3 in [v[k + 2] - v[k + 1], v[k] - v[k + 2]]:
			if e.length() > long.length():
				long = e
		var mid := (v[k] + v[k + 1] + v[k + 2]) / 3.0
		if not Rect2(rect.position, rect.size).grow(-12.0).has_point(Vector2(mid.x, mid.z)):
			continue  # part of what is there belongs to the next cell
		var along := Vector3(long.x, 0, long.z).normalized()
		for deg: float in [90.0, 45.0, 15.0, 0.0]:
			for sgn: float in [1.0, -1.0]:
				var dir := along.rotated(Vector3.UP, deg_to_rad(deg)) * sgn
				for m: String in MOVERS:
					_compare(m, mid - dir * 5.0, dir, "%s %s %.0f deg" % [path.get_file(), kind, deg])
	holder.free()
	return true


# The same run over the bare ground and over the paving; what the paving changes is what counts.
func _compare(mover: String, from: Vector3, dir: Vector3, where: String) -> void:
	var bare := _run(mover, from, dir, 1)
	var r := _run(mover, from, dir, 1 | PAVING_ONLY)
	if bare.is_empty() or r.is_empty() or bare.gone < 0.6:
		return  # a cliff or wall in the ground itself
	var s: Dictionary = _stat.get(mover, {"runs": 0, "stuck": 0, "lost": 0.0, "air": 0.0, "bare_air": 0.0, "off": 0.0, "bare_off": 0.0, "speed": 0.0, "launch": 0, "jolt": 0.0})
	_stat[mover] = s
	s.runs += 1
	s.lost += bare.gone - r.gone
	s.air = maxf(s.air, r.air)
	s.bare_air = maxf(s.bare_air, bare.air)
	s.off += r.off
	s.bare_off += bare.off
	s.speed = maxf(s.speed, r.speed)
	s.jolt = maxf(s.jolt, r.jolt)
	var spot := "%s from x %.1f z %.1f dir %.2f %.2f" % [where, from.x, from.z, dir.x, dir.z]
	if r.gone < 0.7:
		s.stuck += 1
		_bad.append("%s stuck after %.0f %%, %s" % [mover, r.gone * 100.0, spot])
	if r.air > maxf(bare.air, 0.1) + (0.2 if MOVERS[mover][1] <= 20.0 else 0.3):
		s.launch += 1
		_bad.append("%s launched: %.2f m (bare ground %.2f), %s" % [mover, r.air, bare.air, spot])


# {gone: share of the way made, air: highest over the ground, off: share of frames off the floor, speed: share of the
# bike's speed lost, jolt: biggest height change in one frame}
func _run(mover: String, from: Vector3, dir: Vector3, mask: int) -> Dictionary:
	var kind: String = MOVERS[mover][0]
	var speed: float = MOVERS[mover][1]
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * 3.0, from + Vector3.DOWN * 6.0, mask))
	if hit.is_empty():
		return {}
	var b := CharacterBody3D.new()
	b.collision_layer = 2
	b.collision_mask = mask
	b.floor_snap_length = SNAP_RIDING if kind in ["board", "bike"] else 0.1  # as Player sets it
	var c := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8 if mover != "crouch" else 1.1
	c.shape = cap
	c.position.y = cap.height * 0.5
	b.add_child(c)
	add_child(b)
	b.global_position = hit.position + Vector3.UP * 0.02
	b.velocity = dir * speed
	var own := speed
	var n := maxi(6, ceili(10.0 / speed / DT))
	var out := {"gone": 0.0, "air": 0.0, "off": 0.0, "speed": 0.0, "jolt": 0.0}
	var climb := 0.0
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = mask
	for i in n:
		var floor := b.is_on_floor()
		if kind == "player" or kind == "board":
			b.velocity = MovementRules.step_velocity(b.velocity, dir, mover in ["sprint", "longboard boost"], mover == "crouch", false,
				floor, _gravity, _ride if kind == "board" else _t, DT)
		elif kind == "zombie":
			b.velocity = Vector3(dir.x * speed, 0.0 if floor else b.velocity.y - _gravity * DT, dir.z * speed)
		else:
			b.velocity = dir * own + Vector3.UP * BikeRules.ride_vy(b.velocity.y, floor, climb, _gravity, DT)
		var p := b.global_position
		b.move_and_slide()
		climb = BikeRules.climb_after(climb, b.global_position.y - p.y, b.is_on_floor())
		if kind == "bike":
			own = clampf(Vector3(b.velocity.x, 0, b.velocity.z).dot(dir), 0.0, own)
		out.gone += (b.global_position - p).dot(dir) / (speed * n * DT)
		if i > 2:
			q.from = b.global_position + Vector3.UP * 0.5
			q.to = b.global_position + Vector3.DOWN * 3.0
			var under := space.intersect_ray(q)
			if under:
				out.air = maxf(out.air, b.global_position.y - under.position.y)
			out.jolt = maxf(out.jolt, absf(b.global_position.y - p.y))
			if not b.is_on_floor():
				out.off += 1.0 / n
	b.free()
	out.speed = 1.0 - own / speed
	return out


func _report() -> void:
	var out := PackedStringArray(["GROUND WALK (%s)" % _dir])
	var fails := 0
	for m: String in _stat:
		var s: Dictionary = _stat[m]
		var bad: bool = s.stuck > 0 or s.launch > s.runs * 0.005 or s.speed > 0.3  # the odd hop: a gully right behind a curb
		fails += int(bad)
		out.append("%s %-16s %5d runs: stuck %d, launched %d, way lost %.1f %%, highest over the ground %.2f m (bare %.2f), off the floor %.1f %% (bare %.1f), biggest height change in a frame %.2f m%s" % [
			"FAIL" if bad else "ok  ", m, s.runs, s.stuck, s.launch, 100.0 * s.lost / s.runs, s.air, s.bare_air, 100.0 * s.off / s.runs, 100.0 * s.bare_off / s.runs, s.jolt,
			", most speed lost %.0f %%" % (s.speed * 100.0) if m.begins_with("bike") else ""])
	out.append_array(_bad.slice(0, 25))
	out.append("%d failure(s)" % fails)
	var text := "\n".join(out)
	print(text)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/ground_walk.txt", FileAccess.WRITE)
	f.store_string(text)
	f.close()
