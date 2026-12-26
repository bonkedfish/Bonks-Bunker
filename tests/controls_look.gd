# ControlsLook - the keybind list on the start screen and in the pause menu (12-19: it filled the screen and pushed
# Back off it). Shots: tests/_look/controls_start.png, controls_pause.png, controls_futsal.png (D-206 tab); checks the Back buttons are on screen and
# that Esc leaves the list. Results: tests/_look/controls_look_result.txt. Depends on: tests/look_bench.gd,
# StartMenu, PauseMenu, ControlsList.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.5).timeout
	var menu: Node = main.menu
	menu._show("controls")
	await get_tree().create_timer(0.5).timeout
	var lines: PackedStringArray = []
	var screen := get_viewport().get_visible_rect()
	var back := _back_button(menu._pages.controls)
	lines.append(("ok   " if back and screen.encloses(back.get_global_rect()) else "FAIL ") + "start menu: Back on screen at %s (screen %s)" % [back.get_global_rect() if back else "none", screen.size])
	get_viewport().get_texture().get_image().save_png("res://tests/_look/controls_start.png")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await get_tree().create_timer(0.3).timeout
	lines.append(("ok   " if menu._pages.home.visible else "FAIL ") + "start menu: Esc goes back to the main page")
	main.queue_free()
	await get_tree().create_timer(0.5).timeout
	b = Bench.new()
	add_child(b)
	await b.start("zz controls look", "controls_look")
	var pause: Node = get_tree().get_first_node_in_group("pause_menu")
	pause.set_process_unhandled_input(true)
	pause.open()
	pause._toggle_controls()
	await get_tree().create_timer(0.5).timeout
	var pback := _back_button(pause._controls)
	lines.append(("ok   " if pback and screen.encloses(pback.get_global_rect()) else "FAIL ") + "pause menu: Back on screen at %s" % [pback.get_global_rect() if pback else "none"])
	get_viewport().get_texture().get_image().save_png("res://tests/_look/controls_pause.png")
	var tabs: Array[Node] = pause._controls.find_children("*", "TabContainer", true, false)
	lines.append(("ok   " if tabs.size() == 1 and (tabs[0] as TabContainer).get_tab_count() == 2 else "FAIL ") + "D-206 General / Futsal tabs")
	if tabs.size() == 1:
		(tabs[0] as TabContainer).current_tab = 1
		await get_tree().create_timer(0.3).timeout
		get_viewport().get_texture().get_image().save_png("res://tests/_look/controls_futsal.png")
	pback.pressed.emit()
	await get_tree().create_timer(0.2).timeout
	lines.append(("ok   " if not pause._controls.visible and pause.visible else "FAIL ") + "pause menu: Back returns to the menu buttons")
	var f := FileAccess.open("res://tests/_look/controls_look_result.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	get_tree().quit()


func _back_button(root: Node) -> Button:
	for n in root.find_children("*", "Button", true, false):
		if (n as Button).text.to_upper() == "BACK":
			return n
	return null
