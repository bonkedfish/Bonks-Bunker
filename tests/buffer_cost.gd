# BufferCost - D-221: what small GPU buffers really cost with this driver: 2,000 little meshes, 2,000 materials, 2,000 MultiMeshes and 100 textures, each made and
# freed again; "asked for" (buffers + textures monitors) against "taken" (video memory). About 15 s; run with d3d12 and with --rendering-driver vulkan.
# Log: tests/_look/buffer_cost_<driver>.txt. Depends on: nothing.
extends Node3D

const N := 2000
const MB := 1048576.0
var _log := PackedStringArray()


func _ready() -> void:
	await _wait()
	_log.append("driver %s, start: %s" % [RenderingServer.get_current_rendering_driver_name(), _now()])
	await _try("meshes (box, 24 corners)", func(_i: int) -> Array:
		var b := BoxMesh.new()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.get_mesh_arrays())
		var mi := MeshInstance3D.new()
		mi.mesh = m
		return [mi], N)
	await _try("materials", func(i: int) -> Array:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new() if i == 0 else null
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(i / float(N), 0.5, 0.5)
		mi.material_override = mat
		return [mi], N)
	var shared := BoxMesh.new()
	await _try("MultiMeshes of 8", func(_i: int) -> Array:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = shared
		mm.instance_count = 8
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		return [n], N)
	var held: Array = []
	await _try("textures 1024 BC1", func(_i: int) -> Array:
		var img := Image.create(1024, 1024, true, Image.FORMAT_RGB8)
		img.compress(Image.COMPRESS_S3TC)
		held.append(ImageTexture.create_from_image(img))
		return [Node3D.new()], 100)
	held.clear()
	await _wait()
	_log.append("end, everything freed: %s" % _now())
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	var f := FileAccess.open("res://tests/_look/buffer_cost_%s.txt" % RenderingServer.get_current_rendering_driver_name(), FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	print("\n".join(_log))
	get_tree().quit()


func _try(what: String, make: Callable, n: int) -> void:
	await _wait()
	var a := _now()
	var root := Node3D.new()
	add_child(root)
	for i in n:
		for x: Node in make.call(i):
			root.add_child(x)
	await _wait()
	var b := _now()
	_log.append("%d %s: asked for %.1f MB, taken %.1f MB = %.1f KB each" % [n, what, b.y - a.y, b.x - a.x, (b.x - a.x) * 1024.0 / n])
	root.queue_free()
	await _wait()
	_log.append("    after freeing: taken %+.1f MB against before" % (_now().x - a.x))


# (taken, asked for) in MB
func _now() -> Vector2:
	return Vector2(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) + Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / MB


func _wait() -> void:
	for i in 10:
		await get_tree().process_frame
