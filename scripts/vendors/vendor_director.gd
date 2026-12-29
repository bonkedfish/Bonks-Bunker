# VendorDirector - D-222 the vendors and the trade with them. Main child "Vendors", group "vendor_director"; same path on every peer.
# Every peer: builds the VendorStands of data/vendors/vendors.json at their landmarks (John Pork's tents come from DiscCourse).
# Host only: each vendor's stock for the day (fresh at restock_hour, saved in the world as "vendors"), who is shopping where, and every
# purchase and sale. A client only says "I want n of this": the host checks distance, stock, caps, weight, that the thing is his to sell and
# not worn, then moves items (InventoryHolder replicates them) and sends the new stock to everybody at that counter.
# A conversation opens the window: a dialogue node with "shop": "<vendor id>" (DialogueDirector -> host_open).
# Depends on: VendorDB, TradeRules, VendorStand, MapProjection, ShopUI (group "shop_ui"), DayNight, players, SaveDirector.
class_name VendorDirector
extends Node3D

const CHECK_S := 0.5
const SETTLE_M := 260.0
const MAX_N := 999

var stands: Dictionary = {}   # vendor id -> VendorStand
var stock: Dictionary = {}    # host: vendor id -> {items, gear}
var day := 0                  # host: how many times they have restocked

var _open: Dictionary = {}    # host: peer -> [vendor id, npc node]
var _rng := RandomNumberGenerator.new()
var _hour := -1.0
var _wait := 0.0


func _ready() -> void:
	add_to_group("vendor_director")
	_rng.randomize()
	_build()
	multiplayer.peer_disconnected.connect(func(peer: int) -> void: _open.erase(peer))


func _build() -> void:
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	var index_path := str(DataLoader.load_json("res://data/map/streaming.json").get("index_path", ""))
	var heights: Dictionary = DataLoader.load_json(index_path).get("landmarks", {}) if FileAccess.file_exists(index_path) else {}
	for id: String in VendorDB.ids():
		var v := VendorDB.get_vendor(id)
		if not v.has("stand"):
			continue
		var s := VendorStand.new(id)
		add_child(s)
		s.transform = place_of(v, lms.get(str(v.landmark), {}), cfg, float(heights.get(str(v.landmark), 0.0)))
		stands[id] = s


# Where a vendor stands on the map: `at` and `yaw` are his landmark's own axes.
static func place_of(v: Dictionary, lm: Dictionary, cfg: Dictionary, y: float) -> Transform3D:
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var turn := Basis(Vector3.UP, deg_to_rad(float(lm.get("rotation_deg", 0.0))))
	var at := proj.to_world(float(lm.get("lat", cfg.center_lat)), float(lm.get("lon", cfg.center_lon)), y) + turn * Vector3(float(v.at[0]), 0, float(v.at[1]))
	return Transform3D(turn * Basis(Vector3.UP, deg_to_rad(float(v.yaw))), at)


# Trodden ground: map circles [Vector2 centre, radius] where no grass grows through the stands (GrassField), John Pork's camps too.
static func bare_spots() -> Array:
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	var r := float(VendorDB.rules().bare_m)
	var out := []
	for id: String in VendorDB.ids():
		var v := VendorDB.get_vendor(id)
		if v.has("stand"):
			var t := place_of(v, lms.get(str(v.landmark), {}), cfg, 0.0) * Vector3(0, 0, -0.5)
			out.append([Vector2(t.x, t.z), r])
	var courses := DataLoader.load_json("res://data/discgolf/courses.json")
	for id: String in courses:
		if courses[id] is Dictionary and courses[id].has("camp"):
			out.append([Vector2(courses[id].camp.at[0], courses[id].camp.at[1]), r])
	return out


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = CHECK_S
	for id: String in stands:
		var s: VendorStand = stands[id]
		if not s.settled and _anybody_near(s.global_position):
			s.settle()
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_host_clock()


func _anybody_near(at: Vector3) -> bool:
	for p: Node3D in get_tree().get_nodes_in_group("players"):
		if Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < SETTLE_M:
			return true
	return false


# --- host: the stock ----------------------------------------------------------------------------------------------

func _host_clock() -> void:
	var clock := get_tree().get_first_node_in_group("daynight")
	if clock == null:
		return
	var now := float(clock.hour)
	if _hour >= 0.0 and TradeRules.crossed(_hour, now, float(VendorDB.rules().restock_hour)):
		host_restock()
	_hour = now


func host_restock() -> void:
	day += 1
	stock.clear()
	for peer: int in _open.keys():
		_send_stock(peer)


func host_stock(vendor: String) -> Dictionary:
	if not stock.has(vendor):
		stock[vendor] = TradeRules.roll_stock(VendorDB.get_vendor(vendor).get("goods", []), _rng)
	return stock[vendor]


# From DialogueDirector: `peer` was talking to `npc` and wants to see the goods.
func host_open(peer: int, npc: Node, vendor: String) -> void:
	if not VendorDB.has(vendor):
		push_error("VendorDirector: no vendor '%s'" % vendor)
		return
	_open[peer] = [vendor, npc]
	_show.rpc_id(peer, vendor, get_path_to(npc), host_stock(vendor))


func _send_stock(peer: int) -> void:
	var vendor := str(_open[peer][0])
	_stock.rpc_id(peer, vendor, host_stock(vendor))


func _tell_all(vendor: String) -> void:
	for peer: int in _open.keys():
		if str(_open[peer][0]) == vendor:
			_send_stock(peer)


# --- requests (any peer -> host) ------------------------------------------------------------------------------------

# what: an item id, or the uid (int) of a rolled piece on the table.
@rpc("any_peer", "call_local", "reliable")
func request_buy(what: Variant, n: int) -> void:
	var p := _shopper()
	if p == null:
		return
	var peer := int(p.peer_id)
	var vendor := str(_open[peer][0])
	var s := host_stock(vendor)
	var caps := int(p.inventory.count(TradeRules.CAP))
	if what is int:
		for i in (s.gear as Array).size():
			var g: Dictionary = s.gear[i]
			if int(g.uid) != what:
				continue
			var cost := TradeRules.gear_price(g)
			var no := TradeRules.buy_problem(cost, caps, p.inventory.weight, GearRules.weight(g), 1, 1)
			if no != "":
				_said.rpc_id(peer, no, false)
				return
			(s.gear as Array).remove_at(i)
			p.inventory.host_remove(TradeRules.CAP, cost)
			p.inventory.host_add_gear(g)
			_said.rpc_id(peer, "%s, %d caps." % [GearRules.display_name(g), cost], true)
			_tell_all(vendor)
			return
		_said.rpc_id(peer, "Sold out.", false)
	elif what is String and ItemDB.has_item(what):
		var have := int(s.items.get(what, 0))
		var many := clampi(n, 1, MAX_N)
		var cost := TradeRules.price(what) * many
		var no := TradeRules.buy_problem(cost, caps, p.inventory.weight, CarryRules.item_weight(ItemDB.get_item(what)) * many, many, have)
		if no != "":
			_said.rpc_id(peer, no, false)
			return
		if have == many:
			s.items.erase(what)
		else:
			s.items[what] = have - many
		p.inventory.host_remove(TradeRules.CAP, cost)
		p.inventory.host_add(what, many)
		_said.rpc_id(peer, "%d x %s, %d caps." % [many, ItemDB.get_item(what).name, cost], true)
		_tell_all(vendor)


# what: an item id, or the uid (int) of a weapon or armor piece the player carries.
@rpc("any_peer", "call_local", "reliable")
func request_sell(what: Variant, n: int) -> void:
	var p := _shopper()
	if p == null:
		return
	var peer := int(p.peer_id)
	if what is int:
		var g: Dictionary = p.inventory.get_gear(what)
		if g.is_empty():
			return
		if what in (p.inventory.model.equip as Dictionary).values():
			_said.rpc_id(peer, "You are wearing or holding that.", false)
			return
		var pay := TradeRules.gear_sale(g)
		if not TradeRules.sellable(str(g.id)) or pay < 1:
			_said.rpc_id(peer, "Nobody here wants that.", false)
			return
		p.inventory.host_remove_gear(what)
		p.inventory.host_add(TradeRules.CAP, pay)
		_said.rpc_id(peer, "Sold: %s, %d caps." % [GearRules.display_name(g), pay], true)
	elif what is String:
		if not TradeRules.sellable(what):
			_said.rpc_id(peer, "Nobody here wants that.", false)
			return
		var many := mini(clampi(n, 1, MAX_N), int(p.inventory.count(what)))
		if many < 1:
			return
		var pay := TradeRules.sale(what, many)
		if pay < 1:
			_said.rpc_id(peer, "Not worth a cap. Bring %d." % TradeRules.least(what), false)
			return
		p.inventory.host_remove(what, many)
		p.inventory.host_add(TradeRules.CAP, pay)
		_said.rpc_id(peer, "Sold: %d x %s, %d caps." % [many, ItemDB.get_item(what).name, pay], true)


@rpc("any_peer", "call_local", "reliable")
func request_close() -> void:
	if multiplayer.is_server():
		_open.erase(_sender())


# The player behind this request, if he has a window open, lives and stands at the counter.
func _shopper() -> Node:
	if not multiplayer.is_server():
		return null
	var peer := _sender()
	if not _open.has(peer):
		return null
	var npc := _open[peer][1] as Node3D if is_instance_valid(_open[peer][1]) else null
	for p in get_tree().get_nodes_in_group("players"):
		if p.peer_id != peer:
			continue
		if npc == null or p.health.is_dead() or p.global_position.distance_to(npc.global_position) > float(VendorDB.rules().reach_m):
			_said.rpc_id(peer, "Too far away.", false)
			return null
		return p
	return null


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else multiplayer.get_unique_id()


# --- host -> the shopper --------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _show(vendor: String, npc: NodePath, goods: Dictionary) -> void:
	var ui := get_tree().get_first_node_in_group("shop_ui")
	if ui:
		ui.open(vendor, get_node_or_null(npc), goods)


@rpc("authority", "call_local", "reliable")
func _stock(vendor: String, goods: Dictionary) -> void:
	var ui := get_tree().get_first_node_in_group("shop_ui")
	if ui:
		ui.set_goods(vendor, goods)


@rpc("authority", "call_local", "reliable")
func _said(text: String, ok: bool) -> void:
	var ui := get_tree().get_first_node_in_group("shop_ui")
	if ui:
		ui.say(text, ok)


# --- save (SaveDirector, host) ----------------------------------------------------------------------------------------

func host_save_state() -> Dictionary:
	return {"day": day, "stock": stock.duplicate(true)}


func host_load_state(saved: Variant) -> void:
	stock.clear()
	_open.clear()
	_hour = -1.0
	day = 0
	if saved is Dictionary:
		day = int((saved as Dictionary).get("day", 0))
		var all: Variant = (saved as Dictionary).get("stock", {})
		if all is Dictionary:
			for id: String in all:
				if VendorDB.has(id):
					stock[id] = TradeRules.clean_stock(all[id])
