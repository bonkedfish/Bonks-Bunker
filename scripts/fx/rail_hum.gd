# RailHum - D-219 the sound and the light of a charging railgun, one per player who holds one (WeaponHolder makes it on first use): a coil
# whine that climbs with the charge, a click when it is full, a small blue light on the coils. Off = no voice, no light. Presentation only.
# Depends on: assets/audio/rail_hum, Sfx (its bus), CharacterAnimator.set_charge (called by the owner).
class_name RailHum
extends Node3D

const STREAM := "res://assets/audio/rail_hum/rail_hum_0.ogg"

var _voice: AudioStreamPlayer3D
var _light: OmniLight3D
var _was := 0.0


func _ready() -> void:
	top_level = true
	_voice = AudioStreamPlayer3D.new()
	if ResourceLoader.exists(STREAM):
		var s := load(STREAM) as AudioStream
		if s is AudioStreamOggVorbis:
			s.loop = true
		_voice.stream = s
	_voice.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	_voice.max_distance = 45.0
	_voice.unit_size = 4.0
	add_child(_voice)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.4, 0.72, 1.0)
	_light.omni_range = 3.2
	_light.shadow_enabled = false
	_light.visible = false
	add_child(_light)


# share 0..1; at = the middle of the coils.
func step(share: float, at: Vector3) -> void:
	if share <= 0.0:
		if _was > 0.0:
			_voice.stop()
			_light.visible = false
		_was = 0.0
		return
	global_position = at
	if not _voice.playing and _voice.stream:
		_voice.play()
	_voice.pitch_scale = 0.55 + 1.05 * share * share
	_voice.volume_db = lerpf(-22.0, -5.0, share)
	_light.visible = true
	_light.light_energy = 1.5 * share * share
	if share >= 1.0 and _was < 1.0:
		Sfx.play_at("railgun_dorn_ready", at)
	_was = share
