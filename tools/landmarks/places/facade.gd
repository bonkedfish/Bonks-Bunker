# PlaceFacade - D-226 fronts with real depth for big modern houses (zone "out", y 0 = ground). wing = closed parts of the same house, any plan made of rects: walls in bands of
# material, windows in a rhythm with reveals, sills, frames, drawn blinds and a dark room behind the glass; then dress(), which also goes over the walls you can enter behind (plan key
# "facade"): brick piers, stone plinth, string course, joints of the panels, metal boxes round the windows, sun blades, rain streaks. Also: porte (drive-in canopy on clad columns),
# blade_wall (tall stone slab with letters), big_roof (thin roof wing over a glass hall), glass_front (a tall glazed bay before a hall), helipad, screen (louvred plant screen), stair_house, roof_kit, bollards, panel_sign, bus_stop, vines.
# Depends on: PlaceMesh, footprint.gd, openings.gd.
extends RefCounted

const Foot := preload("res://tools/landmarks/places/footprint.gd")
const Openings := preload("res://tools/landmarks/places/openings.gd")
const T := 0.3


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"wing": _wing(r, o)
		"porte": _porte(r, o)
		"blade_wall": _blade_wall(r, o)
		"big_roof": _big_roof(r, o)
		"glass_front": _glass_front(r, o)
		"helipad": _helipad(r, o)
		"screen": _louvres(r, o)
		"stair_house": _stair_house(r, o)
		"roof_kit": _roof_kit(r, o)
		"bollards": _bollards(r, o)
		"vines": _vines(r, o)
		"bus_stop": _bus_stop(r, o)
		"fence": _fence(r, o)
		_: return false
	r.plain()
	return true


static func _col(o: Dictionary, key: String, d: Array) -> Array:
	return o.get(key, d)


# --- closed wings -------------------------------------------------------------------------------------------------

# rects [[x0, z0, x1, z1, storeys]], skin as in a plan (all / n / s / w / e: [[y0, y1, material, colour]]), up / low_top / top = as footprint.gd, bay = metres from window to window,
# win = [width share of the bay, foot, head] per storey, touch = rects of the house it stands against (nothing is built there), doors = [[axis, at, from, to, y0, y1, kind, {}]].
static func _wing(r: PlaceMesh, o: Dictionary) -> void:
	var up := float(o.get("up", 3.6)); var low := float(o.get("low_top", 4.9)); var top := float(o.get("top", 8.4))
	var d := {"rects": o.rects, "openings": o.get("openings", [])}
	var walls := Foot.walls(d, up, low, top)
	var touch: Array = o.get("touch", [])
	var bay := float(o.get("bay", 3.6))
	var wins: Array = o.get("win", [[0.62, 0.95, 2.75], [0.62, 0.9, 2.6]])
	for w: Dictionary in walls:
		var parts := _free(w, touch)
		for q: Array in parts:
			var a := float(q[0]); var b := float(q[1])
			if b - a < 0.3:
				continue
			var y0 := 0.0 if int(w.storey) == 0 else up
			var win: Array = wins[mini(int(w.storey), wins.size() - 1)]
			var holes: Array = w.holes.filter(func(h: Array) -> bool: return float(h[0]) >= a - 0.01 and float(h[1]) <= b + 0.01)
			var n := int((b - a - 1.0) / bay)
			if not str(w.side) in o.get("blind", []):
				for i in n:
					var m := lerpf(a, b, (i + 0.5) / n)
					var half := bay * float(win[0]) * 0.5
					if holes.any(func(h: Array) -> bool: return float(h[1]) > m - half - 0.4 and float(h[0]) < m + half + 0.4):
						continue
					holes.append([m - half, m + half, y0 + float(win[1]), y0 + float(win[2]), "ward"])
			_clad(r, w, a, b, holes, o)
			_dress(r, w, a, b, holes, o)
	for q: Array in o.rects:
		var h := float(top if int(q[4]) == 2 else low)
		r.solid(Vector3((float(q[0]) + float(q[2])) * 0.5, h * 0.5 - 0.3, (float(q[1]) + float(q[3])) * 0.5), Vector3(float(q[2]) - float(q[0]) + T, h + 0.6, float(q[3]) - float(q[1]) + T))
		r.tint(0.40, 0.39, 0.37)
		r.level(q.slice(0, 4), h - 0.55, "asphalt")
	r.plain()


# The stretches of a wall that no other part of the house covers.
static func _free(w: Dictionary, touch: Array) -> Array:
	var out: Array = [[float(w.from), float(w.to)]]
	var probe := float(w.at) + float(w.dir) * 0.6
	for t: Array in touch:
		if t.size() > 4 and int(t[4]) <= int(w.storey):
			continue
		var i := 1 if str(w.axis) == "x" else 0
		if probe < float(t[i]) or probe > float(t[i + 2]):
			continue
		var a := float(t[1 - i]); var b := float(t[3 - i])
		var next: Array = []
		for q: Array in out:
			if b <= float(q[0]) or a >= float(q[1]):
				next.append(q)
				continue
			if a > float(q[0]):
				next.append([q[0], a])
			if b < float(q[1]):
				next.append([b, q[1]])
		out = next
	return out


static func _clad(r: PlaceMesh, w: Dictionary, a: float, b: float, holes: Array, o: Dictionary) -> void:
	var dir := float(w.dir)
	var f := [str(w.axis), float(w.at) + dir * T * 0.5, dir]
	var skin: Array = o.skin.get(w.side, o.skin.all)
	for q: Array in skin:
		var y0 := maxf(float(q[0]), float(w.lo)); var y1 := minf(float(q[1]), float(w.hi))
		if y1 > y0 + 0.01:
			r.c3(q[3])
			r.wface(f, a - (T * 0.5 if a <= float(w.from) + 0.01 else 0.0), b + (T * 0.5 if b >= float(w.to) - 0.01 else 0.0), y0, y1, 0.0, str(q[2]), holes)
	if int(w.storey) == 1 or float(w.hi) > 4.2:
		r.c3(skin[skin.size() - 1][3])
		r.wface([w.axis, float(w.at) - dir * T * 0.5, -dir], a, b, float(w.hi) - 0.6, float(w.hi), 0.0, str(skin[skin.size() - 1][2]))
		r.c3(o.get("coping", [0.30, 0.29, 0.28]), 0.04)
		r.wbox(f, a - 0.2, b + 0.2, float(w.hi) - 0.10, float(w.hi) + 0.06, -T - 0.05, 0.09, "alum")
	for h: Array in holes:
		if str(h[4]) == "ward":
			window(r, f, h, o)
		else:
			Openings.outside(r, f, h, o)
			r.zone = "out"


# A deep modern window: metal reveal, sill, mullions, glass, blinds at their own heights, and a dim room behind (so the pane has depth when you walk past).
static func window(r: PlaceMesh, f: Array, h: Array, o: Dictionary) -> void:
	var s0 := float(h[0]); var s1 := float(h[1]); var y0 := float(h[2]); var y1 := float(h[3])
	var fc: Array = o.get("frame", [0.24, 0.23, 0.22])
	var roll := r.rng.randf()
	r.c3(fc, 0.05)
	r.wbox(f, s0, s0 + 0.05, y0, y1, -0.34, 0.01, "alum")
	r.wbox(f, s1 - 0.05, s1, y0, y1, -0.34, 0.01, "alum")
	r.wbox(f, s0, s1, y1 - 0.05, y1, -0.34, 0.01, "alum")
	r.wbox(f, s0 - 0.03, s1 + 0.03, y0 - 0.05, y0 + 0.02, -0.34, 0.08, "alum")
	var n := maxi(1, roundi((s1 - s0) / 1.15))
	for i in range(1, n):
		var s := lerpf(s0, s1, float(i) / n)
		r.wbox(f, s - 0.028, s + 0.028, y0, y1, -0.24, -0.13, "alum")
	if y1 - y0 > 1.5:
		r.wbox(f, s0, s1, y0 + 0.42, y0 + 0.47, -0.24, -0.13, "alum")
	# the room: back wall and ceiling, dim; a door-shaped lighter patch now and then
	r.tint(0.13 + 0.10 * r.rng.randf(), 0.13, 0.12)
	r.wquad(f, s0 - 1.0, s1 + 1.0, y0 - 0.9, y1 + 0.25, -2.3, "plaster")
	r.tint(0.20, 0.20, 0.18)
	var P := func(s: float, y: float, d: float) -> Vector3: return BarMesh.wall_pt(f[0], f[1], f[2], s, y, d)
	r.quad(P.call(s1, y1 + 0.02, -0.32), P.call(s0, y1 + 0.02, -0.32), P.call(s0 - 1.0, y1 + 0.02, -2.3), P.call(s1 + 1.0, y1 + 0.02, -2.3), "plaster")
	for i in n:
		var a := lerpf(s0, s1, float(i) / n) + 0.02; var b := lerpf(s0, s1, float(i + 1) / n) - 0.02
		if roll < 0.10 and i == 0:
			Openings._shards(r, f, a, b, y0 + 0.02, y1 - 0.05)
		else:
			r.plain()
			r.wquad(f, a, b, y0, y1, -0.18, "glass")
		if r.rng.randf() < 0.62:  # the blind, its slats
			var foot: float = y0 + (y1 - y0) * [0.0, 0.0, 0.35, 0.6, 0.75][r.rng.randi() % 5]
			r.vary(Color(0.66, 0.65, 0.58), 0.12)
			r.wquad(f, a, b, foot, y1 - 0.05, -0.27, "cloth")
			r.tint(0.40, 0.39, 0.35)
			var m := int((y1 - 0.05 - foot) / 0.11)
			for j in m:
				r.wquad(f, a, b, foot + j * 0.11, foot + j * 0.11 + 0.018, -0.262, "paint")
	if roll > 0.93:
		Openings._boards(r, f, s0 + 0.02, s1 - 0.02, y0 + 0.1, y1 - 0.1, 4)
	r.plain()


# --- what turns a wall into a front -------------------------------------------------------------------------------

# o.style: {pier: [material, colour, every m, width, depth], plinth: colour, course: colour, metal: colour, joints: [y0, y1, step along, step up], box: colour of the window boxes,
# shade: sides with sun blades}. Called for the walls of a plan by place_building (o = plan.facade), for wings by themselves.
static func dress_plan(r: PlaceMesh, d: Dictionary, p: Dictionary) -> void:
	r.zone = "out"
	for w: Dictionary in p.walls:
		if str(w.side) != "" and w.has("storey"):
			for q: Array in _free(w, d.facade.get("touch", [])):
				if float(q[1]) - float(q[0]) > 0.6:
					_dress(r, w, q[0], q[1], w.holes, d.facade)
	r.plain()


static func _dress(r: PlaceMesh, w: Dictionary, a: float, b: float, holes: Array, o: Dictionary) -> void:
	var st: Dictionary = o.get("style", {})
	var dir := float(w.dir)
	var f := [str(w.axis), float(w.at) + dir * T * 0.5, dir]
	var lo := maxf(0.0, float(w.lo)); var hi := float(w.hi)
	var lv := int(w.storey)
	var free := func(s0: float, s1: float, y0: float, y1: float) -> bool:
		return not holes.any(func(h: Array) -> bool: return float(h[1]) > s0 and float(h[0]) < s1 and float(h[3]) > y0 and float(h[2]) < y1)
	if st.has("plinth") and lv == 0:
		r.c3(st.plinth, 0.03)
		r.wtrim(f, a, b, 0.92, 1.04, 0.0, 0.07, "stone", holes)
	if st.has("course"):
		r.c3(st.course, 0.03)
		if lv == 1:
			r.wbox(f, a - 0.12, b + 0.12, lo - 0.16, lo + 0.10, 0.0, 0.11, "alum")
		r.wtrim(f, a, b, hi - 0.72, hi - 0.62, 0.0, 0.05, "alum", holes)
	if st.has("joints"):
		var j: Array = st.joints
		var y0 := maxf(lo, float(j[0])); var y1 := minf(hi - 0.1, float(j[1]))
		r.tint(0.17, 0.165, 0.16)
		if y1 > y0 + 0.3:
			var n := maxi(1, roundi((b - a) / float(j[2])))
			for i in range(1, n):
				var s := lerpf(a, b, float(i) / n)
				var cut: Array = [y0]
				for h: Array in holes:
					if float(h[0]) < s + 0.02 and float(h[1]) > s - 0.02:
						cut.append_array([clampf(float(h[2]) - 0.1, y0, y1), clampf(float(h[3]) + 0.1, y0, y1)])
				cut.append(y1)
				cut.sort()
				for c in range(0, cut.size() - 1, 2):
					if float(cut[c + 1]) - float(cut[c]) > 0.05:
						r.wquad(f, s - 0.007, s + 0.007, cut[c], cut[c + 1], 0.003, "paint")
			var y := y0 + float(j[3])
			while y < y1 - 0.2:
				r.wtrim(f, a, b, y - 0.007, y + 0.007, 0.0, 0.003, "paint", holes)
				y += float(j[3])
	if st.has("pier"):
		var q: Array = st.pier
		var n := maxi(1, roundi((b - a) / float(q[2])))
		for i in n + 1:
			var s := clampf(lerpf(a, b, float(i) / n), a + float(q[3]) * 0.5, b - float(q[3]) * 0.5)
			var top := minf(hi, float(q[5]) if q.size() > 5 else hi)
			if top - lo < 1.0 or not free.call(s - float(q[3]) * 0.5 - 0.05, s + float(q[3]) * 0.5 + 0.05, lo, top):
				continue
			r.c3(q[1], 0.05)
			r.wbox(f, s - float(q[3]) * 0.5, s + float(q[3]) * 0.5, lo - 0.1, top, 0.0, float(q[4]), str(q[0]))
			if lv == 0 and st.has("plinth"):
				r.c3(st.plinth, 0.04)
				r.wbox(f, s - float(q[3]) * 0.5 - 0.05, s + float(q[3]) * 0.5 + 0.05, -0.1, 1.04, 0.0, float(q[4]) + 0.06, "stone")
	for h: Array in holes:
		if not str(h[4]) in ["glass", "ward", "window"]:
			continue
		var s0 := float(h[0]); var s1 := float(h[1]); var y0 := float(h[2]); var y1 := float(h[3])
		if st.has("box") and lv == int(st.get("box_on", 1)):
			r.c3(st.box, 0.04)
			var dp := 0.20
			r.wbox(f, s0 - 0.10, s0 - 0.02, y0 - 0.12, y1 + 0.12, 0.0, dp, "alum")
			r.wbox(f, s1 + 0.02, s1 + 0.10, y0 - 0.12, y1 + 0.12, 0.0, dp, "alum")
			r.wbox(f, s0 - 0.10, s1 + 0.10, y1 + 0.04, y1 + 0.12, 0.0, dp + 0.05, "alum")
			r.wbox(f, s0 - 0.10, s1 + 0.10, y0 - 0.12, y0 - 0.06, 0.0, dp + 0.02, "alum")
		if str(w.side) in st.get("shade", []):
			r.c3(o.get("frame", [0.24, 0.23, 0.22]), 0.05)
			for i in 4:
				r.wbox(f, s0 - 0.10, s1 + 0.10, y1 + 0.13, y1 + 0.16, 0.16 + i * 0.17, 0.27 + i * 0.17, "alum")
			var m := maxi(2, int((s1 - s0) / 1.6) + 1)
			for i in m:
				var s := lerpf(s0, s1, float(i) / (m - 1))
				r.wbox(f, s - 0.02, s + 0.02, y1 + 0.10, y1 + 0.20, 0.0, 0.82, "alum")
		if r.rng.randf() < 0.45 and y0 > lo + 0.7:  # rain has run off the sill for twenty years
			var m := BarMesh.wall_pt(f[0], f[1], f[2], lerpf(s0, s1, r.rng.randf()), y0 - 0.12 - 0.45, 0.004)
			r.mark(m, BarMesh.wall_pt(f[0], 0, f[2], 0, 0, 1.0), r.rng.randf_range(0.7, 1.5), 0.9, 1)
	var L := b - a
	for i in int(L / 9.0):  # dirt from the ground, streaks from the coping
		var s := r.rng.randf_range(a + 1.0, b - 1.0)
		var nn := BarMesh.wall_pt(f[0], 0, f[2], 0, 0, 1.0)
		if free.call(s - 0.9, s + 0.9, hi - 1.7, hi):
			r.mark(BarMesh.wall_pt(f[0], f[1], f[2], s, hi - 0.86, 0.004), nn, 1.7, 1.5, 1)
		if lv == 0 and free.call(s - 1.0, s + 1.0, 0.0, 1.6):
			r.mark(BarMesh.wall_pt(f[0], f[1], f[2], s, 0.7, 0.075), nn, 1.8, 1.4, [14, 10, 5][i % 3])
	r.plain()


# --- things of a big house ----------------------------------------------------------------------------------------

# Drive-in canopy: w x d plate at y with a deep metal edge, a warm board soffit with round lamps, on clad columns [[x, z]]; text = letters on the edge towards -z / +z ("sides").
static func _porte(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var d := float(o.d); var y := float(o.get("y", 3.9)); var h := float(o.get("h", 0.75))
	var c: Array = o.get("color", [0.66, 0.65, 0.61])
	r.c3(o.get("soffit", [0.52, 0.36, 0.22]))
	r.level([-w * 0.5 + 0.12, -d * 0.5 + 0.12, w * 0.5 - 0.12, d * 0.5 - 0.12], y + 0.06, "plank", [], true)
	r.tint(0.38, 0.37, 0.35)
	r.level([-w * 0.5, -d * 0.5, w * 0.5, d * 0.5], y + h - 0.12, "asphalt")
	for f: Array in [["x", -d * 0.5, -1.0, -w * 0.5, w * 0.5], ["x", d * 0.5, 1.0, -w * 0.5, w * 0.5], ["z", -w * 0.5, -1.0, -d * 0.5, d * 0.5], ["z", w * 0.5, 1.0, -d * 0.5, d * 0.5]]:
		var n := maxi(1, roundi((float(f[4]) - float(f[3])) / 2.0))
		for i in n:
			var a := lerpf(f[3], f[4], float(i) / n) + 0.006; var b := lerpf(f[3], f[4], float(i + 1) / n) - 0.006
			r.c3(c, 0.05)
			r.wbox(f, a, b, y, y + h, -0.12, 0.0, "alum")
		r.c3(o.get("edge", [0.22, 0.21, 0.20]))
		r.wbox(f, float(f[3]) - 0.05, float(f[4]) + 0.05, y + h - 0.02, y + h + 0.10, -0.2, 0.06, "alum")
		r.wbox(f, float(f[3]) - 0.02, float(f[4]) + 0.02, y - 0.05, y + 0.05, -0.14, 0.03, "alum")
		if r.rng.randf() < 0.8:
			r.mark(BarMesh.wall_pt(f[0], f[1], f[2], lerpf(f[3], f[4], r.rng.randf_range(0.2, 0.8)), y + h * 0.45, 0.004), BarMesh.wall_pt(f[0], 0, f[2], 0, 0, 1.0), 1.6, h, 1)
	for p: Array in o.posts:
		r.c3(o.get("base", [0.62, 0.57, 0.48]), 0.04)
		r.box(Vector3(float(p[0]) - 0.42, 0, float(p[1]) - 0.42), Vector3(float(p[0]) + 0.42, 1.15, float(p[1]) + 0.42), "stone")
		r.tint(0.50, 0.48, 0.44)
		r.box(Vector3(float(p[0]) - 0.47, 1.15, float(p[1]) - 0.47), Vector3(float(p[0]) + 0.47, 1.23, float(p[1]) + 0.47), "stone")
		r.c3(o.get("post", [0.42, 0.22, 0.16]), 0.05)
		r.box(Vector3(float(p[0]) - 0.32, 1.23, float(p[1]) - 0.32), Vector3(float(p[0]) + 0.32, y, float(p[1]) + 0.32), "brick")
		r.solid(Vector3(p[0], y * 0.5, p[1]), Vector3(0.84, y, 0.84))
	r.k.box_xf(r.frame * Transform3D(Basis(), Vector3(0, y + h * 0.5, 0)), Vector3(w, h, d), "", true)
	var nx := maxi(1, roundi(w / 3.0)); var nz := maxi(1, roundi(d / 3.0))
	for i in nx:
		for j in nz:
			var q := Vector3(lerpf(-w * 0.5, w * 0.5, (i + 0.5) / nx), y + 0.055, lerpf(-d * 0.5, d * 0.5, (j + 0.5) / nz))
			r.tint(0.3)
			r.turned(q, [[0.0, -0.012], [0.17, -0.012], [0.17, 0.0]], "alum", 14)
			r.plain()
			r.turned(q - Vector3.UP * 0.014, [[0.0, 0.0], [0.12, 0.0]], "lamp" if r.rng.randf() < float(o.get("lit", 0.35)) else "glass_dark", 12, true)
	if o.has("text"):
		for s: Array in o.get("sides", [[0, -1]]):   # [0, -1] = towards -z, [1, 0] = towards +x
			var out := Vector3(float(s[0]) * (w * 0.5 + 0.03), y + h * 0.5 + 0.02, float(s[1]) * (d * 0.5 + 0.03))
			r.word(str(o.text), "oswald", float(o.get("size", h * 0.6)), out, rad_to_deg(atan2(float(s[0]), float(s[1]))), Color(o.ink[0], o.ink[1], o.ink[2]), float(o.get("word_lit", -1.0)), 0.06)


# A slab of stone panels, w wide, t thick, h high; words = [[text, size, y, lit]] on its -z side.
static func _blade_wall(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var h := float(o.h); var t := float(o.get("t", 0.7))
	var c: Array = o.get("color", [0.64, 0.58, 0.48])
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, t))
	var rows := roundi(h / 0.62)
	for f: Array in [["x", -t * 0.5, -1.0, -w * 0.5, w * 0.5], ["x", t * 0.5, 1.0, -w * 0.5, w * 0.5], ["z", -w * 0.5, -1.0, -t * 0.5, t * 0.5], ["z", w * 0.5, 1.0, -t * 0.5, t * 0.5]]:
		r.tint(0.20, 0.18, 0.16)
		r.wface(f, f[3], f[4], -0.2, h, -0.02, "paint")
		for j in rows:
			var y0 := -0.15 + (h + 0.15) * j / rows
			var L := float(f[4]) - float(f[3])
			var n := maxi(1, roundi(L / 1.25))
			var shift := 0.5 if j % 2 == 1 and n > 1 else 0.0
			for i in n + (1 if shift > 0.0 else 0):
				var a := maxf(float(f[3]), float(f[3]) + L * (i - shift) / n) + 0.006; var b := minf(float(f[4]), float(f[3]) + L * (i + 1 - shift) / n) - 0.006
				r.c3(c, 0.10)
				r.wquad(f, a, b, y0 + 0.006, y0 + (h + 0.15) / rows - 0.006, r.rng.randf_range(0.0, 0.012), "stone")
	r.tint(0.32, 0.31, 0.29)
	r.box(Vector3(-w * 0.5 - 0.06, h, -t * 0.5 - 0.06), Vector3(w * 0.5 + 0.06, h + 0.08, t * 0.5 + 0.06), "alum")
	for q: Array in o.get("words", []):
		r.fit = w * 0.9
		r.word(str(q[0]), "oswald", float(q[1]), Vector3(0, float(q[2]), -t * 0.5 - 0.03), 180, Color(o.ink[0], o.ink[1], o.ink[2]), float(q[3]) if q.size() > 3 else -1.0, 0.07)
		r.fit = 0.0
	r.mark(Vector3(w * 0.15, h - 0.9, -t * 0.5 - 0.02), Vector3(0, 0, -1), 1.4, 1.7, 1)


# A thin roof reaching out over a glass hall: rect at y, tilted up by rise towards +x or as "to" says, on round steel columns.
static func _big_roof(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var d := float(o.d); var y := float(o.y); var rise := float(o.get("rise", 0.9)); var t := 0.42
	var c: Array = o.get("color", [0.70, 0.69, 0.65])
	var H := func(x: float) -> float: return y + rise * (x / w + 0.5)
	var A := [Vector3(-w * 0.5, H.call(-w * 0.5), -d * 0.5), Vector3(w * 0.5, H.call(w * 0.5), -d * 0.5), Vector3(w * 0.5, H.call(w * 0.5), d * 0.5), Vector3(-w * 0.5, H.call(-w * 0.5), d * 0.5)]
	var up := Vector3.UP * t
	r.c3(o.get("soffit", [0.52, 0.36, 0.22]))
	r.face([A[0], A[1], A[2], A[3]], "plank")
	r.c3([0.50, 0.49, 0.46])
	r.face([A[3] + up, A[2] + up, A[1] + up, A[0] + up], "seam")
	r.c3(c, 0.03)
	for i in 4:
		var j := (i + 1) % 4
		r.face([A[j], A[i], A[i] + up, A[j] + up], "alum")
	for p: Array in o.get("posts", []):
		r.tint(0.60, 0.59, 0.56)
		r.turned(Vector3(p[0], 0, p[1]), [[0.32, 0.0], [0.32, 0.10], [0.15, 0.12], [0.15, H.call(float(p[0])) - 0.35], [0.24, H.call(float(p[0]))]], "alum", 18)
		r.solid_round(Vector3(p[0], 0, p[1]), 0.2, y)
	r.k.box_xf(r.frame * Transform3D(Basis(Vector3.BACK, atan2(rise, w)), Vector3(0, y + rise * 0.5 + t * 0.5, 0)), Vector3(w, t, d), "", true)


# A glazed bay standing out from a wall (front -z, the wall at z 0): w wide, h high, d deep; pairs of metal posts, thin transoms, opaque panes at the floors ("solid": [[y0, y1], ...]), and a
# free passage "door": [middle, width, height]. Lamps of the hall shine through it at night.
static func _glass_front(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var h := float(o.h); var d := float(o.get("d", 0.9)); var bay := float(o.get("bay", 1.5))
	var dr: Array = o.get("door", [0.0, 0.0, 0.0])
	var fc: Array = o.get("frame", [0.62, 0.63, 0.62])
	var ys: Array = [0.1]
	while float(ys[ys.size() - 1]) < h - 1.0:
		ys.append(float(ys[ys.size() - 1]) + (h - 0.1) / roundf((h - 0.1) / 1.45))
	ys[ys.size() - 1] = h
	var sides := [["x", -d, -1.0, -w * 0.5, w * 0.5], ["z", -w * 0.5, -1.0, -d, 0.0], ["z", w * 0.5, 1.0, -d, 0.0]]
	for f: Array in sides:
		var L := float(f[4]) - float(f[3])
		var n := maxi(1, roundi(L / bay))
		for i in n:
			var a := lerpf(f[3], f[4], float(i) / n); var b := lerpf(f[3], f[4], float(i + 1) / n)
			var way: bool = str(f[0]) == "x" and a < float(dr[0]) + float(dr[1]) * 0.5 - 0.05 and b > float(dr[0]) - float(dr[1]) * 0.5 + 0.05
			for j in ys.size() - 1:
				var y0 := float(ys[j]); var y1 := float(ys[j + 1])
				if way and y1 <= float(dr[2]) + 0.1:
					continue
				var mid := (y0 + y1) * 0.5
				var shut: bool = (o.get("solid", []) as Array).any(func(q: Array) -> bool: return mid > float(q[0]) and mid < float(q[1]))
				var roll := r.rng.randf()
				if shut:
					r.vary(Color(0.16, 0.24, 0.27), 0.12)
					r.wquad(f, a, b, y0, y1, -0.04, "plastic")
				elif roll < 0.07:
					Openings._shards(r, f, a + 0.03, b - 0.03, y0 + 0.03, y1 - 0.03)
				else:
					r.plain()
					r.wquad(f, a, b, y0, y1, -0.04, "glass")
					r.wquad([f[0], f[1], -float(f[2])], a, b, y0, y1, 0.04, "glass")
				if roll > 0.96:
					Openings._boards(r, f, a, b, y0 + 0.1, y1 - 0.1, 3)
		for i in n + 1:
			var s := lerpf(f[3], f[4], float(i) / n)
			var foot := 0.0
			if str(f[0]) == "x" and s > float(dr[0]) - float(dr[1]) * 0.5 + 0.05 and s < float(dr[0]) + float(dr[1]) * 0.5 - 0.05:
				foot = float(dr[2])
			r.c3(fc, 0.04)
			r.wbox(f, s - 0.035, s + 0.035, foot, h, -0.10, 0.16, "alum")
			if foot == 0.0:
				r.solid(BarMesh.wall_pt(f[0], f[1], f[2], s, h * 0.5, 0.0), Vector3(0.12, h, 0.12))
		for y: float in ys:
			r.c3(fc, 0.04)
			var runs: Array = [[f[3], f[4]]]
			if str(f[0]) == "x" and y < float(dr[2]) - 0.1 and float(dr[1]) > 0.0:
				runs = [[f[3], float(dr[0]) - float(dr[1]) * 0.5], [float(dr[0]) + float(dr[1]) * 0.5, f[4]]]
			for q: Array in runs:
				r.wbox(f, q[0], q[1], y - 0.03, y + 0.03, -0.08, 0.02, "alum")
	for q: Array in ([[-w * 0.5, float(dr[0]) - float(dr[1]) * 0.5], [float(dr[0]) + float(dr[1]) * 0.5, w * 0.5]] if float(dr[1]) > 0.0 else [[-w * 0.5, w * 0.5]]):
		r.solid(Vector3((float(q[0]) + float(q[1])) * 0.5, 1.5, -d), Vector3(float(q[1]) - float(q[0]), 3.0, 0.08))
		r.tint(0.52, 0.49, 0.42)
		r.box(Vector3(q[0], -0.1, -d - 0.12), Vector3(q[1], 0.24, 0.0), "stone")
	r.tint(0.34, 0.34, 0.33)
	r.box(Vector3(-w * 0.5 - 0.1, h, -d - 0.14), Vector3(w * 0.5 + 0.1, h + 0.16, 0.0), "alum")


# The deck: a steel plate on short legs with a ring, an H and lamps on its edge, a net round it, steps, a windsock.
static func _helipad(r: PlaceMesh, o: Dictionary) -> void:
	var a := float(o.get("size", 15.0)) * 0.5; var h := float(o.get("h", 0.9))
	var oct: Array = []
	var cut := a * 0.42
	for p: Array in [[-cut, -a], [cut, -a], [a, -cut], [a, cut], [cut, a], [-cut, a], [-a, cut], [-a, -cut]]:
		oct.append(Vector3(p[0], h, p[1]))
	var top := oct.duplicate()
	top.reverse()
	r.tint(0.36, 0.37, 0.36)
	r.face(top, "concrete")
	r.tint(0.42, 0.41, 0.39)
	for i in 8:
		var p: Vector3 = oct[i]; var q: Vector3 = oct[(i + 1) % 8]
		r.face([q, p, p - Vector3.UP * 0.35, q - Vector3.UP * 0.35], "alum", true)
		var out := Vector3((p + q).x, 0, (p + q).z).normalized()
		r.tint(0.30)
		var n := maxi(2, int(p.distance_to(q) / 1.4))
		for j in n + 1:  # the safety net's arms
			var m := p.lerp(q, float(j) / n) - Vector3.UP * 0.12
			r.pipe(m, m + out * 1.3 + Vector3.UP * 0.1, 0.02, "iron", 5)
		for e: float in [0.45, 0.9, 1.3]:
			r.pipe(p + out * e - Vector3.UP * (0.12 - e * 0.08), q + out * e - Vector3.UP * (0.12 - e * 0.08), 0.010, "iron", 4)
		r.tint(0.42, 0.41, 0.39)
	r.solid(Vector3(0, h - 0.18, 0), Vector3(a * 2.0, 0.36, cut * 2.0))
	r.solid(Vector3(0, h - 0.18, 0), Vector3(cut * 2.0, 0.36, a * 2.0))
	r.solid(Vector3(0, h - 0.18, 0), Vector3(a * 1.42, 0.36, a * 1.42))
	for x: float in [-a * 0.7, 0.0, a * 0.7]:
		for z: float in [-a * 0.7, 0.0, a * 0.7]:
			r.box(Vector3(x - 0.12, -0.05, z - 0.12), Vector3(x + 0.12, h - 0.1, z + 0.12), "iron")
	var y := h + 0.012
	r.tint(0.80, 0.78, 0.70)   # painted ring and H, worn away here and there
	var n := 44
	for i in n:
		if i % 11 == 4:
			continue
		var p0 := TAU * i / n; var p1 := TAU * (i + 1) / n
		r.face([Vector3(cos(p0) * a * 0.66, y, sin(p0) * a * 0.66), Vector3(cos(p0) * a * 0.72, y, sin(p0) * a * 0.72), Vector3(cos(p1) * a * 0.72, y, sin(p1) * a * 0.72), Vector3(cos(p1) * a * 0.66, y, sin(p1) * a * 0.66)], "paint", true)
	r.tint(0.62, 0.12, 0.10)
	for b: Array in [[-1.7, -2.3, -0.95, 2.3], [0.95, -2.3, 1.7, 2.3], [-0.95, -0.4, 0.95, 0.4]]:
		r.level(b, y, "paint")
	for i in 8:
		var p: Vector3 = oct[i]
		r.c3([0.75, 0.62, 0.10])
		r.turned(p * Vector3(0.95, 1, 0.95), [[0.10, 0.0], [0.10, 0.06], [0.07, 0.14], [0.0, 0.16]], "plastic", 9)
	for i in 5:
		r.mark(Vector3(r.rng.randf_range(-a * 0.6, a * 0.6), y + 0.002, r.rng.randf_range(-a * 0.6, a * 0.6)), Vector3.UP, 2.4, 2.4, [6, 14, 5, 6, 3][i], r.rng.randf() * 360)
	# steps up to it, at -z
	r.k.ramp(r.frame * Vector3(0, 0, -a - 2.2), r.frame * Vector3(0, h, -a), 2.0, 0.2, "")
	for i in 5:
		r.tint(0.45, 0.44, 0.42)
		r.bx(Vector3(0, h * (i + 0.5) / 5.0, -a - 2.0 + i * 0.42), Vector3(2.0, 0.05, 0.44), "steel")
	for x: float in [-1.0, 1.0]:
		r.pipe(Vector3(x, 0.95, -a - 2.1), Vector3(x, h + 0.95, -a), 0.025, "iron", 6)
		r.pipe(Vector3(x, 0, -a - 2.1), Vector3(x, 0.95, -a - 2.1), 0.022, "iron", 6)
	# windsock
	var ws := Vector3(a + 2.2, 0, -a)
	r.tint(0.55)
	r.pipe(ws, ws + Vector3.UP * 4.6, 0.04, "steel", 8)
	r.vary(Color(0.78, 0.34, 0.10), 0.1)
	r.face([ws + Vector3(0.05, 4.5, 0), ws + Vector3(1.5, 3.9, 0.3), ws + Vector3(1.6, 3.65, 0.25), ws + Vector3(0.05, 4.05, 0)], "cloth", true)


# A box of louvres round the machines on the roof: rect of the frame w x d, h high.
static func _louvres(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w) * 0.5; var d := float(o.d) * 0.5; var h := float(o.get("h", 2.2))
	for f: Array in [["x", -d, -1.0, -w, w], ["x", d, 1.0, -w, w], ["z", -w, -1.0, -d, d], ["z", w, 1.0, -d, d]]:
		var L := float(f[4]) - float(f[3])
		var n := maxi(1, roundi(L / 2.4))
		r.tint(0.10)
		r.wquad(f, f[3], f[4], 0.0, h, -0.10, "paint")
		for i in n:
			var a := lerpf(f[3], f[4], float(i) / n) + 0.03; var b := lerpf(f[3], f[4], float(i + 1) / n) - 0.03
			if r.rng.randf() < 0.05:
				continue
			r.c3(o.get("color", [0.58, 0.57, 0.53]), 0.06)
			var m := int(h / 0.22)
			for j in m:
				var y := 0.1 + (h - 0.15) * j / m
				var p := [BarMesh.wall_pt(f[0], f[1], f[2], a, y, 0.05), BarMesh.wall_pt(f[0], f[1], f[2], b, y, 0.05), BarMesh.wall_pt(f[0], f[1], f[2], b, y + 0.19, -0.07), BarMesh.wall_pt(f[0], f[1], f[2], a, y + 0.19, -0.07)]
				if (p[1] - p[0]).cross(p[3] - p[0]).dot(BarMesh.wall_pt(f[0], 0, f[2], 0, 0, 1.0)) < 0.0:
					p = [p[1], p[0], p[3], p[2]]
				r.quad(p[0], p[1], p[2], p[3], "alum")
		r.c3([0.34, 0.33, 0.31])
		for i in n + 1:
			var s := lerpf(f[3], f[4], float(i) / n)
			r.wbox(f, s - 0.04, s + 0.04, 0.0, h + 0.05, -0.12, 0.03, "alum")
		r.wbox(f, f[3], f[4], h, h + 0.08, -0.12, 0.06, "alum")
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w * 2.0, h, d * 2.0))


# The little house over the stairs on the roof: rect [x0, z0, x1, z1] in the frame, h high, a doorway in the side "door" (n s w e) at [middle, width].
static func _stair_house(r: PlaceMesh, o: Dictionary) -> void:
	var q: Array = o.rect; var h := float(o.get("h", 2.7)); var t := 0.18
	var c: Array = o.get("color", [0.60, 0.59, 0.55])
	for f: Array in [["n", "x", q[1], -1.0, q[0], q[2]], ["s", "x", q[3], 1.0, q[0], q[2]], ["w", "z", q[0], -1.0, q[1], q[3]], ["e", "z", q[2], 1.0, q[1], q[3]]]:
		var holes: Array = []
		if str(f[0]) == str(o.door):
			holes = [[float(o.at[0]) - float(o.at[1]) * 0.5, float(o.at[0]) + float(o.at[1]) * 0.5, 0.02, 2.2]]
		var out := [f[1], float(f[2]), f[3]]
		var inn := [f[1], float(f[2]) - float(f[3]) * t, -float(f[3])]
		r.c3(c, 0.03)
		r.wface(out, f[4], f[5], 0.0, h, 0.0, "seam", holes)
		r.tint(0.55, 0.54, 0.50)
		r.wface(inn, float(f[4]) + t, float(f[5]) - t, 0.0, h, 0.0, "block", holes)
		for y: Array in holes:
			r.c3([0.30, 0.30, 0.29])
			r.wbox(out, float(y[0]) - 0.06, y[0], y[2], y[3], -t, 0.03, "alum")
			r.wbox(out, y[1], float(y[1]) + 0.06, y[2], y[3], -t, 0.03, "alum")
			r.wbox(out, float(y[0]) - 0.06, float(y[1]) + 0.06, y[3], float(y[3]) + 0.08, -t, 0.03, "alum")
			var n := BarMesh.wall_pt(f[1], 0, f[3], 0, 0, 1.0)
			r.push(BarMesh.wall_pt(f[1], f[2], f[3], float(y[0]) + 0.02, 0.03, 0.02), rad_to_deg(atan2(n.x, n.z)) + 12.0)
			Openings.leaf(r, float(y[1]) - float(y[0]) - 0.06, 2.12, [0.42, 0.44, 0.42])
			r.pop()
		var along := float(f[5]) - float(f[4])
		for s: Array in ([[f[4], f[5], 0.0, h]] if holes.is_empty() else [[f[4], holes[0][0], 0.0, h], [holes[0][1], f[5], 0.0, h], [holes[0][0], holes[0][1], 2.2, h]]):
			var mid := (float(s[0]) + float(s[1])) * 0.5
			var ctr := BarMesh.wall_pt(f[1], float(f[2]) - float(f[3]) * t * 0.5, 1.0, mid, (float(s[2]) + float(s[3])) * 0.5, 0.0)
			var sz := Vector3(float(s[1]) - float(s[0]), float(s[3]) - float(s[2]), t) if str(f[1]) == "x" else Vector3(t, float(s[3]) - float(s[2]), float(s[1]) - float(s[0]))
			r.solid(ctr, sz)
		along = along
	r.tint(0.34, 0.33, 0.31)
	r.level(q, h + 0.12, "asphalt")
	r.box(Vector3(float(q[0]) - 0.15, h, float(q[1]) - 0.15), Vector3(float(q[2]) + 0.15, h + 0.11, float(q[3]) + 0.15), "alum")
	r.solid(Vector3((float(q[0]) + float(q[2])) * 0.5, h + 0.06, (float(q[1]) + float(q[3])) * 0.5), Vector3(float(q[2]) - float(q[0]), 0.12, float(q[3]) - float(q[1])))


# Vents, pipes, gravel patches, a hatch, puddles scattered over a flat roof w x d.
static func _roof_kit(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w) * 0.5; var d := float(o.d) * 0.5
	for i in int(o.get("n", 8)):
		var p := Vector3(r.rng.randf_range(-w, w), 0, r.rng.randf_range(-d, d))
		if (o.get("not", []) as Array).any(func(q: Array) -> bool: return p.x > float(q[0]) - 5.5 and p.x < float(q[2]) + 0.8 and p.z > float(q[1]) - 0.8 and p.z < float(q[3]) + 0.8):
			continue  # a yard, the stairs
		match i % 4:
			0:
				r.tint(0.55)
				r.turned(p, [[0.10, 0.0], [0.10, 0.6], [0.22, 0.62], [0.24, 0.72], [0.0, 0.84]], "alum", 12)
			1:
				r.tint(0.60, 0.59, 0.55)
				r.soft(p + Vector3.UP * 0.32, Vector3(0.9, 0.64, 0.9), 0.03, "paint")
				r.tint(0.2)
				r.turned(p + Vector3.UP * 0.64, [[0.36, 0.0], [0.36, 0.08], [0.0, 0.10]], "paint", 14)
				r.solid(p + Vector3.UP * 0.32, Vector3(0.9, 0.64, 0.9))
			2: r.mark(p + Vector3.UP * 0.004, Vector3.UP, r.rng.randf_range(1.4, 3.2), r.rng.randf_range(1.4, 3.2), [0, 14, 10][i / 4 % 3], r.rng.randf() * 360)
			3:
				r.tint(0.45, 0.30, 0.16)
				r.pipe(p + Vector3.UP * 0.12, p + Vector3(r.rng.randf_range(2.0, 5.0), 0.12, 0), 0.04, "paint", 6)
				for e in 3:
					r.bx(p + Vector3(e * 0.9, 0.05, 0), Vector3(0.1, 0.1, 0.3), "wood")


static func _bollards(r: PlaceMesh, o: Dictionary) -> void:
	for i in int(o.n):
		var p := Vector3(i * float(o.get("step", 1.5)), 0, 0)
		if r.rng.randf() < 0.08:
			continue
		r.push(p, 0, r.rng.randf_range(-14, 14) if r.rng.randf() < 0.15 else 0.0)
		r.c3(o.get("color", [0.72, 0.58, 0.12]), 0.08)
		r.turned(Vector3.ZERO, [[0.085, 0.0], [0.085, 0.95], [0.06, 1.0], [0.0, 1.02]], "paint", 12)
		r.pop()
		r.solid_round(p, 0.09, 1.0)


# Dead and living creeper on a wall (the frame stands on the wall, front -z): stems that branch upwards, leaves in clumps. w x h.
static func _vines(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var h := float(o.h)
	for i in int(w * 1.6):
		var p := Vector3(r.rng.randf_range(-w * 0.5, w * 0.5), 0, -0.03)
		var pts := PackedVector3Array([p])
		var goal := h * r.rng.randf_range(0.45, 1.0) * (1.0 - 0.5 * absf(p.x) / w)
		while p.y < goal and pts.size() < 14:
			p += Vector3(r.rng.randf_range(-0.28, 0.28), r.rng.randf_range(0.25, 0.55), 0)
			p.z = -0.03 - r.rng.randf() * 0.03
			pts.append(p)
			for l in r.rng.randi_range(5, 9):
				var c := p + Vector3(r.rng.randf_range(-0.3, 0.3), r.rng.randf_range(-0.25, 0.25), -0.02 - r.rng.randf() * 0.05)
				var s := r.rng.randf_range(0.035, 0.075)
				r.vary(Color(0.20, 0.26, 0.10) if r.rng.randf() < 0.7 else Color(0.40, 0.26, 0.12), 0.3)
				var q := Basis.from_euler(Vector3(r.rng.randf_range(-0.7, 0.3), r.rng.randf_range(-0.6, 0.6), r.rng.randf() * TAU))
				r.face([c + q * Vector3(0, -s, 0), c + q * Vector3(-s * 0.8, 0, 0.01), c + q * Vector3(0, s, 0), c + q * Vector3(s * 0.8, 0, 0.01)], "cloth", true)
		if pts.size() > 2:
			r.tint(0.26, 0.20, 0.13)
			r.tube(pts, 0.012, "wood", 4)


# A glass shelter with a bench.
static func _bus_stop(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 3.6))
	r.tint(0.26)
	for x: float in [-w * 0.5, 0.0, w * 0.5]:
		r.box(Vector3(x - 0.04, 0, 0.62), Vector3(x + 0.04, 2.35, 0.70), "alum")
		r.box(Vector3(x - 0.04, 2.27, -0.8), Vector3(x + 0.04, 2.35, 0.70), "alum")
	r.box(Vector3(-w * 0.5 - 0.1, 2.35, -0.9), Vector3(w * 0.5 + 0.1, 2.42, 0.8), "alum")
	r.plain()
	for x: float in [-w * 0.25, w * 0.25]:
		if r.rng.randf() < 0.6:
			r.quad(Vector3(x + w * 0.24, 0.3, 0.66), Vector3(x - w * 0.24, 0.3, 0.66), Vector3(x - w * 0.24, 2.2, 0.66), Vector3(x + w * 0.24, 2.2, 0.66), "glass")
	r.c3([0.44, 0.30, 0.20])
	r.soft(Vector3(0, 0.46, 0.4), Vector3(w - 0.4, 0.05, 0.38), 0.015, "plank")
	for x: float in [-w * 0.35, w * 0.35]:
		r.tint(0.3)
		r.box(Vector3(x - 0.03, 0, 0.3), Vector3(x + 0.03, 0.44, 0.5), "iron")
	r.solid(Vector3(0, 1.2, 0.66), Vector3(w, 2.4, 0.1))
	r.solid(Vector3(0, 0.25, 0.4), Vector3(w - 0.4, 0.5, 0.38))


# Temporary fence panels on concrete feet along +x (w long): some leaning, one down.
static func _fence(r: PlaceMesh, o: Dictionary) -> void:
	var n := maxi(1, roundi(float(o.w) / 2.4))
	for i in n:
		var down := r.rng.randf() < float(o.get("down", 0.12))
		r.push(Vector3(i * 2.4, 0.06 if down else 0.0, 0), r.rng.randf_range(-3, 3), -86.0 if down else r.rng.randf_range(-3, 3))
		r.tint(0.52)
		for x: float in [0.04, 2.32]:
			r.pipe(Vector3(x, 0, 0), Vector3(x, 1.95, 0), 0.02, "steel", 6)
		for y: float in [0.12, 1.92]:
			r.pipe(Vector3(0.04, y, 0), Vector3(2.32, y, 0), 0.016, "steel", 5)
		for e in 18:
			r.pipe(Vector3(0.04 + e * 0.128, 0.12, 0), Vector3(0.04 + e * 0.128, 1.92, 0), 0.0035, "steel", 3)
		for e in 7:
			r.pipe(Vector3(0.04, 0.3 + e * 0.25, 0), Vector3(2.32, 0.3 + e * 0.25, 0), 0.0035, "steel", 3)
		r.pop()
		if not down:
			r.tint(0.5, 0.48, 0.44)
			r.soft(Vector3(i * 2.4, 0.07, 0), Vector3(0.24, 0.14, 0.7), 0.03, "concrete")
			r.solid(Vector3(i * 2.4 + 1.18, 0.95, 0), Vector3(2.3, 1.9, 0.08))
