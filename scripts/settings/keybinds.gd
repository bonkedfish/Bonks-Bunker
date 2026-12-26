# Keybinds — D-208 player key rebinding: replaces an InputMap action's events with one key or mouse button, saves the
# changed actions to user://keybinds.cfg ([keys] action = {"key": physical keycode} or {"mouse": button index}) and
# applies them at start (Main calls apply_saved before anything reads input). Actions left alone keep the project's
# defaults (project.godot), which reset() / reset_all() bring back. Depends on: InputMap, ProjectSettings.
class_name Keybinds
extends RefCounted

const PATH := "user://keybinds.cfg"


static func apply_saved() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK or not cfg.has_section("keys"):
		return
	for action: String in cfg.get_section_keys("keys"):
		var ev := _event(cfg.get_value("keys", action, {}))
		if ev != null and InputMap.has_action(action):
			InputMap.action_erase_events(action)
			InputMap.action_add_event(action, ev)


# Binds `action` to `ev` (a key or mouse button press) and saves it.
static func rebind(action: String, ev: InputEvent) -> void:
	var d := _dict(ev)
	if d.is_empty() or not InputMap.has_action(action):
		return
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, _event(d))
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("keys", action, d)
	cfg.save(PATH)


static func reset(action: String) -> void:
	if not InputMap.has_action(action):
		return
	InputMap.action_erase_events(action)
	var def: Variant = ProjectSettings.get_setting("input/" + action)
	if def is Dictionary:
		for e: InputEvent in (def as Dictionary).get("events", []):
			InputMap.action_add_event(action, e)
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK and cfg.has_section_key("keys", action):
		cfg.erase_section_key("keys", action)
		cfg.save(PATH)


static func reset_all(actions: Array) -> void:
	for a: String in actions:
		reset(a)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


# The other actions in `actions` that `ev` already triggers (to warn about clashes).
static func clashes(ev: InputEvent, action: String, actions: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for a: String in actions:
		if a != action and InputMap.has_action(a) and InputMap.action_has_event(a, ev):
			out.append(a)
	return out


static func _dict(ev: InputEvent) -> Dictionary:
	var k := ev as InputEventKey
	if k:
		var code := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		return {"key": int(code)} if code != KEY_NONE else {}
	var m := ev as InputEventMouseButton
	if m:
		return {"mouse": int(m.button_index)}
	return {}


static func _event(d: Variant) -> InputEvent:
	if not (d is Dictionary):
		return null
	if (d as Dictionary).has("key"):
		var k := InputEventKey.new()
		k.physical_keycode = int(d.key) as Key
		return k
	if (d as Dictionary).has("mouse"):
		var m := InputEventMouseButton.new()
		m.button_index = int(d.mouse) as MouseButton
		return m
	return null
