# ParticleProbe — D-145 debugging helper: why don't the smoke / breath puffs show? Logs the live emitters and
# screenshots the first smoke column from 300 m and a copy of it 25 m in front of the camera.
# Results: tests/_look/particle_probe.txt, pprobe_*.png. Depends on: tests/look_bench.gd, AmbientParticles.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz pprobe", "pprobe")
	b.hour(12.0)
	var ap: AmbientParticles = null
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if n is AmbientParticles:
			ap = n
	var st: Array = await b.spot("street")
	for p in ap.smoke:
		var lm_dist := p.global_position.distance_to(st[0])
		b.lines.append("smoke at %s (%.0f m), emitting %s, visible %s in tree %s, amount %d, range %.0f-%.0f, aabb %s, mat %s, mesh %s"
			% [p.global_position, lm_dist, p.emitting, p.visible, p.is_visible_in_tree(), p.amount, p.visibility_range_begin, p.visibility_range_end,
			p.visibility_aabb, p.process_material, p.draw_pass_1])
	var copy := ap.smoke[0].duplicate() as GPUParticles3D
	copy.visibility_range_begin = 0.0
	add_child(copy)
	var fwd: Vector3 = (st[1] - st[0]).normalized()
	copy.global_position = st[0] + fwd * 25.0 + Vector3.DOWN * 1.7
	copy.restart()
	await b.shot("near_copy", st[0], st[0] + fwd * 25.0 + Vector3.UP * 8.0, 6.0)
	var bp := ap.breath[0]
	b.lines.append("breath: emitting %s, pos %s" % [bp.emitting, bp.global_position])
	b.finish("particle_probe.txt")
