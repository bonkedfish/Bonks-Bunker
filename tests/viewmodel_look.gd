# ViewmodelLook - D-199 first-person gun shots: every gun at the hip and aimed down sights through the player's own
# camera (not the bench camera), standing still and walking; checks that aimed, the sight line (top of the gun
# along its length) sits on the screen centre and that the hip gun stays in the lower right part of the screen.
# Results: tests/_look/viewmodel_look_result.txt, shots viewmodel_look_<gun>_<hip|ads|walk>.png.
# Depends on: tests/look_bench.gd, Player (camera, viewmodel, weapons, show_held_weapon), WeaponDB.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const GUNS := ["pistol_9mm", "revolver_44", "smg_9mm", "shotgun_pump", "rifle_hunting", "rifle_ar"]

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz viewmodel look", "viewmodel_look")
	b.hour(15.0)
	await get_tree().create_timer(2.0).timeout
	var me: Node = b.me
	await b.go(Vector3(1972.0, 150.0, -1600.0))  # outdoors downtown, by the futsal cage
	await b.go(Vector3(1972.0, b.ground_y(Vector3(1972.0, 0.0, -1600.0)) + 1.0, -1600.0))
	me.yaw = 0.0
	me.rotation.y = 0.0
	me.pitch = 0.0
	me.head.rotation.x = 0.0
	var cam: Camera3D = me.camera
	cam.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for id: String in GUNS:
		var w: Dictionary = WeaponDB.get_weapon(id).duplicate()
		w["id"] = id
		me.weapons._defs[0] = w
		me.selected_slot = 0
		me.show_held_weapon()
		await get_tree().create_timer(1.6).timeout
		await _shot("%s_hip" % id)
		var hip: Vector2 = _sight_screen(me)
		b.check(hip.x > 0.5 and hip.y > 0.55, "%s at the hip sits low right (sight at %.2f, %.2f of the screen)" % [id, hip.x, hip.y])
		Input.action_press("aim")
		await get_tree().create_timer(0.9).timeout
		await _shot("%s_ads" % id)
		var ads: Vector2 = _sight_screen(me)
		b.check(not me.viewmodel.visible or (absf(ads.x - 0.5) < 0.02 and absf(ads.y - 0.5) < 0.03),
			"%s aimed: sight line on the centre (%.3f, %.3f), fov %.1f%s" % [id, ads.x, ads.y, cam.fov, "" if me.viewmodel.visible else " (scope: gun hidden)"])
		Input.action_release("aim")
		await get_tree().create_timer(0.6).timeout
	Input.action_press("move_forward")
	await get_tree().create_timer(1.0).timeout
	await _shot("rifle_ar_walk")
	Input.action_release("move_forward")
	await b.perf("first person")
	b.finish("viewmodel_look_result.txt")


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/viewmodel_look_%s.png" % n))
	b.lines.append("shot viewmodel_look_%s.png" % n)


# Where the middle of the gun's top edge (where the sights are) lands on screen, 0..1; (-1, -1) with no gun.
func _sight_screen(me: Node) -> Vector2:
	var vm: Node = me.viewmodel
	var p: Vector3 = vm.sight_point() if vm.has_method("sight_point") else Vector3.INF
	if p == Vector3.INF:
		return Vector2(-1, -1)
	var s: Vector2 = me.camera.unproject_position(p) / get_viewport().get_visible_rect().size
	return s
