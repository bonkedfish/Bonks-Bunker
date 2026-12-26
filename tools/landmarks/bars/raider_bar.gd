# RaiderBar - D-218 builds one of the four raider bars (bars of data/landmarks/downtown_bars.json that have "rooms"): solid shell (shell.gd), what you see of
# it (shell.gd, ceilings.gd, front.gd), the street camp (camp.gd), the bar's own idea (<id>.gd in this folder), then loot, lights, signs and spawn markers
# as before (bar_building.gd). Meshes: one per material and zone (street, ground floor, second floor). Depends on: all of these, bar_materials.gd.
extends RefCounted

const DIR := "res://tools/landmarks/bars/"
const B := preload("res://tools/landmarks/bar_building.gd")
const Mats := preload("res://tools/landmarks/bars/bar_materials.gd")
const Shell := preload("res://tools/landmarks/bars/shell.gd")
const Front := preload("res://tools/landmarks/bars/front.gd")
const Camp := preload("res://tools/landmarks/bars/camp.gd")
const LAYER := {"g": 14, "s": 15}  # render layers of the two storeys
const FAR := {"out": 600.0, "g": 70.0, "s": 60.0}


static func build(k: LandmarkKit, id: String, d: Dictionary, rng: RandomNumberGenerator) -> void:
	var r := BarMesh.new()
	r.k = k
	r.rng = rng
	r.props = PropStream.new()
	r.props.name = "Props"
	var defs := Mats.defs()
	for m: String in defs:
		if str(defs[m].kind) == "worn":
			r.edge_mats[m] = true
	var p := Shell.plan(d)
	Shell.solids(k, d, p)
	Shell.rooms(r, d, p)
	Front.build(r, d, p)
	var names: Array = d.get("annex_names", []).duplicate()
	for an: Array in d.get("annex", []):
		Front.annex(r, an, d.front_look, names)
	for f: Dictionary in d.get("outdoor", []):
		Camp.add(r, f)
	r.plain()
	r.zone = "g"
	(load(DIR + id + ".gd") as GDScript).build(r, d, p)
	r.plain()
	assert(r._stack.is_empty())
	var second: float = B.level_y(str(d.second))
	var mats := Mats.make({"out": [0.0, B.ROOF + 0.9], "g": [B.GROUND, B.CEIL], "s": [second, Shell.ceil_of(str(d.second))]})
	var opts := {}
	for mz: String in r.sts:
		var zone := mz.get_slice("_", mz.get_slice_count("_") - 1)
		var df: Dictionary = defs.get(mz.trim_suffix("_" + zone), {})
		opts[mz] = {"visible_m": minf(FAR[zone], float(df.get("visible_m", 9999.0)) * (3.0 if zone == "out" else 1.0)), "shadows": bool(df.get("shadows", true))}
	var n := r.finish(k.root, mats, opts)
	for zone: String in LAYER:  # lamps light their own storey only: no shadows needed to keep them from shining through the floor
		for mi in k.root.find_children("Mesh_*_" + zone, "MeshInstance3D", false, false):
			(mi as MeshInstance3D).layers = 1 << (int(LAYER[zone]) - 1)
	k.root.add_child(r.props)
	print("%s: %d meshes, %d triangles, %d bulbs, %d models" % [id, n, r.tris, r.bulb_n, r.props.props.size()])
