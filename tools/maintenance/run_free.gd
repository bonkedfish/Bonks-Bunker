# RunFree - starts a scene in a second Godot without the debugger, which slows every line of script: for real frame times.
# The scene's path is the first line of tests/_look/run_free.txt. Depends on: nothing.
extends Node


func _ready() -> void:
	var scene := FileAccess.get_file_as_string("res://tests/_look/run_free.txt").get_slice("\n", 0).strip_edges()
	if scene.begins_with("res://") and ResourceLoader.exists(scene):
		OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), scene])
	get_tree().quit()
