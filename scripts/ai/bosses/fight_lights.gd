# FightLights - the gym's own lamps in Hunter's fight (D-218): full, flickering, out (only the red emergency lamps, the breaker's beacon and
# the torches), half (phase 3, the fire does the rest). Lamps: Light3D "GymLight_*" (meta "role": "main" | "emergency") and the glowing glass
# mesh "GymLamps", made by tools/landmarks/khs_gym.gd. Also turns the room's flat ambient (InteriorLook's probe) down with them.
# Eased and never faster than 3 changes a second. Depends on: DetentionFight, GymBreaker, InteriorLook.
class_name FightLights
extends Node3D

const FLICKER := [1.0, 0.25, 0.9, 0.15, 0.7, 0.35]  # a value every 0.18 s

var f: DetentionFight
var _main: Array[Light3D] = []
var _red: Array[Light3D] = []
var _base := {}
var _glass: BaseMaterial3D
var _glass_base := 1.0
var _now := 1.0
var _shown := -1.0
var _flicker := 0.0
var _probe: ReflectionProbe
var _probe_i := 1.0
var _look: Node


func setup(fight: DetentionFight) -> void:
	f = fight


func school_ready() -> void:
	_main.clear()
	_red.clear()
	_shown = -1.0
	_probe = null
	for n: Node in f.school.get_children():
		if n is Light3D and str(n.name).begins_with("GymLight"):
			_base[n] = (n as Light3D).light_energy
			(_red if str(n.get_meta("role", "main")) == "emergency" else _main).append(n)
	var g := f.school.get_node_or_null("GymLamps") as MeshInstance3D
	if g and g.material_override is BaseMaterial3D:
		_glass = g.material_override
		_glass_base = float(g.get_meta("energy", _glass.emission_energy_multiplier))


func state_changed() -> void:
	var b := f.school.get_node_or_null("GymBreaker") if f.school else null
	if b:
		b.show_power(f.power > 0.0)


func flicker(seconds: float) -> void:
	_flicker = seconds


func _process(delta: float) -> void:
	if f == null or f.school == null:
		return
	_flicker = maxf(_flicker - delta, 0.0)
	var want := f.power
	if _flicker > 0.0 and f.power > 0.0:
		want *= FLICKER[int(_flicker / 0.18) % FLICKER.size()]
	_now = lerpf(_now, want, 1.0 - exp(-delta * (22.0 if want < _now else 9.0)))
	if absf(_now - want) < 0.004:
		_now = want
	if _now == _shown and _probe != null:
		return
	_shown = _now
	for l in _main:
		l.visible = _now > 0.01
		l.light_energy = float(_base[l]) * _now
	for l in _red:
		l.visible = _now < 0.95
		l.light_energy = float(_base[l]) * (1.0 - _now * 0.8)
	if _glass:
		_glass.emission_energy_multiplier = _glass_base * _now
	_dim_room()


# InteriorLook finds no room in a hall this high (its rays end after 8 m), so the outdoor sky would light it even in a blackout. The
# gym gets its own probe with a flat ambient, kept with InteriorLook's others: only things inside this box are dimmed, nobody outside.
func _make_probe() -> bool:
	_look = f.school.get_node_or_null("InteriorLook")
	if _look == null or not _look.is_node_ready():
		return false
	var c: Dictionary = InteriorLook.config().probe
	var r: Array = f.gym.room
	_probe = ReflectionProbe.new()
	_probe.name = "GymProbe"
	_probe.interior = true
	_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	_probe.size = Vector3(float(r[2]) - float(r[0]), float(f.gym.roof_y) + 0.2, float(r[3]) - float(r[1])) + Vector3.ONE * 0.3
	_probe.position = Vector3((float(r[0]) + float(r[2])) * 0.5, float(f.gym.roof_y) * 0.5, (float(r[1]) + float(r[3])) * 0.5)
	_probe.origin_offset = Vector3(0, -2.5, 0)
	_probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	_probe.ambient_color_energy = float(c.ambient_energy)
	_probe.intensity = float(c.intensity)
	_probe.blend_distance = float(c.blend_m)
	_probe.max_distance = 90.0
	_probe.visible = false
	_probe_i = _probe.intensity
	_look.add_child(_probe)
	_look.probes.append(_probe)
	InteriorLook._all_probes.append(_probe)
	return true


func _dim_room() -> void:
	if _probe == null and not _make_probe():
		return
	_probe.set_meta("dim", lerpf(float(f.t.looks.dark_ambient), 1.0, clampf(_now, 0.0, 1.0)))
	_probe.intensity = _probe_i * lerpf(0.08, 1.0, clampf(_now, 0.0, 1.0))
	_look._day_ambient()
