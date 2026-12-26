# BloodLook — session 12-11 job 2a: close-range blood on a zombie, before / after. A held-still zombie (zombie.gd frozen)
# against a wall takes four hits from the camera's side - chest, left arm, stomach, a big headshot - each a shot end
# noted the way CombatWorld does on every peer (BloodFx.note_shot, after only) followed by the host-side damage.
# Shots: blood_look_<tag>_1spray.png (frames after the headshot), _2settled.png (1.5 s on), _3dried.png (BloodFx
# clock moved 25 s on). After only, also measured: wounds on the body (cap per_zombie), the whole-skin tint gone from the
# shader, and a load run - 6 zombies x 20 hits / s for 4 s - worst frame and live wounds / bursts (pool caps).
# Results: tests/_look/blood_look_<tag>.txt (tag file tests/_look/blood_look_tag.txt: "before done" -> after).
# Depends on: scenes/zombie.tscn, Zombie, EnemyDB data, BloodFx (after).
extends Node3D

const TAG_FILE := "res://tests/_look/blood_look_tag.txt"
const BF_PATH := "res://scripts/fx/blood_fx.gd"

var tag := "before"
var lines := PackedStringArray()
var cam: Camera3D
var bf: Node = null


func _ready() -> void:
	if FileAccess.file_exists(TAG_FILE) and FileAccess.get_file_as_string(TAG_FILE).strip_edges() == "before done":
		tag = "after"
	get_window().size = Vector2i(960, 720)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.3, 0.32, 0.36)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.5, 0.55)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	_box(Vector3(0, -0.05, 0), Vector3(20, 0.1, 20), Color(0.42, 0.4, 0.37))  # floor
	_box(Vector3(0, 1.5, 2.2), Vector3(8, 3, 0.2), Color(0.6, 0.58, 0.52))     # wall behind
	cam = Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.look_at_from_position(Vector3(0.45, 1.5, -2.3), Vector3(0, 1.1, 0))
	cam.current = true
	if tag == "after" and ResourceLoader.exists(BF_PATH):
		bf = load(BF_PATH).of(get_tree())
	var def: Dictionary = DataLoader.load_json("res://data/enemies/enemies.json").zombie_shambler
	load("res://scripts/ai/zombie.gd").frozen = true
	var z := _zombie(def, "0", Vector3.ZERO)
	for k in 30:
		await get_tree().physics_frame
	await _shot("0before")
	var h: float = z._hit_height()
	var toward: Vector3 = (cam.global_position - z.global_position) * Vector3(1, 0, 1)
	toward = toward.normalized()
	var r: float = z.hit_radius
	var hits := [[0.68, Vector3.ZERO, 18.0], [0.72, Vector3(-0.3, 0, 0), 12.0], [0.5, Vector3(0.08, 0, 0), 15.0], [0.92, Vector3.ZERO, 40.0]]
	for i in hits.size():
		var hp: Array = hits[i]
		var at: Vector3 = z.global_position + Vector3.UP * h * float(hp[0]) + toward * r * 0.7 + (hp[1] as Vector3)
		if bf:
			bf.note_shot(cam.global_position, at)
		z.health.apply_damage(float(hp[2]), 1)
		for k in (3 if i == hits.size() - 1 else 10):
			await get_tree().physics_frame
	await _shot("1spray")
	for k in 90:
		await get_tree().physics_frame
	await _shot("2settled")
	if bf:
		lines.append("wounds on the body after 4 hits: %d (cap %d)" % [bf.live_wounds(z), int(ZombieLook.data().hit_wounds.per_zombie)])
		for i in 6:  # past the cap
			bf.note_shot(cam.global_position, z.global_position + Vector3.UP * h * 0.6 + toward * r * 0.7)
			z.health.apply_damage(2.0, 1)
			await get_tree().physics_frame
			await get_tree().physics_frame
		lines.append("after 10 hits: %d (cap %d)" % [bf.live_wounds(z), int(ZombieLook.data().hit_wounds.per_zombie)])
	if bf:
		bf._clock += 25.0  # the wounds' own clock: past dry_s, the body left as it is
	for k in 10:
		await get_tree().physics_frame
	await _shot("3dried")
	var code := FileAccess.get_file_as_string("res://shaders/zombie_skin.gdshader")
	lines.append("whole-skin tint in zombie_skin: %s" % ("still there" if code.contains("instance uniform float blood") else "gone"))
	if bf:
		await _load_run(def)
	var f := FileAccess.open("res://tests/_look/blood_look_%s.txt" % tag, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	if tag == "before":
		var t := FileAccess.open(TAG_FILE, FileAccess.WRITE)
		t.store_string("before done")
		t.close()
	get_tree().quit()


# 6 zombies in a row, 20 hits a second spread over them for 4 s: the worst frame, and the pools stay capped.
func _load_run(def: Dictionary) -> void:
	var zs: Array = []
	for i in 6:
		var z := _zombie(def, str(i + 1), Vector3(-2.5 + i, 0, 1.0))
		zs.append(z)
	for k in 20:
		await get_tree().physics_frame
	var quiet := PackedFloat32Array()  # the same 6 bodies, no hits, as the baseline
	var last := Time.get_ticks_usec()
	for k in 240:
		await get_tree().process_frame
		var now0 := Time.get_ticks_usec()
		quiet.append((now0 - last) / 1000.0)
		last = now0
	var frames := PackedFloat32Array()
	var max_w := 0
	var max_s := 0
	var t0 := Time.get_ticks_usec()
	last = t0
	var n := 0
	while Time.get_ticks_usec() - t0 < 4000000:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		var due := int((now - t0) / 50000.0)
		while n < due:
			var z: Node = zs[n % zs.size()]
			if z.health.current < 10.0:
				z.health.reset()
				z._last_hp = z.health.max_health
			var at: Vector3 = z.global_position + Vector3.UP * z._hit_height() * randf_range(0.4, 0.95) + Vector3(randf_range(-0.15, 0.15), 0, -z.hit_radius * 0.7)
			bf.note_shot(cam.global_position, at)
			z.health.apply_damage(randf_range(5.0, 30.0), 1)
			n += 1
		max_w = maxi(max_w, bf.live_wounds())
		max_s = maxi(max_s, bf.live_sprays())
	var first := frames[0] if frames.size() > 0 else 0.0
	quiet.sort()
	frames.sort()
	lines.append("frame ms, 6 bodies, no hits: median %.1f, p95 %.1f, worst %.1f" % [quiet[quiet.size() / 2], quiet[quiet.size() * 95 / 100], quiet[quiet.size() - 1]])
	lines.append("load run: %d hits on 6 zombies in 4 s - frame ms median %.1f, p95 %.1f, worst %.1f (first frame %.1f), live wounds at most %d (pool %d), live bursts at most %d (pool %d)" % [
		n, frames[frames.size() / 2], frames[frames.size() * 95 / 100], frames[frames.size() - 1], first, max_w, int(ZombieLook.data().hit_wounds.pool_by_tier.get(str(Graphics.tier), 0)), max_s,
		int(ZombieLook.data().spray.pool_by_tier.get(str(Graphics.tier), 0))])


func _zombie(def: Dictionary, nm: String, pos: Vector3) -> Node:
	var z: Node = load("res://scenes/zombie.tscn").instantiate()
	z.name = nm
	add_child(z)
	z.setup(def, 5.0, 1.0)
	z.activate(pos, 0.0)
	return z


func _shot(name_: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tests/_look/blood_look_%s_%s.png" % [tag, name_])


func _box(at: Vector3, size: Vector3, c: Color) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	bm.material = m
	mi.mesh = bm
	sb.add_child(mi)
	sb.position = at
	add_child(sb)
