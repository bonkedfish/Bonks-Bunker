# FlagScene - D-227 a scene that stands somewhere only while the party's quest flags allow it (a workbench that is free to use after a quest). Node of a place's scene (plan key "nodes"), on
# every peer: the child has the same name and path everywhere, so its requests reach the host. Flags are synced and saved. Depends on: QuestDirector (group "quests"), QuestRules.
class_name FlagScene
extends Node3D

@export var requires := []
@export var scene := "res://scenes/workbench.tscn"
@export var values := {}

var _quests: Node


func _ready() -> void:
	add_to_group("no_merge")
	_look.call_deferred()


func _look() -> void:
	if _quests == null:
		_quests = get_tree().get_first_node_in_group("quests")
		if _quests == null:
			return
		_quests.flags_changed.connect(_look)
	var want := QuestRules.requires_met(requires, _quests.flags)
	var has := get_node_or_null("Thing")
	if want and has == null:
		var n: Node = (load(scene) as PackedScene).instantiate()
		n.name = "Thing"
		for k: String in values:
			n.set(k, values[k])
		add_child(n)
	elif not want and has:
		has.name = "Old"
		has.queue_free()
