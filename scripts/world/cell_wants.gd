# CellWants - D-221, pure rules: which map cells a peer should hold, as full cells (drawn), light cells (ground and colliders only: what a host needs
# under other players) and far shells. Around the local player: near_radius cells, plus the strip ahead_s seconds ahead when he is fast (motorcycle).
# Around others (host only): the same as light cells. No nodes. Depends on: CellGrid.
class_name CellWants
extends RefCounted

var near := {}      # within near_radius of anybody: enemies and encounters spawn only here
var full := {}      # cell -> metres to the nearest reason (small = first)
var light := {}
var far := {}
var keep_full := {}  # unloaded only when outside
var keep_any := {}


# local: [position, velocity] of whoever the pictures are for; others: the same for remote bodies (host).
func update(grid: CellGrid, local: Array, others: Array, cfg: Dictionary, view_m: float) -> void:
	for d: Dictionary in [near, full, light, far, keep_full, keep_any]:
		d.clear()
	var r := int(cfg.get("near_radius", 1.0))
	var margin := int(cfg.get("unload_margin", 1.0))
	var at: Vector3 = local[0]
	grid.add_square(near, grid.cell_of(at), r)
	var ahead := ahead_of(local[1], cfg, float(cfg.get("ahead_s", 9.0)))
	_path(grid, full, at, ahead, r)
	_path(grid, keep_full, at, ahead, r + (margin if ahead == Vector3.ZERO else 0))
	grid.add_square(keep_full, grid.cell_of(at), r + (0 if ahead.length() > grid.cell_size else margin))
	var far_r := ceili(view_m / grid.cell_size)
	_path(grid, far, at, ahead, far_r)
	for o: Array in others:
		grid.add_square(near, grid.cell_of(o[0]), r)
		var way := ahead_of(o[1], cfg, float(cfg.get("remote_ahead_s", 4.0)))
		_path(grid, light, o[0], way, r)
		grid.add_square(keep_any, grid.cell_of(o[0]), r + margin)
	keep_any.merge(keep_full)
	keep_any.merge(light)


# Where a body will be in `seconds` if it is fast enough to matter, as an offset (flat); zero for walkers.
static func ahead_of(velocity: Vector3, cfg: Dictionary, seconds: float) -> Vector3:
	var v := Vector3(velocity.x, 0.0, velocity.z)
	if v.length() < float(cfg.get("ahead_min_speed", 9.0)):
		return Vector3.ZERO
	return (v * seconds).limit_length(float(cfg.get("ahead_max_m", 640.0)))


# The squares round every point from `at` to `at + ahead`, each cell with its distance along the way.
static func _path(grid: CellGrid, out: Dictionary, at: Vector3, ahead: Vector3, radius: int) -> void:
	var steps := ceili(ahead.length() / (grid.cell_size * 0.5))
	for i in steps + 1:
		var p := at + ahead * (float(i) / maxi(steps, 1))
		var sq := {}
		grid.add_square(sq, grid.cell_of(p), radius)
		for c: Vector2i in sq:
			var mid := grid.rect_of(c).get_center()
			var d := Vector2(p.x, p.z).distance_to(mid) + ahead.length() * float(i) / maxi(steps, 1)
			if not out.has(c) or float(out[c]) > d:
				out[c] = d
