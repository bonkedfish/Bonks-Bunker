# BikeLook - D-204 how a rider sits on each bike: on Cope Stadium's field the local player is put on all five bikes
# in turn (stopped, then leaned in a turn) and shot from the side and from behind-left; logs the pose error (hands to
# grips, feet to pegs), the hip height against the seat top and whether the legs go through the bike.
# Shots tests/_look/bike_look_<model>_side.png / _rear.png / _lean.png. Results: tests/_look/bike_look_result.txt.
# Depends on: tests/look_bench.gd, BikeDirector, BikeRider, CharacterAnimator (ride_error, skeleton).
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz bike look", "bike_look")
	b.hour(13.0)
	var me: Node = b.me
	me.health.damage_mult = 0.0
	var lm := get_tree().root.find_child("cope_stadium", true, false) as Node3D
	var xf: Transform3D = lm.global_transform
	await b.go(xf * Vector3(3, 1.0, -56))
	var dir := get_tree().get_first_node_in_group("bike_director")
	var only := OS.get_environment("BIKE_LOOK_ONLY")
	var heading := xf.basis.get_euler().y + PI
	for m: String in BikeRules.data().bikes:
		if only != "" and m != only:
			continue
		var start := xf * Vector3(0, 0.15, -54)
		var id: String = dir.host_spawn_test(m, 0, 5.0, start, heading)
		await get_tree().process_frame
		var pb := dir.get_node_or_null("B_" + id)
		me.global_position = start + Vector3(0, 0.3, 0)
		pb.request_use(0)
		await get_tree().create_timer(1.5).timeout
		var bike: Node = me.get_node("Bike")
		if not bike.mounted:
			b.check(false, "%s: could not mount" % m)
			continue
		var fwd := Vector3(sin(heading), 0, cos(heading)) * -1.0
		var side := Vector3(cos(heading), 0, -sin(heading))
		var p: Vector3 = me.global_position
		b.lines.append("%s: %s" % [m, _measure(me, bike)])
		b.check(float(me.body.ride_error) < 0.08, "%s: hands on grips + feet on pegs (worst %.3f m)" % [m, me.body.ride_error])
		await _shot(m + "_side", p + side * 2.6 + Vector3.UP * 0.9, p + Vector3.UP * 0.75)
		await _shot(m + "_rear", p - fwd * 2.4 - side * 1.2 + Vector3.UP * 1.4, p + Vector3.UP * 0.8)
		bike._s.lean = deg_to_rad(28.0)  # a held lean (stopped bikes stand up again, so set it each frame for the shot)
		for i in 20:
			bike._s.lean = deg_to_rad(28.0)
			await get_tree().process_frame
		bike._s.lean = deg_to_rad(28.0)
		await _shot(m + "_lean", p - fwd * 3.2 - side * 0.8 + Vector3.UP * 1.1, p + Vector3.UP * 0.8)
		bike._s.lean = 0.0
		bike.host_dismount(false)
		await get_tree().create_timer(0.8).timeout
		for c in dir.get_children():
			if c is ParkedBike:
				c.queue_free()
		await get_tree().create_timer(0.3).timeout
	b.finish("bike_look_result.txt")


# Hip height over the seat top, and how far the knees / feet sit inside the bike's width.
func _measure(me: Node, bike: Node) -> String:
	var body: CharacterAnimator = me.body
	var sk: Skeleton3D = body._skeleton
	if sk == null:
		return "no skeleton"
	var names := ["Hips", "hips", "pelvis", "Pelvis", "mixamorig:Hips", "root"]
	var hip := -1
	for n: String in names:
		hip = sk.find_bone(n)
		if hip >= 0:
			break
	var bxf: Transform3D = bike._pivot.global_transform
	var seat_h := float(bike._b.shape.seat_h)
	var out := "ride_error %.3f" % float(body.ride_error)
	if hip >= 0:
		var hp := bxf.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(hip).origin)
		out += ", hips %.2f m up (seat %.2f), %.2f m along" % [hp.y, seat_h, hp.z]
	var knees: PackedStringArray = []
	for i in sk.get_bone_count():
		var bn := sk.get_bone_name(i).to_lower()
		if bn.contains("knee") or bn.contains("calf") or bn.contains("shin") or bn.ends_with("leg") and not bn.contains("up"):
			var kp := bxf.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(i).origin)
			knees.append("%s x%.2f y%.2f z%.2f" % [sk.get_bone_name(i), kp.x, kp.y, kp.z])
	return out + "; " + ", ".join(knees.slice(0, 4))


func _shot(file: String, from: Vector3, to: Vector3) -> void:
	for g: String in ["zombies", "corpses", "ragdolls"]:  # wanderers (and what's left of them) in the shot
		for z in get_tree().get_nodes_in_group(g):
			if z is Node3D:
				(z as Node3D).visible = false
	b.cam.make_current()
	b.cam.global_position = from
	b.cam.look_at(to)
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/bike_look_%s.png" % file))
	b.lines.append("shot bike_look_%s.png" % file)
