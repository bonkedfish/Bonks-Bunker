# VehicleWear (D-163) — more wear on the abandoned cars, for the map import, from data/art/clutter.json
# "vehicle_wear" by string ID.
#   worn()   a copy of a car model with sun-faded paint (up-facing faces paler and greyer), road dirt (low down and in
#            splotches), dents pushed into the body panels, and broken windows (glass surfaces lose clusters of
#            triangles). VegetationBuilder adds `variants` worn copies of every "car_" prop, so the car picks mix
#            clean-ish and worn ones (the D-138 rust is already in the copy it starts from).
#   place()  per car already placed: vines climbing from the ground (D-138 vine_stub / ivy_patch props), and on some
#            an open trunk (a lid raised at the back, in the cell's roof mesh) with spilled boxes and litter behind.
# Flat tyres were already there (D-116 / D-138 sunk cars) and are kept. Deterministic per car position.
# Depends on: VegetationBuilder (kinds, meshes), build_cells.gd (bc: _cells, _clutter, _plant, _skyline,
# _clear_of_buildings), SkylineBuilder (beam helper), BuildingLooks.rand01, FastNoiseLite.
class_name VehicleWear
extends RefCounted

static var examples := {}  # "vines" / "trunk" -> [x, y, z, view dir x, z]: the first of each, for tests/vehicle_look


static func worn(mesh: ArrayMesh, rng: RandomNumberGenerator, w: Dictionary, mats: Dictionary) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 1.6
	var box := mesh.get_aabb()
	var dents: Array = []  # [centre, normal, radius, depth]
	var fade := float(w.fade) * rng.randf_range(0.5, 1.0)
	var dirt := float(w.dirt) * rng.randf_range(0.4, 1.0)
	var dc: Array = w.dirt_color
	var dirt_c := Color(dc[0], dc[1], dc[2])
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var mat := mesh.surface_get_material(s)
		var glass := _is_glass(mat)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		if glass and rng.randf() < float(w.broken_glass):
			_break(arrays, noise, float(w.broken_share))
		elif not glass:
			if dents.is_empty():  # dent spots on this body's side panels
				for k in rng.randi_range(int(w.dents[0]), int(w.dents[1])):
					var i := rng.randi_range(0, verts.size() - 1)
					if absf(norms[i].y) < 0.5:
						dents.append([verts[i], norms[i], rng.randf_range(float(w.dent_radius_m[0]), float(w.dent_radius_m[1])),
							rng.randf_range(float(w.dent_depth_m[0]), float(w.dent_depth_m[1]))])
			var cols := PackedColorArray()
			cols.resize(verts.size())
			var old: Variant = arrays[Mesh.ARRAY_COLOR]
			for i in verts.size():
				var v := verts[i]
				var n := norms[i]
				for d: Array in dents:
					var dist := v.distance_to(d[0])
					if dist < float(d[2]) and n.dot(d[1]) > 0.3:
						var f := 1.0 - dist / float(d[2])
						v -= (d[1] as Vector3) * float(d[3]) * f * f
				verts[i] = v
				var c: Color = (old[i] as Color) if old != null else Color.WHITE
				var up := clampf(n.y, 0.0, 1.0)
				var lum := c.get_luminance()
				c = c.lerp(Color(lum, lum, lum) * 1.25, fade * up)  # sun-faded tops
				var low := 1.0 - clampf((v.y - box.position.y) / maxf(box.size.y * 0.45, 0.01), 0.0, 1.0)
				var splotch := smoothstep(0.55, 0.8, noise.get_noise_3dv(v) * 0.5 + 0.5)
				c = c.lerp(dirt_c, clampf(dirt * (low * 0.8 + splotch * 0.5 + up * 0.25), 0.0, 0.85))
				cols[i] = c
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_TANGENT] = null
		arrays[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		if mat is BaseMaterial3D and not glass:
			if not mats.has(mat):
				var m2 := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
				m2.vertex_color_use_as_albedo = true
				mats[mat] = m2
			out.surface_set_material(s, mats[mat])
		else:
			out.surface_set_material(s, mat)
	return out


static func _is_glass(mat: Material) -> bool:
	if mat == null:
		return false
	var nm := str(mat.resource_name).to_lower()
	if nm.contains("glass") or nm.contains("window") or nm.contains("windshield"):
		return true
	return mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED


# Drops clusters of triangles from a glass surface: shattered panes with jagged holes.
static func _break(arrays: Array, noise: FastNoiseLite, share: float) -> void:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		idx.resize(verts.size())
		for i in verts.size():
			idx[i] = i
	var keep := PackedInt32Array()
	for t in range(0, idx.size() - 2, 3):
		var c := (verts[idx[t]] + verts[idx[t + 1]] + verts[idx[t + 2]]) / 3.0
		if noise.get_noise_3dv(c * 2.0) * 0.5 + 0.5 > share:
			keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
	if keep.is_empty():
		keep.append_array([idx[0], idx[1], idx[2]])
	arrays[Mesh.ARRAY_INDEX] = keep


# Vines, open trunks and spilled things round the cars build_cells placed. Returns pieces made.
static func place(bc: Node, w: Dictionary) -> int:
	var n := 0
	var geo: SkylineBuilder = bc._skyline
	var lid_c: Array = w.lid_color
	var lid_col := Color(lid_c[0], lid_c[1], lid_c[2])
	for key: Vector2i in bc._cells:
		var cell: Dictionary = bc._cells[key]
		if cell.get("context", false):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key) + 163
		for e: Array in (cell.clutter as Array).duplicate():
			var kind := str(e[0])
			if not kind.begins_with("car_") or kind == "car_bus":
				continue
			var pos: Vector3 = e[2]
			var yaw: float = e[3]
			var at := Vector2(pos.x, pos.z)
			var fwd := Vector2(sin(yaw), cos(yaw))  # the model's +Z (front) after the yaw
			var right := Vector2(fwd.y, -fwd.x)
			var mesh: Mesh = bc._clutter.kinds[kind].meshes[0]
			var box := mesh.get_aabb()
			var half_l := box.size.z * 0.5
			var half_w := box.size.x * 0.5
			if BuildingLooks.rand01(at, 170) < float(w.vine_chance):
				for k in rng.randi_range(2, 4):
					var side := 1.0 if k % 2 == 0 else -1.0
					var p := at + right * side * (half_w + 0.05) + fwd * rng.randf_range(-half_l * 0.8, half_l * 0.8)
					var face := right * side
					var vk := str(w.vine_props[k % (w.vine_props as Array).size()])
					if bc._clutter.kinds.has(vk) and bc._plant(vk, rng, p, atan2(face.x, face.y), true):
						n += 1
						if not examples.has("vines"):
							examples["vines"] = [pos.x, pos.y, pos.z, face.x, face.y]
			if BuildingLooks.rand01(at, 171) < float(w.trunk_chance):
				var rear := at - fwd * half_l
				var top := pos.y + box.size.y * float(w.trunk_h_share)
				var lid_len := float(w.lid_len_m)
				# the lid swung up from the rear edge of the trunk, ~65 degrees, its own small slab
				var hinge := rear + fwd * (lid_len + float(w.lid_inset_m))  # the trunk's front edge, under the rear window
				var rise := deg_to_rad(float(w.lid_open_deg))
				var tip := hinge - fwd * lid_len * cos(rise)
				var tip_y := top + lid_len * sin(rise)
				var hw := half_w * 0.8
				var t: Array = [cell.roof_st, null]
				var q := [Vector3(hinge.x, top, hinge.y) + Vector3(right.x, 0, right.y) * hw,
					Vector3(hinge.x, top, hinge.y) - Vector3(right.x, 0, right.y) * hw,
					Vector3(tip.x, tip_y, tip.y) - Vector3(right.x, 0, right.y) * hw,
					Vector3(tip.x, tip_y, tip.y) + Vector3(right.x, 0, right.y) * hw]
				var nrm := ((q[1] as Vector3) - (q[0] as Vector3)).cross((q[3] as Vector3) - (q[0] as Vector3)).normalized()
				geo._tri(t, [q[0], q[1], q[2]], nrm, lid_col)
				geo._tri(t, [q[0], q[2], q[3]], nrm, lid_col)
				for k in rng.randi_range(2, 4):  # spilled out behind
					var p := rear - fwd * rng.randf_range(0.4, 1.8) + right * rng.randf_range(-1.0, 1.0)
					var sk := str(w.spill_props[rng.randi_range(0, (w.spill_props as Array).size() - 1)])
					if bc._clutter.kinds.has(sk) and bc._clear_of_buildings(p, 0.3) and bc._plant(sk, rng, p, NAN, true):
						n += 1
				n += 1
				if not examples.has("trunk"):
					examples["trunk"] = [pos.x, pos.y, pos.z, -fwd.x, -fwd.y]
	return n
