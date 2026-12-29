# SkyLab - D-221 U: measures how bright the SAME piece of sky is drawn while the camera moves (studio.gd, job "sky": [case ...]).
# case: {"name", "hour", "tier", "from": pitch, "to": pitch, "bad": "nan" / "inf" (a small quad with a broken colour comes into
# view for one frame), "dark": true = a black wall before the lens until frame 6 (shade, a dark room, a wall up close)}. Every frame the sky's mean / max (0..255) in a fixed window round a fixed direction is
# written, so an exposure that jumps shows as numbers. Depends on: tests/studio.gd.
extends RefCounted

const BAD := "shader_type spatial; render_mode unshaded; uniform float z = 0.0; void fragment() { ALBEDO = vec3(%s); }"


func run(room: Node3D, job: Dictionary, out: String) -> void:
	var cam: Camera3D = room.cam
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(900, 900); ground.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.36, 0.34, 0.25); gm.roughness = 1.0
	ground.material_override = gm; ground.position.y = -0.06; room.add_child(ground)
	var bad := MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = Vector2(0.03, 0.03); bad.mesh = q
	bad.position = Vector3(0.1, -0.05, -0.6); bad.visible = false; cam.add_child(bad)
	var wall := MeshInstance3D.new()
	var wq := QuadMesh.new(); wq.size = Vector2(9, 9); wall.mesh = wq
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color.BLACK; wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.disable_fog = true
	wall.material_override = wm; wall.position = Vector3(0, 0, -0.8); wall.visible = false; cam.add_child(wall)
	var lines := PackedStringArray()
	for c: Dictionary in job.sky:
		Graphics.choice = str(c.get("tier", "high")); Graphics._apply()
		room.dn.set_meta("h", float(c.get("hour", 13.0)))
		cam.position = Vector3(0, 1.7, 8); cam.fov = 75.0
		var yaw := deg_to_rad(float(c.get("yaw", 60.0)))
		var a := deg_to_rad(float(c.get("from", -50.0)))
		var b := deg_to_rad(float(c.get("to", 25.0)))
		cam.rotation = Vector3(a, yaw, 0)
		if c.has("bad"):
			var sm := ShaderMaterial.new(); sm.shader = Shader.new()
			sm.shader.code = BAD % ("0.0 / z" if c.bad == "nan" else "1.0 / z")
			bad.material_override = sm
		wall.visible = c.has("dark")
		for i in int(c.get("settle", 70)):
			await room.get_tree().process_frame
		var row := PackedStringArray()
		for i in int(c.get("frames", 60)):
			cam.rotation.x = lerpf(a, b, clampf(i / 4.0, 0.0, 1.0))
			bad.visible = c.has("bad") and i == 12
			if i == 4:
				wall.visible = false
			await RenderingServer.frame_post_draw
			var im := room.get_viewport().get_texture().get_image()
			if i >= 4:
				row.append("%.0f" % _mean(im))
			if i in [5, 13, 59]:
				im.save_png("%s/%s_%02d.png" % [out, c.name, i])
		lines.append("%s: %s" % [c.name, " ".join(row)])
		print(lines[-1])
	var f := FileAccess.open(out + "/sky_lab.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines)); f.close()


func _mean(im: Image) -> float:
	var s := 0.0
	var n := 0
	for y in range(int(im.get_height() * 0.05), int(im.get_height() * 0.3), 6):
		for x in range(int(im.get_width() * 0.1), int(im.get_width() * 0.9), 12):
			var p := im.get_pixel(x, y)
			s += maxf(p.r, maxf(p.g, p.b)); n += 1
	return s / n * 255.0
