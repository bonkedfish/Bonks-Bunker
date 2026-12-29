# StormHazardTest — D-224 W: the dangerous weathers. Pure: how often they come (thousands of simulated hours), never early in a world, never two together; what acid,
# radiation and cold do and how armor helps; iodine; the tornado's way (the same on every PC, away from the bunker, past the player), its wind and shelter; puddles.
# Then a small yard with a real player, a house and a zombie: acid burns outside and eats the armor, a roof saves, puddles burn after the rain, radiation adds up and
# iodine takes it away, the dead get faster and glow and are put back, snow chills, the tornado pulls and hurts outside and not behind walls, warnings, save and load.
# Run headless: res://tests/storm_hazard_test.tscn. Result: tests/_look/storm_hazard.txt ("N failure(s)"). Depends on: scenes/player.tscn, scenes/zombie.tscn, WeatherDirector.
extends Node3D

const HOUSE := Vector3(60, 0, 0)

var _log := PackedStringArray()
var _fails := 0


func _ready() -> void:
	_schedule()
	_people()
	_tornado()
	await _yard()
	_log.append("%d failure(s)" % _fails)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/storm_hazard.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	print("%d failure(s)" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _schedule() -> void:
	var t := WeatherRules.tuning()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var hours := 0.0
	var count := {}
	var time := {}
	var earliest := INF
	var closest := INF
	for world in 300:
		var age := 0.0
		var since := INF
		var s := "clear"
		while age < 6.0 * 3600.0:
			var d := WeatherRules.duration_s(s, rng, t)
			time[s] = float(time.get(s, 0.0)) + d
			age += d
			since = 0.0 if WeatherRules.is_danger(s, t) else since + d
			var next := WeatherRules.pick_next(s, rng, t, {"age_s": age, "since_danger_s": since, "night": 0.3, "season": "summer"})
			if WeatherRules.is_danger(next, t):
				earliest = minf(earliest, age)
				closest = minf(closest, since)
			count[next] = int(count.get(next, 0)) + 1
			s = next
		hours += age / 3600.0
	var danger := 0
	for s: String in ["acid", "radiation", "tornado"]:
		danger += int(count.get(s, 0))
	var a_hour := danger / hours
	_check(a_hour > 0.75 and a_hour < 1.15, "dangerous weather %.2f times an hour (acid %d, radiation %d, tornado %d in %d h)" % [a_hour, count.acid, count.radiation, count.tornado, int(hours)])
	_check(earliest >= 20.0 * 60.0, "none in a world's first 20 minutes (earliest %.0f min)" % (earliest / 60.0))
	_check(closest >= 34.0 * 60.0, "never two close together (at least %.0f min between)" % (closest / 60.0))
	_check(count.snow > 0 and count.ash > 0 and float(time.clear) > 0.4 * hours * 3600.0, "ash and snow come too, clear stays the usual weather (%.0f %%)" % (time.clear / hours / 36.0))
	_check(WeatherRules.weight_of("tornado", t, {"age_s": 1e5, "since_danger_s": 1e5, "season": "winter"}) == 0.0, "no tornado in winter")
	for s: String in WeatherRules.STATES:
		_check(t.states.has(s) and WeatherRules.air_levels(s, t).size() == 5 and WeatherRules.title(s, t) != "", "state %s is complete" % s)


func _people() -> void:
	var t := HazardRules.tuning()
	var bare := HazardRules.exposure("acid", [], t)
	var clad := HazardRules.exposure("acid", ["helmet_moto", "chest_leather", "legs_moto"], t)
	_check(bare == 1.0 and clad < 0.5 and clad >= 0.3 - 0.0001, "motorcycle leathers keep %.0f %% of the acid off" % ((1.0 - clad) * 100.0))
	var down := 100.0 / HazardRules.acid_damage(1.0, 1.0, 1.0, t)
	_check(down > 80.0 and down < 150.0, "bare skin: %.0f s of acid from full health to the ground" % down)
	_check(is_equal_approx(HazardRules.acid_on_zombie(1.0, 1.0, 35.0, 100.0, t), 0.0) and HazardRules.acid_on_zombie(1.0, 1.0, 100.0, 100.0, t) > 0.0, "acid never kills a zombie by itself")
	_check(HazardRules.acid_wear(1.0, 1.0, 240.0, false, t) > 0.75 and HazardRules.acid_wear(1.0, 1.0, 240.0, false, t) < 0.9, "four minutes of acid cost armor %.0f %%" % ((1.0 - HazardRules.acid_wear(1.0, 1.0, 240.0, false, t)) * 100.0))
	var a := HazardRules.acid_left(0.0, 1.0, 1.0, t)
	var secs := 0
	while a > 0.0:
		a = HazardRules.acid_left(a, 0.0, 1.0, t)
		secs += 1
	_check(secs > 120 and secs < 300, "puddles burn for %d s after the rain" % secs)
	var d := EffectRules.defs()
	var active := EffectRules.add({}, "radiation", 3.0, d)
	_check(EffectRules.mods(EffectRules.strengths(active, d), d).hurt_per_second > 0.0 and not EffectRules.vomit(EffectRules.strengths(active, d), d).is_empty(), "three doses of radiation hurt and turn the stomach")
	active = EffectRules.cure(active, "radiation", 2.5, d)
	_check(EffectRules.level(active.radiation, d.radiation) < 0.51 and EffectRules.mods(EffectRules.strengths(active, d), d).hurt_per_second == 0.0, "iodine takes two and a half away")
	_check(EffectRules.cure(active, "radiation", 1.0, d).is_empty(), "and one more all of it")
	for id: String in ["radiation", "acid_burns", "chilled"]:
		_check(EffectRules.has_effect(id) and HudIcons.COLORS.has(id), "effect %s has its icon" % id)


func _tornado() -> void:
	var t: Dictionary = HazardRules.tuning().tornado
	var bunker := Vector2(-41.8, 0.4)
	var near_ok := true
	var away_ok := true
	var same := true
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	for i in 200:
		a.seed = i
		b.seed = i
		var me := Vector2(a.randf_range(-3000, 5000), a.randf_range(-2000, 1500)) if i % 4 else bunker  # every fourth: he stands on the bunker
		b.state = a.state
		var p := TornadoRules.plan(a, me, bunker, 450.0, t)
		var q := TornadoRules.plan(b, me, bunker, 450.0, t)
		same = same and p == q and TornadoRules.at(p, 100.0, t) == TornadoRules.at(q, 100.0, t)
		away_ok = away_ok and TornadoRules.nearest(p, bunker, t) >= 449.0
		if me.distance_to(bunker) > 900.0:
			near_ok = near_ok and TornadoRules.nearest(p, me, t) < 340.0
	_check(same, "the same plan and place on every PC")
	_check(away_ok, "never nearer than 450 m to the bunker of a new world")
	_check(near_ok, "it passes within sight of the player")
	_check(TornadoRules.strength(0.0, t) == 0.0 and TornadoRules.strength(60.0, t) == 1.0 and TornadoRules.strength(TornadoRules.seconds(t), t) == 0.0, "it comes down and goes back up")
	_check(float(WeatherRules.tuning().states.tornado.minutes[0]) * 60.0 >= TornadoRules.seconds(t), "its weather lasts as long as it does")
	var w0 := TornadoRules.wind(Vector2(130, 0), 1.0, t)
	var w1 := TornadoRules.wind(Vector2(60, 0), 1.0, t)
	var w2 := TornadoRules.wind(Vector2(18, 0), 1.0, t)
	var w3 := TornadoRules.wind(Vector2(6, 0), 1.0, t)
	_check(w0 == Vector3.ZERO and w1.x < 0.0 and w1.z < 0.0 and w1.length() < 4.0 and w2.length() > 7.0 and w3.y > 5.0,
		"wind: none at 130 m, %.1f m/s in and round at 60, %.1f at 18, lifted inside" % [w1.length(), w2.length()])
	_check(TornadoRules.hurt(50.0, 1.0, t) == 0.0 and TornadoRules.hurt(5.0, 1.0, t) > 10.0, "debris hurts near it only")
	_check(TornadoRules.sheltered(true, 7, t) and not TornadoRules.sheltered(true, 2, t) and not TornadoRules.sheltered(false, 8, t), "a canopy is no shelter, a room is")
	var wet := 0
	for x in 60:
		for z in 60:
			wet += 1 if HazardRules.puddle_at(Vector2(x * 0.7, z * 0.7), 1.0) else 0
	_check(wet > 100 and wet < 2200 and not HazardRules.puddle_at(Vector2(3, 3), 0.0), "puddles cover %.0f %% of the road" % (wet / 36.0))


# --- a yard with a real player --------------------------------------------------------------------------------------------

func _yard() -> void:
	_box("Paving", Vector3(400, 1, 400), Vector3(0, -0.5, 0))
	_box("Roof", Vector3(8, 0.3, 8), HOUSE + Vector3(0, 3.2, 0))
	for k in 4:
		var side := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 4.0)
		_box("Wall%d" % k, Vector3(8, 3.2, 0.3) if k % 2 == 0 else Vector3(0.3, 3.2, 8), HOUSE + side * 4.0 + Vector3.UP * 1.6)
	var clock := NetClock.new()
	clock.name = "NetClock"
	add_child(clock)
	var season := SeasonDirector.new()
	season.name = "Season"
	add_child(season)
	var w := WeatherDirector.new()
	w.name = "Weather"
	add_child(w)
	var me: Node3D = load("res://scenes/player.tscn").instantiate()
	me.name = "1"
	add_child(me)
	await _wait(0.3)
	me.global_position = Vector3(0, 0.1, 0)
	me.inventory.host_equip(me.inventory.host_add_gear({"id": "chest_kevlar", "rarity": "standard", "cond": 1.0, "mods": [], "perk": ""}), "chest")
	_check(w.is_outside(me.global_position) and not w.is_outside(HOUSE), "the yard is outside, the house is not")
	# acid
	_go(w, "acid")
	w.hazards._gear_in = 2.0
	await _wait(4.2)
	var hp: float = me.health.current
	_check(hp < 98.0 and hp > 92.0, "4 s of acid rain: %.1f health" % hp)
	_check(me.effects.net_effects.has("acid_burns"), "acid burns show in the status bar")
	_check(float(me.inventory.equipped("chest").cond) < 1.0, "the vest wears: %.4f" % float(me.inventory.equipped("chest").cond))
	me.global_position = HOUSE + Vector3.UP * 0.1
	await _wait(1.2)
	hp = me.health.current
	await _wait(2.2)
	_check(is_equal_approx(me.health.current, hp), "under a roof nothing burns")
	# puddles afterwards
	_go(w, "clear")
	w.wet = Vector2(1.0, 1.0)
	w.acid_ground = 1.0
	var pud := Vector3.INF
	for i in 4000:
		var p := Vector2(-40.0 + (i % 80) * 0.5, -20.0 + (i / 80) * 0.5)
		if HazardRules.puddle_at(p, 0.98):
			pud = Vector3(p.x, 0.1, p.y)
			break
	me.global_position = pud
	await _wait(2.3)
	_check(me.health.current < hp - 0.5, "standing in a green puddle burns (%.1f -> %.1f)" % [hp, me.health.current])
	w.acid_ground = 0.0
	# radiation
	_go(w, "radiation")
	var z: Node = load("res://scenes/zombie.tscn").instantiate()
	z.name = "Zombie0"
	z.net_enemy = "zombie_shambler"
	add_child(z)
	z.setup(EnemyDB.get_enemy("zombie_shambler"), 5.0, 1.0)
	z.activate(Vector3(12, 0.1, 0))
	await _wait(5.2)
	var lv: float = me.effects.host_level("radiation")
	_check(lv > 0.07 and lv < 0.15, "5 s in a radiation storm: %.2f doses" % lv)
	_check(is_equal_approx(z.storm_speed, 1.25) and is_equal_approx(z.health.damage_mult, 0.65), "the dead outside: %.2f x as fast, %.2f x the damage" % [z.storm_speed, z.health.damage_mult])
	var glows := false
	for m: Node in z.body.find_children("*", "MeshInstance3D", true, false):
		glows = glows or (m as MeshInstance3D).material_overlay != null
	_check(glows, "and they glow")
	me.effects.host_add("radiation", 2.0)
	me.inventory.host_add("iodine_tablets", 1)
	me.velocity = Vector3.ZERO
	me.item_use.request("iodine_tablets")
	await _wait(2.0)
	_check(me.effects.host_level("radiation") < 0.4 and me.inventory.count("iodine_tablets") == 0, "iodine tablets: %.2f doses left" % me.effects.host_level("radiation"))
	_go(w, "clear")
	await _wait(0.4)
	_check(z.storm_speed == 1.0 and z.health.damage_mult == 1.0 and not WeatherDead.storming, "storm over: the dead are as slow as before")
	# cold
	_go(w, "snow")
	await _wait(3.2)
	_check(me.effects.net_effects.has("chilled"), "snow chills")
	me.global_position = HOUSE + Vector3.UP * 0.1
	await _wait(4.0)
	_check(not me.effects.net_effects.has("chilled"), "a roof warms you up again")
	w.fallen_snow = 0.42
	await _wait(0.2)
	_check(season.lying() > 0.35 and WeatherDirector.step_db < -6.0 and w.hearing_mult() < 0.9, "snow lies, steps are quiet")
	# tornado
	_go(w, "tornado")
	_check(Tornado.active != null, "the tornado is on its way")
	me.global_position = Vector3(0, 0.1, 0)
	_stand(w, Vector2(20, 0))
	me.health.current = 100.0
	var highest := 0.0
	var moved := Vector3.ZERO
	for i in 240:
		await get_tree().physics_frame
		highest = maxf(highest, me.global_position.y)
		moved = me.global_position
	_check(moved.length() > 8.0 and highest > 2.0, "outside it takes you: %.0f m away, %.1f m up" % [moved.length(), highest])
	_check(me.health.current < 85.0, "and beats you up: %.0f health" % me.health.current)
	me.health.current = 100.0
	me.velocity = Vector3.ZERO
	me.global_position = HOUSE + Vector3.UP * 0.1
	_stand(w, Vector2(HOUSE.x + 5.0, HOUSE.z))
	z.global_position = Vector3(HOUSE.x + 7.0, 0.1, 6.0)
	await _wait(0.5)  # (shelter is looked at three times a second)
	me.global_position = HOUSE + Vector3.UP * 0.1
	await _wait(3.0)
	_check(me.global_position.distance_to(HOUSE) < 1.0 and me.health.current > 99.0, "behind walls nothing happens (%.2f m, %.0f)" % [me.global_position.distance_to(HOUSE), me.health.current])
	_check(z.health.is_dead(), "the dead it runs over are gone")
	var stood := w.tornado.here
	w.request_mode("clear")
	await _wait(1.0)
	_check(Tornado.active != null and w.tornado.power < 0.99 and w.tornado.here.distance_to(stood) < 20.0, "another weather: it goes back up from where it is")
	w.tornado._lift = 0.05
	await _wait(0.2)
	_check(Tornado.active == null, "gone")
	# warning and memory
	w.request_mode("auto")
	w._next = "acid"
	w._left = 44.0
	await _wait(0.2)
	_check(w.coming == "acid" and w.state != "acid", "acid is announced before it comes")
	w._left = 0.05
	await _wait(0.3)
	_check(w.state == "acid" and w.coming == "", "and then it comes")
	w._age_s = 5000.0
	var kept := w.host_save_state()
	w.host_load_state({})
	_check(w._age_s == 0.0, "a new world starts young")
	w.host_load_state(JSON.parse_string(JSON.stringify(kept)))
	_check(w._age_s == 5000.0 and w._since_danger < 1.0, "age and last storm come back from the save")


func _go(w: WeatherDirector, state: String) -> void:
	w.request_mode(state)
	w.levels = WeatherRules.levels(state, w._t)
	w.air = WeatherRules.air_levels(state, w._t)
	w._strike_in = 1.0e9  # no lightning in this test


# Puts the funnel at a place and holds the time there as good as still.
func _stand(w: WeatherDirector, at: Vector2) -> void:
	var t: Dictionary = HazardRules.tuning().tornado
	w.tornado.begin(PackedFloat32Array([0.0, 0.0, 0.0, 0.0]), 100.0)
	var off := TornadoRules.at(w.tornado.plan, 101.5, t) - at
	w.tornado.begin(PackedFloat32Array([-off.x, -off.y, 0.0, 0.0]), 100.0)


func _wait(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


func _box(n: String, size: Vector3, at: Vector3) -> void:
	var b := StaticBody3D.new()
	b.name = n
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	add_child(b)
	b.position = at


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	_log.append(("PASS " if ok else "FAIL ") + what)
	print("STORM: " + _log[-1])
