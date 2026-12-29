# BikeRiderLook - D-223: a body riding each motorcycle, without the game: BikeModel + BikeSeat + CharacterAnimator fed with made-up numbers. Pictures and measures (hands on
# the grips, feet on pegs or the ground). User args: --bikes=, --who=<model id>, --act=<ride,lean,stop,brake,shift,back,mount0.4,off,fp,fpturn>, --views=<side,front34,...>, --out=<dir>, --size=
# Prints one line per picture and "N failure(s)" (worst reach over 3 cm). Depends on: BikeModel, BikeSeat, CharacterAnimator, tests/bike_showroom.gd.
extends Node3D

const Room := preload("res://tests/bike_showroom.gd")
const VIEWS := {"side": [4.2, 0.95, 0.0, 0.0, 0.85, 0.0, 30.0], "left": [-4.2, 0.95, 0.0, 0.0, 0.85, 0.0, 30.0], "front34": [2.6, 1.35, -3.0, 0.0, 0.85, 0.0, 32.0],
	"rear34": [-2.6, 1.6, 3.2, 0.0, 0.85, 0.0, 32.0], "front": [0.2, 1.1, -4.2, 0.0, 0.85, 0.0, 30.0], "hands": [0.75, 1.55, -0.95, 0.12, 1.05, -0.25, 38.0], "hand_l": [-0.95, 1.45, -0.75, -0.28, 1.05, -0.22, 34.0],
	"foot_l": [-1.3, 0.55, -0.5, -0.15, 0.38, 0.0, 34.0], "foot_r": [1.3, 0.55, -0.5, 0.15, 0.38, 0.0, 34.0]}
var _args := {}
var _fails := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var wh := str(_args.get("size", "900x640")).split("x")
	get_window().size = Vector2i(int(wh[0]), int(wh[1]))
	Room.stage(self)
	var cam := Camera3D.new()
	cam.near = 0.04
	add_child(cam)
	cam.make_current()
	var t := BikeRules.tuning()
	for id: String in (Array(str(_args.bikes).split(",")) if _args.has("bikes") else BikeRules.data().bikes.keys()):
		var b := BikeRules.bike(id)
		for act: String in str(_args.get("act", "ride")).split(","):
			var pivot := Node3D.new()
			add_child(pivot)
			var look := BikeModel.new()
			pivot.add_child(look)
			look.setup(id, 0, "c1_1")
			var seat := BikeSeat.new()
			seat.setup(look, b, t)
			var body := CharacterAnimator.new()
			add_child(body)
			body.set_model(str(_args.get("who", "survivor_sam")))
			body.on_bike = true
			body.ride_pose = seat.pose
			var fp := act.begins_with("fp")
			body.hide_head = fp
			seat.first_person = fp
			await _play(act, id, b, t, pivot, look, seat, body)
			var views: PackedStringArray = PackedStringArray(["fp"]) if fp else str(_args.get("views", "side")).split(",")
			for v in views:
				if v == "fp":
					cam.global_transform = body.global_transform * Transform3D(Basis(Vector3.RIGHT, float(_args.get("down", -0.42))), seat.pose.eye)
					cam.fov = 75.0
				else:
					var c: Array = VIEWS[v]
					cam.position = Vector3(c[0], c[1], c[2])
					cam.look_at(Vector3(c[3], c[4], c[5]))
					cam.fov = c[6]
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%s_%s.png" % [_args.get("out", "res://tests/_look"), id, act.replace(".", ""), v])
			var bad: bool = body.ride_error > 0.03 and not act.begins_with("mount") and act != "off"
			_fails += int(bad)
			print("%s %s: worst reach %.3f m%s, hips %s" % [id, act, body.ride_error, "  FAIL" if bad else "", seat.pose.hip.snapped(Vector3.ONE * 0.01)])
			pivot.queue_free()
			body.queue_free()
			await get_tree().process_frame
	print("%d failure(s)" % _fails)
	get_tree().quit()


func _play(act: String, _id: String, b: Dictionary, t: Dictionary, pivot: Node3D, look: BikeModel, seat: BikeSeat, body: CharacterAnimator) -> void:
	var v := 16.0
	var lean := 0.0
	var yaw := 0.0
	var work := 0.35
	var clutch := 1.0
	var accel := 1.0
	seat.on = 1.0
	seat.down = 0.0
	match act.split("0")[0].split("1")[0]:
		"lean", "fpturn":
			lean = deg_to_rad(float(b.lean_deg) * 0.8)
			yaw = -0.9
		"stop":
			v = 0.0
			work = 0.0
			clutch = 0.0
			seat.down = 1.0
		"brake":
			work = -1.0
			accel = -8.0
			clutch = 0.0
		"back":
			v = -1.0
			work = 0.0
			seat.down = 1.0
		"mount", "off":
			v = 0.0
			work = 0.0
			seat.down = 1.0
			seat.on = float(act.trim_prefix("mount")) if act.begins_with("mount") else 0.0
	for i in 60:
		if act == "shift" and i == 52:
			seat.shifted(true)
		var stand := 1.0 - smoothstep(0.70, 0.98, seat.on)
		pivot.transform = Transform3D(Basis(Vector3.BACK, -(lean + lerpf(seat.lean_extra, -look.stand_lean(), stand))), Vector3.ZERO)
		look.pose(0.03 if act == "brake" else 0.0, 0.0, lerpf(BikeRules.bar_angle(v, yaw, 0.0, float(b.shape.wheelbase)) if act != "stop" else 0.0, -BikeModel.STEER_PARK, stand))
		look.stand(stand)
		look.levers(1.0 - clutch, maxf(-work, 0.0))
		look.gauges(absf(v) * 3.6, 4200.0)
		look.lamps(true, work < 0.0)
		seat.update(1.0 / 60.0, v, lean, yaw, accel, 0.0, work, clutch, Vector2.ZERO, look.steer_xf(), pivot.transform * look.frame.transform)
		body.transform = pivot.transform * look.frame.transform
		body.update(1.0 / 60.0, false, false, 100.0, false, false)
	await get_tree().process_frame
