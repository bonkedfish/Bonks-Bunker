# CreatorGrid — every pickable character option (D-096 / D-131 / D-168) rendered into contact sheets so nothing is
# missed: hair x body (head front / back), hat x hair (male and female head), extras x body (front / back), outfit x
# skin (full body), heights, and every animation clip on every body + outfit (side view mid-clip). Logs build
# times. Tag ("a", "b"...) is the export var so runs keep their sheets.
# Results: tests/_look/grid_<sheet>_<tag>.png, tests/_look/grid_result_<tag>.txt.
# Depends on: AppearanceRules, CharacterAnimator, ArmIK (bone lookup).
extends Node3D

@export var tag := "a"
@export var only := ""  # run just this phase ("hair", "hats", "extras", "outfits", "heights", "clips"), "" = all

const TILE := Vector2i(400, 300)
const COLS := 7

var lines := PackedStringArray()
var cam: Camera3D
var people: Array[CharacterAnimator] = []


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	get_window().size = Vector2i(1200, 900)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)  # light from the front (the characters face -Z)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.36, 0.34, 0.28)
	ground.material_override = gm
	add_child(ground)
	cam = Camera3D.new()
	cam.fov = 35.0
	add_child(cam)
	var d := AppearanceRules.data()
	var bodies: Array = (d.bodies as Dictionary).keys()
	var hairs: Array = (d.hair_styles as Dictionary).keys()
	if only in ["", "hair"]:
		for side in ["front", "back"]:
			var looks: Array = []
			for b: String in bodies:
				for h: String in hairs:
					looks.append(_look({"body": b, "hair": h, "hair_color": 2}))
			await _sheet("hair_" + side, looks, side)
	if only in ["", "hats"]:
		for b: String in ["male_avg", "female_avg"]:
			var looks: Array = []
			for hat: String in d.hats:
				for h: String in hairs:
					looks.append(_look({"body": b, "hair": h, "hat": hat, "accent": 1}))
			await _sheet("hats_" + b, looks, "front3q")
	if only in ["", "extras"]:
		var gog: Array = []
		for b: String in bodies:
			for h: String in hairs:
				gog.append(_look({"body": b, "hair": h, "extra": "goggles", "accent": 2}))
		await _sheet("goggles", gog, "front3q")
		for side in ["torso_front", "torso_back"]:
			var close: Array = []
			for b: String in bodies:
				for e: String in ["backpack", "bandolier", "scarf"]:
					close.append(_look({"body": b, "extra": e, "hair": "long" if b.begins_with("female") else "short", "accent": 5}))
			await _sheet("extras_" + side, close, side)
		for side in ["front", "back"]:
			var looks: Array = []
			for b: String in bodies:
				for e: String in d.extras:
					looks.append(_look({"body": b, "extra": e, "hair": "short" if b.begins_with("male") else "ponytail", "accent": 3}))
			await _sheet("extras_" + side, looks, side + "_body")
	if only in ["", "outfits"]:
		var looks: Array = []
		for b: String in bodies:
			for o: String in d.bodies[b].outfits:
				for s in (d.skins as Array).size():
					looks.append(_look({"body": b, "outfit": o, "skin": s, "hair": "short" if b.begins_with("male") else "long"}))
		await _sheet("outfits", looks, "body")
	if only in ["", "hips"]:  # the shorts' hem up close (heavy body)
		var hips: Array = []
		for b: String in ["female_avg", "female_heavy"]:
			for o: String in d.bodies[b].outfits:
				hips.append(_look({"body": b, "outfit": o}))
		await _sheet("hips", hips, "hips")
	if only in ["", "heights"]:
		var looks: Array = []
		for b: String in bodies:
			for hi in [0, 4, 8]:
				looks.append(_look({"body": b, "height": hi}))
		await _sheet("heights", looks, "body")
	if only in ["", "clips"]:
		var clips: Dictionary = CharacterAnimator.model_def("mh_human").clips
		for key: String in clips:
			var looks: Array = []
			for b: String in bodies:
				for o: String in d.bodies[b].outfits:
					looks.append(_look({"body": b, "outfit": o, "hair": "long" if b.begins_with("female") else "short"}))
			await _sheet("clip_" + key, looks, "side_body", key)
	for bm: CharacterFit.BodyMap in CharacterFit._bodies.values():
		lines.append("body map: " + CharacterFit.describe(bm))
	var f := FileAccess.open("res://tests/_look/grid_result_%s.txt" % tag, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	get_tree().quit()


func _look(over: Dictionary) -> Dictionary:
	var l := AppearanceRules.default_look()
	l.merge(over, true)
	return AppearanceRules.sanitize(l)


# One contact sheet: every look built, posed (clip = a one-shot played to 40 %), shot from `view`, tiled.
func _sheet(sheet_name: String, looks: Array, view: String, clip := "") -> void:
	var rows := int(ceil(looks.size() / float(COLS)))
	var img := Image.create(TILE.x * COLS, TILE.y * rows, false, Image.FORMAT_RGB8)
	img.fill(Color(0.1, 0.1, 0.1))
	var t_build := 0.0
	var worst := 0.0
	for i in looks.size():
		var a := CharacterAnimator.new()
		add_child(a)
		var t0 := Time.get_ticks_usec()
		a.set_model(AppearanceRules.model_of(looks[i]), false, AppearanceRules.dress(looks[i]))
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		t_build += ms
		worst = maxf(worst, ms)
		var hold := 0.6
		if clip != "":
			hold = 0.45 * maxf(a.clip_length(clip), 0.3)
			a.one_shot(clip, 10.0)
		var left := hold
		while left > 0.0:
			var dt := 1.0 / 60.0
			a.update(dt, false, false, 100.0, false, false)
			await get_tree().process_frame
			left -= dt
		_aim(a, looks[i], view)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var shot := get_viewport().get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		var w := shot.get_width()
		var h := shot.get_height()
		var cw := int(h * 4.0 / 3.0)
		shot = shot.get_region(Rect2i((w - cw) / 2, 0, cw, h))
		shot.resize(TILE.x, TILE.y, Image.INTERPOLATE_BILINEAR)
		img.blit_rect(shot, Rect2i(Vector2i.ZERO, TILE), Vector2i((i % COLS) * TILE.x, (i / COLS) * TILE.y))
		a.free()
	img.save_png("res://tests/_look/grid_%s_%s.png" % [sheet_name, tag])
	lines.append("%s: %d looks, build avg %.0f ms, worst %.0f ms" % [sheet_name, looks.size(), t_build / looks.size(), worst])


func _aim(a: CharacterAnimator, look: Dictionary, view: String) -> void:
	var sk := a.skeleton()
	var head := sk.global_transform * sk.get_bone_global_pose(ArmIK.bone(sk, "Head")).origin + Vector3(0, 0.08, 0)
	var hm := float(AppearanceRules.dress(look).height_m)
	var mid := Vector3(0, hm * 0.52, 0)
	var from := Vector3.ZERO
	var to := head
	match view:
		"front":
			from = head + Vector3(0.18, 0.04, -0.75)
		"back":
			from = head + Vector3(-0.25, 0.12, 0.72)
		"front3q":
			from = head + Vector3(0.45, 0.08, -0.62)
		"front_body":
			from = mid + Vector3(0.6, 0.3, -3.5)
			to = mid
		"back_body":
			from = mid + Vector3(-0.7, 0.4, 3.5)
			to = mid
		"body":
			from = mid + Vector3(0.6, 0.2, -3.2)
			to = mid
		"torso_front":
			var chest := Vector3(0, hm * 0.72, 0)
			from = chest + Vector3(0.7, 0.15, -1.25)
			to = chest
		"torso_back":
			var chest := Vector3(0, hm * 0.72, 0)
			from = chest + Vector3(-0.7, 0.2, 1.25)
			to = chest
		"hips":
			var hp := Vector3(0, hm * 0.42, 0)
			from = hp + Vector3(0.35, 0.05, -0.9)
			to = hp
		"side_body":
			from = mid + Vector3(3.4, 0.25, -0.6)
			to = mid
	cam.transform = Transform3D(Basis.looking_at(to - from), from)
	cam.current = true
