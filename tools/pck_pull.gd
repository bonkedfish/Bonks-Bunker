# PckPull - one-run recovery tool (D-205): mounts the local build's .pck read-only and copies the listed res:// files
# out of it (compiled scripts come out as .gdc token files) into tests/_look/pck_pull/. Writes nothing else.
# List: tests/_look/pck_pull_list.txt (pck path on line 1, then res:// paths).
extends Node


func _ready() -> void:
	var lines := FileAccess.get_file_as_string("res://tests/_look/pck_pull_list.txt").strip_edges().split("\n")
	var log: PackedStringArray = []
	if ProjectSettings.load_resource_pack(lines[0].strip_edges(), true):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look/pck_pull"))
		for i in range(1, lines.size()):
			var p := lines[i].strip_edges()
			var data := FileAccess.get_file_as_bytes(p)
			log.append("%s %d bytes" % [p, data.size()])
			if data.size() > 0:
				var out := FileAccess.open(ProjectSettings.globalize_path("res://tests/_look/pck_pull/" + p.get_file()), FileAccess.WRITE)
				out.store_buffer(data)
				out.close()
	else:
		log.append("could not mount " + lines[0])
	var f := FileAccess.open(ProjectSettings.globalize_path("res://tests/_look/pck_pull_log.txt"), FileAccess.WRITE)
	f.store_string("\n".join(log))
	f.close()
	get_tree().quit()
