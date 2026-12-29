# StepMeter - D-221 N: true time of every physics step's scripts, cut by where a node stands in Main (marks before and after Zombies, Lairs, Players, Animals).
# Godot's own monitor gives the WORST step of each second, not the mean. Depends on: nothing. Used by net_split_run.gd.
extends RefCounted

const PARTS := ["Zombies", "Lairs", "Players", "PhysProps"]
var sums := {}
var worst := {}
var steps := 0
var over := 0            # steps over 16 ms
var _t := {}
var _all := PackedFloat32Array()


class Mark extends Node:
	var hit: Callable

	func _physics_process(_d: float) -> void:
		hit.call()


func attach(main: Node) -> void:
	_mark(main, 0, -100000, func() -> void: _t["all"] = Time.get_ticks_usec())
	for p: String in PARTS:
		var n := main.get_node_or_null(p)
		if n:
			_mark(main, n.get_index(), 0, func() -> void: _t[p] = Time.get_ticks_usec())
			_mark(main, n.get_index() + 1, 0, func() -> void: _add(p))
	_mark(main, -1, 100000, func() -> void:
		var ms := _add("all")
		steps += 1
		_all.append(ms)
		over += 1 if ms > 16.0 else 0)


func _mark(main: Node, at: int, prio: int, hit: Callable) -> void:
	var m := Mark.new()
	m.hit = hit
	m.process_physics_priority = prio
	main.add_child(m)
	if at >= 0:
		main.move_child(m, at)


func _add(p: String) -> float:
	var ms := (Time.get_ticks_usec() - int(_t.get(p, Time.get_ticks_usec()))) / 1000.0
	sums[p] = float(sums.get(p, 0.0)) + ms
	worst[p] = maxf(float(worst.get(p, 0.0)), ms)
	return ms


func clear() -> void:
	sums.clear()
	worst.clear()
	steps = 0
	over = 0
	_all.clear()


func text() -> String:
	if steps == 0:
		return "no steps"
	_all.sort()
	var t := "scripts in a physics step %.2f ms, 95 %% under %.2f, worst %.1f, %d of %d over 16 ms (mean / worst:" % [sums.all / steps, _all[int(steps * 0.95)], worst.all, over, steps]
	for p: String in PARTS:
		if sums.has(p):
			t += " %s %.2f / %.1f," % [p, sums[p] / steps, worst[p]]
	return t.trim_suffix(",") + ")"
