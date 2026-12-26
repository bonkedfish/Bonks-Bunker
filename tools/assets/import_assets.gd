# ImportAssets - D-192: runs Godot's importer once (headless, --import) so newly downloaded models
# (assets/props/...) get their .import files without opening the editor. Log: tests/_look/import_assets.txt.
# Depends on: nothing.
extends Node


func _ready() -> void:
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--import"], out, true)
	var f := FileAccess.open("res://tests/_look/import_assets.txt", FileAccess.WRITE)
	f.store_string("exit %d\n%s" % [code, str(out).right(4000)])
	f.close()
	get_tree().quit()
