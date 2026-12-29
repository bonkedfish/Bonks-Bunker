# PlaceDoors - D-224 keeps which doors of the places are open or unlocked in the world's save ("PlaceDoors" under Main, group "place_door_keeper", SaveDirector key "place_doors").
# The doors themselves (PlaceDoor, group "place_doors") decide, tell every peer and answer joining players. Host only. Depends on: PlaceDoor.
class_name PlaceDoors
extends Node


func _ready() -> void:
	add_to_group("place_door_keeper")


func host_save_state() -> Dictionary:
	var out := {}
	for d: PlaceDoor in get_tree().get_nodes_in_group("place_doors"):
		if d.open:
			out[d.door_id] = 1
		elif d.unlocked and d.key_item != "":
			out[d.door_id] = 2
	return out


func host_load_state(saved: Variant) -> void:
	if not (saved is Dictionary):
		return
	for d: PlaceDoor in get_tree().get_nodes_in_group("place_doors"):
		if (saved as Dictionary).has(d.door_id):
			d.host_restore(clampi(int(float(str(saved[d.door_id]))), 1, 2))
