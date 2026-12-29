# BikeLineup - D-223: all motorcycles parked in one picture (tests/bike_showroom's stage). User args: --out=<file>, --size=<w>x<h>, --seed=<text>, --scheme=<n>, --only=<ids>.
# Depends on: BikeRules, ParkedBike, tests/bike_showroom.gd.
extends Node3D

const Room := preload("res://tests/bike_showroom.gd")


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var wh := str(args.get("size", "1800x760")).split("x")
	get_window().size = Vector2i(int(wh[0]), int(wh[1]))
	Room.stage(self)
	var ids: Array = Array(str(args.only).split(",")) if args.has("only") else BikeRules.data().bikes.keys()
	var x := -(ids.size() - 1) * 0.5 * 1.45
	for i in ids.size():
		var pb := ParkedBike.new()
		pb.setup("%s%d" % [args.get("seed", "c"), i], ids[i], int(args.get("scheme", 0)), 5.0, args.has("tipped"), 120.0)
		add_child(pb)
		pb.position = Vector3(x + i * 1.45, 0, 0)
		pb.rotation.y = 0.75
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(1.2, 1.75, -9.4)
	cam.look_at(Vector3(0, 0.45, 0))
	cam.fov = float(args.get("fov", 27.0))
	cam.make_current()
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(args.get("out", "res://tests/_look/bike_lineup.png")))
	get_tree().quit()
