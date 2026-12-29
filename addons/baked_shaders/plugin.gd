# BakedShaders - D-221: adds the shader files that tools/release/shader_bake.gd made (build/baked_shaders) to a Windows export, where the
# engine looks for them (res://.godot/shader_cache). Godot's own baker does this per export, but it opens all 800 map cells at once and dies.
# Depends on: nothing at run time; the game never loads this.
@tool
extends EditorPlugin

const FROM := "res://build/baked_shaders"
const TO := "res://.godot/shader_cache"

var _plugin: EditorExportPlugin


class Adder extends EditorExportPlugin:
	func _get_name() -> String:
		return "BakedShadersAdder"

	func _export_begin(features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
		if features.has("windows") and not OS.has_environment("BONKS_BAKING"):
			print("BakedShaders: %d files added" % _add(FROM, TO))

	func _add(from: String, to: String) -> int:
		var n := 0
		for f in DirAccess.get_files_at(from):
			add_file(to + "/" + f, FileAccess.get_file_as_bytes(from + "/" + f), false)
			n += 1
		for d in DirAccess.get_directories_at(from):
			n += _add(from + "/" + d, to + "/" + d)
		return n


func _enter_tree() -> void:
	_plugin = Adder.new()
	add_export_plugin(_plugin)


func _exit_tree() -> void:
	remove_export_plugin(_plugin)
