# MinimapBench - D-221 U: milliseconds of one minimap draw (headless is enough: it is all script). With tests/_look/minimap_old.gd (an older
# scripts/ui/minimap.gd) present it measures that too. Uses the real map file when it is there, else 3000 made-up streets.
# Depends on: scripts/ui/minimap.gd.
extends Node


class Me:
	extends Node3D
	var net_color := 0
	var net_name := ""


func _ready() -> void:
	for path: String in ["res://tests/_look/minimap_old.gd", "res://scripts/ui/minimap.gd"]:
		if not FileAccess.file_exists(path):
			continue
		var s := GDScript.new()
		s.source_code = 'extends "%s"\nvar us := 0\nvar n := 0\nfunc _draw() -> void:\n\tvar t := Time.get_ticks_usec()\n\tsuper._draw()\n\tus += Time.get_ticks_usec() - t\n\tn += 1\n' % path
		s.reload()
		for how: String in ["riding", "standing"]:
			var me := Me.new()
			me.add_to_group("local_player")
			add_child(me)
			var m: Control = s.new()
			add_child(m)
			if m._tex == null:
				m._tex = PlaceholderTexture2D.new()
				var rng := RandomNumberGenerator.new(); rng.seed = 1
				var st := []
				for i in 3000:
					st.append(["Street %d" % i, rng.randf_range(-6000, 6000), rng.randf_range(-4000, 4000), rng.randf() * TAU])
				m._meta = {"streets": st}
				m._area = Rect2(-6000, -4000, 12000, 8000)
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 4000:
				if how == "riding":
					me.global_position.x = (Time.get_ticks_msec() - t0) * 0.03
				await get_tree().create_timer(0.01).timeout
			print("%s %s: %d draws in 4 s, %.3f ms each = %.3f ms a second" % [path.get_file(), how, m.n, m.us / 1000.0 / maxf(m.n, 1), m.us / 4000.0])
			m.queue_free(); me.queue_free()
			await get_tree().process_frame
	get_tree().quit()
