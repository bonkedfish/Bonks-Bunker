# GroundLook — the ground and the paving edges up close (user report 2026-12-02: roads / sidewalks look like they
# float beside the grass; the ground texture doesn't look real) and the cold-breath puffs. Shots from the street
# spot (standing in the grass by the sidewalk, looking along the edge and down at it), the open ground near / far
# at the country spot, and a cold morning with the breath on. Results: tests/_look/ground_result_<tag>.txt;
# ground_<view>_<tag>.png (tag = the "tag" export var: before / after). Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")

@export var tag := "before"
var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz ground " + tag, "ground")
	b.hour(15.0)
	var v: Array = await b.spot("street")
	var eye: Vector3 = v[0]
	var fwd: Vector3 = (v[1] - v[0]) * Vector3(1, 0, 1)
	fwd = fwd.normalized()
	var side := fwd.cross(Vector3.UP)
	# stand in the yard beside the road (past curb, parkway and sidewalk) and look back at the paving edge
	var yard := eye + side * 10.5
	await b.go(yard + Vector3.UP * 2.0)
	var spot := Vector3(yard.x, float(b.ground_y(yard)) + 1.6, yard.z)
	await b.shot("edge_along_%s" % tag, spot + fwd * -3.0, spot + fwd * 10.0 - side * 3.0 + Vector3.DOWN * 1.4)
	await b.shot("edge_down_%s" % tag, spot, spot - side * 3.5 + Vector3.DOWN * 1.6)
	await b.shot("edge_low_%s" % tag, spot + Vector3.DOWN * 1.2, spot - side * 6.0 + fwd * 4.0 + Vector3.DOWN * 1.3)
	var c: Array = await b.spot("country")
	var ce: Vector3 = c[0]
	await b.shot("ground_near_%s" % tag, ce, ce + Vector3(3, -1.6, 2))
	await b.shot("ground_mid_%s" % tag, ce, ce + Vector3(25, -2.0, 18))
	await b.shot("ground_far_%s" % tag, ce + Vector3(0, 6, 0), ce + Vector3(120, -4, 80))
	# breath: a cold morning, the camera is the player's own head
	b.hour(6.5)
	var amb: Node = null
	for n: Node in get_tree().root.find_children("*", "Node", true, false):
		if n.get("breath") is Array:
			amb = n
			break
	await b.spot("street")
	await get_tree().create_timer(4.0).timeout
	b.lines.append("breath emitters: %d" % (amb.breath.size() if amb else -1))
	var head: Vector3 = (b.me as Node3D).global_position + Vector3.UP * 1.62
	var look: Vector3 = head - (b.me as Node3D).global_transform.basis.z * 10.0
	for i in 3:  # a few frames into puffs
		await b.shot("breath%d_%s" % [i, tag], head, look, 0.9)
	for s: String in ["street", "country", "mid"]:
		await b.spot(s)
		await b.perf("%s %s (high)" % [s, tag])
	b.finish("ground_result_%s.txt" % tag)
