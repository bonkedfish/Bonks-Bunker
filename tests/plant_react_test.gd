# PlantReactTest - D-219 PlantReactor by numbers, in a window (a headless renderer keeps no MultiMesh): trails appear where bodies walk and lie the way they
# went, fade after gone_s, corn breaks for a horde but hardly for one walker, broken stalks survive walking away and back,
# a blast lays things down, bits fly, and 48 bodies cost <= 0.3 ms a frame. Result: tests/_look/plant_react_test.txt.
# Depends on: tests/plant_field.gd, PlantReactor, PlantCover.
extends Node3D

const Field := preload("res://tests/plant_field.gd")

var f: Node3D
var lines := PackedStringArray()
var fails := 0
var cam: Camera3D


func _ready() -> void:
	get_window().size = Vector2i(96, 64)
	get_viewport().disable_3d = true  # only numbers
	f = Field.new()
	add_child(f)
	f.build(false)
	cam = Camera3D.new()
	add_child(cam)
	cam.position = Vector3(40, 1.7, 40)
	cam.current = true
	var xfs := []
	for r in 14:  # corn x 32..50, z 32..40
		xfs.append(Transform3D(Basis(), Vector3(32 + r * 1.5, 0, 32)))
	f.plants("corn", 0, BoxMesh.new(), xfs)
	f.plants("tall_grass", 0, BoxMesh.new(), [Transform3D(Basis(), Vector3(60.5, 0, 60.5))])
	f.start_reactor()
	var r: PlantReactor = f.reactor
	await _frames(12)
	check(r.cover.kind_at(38.2, 36.0) == PlantCover.CORN, "corn is known where it stands")
	check(r.cover.kind_at(60.5, 60.5) == PlantCover.TALL, "tall grass too")
	check(r.cover.kind_at(80.0, 80.0) == PlantCover.NOTHING, "bare ground is bare")
	# one walker, along +z through the corn
	var w := _body(Vector3(38.1, 0, 31), "players")
	await _frames(35)
	while w.position.z < 41.0:  # by the clock: 10 cm a frame was 18 m/s on a 180 Hz screen
		w.position.z += 3.0 * get_process_delta_time()
		await _frames(1)
	var c := _texel(r, 38.1, 36.0)
	check(c.g > 0.7 and absf(c.r - 0.5) < 0.25, "the trail lies the way he went (%.2f %.2f)" % [c.r, c.g])
	check(c.b > 0.0 and c.b < 0.4, "one walk crushes little (%.2f)" % c.b)
	check(r._near[0].w > 0.0, "he parts the plants")
	# a horde
	var horde := []
	for i in 47:
		horde.append(_body(Vector3(33 + i * 0.35, 0, 30 + (i % 5) * 0.4), "hittable"))
	await _frames(35)
	r.stamps = 0
	var worst := 0
	var sum := 0
	for i in 240:
		for k in horde.size():
			horde[k].position += Vector3(sin(i * 0.05 + k), 0, 1.0 if (i / 60) % 2 == 0 else -1.0) * 0.045
		await _frames(1)
		sum += r.cost_us
		worst = maxi(worst, r.cost_us)
	lines.append("48 bodies walking: %.0f us a frame, worst %d us, %.1f texels a frame" % [sum / 240.0, worst, r.stamps / 240.0])
	check(sum / 240.0 < 600.0, "cheap (<= 0.3 ms on the PC, twice that here)")
	check(r.snaps > 20, "a horde breaks corn (%d places)" % r.snaps)
	for h: Node3D in horde:
		h.remove_from_group("hittable")
		h.queue_free()
	var bx := Vector2.ZERO
	for gx in range(132, 200):
		for gz in range(128, 160):
			if _texel(r, gx * 0.25 + 0.1, gz * 0.25 + 0.1).b > 0.5:
				bx = Vector2(gx * 0.25 + 0.1, gz * 0.25 + 0.1)
	check(bx != Vector2.ZERO, "broken for good somewhere")
	# walk far away and back: still broken; the trail itself gone after gone_s
	cam.position.x = 400.0
	await _frames(3)
	cam.position.x = 40.0
	await _frames(3)
	check(_texel(r, bx.x, bx.y).b > 0.5, "still broken after going away and coming back")
	for i in 80:
		cam.position.x += 1.0
		await _frames(1)
	for i in 80:
		cam.position.x -= 1.0
		await _frames(1)
	check(_texel(r, bx.x, bx.y).b > 0.5, "still broken after the window slid away and back")
	PlantReactor.disturb(Vector3(60.5, 0, 60.5), 1.0, 0.9)
	check(absf(_texel(r, 61.1, 60.5).r - 0.5) > 0.1, "a fall presses outwards")
	r._now = fmod(r._now + 130.0, 256.0)
	for i in 400:
		r._clean(0.25)
	check(absf(_texel(r, 61.1, 60.5).r - 0.5) < 0.01, "old trails are cleaned from the map")
	var n0 := r.flying.thrown
	PlantReactor.blast(Vector3(45, 0, 36), 5.0)
	check(_texel(r, 45, 37).b > 0.8, "a blast breaks corn")
	PlantReactor.shot(Vector3(30, 1.2, 36), Vector3(60, 1.0, 36))
	check(r.flying.thrown > n0, "bits fly (%d)" % (r.flying.thrown - n0))
	f.cell_unloaded.emit(Vector2i(2, 2))
	check(r._broken_n == 0, "forgotten when the cell unloads")
	lines.append("%d failure(s)" % fails)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	FileAccess.open("res://tests/_look/plant_react_test.txt", FileAccess.WRITE).store_string("\n".join(lines))
	print("\n".join(lines))
	get_tree().quit()


func _body(at: Vector3, group: String) -> Node3D:
	var b := Node3D.new()
	add_child(b)
	b.position = at
	b.add_to_group(group)
	return b


func _texel(r: PlantReactor, x: float, z: float) -> Color:
	return r._img.get_pixel(posmod(floori(x / 0.25), r._n), posmod(floori(z / 0.25), r._n))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func check(ok: bool, what: String) -> void:
	lines.append(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1
