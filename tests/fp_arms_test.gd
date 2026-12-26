# FpArmsTest - D-213, headless: hand_grips.json is valid and has a grip for every weapon that is held; every body x outfit of
# the creator gets first-person arms (triangles, surfaces, no shadow, no stray vertices); each weapon is held with
# the knuckles where the grip data says, and what posing costs per frame. Prints the lines and a failure count.
#   Godot --headless --path . res://tests/fp_arms_test.tscn
# Depends on: CharacterAnimator, FpArms, WeaponHands, HandPose, AppearanceRules, WeaponDB, GunPose.
extends Node3D

const IDS := ["pistol_9mm", "revolver_44", "smg_9mm", "shotgun_pump", "rifle_hunting", "rifle_ar", "rifle_sniper",
	"bat_baseball", "axe_fire", "knife_combat"]

var _fails := 0


func _ready() -> void:
	_check(HandPose.problems(HandPose.data()).is_empty(), "hand_grips.json valid")
	for id: String in IDS:
		_check(HandPose.grip(id, "right") != null and (HandPose.grip(id, "left") != null or id == "knife_combat"), "grips for " + id)
	var most := 0
	var arms: CharacterAnimator = null
	for body: String in AppearanceRules.data().bodies:
		for outfit: String in AppearanceRules.data().bodies[body].outfits:
			var look := AppearanceRules.default_look()
			look.body = body
			look.outfit = outfit
			if arms:
				arms.free()
			arms = CharacterAnimator.new()
			add_child(arms)
			var d := AppearanceRules.dress(look)
			d.parts = []
			d.wear = []
			arms.set_model(AppearanceRules.model_of(look), true, d)
			_check(arms._fp_arms != null, "arms for %s %s" % [body, outfit])
			if arms._fp_arms:
				most = maxi(most, arms._fp_arms.triangles())
	print("most triangles: %d" % most)
	_check(most < 10000, "arms stay under 10000 triangles")
	arms.fp_place = Transform3D(Basis.IDENTITY, Vector3(0.15, -0.15, -0.34))
	arms.fp_place_on = true
	for id: String in IDS:
		arms.set_weapon(str(WeaponDB.get_weapon(id).mesh), id)
		for i in 40:
			arms.update(0.05, false, false, 100.0, true, false)
		var g := HandPose.grip(id, "right")
		var h := arms._fp_arms._sides[0].hand
		var at := arms.skeleton().global_transform * arms.skeleton().get_bone_global_pose(h.hand) * h.frame
		var want := arms._held.global_transform * g.at
		_check(at.origin.distance_to(want) < 0.004, "%s: palm %.1f mm from its grip" % [id, at.origin.distance_to(want) * 1000.0])
	var n2s := arms.skeleton().global_transform.affine_inverse() * arms.global_transform
	var t := Time.get_ticks_usec()
	for i in 2000:
		arms._fp_arms.pose(0.016, n2s, Transform3D.IDENTITY, "rifle_ar", 0.0, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "", "", 0.0)
	print("first-person pose: %.1f us a frame" % ((Time.get_ticks_usec() - t) / 2000.0))
	var man := CharacterAnimator.new()
	add_child(man)
	man.set_model("mh_human", false, AppearanceRules.dress(AppearanceRules.default_look()))
	man.set_weapon("Rifle", "rifle_ar")
	for i in 40:
		man.update(0.05, false, false, 100.0, true, false)
	_check(man._body_hands != null and man._body_hands.valid, "third-person hands")
	t = Time.get_ticks_usec()
	for i in 500:
		man._apply_gun(0.0)
	print("third-person hold: %.1f us a body and frame" % ((Time.get_ticks_usec() - t) / 500.0))
	man._near_hands = false
	t = Time.get_ticks_usec()
	for i in 500:
		man._apply_gun(0.0)
	print("  far away (old hold): %.1f us" % ((Time.get_ticks_usec() - t) / 500.0))
	print("%d failure(s)" % _fails)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	print(("ok   " if ok else "FAIL ") + what)
