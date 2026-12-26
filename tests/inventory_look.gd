# InventoryLook - D-202 the Sons of the Forest style inventory: fills the local player's inventory with every item
# in items.json (one of each, a few stacks, every gun / armor piece, two of one gun), opens it, shots mid-unroll and
# open, hovers and selects an item, checks every carried item got a 3D model at its home spot and that clicking where
# an item is drawn picks it; perf while open; closes it. Results: tests/_look/inventory_look_result.txt, shots
# inventory_look_<name>.png. Depends on: tests/look_bench.gd, InventoryUI (group "inventory_ui").
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz inventory look", "inventory_look")
	b.hour(14.0)
	var me: Node = b.me
	me.camera.make_current()
	var all: Dictionary = DataLoader.load_json("res://data/items/items.json")
	var n := 0
	for id: String in all:
		if all[id] is Dictionary and (all[id] as Dictionary).has("category"):
			me.inventory.host_add(id, 1)
			n += 1
	me.inventory.host_add("rifle_ar", 1)
	me.inventory.host_add("bottle_cap", 150)
	me.inventory.host_add("canned_beans", 4)
	me.inventory.host_add("ammo_9mm", 60)
	me.inventory.host_add("beer_crane_ipa", 5)
	await get_tree().create_timer(0.5).timeout
	var ui: Node = get_tree().get_first_node_in_group("inventory_ui")
	var t0 := Time.get_ticks_usec()
	ui.open()
	var open_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var worst := 0.0
	for f in 14:
		await get_tree().process_frame
		worst = maxf(worst, get_process_delta_time())
	await _shot("unrolling")
	for f in 70:
		await get_tree().process_frame
		worst = maxf(worst, get_process_delta_time())
	b.lines.append("worst frame while opening: %.1f ms; slowest single item build %.1f ms (%s)" % [worst * 1000.0, ui.build_worst_ms, ui.build_worst_id])
	await _shot("open")
	var nodes: Dictionary = ui.get("_nodes")
	var missing := []
	for id: String in all:
		if all[id] is Dictionary and (all[id] as Dictionary).has("category") and not ItemDB.get_item(id).is_empty():
			var found := false
			for k: String in nodes:
				if str(nodes[k].id) == id:
					found = true
			if not found:
				missing.append(id)
	b.check(missing.is_empty(), "%d items carried, %d 3D items on the mat (open() took %.0f ms; models build 8 a frame); missing: %s" % [n, nodes.size(), open_ms, str(missing)])
	var picked := 0
	var tried := 0
	var cam: Camera3D = ui.get("_cam")
	for k: String in nodes:
		var root: Node3D = nodes[k].root
		var sp := cam.unproject_position(root.global_position + Vector3(0, 0.01, 0))
		tried += 1
		if ui._pick(sp) == k:
			picked += 1
	b.check(picked >= tried * 0.85, "clicking an item picks it: %d / %d" % [picked, tried])
	var key := ""
	for k: String in nodes:
		if str(nodes[k].id) == "rifle_ar":
			key = k
	ui._set_hover(key)
	await get_tree().create_timer(0.8).timeout
	await _shot("hover_gun")
	for k: String in nodes:
		if str(nodes[k].id) == "beer_crane_ipa":
			key = k
	ui.set("_sel", key)
	ui._show_actions()
	ui._set_hover(key)
	await get_tree().create_timer(0.8).timeout
	await _shot("selected_beer")
	await b.perf("inventory open")
	ui.close()
	await get_tree().create_timer(0.2).timeout
	await _shot("rolling_up")
	await get_tree().create_timer(0.6).timeout
	b.check(not ui.visible, "Tab / Esc rolls it back up and hides it")
	b.finish("inventory_look_result.txt")


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/inventory_look_%s.png" % n))
	b.lines.append("shot inventory_look_%s.png" % n)
