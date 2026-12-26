# Screens — prints the monitors Godot sees (index, position, size, primary) to tests/_look/screens.txt, to pick
# the screen index for the local override.cfg (test windows on one monitor). Depends on: nothing.
extends Node


func _ready() -> void:
	var out := PackedStringArray()
	out.append("primary %d, window on %d" % [DisplayServer.get_primary_screen(), DisplayServer.window_get_current_screen()])
	for i in DisplayServer.get_screen_count():
		out.append("%d pos %s size %s" % [i, DisplayServer.screen_get_position(i), DisplayServer.screen_get_size(i)])
	for p: Dictionary in ProjectSettings.get_property_list():
		if str(p.name) == "display/window/size/initial_position_type":
			out.append("hint " + str(p.hint_string))
	var f := FileAccess.open("res://tests/_look/screens.txt", FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	print("\n".join(out))
	get_tree().quit()
