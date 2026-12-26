# MenuCinematic — D-195 the main menu's background: a camera that slowly orbits one landmark after another
# (data/art/menu_cinematic.json), fading through black between shots while the map around the next shot streams in
# (it points WorldStreamer's spawn_hint at the shot - nobody is in the world yet). Sets the hour per shot. Lives on
# Main while the start menu is up; stop() hands the world back (spawn_hint and hour restored, camera released).
# Depends on: DataLoader, WorldStreamer ("world_streamer" group: spawn_hint, settled_at()), DayNight ("daynight" group).
class_name MenuCinematic
extends Node3D

var _cam := Camera3D.new()
var _fade := ColorRect.new()
var _layer := CanvasLayer.new()
var _cfg: Dictionary = {}
var _order: Array = []
var _running := false
var _hint_was := Vector3.ZERO
var _hour_was := -1.0
var current := ""  # the landmark being shown (tests read it)


func _ready() -> void:
	_cfg = DataLoader.load_json("res://data/art/menu_cinematic.json")
	_cam.fov = 55.0
	_cam.far = 4000.0
	add_child(_cam)
	_layer.layer = -1  # under the UI layer: the menu draws on top of the fade
	add_child(_layer)
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_fade)
	var w := get_tree().get_first_node_in_group("world_streamer")
	if w:
		_hint_was = w.spawn_hint
	var dn := get_tree().get_first_node_in_group("daynight")
	if dn:
		_hour_was = dn.hour
	_running = true
	_loop()


func stop() -> void:
	if not _running:
		return
	_running = false
	var w := get_tree().get_first_node_in_group("world_streamer")
	if w:
		w.spawn_hint = _hint_was
	var dn := get_tree().get_first_node_in_group("daynight")
	if dn and _hour_was >= 0.0:
		dn.hour = _hour_was  # a new world starts at its own start hour, not the last shot's
	_cam.current = false
	queue_free()


func _loop() -> void:
	var shots: Array = _cfg.get("shots", [])
	if shots.is_empty():
		return
	var i := 0
	while _running and is_inside_tree():
		if i % shots.size() == 0:
			_order = shots.duplicate()
			if bool(_cfg.get("shuffle", true)):
				_order.shuffle()
		await _shot(_order[i % shots.size()])
		i += 1


func _shot(s: Dictionary) -> void:
	current = str(s.get("at", ""))
	var lm := get_tree().root.find_child(str(s.at), true, false) as Node3D
	if lm == null:
		await get_tree().process_frame
		return
	var centre := lm.global_position
	var w := get_tree().get_first_node_in_group("world_streamer")
	if w:
		w.spawn_hint = centre
	var dn := get_tree().get_first_node_in_group("daynight")
	if dn and s.has("hour"):
		dn.hour = float(s.hour)
	# In black: wait for the ground around the shot, then measure the camera height off it.
	await get_tree().create_timer(0.5).timeout  # the streamer picks up the new hint on its next update
	var t := 0.5
	while _running and w and not w.settled_at(centre) and t < float(_cfg.get("settle_s", 6.0)):
		await get_tree().process_frame
		t += get_process_delta_time()
	if not _running:
		return
	var deg: Array = s.get("deg", [0, 30])
	var dur := float(s.get("seconds", 14.0))
	var fade := float(_cfg.get("fade_s", 1.6))
	var ground := _ground(centre)
	var lift := _clear_lift(centre, s, ground)
	_cam.current = true
	var e := 0.0
	while _running and e < dur:
		var k := e / dur
		var a := deg_to_rad(lerpf(float(deg[0]), float(deg[1]), k))
		var p := centre + Vector3(sin(a), 0, -cos(a)) * float(s.get("radius", 60))
		p.y = ground + float(s.get("height", 20)) + lift + sin(k * PI) * 2.0  # a gentle rise and fall
		_cam.global_position = p
		_cam.look_at(centre + Vector3.UP * float(s.get("look_y", 5)))
		_fade.color.a = clampf(1.0 - minf(e, dur - e) / fade, 0.0, 1.0)
		await get_tree().process_frame
		e += get_process_delta_time()
	_fade.color.a = 1.0


# Extra height (0, 6, 12 ... 42 m) so the landmark is in plain view from the start, middle and end of the orbit: a
# building or tree between the camera and the target made some shots stare at a wall (Cope Stadium).
func _clear_lift(centre: Vector3, s: Dictionary, ground: float) -> float:
	var deg: Array = s.get("deg", [0, 30])
	var look := centre + Vector3.UP * float(s.get("look_y", 5))
	var space := get_world_3d().direct_space_state
	for lift in range(0, 48, 6):
		var clear := true
		for k in [0.0, 0.5, 1.0]:
			var a := deg_to_rad(lerpf(float(deg[0]), float(deg[1]), k))
			var p := centre + Vector3(sin(a), 0, -cos(a)) * float(s.get("radius", 60))
			p.y = ground + float(s.get("height", 20)) + lift
			var q := PhysicsRayQueryParameters3D.create(p, look.lerp(p, 0.35))  # the near third of the target may be the landmark itself
			if not space.intersect_ray(q).is_empty():
				clear = false
				break
		if clear:
			return float(lift)
	return 42.0


func _ground(at: Vector3) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(at + Vector3.UP * 300.0, at + Vector3.DOWN * 300.0, 17))
	return (hit.position as Vector3).y if not hit.is_empty() else at.y
