# ClubWear - D-217 how used Sweet Sensations looks: reads and checks data/club/<club id>.json "wear" and hands it to the materials of the
# built room (every shader with a "wear" value: shaders/club_wear.gdshaderinc). strength 0 = spotless as in D-216, 1 = five years of
# careful use. Looks only, set once when the club is loaded. Depends on: nothing (the room comes from tools/landmarks/club_wear.gd).
class_name ClubWear
extends RefCounted

const MAX_WALKS := 16
const MAX_BULBS := 8


# The checked settings; anything wrong is named and left out, so the club never looks worse than without wear.
static func read(cfg: Dictionary) -> Dictionary:
	var out := {"strength": 0.0, "ground": [], "balcony": [], "dead_bulbs": []}
	var d: Variant = cfg.get("wear", {})
	if not d is Dictionary or (d as Dictionary).is_empty():
		return out
	var s: Variant = d.get("strength")
	if not (s is float or s is int) or float(s) < 0.0 or float(s) > 2.0:
		push_error("ClubWear: strength should be a number from 0 to 2, not %s" % [s])
		return out
	out.strength = float(s)
	for key: String in ["ground", "balcony", "dead_bulbs"]:
		var n := 3 if key == "dead_bulbs" else 4
		for e: Variant in d.get(key, []):
			if e is Array and e.size() == n and e.all(func(v: Variant) -> bool: return v is float or v is int):
				out[key].append(e)
			else:
				push_error("ClubWear: %s wants lists of %d numbers, not %s" % [key, n, e])
	if out.ground.size() + out.balcony.size() > MAX_WALKS or out.dead_bulbs.size() > MAX_BULBS:
		push_error("ClubWear: at most %d walked lines and %d dead bulbs" % [MAX_WALKS, MAX_BULBS])
		out.ground = out.ground.slice(0, MAX_WALKS)
		out.balcony = out.balcony.slice(0, MAX_WALKS - out.ground.size())
		out.dead_bulbs = out.dead_bulbs.slice(0, MAX_BULBS)
	return out


# room = the landmark's root, w = what read() gave.
static func dress(room: Node, w: Dictionary) -> void:
	var walks := PackedVector4Array()
	for l: Array in w.ground + w.balcony:
		walks.append(Vector4(l[0], l[1], l[2], l[3]))
	walks.resize(MAX_WALKS)
	var bulbs := PackedVector3Array()
	for b: Array in w.dead_bulbs:
		bulbs.append(Vector3(b[0], b[1], b[2]))
	while bulbs.size() < MAX_BULBS:
		bulbs.append(Vector3(0, -99, 0))
	for m in _materials(room):
		m.set_shader_parameter("walks", walks)
		m.set_shader_parameter("walks_ground", w.ground.size())
		m.set_shader_parameter("walks_all", w.ground.size() + w.balcony.size())
		m.set_shader_parameter("dead", bulbs)
	show_strength(room, float(w.strength))


static func show_strength(room: Node, strength: float) -> void:
	for m in _materials(room):
		m.set_shader_parameter("wear", strength)
	var marks := room.get_node_or_null("Mesh_club_marks") as Node3D
	if marks:
		marks.visible = strength > 0.0


# The room's own shader materials and the LED screens (ClubLights makes those).
static func _materials(room: Node) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		if m and m.shader and m.shader.resource_path.get_file() in WORN and not out.has(m):
			out.append(m)
	return out


const WORN := ["club_worn.gdshader", "club_worn_tex.gdshader", "club_marks.gdshader", "club_floor.gdshader", "club_stage_top.gdshader",
	"club_bulb.gdshader", "club_led.gdshader"]
