# HairFitProbe — (D-168) hair / skull boxes per hair export; (D-169) every outfit export's meshes with each surface's
# material and texture, to find surfaces the skin swap misses.
# Results: tests/_look/hair_fit_probe.txt. Depends on: AppearanceRules.
extends Node3D


func _ready() -> void:
	var out := PackedStringArray()
	for b: String in AppearanceRules.data().bodies:
		for o: String in AppearanceRules.data().bodies[b].outfits:
			var path := str(AppearanceRules.data().bodies[b].outfits[o])
			var inst := (load(path) as PackedScene).instantiate()
			for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
				for si in mi.mesh.get_surface_count():
					var m := mi.get_active_material(si) as BaseMaterial3D
					var tex := m.albedo_texture.resource_path if m and m.albedo_texture else "-"
					out.append("%s/%s %s surf %d (%d idx) %s" % [b, o, mi.name, si, mi.mesh.surface_get_array_index_len(si), tex])
			inst.free()
	var f := FileAccess.open("res://tests/_look/hair_fit_probe.txt", FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	get_tree().quit()
