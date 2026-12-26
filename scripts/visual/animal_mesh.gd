# AnimalMesh — D-152 tiny low-poly animals built once at runtime from boxes (no textures): bird (crow / pigeon), dog,
# cat, squirrel. Feet at y = 0, facing +Z, white-ish vertex colours (the kind's colour is the instance's tint).
# UV.x marks the part for shaders/animal.gdshader: 0 body, 1 wing, 3 leg, 5 head, 6 tail; UV.y = wing side (-1 / 1)
# or the leg's gait offset (0 / 1 = half a stride later).
class_name AnimalMesh
extends RefCounted

const BODY := 0.0
const WING := 1.0
const LEG := 3.0
const HEAD := 5.0
const TAIL := 6.0


static func build(body: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := Color(1, 1, 1)
	var dark := Color(0.55, 0.55, 0.55)
	match body:
		"bird":
			_box(st, Vector3(0, 0.12, 0), Vector3(0.055, 0.05, 0.11), w, BODY, 0.0)
			_box(st, Vector3(0, 0.18, 0.1), Vector3(0.035, 0.035, 0.04), w, HEAD, 0.0)
			_box(st, Vector3(0, 0.175, 0.155), Vector3(0.008, 0.008, 0.022), Color(0.25, 0.22, 0.18), HEAD, 0.0)  # beak
			_box(st, Vector3(0, 0.12, -0.14), Vector3(0.035, 0.008, 0.06), dark, TAIL, 0.0)
			for s: float in [-1.0, 1.0]:
				_box(st, Vector3(s * 0.16, 0.14, -0.01), Vector3(0.11, 0.006, 0.07), w, WING, s)
				_box(st, Vector3(s * 0.02, 0.035, 0.0), Vector3(0.006, 0.035, 0.006), Color(0.3, 0.25, 0.2), LEG, 0.0 if s < 0.0 else 1.0)
		"dog":
			_quad(st, Vector3(0.12, 0.3, 0.38), 0.55, 0.36, w, dark)
			_box(st, Vector3(0, 0.62, 0.45), Vector3(0.09, 0.09, 0.12), w, HEAD, 0.0)
			_box(st, Vector3(0, 0.58, 0.58), Vector3(0.05, 0.04, 0.06), dark, HEAD, 0.0)  # muzzle
			for s: float in [-1.0, 1.0]:
				_box(st, Vector3(s * 0.06, 0.72, 0.42), Vector3(0.02, 0.05, 0.025), dark, HEAD, 0.0)  # ears
			_box(st, Vector3(0, 0.62, -0.42), Vector3(0.025, 0.025, 0.12), w, TAIL, 0.0)
		"cat":
			_quad(st, Vector3(0.07, 0.18, 0.2), 0.33, 0.2, w, dark)
			_box(st, Vector3(0, 0.36, 0.27), Vector3(0.06, 0.055, 0.06), w, HEAD, 0.0)
			for s: float in [-1.0, 1.0]:
				_box(st, Vector3(s * 0.035, 0.43, 0.27), Vector3(0.015, 0.025, 0.01), w, HEAD, 0.0)
			_box(st, Vector3(0, 0.38, -0.3), Vector3(0.015, 0.12, 0.015), w, TAIL, 0.0)
		"squirrel":
			_quad(st, Vector3(0.035, 0.06, 0.08), 0.14, 0.08, w, dark)
			_box(st, Vector3(0, 0.15, 0.13), Vector3(0.03, 0.03, 0.035), w, HEAD, 0.0)
			_box(st, Vector3(0, 0.2, -0.14), Vector3(0.035, 0.1, 0.03), w, TAIL, 0.0)  # bushy, held up
	return st.commit()


# A four-legged body: half sizes (x, legs' length, z) for body / legs, body length len, body height h.
static func _quad(st: SurfaceTool, hs: Vector3, len: float, h: float, col: Color, leg_col: Color) -> void:
	var leg := hs.y
	_box(st, Vector3(0, leg + h * 0.5, 0), Vector3(hs.x, h * 0.5, len * 0.5), col, BODY, 0.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var off := 0.0 if sx * sz > 0.0 else 1.0  # diagonal pairs move together
			_box(st, Vector3(sx * hs.x * 0.65, leg * 0.5 + 0.01, sz * len * 0.38), Vector3(hs.x * 0.25, leg * 0.5 + 0.01, hs.x * 0.25), leg_col, LEG, off)


static func _box(st: SurfaceTool, c: Vector3, h: Vector3, col: Color, part: float, extra: float) -> void:
	var faces := [
		[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP]]
	for f: Array in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var o := c + n * h
		var du := u * h
		var dv := v * h
		var shade := col * (0.8 if n.y < -0.5 else 1.0)
		for p: Vector3 in [o - du - dv, o + du - dv, o + du + dv, o - du - dv, o + du + dv, o - du + dv]:
			st.set_color(shade)
			st.set_normal(n)
			st.set_uv(Vector2(part, extra))
			st.add_vertex(p)
