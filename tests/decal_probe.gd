# DecalProbe — D-141 debugging helper: why are the baked map decals so faint? Puts fresh Decals (tire / oil /
# bullet textures) on the road at the street spot and screenshots them next to the nearest baked one, logging the
# baked decal's properties. Results: tests/_look/decal_probe.txt, decal_probe_*.png. Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz decalprobe", "probe")
	b.hour(11.0)
	var st: Array = await b.spot("street")
	var g := Vector3(st[0].x, b.ground_y(st[0]), st[0].z)
	var fwd: Vector3 = (st[1] - st[0]).normalized()
	var i := 0
	for t in ["tire_marks", "oil_stain", "bullet_hole", "scorch"]:
		var d := Decal.new()
		d.texture_albedo = load("res://assets/textures/decals/%s.png" % t)
		d.size = Vector3(3.0, 1.0, 1.5)
		add_child(d)
		d.global_position = g + fwd * (5.0 + i * 3.5)
		i += 1
	for t in ["tire_marks", "oil_stain", "bullet_hole", "scorch"]:
		var tex := load("res://assets/textures/decals/%s.png" % t) as Texture2D
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		var sum := 0.0
		var mx := 0.0
		for y in range(0, img.get_height(), 4):
			for x in range(0, img.get_width(), 4):
				var a := img.get_pixel(x, y).a
				sum += a
				mx = maxf(mx, a)
		b.lines.append("%s: %dx%d format %d, mean alpha %.3f, max %.3f" % [t, img.get_width(), img.get_height(), img.get_format(), sum / ((img.get_height() / 4) * (img.get_width() / 4)), mx])
	var baked: Decal = null
	for n in get_tree().get_nodes_in_group("map_decals"):
		if baked == null or (n as Node3D).global_position.distance_to(g) < baked.global_position.distance_to(g):
			baked = n
	b.lines.append("road ground y %.3f" % g.y)
	if baked:
		b.lines.append("baked %s: visible %s, size %s, pos %s, modulate %s, fade %s/%s, albedo_mix %s, upper %s lower %s, cull %d, tex %s, ground_y there %.3f"
			% [baked.name, baked.visible, baked.size, baked.global_position, baked.modulate, baked.distance_fade_begin, baked.distance_fade_length,
			baked.albedo_mix, baked.upper_fade, baked.lower_fade, baked.cull_mask, baked.texture_albedo, b.ground_y(baked.global_position)])
		var c := Decal.new()
		c.texture_albedo = baked.texture_albedo
		c.size = baked.size
		add_child(c)
		c.global_transform = baked.global_transform
		c.position.x += 2.0
	await b.shot("fresh", g + Vector3.UP * 3.0 - fwd * 1.0, g + fwd * 9.0)
	await b.shot("fresh_top", g + fwd * 6.0 + Vector3.UP * 6.0 + fwd.cross(Vector3.UP) * 0.3, g + fwd * 10.0)
	if baked:
		await b.shot("baked", baked.global_position + Vector3(2.5, 2.8, 2.5), baked.global_position + Vector3(1.0, 0, 0))
	b.finish("decal_probe.txt")
