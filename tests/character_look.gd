# CharacterLook — D-146 characters and weapons: two survivors (a Mixamo rig and a kit rig) holding a rifle, front /
# back / side, before (no kit, no wear) / after (player_gear "body" + WeaponWear); first person with the pistol and
# the rifle, before (plain arms, no wear) / after (sleeve cuffs, wraps, wear). Zombie variety / wounds / grime and
# the pooled blood are D-139 (zombie_look_d139) - not redone here. Perf in first person before / after, then the
# street, an interior and the middle of the map. Results: tests/_look/character_result.txt; character_*.png.
# Depends on: tests/look_bench.gd, CharacterAnimator, WeaponWear, Viewmodel.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const MODELS := ["mx_hunter", "survivor_matt"]

var b: Node
var bodies: Array[CharacterAnimator] = []


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz characters", "character")
	b.hour(11.0)
	var st: Array = await b.spot("street")
	var fwd: Vector3 = (st[1] - st[0]).normalized()
	var side := fwd.cross(Vector3.UP).normalized()
	var base: Vector3 = st[0] + fwd * 4.0 + Vector3.DOWN * 1.7
	var kit: Array = DataLoader.load_json("res://data/art/player_gear.json").body
	for pass_i in 2:
		var after := pass_i == 1
		for i in MODELS.size():
			var c := CharacterAnimator.new()
			add_child(c)
			c.set_model(MODELS[i], false, {"extra_gear": kit} if after else {})
			var at := base + side * (float(i) - 0.5) * 1.6
			c.global_position = Vector3(at.x, b.ground_y(at), at.z)
			c.rotation.y = atan2(fwd.x, fwd.z)  # facing the camera
			c.set_weapon("Rifle", "rifle_ar")
			bodies.append(c)
		await get_tree().create_timer(1.5).timeout
		if not after:
			for c in bodies:
				if c._held:
					c._held.material_overlay = null
		var tag := "after" if after else "before"
		var mid_pt := base + Vector3.UP * 1.1
		await b.shot("front_" + tag, mid_pt - fwd * 3.2 + Vector3.UP * 0.3, mid_pt)
		await b.shot("back_" + tag, mid_pt + fwd * 3.2 + Vector3.UP * 0.3, mid_pt)
		await b.shot("side_" + tag, mid_pt + side * 3.2 + Vector3.UP * 0.2, mid_pt)
		await b.shot("gun_" + tag, mid_pt - fwd * 1.0 + side * 0.4 + Vector3.UP * 0.2, mid_pt + side * -0.4 + Vector3.UP * 0.1)
		var gear := 0
		for c in bodies:
			for n in c.find_children("*", "MeshInstance3D", true, false):
				if n.has_meta("gear"):
					gear += 1
		b.lines.append("%s: %d gear pieces on %d bodies" % [tag, gear, bodies.size()])
		if after:
			b.check(gear >= 8, "both rigs wear the kit (%d pieces)" % gear)
			b.check(bodies[0]._held != null and bodies[0]._held.material_overlay != null, "the held rifle has the wear overlay")
		for c in bodies:
			c.queue_free()
		bodies.clear()

	var me: Node = b.me
	var vm: Node = me.viewmodel
	me.camera.make_current()
	me.global_position = st[0] + Vector3.DOWN * 1.7
	me.rotation.y = atan2(-fwd.x, -fwd.z)
	await get_tree().create_timer(1.0).timeout
	var fp_id: String = str(CharacterAnimator.model_def(me._model_id()).get("fp_model", me._model_id()))
	for w: Array in [["Pistol", "pistol_9mm"], ["Rifle", "rifle_ar"]]:
		vm.arms.set_model(fp_id, true)
		vm.show_weapon(w[0], true, w[1])
		await get_tree().create_timer(1.5).timeout
		if vm.arms._held:
			vm.arms._held.material_overlay = null
		await _fp_shot("fp_%s_before" % w[1])
		var f0: Dictionary = await b.perf("first person %s before (high)" % w[1])
		vm.set_arms_model(me._model_id())
		vm.show_weapon(w[0], true, w[1])
		await get_tree().create_timer(1.5).timeout
		await _fp_shot("fp_%s_after" % w[1])
		var f1: Dictionary = await b.perf("first person %s after (high)" % w[1])
		b.lines.append("fp %s cost: GPU %+.2f ms, %+d draw calls" % [w[1], float(f1.gpu) - float(f0.gpu), int(f1.dc) - int(f0.dc)])
		b.check(float(f1.gpu) - float(f0.gpu) < 1.0, "first-person kit + wear under 1 ms (%s)" % w[1])
	b.cam.make_current()
	var room: Array = await b.spot("interior")
	await b.perf("interior (high)")
	var mid: Array = await b.spot("mid")
	await b.perf("mid-map (high)")
	b.finish("character_result.txt")


func _fp_shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/character_%s.png" % shot_name))
	b.lines.append("shot character_%s.png" % shot_name)


func _process(delta: float) -> void:
	for c in bodies:
		if is_instance_valid(c):
			c.update(delta, false, false, 100.0, true)
