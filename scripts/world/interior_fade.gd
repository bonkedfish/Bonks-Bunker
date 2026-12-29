# InteriorFade — D-165 soft light changes going into and out of buildings (child of Atmosphere, every peer, local).
# Every check_s a ray straight up from the camera: a roof within roof_m means "indoors". The exposure eases toward
# indoor_exposure indoors and back to 1 outside over the graphics tier's interior_fade_s (D-221: at least min_fade_s), as
# the eye adjusts; Atmosphere multiplies its exposure by it. D-171: the fog eases with it to indoor_fog (fog_mult). Depends on: Atmosphere (parent: exposure_mult, fog_mult, indoor),
# data/art/atmosphere.json "interior_fade", Graphics.
class_name InteriorFade
extends Node

const ROOF_MASK := 1

var indoors := false
var _f: Dictionary
var _check := 0.0
var _q := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_f = DataLoader.load_json("res://data/art/atmosphere.json").get("interior_fade", {})
	_q.collision_mask = ROOF_MASK
	add_to_group("interior_fade")  # D-216 C: AmbientParticles asks `indoors`


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_check -= delta
	if _check <= 0.0:
		_check = float(_f.get("check_s", 0.25))
		_q.from = cam.global_position + Vector3.UP * 0.2
		_q.to = cam.global_position + Vector3.UP * float(_f.get("roof_m", 12.0))
		indoors = not cam.get_world_3d().direct_space_state.intersect_ray(_q).is_empty()
	var target := float(_f.get("indoor_exposure", 1.35)) if indoors and not bool(get_parent().get("eye_adapt")) else 1.0
	var a := get_parent()
	var secs := maxf(float(Graphics.setting("interior_fade_s", 0.0)), float(_f.get("min_fade_s", 0.6)))  # D-221 never at once: it flashed
	a.indoor = move_toward(float(a.indoor), 1.0 if indoors else 0.0, delta / float(_f.get("eye_in_s" if indoors else "eye_out_s", 1.0)))
	var now := float(a.exposure_mult)
	a.exposure_mult = move_toward(now, target, delta * absf(float(_f.get("indoor_exposure", 1.35)) - 1.0) / secs)
	var fog_to := float(_f.get("indoor_fog", 1.0)) if indoors else 1.0
	a.fog_mult = move_toward(float(a.fog_mult), fog_to, delta / secs)
