# SpikeProbe - stands still in the street for 110 s and logs every slow frame (over 21 ms) with the nodes that were added or
# removed around it. Once a steady stutter runs, it stops one system at a time (2.4 s each) to see which one ends it.
# Result: tests/_look/spike_probe.txt. Depends on: scenes/main.tscn, SaveStore.
extends Node

const SECS := 110.0

var _log := PackedStringArray()
var _on := false
var _t := 0.0
var _new := {}  # "+Name(Class script)" -> count, this frame and the one before
var _old := {}
var _main: Node
var _recent: Array[float] = []
var _systems: Array[Node] = []
var _at := -1
var _next := 0.0
var _was := 0


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.world_picker.choose_new("zz spike")
	_main._on_host_pressed()
	await get_tree().create_timer(12.0).timeout
	get_tree().node_added.connect(func(n: Node) -> void: _note("+", n))
	get_tree().node_removed.connect(func(n: Node) -> void: _note("-", n))
	_on = true


func _note(sign: String, n: Node) -> void:
	var s: Script = n.get_script()
	var p := n.get_parent()
	var k := "%s%s(%s) in %s" % [sign, n.name if s else n.get_class(), s.resource_path.get_file() if s else "", p.name if p else ""]
	_new[k] = int(_new.get(k, 0)) + 1


func _process(delta: float) -> void:
	if not _on:
		return
	_t += delta
	if delta > 0.021:
		_log.append("%.2f s: %.1f ms, scripts %.1f, physics %.1f %s" % [_t, delta * 1000.0,
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			_names(_old) + " | " + _names(_new)])
		_recent.append(_t)
	_old = _new
	_new = {}
	if _at < 0 and _recent.size() >= 5 and _t - _recent[-4] < 4.5:
		for n in _main.get_children():
			_systems.append(n)
		_step()
	elif _at >= 0 and _at < _systems.size() and _t > _next:
		_step()
	if _t > SECS:
		_on = false
		var f := FileAccess.open("res://tests/_look/spike_probe.txt", FileAccess.WRITE)
		f.store_string("\n".join(_log))
		f.close()
		SaveStore.delete(_main.saves.world_slug)
		get_tree().quit()


func _step() -> void:
	if _at >= 0:
		_systems[_at].process_mode = _was as Node.ProcessMode
	_at += 1
	while _at < _systems.size() and not is_instance_valid(_systems[_at]):
		_at += 1
	if _at >= _systems.size():
		_log.append("--- all systems tried")
		return
	_was = _systems[_at].process_mode
	_systems[_at].process_mode = Node.PROCESS_MODE_DISABLED
	_next = _t + 2.4
	var s: Script = _systems[_at].get_script()
	_log.append("--- %.2f s: stopping %s (%s)" % [_t, _systems[_at].name, s.resource_path.get_file() if s else _systems[_at].get_class()])


func _names(d: Dictionary) -> String:
	var out := PackedStringArray()
	for k: String in d.keys().slice(0, 14):
		out.append(k + (" x%d" % d[k] if d[k] > 1 else ""))
	return ", ".join(out)
