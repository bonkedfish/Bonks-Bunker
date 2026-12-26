# ClubWearKit - D-217 builds the light wear of Sweet Sensations into its landmark: the club's own materials get a twin that can show use
# (shaders/club_worn*.gdshader, same colours and textures) and the marks of data/landmarks/downtown_bars.json ("club_marks") become one mesh.
# How much of it shows is decided in game: ClubWear, data/club/<club id>.json "wear". Tool time only.
# Depends on: LandmarkKit, assets/club/club_marks.png (build_club_marks.py).
extends RefCounted

const S := preload("res://tools/landmarks/smooth_kit.gd")
const CELLS := ["tape_x", "tape", "rings", "ring", "crack_long", "crack_fork", "crack_star", "scuffs",
	"heels", "chips", "scratches", "peel", "burns", "smudge", "tide", "poster_rest"]
const FLAT := {"club_black": 0, "club_trim": 0, "club_velvet": 1, "club_velvet_red": 1, "club_velvet_teal": 1, "club_brass": 2,
	"club_stone": 3, "club_cab": 4, "club_channel": 5}
const TEXTURED := {"club_carpet": 0, "club_carpet_red": 0, "club_wall": 1, "club_facade": 2}
const NORMALS := {"up": Vector3.UP, "down": Vector3.DOWN, "px": Vector3.RIGHT, "nx": Vector3.LEFT, "pz": Vector3.BACK, "nz": Vector3.FORWARD}


static func materials(k: LandmarkKit, defs: Dictionary) -> void:
	for id: String in FLAT:
		var m := _mat("club_worn", FLAT[id], defs[id].color)
		k._mats[id] = m
	for id: String in TEXTURED:
		var def: Dictionary = defs[id]
		var m := _mat("club_worn_tex", TEXTURED[id], def.color)
		m.set_shader_parameter("tile_m", float(def.tile_m))
		for t: Array in [["texture_albedo", "albedo"], ["texture_orm", "arm"], ["texture_normal", "normal"]]:
			m.set_shader_parameter(t[0], load("res://assets/textures/%s/%s.jpg" % [def.texture, t[1]]))
		k._mats[id] = m
	var marks := ShaderMaterial.new()
	marks.shader = load("res://shaders/club_marks.gdshader")
	marks.set_shader_parameter("atlas", load("res://assets/club/club_marks.png"))
	k._mats["club_marks"] = marks


static func _mat(shader: String, kind: int, c: Array) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	m.set_shader_parameter("albedo", Color(c[0], c[1], c[2]))
	m.set_shader_parameter("kind", kind)
	return m


# list: [[cell name, x, y, z, normal ("up" / "down" / "px" / "nx" / "pz" / "nz"), width, height, turn in degrees], ...] in the club's metres;
# a negative width mirrors the picture. "peel" marks also get a little flap of wall skin that hangs from the torn edge.
static func marks(k: LandmarkKit, list: Array) -> void:
	for m: Array in list:
		var cell := CELLS.find(str(m[0]))
		if cell < 0 or not NORMALS.has(str(m[4])) or m.size() != 8:
			push_error("ClubWearKit: bad mark %s" % [m])
			continue
		var n: Vector3 = NORMALS[str(m[4])]
		var up := Vector3.UP if absf(n.y) < 0.5 else Vector3.FORWARD
		var turn := Basis(n, deg_to_rad(float(m[7])))
		var right := turn * (-n).cross(up)
		var top := turn * up
		var c := Vector3(m[1], m[2], m[3]) + n * 0.003
		var w := float(m[5]) * 0.5
		var h := float(m[6]) * 0.5
		var st: SurfaceTool = k._st("club_marks")
		for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			st.set_normal(n)
			var uv := Vector2(q.x, -q.y) * 0.49 + Vector2(0.5, 0.5)
			st.set_uv((Vector2(cell % 4, cell / 4) + uv) * 0.25)
			st.add_vertex(k.frame * (c + right * q.x * w + top * q.y * h))
		k._tris += 2
		if str(m[0]) == "peel":
			_flap(k, c, right * w, top * h, n)


# The skin that came off the corner, still hanging on by the torn edge and curling away from the wall.
static func _flap(k: LandmarkKit, c: Vector3, r: Vector3, t: Vector3, n: Vector3) -> void:
	var a := c - r * 0.2 + t * 0.72   # along the torn edge
	var b := c + r * 0.74 - t * 0.12
	var down := (-r - t).normalized()
	var size := r.length() * 0.42
	var last := [a, b]
	for i in range(1, 6):
		var f := i / 5.0
		var o := down * size * sin(f * 1.9) * 0.8 + n * size * (1.0 - cos(f * 1.9)) * 0.62
		var now := [a.lerp(b, f * 0.16) + o, b.lerp(a, f * 0.24) + o]
		var st: SurfaceTool = k._st("club_marks")
		var up: Vector3 = (last[1] - last[0]).cross(now[0] - last[0]).normalized()
		for v: Vector3 in [last[0], last[1], now[1], last[0], now[1], now[0]]:
			st.set_normal(up if up.dot(n) > 0.0 else -up)
			st.set_uv((Vector2(3, 2) + Vector2(0.93, 0.06)) * 0.25)  # the bare back of it: plain plaster colour from the peel picture
			st.add_vertex(k.frame * v)
		k._tris += 2
		last = now
