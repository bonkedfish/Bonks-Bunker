# D208Test - checks for D-208: MapPlaces resolves every place; Discoveries starts with home only and unlocks a place
# when the player walks near it (casino), the map shows it (shot tests/_look/d208_map.png); HeadBob moves the camera
# a little walking / more sprinting and comes back to rest; Keybinds rebinds / re-applies / resets an action (the
# player's own keybinds.cfg is kept and restored), KeybindPanel opens (shot d208_keys.png).
# Results tests/_look/d208_result.txt. Depends on: tests/look_bench.gd, MapPlaces, Discoveries, HeadBob, Keybinds.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const ControlsList := preload("res://scripts/ui/controls_list.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz d208", "d208")
	b.hour(13.0)
	# 1. places
	var places := MapPlaces.list()
	var want: int = (MapPlaces.data().places as Dictionary).size()
	var ids: Array = []
	for p: Dictionary in places:
		ids.append(p.id)
	b.check(places.size() == want and ids.has("casino") and ids.has("kenwood") and ids.has("futsal_court") and ids.has("poi_04"),
		"MapPlaces: %d of %d places placed (casino, kenwood, futsal, Walgreens in)" % [places.size(), want])
	# 2. discovery
	var disc := get_tree().get_first_node_in_group("discoveries")
	b.check(disc != null and disc.known("bonk_house") and not disc.known("casino"), "new world: home known, casino not")
	var casino: Dictionary = places[ids.find("casino")]
	var at := Vector3(float(casino.x), 0.0, float(casino.z) + 20.0)
	at.y = b.ground_y(at) + 1.0
	await b.go(at)
	b.check(disc.known("casino"), "walking up to the casino discovers it")
	var hud := get_tree().get_first_node_in_group("hud")
	b.lines.append("toast: '%s'" % str(hud._toast.text))
	b.me.camera.make_current()
	var map := get_tree().get_first_node_in_group("world_map_ui")
	map.open()
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/d208_map.png"))
	map.close()
	# 3. head bob
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var walk := await _bob_range("", 2.5)
	var run := await _bob_range("sprint", 2.5)
	await get_tree().create_timer(1.5).timeout
	var rest: Vector3 = b.me.camera.position
	b.lines.append("bob walk: y %.3f m, x %.3f m, roll %.2f deg; sprint: y %.3f m, x %.3f m, roll %.2f deg; at rest %s" % [
		walk.x, walk.y, walk.z, run.x, run.y, run.z, rest])
	b.check(walk.x > 0.008 and walk.x < 0.06 and run.x > walk.x and rest.length() < 0.002,
		"camera bob: small when walking, a bit more sprinting, back to rest when stopped")
	# 4. keybinds
	var path := ProjectSettings.globalize_path(Keybinds.PATH)
	var had := FileAccess.file_exists(Keybinds.PATH)
	var backup := FileAccess.get_file_as_string(Keybinds.PATH) if had else ""
	var k := InputEventKey.new()
	k.physical_keycode = KEY_K
	Keybinds.rebind("jump", k)
	var ok1 := InputMap.action_has_event("jump", k)
	InputMap.action_erase_events("jump")
	Keybinds.apply_saved()
	var ok2 := InputMap.action_has_event("jump", k)
	Keybinds.reset("jump")
	var sp := InputEventKey.new()
	sp.physical_keycode = KEY_SPACE
	var ok3 := InputMap.action_has_event("jump", sp) and not InputMap.action_has_event("jump", k)
	b.check(ok1 and ok2 and ok3, "keybinds: rebind jump to K (%s), re-applied from the file (%s), reset to Space (%s)" % [ok1, ok2, ok3])
	if had:
		var f := FileAccess.open(Keybinds.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	else:
		DirAccess.remove_absolute(path)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var panel := KeybindPanel.new()
	get_tree().get_first_node_in_group("settings_menu").add_child(panel)
	get_tree().get_first_node_in_group("settings_menu").open()
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/d208_keys.png"))
	var empty := 0
	for btn: Button in panel._buttons.values():
		empty += 1 if btn.text == "" else 0
	b.check(empty == 0, "every key button shows its key (%d empty)" % empty)
	b.check(panel._buttons.size() >= 30, "key binding screen lists %d actions" % panel._buttons.size())
	b.finish("d208_result.txt")


# Holds forward (and `extra`) for `seconds`; returns (vertical range, side range, roll range in degrees) of the camera.
func _bob_range(extra: String, seconds: float) -> Vector3:
	var cam: Camera3D = b.me.camera
	Input.action_press("move_forward")
	if extra != "":
		Input.action_press(extra)
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var t := 0.0
	await get_tree().create_timer(0.6).timeout
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
		var v := Vector3(cam.position.y, cam.position.x, rad_to_deg(cam.rotation.z))
		lo = lo.min(v)
		hi = hi.max(v)
	Input.action_release("move_forward")
	if extra != "":
		Input.action_release(extra)
	return hi - lo
