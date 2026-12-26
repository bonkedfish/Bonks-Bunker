# LadderTest - D-219: a real player body climbs the real ladders of the Bunge elevator (world/landmarks/bunge_elevator.scn on a flat floor), driven through
# Player._simulate like the host does: grab, climb, change at every platform, step off on the roof, let go and land on the platform below, no shooting, a
# grab through a wall or from too far refused, walk to Dorn and to the headhouse top, railings hold, hands stay on the rungs. Writes
# tests/_look/ladder_test.txt, last line "N failure(s)". Headless is fine. Depends on: scenes/player.tscn, Ladder, LadderClimb.
extends Node3D

const OUT := "res://tests/_look/ladder_test.txt"
const DT := 1.0 / 60.0

var p: CharacterBody3D
var lm: Node3D
var fails := 0
var lines := PackedStringArray()


func ok(what: String, good: bool, note := "") -> void:
	if not good:
		fails += 1
	lines.append(("ok    " if good else "FAIL  ") + what + ("  " + note if note != "" else ""))
	print(lines[-1])


func _ready() -> void:
	var g := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(600, 1, 600)
	gs.shape = gb
	gs.position.y = -0.5
	g.add_child(gs)
	add_child(g)
	lm = (load("res://world/landmarks/bunge_elevator.scn") as PackedScene).instantiate()
	add_child(lm)
	var clock := Node.new()  # the player reads the net clock
	clock.set_script(load("res://scripts/net/net_clock.gd"))
	add_child(clock)
	p = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	p.name = "1"
	add_child(p)
	await wait(3)
	p.set_physics_process(false)
	ok("ladders in the landmark", Ladder.all.size() == 10, str(Ladder.all.size()))
	var h := spot("DornSpot")
	ok("Dorn's spot has a floor", floor_under(h, 0.2), str(h))
	for m: String in ["DornPlayerSpot", "BroadcastSpot", "MastSpot", "DefendSpot", "WaveSouth", "WaveNorth", "WaveEast"]:
		ok(m + " is free", floor_under(spot(m), 0.25) and roomy(spot(m)), str(spot(m)))
	await climb_run("LadderA", 4, 36.7)
	await walk_to(Vector3(2.7, 0, -23.0), "east walk")
	await walk_to(Vector3(3.4, 0, -29.0), "through the hoist house")
	await walk_to(Vector3(3.35, 0, -31.7), "out of its north door")
	await walk_to(Vector3(7.0, 0, -32.9), "behind it")
	await walk_to(Vector3(12.2, 0, -33.0), "strip by the camp")
	await walk_to(spot("DornPlayerSpot"), "Dorn")
	await climb_run("LadderC", 2, 57.3)
	await walk_to(spot("MastSpot"), "headhouse top")
	await climb_run("LadderB", 4, 36.7)
	await walk_to(Vector3(-1.0, 0, 56.4), "roof south")
	await walk_to(Vector3(2.5, 0, 56.4), "round the gallery's end")
	await walk_to(Vector3(2.5, 0, 50.0), "east walk, south end")
	await rails()
	await refusals()
	await let_go()
	await pose()
	await lossy()
	lines.append("%d failure(s)" % fails)
	print(lines[-1])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	get_tree().quit()


func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func spot(m: String) -> Vector3:
	return (lm.get_node(m) as Node3D).global_position


func ray(a: Vector3, b: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1, [p.get_rid()]))


func floor_under(at: Vector3, tol: float) -> bool:
	var r := ray(at + Vector3.UP * 0.5, at - Vector3.UP * 0.8)
	return not r.is_empty() and absf(r.position.y - at.y) < tol


func roomy(at: Vector3) -> bool:
	for i in 8:
		if not ray(at + Vector3.UP, at + Vector3.UP + Vector3(cos(i * TAU / 8), 0, sin(i * TAU / 8)) * 0.4).is_empty():
			return false
	return true


func put(at: Vector3) -> void:
	p.climb.drop()
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.climb.cool(0, 1.0)
	await wait(1)


func look_at_point(to: Vector3) -> Vector2:
	var d: Vector3 = to - (p.global_position + Vector3.UP * 1.65)
	return Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))


func tick(move: Vector2, flags: int, v: Vector2) -> void:
	p._simulate(move, flags, v.x, v.y)
	await wait(1)


func climb_run(label: String, pieces: int, top: float) -> void:
	var first := lm.get_node(label + "_1") as Ladder
	await put(first.global_transform * first.bottom_exit + Vector3.UP * 0.05)
	for i in 20:
		await tick(Vector2.ZERO, 0, Vector2.ZERO)
	var secs := 0.0
	for n in range(1, pieces + 1):
		var l := lm.get_node("%s_%d" % [label, n]) as Ladder
		var v := look_at_point(l.global_position + Vector3.UP * (p.global_position.y - l.global_position.y + 1.3))
		var got := false
		var worst := 0.0
		for i in 60 * 14:
			var on: bool = p.climb.active() or not got
			await tick(Vector2(0, -1), LadderClimb.FLAG_LADDER | LadderClimb.FLAG_SPRINT if on else 0, v)
			secs += DT
			if p.climb.active():
				got = true
				worst = maxf(worst, p.velocity.length())
			elif got:
				break
		if not got:
			await put(l.global_transform * l.bottom_exit + Vector3.UP * 0.05)
			p._simulate(Vector2.ZERO, 0, v.x, v.y)
			var eye: Vector3 = p.head.global_position
			lines.append("      eye %s dir %s picks %s, chest ray %s" % [eye, -p.head.global_basis.z, Ladder.pick(eye, -p.head.global_basis.z, p.global_position), ray(p.global_position + Vector3.UP, l.global_transform * Vector3(0, 1.0, 0.12))])
			lines.append("      ladder %s h %.2f basis %s" % [l.global_position, l.height, l.global_basis])
			var e := l.global_transform * Vector3(0, 1.0, 0.42)
			lines.append("      in the way: %s" % [ray(e, l.global_transform * Vector3(0, 1.0, 0.12))])
		ok("%s piece %d climbed" % [label, n], got and not p.climb.active() and absf(p.global_position.y - (l.global_position.y + l.height)) < 0.25, "feet at %.2f, wanted %.2f" % [p.global_position.y, l.global_position.y + l.height])
		for i in 25:
			await tick(Vector2.ZERO, 0, v)
		ok("%s piece %d: stands there" % [label, n], p.is_on_floor() and absf(p.global_position.y - (l.global_position.y + l.height)) < 0.15, "%.2f" % p.global_position.y)
	ok(label + " reaches the top", absf(p.global_position.y - top) < 0.15, "%.1f s with sprint" % secs)


func walk_to(to: Vector3, what: String) -> void:
	var left := 60 * 20
	while left > 0:
		left -= 1
		var d := Vector2(to.x - p.global_position.x, to.z - p.global_position.z)
		if d.length() < 0.35:
			break
		await tick(Vector2(0, -1), 0, Vector2(atan2(-d.x, -d.y), 0))
	ok("walk: " + what, left > 0, str(p.global_position.snappedf(0.01)))


# Runs against every railing side of the roof, the camp and a platform; nobody may leave the deck.
func rails() -> void:
	var out := 0
	var tried := 0
	for s: Array in [[Vector3(2.6, 36.75, 20), 36.7], [Vector3(-5.6, 36.75, 20), 36.7], [Vector3(-2, 36.75, 61), 36.7], [Vector3(12.2, 36.75, -45.6), 36.7], [Vector3(12, 36.75, -32), 36.7],
			[Vector3(-5.4, 36.75, -31.6), 36.7], [Vector3(6.6, 57.35, -40), 57.3], [Vector3(5.5, 9.25, -3.0), 9.2]]:
		for a in 12:
			await put(s[0])
			tried += 1
			for i in 90:
				await tick(Vector2(0, -1), LadderClimb.FLAG_SPRINT | (LadderClimb.FLAG_JUMP if i % 40 == 20 else 0), Vector2(a * TAU / 12.0, 0))
			if p.global_position.y < float(s[1]) - 0.5 and p.global_position.y > float(s[1]) - 9.8 and p.global_position.y > 9.0:
				continue  # through a ladder opening onto the platform below: that is what it is for
			if p.global_position.y < float(s[1]) - 0.5:
				out += 1
				lines.append("      off the deck from %s heading %d -> %s" % [s[0], a * 30, p.global_position.snappedf(0.1)])
	ok("railings hold", out == 0, "%d of %d runs ended below" % [out, tried])


func refusals() -> void:
	var l := lm.get_node("LadderA_1") as Ladder
	await put(l.global_transform * Vector3(0, 0.05, 6.0))
	await tick(Vector2.ZERO, LadderClimb.FLAG_LADDER, look_at_point(l.global_position + Vector3.UP * 1.3))
	ok("too far: refused", not p.climb.active())
	await put(l.global_transform * Vector3(0, 0.05, 1.0))
	await tick(Vector2.ZERO, LadderClimb.FLAG_LADDER, look_at_point(l.global_position + Vector3.UP * 1.3) + Vector2(PI, 0))
	ok("looking away: refused", not p.climb.active())
	var c := lm.get_node("LadderC_1") as Ladder   # from inside the headhouse wall's far side
	await put(c.global_transform * Vector3(0, 0.05, -12.0))
	await tick(Vector2.ZERO, LadderClimb.FLAG_LADDER, look_at_point(c.global_position + Vector3.UP * 1.3))
	ok("through a wall: refused", not p.climb.active())


func let_go() -> void:
	var l := lm.get_node("LadderA_2") as Ladder
	await put(l.global_transform * l.bottom_exit + Vector3.UP * 0.05)
	var v := look_at_point(l.global_position + Vector3.UP * 1.3)
	for i in 120:
		await tick(Vector2(0, -1), LadderClimb.FLAG_LADDER, v)
	var high := p.global_position.y - l.global_position.y
	ok("on the ladder", p.climb.active() and high > 2.0, "%.1f m up" % high)
	ok("no shooting up there", p._dry_flags(WeaponHolder.FLAG_FIRE | WeaponHolder.FLAG_RELOAD) == 0)
	await tick(Vector2.ZERO, LadderClimb.FLAG_JUMP | LadderClimb.FLAG_LADDER, v)
	ok("jump lets go", not p.climb.active())
	for i in 150:
		await tick(Vector2.ZERO, 0, v)
	ok("caught by the platform", p.is_on_floor() and absf(p.global_position.y - l.global_position.y) < 0.3, "%.2f" % (p.global_position.y - l.global_position.y))
	for i in 20:
		await tick(Vector2.ZERO, LadderClimb.FLAG_LADDER, v)
	for i in 60 * 4:
		await tick(Vector2(0, 1), LadderClimb.FLAG_LADDER, v)
		if not p.climb.active():
			break
	ok("climbs down and off at the foot", not p.climb.active() and p.global_position.y - l.global_position.y < 0.2)
	# from the landing back onto the ladder's top
	var a := lm.get_node("LadderA_4") as Ladder
	await put(a.global_transform * a.top_exit + Vector3.UP * 0.05)
	v = look_at_point(a.global_transform * Vector3(0, a.height + 0.7, 0))
	for i in 30:
		await tick(Vector2.ZERO, 0, v)
	for i in 90:
		await tick(Vector2(0, 1), LadderClimb.FLAG_LADDER, v)
	ok("down from the roof", p.climb.active() and p.global_position.y < a.global_position.y + a.height - 0.8, "%.2f" % p.global_position.y)


func pose() -> void:
	var l := lm.get_node("LadderA_1") as Ladder
	await put(l.global_transform * l.bottom_exit + Vector3.UP * 0.05)
	var v := look_at_point(l.global_position + Vector3.UP * 1.3)
	var worst := 0.0
	var seen := 0
	for i in 200:
		await tick(Vector2(0, -1), LadderClimb.FLAG_LADDER, v)
		p._climb_look(p.climb.ladder)
		p._ride_stance(DT)
		p.body.update(DT, false, false, 100.0, false, false)
		if p._ladder_pose != null and p.climb.state == LadderClimb.ON:
			seen += 1
			worst = maxf(worst, p._ladder_pose.error)
	ok("hands and feet on the rungs", seen > 60 and worst < 0.12, "worst %.3f m over %d frames, %d grips" % [worst, seen, p._ladder_pose.grabs if p._ladder_pose else 0])


# Host and owner of one body with a bad line: every 7th intent and the very first ones never reach the host; the host's place comes back 6 ticks late.
func lossy() -> void:
	p.climb.drop()
	var host := (load("res://scenes/player.tscn") as PackedScene).instantiate() as CharacterBody3D
	host.name = "2"
	add_child(host)
	host.set_physics_process(false)
	host.collision_layer = 0
	p.collision_layer = 0
	var l := lm.get_node("LadderB_1") as Ladder
	var at: Vector3 = l.global_transform * l.bottom_exit + Vector3.UP * 0.05
	await put(at)
	host.global_position = at
	await wait(1)
	var v := look_at_point(l.global_position + Vector3.UP * 1.3)
	var past := []
	var want := true
	var worst := 0.0
	for i in 60 * 9:
		var f := (LadderClimb.FLAG_LADDER if want else 0) | LadderClimb.FLAG_SPRINT
		var m := Vector2(0, -1) if want else Vector2.ZERO
		p._simulate(m, f, v.x, v.y)
		if not p.climb.active():
			want = false
		if i > 2 and i % 7 != 0:
			host._simulate(m, f, v.x, v.y)
		past.append([p.global_position, host.global_position, host.climb.active()])
		if i > 40 and p.climb.active() and not past[i - 6][2]:   # as Player._reconcile
			p.climb.drop()
			want = false
		if i >= 6:   # reconcile: the host's place against what the owner thought then
			var e: Vector3 = past[i - 6][1] - past[i - 6][0]
			if e.length() > 0.05:
				p.global_position += e
				for q in range(maxi(0, i - 6), past.size()):
					past[q][0] += e
		if want and i > 40:
			worst = maxf(worst, p.global_position.distance_to(host.global_position))
		await wait(1)
	ok("bad line: both end on the platform", absf(host.global_position.y - 9.2) < 0.2 and p.global_position.distance_to(host.global_position) < 0.4, "states %d %d want %s; owner %s host %s, apart at most %.2f m" % [p.climb.state, host.climb.state, want, p.global_position.snappedf(0.01), host.global_position.snappedf(0.01), worst])
	host.queue_free()
