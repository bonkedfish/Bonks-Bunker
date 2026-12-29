# VendorSpotMap - D-222 picks room for vendor stands: a picture of what stands on the ground of a landmark (black = something between 0.2 and
# 3 m, grey = a floor or path, white = free), with its no_plant rects (green = the map generator puts nothing there), half a metre a pixel.
# Args: --lm=<ids> --out=<dir>. Writes <id>.png and <id>.json {x0, z0, step}. Depends on: data/map/landmarks.json, world/landmarks.
extends Node

const STEP := 0.5


func _ready() -> void:
	var ids := []
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lm="):
			ids = Array(a.trim_prefix("--lm=").split(","))
		elif a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	for id: String in ids:
		_map(id, lms[id], out)
	get_tree().quit()


func _map(id: String, lm: Dictionary, out: String) -> void:
	var box := Rect2(-60, -60, 120, 120)
	for r: Array in lm.get("no_plant_rects", []):
		box = box.merge(Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]))
	box = box.grow(5.0)
	var img := Image.create(int(box.size.x / STEP), int(box.size.y / STEP), false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for r: Array in lm.get("no_plant_rects", []):
		img.fill_rect(Rect2i(int((r[0] - box.position.x) / STEP), int((r[1] - box.position.y) / STEP), int((r[2] - r[0]) / STEP), int((r[3] - r[1]) / STEP)), Color(0.7, 1.0, 0.7))
	var root := (load(str(lm.scene)) as PackedScene).instantiate() as Node3D
	var hits := 0
	for n in root.find_children("*", "", true, false) + [root]:
		var xf := _xf(n, root)
		if n is MeshInstance3D and n.mesh:
			hits += _tris(n.mesh.get_faces(), xf, box, img)
		elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
			var f: PackedVector3Array = n.multimesh.mesh.get_faces()
			for i in mini(n.multimesh.instance_count, 3000):
				hits += _tris(f, xf * n.multimesh.get_instance_transform(i), box, img)
		elif n is CollisionShape3D and n.shape is BoxShape3D:
			var b := BoxMesh.new()
			b.size = n.shape.size
			hits += _tris(b.get_faces(), xf, box, img)
	img.save_png("%s/%s.png" % [out, id])
	FileAccess.open("%s/%s.json" % [out, id], FileAccess.WRITE).store_string(JSON.stringify({"x0": box.position.x, "z0": box.position.y, "step": STEP}))
	print("MAP %s %s %d" % [id, box, hits])
	root.free()


func _xf(n: Node, root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != null and n != root:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _tris(f: PackedVector3Array, xf: Transform3D, box: Rect2, img: Image) -> int:
	var got := 0
	for i in range(0, f.size() - 2, 3):
		var a := xf * f[i]
		var b := xf * f[i + 1]
		var c := xf * f[i + 2]
		var lo := minf(a.y, minf(b.y, c.y))
		var hi := maxf(a.y, maxf(b.y, c.y))
		if lo > 3.0 or hi < -0.3:
			continue
		var flat := hi < 0.2
		var n := clampi(int(maxf(a.distance_to(b), maxf(b.distance_to(c), a.distance_to(c))) / STEP) + 1, 1, 160)
		for u in n + 1:
			for v in n + 1 - u:
				var p := a + (b - a) * (float(u) / n) + (c - a) * (float(v) / n)
				if p.y > 3.0:
					continue
				var q := Vector2i(int((p.x - box.position.x) / STEP), int((p.z - box.position.y) / STEP))
				if q.x < 0 or q.y < 0 or q.x >= img.get_width() or q.y >= img.get_height():
					continue
				if not flat and p.y > 0.2:
					img.set_pixelv(q, Color.BLACK)
				elif img.get_pixelv(q).r > 0.6:
					img.set_pixelv(q, Color(0.55, 0.55, 0.6) if img.get_pixelv(q).b > 0.9 else Color(0.5, 0.72, 0.5))
				got += 1
	return got
