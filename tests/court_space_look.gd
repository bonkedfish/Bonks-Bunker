# CourtSpaceLook - D-206 how much room the futsal lot has: a straight-down shot over the court (60 m wide view) and
# the nearest buildings' distances along the court axes (rays at 1.5 m height from the centre spot).
# Shot tests/_look/court_space_top.png; results tests/_look/court_space_result.txt. Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz court space", "court_space")
	b.hour(13.0)
	var lm := get_tree().root.find_child("futsal_court", true, false) as Node3D
	var x := lm.global_transform
	await b.go(x * Vector3(0, 2.0, 0))
	await get_tree().create_timer(3.0).timeout
	b.cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	b.cam.size = 70.0
	b.look(x * Vector3(0, 80, 0.01), x * Vector3(0, 0, 0))
	b.cam.global_basis = Basis(Vector3.RIGHT, -PI * 0.5) * x.basis.orthonormalized()  # straight down, court +z up the image
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/court_space_top.png"))
	var space := lm.get_world_3d().direct_space_state
	for zi in range(-7, 8):  # D-206 ground check: what's under the turf line along the court (local y of the first hit)
		for xv: float in [-6.0, 0.0, 6.0]:
			var top := x * Vector3(xv, 5.0, zi * 3.0)
			var q := PhysicsRayQueryParameters3D.create(top, x * Vector3(xv, -5.0, zi * 3.0), 0xFFFFFFFF)
			var hs := ""
			var ex: Array[RID] = []
			for k in 4:
				q.exclude = ex
				var hit := space.intersect_ray(q)
				if hit.is_empty():
					break
				hs += "%.2f %s%s; " % [(x.affine_inverse() * (hit.position as Vector3)).y, (hit.collider as Node).name,
					"(court)" if lm.is_ancestor_of(hit.collider) else ""]
				ex.append(hit.rid)
			b.lines.append("ground x %+.0f z %+.0f: %s" % [xv, zi * 3.0, hs])
	var cells := get_tree().root.find_children("*cell*", "", true, false)
	b.lines.append("landmark y %.2f, %d cell-ish nodes" % [x.origin.y, cells.size()])
	b.finish("court_space_result.txt")
