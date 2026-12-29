# SignMaker - D-197 every sign in the world: text in a real font (assets/fonts, data/art/fonts.json) on a physical
# backing - a painted board with a frame, a lit box, a round badge, a hanging blade, a carved wood plank, a cloth
# banner - or painted straight onto the surface, styled by data/art/sign_styles.json. Signs are made by the landmark
# and map builders (tool time) and a few runtime scripts. Front = local +Z (Label3D convention). A sign whose data
# says "mount": "auto" (the default for boards) gets a SignMount child: on load it presses the board flat against the
# wall behind it, or stands it on two posts when there is none, so no sign floats.
# Sign data: {text, pos [x, y, z], yaw_deg?, pitch_deg?, style?, size? (font px), color?, mount? ("auto" | "free" |
# "hang" | "painted"), visible_m?, sub? (second line in the style's sub font)}. Depends on: DataLoader, SignMount.
class_name SignMaker
extends RefCounted

const STYLES_PATH := "res://data/art/sign_styles.json"
const FONTS_DIR := "res://assets/fonts"
const PX := 0.01  # metres per font pixel (the size numbers already in the landmark data)

static var _styles: Dictionary = {}
static var _fonts: Dictionary = {}
static var _mats: Dictionary = {}


static func styles() -> Dictionary:
	if _styles.is_empty():
		_styles = DataLoader.load_json(STYLES_PATH).get("styles", {})
	return _styles


static func font(id: String) -> Font:
	if id == "" or id == "default":
		return null
	if not _fonts.has(id):
		var path := "%s/%s.ttf" % [FONTS_DIR, id]
		_fonts[id] = load(path) if ResourceLoader.exists(path) else null
	return _fonts[id]


# Builds the sign under `parent` and returns its root (a Node3D named `node_name`). `fallback_style` is used when
# the data names none (each builder passes the kind of place it builds: school, park, storefront...).
static func make(parent: Node, s: Dictionary, node_name: String, fallback_style := "plain") -> Node3D:
	var st: Dictionary = styles().get(str(s.get("style", fallback_style)), styles().get("plain", {}))
	var root := Node3D.new()
	root.name = node_name
	var p: Array = s.get("pos", [0, 0, 0])
	root.position = Vector3(p[0], p[1], p[2])
	root.rotation = Vector3(deg_to_rad(float(s.get("pitch_deg", 0.0))), deg_to_rad(float(s.get("yaw_deg", 0.0))), 0.0)
	parent.add_child(root)
	var text := str(s.text)
	if bool(st.get("upper", false)):
		text = text.to_upper()
	var size := int(s.get("size", st.get("size", 60)))
	var col: Array = s.get("color", st.get("color", [0.95, 0.95, 0.92]))
	var f := font(str(st.get("font", "")))
	var vis := float(s.get("visible_m", st.get("visible_m", 120.0)))
	var back: Dictionary = st.get("backing", {})
	var kind := str(back.get("kind", "none"))
	var depth := float(back.get("depth", 0.06))
	var l := Label3D.new()
	l.name = "Text"
	l.text = text
	l.font = f
	l.font_size = size
	l.pixel_size = float(s.get("px", PX))  # D-227 "px": fine handwriting (painted signs only)
	l.outline_size = int(st.get("outline", 0))
	var oc: Array = st.get("outline_color", [0, 0, 0])
	l.outline_modulate = Color(oc[0], oc[1], oc[2])
	l.modulate = Color(col[0], col[1], col[2])
	l.shaded = not bool(st.get("lit", false))
	l.double_sided = false
	l.line_spacing = float(st.get("line_spacing", 0.0))
	l.visibility_range_end = vis
	l.position.z = depth + 0.006 if kind != "none" else 0.004
	root.add_child(l)
	var lines := text.split("\n")
	var sz := _text_size(f, text, size)
	if s.has("sub") and str(s.sub) != "":
		var sub := l.duplicate() as Label3D
		sub.name = "Sub"
		sub.text = str(s.sub)
		sub.font = font(str(st.get("sub_font", st.get("font", ""))))
		sub.font_size = int(size * float(st.get("sub_scale", 0.45)))
		var sc: Array = st.get("sub_color", col)
		sub.modulate = Color(sc[0], sc[1], sc[2])
		var ssz := _text_size(sub.font, sub.text, sub.font_size)
		l.position.y += ssz.y * 0.5
		sub.position.y = l.position.y - sz.y * 0.5 - ssz.y * 0.5
		root.add_child(sub)
		sz = Vector2(maxf(sz.x, ssz.x), sz.y + ssz.y)
	if kind != "none":
		var pad: Array = back.get("pad", [0.25, 0.15])
		var w := sz.x + float(pad[0]) * 2.0
		var h := sz.y + float(pad[1]) * 2.0
		if kind == "badge":  # round lit badge (Brix)
			w = maxf(w, h)
			h = w
		_board(root, kind, back, w, h, depth, vis)
	var mount := str(s.get("mount", st.get("mount", "auto" if kind != "none" else "painted")))
	if mount == "auto" or mount == "hang":
		var m := SignMount.new()
		m.mode = mount
		m.name = "Mount"
		m.height = sz.y + float(back.get("pad", [0.25, 0.15])[1]) * 2.0
		m.width = sz.x + float(back.get("pad", [0.25, 0.15])[0]) * 2.0
		m.depth = depth
		m.post_color = _color(back.get("post", [0.25, 0.25, 0.27]))
		root.add_child(m)
	if bool(st.get("lit", false)) and st.has("light"):
		var lc: Array = st.light
		var light := OmniLight3D.new()
		light.light_color = Color(lc[0], lc[1], lc[2])
		light.light_energy = 0.6
		light.omni_range = maxf(sz.x, 2.0)
		light.position = Vector3(0, 0, 0.6)
		light.distance_fade_enabled = true
		light.distance_fade_begin = 40.0
		light.distance_fade_length = 10.0
		root.add_child(light)
	if lines.size() > 0:
		root.set_meta("sign_text", text)
	return root


static func _text_size(f: Font, text: String, size: int) -> Vector2:
	var ff: Font = f if f else ThemeDB.fallback_font
	return ff.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, size) * PX


static func _color(a: Array) -> Color:
	return Color(a[0], a[1], a[2])


# The backing behind the text: board (+ frame), box (lit cabinet), badge (round), plank (wood, ragged ends),
# banner (cloth, sags a little), blade (hanging off the wall on a bracket). Looks only; the wall it sits on collides.
static func _board(root: Node3D, kind: String, back: Dictionary, w: float, h: float, depth: float, vis: float) -> void:
	var c := _color(back.get("color", [0.1, 0.1, 0.12]))
	var mi := MeshInstance3D.new()
	mi.name = "Board"
	if kind == "badge":
		var cyl := CylinderMesh.new()
		cyl.top_radius = w * 0.5
		cyl.bottom_radius = w * 0.5
		cyl.height = depth
		cyl.radial_segments = 32
		mi.mesh = cyl
		mi.rotation.x = PI * 0.5
	else:
		var box := BoxMesh.new()
		box.size = Vector3(w, h, depth)
		mi.mesh = box
	mi.position.z = depth * 0.5
	mi.material_override = _mat(c, float(back.get("rough", 0.8)), float(back.get("glow", 0.0)))
	mi.visibility_range_end = vis
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	if back.has("frame"):
		var fc := _color(back.frame)
		var t := float(back.get("frame_m", 0.06))
		for e: Array in [[0, h * 0.5, w + t * 2.0, t], [0, -h * 0.5, w + t * 2.0, t], [-w * 0.5, 0, t, h], [w * 0.5, 0, t, h]]:
			var fm := MeshInstance3D.new()
			var fb := BoxMesh.new()
			fb.size = Vector3(float(e[2]), float(e[3]), depth + 0.02)
			fm.mesh = fb
			fm.position = Vector3(float(e[0]), float(e[1]), depth * 0.5)
			fm.material_override = _mat(fc, 0.6, 0.0)
			fm.visibility_range_end = vis
			fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(fm)
	if kind == "blade":  # bracket arm back to the wall above the blade
		var arm := MeshInstance3D.new()
		var ab := BoxMesh.new()
		ab.size = Vector3(0.05, 0.05, 0.9)
		arm.mesh = ab
		arm.position = Vector3(0, h * 0.5 + 0.08, -0.35)
		arm.material_override = _mat(Color(0.12, 0.12, 0.12), 0.5, 0.0)
		root.add_child(arm)


static func _mat(c: Color, rough: float, glow: float) -> StandardMaterial3D:
	var key := "%s_%.2f_%.2f" % [c.to_html(false), rough, glow]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = glow
		_mats[key] = m
	return _mats[key]
