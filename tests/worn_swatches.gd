# WornSwatches - D-218: builds world/landmarks/_worn_swatches.scn, a wall of every look in data/art/worn_materials.json (panel, box, post) for judging the
# library by eye with tests/place_look.tscn. Not part of the game. Depends on: LandmarkKit, WornMaterials.
extends Node


func _ready() -> void:
	var looks: Dictionary = WornMaterials.data().looks
	var col := {"wood": [0.42, 0.26, 0.15], "wood_panel": [0.45, 0.50, 0.42], "wood_painted": [0.28, 0.42, 0.42], "strip_floor": [0.55, 0.36, 0.20], "gym_floor": [0.68, 0.46, 0.25],
		"brick_painted": [0.72, 0.68, 0.58], "carpet": [0.35, 0.12, 0.12], "rug": [0.2, 0.3, 0.5], "fabric": [0.45, 0.22, 0.12], "leather": [0.45, 0.06, 0.06], "brass": [0.75, 0.6, 0.2], "chalkboard": [0.12, 0.22, 0.17],
		"locker": [0.15, 0.25, 0.45], "paint_metal": [0.55, 0.12, 0.1], "steel": [0.5, 0.5, 0.52], "chrome": [0.7, 0.7, 0.72], "felt": [0.05, 0.3, 0.12], "rubber": [0.07, 0.07, 0.07], "rust": [0.42, 0.22, 0.12], "osb": [0.70, 0.55, 0.33],
		"lino": [0.62, 0.60, 0.52], "cork": [0.55, 0.4, 0.25], "plastic": [0.85, 0.35, 0.1], "wallpaper": [0.45, 0.5, 0.4], "canvas": [0.45, 0.48, 0.32], "turf": [0.3, 0.42, 0.2], "soil": [0.25, 0.18, 0.12], "plain_dark": [0.1, 0.1, 0.12]}
	var defs := {"glass": {"color": [0.16, 0.2, 0.22], "alpha": 0.55, "worn": "glass"}}
	for l: String in looks:
		var c: Array = col.get(l, [0.72, 0.69, 0.62])
		defs[l] = {"worn": l, "color": [1, 1, 1] if bool(looks[l].get("tint", false)) else c, "metallic": 0.9 if l in ["brass", "steel", "chrome"] else 0.0, "roughness": 0.35 if l in ["brass", "chrome"] else 0.6}
	defs["checker"] = {"worn": "lino", "color": [0.75, 0.7, 0.6], "color_b": [0.12, 0.11, 0.11], "checker_m": 0.305}
	var k := LandmarkKit.new("Swatches", defs)
	var ids := defs.keys()
	var per := 14
	for i in ids.size():
		var x := (i % per) * 1.7
		var z := -floorf(i / float(per)) * 6.0
		k.box(Vector3(x, 1.2, z - 1.0), Vector3(1.6, 2.4, 0.1), ids[i], 0.0, false)
		k.box(Vector3(x - 0.3, 0.35, z - 0.45), Vector3(0.7, 0.7, 0.5), ids[i], 0.25, false)
		k.block(Vector3(x - 0.8, -0.02, z - 1.0), Vector3(x + 0.8, 0.0, z + 1.4), ids[i], false)
		k.cylinder(Vector3(x + 0.5, 0, z - 0.5), 0.09, 1.0, ids[i], 14)
		var lb := Label3D.new()
		lb.text = ids[i]
		lb.pixel_size = 0.003
		lb.font_size = 48
		lb.position = Vector3(x, 2.52, z - 0.9)
		k.root.add_child(lb)
	for z in 4:
		for x in 4:
			var o := OmniLight3D.new()
			o.position = Vector3(2.5 + x * 6.0, 2.8, -z * 6.0 + 1.6)
			o.omni_range = 7.0
			o.light_energy = 1.6
			o.light_color = Color(1.0, 0.85, 0.65)
			k.root.add_child(o)
	print(k.save("res://world/landmarks/_worn_swatches.scn"))
	get_tree().quit()
