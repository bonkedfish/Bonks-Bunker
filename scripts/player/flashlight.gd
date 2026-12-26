# Flashlight — D-171 a beam on every player (Player child "Flashlight", added in Player._ready). Pure decoration:
# the owner toggles it with "flashlight" (L) and tells the other peers (reliable rpc); nothing gameplay reads it.
# The beam hangs a little right of and below the eye and follows the view with a slight lag (follow-through) and a
# walking sway; switching eases over on_s. Only the owner's beam casts shadows, and only where the graphics tier
# has light_shadows. Tuning: data/tuning/flashlight.json. Depends on: DataLoader, Graphics, Player (head, is_local).
class_name Flashlight
extends Node3D

const DATA_PATH := "res://data/tuning/flashlight.json"

var on := false
var _cfg: Dictionary
var _beam: SpotLight3D
var _level := 0.0
var _head: Node3D
var _t := 0.0


func _ready() -> void:
	_cfg = DataLoader.load_json(DATA_PATH)
	_head = get_parent().get_node("Head") as Node3D
	top_level = true
	_beam = SpotLight3D.new()
	_beam.spot_range = float(_cfg.range_m)
	_beam.spot_angle = float(_cfg.angle_deg)
	_beam.spot_attenuation = float(_cfg.attenuation)
	_beam.spot_angle_attenuation = float(_cfg.edge)
	_beam.light_color = Color(_cfg.color[0], _cfg.color[1], _cfg.color[2])
	_beam.light_energy = 0.0
	_beam.visible = false
	_beam.shadow_blur = 1.5
	_beam.shadow_caster_mask = 0xFFFFF & ~1024  # D-172 the map cells (WorldStreamer.CELL_LAYER) don't cast its shadows
	add_child(_beam)
	global_transform = _head.global_transform
	Graphics.tier_changed.connect(func(_t2: String) -> void: _shadows())
	_shadows()


func _shadows() -> void:
	_beam.shadow_enabled = bool(get_parent().is_local) and bool(_cfg.shadows) and int(Graphics.setting("light_shadows", 0)) > 0


func _unhandled_input(event: InputEvent) -> void:
	if bool(get_parent().is_local) and event.is_action_pressed("flashlight") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		set_on.rpc(not on)


@rpc("any_peer", "call_local", "reliable")
func set_on(want: bool) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender != 0 and sender != int(get_parent().peer_id) and sender != multiplayer.get_unique_id():
		return  # only the owner switches their own light
	on = want


func _process(delta: float) -> void:
	var step := delta / maxf(float(_cfg.on_s), 0.01)
	_level = move_toward(_level, 1.0 if on else 0.0, step)
	_beam.visible = _level > 0.001
	if not _beam.visible:
		global_transform = _head.global_transform
		return
	_beam.light_energy = float(_cfg.energy) * smoothstep(0.0, 1.0, _level)
	_t += delta
	var body := get_parent() as CharacterBody3D
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	var sway := deg_to_rad(float(_cfg.sway_deg)) * clampf(speed / 5.0, 0.0, 1.0)
	var want := _head.global_transform
	want.basis = want.basis * Basis(Vector3.UP, sin(_t * 5.2) * sway) * Basis(Vector3.RIGHT, absf(sin(_t * 5.2)) * sway * 0.6)
	var off := Vector3(_cfg.offset[0], _cfg.offset[1], _cfg.offset[2])
	var k := 1.0 - exp(-delta * float(_cfg.lag))
	var q := Quaternion(global_basis.orthonormalized()).slerp(Quaternion(want.basis.orthonormalized()), k)
	global_transform = Transform3D(Basis(q), want * off)
