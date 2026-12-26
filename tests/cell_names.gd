# CellNames — dev helper: instantiates near cell (14, 10) (by bonk_house) and lists its nodes: path, type, and for
# MultiMeshes the instance count. Output: tests/_look/cell_names.txt.
extends Node


func _ready() -> void:
	var index := DataLoader.load_json("res://world/generated/cells/index.json")
	var out := PackedStringArray()
	for key: String in index.cells:
		if key == "14_10" or key == "14,10" or key.ends_with("14_10"):
			var node: Node = load(str(index.cells[key].near)).instantiate()
			for n: Node in node.find_children("*", "", true, false):
				var extra := ""
				if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh:
					extra = " x%d" % (n as MultiMeshInstance3D).multimesh.instance_count
				out.append("%s %s%s" % [node.get_path_to(n), n.get_class(), extra])
			node.free()
			break
	if out.is_empty():
		out.append("keys: %s" % str(index.cells.keys().slice(0, 5)))
	var f := FileAccess.open("res://tests/_look/cell_names.txt", FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	get_tree().quit()
