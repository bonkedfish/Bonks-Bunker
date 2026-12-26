# WallArtLook — D-158 graffiti, survivor marks, warnings, old ads, murals, rust drips (baked decals, group
# "wall_art") and the wall shader's sun-bleached south side / mossy, streaked north side. One bake, both phases in
# one run: "before" = wall_art decals hidden and sun_bleach / north_moss / north_streaks at 0 on every loaded wall
# material; "after" = as baked. Positions come from index.json "wall_art" (first decal of each kind, and the first
# long sunny / shady house wall).
# Checks: every kind placed somewhere; the tier's wall_art_m reached the decals; perf (after) at street / country /
# mid, and the decal count in the loaded cells.
# Results: tests/_look/wall_art_result.txt; wall_art_<kind>_<before|after>.png.
# Depends on: tests/look_bench.gd, the D-158 bake.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const KINDS := ["tag", "mark", "warn", "ad", "mural", "rust", "wall_sunny", "wall_shady"]
const SHADER_KEYS := ["sun_bleach", "north_moss", "north_streaks"]

var b: Node
var _saved := {}  # Material -> {key: value}


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	var ex: Dictionary = DataLoader.load_json("res://world/generated/cells/index.json").get("wall_art", {})
	await b.start("zz wall art", "wall_art")
	b.hour(10.0)
	b.lines.append("examples %s" % JSON.stringify(ex))
	b.check(ex.has("tag") and ex.has("ad") and ex.has("rust"), "graffiti, ads and rust placed")
	for k: String in KINDS:
		if not ex.has(k):
			b.lines.append("no example of %s" % k)
			continue
		var e: Array = ex[k]
		var p := Vector3(e[0], e[1], e[2])
		var out := Vector3(e[3], 0.0, e[4])
		var dist := 7.0 if k in ["mural", "ad", "wall_sunny", "wall_shady"] else 4.0
		var from := p + out * dist + out.cross(Vector3.UP) * dist * 0.3
		from.y = p.y + 0.2
		await b.go(from)
		var view := get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			p + out * 0.4, from, 1))
		if not view.is_empty():
			from = (view.position as Vector3) + (p - from).normalized() * 0.4
		_set_after(false)
		await b.shot("%s_before" % k, from, p)
		_set_after(true)
		await b.shot("%s_after" % k, from, p)
	var fade_ok := true
	for d: Node in get_tree().get_nodes_in_group("wall_art"):
		fade_ok = fade_ok and is_equal_approx((d as Decal).distance_fade_begin, float(Graphics.setting("wall_art_m", 60.0)))
	b.check(fade_ok, "wall art fades from the tier's wall_art_m (%s m)" % str(Graphics.setting("wall_art_m", 60.0)))
	for spot: String in ["street", "country", "mid"]:
		await b.spot(spot)
		await b.perf("%s after (high)" % spot)
		b.lines.append("  wall art decals loaded: %d" % get_tree().get_nodes_in_group("wall_art").size())
	b.finish("wall_art_result.txt")


# Decals on / off and the D-158 shader terms on / off (restored to the baked values) on every loaded wall material.
func _set_after(on: bool) -> void:
	for d: Node in get_tree().get_nodes_in_group("wall_art"):
		(d as Decal).visible = on
	for cell: Node in b.streamer.near_loaded.values():
		for g: Node in cell.find_children("Walls_*", "MeshInstance3D", true, false):
			var m := (g as MeshInstance3D).material_override as ShaderMaterial
			if m == null:
				continue
			if not _saved.has(m):
				var v := {}
				for key: String in SHADER_KEYS:
					v[key] = m.get_shader_parameter(key)
				_saved[m] = v
			for key: String in SHADER_KEYS:
				m.set_shader_parameter(key, _saved[m][key] if on else 0.0)
