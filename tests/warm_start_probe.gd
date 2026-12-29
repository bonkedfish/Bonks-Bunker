# WarmStartProbe - D-227: how long "Preparing graphics" takes and whether the picture keeps moving: runs ShaderWarm as the exported game does at its start and lists every
# frame over 100 ms with what it was at. Needs a window with Vulkan or D3D12 and scenes/warm (collect_shaders). Lists the slowest shaders. Result: tests/_look/warm_start<args>.txt.
# Args: --nosss (light through skin off: does that make every shader twice?), --skinfirst (one such picture before all others).
# Depends on: ShaderWarm.
extends Node


func _ready() -> void:
	var log := PackedStringArray(["%s, %d cores" % [RenderingServer.get_video_adapter_name(), OS.get_processor_count()]])
	var args := OS.get_cmdline_user_args()
	if "--nosss" in args:
		RenderingServer.sub_surface_scattering_set_quality(RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_DISABLED)
	if "--skinfirst" in args:   # one picture with light through skin before anything else
		var v := FeatureWarm.world(Graphics.values(), get_tree().root)
		add_child(v)
		var skin := MeshInstance3D.new()
		skin.mesh = SphereMesh.new()
		skin.material_override = SurfaceDetail.skin(PlaceholderTexture2D.new(), Color.WHITE, {"sss": 0.4})
		v.add_child(skin)
	await get_tree().create_timer(1.0).timeout
	ShaderWarm.timing = true
	var w := ShaderWarm.new()
	add_child(w)
	var t0 := Time.get_ticks_usec()
	var last := t0
	var frames := 0
	var long := 0
	var took := PackedFloat32Array([0, 0, 0])
	while is_instance_valid(w):
		await get_tree().process_frame
		if not is_instance_valid(w):
			break
		var now := Time.get_ticks_usec()
		frames += 1
		if now - last > 100000:
			long += 1
			log.append("  %.2f s: frame of %.0f ms, %s, %d of %d files in, %d of %d nodes in the world, %d drawn, %d pipelines so far" % [(now - t0) / 1e6, (now - last) / 1000.0, ["reading", "building", "drawing", "done"][w.stage],
				w._file, w._files.size(), w._added, w._nodes.size(), w._drawn, FirstStart.compiled()])
		took = w._took.duplicate()
		last = now
	log.append("reading %.1f s, building %.1f s, drawing %.1f s; done after %.1f s, %d frames, %d of them over 100 ms, %d pipelines" % [took[0], took[1], took[2], (Time.get_ticks_usec() - t0) / 1e6, frames, long, FirstStart.compiled()])
	var all := ShaderWarm.times.duplicate()
	for part in [[0, 40], [40, 80], [80, 120], [120, all.size()]]:
		var sum := 0.0
		for r: Array in all.slice(part[0], part[1]):
			sum += r[0]
		log.append("files %d to %d: %.1f ms each" % [part[0], part[1], sum / maxi(all.slice(part[0], part[1]).size(), 1)])
	for i in all.size():
		all[i].append(i)
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r: Array in all.slice(0, 25):
		log.append("%7.0f ms (%.0f reading the file)  no. %d  %s  %s" % [r[0], r[1], r[4], r[2], r[3]])
	log.insert(0, "args: %s" % [args])
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	FileAccess.open("res://tests/_look/warm_start%s.txt" % "".join(args).replace("--", "_"), FileAccess.WRITE).store_string("\n".join(log))
	print("\n".join(log))
	get_tree().quit()
