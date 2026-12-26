# Purpose (D-170): numbers for fitting the downloaded wear - for each GLB part set (turned by yaw), its bounds and,
# at 12 heights, the x / z extent of its vertices, plus the main axes (PCA) of the whole set; and the bounds of a
# reference head part when given. Writes res://tests/_look/measure_wear.txt. Depends on: the GLBs (imported).
extends Node

const SETS := [
	["beanie", "res://assets/characters/wear/beanie/knit_hat_grey_beanie.glb", "^Object_1[01]$", "^Object_7$", 0.0],
	["cap", "res://assets/characters/wear/cap/simple_baseball_cap.glb", ".", "", 180.0],
	["cowboy", "res://assets/characters/wear/cowboy_hat/leather_cowboy_hat.glb", ".", "", 0.0],
	["cowboy_fix+", "res://assets/characters/wear/cowboy_hat/leather_cowboy_hat.glb", ".", "", 0.0, 12.83],
	["cowboy_fix-", "res://assets/characters/wear/cowboy_hat/leather_cowboy_hat.glb", ".", "", 0.0, -12.83],
	["goggles", "res://assets/characters/wear/goggles/aviation_goggles_revised.glb", ".", "", 0.0],
	["hard_hat", "res://assets/characters/wear/hard_hat/hard_hat_scan_medpoly.glb", ".", "", 180.0],
	["long", "res://assets/characters/hair_cards/long/long_reddish_hair_for_game.glb", "^Object_[345]$", "^Object_2$", 0.0],
	["ponytail", "res://assets/characters/hair_cards/ponytail/ponytail_hair_for_character.glb", ".", "", 0.0]]


func _ready() -> void:
	var out := PackedStringArray()
	for s: Array in SETS:
		var root := (load(s[1]) as PackedScene).instantiate() as Node3D
		var turn := Transform3D(Basis(Vector3.UP, deg_to_rad(s[4])), Vector3.ZERO)
		if s.size() > 5:  # the tilt fix WearImport applies (fix_axis / fix_deg)
			turn = turn * Transform3D(Basis(Vector3(-0.9128, 0.0, -0.4084).normalized(), deg_to_rad(s[5])), Vector3.ZERO)
		var pts := PackedVector3Array()
		var ref := PackedVector3Array()
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var xf := turn * WearImport._to_root(mi, root)
			var is_ref: bool = s[3] != "" and RegEx.create_from_string(s[3]).search(str(mi.name)) != null
			if not is_ref and RegEx.create_from_string(s[2]).search(str(mi.name)) == null:
				continue
			for si in mi.mesh.get_surface_count():
				for p: Vector3 in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
					(ref if is_ref else pts).append(xf * p)
		root.free()
		out.append("== %s  (%d verts)" % [s[0], pts.size()])
		var box := _box(pts)
		out.append("  bounds %s .. %s" % [box.position, box.end])
		if not ref.is_empty():
			var rb := _box(ref)
			out.append("  ref head bounds %s .. %s" % [rb.position, rb.end])
		for k in 12:
			var y0 := box.position.y + box.size.y * k / 12.0
			var y1 := y0 + box.size.y / 12.0
			var sl := PackedVector3Array()
			for p in pts:
				if p.y >= y0 and p.y < y1:
					sl.append(p)
			if sl.is_empty():
				continue
			var b := _box(sl)
			out.append("  y %.3f..%.3f: x %.3f..%.3f  z %.3f..%.3f  (%d)" % [y0, y1, b.position.x, b.end.x,
				b.position.z, b.end.z, sl.size()])
		var c := Vector3.ZERO
		for p in pts:
			c += p
		c /= pts.size()
		var xx := 0.0; var yy := 0.0; var zz := 0.0; var xy := 0.0; var xz := 0.0; var yz := 0.0
		for p in pts:
			var q := p - c
			xx += q.x * q.x; yy += q.y * q.y; zz += q.z * q.z; xy += q.x * q.y; xz += q.x * q.z; yz += q.y * q.z
		out.append("  centroid %s cov xx %.4f yy %.4f zz %.4f xy %.4f xz %.4f yz %.4f" % [c, xx / pts.size(),
			yy / pts.size(), zz / pts.size(), xy / pts.size(), xz / pts.size(), yz / pts.size()])
	var f := FileAccess.open("res://tests/_look/measure_wear.txt", FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	get_tree().quit()


func _box(pts: PackedVector3Array) -> AABB:
	var b := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		b = b.expand(p)
	return b
