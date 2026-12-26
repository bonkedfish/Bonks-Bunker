# AheadLoader - D-216: reads a place's files (sounds, shaders, textures) in the background while the player is still coming, so that its load()
# calls find them in memory and nothing stutters at the door. Keeps them until the owner lets go of this object. Depends on: nothing.
class_name AheadLoader
extends RefCounted

var _wait: PackedStringArray = []
var _held: Array[Resource] = []


func _init(paths: Array) -> void:
	for p: String in paths:
		if ResourceLoader.exists(p) and not _wait.has(p) and ResourceLoader.load_threaded_request(p) == OK:
			_wait.append(p)


# True once everything is there.
func is_ready() -> bool:
	for p in _wait.duplicate():
		var st := ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_held.append(ResourceLoader.load_threaded_get(p))
		_wait.remove_at(_wait.find(p))
	return _wait.is_empty()
