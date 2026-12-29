# VendorNetTest - D-222 trade between two copies of the game over ENet on one machine, headless: the guest talks, sees the goods, buys, sells and asks for
# things he may not have; the host's bags and stock tell the truth. Start twice: -- --host and -- --join (the host prints the result).
# Run: tests/vendor_net_test.sh. Depends on: VendorDirector, DialogueDirector, InventoryHolder, VendorTest's little classes.
extends Node3D

const Parts := preload("res://tests/vendor_test.gd")
const Dialogue := preload("res://scripts/dialogue/dialogue_director.gd")
const PORT := 47333

var d: VendorDirector
var win: Parts.Counter
var guest: Node3D
var talk: Node


func _ready() -> void:
	win = Parts.Counter.new()
	win.add_to_group("shop_ui")
	add_child(win)
	var peer := ENetMultiplayerPeer.new()
	var host := OS.get_cmdline_user_args().has("--host")
	if host:
		peer.create_server(PORT, 2)
	else:
		peer.create_client("127.0.0.1", PORT)
	multiplayer.multiplayer_peer = peer
	d = VendorDirector.new()
	d.name = "Vendors"
	add_child(d)
	talk = Dialogue.new()
	talk.name = "Dialogue"
	add_child(talk)
	if host:
		multiplayer.peer_connected.connect(_host_run)
	else:
		multiplayer.connected_to_server.connect(_guest_run)
	await get_tree().create_timer(25.0).timeout
	print("vendor_net_test: 1 failure(s) - time ran out")
	get_tree().quit(1)


func _host_run(peer: int) -> void:
	guest = Parts.Shopper.new()
	guest.peer_id = peer
	guest.add_child(guest.inventory)
	guest.add_to_group("players")
	add_child(guest)
	guest.global_position = (d.stands.dutch as VendorStand).npc.global_position + Vector3(0, 0, -2)
	guest.inventory.host_add("bottle_cap", 500)
	guest.inventory.host_add("duct_tape", 4)
	guest.inventory.host_add("cap_37", 1)
	d.stock["dutch"] = {"items": {"ammo_308": 10}, "gear": [{"uid": 1, "id": "rifle_hunting", "rarity": "standard", "cond": 1.0, "mods": [], "perk": "", "mag": 0}]}
	await get_tree().create_timer(6.0).timeout
	var inv: InventoryHolder = guest.inventory
	var want := {"rounds": inv.count("ammo_308") == 10, "rifle": inv.gear_list().size() == 1, "tape sold": inv.count("duct_tape") == 0, "quest cap": inv.count("cap_37") == 1,
		"caps": inv.count("bottle_cap") == 500 - 30 - 200 + 6, "stock": d.stock.dutch.items.is_empty() and d.stock.dutch.gear.is_empty()}
	var bad := want.keys().filter(func(k: String) -> bool: return not want[k])
	print("vendor_net_test: %d failure(s) %s caps %d" % [bad.size(), bad, inv.count("bottle_cap")])
	get_tree().quit(bad.size())


func _guest_run() -> void:
	await get_tree().create_timer(1.0).timeout
	talk.request_talk.rpc_id(1, (d.stands.dutch as VendorStand).npc.get_path())
	await get_tree().create_timer(0.6).timeout
	talk.request_choice.rpc_id(1, 0)
	await get_tree().create_timer(0.6).timeout
	print("guest: window '%s' with %s" % [win.vendor, win.goods.get("items", {})])
	d.request_buy.rpc_id(1, "ammo_308", 10)
	d.request_buy.rpc_id(1, 1, 1)
	d.request_buy.rpc_id(1, 1, 1)             # it is gone
	d.request_buy.rpc_id(1, "railgun_dorn", 1)
	d.request_sell.rpc_id(1, "duct_tape", 99)  # four, 24 caps' worth
	d.request_sell.rpc_id(1, "cap_37", 1)
	await get_tree().create_timer(0.8).timeout
	print("guest: his table now %s, last word '%s'" % [win.goods, win.said])
	await get_tree().create_timer(6.0).timeout
	get_tree().quit()
