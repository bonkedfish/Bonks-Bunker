# FlashSetting - D-216 the "Reduce flashing lights" switch of the Settings (photosensitivity): the club then has no strobe, no
# beat pulses and no lasers snapping on, only slow fades. Saved in user://settings.cfg [view] reduce_flashing.
# Depends on: nothing.
class_name FlashSetting
extends RefCounted

const SETTINGS_PATH := "user://settings.cfg"

static var _on := -1  # -1 = not read yet


static func reduced() -> bool:
	if _on < 0:
		var cfg := ConfigFile.new()
		_on = 1 if cfg.load(SETTINGS_PATH) == OK and bool(cfg.get_value("view", "reduce_flashing", false)) else 0
	return _on == 1


static func set_reduced(on: bool, save := true) -> void:
	_on = 1 if on else 0
	if not save:
		return
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("view", "reduce_flashing", on)
	cfg.save(SETTINGS_PATH)
