# MemoryProbe - D-218: where the video memory goes. Loads every landmark scene one after another and logs what each adds (textures, buffers),
# then the project's biggest loaded textures. Log: tests/_look/memory_probe.txt. Depends on: data/map/landmarks.json.
extends Node

const MB := 1048576.0
var _out := PackedStringArray()


func _ready() -> void:
	var keep: Array = []
	var last := _now()
	_out.append("start: textures %.0f MB, buffers %.0f MB" % [last.x, last.y])
	var lms: Dictionary = DataLoader.load_json("res://data/map/landmarks.json")
	for key: String in lms:
		if not lms[key] is Dictionary or not lms[key].has("scene"):
			continue
		var n := (load(str(lms[key].scene)) as PackedScene).instantiate()
		var tris := 0
		var bytes := 0
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null:
				continue
			for s in mi.mesh.get_surface_count():
				var d := RenderingServer.mesh_get_surface(mi.mesh.get_rid(), s)
				bytes += (d.vertex_data as PackedByteArray).size() + (d.get("attribute_data", PackedByteArray()) as PackedByteArray).size() + (d.get("index_data", PackedByteArray()) as PackedByteArray).size()
				for l: Dictionary in d.get("lods", []):
					bytes += (l.index_data as PackedByteArray).size()
				tris += (int(d.index_count) if d.get("index_count", 0) else int(d.vertex_count)) / 3
		keep.append(n)
		await get_tree().process_frame
		var now := _now()
		_out.append("%s: +%.0f MB textures, +%.0f MB buffers (meshes %.1f MB, %d k tris, %d bytes a triangle)" % [key, now.x - last.x, now.y - last.y, bytes / MB, tris / 1000, bytes / maxi(tris, 1)])
		last = now
	_out.append("end: textures %.0f MB, buffers %.0f MB" % [last.x, last.y])
	var f := FileAccess.open("res://tests/_look/memory_probe.txt", FileAccess.WRITE)
	f.store_string("\n".join(_out))
	f.close()
	for n: Node in keep:
		n.free()
	get_tree().quit()


func _now() -> Vector2:
	return Vector2(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)) / MB
