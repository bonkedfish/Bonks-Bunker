# FutsalPitch - D-226 what is on the court besides people: the ball (turned by its real spin), a soft shadow under it and a ring where a high ball will come
# down, the team rings under the players, the score boards, the nets of the goals (they give when the ball goes in) and every sound: boots, boards, nets,
# posts, whistle, and the crowd - a tape from before the war out of the court's loudspeaker, which cheers whoever scores.
# Presentation only, every PC. Depends on: Sfx, shaders/futsal_net.gdshader.
class_name FutsalPitch
extends Node3D

const NET := preload("res://shaders/futsal_net.gdshader")
const NET_STEP := 0.2
const BOARD_W := 4.7   # m of the score board that may carry letters (tools/landmarks/lincolnway/arena_yard.gd draws it 5.4 m wide)
const LETTER := 0.0078  # m a font pixel, when the line is short enough

static var _ball_mesh: SphereMesh
static var _ball_mat: StandardMaterial3D
static var _soft: GradientTexture2D

var spin := Vector3.ZERO
var ball: MeshInstance3D

var _t: Dictionary
var _shade: MeshInstance3D
var _land: MeshInstance3D
var _rings: Array[MeshInstance3D] = []
var _me_ring: MeshInstance3D
var _boards: Array[Label3D] = []
var _board_text := ""
var _nets: Array[ShaderMaterial] = []
var _bulge := [0.0, 0.0]
var _wall_quiet := 0.0
var _crowd_quiet := 0.0
var _horn := Vector3.ZERO


func setup(t: Dictionary) -> void:
	_t = t


func _ready() -> void:
	var r := float(_t.feel.radius)
	if _ball_mesh == null:
		_ball_mesh = SphereMesh.new()
		_ball_mesh.radius = r
		_ball_mesh.height = r * 2.0
		_ball_mesh.radial_segments = 24
		_ball_mesh.rings = 14
		_ball_mat = StandardMaterial3D.new()
		_ball_mat.albedo_texture = _ball_texture()
		_ball_mat.roughness = 0.5
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 64
		_soft.height = 64
	ball = MeshInstance3D.new()
	ball.name = "Ball"
	ball.mesh = _ball_mesh
	ball.material_override = _ball_mat
	ball.visibility_range_end = 120.0
	add_child(ball)
	_shade = _disc(0.34, Color(0, 0, 0, 0.5), _soft)
	_land = _ring(0.3, 0.37, Color(1.0, 0.95, 0.6, 0.55))
	_land.visible = false
	var n := int(_t.match.team_size)
	for i in 2 * n:
		var c: Array = _t.match.team_colors[i / n]
		_rings.append(_ring(0.42, 0.48, Color(c[0], c[1], c[2], 0.8)))
	_me_ring = _ring(0.52, 0.56, Color(1, 1, 1, 0.75))
	_me_ring.visible = false
	for side: float in [-1.0, 1.0]:
		var l := Label3D.new()
		l.font = preload("res://assets/fonts/bebas.ttf")
		l.font_size = 96
		l.pixel_size = LETTER
		l.outline_size = 6
		l.modulate = Color(1.0, 0.78, 0.40)  # D-227 bulbs behind a scrap board
		l.position = Vector3(side * (float(_t.court.width) * 0.5 + 0.22), 3.68, 0.0)
		l.rotation.y = -side * PI * 0.5  # faces the court
		l.visibility_range_end = 80.0
		add_child(l)
		_boards.append(l)
	_goal_nets()
	_horn = Vector3(float(_t.court.width) * 0.5 + 0.6, 4.2, 0.0)


func _disc(r: float, c: Color, tex: Texture2D) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(r, r) * 2.0
	q.orientation = PlaneMesh.FACE_Y
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _flat(c, tex)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 70.0
	add_child(mi)
	return mi


func _ring(inner: float, outer: float, c: Color) -> MeshInstance3D:
	var st := PackedVector3Array()
	for k in 33:
		var a := TAU * k / 32.0
		st.append(Vector3(cos(a) * outer, 0.0, sin(a) * outer))
		st.append(Vector3(cos(a) * inner, 0.0, sin(a) * inner))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = st
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _flat(c, null)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 70.0
	add_child(mi)
	return mi


static func _flat(c: Color, tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	m.albedo_texture = tex
	return m


# --- every frame --------------------------------------------------------------------------------------------------

func show_ball(p: Vector3, v: Vector3, delta: float) -> void:
	ball.position = p
	var w := spin.length()
	if w > 0.05 and delta > 0.0:
		ball.basis = (Basis(spin / w, minf(w * delta, 2.4)) * ball.basis).orthonormalized()
	var r := float(_t.feel.radius)
	var high := p.y - r
	_shade.position = Vector3(p.x, 0.012, p.z)
	var big := 1.0 + clampf(high * 0.5, 0.0, 2.0)
	_shade.scale = Vector3(big, 1.0, big)
	_shade.transparency = clampf(0.1 + high * 0.16, 0.0, 0.8)
	# where a high ball comes down (nothing of the kind for a flat shot: it would only point at the goal)
	_land.visible = high > 0.9 and v.y < 9.0
	if _land.visible:
		var g := float(_t.feel.gravity)
		var secs := (v.y + sqrt(maxf(v.y * v.y + 2.0 * g * high, 0.0))) / g
		var to := Vector2(p.x + v.x * secs * 0.93, p.z + v.z * secs * 0.93)
		var hw := float(_t.court.width) * 0.5 - 0.3
		var hl := float(_t.court.length) * 0.5 - 0.3
		if absf(to.x) > hw or absf(to.y) > hl:
			_land.visible = false
		else:
			_land.position = Vector3(to.x, 0.02, to.y)
			var s := 1.0 + clampf(secs, 0.0, 1.5) * 1.6
			_land.scale = Vector3(s, 1.0, s)
	_wall_quiet = maxf(0.0, _wall_quiet - delta)
	_crowd_quiet = maxf(0.0, _crowd_quiet - delta)
	for i in 2:
		if absf(_bulge[i]) > 0.002:
			_bulge[i] = float(_bulge[i]) * exp(-3.2 * delta)
			_nets[i].set_shader_parameter("bulge", float(_bulge[i]) * cos((0.45 - minf(float(_bulge[i]), 0.45)) * 24.0))
		elif _bulge[i] != 0.0:
			_bulge[i] = 0.0
			_nets[i].set_shader_parameter("bulge", 0.0)


func show_ring(i: int, at: Vector3, me: bool) -> void:
	_rings[i].position = Vector3(at.x, 0.016, at.z)
	if me:
		_me_ring.visible = true
		_me_ring.position = Vector3(at.x, 0.018, at.z)
	elif i == 0:
		_me_ring.visible = false


func show_boards(s: FutsalState, on: bool) -> void:
	var c := "GOLDEN GOAL" if s.golden else ("LAST ATTACK" if s.last_team >= 0 and s.phase == "play" else "%d:%02d" % [int(s.clock) / 60, int(s.clock) % 60])
	var names: Array = _t.match.team_names
	var text := "%s %d - %d %s\n%s" % [names[0], int(s.score[0]), int(s.score[1]), names[1], c]
	if not on:
		text = "LINCOLNWAY FUTSAL\nE at a gate to play"
	if text != _board_text:
		_board_text = text
		var wide := 1.0
		for line in text.split("\n"):
			wide = maxf(wide, _boards[0].font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, _boards[0].font_size).x)
		for l in _boards:
			l.text = text
			l.pixel_size = minf(LETTER, BOARD_W / wide)


# --- events ---------------------------------------------------------------------------------------------------------

func event(e: Array, at: Vector3, who: Vector2) -> void:
	var here := to_global(at)
	var man := to_global(Vector3(who.x, 0.2, who.y))
	var hard := float(e[2])
	match str(e[0]):
		"kick":
			var kind := str(e[3])
			var big := kind in ["shot", "volley", "header"]
			Sfx.play_at("futsal_kick" if big else "futsal_pass", here, lerpf(1.12, 0.92, clampf(hard / 29.0, 0.0, 1.0)), lerpf(-7.0, 1.0, clampf(hard / 26.0, 0.0, 1.0)))
			if kind == "shot" and hard > 22.0:
				_crowd("futsal_crowd_ooh", -8.0)
		"touch":
			Sfx.play_at("futsal_touch", here, randf_range(0.92, 1.1), clampf(hard - 8.0, -7.0, 2.0))
		"first", "steal", "chest", "push", "flick":
			Sfx.play_at("futsal_touch", here, 0.9, clampf(hard * 0.4 - 2.0, -3.0, 4.0))
		"block":
			Sfx.play_at("futsal_body", here, 1.0, clampf(hard * 0.5 - 8.0, -8.0, 3.0))
			if hard > 14.0:
				_crowd("futsal_crowd_ooh", -5.0)
		"won", "fall", "stumble":
			Sfx.play_at("futsal_body", man, 0.85, -2.0)
		"slide", "dive":
			Sfx.play_at("futsal_slide", man)
		"wall":
			if _wall_quiet <= 0.0 or hard > 9.0:
				_wall_quiet = 0.12
				Sfx.play_at("futsal_wall", here, lerpf(1.15, 0.9, clampf(hard / 24.0, 0.0, 1.0)), clampf(hard * 0.7 - 11.0, -11.0, 3.0))
		"net":
			if _wall_quiet <= 0.0:
				_wall_quiet = 0.2
				Sfx.play_at("futsal_cage", here, 1.0, clampf(hard * 0.6 - 9.0, -9.0, 2.0))
		"bounce":
			if hard > 1.6:
				Sfx.play_at("futsal_touch", here, 0.8, clampf(hard - 6.0, -6.0, 4.0))
		"post":
			Sfx.play_at("futsal_post", here, 1.0, clampf(hard * 0.5 - 8.0, -8.0, 2.0))
			if hard > 8.0:
				_crowd("futsal_crowd_ooh", 0.0)
		"whistle", "start", "golden", "last", "win":
			Sfx.play_at("futsal_whistle", global_position)
			if str(e[0]) == "win":
				_crowd("futsal_crowd_goal", 0.0)
		"goal":
			Sfx.play_at("futsal_net", here, 1.0, 2.0)
			Sfx.play_at("futsal_whistle", global_position)
			_crowd("futsal_crowd_goal", 2.0)
			var end := 0 if at.z > 0.0 else 1
			_bulge[end] = clampf(hard / 26.0, 0.12, 0.45)
			_nets[end].set_shader_parameter("hit", to_global(Vector3(at.x, at.y, signf(at.z) * (float(_t.court.length) * 0.5 + float(_t.court.goal_d)))))
			_nets[end].set_shader_parameter("push", global_basis * Vector3(0, 0, signf(at.z)))
		"call":
			Sfx.play_at("futsal_call", man, randf_range(0.94, 1.08))


func _crowd(what: String, db: float) -> void:
	if _crowd_quiet > 0.0 and what != "futsal_crowd_goal":
		return
	_crowd_quiet = 2.5
	Sfx.play_at(what, to_global(_horn), 1.0, db)


# --- building ----------------------------------------------------------------------------------------------------------

# Both goals' nets as fine sheets (back, sides, top), so that they can give: one mesh and one material each, the cage's own net shader.
func _goal_nets() -> void:
	var c: Dictionary = _t.court
	var gw := float(c.goal_w) * 0.5
	var gh := float(c.goal_h)
	var gd := float(c.goal_d)
	var hl := float(c.length) * 0.5
	for end in 2:
		var s := 1.0 if end == 0 else -1.0
		var z0 := s * (hl + 0.03)
		var z1 := s * (hl + gd)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_sheet(st, Vector3(-gw, 0, z1), Vector3(gw * 2.0, 0, 0), Vector3(0, gh * 0.86, 0), Vector3(0, 0, s * 0.10), Vector2(0.74 if end == 0 else 0.22, 0.80))
		_sheet(st, Vector3(-gw, 0, z0), Vector3(0, 0, z1 - z0), Vector3(0, gh, 0))
		_sheet(st, Vector3(gw, 0, z0), Vector3(0, 0, z1 - z0), Vector3(0, gh, 0))
		_sheet(st, Vector3(-gw, gh, z0), Vector3(gw * 2.0, 0, 0), Vector3(0, -gh * 0.14, z1 - z0), Vector3(0, -0.13, 0))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := ShaderMaterial.new()
		m.shader = NET
		m.set_shader_parameter("cord_color", Color(0.80, 0.78, 0.70))
		m.set_shader_parameter("spacing", 0.1)
		m.set_shader_parameter("thick", 0.008)
		m.set_shader_parameter("opacity", 0.95)
		m.set_shader_parameter("tinted", 1.0)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 90.0
		mi.extra_cull_margin = 0.6
		add_child(mi)
		_nets.append(m)


# D-227 sag: how far its middle hangs that way; hole: where (0..1 of u and v) a ball once went through (alpha 0 in the net shader).
static func _sheet(st: SurfaceTool, from: Vector3, u: Vector3, v: Vector3, sag := Vector3.ZERO, hole := Vector2(-9, -9)) -> void:
	var nu := maxi(1, roundi(u.length() / NET_STEP))
	var nv := maxi(1, roundi(v.length() / NET_STEP))
	st.set_normal(u.cross(v).normalized())
	for i in nu:
		for j in nv:
			var a := from + u * (float(i) / nu) + v * (float(j) / nv)
			var b := a + u / nu
			var c := a + v / nv
			for p: Vector3 in [a, b, c, b, b + v / nv, c]:
				var q := p - from
				var at := Vector2(q.dot(u) / u.length_squared(), q.dot(v) / v.length_squared())
				var gone := (at - hole) * Vector2(u.length(), v.length())
				st.set_color(Color(1, 1, 1, clampf((gone.length() - 0.16) * 6.0, 0.0, 1.0)))
				st.add_vertex(p + sag * sin(PI * clampf(at.x, 0.0, 1.0)) * sin(PI * clampf(at.y, 0.0, 1.0)))


# White with dark pentagon-ish patches (equirectangular, so it reads as it spins).
static func _ball_texture() -> ImageTexture:
	var img := Image.create(256, 128, true, Image.FORMAT_RGB8)
	img.fill(Color(0.93, 0.93, 0.9))
	var dirs: Array[Vector3] = []
	var g := 1.618034
	for a: float in [-1.0, 1.0]:
		for b: float in [-g, g]:
			dirs.append(Vector3(0, a, b).normalized())
			dirs.append(Vector3(a, b, 0).normalized())
			dirs.append(Vector3(b, 0, a).normalized())
	for y in 128:
		for x in 256:
			var th := PI * (y + 0.5) / 128.0
			var ph := TAU * (x + 0.5) / 256.0
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var first := 9.0
			var second := 9.0
			var which := 0
			for k in dirs.size():
				var q := acos(clampf(d.dot(dirs[k]), -1.0, 1.0))
				if q < first:
					second = first
					first = q
					which = k
				elif q < second:
					second = q
			var col := Color(0.93, 0.93, 0.9)
			if first < 0.31:
				col = Color(0.1, 0.13, 0.3) if which % 3 != 0 else Color(0.8, 0.42, 0.08)
			elif second - first < 0.035 or first < 0.335:
				col = Color(0.55, 0.55, 0.53)  # seams
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
