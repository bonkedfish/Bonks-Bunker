# CasinoHallTest - D-216: is the Golden Loper's hall sound? Game nodes and their names, 24 slots with an art theme each; the floor solid where it is drawn and level;
# a body (capsule r 0.40, the game's step-less mover) gets from the lot to every slot, table seat, cage window, the bar, the high-roller room and the wheel; the main
# aisles let a 1.6 m wide body through; people's spots (data "stand", "seats" of chairs) stand on floor; lights, shadows and triangles inside the budget; the Room's
# hooks work (jackpot reaches the group). Writes tests/_look/casino_hall.txt and "N failure(s)". Headless or in the full game. Depends on: world/landmarks/casino.scn.
extends Node3D

const CELL := 0.2
var out := PackedStringArray()
var fails := 0
var heard := 0


func on_jackpot(_at: Vector3, _big: bool) -> void:
	heard += 1


func _check(ok: bool, what: String) -> void:
	out.append(("ok   " if ok else "FAIL ") + what)
	fails += int(not ok)


func _ready() -> void:
	var d := DataLoader.load_json("res://data/landmarks/casino.json")
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.8, -12)
	add_to_group("casino_reactors")
	var lm := (load("res://world/landmarks/casino.scn") as PackedScene).instantiate() as Node3D
	add_child(lm)
	for i in 6:
		await get_tree().physics_frame
	var want := ["BlackjackTable_0", "BlackjackTable_1", "HoldemTable_2", "RouletteTable_3", "ChipCage_4"]
	for n: String in want:
		_check(lm.get_node_or_null(n) != null, "node " + n)
	var slots := lm.get_children().filter(func(n: Node) -> bool: return str(n.name).begins_with("SlotMachine_"))
	_check(slots.size() == 24, "24 slot machines (%d)" % slots.size())
	_check(slots.all(func(n: Node) -> bool: return n.get_meta("theme", "") in SlotCabinet.THEMES), "every slot has an art theme")
	var n_l := 0
	var n_s := 0
	for l: Light3D in lm.find_children("Light_*", "Light3D", false, false):
		n_l += 1
		n_s += int(l.shadow_enabled)
	_check(n_l <= 24 and n_s <= 3, "lights %d, with shadows %d" % [n_l, n_s])
	var tris := 0
	for m: MeshInstance3D in lm.find_children("Mesh_*", "MeshInstance3D", false, false):
		for s in m.mesh.get_surface_count():
			tris += (m.mesh as ArrayMesh).surface_get_array_index_len(s) / 3
	_check(tris < 450000, "triangles of the hall %d" % tris)
	# The floor
	var space := get_world_3d().direct_space_state
	var bad := 0
	for x in range(-14, 15):
		for z in range(-19, 20):
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x + 0.01, 0.35, z + 0.01), Vector3(x + 0.01, -1.0, z + 0.01), 1))
			if h.is_empty() or absf((h.position as Vector3).y - 0.12) > 0.02:
				var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x + 0.01, 3.0, z + 0.01), Vector3(x + 0.01, 0.0, z + 0.01), 1))
				bad += int(up.is_empty() or (up.position as Vector3).y < 0.10)
	_check(bad == 0, "floor solid and level at y 0.12 (%d bad spots)" % bad)
	var last := -1.0
	var step := 0.0
	for i in 60:
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, 2.0, -24.0 + i * 0.1), Vector3(0, -1.0, -24.0 + i * 0.1), 1))
		if not h.is_empty():
			if last > -0.5:
				step = maxf(step, absf(h.position.y - last))
			last = h.position.y
	_check(step < 0.05, "no step at the door (%.3f m)" % step)
	# Reach
	var narrow := _flood(space, 0.40)
	var wide := _flood(space, 0.78)
	for n: Node3D in lm.get_children().filter(func(q: Node) -> bool: return q is CasinoTable):
		var pts: Array = n._seat_points()
		var got := 0
		for p: Vector3 in pts:
			got += int(_near(narrow, n.to_global(p), 0.85))
		_check(got == pts.size(), "%s: %d of %d seats reached" % [n.name, got, pts.size()])
	for t: Array in [["bar", 11.2, -2.0], ["Salt Lick door", 7.4, 14.6], ["Salt Lick sofa", 9.0, 17.0], ["wheel", 0.0, 17.4], ["weapons check", -9.0, -16.8], ["restrooms", 5.1, 18.8], ["golf cart", 4.2, -14.4], ["piano stage", -10.6, 8.3], ["pit", 0.0, 10.6]]:
		_check(_near(narrow, Vector3(t[1], 0, t[2]), 0.6), "a body gets to: " + str(t[0]))
	for t: Array in [["round the loper, left", 5.2, -4.5], ["round the loper, right", -5.4, -4.5], ["before the bar", 10.1, -8.8], ["to the cage", -9.0, 12.4], ["behind the pit", 0.0, 14.6], ["to the high rollers", 6.3, 13.2]]:
		_check(_near(wide, Vector3(t[1], 0, t[2]), 0.8), "1.6 m wide all the way: " + str(t[0]))
	for s: Dictionary in d.stand:
		if float(s.z) > -20.0:
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(s.x, 1.7, s.z), Vector3(s.x, 0.0, s.z), 1))
			if h.is_empty() or absf(h.position.y - 0.12) > 0.03:
				_check(false, "stand spot %s (%.1f, %.1f) is not free floor" % [s.role, s.x, s.z])
	# The room's hooks
	var room := lm.get_node_or_null("Room")
	_check(room != null, "Room is there")
	if room:
		for i in 500:   # D-217 the room starts when its sounds have been read in the background
			if room._on:
				break
			await get_tree().create_timer(0.02).timeout
		_check(room._on, "the room wakes up")
		room.celebrate(Vector3(0, 1.4, -7), true)
		for i in 3:
			await get_tree().process_frame
		_check(heard >= 1, "on_jackpot reaches the group")
		var a: float = (lm.get_node("Turntable") as Node3D).rotation.y
		for i in 5:
			await get_tree().process_frame
		_check((lm.get_node("Turntable") as Node3D).rotation.y != a, "the turntable turns")
		_check(room._loops.size() >= 6 and room._loops.all(func(p: AudioStreamPlayer3D) -> bool: return p.stream != null), "every loop has its sound (%d)" % room._loops.size())
	# D-217 the wear: strength in range, every mark known and placed, built into the scene with the same strength, few extra draws
	var w: Dictionary = d.get("wear", {})
	var kinds: Dictionary = (load("res://tools/landmarks/casino/wear.gd") as GDScript).get_script_constant_map().CELLS
	_check(float(w.get("strength", -1.0)) >= 0.0 and float(w.get("strength", -1.0)) <= 2.0, "wear.strength 0 .. 2 (%s)" % str(w.get("strength")))
	_check((w.marks as Array).all(func(m: Array) -> bool: return m.size() == 7 and kinds.has(m[0]) and m[1] in ["floor", "ceiling", "n", "e", "s", "w", "front", "bar", "counter", "podium", "chair", "chair_back"]), "wear.marks: %d, all known" % w.marks.size())
	_check((w.peels as Array).all(func(m: Array) -> bool: return m.size() == 4 and m[0] in ["n", "e", "s", "w"]), "wear.peels: %d" % w.peels.size())
	_check(slots.all(func(n: Node) -> bool: return is_equal_approx(float(n.get_meta("wear", 0.0)), float(w.strength))), "casino.scn built with this wear.strength")
	var extra := lm.find_children("Mesh_wear*", "MeshInstance3D", false, false).size()
	_check(extra == (2 if float(w.strength) > 0.0 else 0), "wear meshes %d" % extra)
	out.append("%d failure(s)" % fails)
	print("\n".join(out))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/casino_hall.txt", FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	get_tree().quit()


# Cells (x, z) a standing capsule of radius r reaches from the lot.
func _flood(space: PhysicsDirectSpaceState3D, r: float) -> Dictionary:
	var c := CapsuleShape3D.new()
	c.radius = r
	c.height = maxf(1.7, r * 2.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = c
	q.collision_mask = 1
	var seen := {}
	var todo: Array[Vector2i] = [Vector2i(0, -115)]
	seen[todo[0]] = true
	var i := 0
	while i < todo.size():
		var p := todo[i]
		i += 1
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := p + o
			if seen.has(n) or absi(n.x) > 76 or n.y < -120 or n.y > 100:
				continue
			q.transform = Transform3D(Basis(), Vector3(n.x * CELL, 0.12 + 0.14 + c.height * 0.5, n.y * CELL))
			if space.intersect_shape(q, 1).is_empty():
				seen[n] = true
				todo.append(n)
	return seen


func _near(cells: Dictionary, at: Vector3, m: float) -> bool:
	var k := ceili(m / CELL)
	var c := Vector2i(roundi(at.x / CELL), roundi(at.z / CELL))
	for x in range(-k, k + 1):
		for z in range(-k, k + 1):
			if Vector2(x, z).length() * CELL <= m and cells.has(c + Vector2i(x, z)):
				return true
	return false
