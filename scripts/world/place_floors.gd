# PlaceFloors - D-226 a building of many storeys shows one storey at a time. Node "Floors" of a place's scene (made by tools/landmarks/places/place_building.gd). The storeys' meshes lie in
# files of their own (floors/<id>_<n>.scn); when the camera comes near, the storey it is on is read in the background and put here, the ones above and below are read ahead, the
# rest is let go. Lamps, doors and loot boxes of storey n stand under the sibling "Lv_<n>" and are drawn with it (colliders, prompts and everything the host needs stay).
# Until a storey is shown, the dark panes "Mesh_*_p<n>" of the shell stand in its windows. On stairs (near a floor's edge in height) and in the rects of `both`
# ([x0, z0, x1, z1, [storeys]]: halls through several storeys, seen from galleries) more than one is shown. Every peer for its own camera. Depends on: nothing.
class_name PlaceFloors
extends Node3D

const CHECK_S := 0.12
const NEAR_M := 70.0   # the ground storey is seen through doors and shop windows
const IN_M := 42.0     # upper storeys: only for somebody who can look along their corridors
const LET_GO_M := 130.0

@export var files: PackedStringArray = []
@export var levels: PackedFloat32Array = []
@export var top := 10.0
@export var box := AABB()
@export var both: Array = []

var _is: Dictionary = {}      # storey -> Node3D (shown or hidden, in memory)
var _asked: Dictionary = {}   # storey -> true (being read)
var _panes: Dictionary = {}   # storey -> [MeshInstance3D]
var _groups: Dictionary = {}  # storey -> Node3D "Lv_n"
var _want: Array[int] = []
var _in := 0.0


func _ready() -> void:
	_in = randf() * CHECK_S
	var home := get_parent()
	for n in levels.size():
		_panes[n] = home.find_children("Mesh_*_p%d" % n, "MeshInstance3D", false, false)
		_groups[n] = home.get_node_or_null("Lv_%d" % n)
		_show(n, false)


# Which storeys a camera at `at` (in this node's space) should see.
static func wanted(at: Vector3, area: AABB, floors: PackedFloat32Array, roof: float, halls: Array) -> Array[int]:
	var out: Array[int] = []
	var near := at.clamp(area.position, area.end)
	var d := Vector2(at.x - near.x, at.z - near.z).length()
	if d > NEAR_M or at.y > roof + 40.0:
		return out
	var lv := 0
	for i in floors.size():
		if at.y > floors[i] + 0.2:
			lv = i
	if d > IN_M and lv > 0:
		return [0]
	if d > 1.0:  # outside: the ground storey behind its glass (from a wing next door: the same storey)
		out.append(lv if lv > 0 else 0)
		if lv > 0 and d > 12.0:
			out.append(0)
		return out
	if at.y > roof + 0.6:
		return [floors.size() - 1]
	out.append(lv)
	var over := at.y - floors[lv]
	var high := (floors[lv + 1] if lv + 1 < floors.size() else roof) - floors[lv]
	if over > high * 0.62 and lv + 1 < floors.size():   # eyes higher than a standing man's: on the stairs
		out.append(lv + 1)
	if over < 1.25 and lv > 0:
		out.append(lv - 1)
	for h: Array in halls:
		if at.x > float(h[0]) and at.z > float(h[1]) and at.x < float(h[2]) and at.z < float(h[3]):
			for n in h[4]:
				if not int(n) in out:
					out.append(int(n))
	return out


func _process(delta: float) -> void:
	_in -= delta
	for n: int in _asked.keys():
		if ResourceLoader.load_threaded_get_status(files[n]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_asked.erase(n)
		var ps := ResourceLoader.load_threaded_get(files[n]) as PackedScene
		if ps == null:
			push_warning("PlaceFloors: cannot read %s" % files[n])
			continue
		var s := ps.instantiate() as Node3D
		s.name = "Storey_%d" % n
		s.visible = false
		add_child(s)
		_is[n] = s
		_show(n, n in _want)
		break  # one a frame
	if _in > 0.0:
		return
	_in = CHECK_S
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := global_transform.affine_inverse() * cam.global_position
	_want = wanted(at, box, levels, top, both)
	var far := Vector2(at.x, at.z).distance_to(Vector2(at.clamp(box.position, box.end).x, at.clamp(box.position, box.end).z)) > LET_GO_M
	for n in levels.size():
		var shown: bool = n in _want
		var soon := shown or _want.any(func(w: int) -> bool: return absi(w - n) == 1) and not _want.is_empty()
		if soon and not _is.has(n) and not _asked.has(n) and not files[n].is_empty():
			if ResourceLoader.load_threaded_request(files[n], "PackedScene") == OK:
				_asked[n] = true
		_show(n, shown)
		if _is.has(n) and (far or (not soon and _is.size() > 3)):
			(_is[n] as Node3D).queue_free()
			_is.erase(n)


func _show(n: int, on: bool) -> void:
	var s: Node3D = _is.get(n)
	if s and s.visible != on:
		s.visible = on
	var up: bool = on and s != null
	for p: MeshInstance3D in _panes[n]:
		if p.visible == up:
			p.visible = not up
	var g: Node3D = _groups[n]
	if g and g.visible != up:
		g.visible = up


# Every storey the camera at `at` (world) should see is there (loading screen, tests).
func settled_at(at: Vector3) -> bool:
	for n in wanted(global_transform.affine_inverse() * at, box, levels, top, both):
		if not _is.has(n):
			return false
	return true
