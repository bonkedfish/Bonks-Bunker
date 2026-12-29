# ShopLook - D-222 a picture of the shop window with a day's goods and a full bag. Args: --job=<json {"out": dir, "vendor": id}>. Needs a real renderer.
# Depends on: ShopUI, VendorDB, TradeRules, InventoryHolder.
extends Node3D


class Me extends Node3D:
	var health := H.new()
	var inventory := InventoryHolder.new()
	class H extends RefCounted:
		func is_dead() -> bool: return false


func _ready() -> void:
	var job := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	get_window().size = Vector2i(1280, 720)
	var me := Me.new()
	me.add_child(me.inventory)
	me.add_to_group("local_player")
	add_child(me)
	for i: Array in [["bottle_cap", 214], ["ammo_9mm", 36], ["scrap_metal", 7], ["bandage", 2], ["water_bottle", 3], ["duct_tape", 1], ["cap_37", 1], ["pistol_9mm", 2], ["helmet_moto", 1], ["col_rubber_duck", 1], ["beer_warm_tallboy", 4]]:
		me.inventory.host_add(i[0], i[1])
	var ui: Control = load("res://scripts/ui/shop_ui.gd").new()
	add_child(ui)
	var bg := ColorRect.new()
	bg.color = Color(0.42, 0.38, 0.3)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	move_child(bg, 0)
	var npc := Node3D.new()
	add_child(npc)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	ui.open(str(job.vendor), npc, TradeRules.roll_stock(VendorDB.get_vendor(str(job.vendor)).goods, rng))
	var row: TreeItem = ui._shelf.get_root().get_child(1)
	row.select(0)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/shop.png" % job.out)
	print("SHOT shop")
	get_tree().quit()
