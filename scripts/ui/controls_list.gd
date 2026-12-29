# ControlsList — the keybind list shown on the start screen and in the pause menu (D-063, D-068): each action's
# keys read live from the InputMap, two action/key pairs per row, small text in a scroll box of fixed size (so the
# list never pushes the Back button off the screen). D-206: tabs - "General" and "Futsal" (how to play the futsal
# court like Rematch). Depends on: the project's InputMap actions.
extends RefCounted

const CONTROLS := [
	["move_forward", "Move forward"], ["move_back", "Move back"], ["move_left", "Move left"], ["move_right", "Move right"],
	["jump", "Jump"], ["sprint", "Sprint"], ["crouch", "Crouch"], ["fire", "Shoot / swing"], ["reload", "Reload"],
	["weapon_1", "Gun slot 1"], ["weapon_2", "Gun slot 2"], ["weapon_3", "Melee / thrown slot"], ["aim", "Aim / scope (zooming guns)"], ["interact", "Use / talk / loot / revive"], ["inventory", "Inventory"],
	["quick_heal", "Quick heal (bandage)"], ["quick_eat", "Quick eat"], ["ride", "Hop on / off the Meepo (Shift = boost)"],
	["disc_mode", "Next disc (disc golf) / next club (Drop Zone)"], ["disc_tilt_left", "Disc: tilt left (curve left)"],
	["disc_tilt_right", "Disc: tilt right (curve right)"], ["disc_grip", "Disc: throw style (backhand, forehand, putt, tomahawk, roller)"], ["scorecard", "Disc golf scorecard"],
	["bike_shift_up", "Bike: shift up (hold Shift = clutch)"], ["bike_shift_down", "Bike: shift down (hold Shift)"],
	["bike_dismount", "Bike: get off (when slow)"], ["bike_camera", "Bike: chase / first-person camera"],
	["quest_book", "Quest book"], ["world_map", "Map"], ["quicksave", "Quicksave (host)"], ["toggle_debug", "Performance stats (also in Settings)"],
]

const EXTRA := [["Change any key above", "Settings > Change key bindings"], ["Look around", "Mouse"], ["Pause / settings", "Esc"], ["Take all from a container", "R"],
	["Disc: charge / throw", "Hold / release left click"], ["Disc: cancel throw", "Right click"],
	["Bike: ride a parked bike", "E"], ["Bike: throttle / brake / lean", "W / S / A, D"],
	["Bike: lean back (wheelie) / forward (stoppie)", "Space / Ctrl"], ["Bike: start engine / refuel (gas can)", "B / R"],
	["Pool: sit at / leave a table", "E"], ["Pool: shoot where you look", "Hold / release left click"]]

# D-206, D-226 futsal: [what, action or "" , fixed key text]
const FUTSAL := [
	["Join a team", "", "E at a blue or red gate"],
	["Leave the match", "", "Hold E"],
	["Shoot at the dot (hold = harder; A / D or a flick of the mouse bends it)", "futsal_shoot", ""],
	["Pass along the ground to the dot (hold = harder)", "futsal_pass", ""],
	["Light tap: a soft pass", "", "Push + pass"],
	["Lob (hold = farther)", "futsal_lob", ""],
	["Volley, header, first time: hold early, let go as the ball comes", "", "Shoot / pass / lob"],
	["With the ball: push it ahead (tap = short, hold = long)", "futsal_push", ""],
	["Dribble stance / defence stance (slower, close; blocks shots)", "futsal_stance", ""],
	["With the ball: dribble move, tackles miss you", "", "Stance + push + direction"],
	["Rainbow flick over his head", "futsal_flick", ""],
	["Fake shot", "", "Pass while you wind up a shot"],
	["Without the ball: dash; under a high ball: dive", "futsal_push", ""],
	["Tackle; at a sprint: sliding tackle (miss = you lie there)", "futsal_tackle", ""],
	["Sprint (green bar)", "sprint", ""],
	["Extra effort (small yellow bar)", "", "Sprint twice, keep holding"],
	["Call for the ball", "futsal_call", ""],
	["Look at the ball", "futsal_look", ""],
	["Match", "", "4 minutes, 4 goals ahead wins at once, level = golden goal, no keepers, no fouls, walls in play"],
	["Every speed and timing", "", "data/sports/futsal_feel.json"],
]

const FONT := 13
const BOX := Vector2(780, 330)


static func build() -> Control:
	var tabs := TabContainer.new()
	tabs.add_theme_font_size_override("font_size", FONT + 1)
	var rows: Array = []
	for c: Array in CONTROLS:
		rows.append([str(c[1]), keys_for(str(c[0]))])
	rows.append_array(EXTRA)  # [what, key] already
	var general := _list(rows, 4)
	general.name = "General"
	tabs.add_child(general)
	var fr: Array = []
	for c: Array in FUTSAL:
		fr.append([str(c[0]), keys_for(str(c[1])) if str(c[1]) != "" else str(c[2])])
	var futsal := _list(fr, 2)
	futsal.name = "Futsal"
	tabs.add_child(futsal)
	return tabs


static func _list(rows: Array, columns: int) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = BOX
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 3)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	var wide := columns == 2
	for r: Array in rows:
		var what := Label.new()
		what.text = str(r[0])
		what.add_theme_font_size_override("font_size", FONT)
		what.add_theme_color_override("font_color", Color(0.82, 0.85, 0.78))
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.custom_minimum_size.x = 440 if wide else 240
		grid.add_child(what)
		var key := Label.new()
		key.text = str(r[1])
		key.add_theme_font_size_override("font_size", FONT)
		key.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
		key.custom_minimum_size.x = 300 if wide else 130
		key.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(key)
	return scroll


static func keys_for(action: String) -> String:
	if not InputMap.has_action(action):
		return "-"
	var names := PackedStringArray()
	for e: InputEvent in InputMap.action_get_events(action):
		var t := e.as_text().replace(" (Physical)", "").replace(" - Physical", "").replace("Left Mouse Button", "Left click").replace("Right Mouse Button", "Right click")
		if t != "" and not names.has(t):
			names.append(t)
	return " / ".join(names) if not names.is_empty() else "-"
