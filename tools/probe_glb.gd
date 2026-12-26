# ProbeGlb - one-run check (D-205): loads a few Kenney models and logs each surface's material and texture.
extends Node


func _ready() -> void:
	var lines: PackedStringArray = []
	for p: String in ["res://assets/props/kenney/retro-urban-kit/pallet.glb", "res://assets/props/kenney/survival-kit/bedroll-packed.glb"]:
		var ps := load(p) as PackedScene
		var n := ps.instantiate()
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s) as BaseMaterial3D
				lines.append("%s %s: %s tex %s" % [p.get_file(), mi.name, m, m.albedo_texture.resource_path if m and m.albedo_texture else "none"])
		n.free()
	lines.append("planks.png exists %s imported %s" % [FileAccess.file_exists("res://assets/props/kenney/retro-urban-kit/Textures/planks.png"),
		FileAccess.file_exists("res://assets/props/kenney/retro-urban-kit/Textures/planks.png.import")])
	var f := FileAccess.open("res://tests/_look/probe_glb.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	get_tree().quit()
