# BuildVendorStands - D-222 makes the vendors' stands: world/vendors/<kind>.scn (picture) and <kind>_solid.scn (collision), all of them or --only=a,b.
# Run: Godot --headless --path . res://tools/vendors/build_vendor_stands.tscn [-- --only=guns]   (some seconds a stand)
# Depends on: StandMesh and one stand_<kind>.gd each.
extends Node

const M := preload("res://tools/vendors/stand_mesh.gd")
const KINDS := ["john_pork", "guns", "clinic", "tailor", "parts_yard", "oddities", "hunter"]


func _ready() -> void:
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://world/vendors"))
	for kind: String in KINDS:
		var path := "res://tools/vendors/stand_%s.gd" % kind
		if (only.is_empty() or kind in only) and ResourceLoader.exists(path):
			var script := load(path) as GDScript
			if script == null or not script.can_instantiate():
				print("STAND %s: its script does not parse" % kind)
				continue
			var m := M.new(hash(kind))
			script.build(m)
			print(m.save(kind))
	get_tree().quit()
