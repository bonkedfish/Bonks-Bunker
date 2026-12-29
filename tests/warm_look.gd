# WarmLook - D-221 F: how far ShaderWarm gets (needs BONKS_WARM=1 and a window): prints its progress each 5 s, two pictures, quits when it is done or after 90 s.
extends Node
func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var n := 0
	while Graphics.warming() and Time.get_ticks_msec() - t0 < 360000:
		await get_tree().create_timer(0.2 if n == 0 else 5.0).timeout
		print("WARM %.0f s: %s" % [(Time.get_ticks_msec() - t0) / 1000.0, "%d of %d" % [Graphics.warm._next, Graphics.warm._nodes.size()] if Graphics.warming() else "done"])
		n += 1
		if n == 1:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://tests/_look/warm.png")
	get_tree().quit()
