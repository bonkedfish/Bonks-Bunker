# WindMaterial — D-151 one shared ShaderMaterial per wind mode (shaders/wind_motion.gdshader) for the generated props
# the wind moves, saved next to the clutter meshes as wind_<mode>.tres (offline import only).
# Modes: swing (hanging signs), flag, rattle (chain-link), door (ajar doors), skitter (loose papers / bags), tarp.
# Depends on: shaders/wind_motion.gdshader.
class_name WindMaterial
extends RefCounted

const MODES := {"swing": 0, "flag": 1, "rattle": 2, "door": 3, "skitter": 4, "tarp": 5}

static var _made := {}


static func make(dir: String, mode: String, pivot_y := 1.0) -> ShaderMaterial:
	var key := "%s_%s" % [mode, pivot_y]
	if _made.has(key):
		return _made[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/wind_motion.gdshader")
	m.set_shader_parameter("mode", int(MODES[mode]))
	m.set_shader_parameter("pivot_y", pivot_y)
	ResourceSaver.save(m, "%s/wind_%s_%d.tres" % [dir, mode, roundi(pivot_y * 100.0)], ResourceSaver.FLAG_CHANGE_PATH)
	_made[key] = m
	return m
