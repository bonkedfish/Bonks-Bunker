# RoofLook — 12-12: the user saw many houses with no roof. Straight-down and oblique shots over the home street, the
# middle of the map and downtown. Shots tests/_look/roof_look_<tag>_<spot>_<view>.png (tag from roof_look_tag.txt).
# Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const TAG_FILE := "res://tests/_look/roof_look_tag.txt"

var b: Node


func _ready() -> void:
	var tag := "before"
	if FileAccess.file_exists(TAG_FILE) and FileAccess.get_file_as_string(TAG_FILE).strip_edges() == "before done":
		tag = "after"
	b = Bench.new()
	add_child(b)
	await b.start("zz roof look", "roof_look_" + tag)
	b.hour(13.0)
	for s: String in ["street", "mid", "downtown"]:
		var v: Array = await b.spot(s)
		var p: Vector3 = v[0]
		await b.go(p)
		await b.shot(s + "_down", p + Vector3(0.1, 70.0, 0.0), p, 4.0)
		await b.shot(s + "_oblique", p + Vector3(-45.0, 35.0, -45.0), p + Vector3(20.0, 0.0, 20.0), 2.0)
	var f := FileAccess.open(TAG_FILE, FileAccess.WRITE)
	f.store_string("before done" if tag == "before" else "after done")
	f.close()
	b.finish("roof_look_result.txt")
