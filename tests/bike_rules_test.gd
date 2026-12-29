# BikeRulesTest - D-223: the riding rules without the game: everything bike_test checks in numbers, plus weight, brakes, grip per surface, the assists and what makes
# the seven bikes different (a table). Writes tests/_look/bike_rules.txt, last line "N failure(s)". Run headless: res://tests/bike_rules_test.tscn
# Depends on: BikeRules, BikeSurface, BikeMesh, BikePaint, BikeDirector, tests/bike_test.gd.
extends Node

const Old := preload("res://tests/bike_test.gd")
const DT := 1.0 / 60.0

var _out := PackedStringArray()
var _fails := 0
var _t: Dictionary


func _ready() -> void:
	var old: Node = Old.new()
	old._pure()
	_out.append_array(old._log)
	_fails = old._fails
	old.free()
	_t = BikeRules.tuning()
	_table()
	_weight()
	_brakes()
	_grounds()
	_assists()
	_look_numbers()
	_parked()
	await _saves()
	_out.append("%d failure(s)" % _fails)
	print("\n".join(_out))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/bike_rules.txt", FileAccess.WRITE)
	f.store_string("\n".join(_out))
	f.close()
	get_tree().quit(mini(_fails, 1))


func check(ok: bool, what: String) -> void:
	_fails += int(not ok)
	_out.append(("ok   " if ok else "FAIL ") + what)


# A bike already rolling at v m/s in the gear that suits it, clutch out.
func rolling(id: String, v: float, surface := "road", wet := 0.0) -> Dictionary:
	var b := BikeRules.bike(id)
	var s := BikeRules.new_state(50.0)
	s.speed = v
	s.gear = 1
	while int(s.gear) < BikeRules.gears(b) and BikeRules.top_mps(b, int(s.gear)) < v * 1.25:
		s.gear += 1
	s.free_rpm = v / BikeRules.top_mps(b, int(s.gear)) * float(b.redline_rpm)
	BikeSurface.apply(s, b, _t, surface, wet)
	return s


func tick(s: Dictionary, id: String, thr: float, brk: float, steer: float, rider := 0.0) -> void:
	var b := BikeRules.bike(id)
	BikeRules.step(s, b, _t, thr, brk, steer, rider, false, true, DT)
	BikeRules.chassis(s, b, _t, float(s.thr), BikeRules.braking(s, b), steer, true, 0.0, DT)


# Metres and seconds to stop from v.
func stop_from(id: String, v: float, surface := "road", wet := 0.0) -> Vector2:
	var s := rolling(id, v, surface, wet)
	var way := 0.0
	var n := 0
	while float(s.speed) > 0.3 and n < 1200:
		tick(s, id, 0.0, 1.0, 0.0)
		way += float(s.speed) * DT
		n += 1
	return Vector2(way, n * DT)


# Seconds from standing to v m/s, shifting at the redline (0.35 s clutch per shift, as a player does).
func sprint_to(id: String, v: float, surface := "road") -> float:
	var b := BikeRules.bike(id)
	var s := rolling(id, 0.0, surface)
	s.gear = 1
	s.clutch = 0.0
	s.free_rpm = float(b.idle_rpm)
	var shift := 0
	for i in 3600:
		if shift > 0:
			shift -= 1
			BikeRules.step(s, b, _t, 0.0, 0.0, 0.0, -1.0, true, true, DT)
			if shift == 0:
				s.gear += 1
			continue
		BikeRules.step(s, b, _t, 1.0, 0.0, 0.0, -1.0, false, true, DT)
		if float(s.speed) >= v:
			return i * DT
		if bool(s.limiter) or float(s.rpm) > float(b.redline_rpm) * 0.97:
			if int(s.gear) < BikeRules.gears(b):
				shift = 15
	return INF


func _table() -> void:
	var seen := {}
	for id: String in BikeRules.data().bikes:
		var lean := 0.0
		var s := rolling(id, 14.0)
		for i in 240:
			tick(s, id, 0.25, 0.0, 1.0)
			if lean == 0.0 and absf(float(s.lean)) > deg_to_rad(float(BikeRules.bike(id).lean_deg)) * 0.9:
				lean = i * DT
		var row := "%-13s 0-80 km/h %4.1f s, 80-0 %4.1f m, into the lean %.2f s, radius at 50 km/h %4.1f m, grass 0-60 %4.1f s" % [id, sprint_to(id, 22.2), stop_from(id, 22.2).x, lean,
			float(s.speed) / maxf(absf(float(s.yaw_rate)), 0.01), sprint_to(id, 16.7, "grass")]
		_out.append(row)
		seen[row.substr(14)] = true
		check(lean > 0.15 and lean < 1.3 and sprint_to(id, 22.2) < 9.0, "%s: reaches 80 km/h and leans in a believable time" % id)
	check(seen.size() == 7, "all seven ride differently")


func _weight() -> void:
	var s := rolling("bagger_1700", 14.0)
	var d := rolling("dirt_250", 14.0)
	for i in 15:
		tick(s, "bagger_1700", 0.3, 0.0, 1.0)
		tick(d, "dirt_250", 0.3, 0.0, 1.0)
	check(float(s.lean) / 31.0 < float(d.lean) / 46.0 * 0.7, "a quarter second into a turn the bagger has leaned %.0f of 31 deg, the dirt bike %.0f of 46" % [rad_to_deg(s.lean), rad_to_deg(d.lean)])
	var most := 0.0
	var last := float(s.lean)
	var step := 0.0
	for i in 200:
		tick(s, "bagger_1700", 0.3, 0.0, 1.0 if i < 100 else -1.0)
		most = maxf(most, absf(float(s.lean)))
		step = maxf(step, absf(float(s.lean) - last))
		last = float(s.lean)
	check(most <= deg_to_rad(31.7), "it never leans past its limit (%.1f deg)" % rad_to_deg(most))
	check(rad_to_deg(step) < 3.0, "flicking it side to side moves the lean by at most %.1f deg a tick" % rad_to_deg(step))
	var c := rolling("sport_600", 25.0)
	var first := 0.0
	for i in 12:
		tick(c, "sport_600", 0.3, 0.0, 1.0)
		first = maxf(first, float(c.yaw_rate))
	check(first > 0.0 and first < 0.2, "at 90 km/h a turn to the right starts with a hair of steering to the left (%.3f rad/s)" % first)


func _brakes() -> void:
	var s := rolling("sport_600", 25.0)
	tick(s, "sport_600", 0.0, 1.0, 0.0)
	var early := float(s.decel)
	var rear_first: bool = float(s.br) > float(s.bf)
	for i in 30:
		tick(s, "sport_600", 0.0, 1.0, 0.0)
	check(early < float(s.decel) * 0.5 and rear_first, "the brakes build up (%.1f, half a second later %.1f m/s2), the rear one first" % [early, s.decel])
	check(float(s.fork) > float(_t.susp_static) + 0.15, "the fork dives (%.2f of its travel)" % s.fork)
	var back := rolling("dirt_250", 14.0)
	for i in 40:
		tick(back, "dirt_250", 0.0, 1.0, 0.0, 1.0)
	check(float(back.lock) > 0.5 and float(back.decel) < 7.0, "leaning back: rear brake only, it locks (%.2f) and slows less (%.1f m/s2)" % [back.lock, back.decel])
	var e := rolling("cruiser_1200", 20.0)
	var r := rolling("cruiser_1200", 20.0)
	r.gear = 0
	for i in 60:
		tick(e, "cruiser_1200", 0.0, 0.0, 0.0)
		tick(r, "cruiser_1200", 0.0, 0.0, 0.0)
	check(float(e.speed) < float(r.speed) - 0.4, "engine braking: off the gas in gear %.1f m/s after a second, in neutral %.1f" % [e.speed, r.speed])


func _grounds() -> void:
	var road := stop_from("cafe_500", 16.7).x
	var wet := stop_from("cafe_500", 16.7, "road", 1.0).x
	var grass := stop_from("cafe_500", 16.7, "grass").x
	var soaked := stop_from("cafe_500", 16.7, "grass", 1.0).x
	check(road < wet and wet < grass and grass < soaked and soaked < road * 3.0, "stopping from 60 km/h: road %.1f m, wet %.1f, grass %.1f, wet grass %.1f" % [road, wet, grass, soaked])
	var d := stop_from("dirt_250", 16.7, "grass").x / stop_from("dirt_250", 16.7).x
	check(d < grass / road, "the dirt bike loses less on grass (x%.2f) than the cafe racer (x%.2f)" % [d, grass / road])
	var s := rolling("sport_600", 14.0, "grass")
	for i in 120:
		tick(s, "sport_600", 0.2, 0.0, 1.0)
	check(absf(float(s.lean)) < deg_to_rad(42.0), "on grass the sport bike leans less (%.0f deg) and runs wide" % rad_to_deg(s.lean))
	var spin := rolling("sport_600", 11.0, "grass")
	spin.gear = 1
	var worst := 0.0
	for i in 60:
		tick(spin, "sport_600", 1.0, 0.0, 0.0)
		worst = maxf(worst, float(spin.spin))
	check(worst > 0.15 and float(spin.skid) > 0.05, "full gas on grass spins the rear wheel (%.2f)" % worst)
	check(BikeSurface.of_body("Terrain", _t) == "grass" and BikeSurface.of_body("Paving", _t) == "road" and BikeSurface.of_body("Rug", _t) == "concrete", "the ground is known by its body")


# An ordinary player who just holds keys doesn't fall off: every mix of full gas / brake / steering, on every ground, wet or dry, for 6 s.
func _assists() -> void:
	var bad := PackedStringArray()
	var most := 0.0
	for id: String in BikeRules.data().bikes:
		for surface: String in _t.surfaces:
			for wet: float in [0.0, 1.0]:
				for plan: Array in [[0.0, 1.0, 0.0], [0.0, 1.0, 1.0], [1.0, 0.0, 1.0], [1.0, 0.0, 0.0]]:
					var s := rolling(id, 22.0 if plan[0] == 0.0 else 9.0, surface, wet)
					for i in 360:
						tick(s, id, plan[0], plan[1], plan[2] * (1.0 if i % 120 < 60 else -1.0))
						most = maxf(most, absf(float(s.pitch)))
						if BikeRules.pitch_crash(s, _t) != "":
							bad.append("%s %s %s" % [id, surface, plan])
							break
	check(bad.is_empty(), "holding gas, brake and steering on any ground never throws you off (most pitch %.0f deg) %s" % [rad_to_deg(most), " ".join(bad.slice(0, 4))])


# Which bikes stand where: the police bike only downtown and rarely, all others everywhere; an old save's bikes still load (the ids stayed).
func _parked() -> void:
	var here := {}
	var there := {}
	for x in 60:
		for y in 60:
			for spot: Array in [[here, Vector2(1874, -1500)], [there, Vector2(-3000, 2000)]]:
				var c := BikeRules.cell_bike(7, Vector2i(x, y), 8, spot[1])
				if not c.is_empty():
					spot[0][c.model] = int(spot[0].get(c.model, 0)) + 1
					if c.scheme >= (BikeRules.bike(c.model).schemes as Array).size():
						_fails += 1
	var all := 0
	for k: String in here:
		all += here[k]
	check(here.size() == 7 and there.size() == 6 and not there.has("patrol_900"), "parked bikes downtown %s, far away %s" % [here, there])
	check(float(here.patrol_900) / all < 0.12, "the police bike is rare downtown (%.0f %%)" % (100.0 * here.patrol_900 / all))
	for id: String in ["dirt_250", "moto_450", "cafe_500", "sport_600", "cruiser_1200"]:
		if not BikeRules.has_bike(id):
			check(false, "a saved %s still exists" % id)
	for id: String in BikeRules.data().bikes:
		var p := BikeMesh.points(id)
		check(BikeMesh.meshes(id) != null and p.has("seat") and p.has("stand_foot") and ResourceLoader.exists("res://assets/audio/bike_engine/%s_idle_on.ogg" % BikeRules.bike(id).engine),
			"%s has its model, points and engine sound; it stands %.0f deg over on its stand" % [id, rad_to_deg(atan2(p.stand_foot.y, absf(p.stand_foot.x)))])
	var a := BikePaint.condition("c3_4")
	check(a == BikePaint.condition("c3_4") and a != BikePaint.condition("c3_5"), "the same bike is worn the same on every PC, another one differently")


# A save from before D-223 loads, its bikes stand in the world and are saved the same again.
func _saves() -> void:
	var dir := BikeDirector.new()
	add_child(dir)
	var old := {"taken": ["c3_4", "c9_9"], "parked": {"c3_4": {"model": "cafe_500", "scheme": 2, "fuel": 3.5, "pos": [10.0, 0.5, -4.0], "yaw": 1.25, "tipped": false},
		"c9_9": {"model": "cruiser_1200", "scheme": 1, "fuel": 0.0, "pos": [2.0, 0.0, 7.0], "yaw": -2.0, "tipped": true}, "x1": {"model": "no_such_bike", "pos": [0, 0, 0]}}}
	dir.host_load(old, "zz")
	for id: String in dir._parked:
		dir._show_rec(id)
	await get_tree().process_frame
	var got: Dictionary = dir.host_save()
	(old.parked as Dictionary).erase("x1")
	var same: bool = got.parked.keys() == old.parked.keys()
	for id: String in old.parked:
		for k: String in old.parked[id]:
			same = same and str(got.parked[id][k]) == str(old.parked[id][k])
	var up := dir.get_node_or_null("B_c3_4")
	check(same and got.taken == old.taken, "a save from before loads and saves the same bikes: %s" % [got.parked.keys()])
	check(up != null and str(up.get_meta("display_name")) == "Ride the Union Pacific Cafe 500 (gas 27%)", "it stands there: %s" % (up.get_meta("display_name") if up else "nothing"))
	dir.queue_free()


func _look_numbers() -> void:
	check(absf(BikeRules.bar_angle(2.0, -1.4, 0.0, 1.5)) > 0.3 and absf(BikeRules.bar_angle(25.0, -0.6, 0.0, 1.5)) < 0.05, "bars turn far at walking pace, a hair at speed")
	check(BikeRules.bar_angle(20.0, 0.0, 1.5, 1.5) < 0.0, "and the other way while it tips in")
	check(BikeRules.wobble(0.0, 3.0) == 0.0 and BikeRules.wobble(12.0, 3.0) == 0.0 and absf(BikeRules.wobble(1.5, 0.8)) > 0.004, "a small sway only at walking pace")
