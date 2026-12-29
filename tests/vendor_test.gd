# VendorTest - D-222 headless checks of the vendors: data, prices, stock, the whole trade through VendorDirector as host (caps, stock, weight, distance,
# quest items, worn gear, rubbish input), daily restock, save and load, dialogue "shop" nodes, stand files, places on the map. Writes "N failure(s)".
# Run: Godot --headless --path . res://tests/vendor_test.tscn. Depends on: VendorDB, TradeRules, VendorDirector, DialogueDirector, DialogueDB, MapPlaces.
extends Node3D

const Dialogue := preload("res://scripts/dialogue/dialogue_director.gd")

var fails := 0
var done := 0


# Enough of a player for the host's side of a trade.
class Shopper extends Node3D:
	var peer_id := 1
	var health := H.new()
	var inventory := InventoryHolder.new()
	class H extends RefCounted:
		var dead := false
		func is_dead() -> bool: return dead


class Counter extends Node:  # stands in for ShopUI
	var vendor := ""
	var goods: Dictionary = {}
	var said := ""
	var ok := false
	func open(v: String, _npc: Node, g: Dictionary) -> void:
		vendor = v
		goods = g
	func set_goods(_v: String, g: Dictionary) -> void:
		goods = g
	func say(t: String, good: bool, _s := true) -> void:
		said = t
		ok = good


func check(what: String, good: bool) -> void:
	done += 1
	if not good:
		fails += 1
		print("FAIL ", what)


func _ready() -> void:
	_data()
	_rules()
	await _trade()
	_world()
	_grass()
	await _ground_and_camp()
	print("vendor_test: %d checks, %d failure(s)" % [done, fails])
	get_tree().quit(1 if fails > 0 else 0)


func _data() -> void:
	VendorDB.rules()
	check("vendors.json has no problems: %s" % [VendorDB.problems()], VendorDB.problems().is_empty())
	check("John Pork, seven more, the college store before and after (D-227)", VendorDB.ids().size() >= 10)
	var models: Dictionary = DataLoader.load_json("res://data/art/character_models.json").get("models", {})
	for id: String in VendorDB.ids():
		var v := VendorDB.get_vendor(id)
		var npc := DataLoader.load_json("res://data/npcs/%s.json" % v.npc)
		check("%s: has a person" % id, str(npc.get("display_name", "")) == str(v.name))
		check("%s: his body exists" % id, id == "john_pork" or (models.has(str(npc.model)) and ResourceLoader.exists(str(models[str(npc.model)].path))))
		var tree := DialogueDB.get_dialogue_tree(str(npc.dialogue_tree))
		var shops := 0
		var his := VendorDB.ids().filter(func(o: String) -> bool: return str(VendorDB.get_vendor(o).npc) == str(v.npc))  # D-227 one person, two sets of goods
		for n: String in tree.get("nodes", {}):
			if tree.nodes[n].has("shop"):
				shops += 1
				check("%s: his shop node opens his own shop" % id, str(tree.nodes[n].shop) in his and bool(tree.nodes[n].get("end", false)))
		check("%s: exactly one way into the shop" % id, shops == his.size())
		check("%s: found by his person" % id, VendorDB.of_npc(str(v.npc)) in his)
		for b: String in ["idle", "greet", "busy"]:
			check("%s: says %s lines" % [id, b], DialogueDB.barks(str(npc.bark_prefix) + b).size() >= 2)
		var kind := str(v.get("stand", "john_pork"))
		check("%s: his stand is built" % id, ResourceLoader.exists("res://world/vendors/%s.scn" % kind) and ResourceLoader.exists("res://world/vendors/%s_solid.scn" % kind))


func _rules() -> void:
	check("price = value", TradeRules.price("bandage") == 8 and TradeRules.price("ammo_9mm") == 1)
	check("a quarter, rounded down", TradeRules.sale("bandage", 1) == 2 and TradeRules.sale("scrap_metal", 1) == 0 and TradeRules.sale("scrap_metal", 4) == 3)
	check("least pile worth a cap", TradeRules.least("scrap_metal") == 2 and TradeRules.least("bandage") == 1 and TradeRules.least("ammo_9mm") == 4)
	for id: String in ["bottle_cap", "casino_chip", "cap_37", "eagle_keycard", "last_donut", "railgun_dorn", "citation", "no_such_item", "disc_driver", "meepo"]:
		check("%s stays with you" % id, not TradeRules.sellable(id))
	for id: String in DataLoader.load_json("res://data/items/items.json"):
		if str(ItemDB.get_item(id).get("category", "")) == "quest":
			check("quest item %s can't be sold" % id, not TradeRules.sellable(id))
		elif TradeRules.sellable(id):
			for n: int in [1, 7, 100]:
				check("no profit in buying and selling %s" % id, TradeRules.sale(id, n) <= TradeRules.price(id) * n)
	var worn := {"id": "smg_9mm", "rarity": "worn", "cond": 0.4, "mods": []}
	var best := {"id": "smg_9mm", "rarity": "legendary", "cond": 1.0, "mods": ["mod_red_dot"]}
	check("better pieces cost more", TradeRules.gear_price(worn) < 180 and TradeRules.gear_price(best) == 585 and TradeRules.gear_sale(best) == 146)
	check("fixed pieces keep their value", TradeRules.gear_price({"id": "disc_golden_ace", "rarity": "legendary", "cond": 1.0, "mods": []}) == 250)
	var rng := RandomNumberGenerator.new()
	for s in 40:
		rng.seed = s
		for id: String in VendorDB.ids():
			var got := TradeRules.roll_stock(VendorDB.get_vendor(id).goods, rng)
			check("%s has something to sell" % id, got.items.size() + got.gear.size() > 2)
			for g: Dictionary in got.gear:
				var fits := false
				for q: Dictionary in VendorDB.get_vendor(id).goods:
					fits = fits or (str(g.id) in q.get("pick", [q.get("item", "")]) and ((q.get("rarity", []) as Array).is_empty() or str(g.rarity) in q.rarity))
				check("%s: %s %s is one of his" % [id, g.rarity, g.id], fits)
			if id == "quill":
				check("Quill has his legend of the day", got.gear.any(func(g: Dictionary) -> bool: return str(g.rarity) == "legendary"))
	check("clock: past six", TradeRules.crossed(5.9, 6.1, 6.0) and not TradeRules.crossed(6.1, 6.3, 6.0) and not TradeRules.crossed(6.0, 6.0, 6.0))
	check("clock: slept over it", TradeRules.crossed(22.0, 7.0, 6.0) and TradeRules.crossed(2.0, 7.0, 6.0) and not TradeRules.crossed(23.9, 0.1, 6.0))


func _trade() -> void:
	var clock := Node.new()
	clock.set_script(_script("extends Node\nvar hour := 8.0\nfunc night() -> float: return 0.0\n"))
	clock.add_to_group("daynight")
	add_child(clock)
	var win := Counter.new()
	win.add_to_group("shop_ui")
	add_child(win)
	var d := VendorDirector.new()
	d.name = "Vendors"
	add_child(d)
	check("six stands", d.stands.size() == 6)
	var me := Shopper.new()
	me.add_child(me.inventory)
	me.add_to_group("players")
	add_child(me)
	var inv := me.inventory
	var npc: Node3D = (d.stands.mai as VendorStand).npc
	check("fixed names", d.has_node("Vendor_mai/Npc") and d.has_node("Vendor_mai/Stand/Solid"))
	d.request_buy("bandage", 1)
	check("no window, no trade", inv.count("bandage") == 0)
	me.global_position = npc.global_position + Vector3(0, 0, -2)
	# by way of the conversation
	var talk := Dialogue.new()
	add_child(talk)
	talk.request_talk(npc.get_path())
	check("he talks", talk._talker == 1)
	talk.request_choice(0)
	check("the talk opens his window", win.vendor == "mai" and win.goods.items.has("bandage") and talk._talker == 0)
	d.stock["mai"] = {"items": {"bandage": 5, "canned_beans": 300}, "gear": [{"uid": 1, "id": "chest_kevlar", "rarity": "standard", "cond": 1.0, "mods": [], "perk": "", "mag": 0}]}
	d.request_buy("bandage", 1)
	check("no caps, no bandage", inv.count("bandage") == 0 and not win.ok)
	inv.host_add("bottle_cap", 2000)
	d.request_buy("bandage", 3)
	check("three bandages for 24", inv.count("bandage") == 3 and inv.count("bottle_cap") == 1976 and int(d.stock.mai.items.bandage) == 2 and int(win.goods.items.bandage) == 2)
	d.request_buy("bandage", 3)
	check("not more than he has", inv.count("bandage") == 3 and not win.ok)
	d.request_buy("bandage", -5)
	check("a silly number is one", inv.count("bandage") == 4 and inv.count("bottle_cap") == 1968)
	d.request_buy("railgun_dorn", 1)
	d.request_buy("no_such_thing", 1)
	d.request_buy(99, 1)
	d.request_buy(null, 1)
	check("nothing he doesn't have", inv.count("bottle_cap") == 1968)
	d.request_buy("canned_beans", 250)
	check("too heavy", inv.count("canned_beans") == 0 and not win.ok)
	d.request_buy(1, 1)
	check("a vest", inv.gear_list().size() == 1 and inv.count("bottle_cap") == 1818 and d.stock.mai.gear.is_empty())
	var uid := int(inv.gear_list()[0].uid)
	d.request_sell(uid, 1)
	check("not off your back", inv.gear_list().size() == 1 and not win.ok)
	inv.host_unequip("chest")
	d.request_sell(uid, 1)
	check("sold for a quarter", inv.gear_list().is_empty() and inv.count("bottle_cap") == 1818 + 37)
	inv.host_add("cap_37", 1)
	inv.host_add("casino_chip", 50)
	d.request_sell("cap_37", 1)
	d.request_sell("casino_chip", 50)
	d.request_sell("bottle_cap", 100)
	check("quest things and chips stay", inv.count("cap_37") == 1 and inv.count("casino_chip") == 50 and inv.count("bottle_cap") == 1855)
	inv.host_add("scrap_metal", 9)
	d.request_sell("scrap_metal", 1)
	check("one scrap is not worth a cap", inv.count("scrap_metal") == 9 and inv.count("bottle_cap") == 1855)
	d.request_sell("scrap_metal", 500)
	check("sells what there is", inv.count("scrap_metal") == 0 and inv.count("bottle_cap") == 1861)
	me.global_position += Vector3(0, 0, -20)
	d.request_buy("bandage", 1)
	check("not from across the street", inv.count("bandage") == 4 and not win.ok)
	me.global_position -= Vector3(0, 0, -20)
	me.health.dead = true
	d.request_buy("bandage", 1)
	check("not when dead", inv.count("bandage") == 4)
	me.health.dead = false
	# saving
	var saved: Dictionary = JSON.parse_string(JSON.stringify(d.host_save_state()))
	d.stock.clear()
	d.host_load_state(saved)
	check("stock comes back from the save", int(d.stock.mai.items.get("bandage", 0)) == 1)
	d.host_load_state({})
	check("an old world starts fresh", d.stock.is_empty() and d.day == 0)
	d.host_load_state("rubbish")
	# a new day
	d.host_open(1, npc, "mai")
	d._host_clock()
	win.goods = {}
	clock.hour = 5.0
	d._hour = 4.9
	d._host_clock()
	check("no new goods at five", d.day == 0)
	clock.hour = 6.05
	d._host_clock()
	check("new goods at six, also in an open window", d.day == 1 and win.goods.has("items"))
	d.request_close()
	d.request_buy("bandage", 1)
	check("closed is closed", inv.count("bandage") == 4)
	await get_tree().process_frame


func _world() -> void:
	var d: VendorDirector = get_node("Vendors")
	var places := {}
	for p: Dictionary in MapPlaces.list():
		places[str(p.id)] = p
	var spots: Array[Vector3] = []
	for id: String in d.stands:
		var at: Vector3 = d.stands[id].global_position
		var p: Dictionary = places.get("vendor_" + id, {})
		check("%s is on the map" % id, not p.is_empty() and Vector2(at.x - float(p.x), at.z - float(p.z)).length() < 0.5)
		check("%s has a picture on the map" % id, MapIcons.texture("vendor_" + id) != null)
		for other in spots:
			check("%s: his own part of town" % id, at.distance_to(other) > 400.0)
		spots.append(at)
		print("  %s at %.0f, %.0f" % [id, at.x, at.z])


# A stand finds the ground; John Pork's camp keeps the names the course, the talk and the dock go by.
func _ground_and_camp() -> void:
	var s: VendorStand = get_node("Vendors").stands.jo
	check("no ground, no floor", not s.settle())
	var floor_ := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(20, 1, 20)
	floor_.add_child(cs)
	add_child(floor_)
	floor_.global_position = s.global_position + Vector3(0, 0.77, 0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check("stands on the ground", s.settle() and absf(s.global_position.y - floor_.global_position.y - 0.5) < 0.01)
	var camp := VendorCamp.new()
	add_child(camp)
	var courses := DataLoader.load_json("res://data/discgolf/courses.json")
	var id: String = courses.keys().filter(func(k: String) -> bool: return courses[k] is Dictionary and courses[k].has("camp"))[0]
	var rids := camp.build(id, courses[id])
	check("camp: three solid things", rids.size() == 3 and rids.all(func(r: RID) -> bool: return r.is_valid()))
	check("camp: names", camp.has_node("JohnPork") and camp.has_node("Dock") and camp.has_node("Stand/Solid"))
	check("camp: records board", camp.board.is_in_group("record_boards") and camp.board.text != "")


# The grass mask of a vendor's cell gets a bare patch, and only there.
func _grass() -> void:
	var idx := DataLoader.load_json("res://data/map/import_config.json").area as Dictionary
	var world := Node.new()
	world.set_script(_script("extends Node\nvar grid\n"))
	world.grid = CellGrid.new(256.0, int(idx.cells_x), int(idx.cells_z), Vector2(idx.x_min_m, idx.z_min_m))
	var g := GrassField.new()
	g._streamer = world
	g._t = DataLoader.load_json("res://data/tuning/grass.json")
	var at: Vector3 = get_node("Vendors").stands.mai.global_position
	var c: Vector2i = world.grid.cell_of(at)
	var full := PackedByteArray()
	g._mask_n = int(256.0 / float(g._t.mask_m))
	full.resize(g._mask_n * g._mask_n)
	full.fill(255)
	g._masks[c] = g._trodden(c, full)
	check("no grass in the stand", g.mask_at(at.x, at.z) == 0.0 and g.mask_at(at.x + 1.5, at.z) == 0.0)
	check("grass beside it", g.mask_at(at.x + 7.0, at.z) == 1.0 and g.mask_at(at.x, at.z - 7.0) == 1.0)
	g.free()
	world.free()


static func _script(code: String) -> GDScript:
	var s := GDScript.new()
	s.source_code = code
	s.reload()
	return s
