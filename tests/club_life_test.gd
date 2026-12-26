# ClubLifeTest - D-216 Sweet Sensations without looking at it: the DJ set (files, lengths, sections, same for every peer), flashes never
# above 3 a second and none with "Reduce flashing lights", what you hear by place, the dancers' turns and walks, guests and their
# ways free of furniture, bodies near / far, the lines. Runs headless or in the full game's project. Writes tests/_look/club_life_test.txt.
# Depends on: world/landmarks/sweet_sensations.scn, ClubSet, ClubMusic, ClubDancers, ClubFloor, data/club, data/crowd/chatter_club.json.
extends Node3D

var fails := 0
var lines := PackedStringArray()


func check(ok: bool, what: String) -> void:
	lines.append(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _ready() -> void:
	var music := DataLoader.load_json("res://data/club/music.json")
	var cfg := DataLoader.load_json("res://data/club/sweet_sensations.json")
	_songs(music)
	_flashes(music)
	_dancers(cfg)
	_words()
	var me := Node3D.new()
	add_child(me)
	me.add_to_group("local_player")
	var cam := Camera3D.new()
	me.add_child(cam)
	cam.position.y = 1.6
	me.position = Vector3(0, 0.12, -150)
	var place := (load("res://world/landmarks/sweet_sensations.scn") as PackedScene).instantiate() as Node3D
	add_child(place)
	for i in 3:
		await get_tree().physics_frame
	_ways(cfg)
	var club := place.get_node("ClubFloor") as ClubFloor
	_ears(cfg, music)
	me.position = Vector3(0, 0.12, -55)  # comes down the street
	var t_near := Time.get_ticks_msec()
	while me.position.z < -16.0:
		await get_tree().process_frame
		me.position.z = minf(me.position.z + get_process_delta_time() * 6.0, -16.0)
	lines.append("      %d there when you reach the door (%.1f s down the street)" % [club.crowd.built() if club.crowd else 0, (Time.get_ticks_msec() - t_near) / 1000.0])
	me.position = Vector3(0, 0.12, -9.6)
	await get_tree().create_timer(5.0).timeout
	var parts: Dictionary = club.crowd.by_part()
	var n := club.crowd.built()
	check(n >= 28 and n <= 48, "%d guests and staff there 5 s after the door" % n)
	for part: String in {"dance": 8, "bar": 6, "stage": 7, "booths": 6}:
		var least := int({"dance": 8, "bar": 6, "stage": 7, "booths": 6}[part])
		check(int(parts[part]) >= least, "%s: %d people (at least %d)" % [part, int(parts[part]), least])
	me.position = Vector3(6.6, 4.4, -9.6)
	await get_tree().create_timer(4.0).timeout
	check(int(club.crowd.by_part().balcony) >= 3, "balcony: %d people when you are up there" % int(club.crowd.by_part().balcony))
	me.position = Vector3(0, 0.0, -19.0)
	await get_tree().create_timer(4.0).timeout
	check(int(club.crowd.by_part().street) >= 5, "street: %d people when you are out there" % int(club.crowd.by_part().street))
	me.position = Vector3(0, 0.12, -5.0)
	await get_tree().create_timer(3.0).timeout
	check(club.dance_count() == 4, "4 dancers")
	check(club.music.loudness > 0.95 and club.music.cutoff > 15000.0, "full sound inside (%.2f, %d Hz)" % [club.music.loudness, int(club.music.cutoff)])
	check(AudioServer.get_bus_send(AudioServer.get_bus_index("Club")) == &"Music", "the club plays through the Music slider")
	var t0 := Time.get_ticks_usec()
	for i in 60:
		club._process(1.0 / 60.0)
	lines.append("      script time per frame inside: %.2f ms (this machine, one core)" % ((Time.get_ticks_usec() - t0) / 60000.0))
	me.position = Vector3(0, 0, -200)
	await get_tree().create_timer(1.0).timeout
	check(club.crowd == null and club.lights == null and club.music == null, "all gone 200 m away")
	lines.append("%d failure(s)" % fails)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/club_life_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("\n".join(lines))
	get_tree().quit()


func _songs(music: Dictionary) -> void:
	var s := ClubSet.new(music)
	check(absf(fposmod(2880.0, s.length)) < 0.01 or absf(fposmod(2880.0, s.length) - s.length) < 0.01, "whole sets in a day (%.2f s each)" % s.length)
	var at := 0.0
	for tr: Dictionary in s.tracks:
		var long := float(tr.bars) * 240.0 / float(tr.bpm)
		var st: AudioStream = load(str(tr.file)) if ResourceLoader.exists(str(tr.file)) else null
		check(st != null and st.get_length() >= long and st.get_length() < long + 5.0, "%s: file as long as its %d bars" % [tr.title, int(tr.bars)])
		check(absf(float(tr.start) - at) < 0.01, "%s starts when the last one ends" % tr.title)
		var bar := 0
		for sec: Dictionary in tr.sections:
			if int(sec.bar) != bar:
				check(false, "%s: gap before %s" % [tr.id, sec.name])
			bar += int(sec.bars)
		check(bar == int(tr.bars), "%s: sections cover all bars" % tr.title)
		at += long


func _flashes(music: Dictionary) -> void:
	var s := ClubSet.new(music)
	var now := ClubSet.Now.new()
	var worst := 0
	var any_reduced := false
	var ons: Array[float] = []
	var was := 0.0
	var beats := 0.0
	for i in int(s.length * 60.0):
		var t := i / 60.0
		s.fill(now, t)
		beats = maxf(beats, 1.0 / now.beat_s)
		var v := ClubSet.strobe(now, false)
		any_reduced = any_reduced or ClubSet.strobe(now, true) > 0.0
		if v > 0.05 and was <= 0.05:
			ons.append(t)
		was = v
		while not ons.is_empty() and ons[0] < t - 1.0:
			ons.pop_front()
		worst = maxi(worst, ons.size())
	check(worst <= 3, "at most %d white flashes in any second" % worst)
	check(beats <= 3.0, "the lamps breathe at most %.2f times a second" % beats)
	check(not any_reduced, "no flash with Reduce flashing lights")


func _dancers(cfg: Dictionary) -> void:
	var d := ClubDancers.new()
	d.setup(cfg.dancers)
	var ok := true
	var fast := 0.0
	var off := 0
	var near := INF
	for k in 12:
		var seen := {}
		for g in 3:
			seen[ClubDancers.place_of(g, k)] = true
		ok = ok and seen.size() == 3 and ClubDancers.place_of(k % 3, k) == 0
		var last := [Vector3.INF, Vector3.INF, Vector3.INF]
		for i in 240:
			var ps := []
			for g in 3:
				var v := d.spot(g, k, i / 20.0)
				var p := Vector3(v.x, v.y, v.z)
				ps.append(p)
				if last[g] != Vector3.INF:
					fast = maxf(fast, p.distance_to(last[g]) * 20.0)
				elif k > 0:
					var e := d.spot(g, k - 1, 60.0)
					ok = ok and p.distance_to(Vector3(e.x, e.y, e.z)) < 0.01
				last[g] = p
				var on := (p.z > 4.8 and absf(p.x) < 3.9) or (p.z <= 4.8 and absf(p.x) < 0.75) or Vector2(p.x, p.z + 0.9).length() < 1.2
				off += 0 if on else 1
			near = minf(near, minf((ps[0] as Vector3).distance_to(ps[1]), minf((ps[1] as Vector3).distance_to(ps[2]), (ps[0] as Vector3).distance_to(ps[2]))))
	check(ok, "every track has its star, everybody has a place of her own, nobody jumps")
	check(fast < 1.7, "they walk (%.2f m/s at most)" % fast)
	check(off == 0, "always on the stage (%d samples off it)" % off)
	check(near > 0.6, "they pass each other with room (%.2f m)" % near)
	d.free()


func _words() -> void:
	check(ClubCrowd.seen_from(Vector3(0, 1.7, -25), Vector3(0, 0, -5)) and not ClubCrowd.seen_from(Vector3(0, 1.7, -25), Vector3(-9, 0, -3)) and ClubCrowd.seen_from(Vector3(0, 1.7, -14), Vector3(-9, 0, -3)), "from the street only people in line with the door are drawn")
	var c := DataLoader.load_json("res://data/crowd/chatter_club.json")
	var n := 0
	var long := 0
	for l: Dictionary in c.lines:
		n += 1
		for t: Variant in l.get("talk", [[0, l.get("say", "")]]):
			long = maxi(long, str(t[1]).length())
		for k: Variant in (l.who if l.who is Array else [l.who]):
			if not (c.names as Dictionary).has(k):
				check(false, "no name for " + str(k))
	check(n >= 50 and long <= 110, "%d lines and exchanges, the longest %d letters" % [n, long])


# Nobody stands in a table; the ways between places are free.
func _ways(cfg: Dictionary) -> void:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.2
	c.height = 1.3
	q.shape = c
	var bad := 0
	for d: Dictionary in cfg.people:
		var paths := []
		if not str(d.act).begins_with("sit"):
			paths.append([d.pos])
		if d.has("route"):
			paths.append(d.route)
		var stops: Array = d.get("stops", [])
		for i in stops.size():
			var from: Dictionary = d if i == 0 else stops[i - 1]
			if i == 0 and stops[-1].pos != d.pos:
				from = d
			paths.append([_stand(from)] + (stops[i].get("via", []) as Array) + [_stand(stops[i])])
		for path: Array in paths:
			for j in maxi(path.size() - 1, 1):
				var a := ClubCrowd._v(path[j])
				var b := ClubCrowd._v(path[mini(j + 1, path.size() - 1)])
				for s in 21:
					q.transform = Transform3D(Basis(), a.lerp(b, s / 20.0) + Vector3.UP * 0.95)
					var hit := space.intersect_shape(q, 1)
					if not hit.is_empty():
						bad += 1
						lines.append("      %s blocked at %s (%s -> %s)" % [str(d.id[0]), str(q.transform.origin.snappedf(0.1)), str(path[j]), str(path[mini(j + 1, path.size() - 1)])])
						break
	check(bad == 0, "ways free of furniture (%d blocked)" % bad)


static func _stand(d: Dictionary) -> Array:
	var o: Array = d.get("out", [0, 0, 0])
	return [float(d.pos[0]) + float(o[0]), float(d.pos[1]), float(d.pos[2]) + float(o[2])]


func _ears(cfg: Dictionary, music: Dictionary) -> void:
	var m := ClubMusic.new()
	add_child(m)
	m.setup(cfg.sound, music)
	var floor_ := m.hearing(Vector3(0, 1.7, -5))
	var lobby := m.hearing(Vector3(0, 1.7, -13))
	var door := m.hearing(Vector3(0, 1.7, -16.5))
	var street := m.hearing(Vector3(0, 1.7, -30))
	var back := m.hearing(Vector3(0, 1.7, 25))
	check(floor_.x > lobby.x and lobby.x >= door.x * 0.95 and door.x > street.x and street.x > 0.05, "louder the closer: floor %.2f, lobby %.2f, door %.2f, 15 m down the street %.2f" % [floor_.x, lobby.x, door.x, street.x])
	check(floor_.y > 15000.0 and door.y < 1500.0 and back.y < 200.0, "muffled outside: door %d Hz, behind the building %d Hz" % [int(door.y), int(back.y)])
	check(m.hearing(Vector3(0, 1.7, -120)).x == 0.0, "silent 100 m away")
	m.free()
