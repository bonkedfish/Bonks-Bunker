# DecayLook — D-138 decay after a build_cells re-bake: ivy / vines on walls, litter off the carriageway, crashed
# pile-ups, lawn cars, rusted props (vertex colour), boarded front doors; the data loads and validates. Screenshots
# one of each near home; measures the street and the middle of the map (decay on vs hidden).
# Results: tests/_look/decay_result.txt (ends with the failure count); decay_*.png.
# Depends on: tests/look_bench.gd, DecayBuilder (data only), the re-baked cells.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz decay", "decay")
	var db := DecayBuilder.new()
	b.check(db.error == "", "data/art/decay.json validates (%s)" % db.error)
	b.check(DecayMesh.rust_amount(db.data.rust, "car_rusty_truck") == 0.6 and DecayMesh.rust_amount(db.data.rust, "trashbag") < 0.0,
		"rust matches cars and metal props by id, not bags")
	var rng := RandomNumberGenerator.new()
	var ivy := DecayMesh.ivy(rng, db.data.props.ivy_patch)
	var lit := DecayMesh.litter(rng, db.data.props.litter_paper)
	b.check(ivy.get_aabb().position.y >= -0.01 and ivy.get_aabb().size.y > 1.0, "ivy patch stands on y = 0 and climbs (%.1f m)" % ivy.get_aabb().size.y)
	b.check(lit.get_aabb().size.y < 0.3, "litter lies flat (%.2f m tall)" % lit.get_aabb().size.y)
	b.hour(12.5)
	var st: Array = await b.spot("street")
	var found := {}
	for cell: Node in b.streamer.near_loaded.values():
		var holder := cell.get_node_or_null("Clutter")
		if holder == null:
			continue
		for mmi in holder.get_children():
			if not mmi is MultiMeshInstance3D:
				continue
			var nm := str(mmi.name)
			for kind: String in ["ivy_patch", "vine_stub", "litter_paper", "litter_heap", "car_crashed"]:
				if nm.begins_with(kind) and not found.has(kind) and (mmi as MultiMeshInstance3D).multimesh.instance_count > 0:
					found[kind] = (mmi as Node3D).global_transform * (mmi as MultiMeshInstance3D).multimesh.get_instance_transform(0)
			if nm.begins_with("car_") and not found.has("rust"):
				var mesh: Mesh = (mmi as MultiMeshInstance3D).multimesh.mesh
				var cols: Variant = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
				if cols != null:
					found["rust"] = true
	for kind: String in ["ivy_patch", "vine_stub", "litter_paper", "litter_heap"]:
		b.check(found.has(kind), "%s placed near home" % kind)
	b.check(found.has("rust"), "car meshes carry baked rust colours")
	for kind: String in ["ivy_patch", "vine_stub", "litter_heap", "litter_paper", "car_crashed"]:
		if found.has(kind):
			var xf: Transform3D = found[kind]
			var face := xf.basis.z.normalized() if kind.begins_with("ivy") or kind.begins_with("vine") else Vector3(0.6, 0, 0.8)
			await b.shot(kind, xf.origin + face * 6.0 + Vector3.UP * 1.7, xf.origin + Vector3.UP * (1.5 if kind.begins_with("ivy") else 0.2))
	await b.shot("street", st[0], st[1])
	var on: Dictionary = await b.perf("street with decay (high)")
	var hidden := _decay_visible(false)
	var off: Dictionary = await b.perf("street, decay hidden (%d nodes)" % hidden)
	_decay_visible(true)
	b.lines.append("decay cost at the street: GPU %+.2f ms, %+d draw calls" % [float(on.gpu) - float(off.gpu), int(on.dc) - int(off.dc)])
	var mid: Array = await b.spot("mid")
	await b.shot("mid", mid[0], mid[1])
	await b.perf("mid-map with decay (high)")
	b.finish("decay_result.txt")


func _decay_visible(on: bool) -> int:
	var n := 0
	for cell: Node in b.streamer.near_loaded.values():
		var holder := cell.get_node_or_null("Clutter")
		if holder:
			for mmi in holder.get_children():
				var nm := str(mmi.name)
				if nm.begins_with("ivy_") or nm.begins_with("vine_") or nm.begins_with("litter_"):
					(mmi as Node3D).visible = on
					n += 1
	return n
