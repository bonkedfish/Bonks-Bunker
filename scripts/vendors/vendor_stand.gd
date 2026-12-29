# VendorStand - D-222 one vendor's place in the world: StandLooks (picture + solid parts) and his person behind the counter ("Npc", a
# ResidentNpc: dialogue, barks, talk request by node path). Its node and children are named the same on every peer and are there from the
# start, before anybody joins; only the height waits: settle() puts it on the ground once the map under it is loaded.
# Front = local -Z. Depends on: VendorDB, StandLooks, scenes/resident_npc.tscn.
class_name VendorStand
extends Node3D

const NPC_SCENE := preload("res://scenes/resident_npc.tscn")
const GROUND_MASK := 17
const UP := 3.0
const DOWN := 8.0
const NPC_AT := Vector3(0, 0, -0.1)

var vendor := ""
var settled := false
var looks: StandLooks
var npc: CollisionObject3D


func _init(id := "") -> void:
	vendor = id
	name = "Vendor_" + id


func _ready() -> void:
	var def := VendorDB.get_vendor(vendor)
	looks = StandLooks.new(str(def.stand))
	add_child(looks)
	npc = NPC_SCENE.instantiate()
	npc.name = "Npc"
	npc.set("npc_id", str(def.npc))
	var a: Array = def.get("stands", [NPC_AT.x, NPC_AT.y, NPC_AT.z])
	npc.position = Vector3(a[0], a[1], a[2])
	add_child(npc)
	(npc.get_node("Nameplate") as Node3D).position.y = 2.05  # below the awning


# True once it stands on the ground.
func settle() -> bool:
	if settled or not is_inside_tree():
		return settled
	var at := global_position
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * UP, at + Vector3.DOWN * DOWN, GROUND_MASK, [npc.get_rid(), looks.body.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.collider is CharacterBody3D:
		return false
	global_position.y = hit.position.y
	settled = true
	return true
