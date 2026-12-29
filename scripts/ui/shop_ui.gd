# ShopUI - D-222 the window at a vendor's counter: his goods on the left, what you carry on the right, prices in bottle caps. Left click
# picks a line, a double click or the button below buys / sells one; the other buttons take ten or the whole pile. Worn and wielded things
# are listed grey and can't be sold; quest items are not listed at all. Sales pay a quarter of the price, whole caps only.
# Asks the host for everything (VendorDirector.request_buy / request_sell); lists follow the host's stock and your inventory. Closes with
# E / Esc / Tab, when you die or walk away. Made by Main in code. Group "shop_ui".
# Depends on: VendorDirector (group "vendor_director"), VendorDB, TradeRules, ItemDB, GearRules, CarryRules, InventoryUI (gear stats), SubtitleUI, Sfx.
extends Control

const InventoryUI := preload("res://scripts/ui/inventory_ui.gd")
const ORDER := ["weapon", "armor", "mod", "ammo", "aid", "food", "booze", "chem", "gear", "junk"]
const HEADS := {"weapon": "Weapons", "armor": "Armor", "mod": "Weapon mods", "ammo": "Ammunition", "aid": "Medicine", "food": "Food and water", "booze": "Drinks",
	"chem": "Party favors", "gear": "Gear", "junk": "Odds and ends"}
const CREAM := Color(0.95, 0.88, 0.72)
const GOLD := Color(1.0, 0.82, 0.35)
const DIM := Color(0.6, 0.56, 0.48)
const RED := Color(1.0, 0.5, 0.42)

var vendor := ""

var _npc: Node3D
var _player: Node
var _asked: StringName = &""
var _filling := false  # the lists are being written: a line that stays picked says nothing new
var _goods: Dictionary = {"items": {}, "gear": []}
var _title: Label
var _purse: Label
var _note: Label
var _shelf: Tree      # his
var _bag: Tree        # yours
var _buy: Array[Button] = []
var _sell: Array[Button] = []


func _ready() -> void:
	add_to_group("shop_ui")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(980, 540)
	panel.add_theme_stylebox_override("panel", _box(Color(0.09, 0.075, 0.055, 0.96), Color(0.5, 0.36, 0.18), 2, 16))
	center.add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	panel.add_child(rows)
	var top := HBoxContainer.new()
	rows.add_child(top)
	_title = _label(26, GOLD)
	_title.add_theme_font_override("font", SignMaker.font("bebas"))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	_purse = _label(16, CREAM)
	_purse.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_purse)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 16)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.add_child(halves)
	_shelf = _half(halves, "FOR SALE", _buy, [["Buy 1", 1], ["Buy 10", 10], ["Buy all", 0]], _on_buy)
	_bag = _half(halves, "YOUR THINGS", _sell, [["Sell 1", 1], ["Sell 10", 10], ["Sell all", 0]], _on_sell)
	var foot := HBoxContainer.new()
	rows.add_child(foot)
	_note = _label(15, CREAM)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	foot.add_child(_note)
	foot.add_child(_button("Close (E)", close))
	hide()


# From the host: his goods, once you asked to trade.
func open(vendor_id: String, npc: Node, goods: Dictionary) -> void:
	_player = get_tree().get_first_node_in_group("local_player")
	if npc == null or _player == null:
		return
	vendor = vendor_id
	_npc = npc
	for group: String in ["inventory_ui", "loot_ui", "crafting_ui", "world_map_ui", "quest_book"]:
		var other := get_tree().get_first_node_in_group(group)
		if other and other.visible:
			other.close() if other.has_method("close") else other.hide()
	var talk := get_tree().get_first_node_in_group("subtitles")
	if talk:  # his last line still comes, but the mouse is ours now
		talk.end_conversation()
	_title.text = str(VendorDB.get_vendor(vendor).get("sign", "")).to_upper()
	say("Sales pay a quarter of the price. Whole caps only.", true, false)
	if not _player.inventory.changed.is_connected(_refresh):
		_player.inventory.changed.connect(_refresh)
	_goods = goods
	show()
	_refresh()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func set_goods(vendor_id: String, goods: Dictionary) -> void:
	if visible and vendor_id == vendor:
		_goods = goods
		_refresh()


func say(text: String, ok: bool, sound := true) -> void:
	_note.text = text
	_note.add_theme_color_override("font_color", CREAM if ok else RED)
	if ok and sound and visible and _asked == &"request_buy":  # the HUD clinks when caps come in
		Sfx.play_local("cap_pickup")


func close() -> void:
	if not visible:
		return
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if is_instance_valid(_player) and _player.inventory.changed.is_connected(_refresh):
		_player.inventory.changed.disconnect(_refresh)
	var d := _director()
	if d and multiplayer.has_multiplayer_peer():
		d.request_close.rpc_id(1)
	_npc = null


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact") or event.is_action_pressed("inventory")):
		close()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible and (not is_instance_valid(_player) or not is_instance_valid(_npc) or _player.health.is_dead() \
			or _player.global_position.distance_to(_npc.global_position) > float(VendorDB.rules().reach_m)):
		close()


# --- lists ---------------------------------------------------------------------------------------------------------------

func _refresh() -> void:
	if not visible or not is_instance_valid(_player):
		return
	var inv: InventoryHolder = _player.inventory
	var cap := float(CarryRules.load_tuning().carry_capacity)
	_purse.text = "%d caps     carry %.1f / %.0f" % [inv.count(TradeRules.CAP), inv.weight, cap]
	_purse.add_theme_color_override("font_color", RED if inv.weight > cap else CREAM)
	_filling = true
	_fill(_shelf, _shelf_lines(), inv.count(TradeRules.CAP))
	_fill(_bag, _bag_lines(inv), -1)
	_filling = false
	_buttons()


# [category, key, text, count, price text, tooltip, colour, greyed, unit price]
func _shelf_lines() -> Array:
	var out := []
	for g: Dictionary in _goods.gear:
		var c := TradeRules.gear_price(g)
		out.append([_cat(str(g.id)), int(g.uid), GearRules.display_name(g), 1, "%d" % c, _gear_text(g), GearRules.rarity_color(str(g.rarity)), false, c])
	for id: String in _goods.items:
		var c := TradeRules.price(id)
		out.append([_cat(id), id, str(ItemDB.get_item(id).name), int(_goods.items[id]), "%d" % c, _item_text(id), CREAM, false, c])
	return out


func _bag_lines(inv: InventoryHolder) -> Array:
	var out := []
	var worn: Array = inv.model.equip.values()
	for g: Dictionary in inv.gear_list():
		if not TradeRules.sellable(str(g.id)):
			continue
		var on: bool = int(g.uid) in worn
		out.append([_cat(str(g.id)), int(g.uid), GearRules.display_name(g) + ("  (in use)" if on else ""), 1, "%d" % TradeRules.gear_sale(g), _gear_text(g),
			GearRules.rarity_color(str(g.rarity)), on, 0])
	for id: String in inv.model.items:
		if TradeRules.sellable(id):
			var n := inv.count(id)
			out.append([_cat(id), id, str(ItemDB.get_item(id).name), n, _sale_text(id, n), _item_text(id), CREAM, TradeRules.sale(id, n) < 1, 0])
	return out


# "3" when one is worth whole caps, "4 for 1" for small stuff.
func _sale_text(id: String, _n: int) -> String:
	var least := TradeRules.least(id)
	return "%d" % TradeRules.sale(id, 1) if least <= 1 else "%d for %d" % [least, TradeRules.sale(id, least)]


func _fill(t: Tree, lines: Array, caps: int) -> void:
	var keep: Variant = t.get_selected().get_metadata(0) if t.get_selected() else null
	var bar := t.get_scroll()
	t.clear()
	var root := t.create_item()
	lines.sort_custom(func(a: Array, b: Array) -> bool:
		var x := ORDER.find(a[0])
		var y := ORDER.find(b[0])
		return x < y or (x == y and str(a[2]).naturalnocasecmp_to(str(b[2])) < 0))
	var last := ""
	for l: Array in lines:
		if l[0] != last:
			last = l[0]
			var h := t.create_item(root)
			h.set_text(0, str(HEADS.get(last, last)))
			h.set_custom_color(0, DIM)
			for c in 3:
				h.set_selectable(c, false)
		var row := t.create_item(root)
		row.set_text(0, "   " + str(l[2]))
		row.set_text(1, "x%d" % l[3] if int(l[3]) > 1 else "")
		row.set_text(2, str(l[4]))
		for c in 3:
			row.set_tooltip_text(c, str(l[5]))
			row.set_custom_color(c, DIM if l[7] else (l[6] if c == 0 else CREAM))
			row.set_text_alignment(c, HORIZONTAL_ALIGNMENT_LEFT if c == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
		if caps >= 0 and int(l[8]) > caps:
			row.set_custom_color(2, RED)
		row.set_metadata(0, l[1])
		row.set_metadata(1, int(l[3]) if not l[7] else 0)
		if keep != null and typeof(keep) == typeof(l[1]) and keep == l[1]:
			row.select(0)
	if lines.is_empty():
		var none := t.create_item(root)
		none.set_text(0, "Nothing left today." if t == _shelf else "Nothing anybody would pay for.")
		none.set_custom_color(0, DIM)
		none.set_selectable(0, false)
	if bar.y > 0.0 and t.get_selected():
		t.scroll_to_item(t.get_selected())


func _buttons() -> void:
	for pair: Array in [[_shelf, _buy], [_bag, _sell]]:
		var row: TreeItem = pair[0].get_selected()
		var n := int(row.get_metadata(1)) if row and row.get_metadata(1) != null else 0
		pair[1][0].disabled = n < 1
		pair[1][1].disabled = n < 10
		pair[1][2].disabled = n < 2


# A line was picked: what it is goes under the lists.
func _picked(t: Tree) -> void:
	_buttons()
	if t.get_selected() and not _filling:
		say("     ".join(t.get_selected().get_tooltip_text(0).split("\n")), true, false)


func _on_buy(n: int) -> void:
	_ask(_shelf, n, "request_buy")


func _on_sell(n: int) -> void:
	_ask(_bag, n, "request_sell")


func _ask(t: Tree, n: int, what: StringName) -> void:
	var row := t.get_selected()
	var d := _director()
	if row == null or d == null or row.get_metadata(1) == null or int(row.get_metadata(1)) < 1:
		return
	var many := int(row.get_metadata(1)) if n == 0 else n
	_asked = what
	d.rpc_id(1, what, row.get_metadata(0), many)


func _director() -> Node:
	return get_tree().get_first_node_in_group("vendor_director")


static func _cat(id: String) -> String:
	return "armor" if GearRules.is_armor(id) else str(ItemDB.get_item(id).category)


static func _item_text(id: String) -> String:
	var def := ItemDB.get_item(id)
	return "%s\nweight %.1f     price %d" % [def.name, CarryRules.item_weight(def), TradeRules.price(id)]


static func _gear_text(g: Dictionary) -> String:
	return "%s\n%s\nweight %.1f     price %d" % [GearRules.display_name(g), InventoryUI._describe(g), GearRules.weight(g), TradeRules.gear_price(g)]


# --- controls --------------------------------------------------------------------------------------------------------------

func _half(parent: Control, head: String, keep: Array[Button], buttons: Array, act: Callable) -> Tree:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	parent.add_child(col)
	var l := _label(16, DIM)
	l.text = head
	col.add_child(l)
	var t := Tree.new()
	t.focus_mode = Control.FOCUS_NONE
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t.hide_root = true
	t.columns = 3
	t.column_titles_visible = false
	t.select_mode = Tree.SELECT_ROW
	for c in 3:
		t.set_column_expand(c, c == 0)
		t.set_column_custom_minimum_width(c, [260, 56, 76][c])
	t.add_theme_stylebox_override("panel", _box(Color(0.05, 0.042, 0.032, 0.9), Color(0.28, 0.21, 0.12), 1, 6))
	t.add_theme_stylebox_override("selected", _box(Color(0.42, 0.28, 0.1, 0.75), Color(0, 0, 0, 0), 0, 2))
	t.add_theme_stylebox_override("hovered", _box(Color(0.3, 0.21, 0.1, 0.4), Color(0, 0, 0, 0), 0, 2))
	t.add_theme_font_size_override("font_size", 15)
	t.add_theme_constant_override("draw_guides", 0)
	t.item_selected.connect(_picked.bind(t))
	t.item_activated.connect(act.bind(1))
	col.add_child(t)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	for b: Array in buttons:
		var btn := _button(b[0], act.bind(b[1]))
		keep.append(btn)
		row.add_child(btn)
	return t


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(92, 32)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_disabled_color", Color(0.4, 0.37, 0.32))
	b.add_theme_stylebox_override("normal", _box(Color(0.2, 0.15, 0.09), Color(0.42, 0.31, 0.17), 1, 6))
	b.add_theme_stylebox_override("hover", _box(Color(0.28, 0.2, 0.11), Color(0.7, 0.5, 0.22), 1, 6))
	b.add_theme_stylebox_override("pressed", _box(Color(0.36, 0.25, 0.12), Color(0.8, 0.58, 0.25), 1, 6))
	b.add_theme_stylebox_override("disabled", _box(Color(0.12, 0.1, 0.075), Color(0.22, 0.18, 0.12), 1, 6))
	b.pressed.connect(cb)
	return b


func _label(px: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	return l


static func _box(fill: Color, edge: Color, width: int, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(width)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(pad)
	return s
