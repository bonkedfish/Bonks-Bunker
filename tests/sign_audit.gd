# SignAudit - D-197: every Label3D baked into the landmark scenes, POI scenes and a sample of map cells: text, font
# size, billboard, world spot, and how far the nearest surface is behind the text (a sign more than 0.3 m from any
# wall or post "floats"). Writes tests/_look/sign_audit.txt. Run headless-safe; loads scenes only (no world).
extends Node3D

const SCENES := ["res://world/landmarks/", "res://scenes/"]


func _ready() -> void:
	var out := PackedStringArray()
	var ground := StaticBody3D.new()  # stand-in terrain at y 0 so outdoor signs can find the ground for their posts
	var gs := CollisionShape3D.new()
	gs.shape = WorldBoundaryShape3D.new()
	ground.add_child(gs)
	add_child(ground)
	var files: Array = []
	for f in DirAccess.get_files_at("res://world/landmarks"):
		if f.ends_with(".scn") or f.ends_with(".tscn"):
			files.append("res://world/landmarks/" + f)
	for k in ["17_2", "18_2", "21_4", "22_4", "16_8", "15_9"]:
		files.append("res://world/generated/cells/cell_%s.scn" % k)
	for path: String in files:
		var ps := load(path) as PackedScene
		if ps == null:
			continue
		var n := ps.instantiate()
		add_child(n)
		for i in 12:  # SignMounts decide on their first physics frames
			await get_tree().physics_frame
		var space := get_world_3d().direct_space_state
		for l: Label3D in n.find_children("*", "Label3D", true, false):
			var fwd := l.global_transform.basis.z.normalized()  # Label3D reads from +Z
			var back := INF
			for dir: Vector3 in [-fwd, Vector3.DOWN]:
				var q := PhysicsRayQueryParameters3D.create(l.global_position + dir * 0.02, l.global_position + dir * 3.0)
				var hit := space.intersect_ray(q)
				if not hit.is_empty():
					back = minf(back, l.global_position.distance_to(hit.position))
			var mount := "-"
			var p := l.get_parent()
			if p and p.has_meta("sign_text"):
				mount = str(p.get_meta("mount", "pending")) if p.has_node("Mount") else "painted"
			out.append("%s | %s | size %d px %.4f | bill %d | at %s | behind %.2f | mount %s | font %s" % [path.get_file(), l.text.replace("\n", "\\n"),
				l.font_size, l.pixel_size, l.billboard, l.position.snapped(Vector3.ONE * 0.1), back, mount, l.font.resource_path if l.font else "default"])
		n.queue_free()
		await get_tree().process_frame
	FileAccess.open("res://tests/_look/sign_audit.txt", FileAccess.WRITE).store_string("\n".join(out) + "\n")
	get_tree().quit()
