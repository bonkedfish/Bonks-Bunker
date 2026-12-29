# PlaceNotes - D-226 puts everything readable of data/lore/notes.json into its landmark once all landmarks stand (before anybody hosts or joins, so the paths are the same on every peer):
# one PlaceNote each, named Note_<id>. New words, new notes and moved notes need no build. Main child "PlaceNotes". Depends on: PlaceNote, LandmarkLoader (group "landmark_loader").
class_name PlaceNotes
extends Node


func _ready() -> void:
	var loader := get_tree().get_first_node_in_group("landmark_loader")
	if loader == null:
		return
	if loader.is_settled():
		_place(loader)
	else:
		loader.settled.connect(_place.bind(loader), CONNECT_ONE_SHOT)


func _place(loader: Node) -> void:
	for id: String in PlaceNote.notes():
		var lm := loader.get_node_or_null(str(PlaceNote.notes()[id].get("place", "")))
		if lm:
			lm.add_child(PlaceNote.make(id))
