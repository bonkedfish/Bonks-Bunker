# VendorNear - D-222 lists what a vendor would have for neighbours in his landmark: enemy markers, loot, doors and people within 30 m of his spot
# (data/vendors/vendors.json), and how much of his own floor (6 x 5 m) already has something standing on it. Depends on: VendorDB, landmarks.
extends Node


func _ready() -> void:
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	for id: String in VendorDB.ids():
		var v := VendorDB.get_vendor(id)
		if not v.has("stand"):
			continue
		var root := (load(str(lms[str(v.landmark)].scene)) as PackedScene).instantiate() as Node3D
		var at := Vector3(v.at[0], 0, v.at[1])
		var own := Transform3D(Basis(Vector3.UP, deg_to_rad(float(v.yaw))), at).affine_inverse()
		var near := []
		var hits := 0
		for n in root.find_children("*", "Node3D", true, false):
			var xf := Transform3D.IDENTITY
			var q: Node = n
			while q != null and q != root:
				if q is Node3D:
					xf = q.transform * xf
				q = q.get_parent()
			var d := Vector2(xf.origin.x - at.x, xf.origin.z - at.z).length()
			if n.is_in_group("lair_spawns") and d < 45.0:
				near.append("%s %s %.0f m" % [n.name, n.get_meta("enemy", "?"), d])
			if n is CollisionShape3D and n.shape is BoxShape3D:
				var h: Vector3 = n.shape.size * 0.5
				var lo := Vector3.INF
				var hi := -Vector3.INF
				for k in 8:
					var p: Vector3 = own * (xf * Vector3(h.x if k & 1 else -h.x, h.y if k & 2 else -h.y, h.z if k & 4 else -h.z))
					lo = lo.min(p)
					hi = hi.max(p)
				if hi.y > 0.25 and lo.y < 2.6 and hi.x > -3.0 and lo.x < 3.0 and hi.z > -3.5 and lo.z < 2.2:
					hits += 1
		near.sort()
		print("NEAR %s @%s %s: blocked by %d; %d enemies within 45 m: %s" % [id, v.landmark, v.at, hits, near.size(), ", ".join(near.slice(0, 8))])
		root.free()
	get_tree().quit()
