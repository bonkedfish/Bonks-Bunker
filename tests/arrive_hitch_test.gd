# ArriveHitchTest - D-216: the player runs at 6 m/s from 110 m away up to the casino's and the club's door and inside while the crowd, lights and
# sounds are made; no frame over 60 ms, and what was new around the slow ones. Result tests/_look/arrive_hitch.txt.
# Depends on: tests/look_bench.gd, both landmarks.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node
var _new := {}
var _old := {}
var _run := ""
var _slow := []
var _frames := 0


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz arrive", "arrive")
	b.hour(21.0)
	get_tree().node_added.connect(func(n: Node) -> void:
		var k := (n.get_script() as Script).resource_path.get_file() if n.get_script() else n.get_class()
		_new[k] = int(_new.get(k, 0)) + 1)
	await _arrive("casino", Vector3(-214.7, 0, -1830.3), Vector3(-1, 0, 0), [Vector3(-110, 0, -31), Vector3(0, 0, -31), Vector3(0, 0, -21), Vector3(0, 0, 2)])
	await _arrive("club", Vector3(1874.0, 0, -1433.0), Vector3.ZERO, [Vector3(-125, 0, 0), Vector3(-18, 0, 0)])
	b.finish("arrive_hitch.txt")


func _arrive(label: String, at: Vector3, _side: Vector3, way: Array) -> void:
	await b.go(at + (way[0] as Vector3) + Vector3.UP * 150.0)
	await get_tree().create_timer(6.0).timeout
	b.me.set_physics_process(false)
	_slow = []
	_frames = 0
	_run = label
	var p: Vector3 = at + (way[0] as Vector3)
	for i in range(1, way.size()):
		var to: Vector3 = at + (way[i] as Vector3)
		while Vector2(to.x - p.x, to.z - p.z).length() > 0.2:
			await get_tree().process_frame
			p = p.move_toward(to, 6.0 * minf(get_process_delta_time(), 0.1))
			b.me.global_position = Vector3(p.x, b.ground_y(p) + 0.1, p.z)
			b.look(b.me.global_position + Vector3.UP * 1.6, Vector3(at.x, b.me.global_position.y + 1.6, at.z))
	await get_tree().create_timer(5.0).timeout
	_run = ""
	b.me.set_physics_process(true)
	_slow.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var worst: float = _slow[0][0] if _slow else 0.0
	b.check(worst < 60.0, "%s: worst frame %.0f ms, %d of %d frames over 25 ms" % [label, worst, _slow.size(), _frames])
	for e: Array in _slow.slice(0, 6):
		b.lines.append("  %.0f ms at %s, new: %s" % e)


func _process(delta: float) -> void:
	if _run != "":
		_frames += 1
		if delta > 0.025:
			_slow.append([delta * 1000.0, b.me.global_position.snappedf(1.0), str(_old).left(200) + " | " + str(_new).left(300)])
	_old = _new
	_new = {}
