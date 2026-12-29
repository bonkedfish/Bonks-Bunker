# HouseRulesTest - D-221: weapons put away in the casino, headless and without the map: the zone's edges (door, walls, roof, no flicker on
# the doorstep), hostiles kept out, and WeaponHolder with a stand-in player: nothing drawn, no shot, no swing, back on leaving.
# Writes "N failure(s)" to tests/_look/house_rules.txt. The co-op side: tests/casino_coop_test.tscn (PC). Depends on: SafeZones, WeaponHolder.
extends Node

var fails := 0
var lines := PackedStringArray()


class FakePlayer:
	extends CharacterBody3D
	var away := false
	var is_local := false
	var riding := false
	func weapons_away() -> bool: return away
	func eye_position() -> Vector3: return global_position


class FakeCombat:
	extends Node
	var hits := 0
	func host_melee(_a, _b, _c, _d, _e) -> void: hits += 1
	func host_fire(_a, _b, _c, _d, _e, _f = false, _g = 0.0) -> void: hits += 1


func _ready() -> void:
	var lms := Node3D.new(); lms.name = "Landmarks"; add_child(lms)
	var z := SafeZones.new(); z.name = "SafeZones"; add_child(z)
	var hall := Node3D.new(); hall.name = "casino"; hall.position = Vector3(500, 40, -300); hall.rotation.y = 0.4
	lms.add_child(hall)
	var at := func(x: float, y: float, zz: float) -> Vector3: return hall.to_global(Vector3(x, y, zz))
	check(z.weapons_line(at.call(0, 1, 0)) != "", "in the hall: away (%s)" % z.weapons_line(at.call(0, 1, 0)))
	check(z.weapons_line(at.call(14.5, 0.2, 19.5)) != "", "in the far corner: away")
	check(z.weapons_line(at.call(0, 0.2, -21)) == "", "under the canopy: kept")
	check(z.weapons_line(at.call(0, 7.4, 0)) == "", "on the roof: kept")
	check(z.weapons_line(at.call(0, 0.2, -20.3)) == "" and z.weapons_line(at.call(0, 0.2, -20.3), 0.6) != "", "doorstep: only for one already in")
	check(z.contains(at.call(3, 0.2, 3)) and not z.contains(at.call(0, 0.2, -23)), "hostiles stay out of the hall, not off the lot")
	var combat := FakeCombat.new(); combat.add_to_group("combat_world"); add_child(combat)
	var p := FakePlayer.new()
	var w := WeaponHolder.new(); p.add_child(w); add_child(p)
	w._defs[0] = WeaponDB.get_weapon("bat_baseball") if WeaponDB.has_weapon("bat_baseball") else WeaponDB.get_weapon("fists")
	var step := func(flags: int, n: int) -> void:
		for i in n:
			w.host_step(flags, 0.0, 0.0, 0.0, 1.0 / 60.0, false)
	step.call(0, 30)
	var drawn := w.net_weapon
	check(drawn != "", "outside: %s in hand" % drawn)
	step.call(WeaponHolder.FLAG_FIRE, 1)  # a swing begun on the doorstep
	p.away = true
	step.call(WeaponHolder.FLAG_FIRE, 90)
	step.call(0, 5); step.call(WeaponHolder.FLAG_FIRE | WeaponHolder.FLAG_SLOT3, 90)
	check(w.net_weapon == "" and w.net_mesh == "" and not w.net_armed, "inside: empty hands for everybody")
	check(combat.hits == 0, "inside: nothing lands (%d)" % combat.hits)
	p.away = false
	step.call(0, 40)
	check(w.net_weapon == drawn, "outside again: %s back" % w.net_weapon)
	step.call(WeaponHolder.FLAG_FIRE, 90)
	check(combat.hits > 0, "and it works")
	lines.append("%d failure(s)" % fails)
	var f := FileAccess.open("res://tests/_look/house_rules.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines)); f.close()
	get_tree().quit()


func check(ok: bool, what: String) -> void:
	lines.append(("ok   " if ok else "FAIL ") + what)
	print(lines[-1])
	fails += 0 if ok else 1
