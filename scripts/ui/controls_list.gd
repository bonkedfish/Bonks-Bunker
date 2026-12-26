# ControlsList — the keybind list shown on the start screen and in the pause menu (D-063, D-068): each action's
# keys read live from the InputMap, two action/key pairs per row, small text in a scroll box of fixed size (so the
# list never pushes the Back button off the screen). D-206: tabs - "General" and "Futsal" (how to play the futsal
# court: Rematch-style shooting, passing, skill moves and defending). Depends on: the project's InputMap actions.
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

# D-206 futsal: [what, action or "" , fixed key text]
const FUTSAL := [
	["Join / leave a team", "", "E at a blue or red gate"],
	["Shoot exactly where you look (hold = more power, too long = wild)", "", "Hold / release left click"],
	["Pass exactly where you look (tap = soft, hold = harder)", "", "Hold / release right click"],
	["Chip shot / lofted pass (hold while you release)", "futsal_lob", ""],
	["Volley / header: shoot or pass when the ball is in the air", "", "Left / right click"],
	["One-timer: charge before the ball reaches you", "", "Hold left click early"],
	["Close control (ball stays at your feet)", "", "Walk with the ball"],
	["Sprint dribble (bigger touches, uses stamina)", "sprint", ""],
	["First touch: trap it dead / let it run on", "", "Walk / sprint as it arrives"],
	["Knock the ball ahead and chase it", "futsal_knock", ""],
	["Fake shot / feint (cancels a charge, AI defenders bite)", "futsal_feint", ""],
	["Dodge (sidestep the way you steer, beats tackles)", "futsal_dodge", ""],
	["Defending stance (reach further for loose balls)", "", "Hold right click away from the ball"],
	["Poke tackle", "", "Release right click near the carrier"],
	["Slide tackle (risky: you're down a moment after)", "", "Crouch while sprinting"],
	["Jump (headers, blocks)", "jump", ""],
	["Match", "", "5 minutes, golden goal if level, no fouls, walls in play"],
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
