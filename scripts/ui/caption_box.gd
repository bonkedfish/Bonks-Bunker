# CaptionBox - D-221 the soft dark box behind text on screen: captions, prompts, notes, quest tracker, ammo line, sport hints.
# One rounded StyleBoxFlat per padding, shared by everything that uses it, so the text lays the box out by itself (a Label or
# PanelContainer with this style is as big as its text) and a new strength shows everywhere at once. The feathered edge is the
# style's own shadow. Strength 0 (no box) .. 1 (black), saved in user://settings.cfg [view] caption_box; SettingsMenu has the slider.
# Use: CaptionBox.fit(label) for a label pinned by anchors, or CaptionBox.style(pad) for a panel / draw_style_box().
# Depends on: nothing.
class_name CaptionBox
extends RefCounted

const SETTINGS_PATH := "user://settings.cfg"
const DEFAULT := 0.6
const ROUND_PX := 7
const SOFT_PX := 6

static var _strength := -1.0  # -1 = not read yet
static var _styles: Dictionary = {}  # Vector2i padding -> StyleBoxFlat


static func strength() -> float:
	if _strength < 0.0:
		var cfg := ConfigFile.new()
		_strength = clampf(float(cfg.get_value("view", "caption_box", DEFAULT)), 0.0, 1.0) if cfg.load(SETTINGS_PATH) == OK else DEFAULT
	return _strength


static func set_strength(v: float, save := true) -> void:
	_strength = clampf(v, 0.0, 1.0)
	for sb: StyleBoxFlat in _styles.values():
		_colour(sb)
	if not save:
		return
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("view", "caption_box", _strength)
	cfg.save(SETTINGS_PATH)


static func style(pad := Vector2i(10, 4)) -> StyleBoxFlat:
	if _styles.has(pad):
		return _styles[pad]
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(ROUND_PX)
	sb.content_margin_left = pad.x
	sb.content_margin_right = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_bottom = pad.y
	sb.shadow_size = SOFT_PX
	_colour(sb)
	_styles[pad] = sb
	return sb


# Puts the box behind `l` and lets the label shrink to its text, growing from its own anchor: the middle (0), to the
# right (1) or to the left (-1); up instead of down with `up`. An empty label must be hidden by its owner.
static func fit(l: Label, grow := 0, up := false, pad := Vector2i(10, 4)) -> void:
	l.add_theme_stylebox_override("normal", style(pad))
	l.grow_horizontal = [Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END][grow + 1]
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN if up else Control.GROW_DIRECTION_END
	if grow == 0:
		var mid := (l.offset_left + l.offset_right) * 0.5
		l.offset_left = mid
		l.offset_right = mid
	elif grow < 0:
		l.offset_left = l.offset_right
	else:
		l.offset_right = l.offset_left
	if up:
		l.offset_top = l.offset_bottom
	else:
		l.offset_bottom = l.offset_top


static func _colour(sb: StyleBoxFlat) -> void:
	sb.bg_color = Color(0, 0, 0, strength())
	sb.shadow_color = Color(0, 0, 0, strength() * 0.6)
