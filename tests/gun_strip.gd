# GunStrip - D-213 first-person strips for judging gun parts, kicks and reloads: the real Viewmodel under a camera at
# eye height in the studio room; steps its clock by hand and tiles the wanted moments into one picture.
# Job (tests/studio.gd): {"strips": [{"name", "id", "do": "reload" | "shot" | "rest", "at": [seconds ...] or "n": frames,
# "view": "eye" | "left" | "right" | "below" | "third" (another player seen from outside), "empty": bool, "ads": bool, "crop": [x, y, w, h] 0..1, "model"}], "size": [w, h] per frame}
# Orange / blue balls = left / right hand targets ("marks": true shows them). Depends on: Viewmodel, WeaponDB, GunPose.
extends RefCounted

const STEP := 1.0 / 60.0

var _root: Node3D
var _eye: Camera3D
var _side: Camera3D
var _vm: Node3D
var _third: CharacterAnimator
var _marks: Array[MeshInstance3D] = []


func run(root: Node3D, job: Dictionary, out: String) -> void:
	_root = root
	_eye = Camera3D.new()
	_eye.fov = 75.0
	_eye.near = 0.05
	root.add_child(_eye)
	_eye.position = Vector3(0, 1.68, 1.5)
	_side = Camera3D.new()
	_side.near = 0.02
	_side.fov = 40.0
	root.add_child(_side)
	var arms := CharacterAnimator.new()
	arms.name = "Arms"
	_vm = Node3D.new()
	_vm.set_script(load("res://scripts/player/viewmodel.gd"))
	var pistol := Node3D.new()
	pistol.name = "Pistol"
	pistol.visible = false
	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	pistol.add_child(muzzle)
	var bat := Node3D.new()
	bat.name = "Bat"
	for c: Node in [pistol, bat, arms]:
		_vm.add_child(c)
	_eye.add_child(_vm)
	_vm.set_process(false)
	var look := AppearanceRules.default_look()
	for k: String in job.get("look", {}):
		look[k] = job.look[k]
	_vm.set_arms_model(AppearanceRules.model_of(look), AppearanceRules.dress(look))
	for i in 2:
		var m := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.012
		sp.height = 0.024
		m.mesh = sp
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1, 0.45, 0.05) if i == 0 else Color(0.1, 0.4, 1)
		m.material_override = mat
		root.add_child(m)
		_marks.append(m)
	_third = CharacterAnimator.new()
	root.add_child(_third)
	_third.set_model(AppearanceRules.model_of(look), false, AppearanceRules.dress(look))
	_third.position = Vector3(0, 0, -0.5)
	_third.rotation.y = PI
	for s: Dictionary in job.strips:
		await _strip(s, out)


func _strip(s: Dictionary, out: String) -> void:
	var id := str(s.id)
	var third := str(s.get("view", "")) == "third"
	_vm.visible = not third
	_third.visible = third
	var w := WeaponDB.get_weapon(id)
	_vm.show_weapon(str(w.get("mesh", "")), str(w.get("kind", "")) == "gun", id)
	if third:
		_side.look_at_from_position(Vector3(0.75, 1.5, 0.75), Vector3(0.0, 1.15, -0.4))
		_side.make_current()  # before the reload: far-away guns stay one mesh
		_third.set_weapon(str(w.get("mesh", "")), id)
	var ads := bool(s.get("ads", false))
	_vm.set_aim(ads)
	_eye.fov = 75.0 / (float(w.get("feel", {}).get("ads_zoom", 1.0)) if ads else 1.0)
	for i in 90:
		_step(STEP, third)
	var parts: GunParts = _vm.arms.gun_parts
	var act := str(s.get("do", "rest"))
	var secs := 0.0
	if act == "shot":
		secs = maxf(float(GunPose.weapon(id).get("kick_s", 0.2)), 0.12)
		_vm.kick(w.get("feel", {}))
		_third.gun_kick()
	elif act == "reload":
		secs = float(w.get("reload_time", 2.0))
		_vm.reload(secs)
		_third.gun_action("reload", secs)
	var at: Array = s.get("at", [])
	if at.is_empty():
		var n := int(s.get("n", 1))
		for i in n:
			at.append(secs * (i + 0.5) / n)
	var tiles: Array[Image] = []
	var t := 0.0
	for want: float in at:
		while t < want - 0.0001:
			var d := minf(STEP, want - t)
			_step(d, third)
			if parts and s.get("empty", false):  # no player here: hold the last pose as empty and redo it
				parts.empty = true
				_vm.arms.update(0.0, false, false, 100.0, true, false)
			t += d
		_mark(bool(s.get("marks", false)))
		if not third:
			_view(str(s.get("view", "eye")))
		await _root.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := _root.get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		if s.has("crop"):
			var c: Array = s.crop
			img = img.get_region(Rect2i(int(c[0] * img.get_width()), int(c[1] * img.get_height()), int(c[2] * img.get_width()), int(c[3] * img.get_height())))
		tiles.append(img)
	var cols := int(s.get("cols", mini(tiles.size(), 5)))
	var sz := tiles[0].get_size()
	var sheet := Image.create(cols * (sz.x + 4), ceili(tiles.size() / float(cols)) * (sz.y + 4), false, Image.FORMAT_RGB8)
	for i in tiles.size():
		sheet.blit_rect(tiles[i], Rect2i(Vector2i.ZERO, sz), Vector2i((i % cols) * (sz.x + 4), (i / cols) * (sz.y + 4)))
	sheet.save_png(out.path_join(str(s.name) + ".png"))
	print("STRIP ", s.name, " at ", at, " ", Time.get_ticks_msec())


func _step(d: float, third: bool) -> void:
	if third:
		_third.update(d, false, false, 100.0, true, false)
	else:
		_vm._process(d)


func _mark(on: bool) -> void:
	var a: CharacterAnimator = _vm.arms
	var held: MeshInstance3D = a._held
	for m in _marks:
		m.visible = on and held != null and held.visible and a.gun_parts != null
	if not _marks[0].visible:
		return
	var h := a.hand_sample
	_marks[0].global_position = held.global_transform * (a.gun_parts._support + h.left_at) if h.left < 0.9 else Vector3.DOWN * 9.0
	_marks[1].global_position = held.global_transform * h.right_at


func _view(kind: String) -> void:
	if kind == "eye":
		_eye.make_current()
		return
	var held: MeshInstance3D = _vm.arms._held
	var g := held.global_transform
	var c := g * held.get_aabb().get_center()
	var l := held.get_aabb().size.z
	var dir: Vector3 = {"left": Vector3(-1, 0.15, 0.25), "right": Vector3(1, 0.25, 0.25), "below": Vector3(-0.5, -1, 0.3)}[kind]
	_side.look_at_from_position(c + (g.basis.orthonormalized() * dir).normalized() * l * 1.15, c, g.basis.y.normalized())
	_side.make_current()
