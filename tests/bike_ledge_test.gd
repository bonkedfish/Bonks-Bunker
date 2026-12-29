# BikeLedgeTest - D-221: BikeGround on made-up ground: ledges of 5-24 cm are rolled over at every speed without a crash and
# with little speed lost, also slanting ones and road joints; 40 cm and up, walls and posts still stop the bike (a crash
# when fast). Prints and writes tests/_look/bike_ledge.txt, last line "N failure(s)". Depends on: BikeGround, BikeRules.
extends Node3D

const BikeGround := preload("res://scripts/vehicles/bike_ground.gd")
const DT := 1.0 / 60.0

var _out := PackedStringArray()
var _fails := 0
var _z := 0.0


func _ready() -> void:
	var cases: Array = []
	for h: float in [0.05, 0.1, 0.15, 0.2, 0.24]:
		for v: float in [2.0, 6.0, 15.0, 28.0, 45.0]:
			cases.append(["ledge up", h, v, 0.0, true])
	for h: float in [0.15, 0.24]:
		cases.append(["ledge down", -h, 28.0, 0.0, true])
		cases.append(["slanting 60 deg", h, 20.0, 60.0, true])
		cases.append(["backwards", h, -1.4, 0.0, true])
	for h: float in [0.4, 0.6, 1.2, 3.0]:
		for v: float in [2.0, 15.0, 45.0]:
			cases.append(["wall", h, v, 0.0, false])
	for c: Array in cases:
		c.append(_build(c[1], c[3]))
	for i in 3:
		await get_tree().physics_frame
	for c: Array in cases:
		_run(c)
	_out.append("%d failure(s)" % _fails)
	print("\n".join(_out))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/bike_ledge.txt", FileAccess.WRITE)
	f.store_string("\n".join(_out))
	f.close()
	get_tree().quit()


# Level ground for x < 0, a step of h (its edge turned by deg) at x = 0. Returns the lane's z.
func _build(h: float, deg: float) -> float:
	_z += 60.0
	for part: Array in [[Vector3(-100, 0, 0), 0.0], [Vector3(100, h, 0), deg]]:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(200, 4, 50)
		cs.shape = box
		body.add_child(cs)
		add_child(body)
		var b := Basis(Vector3.UP, deg_to_rad(90.0 - part[1])) if part[1] > 0.0 else Basis()
		body.transform = Transform3D(b, Vector3(0, (part[0] as Vector3).y - 2.0, _z) + b * Vector3((part[0] as Vector3).x, 0, 0))
		if h < 0.0 and part[1] == 0.0 and (part[0] as Vector3).x > 0.0:
			body.position.x = 100.0
	return _z


func _run(c: Array) -> void:
	var rider := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	rider.add_child(cs)
	rider.floor_snap_length = 0.35
	add_child(rider)
	var speed: float = c[2]
	var fwd := Vector3(signf(speed), 0, 0)
	if speed < 0.0:
		fwd = Vector3(-1, 0, 0)  # the bike points away from the ledge and rolls back onto it
	rider.position = Vector3(-maxf(absf(speed) * 0.2, 1.5), 0.02, c[5])
	rider.velocity = Vector3.DOWN
	rider.move_and_slide()
	var ground := BikeGround.new()
	var crash := ""
	var v := speed
	var highest := 0.0
	var ticks := ceili(6.0 / absf(speed) / DT) + 30
	for i in ticks:
		var before := v
		var after := ground.move(rider, fwd, v, 9.8, DT)
		highest = maxf(highest, rider.position.y - maxf(c[1], 0.0))
		if crash == "":
			crash = BikeRules.impact_crash(absf(before), after * signf(before), BikeRules.tuning())
		v = clampf(after, minf(before, 0.0), maxf(before, 0.0))
		if crash != "" or absf(v) < 0.05:
			break
	var over := rider.position.x > 1.0 and absf(rider.position.y - c[1]) < 0.06
	var good: bool = (over and crash == "" and absf(v) > absf(speed) * 0.85 and highest < 0.08) if c[4] else (not over and (crash != "" or absf(speed) < 10.0))
	_fails += int(not good)
	_out.append("%s %-16s %5.2f m at %5.1f m/s: %s, %s, speed left %.1f, end x %.1f y %.2f, hop %.2f" % ["ok  " if good else "FAIL", c[0], c[1], speed,
		"over it" if over else "not over", "no crash" if crash == "" else "crash", v, rider.position.x, rider.position.y, highest])
	rider.queue_free()
	remove_child(rider)
