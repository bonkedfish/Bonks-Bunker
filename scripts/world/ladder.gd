# Ladder - D-219 one climbable ladder, for any landmark. Origin = the foot of the rungs, local +Z = the side the climber hangs on, `height` = metres up
# to the landing it leads to (the rails go rail_over_top higher). top_exit / bottom_exit = where the feet stand after stepping off (local).
# Only a thin body on the interact layer for the crosshair: it blocks nobody. pick() finds the ladder a player looks at by sums alone, so the host
# and the owning client, who both run LadderClimb, choose the same one. Looks (rungs, cage, platforms) belong to the landmark.
# Depends on: DataLoader, data/tuning/ladder.json.
class_name Ladder
extends StaticBody3D

const TUNING_PATH := "res://data/tuning/ladder.json"
const LOOK_LAYER := 8

static var _t: Dictionary = {}
static var all: Array[Ladder] = []

@export var height := 3.0
@export var width := 0.5
@export var top_exit := Vector3(0.0, 0.0, -0.7)
@export var bottom_exit := Vector3(0.0, 0.0, 0.9)


static func tuning() -> Dictionary:
	if _t.is_empty():
		_t = DataLoader.load_json(TUNING_PATH)
	return _t


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


func _ready() -> void:
	add_to_group("ladders")
	collision_layer = LOOK_LAYER
	collision_mask = 0
	var tall := height + float(tuning().rail_over_top)
	var box := BoxShape3D.new()
	box.size = Vector3(width + 0.2, tall, 0.1)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = tall * 0.5
	add_child(shape)


# Where the feet are, h metres up (global).
func foot_point(h: float) -> Vector3:
	return global_transform * Vector3(0.0, h, float(tuning().stand_off))


# Body yaw of someone facing the rungs.
func face_yaw() -> float:
	return global_rotation.y


# The ladder in reach of `eye` that the look ray meets first; null = none. Feet above the landing or far below the foot can't grab.
static func pick(eye: Vector3, dir: Vector3, feet: Vector3) -> Ladder:
	var t := tuning()
	var reach := float(t.reach)
	var slack := float(t.look_slack)
	var best: Ladder = null
	var best_d := reach
	for l in all:
		if l.global_position.distance_squared_to(feet) > (l.height + 4.0) * (l.height + 4.0):
			continue
		var inv := l.global_transform.affine_inverse()
		var e := inv * eye
		var f := inv * feet
		if f.y > l.height + 0.6 or f.y < -1.0:
			continue
		var d := inv.basis * dir
		if absf(d.z) < 0.02:
			continue
		var s := -e.z / d.z
		if s < 0.0 or s > best_d:
			continue
		var at := e + d * s
		if absf(at.x) > l.width * 0.5 + slack or at.y < -0.2 or at.y > l.height + float(t.rail_over_top) + slack:
			continue
		best = l
		best_d = s
	return best


# The ladder somebody who climbs is on (other players' bodies), null = none near.
static func at(feet: Vector3) -> Ladder:
	var best: Ladder = null
	var best_d := 1.2
	for l in all:
		if l.global_position.distance_squared_to(feet) > (l.height + 4.0) * (l.height + 4.0):
			continue
		var f := l.global_transform.affine_inverse() * feet
		var d := Vector2(f.x, f.z - float(tuning().stand_off)).length() + maxf(maxf(-f.y, f.y - l.height), 0.0)
		if d < best_d:
			best_d = d
			best = l
	return best
