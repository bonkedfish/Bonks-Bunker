# PoseDump - writes the poses the clothes are fitted in and checked against (tools/characters/fit_outfits.py): for the
# four MakeHuman bodies, each bone's movement from its rest pose (3x4 rows, skeleton space, metres) in the game's own
# idle, walk, run, aim, throw, crouch. Re-run after the idle / stance changes, then re-run fit_outfits.py.
# Run: Godot --headless --path . res://tools/characters/pose_dump.tscn -> tools/characters/poses.json
# Depends on: AppearanceRules, CharacterAnimator.
extends Node3D

const OUT := "res://tools/characters/poses.json"
const POSES := {"idle": ["", 20], "walk_a": ["walk", 5], "walk_b": ["walk", 15], "run_a": ["run", 4],
	"run_b": ["run", 11], "aim": ["aim", 40], "throw": ["throw", 5], "crouch": ["crouch", 20]}


func _ready() -> void:
	var out := {}
	for body: String in AppearanceRules.data().bodies:
		out[body] = {}
		for pose: String in POSES:
			var look := AppearanceRules.sanitize({"body": body, "outfit": "casual"})
			var a := CharacterAnimator.new()
			add_child(a)
			a.set_model(AppearanceRules.model_of(look), false, AppearanceRules.dress(look))
			var kind := str(POSES[pose][0])
			if kind in ["walk", "run"]:
				a.loco_key = kind
			if kind == "aim":
				a.set_weapon("Rifle", "rifle_ar")
			for i in int(POSES[pose][1]):
				if kind == "throw":
					a.pose_throw("backhand", "disc_driver", 0.35)
				a.update(1.0 / 20.0, false, false, 100.0, kind == "aim", kind == "crouch")
				await get_tree().process_frame
			var sk := a.skeleton()
			var unit := 0.1 if sk.get_bone_global_rest(ArmIK.bone(sk, "Head")).origin.length() > 5.0 else 1.0
			var bones := {}
			for b in sk.get_bone_count():
				var t := sk.get_bone_global_pose(b) * sk.get_bone_global_rest(b).affine_inverse()
				var m := []
				for r in 3:
					m.append([t.basis.x[r], t.basis.y[r], t.basis.z[r], t.origin[r] * unit])
				bones[str(sk.get_bone_name(b)).to_lower()] = m
			out[body][pose] = bones
			a.free()
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("poses written: ", OUT)
	get_tree().quit()
