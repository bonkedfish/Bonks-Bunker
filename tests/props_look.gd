# PropsLook - D-189 interior props (PropStream builds them near the camera): a shot and a perf line inside each furnished landmark (real Poly Haven models in
# place of the old furniture boxes, plus the scattered decor), counting the prop nodes each holds. Results:
# tests/_look/props_look_result.txt; shots props_look_<landmark>.png.
# Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const SITES := ["big_apple", "brix", "kenwood"]

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz props look", "props_look")
	b.hour(14.0)
	for s: String in SITES:
		var lm := get_tree().root.find_child(s, true, false) as Node3D
		if lm == null:
			b.lines.append("%s: not found" % s)
			continue
		_progress("going to " + s)
		await b.go(lm.global_transform * Vector3(0, 0.2, 0))
		await get_tree().create_timer(3.0).timeout
		var v: Array = b._room_view(lm)
		b.look(v[0], v[1])
		await get_tree().create_timer(4.0).timeout  # PropStream loads and builds the models near the camera
		await b.shot(s, v[0], v[1], 2.0)
		await b.perf(s)
		var planned := 0
		var live := 0
		for n in lm.find_children("*", "Node3D", true, false):
			if not n is PropStream:
				continue
			planned += (n as PropStream).props.size()
			live += (n as PropStream).live_count()
		var streams: Array = lm.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is PropStream)
		for n: Node3D in streams:
			n.visible = false
		await b.perf(s + " without the models")
		for n: Node3D in streams:
			n.visible = true
		var meshes := lm.find_children("*", "MeshInstance3D", true, false).size()
		b.lines.append("%s: %d models planned, %d built, %d mesh nodes in all" % [s, planned, live, meshes])
		if s == "bonk_house":  # furniture boxes still drawn: named bodies whose box mesh is visible and under 2.2 m
			var left := PackedStringArray()
			for c: Node in lm.get_children():
				var mi := c.get_node_or_null("Mesh") as MeshInstance3D
				if c is StaticBody3D and mi and mi.visible and mi.mesh and mi.mesh.get_aabb().size.y < 2.2:
					left.append(str(c.name))
			b.lines.append("bonk_house boxes still drawn: " + ", ".join(left))
			var names := PackedStringArray()
			for n: Node in streams:
				for p: Array in (n as PropStream).props:
					names.append(str(p[0]).get_file() + "@" + str(((p[1] as Transform3D).origin).snapped(Vector3.ONE * 0.1)))
			b.lines.append("bonk_house models: " + ", ".join(names))
			for nm in ["KitchenIsland_99", "Counter_100", "Couch_101", "Desk_104"]:
				var c := lm.get_node_or_null(nm)
				var mi := c.get_node_or_null("Mesh") as MeshInstance3D if c else null
				var at := (c as Node3D).global_position if c is Node3D else Vector3.ZERO
				b.lines.append("  %s: node %s, mesh %s visible %s, at %s, children %s" % [nm, c != null, mi != null, mi.visible if mi else "-", at, c.get_children().map(func(x: Node) -> String: return str(x.name)) if c else []])
		_progress("")
	b.finish("props_look_result.txt")


func _progress(extra: String) -> void:
	var f := FileAccess.open("res://tests/_look/props_look_progress.txt", FileAccess.WRITE)
	f.store_string("\n".join(b.lines) + ("\n" + extra if extra != "" else ""))
	f.close()
