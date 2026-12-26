# InventoryUI - the local player's inventory (D-022; D-202 rebuilt after Sons of the Forest): Tab / I rolls a canvas
# mat out across the screen, seen from above at an angle in its own little 3D world (a SubViewport over the dimmed
# game, which keeps running - you can't move or shoot while it's open), and every item you carry lies on it as a 3D
# model (ItemModel) in its fixed home spot (data/ui/inventory_mat.json zones, in items.json order - empty spots stay
# empty). Stacks show a count, a few copies pile up; gear (each weapon / armor piece is its own instance) lies in its
# id's spot, copies fanned out, equipped ones tagged [1] [2] [3] [Head] [Chest] [Legs].
# Hover: the item lifts and turns, a card shows its name (rarity colour), count, weight, value and stats. Left click
# selects it (lifts higher) and shows its actions: Use, Slot 1 / Slot 2 (guns), Equip / Unequip, Drop, Drop all.
# Right click does the obvious one (use / equip / unequip). Esc or Tab rolls it back up. The header shows caps,
# carry weight (orange / red when over) and armor. Actions are requests to the host as before
# (Player.item_use.request, InventoryHolder.request_equip / request_unequip, WorldDrops.request_drop / _gear).
# Group "inventory_ui". Depends on: Player (group "local_player"), InventoryHolder, ItemDB, ItemModel, CarryRules,
# GearRules, SurvivalRules, WorldDrops (group "world_drops").
extends Control

const SLOT_TAGS := {"gun1": "[1]", "gun2": "[2]", "melee": "[3]", "head": "[Head]", "chest": "[Chest]", "legs": "[Legs]"}
const LONG := ["rifle", "shotgun", "smg", "bat", "axe"]
const OPEN_S := 0.45
const CLOSE_S := 0.3

var _player: Node
var _d: Dictionary
var _vp: SubViewport
var _container: SubViewportContainer
var _dim: ColorRect
var _cam: Camera3D
var _mat_root: Node3D
var _roll: MeshInstance3D
var _items_root: Node3D
var _spots := {}            # item id -> [Vector3 centre on the mat, Vector2 cell size]
var _nodes := {}            # key -> {root, model, base, lift, appear, scale, id, label, tag}
var _hover := ""
var _sel := ""
var _t := 0.0               # open animation clock
var _want := {}             # key -> [id, count, gear, copy] the inventory holds now
var _slot_of := {}
var _closing := false
var _tooltip: PanelContainer
var _tip_label: Label
var _actions: PanelContainer
var _act_box: HBoxContainer
var _act_title: Label
var _header: Label
var _hint: Label
var build_worst_ms := 0.0  # the slowest single item model build so far, and which item (tests)
var build_worst_id := ""


func _ready() -> void:
	add_to_group("inventory_ui")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_d = ItemModel.data()
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_container = SubViewportContainer.new()
	_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_container.stretch = true
	_container.mouse_filter = Control.MOUSE_FILTER_STOP
	_container.gui_input.connect(_on_gui_input)
	add_child(_container)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.handle_input_locally = false
	_container.add_child(_vp)
	_build_world()
	_build_overlay()
	hide()
	ItemModel.preload_weapons()  # the real gun models load on a thread now, not when the mat first opens


# --- the little world: lights, camera, the mat with its zones ----------------------------------------------------

func _build_world() -> void:
	var w3 := Node3D.new()
	_vp.add_child(w3)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.5, 0.45)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	w3.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 28, 0)
	sun.light_energy = 1.1
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 8.0
	w3.add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-0.6, 1.6, 0.4)
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.light_energy = 0.8
	lamp.omni_range = 5.0
	w3.add_child(lamp)
	var cd: Dictionary = _d.camera
	_cam = Camera3D.new()
	_cam.fov = float(cd.fov)
	_cam.position = Vector3(0, float(cd.height), float(cd.back))
	w3.add_child(_cam)
	_cam.look_at(Vector3(0, 0, 0.08))
	_cam.current = true
	var md: Dictionary = _d.mat
	var mw := float(md.w)
	var mdp := float(md.d)
	_mat_root = Node3D.new()
	_mat_root.position = Vector3(-mw * 0.5, 0, 0)
	w3.add_child(_mat_root)
	var mat := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(mw, 0.012, mdp)
	mat.mesh = bm
	var canvas := StandardMaterial3D.new()
	canvas.albedo_color = Color(md.color[0], md.color[1], md.color[2])
	var noise := NoiseTexture2D.new()
	noise.width = 512
	noise.height = 512
	noise.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.08
	fn.fractal_octaves = 3
	noise.noise = fn
	canvas.albedo_texture = noise
	canvas.uv1_scale = Vector3(6, 4, 1)
	canvas.roughness = 1.0
	mat.material_override = canvas
	mat.position = Vector3(mw * 0.5, -0.006, 0)
	_mat_root.add_child(mat)
	var edge := StandardMaterial3D.new()
	edge.albedo_color = Color(md.edge[0], md.edge[1], md.edge[2])
	edge.roughness = 0.9
	for z: float in [-mdp * 0.5, mdp * 0.5]:
		_line(_mat_root, Vector3(mw * 0.5, 0.002, z), Vector3(mw, 0.008, 0.035), edge)
	for x: float in [0.0, mw]:
		_line(_mat_root, Vector3(x, 0.002, 0), Vector3(0.035, 0.008, mdp), edge)
	var stitch := StandardMaterial3D.new()
	stitch.albedo_color = Color(md.edge[0], md.edge[1], md.edge[2], 0.55)
	stitch.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for zone: Dictionary in _d.zones:
		var r: Array = zone.rect
		var x0 := float(r[0]) + mw * 0.5
		var x1 := float(r[2]) + mw * 0.5
		var z0 := float(r[1])
		var z1 := float(r[3])
		for z: float in [z0 - 0.03, z1 + 0.01]:
			_line(_mat_root, Vector3((x0 + x1) * 0.5, 0.001, z), Vector3(x1 - x0, 0.002, 0.006), stitch)
		for x: float in [x0 - 0.02, x1 + 0.02]:
			_line(_mat_root, Vector3(x, 0.001, (z0 + z1) * 0.5 - 0.01), Vector3(0.006, 0.002, z1 - z0 + 0.04), stitch)
		var lab := Label3D.new()
		lab.text = str(zone.name)
		lab.font_size = 40
		lab.pixel_size = 0.0016
		lab.modulate = Color(0.9, 0.82, 0.62, 0.75)
		lab.outline_size = 0
		lab.rotation.x = -PI * 0.5
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		lab.position = Vector3(x0 + 0.01, 0.003, z0 - 0.06)
		_mat_root.add_child(lab)
	_roll = MeshInstance3D.new()  # the rolled-up rest of the mat, travelling as it unrolls
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.06
	cyl.height = mdp + 0.02
	cyl.radial_segments = 20
	_roll.mesh = cyl
	_roll.material_override = canvas
	_roll.rotation.x = PI * 0.5
	w3.add_child(_roll)
	_items_root = Node3D.new()
	w3.add_child(_items_root)
	_compute_spots()


func _line(parent: Node3D, c: Vector3, size: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = c
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


# Every item's fixed home spot: its category's zone, in items.json order.
func _compute_spots() -> void:
	var all: Dictionary = DataLoader.load_json("res://data/items/items.json")
	var by_cat := {}
	for id: String in all:
		var def: Variant = all[id]
		if def is Dictionary and (def as Dictionary).has("category"):
			var c := str(def.category)
			if not by_cat.has(c):
				by_cat[c] = []
			by_cat[c].append(id)
	for zone: Dictionary in _d.zones:
		var r: Array = zone.rect
		var ids: Array = []
		for c: String in zone.cats:
			ids.append_array(by_cat.get(c, []))
		if ids.is_empty():
			continue
		var x0 := float(r[0])
		var z0 := float(r[1])
		var w := float(r[2]) - x0
		var h := float(r[3]) - z0
		if str(zone.get("layout", "")) == "weapons":
			var rows: Array = []  # each row: [ids]
			var shorts: Array = []
			for id: String in ids:
				var long := false
				for k: String in LONG:
					if id.contains(k):
						long = true
				if long:
					rows.append([id])
				else:
					shorts.append(id)
			while not shorts.is_empty():
				rows.append([shorts.pop_front()] + ([shorts.pop_front()] if not shorts.is_empty() else []))
			var rh := h / rows.size()
			for ri in rows.size():
				var row: Array = rows[ri]
				var cw := w / row.size()
				for ci in row.size():
					_spots[row[ci]] = [Vector3(x0 + cw * (ci + 0.5), 0.0, z0 + rh * (ri + 0.5)), Vector2(cw, rh)]
			continue
		var n := ids.size()
		var cols := clampi(roundi(sqrt(n * w / h)), 1, n)
		var rows_n := ceili(float(n) / cols)
		var cell := Vector2(w / cols, h / rows_n)
		for i in n:
			_spots[ids[i]] = [Vector3(x0 + cell.x * (i % cols + 0.5), 0.0, z0 + cell.y * (i / cols + 0.5)), cell]


# --- the 2D overlay: header, tooltip, actions ------------------------------------------------------------------------

func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.05, 0.88)
	sb.border_color = Color(0.72, 0.6, 0.38)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	return sb


func _build_overlay() -> void:
	_header = Label.new()
	_header.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_header.offset_top = 14
	_header.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header.add_theme_font_size_override("font_size", 18)
	_header.add_theme_constant_override("outline_size", 6)
	_header.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	add_child(_header)
	_hint = Label.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.offset_bottom = -12
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.text = "Left click: pick   -   Right click: use / equip   -   Tab or Esc: roll up"
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7, 0.8))
	add_child(_hint)
	_tooltip = PanelContainer.new()
	_tooltip.add_theme_stylebox_override("panel", _panel_style())
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_label = Label.new()
	_tip_label.add_theme_font_size_override("font_size", 14)
	_tooltip.add_child(_tip_label)
	_tooltip.hide()
	add_child(_tooltip)
	_actions = PanelContainer.new()
	_actions.add_theme_stylebox_override("panel", _panel_style())
	_actions.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_actions.offset_bottom = -40
	_actions.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_actions.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new()
	_actions.add_child(v)
	_act_title = Label.new()
	_act_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_act_title.add_theme_font_size_override("font_size", 16)
	v.add_child(_act_title)
	_act_box = HBoxContainer.new()
	_act_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_act_box.add_theme_constant_override("separation", 8)
	v.add_child(_act_box)
	_actions.hide()
	add_child(_actions)


# --- open / close ----------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		if visible and not _closing:
			close()
		elif not visible:
			open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	_player = get_tree().get_first_node_in_group("local_player")
	if _player == null:
		return
	var loot := get_tree().get_first_node_in_group("loot_ui")
	if loot and loot.visible:
		loot.close()
	if not _player.inventory.changed.is_connected(_refresh):
		_player.inventory.changed.connect(_refresh)
	_closing = false
	_t = 0.0
	_sel = ""
	_hover = ""
	show()
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for k: String in _nodes:  # everything drops in again as the mat unrolls
		_nodes[k].appear = _appear_time(_nodes[k].base)
	_refresh()


func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	_t = 0.0
	_tooltip.hide()
	_actions.hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _finish_close() -> void:
	hide()
	_closing = false
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _appear_time(base: Vector3) -> float:
	return 0.12 + OPEN_S * clampf((base.x + float(_d.mat.w) * 0.5) / float(_d.mat.w), 0.0, 1.0)


# --- contents ---------------------------------------------------------------------------------------------------------

func _refresh() -> void:
	if not visible or not is_instance_valid(_player):
		return
	var inv: InventoryHolder = _player.inventory
	var want := {}  # key -> [id, count, gear dict, copy index]
	var copies := {}
	var slot_of := {}
	for slot: String in inv.model.equip:
		slot_of[int(inv.model.equip[slot])] = slot
	var gear := inv.gear_list().duplicate()
	gear.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return slot_of.has(int(a.uid)) and not slot_of.has(int(b.uid)))
	for g: Dictionary in gear:
		var id := str(g.id)
		var k := int(copies.get(id, 0))
		copies[id] = k + 1
		want["g:%d" % int(g.uid)] = [id, 1, g, k]
	for id: String in inv.model.items:
		var n := inv.count(id)
		if n > 0:
			want["i:" + id] = [id, n, {}, 0]
	for key: String in _nodes.keys():
		if not want.has(key):
			(_nodes[key].root as Node).queue_free()
			_nodes.erase(key)
			if _sel == key:
				_sel = ""
	_want = want
	_slot_of = slot_of
	for key: String in want:
		if _nodes.has(key):
			_apply(key)
	_update_header()
	_show_actions()


# Brings node `key` up to date with _want (count label, slot tag, pile).
func _apply(key: String) -> void:
	if not _want.has(key) or not _nodes.has(key):
		return
	var w: Array = _want[key]
	var nd: Dictionary = _nodes[key]
	(nd.label as Label3D).text = ("x%d" % int(w[1])) if int(w[1]) > 1 else ""
	var g: Dictionary = w[2]
	(nd.tag as Label3D).text = str(SLOT_TAGS.get(_slot_of.get(int(g.get("uid", -1)), ""), ""))
	nd.gear = g
	nd.count = int(w[1])
	_pile(nd, int(w[1]))


# New items are built a few per frame (no hitch when a full inventory opens; they drop in as the mat unrolls).
func _build_some() -> void:
	var t0 := Time.get_ticks_usec()
	for key: String in _want:
		if Time.get_ticks_usec() - t0 > 3000:  # a 3 ms budget a frame
			return
		if not _nodes.has(key):
			var w: Array = _want[key]
			var b0 := Time.get_ticks_usec()
			_nodes[key] = _make_node(key, str(w[0]), int(w[3]))
			var bms := (Time.get_ticks_usec() - b0) / 1000.0
			if bms > build_worst_ms:
				build_worst_ms = bms
				build_worst_id = str(w[0])
			_nodes[key].appear = maxf(float(_nodes[key].appear), _t)
			_apply(key)


func _make_node(key: String, id: String, copy: int) -> Dictionary:
	var def := ItemDB.get_item(id)
	var cat := str(def.get("category", "junk"))
	var spot: Array = _spots.get(id, [Vector3(1.8, 0, 1.1), Vector2(0.15, 0.15)])
	var cell: Vector2 = spot[1]
	var root := Node3D.new()
	_items_root.add_child(root)
	var model := ItemModel.build(id, cat)
	var size: Vector3 = model.get_meta("size", Vector3.ONE * 0.1)
	var s := clampf(minf(cell.x * 0.82 / maxf(size.x, 0.001), cell.y * 0.82 / maxf(size.z, 0.001)), 0.25, 1.8)
	s = minf(s, 0.2 / maxf(size.y, 0.001))  # tall things (bottles) don't tower over the mat
	model.scale = Vector3.ONE * s
	root.add_child(model)
	var base: Vector3 = spot[0] + Vector3(copy * 0.05, copy * 0.012, copy * 0.085)  # gear copies far enough apart that their slot tags don't overlap
	root.position = base
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(size.x * s, 0.06), maxf(size.y * s, 0.03), maxf(size.z * s, 0.06))
	cs.shape = box
	cs.position.y = box.size.y * 0.5
	body.add_child(cs)
	body.set_meta("key", key)
	root.add_child(body)
	var lab := _tag_label(44, Color(1, 0.95, 0.8))  # stack count, bottom right
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lab.position = Vector3(cell.x * 0.45, 0.004, cell.y * 0.4)
	root.add_child(lab)
	var tag := _tag_label(34, Color(1.0, 0.8, 0.3))  # equipped slot, top left
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tag.position = Vector3(-cell.x * 0.47, 0.004, -cell.y * 0.4)
	root.add_child(tag)
	return {"root": root, "model": model, "base": base, "lift": 0.0, "appear": _appear_time(base), "scale": s, "id": id,
		"label": lab, "tag": tag, "gear": {}, "count": 1, "pile": []}


# A flat label on the mat that always draws over the models (they used to hide "[Head]" and the stack counts).
func _tag_label(px: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.font_size = px
	l.pixel_size = 0.0017
	l.outline_size = 10
	l.rotation.x = -PI * 0.5
	l.modulate = col
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_render_priority = 9
	return l


# A stack of n shows up to 3 copies of the model, nudged apart.
func _pile(nd: Dictionary, n: int) -> void:
	var want := mini(n, 3) - 1
	var pile: Array = nd.pile
	while pile.size() < want:
		var c := ItemModel.build(str(nd.id), str(ItemDB.get_item(str(nd.id)).get("category", "junk")))
		c.scale = Vector3.ONE * float(nd.scale)
		var k := pile.size() + 1
		c.position = Vector3(k * 0.018, 0.0, -k * 0.022)
		c.rotation.y = k * 0.35
		(nd.root as Node3D).add_child(c)
		pile.append(c)
	while pile.size() > want:
		(pile.pop_back() as Node).queue_free()


# --- every frame ------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if not _closing:
		_build_some()
	var mw := float(_d.mat.w)
	var k := 0.0
	if _closing:
		k = 1.0 - clampf((_t - 0.12) / CLOSE_S, 0.0, 1.0)
		if _t > CLOSE_S + 0.15:
			_finish_close()
			return
	else:
		k = clampf(_t / OPEN_S, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 3.0)
	_mat_root.scale = Vector3(maxf(e, 0.001), 1, 1)
	_roll.position = Vector3(-mw * 0.5 + mw * e, 0.06 * (1.0 - e) + 0.03, 0)
	_roll.scale = Vector3.ONE * (0.4 + 1.2 * (1.0 - e))
	_roll.visible = e < 0.995
	_dim.color.a = 0.5 * e
	_header.modulate.a = e
	for key: String in _nodes:
		var nd: Dictionary = _nodes[key]
		var root: Node3D = nd.root
		var drop := 0.0
		var vis := true
		if _closing:
			var s := clampf(1.0 - _t / 0.15, 0.0, 1.0)
			root.scale = Vector3.ONE * maxf(s, 0.001)
			vis = s > 0.0
		else:
			var a := clampf((_t - float(nd.appear)) / 0.22, 0.0, 1.0)
			vis = _t >= float(nd.appear)
			drop = (1.0 - a) * 0.28 - sin(a * PI) * 0.02 * (1.0 - a)
			root.scale = Vector3.ONE * lerpf(0.6, 1.0, minf(a * 1.5, 1.0))
		root.visible = vis
		var target := (0.09 if key == _hover else 0.0) + (0.06 if key == _sel else 0.0)
		nd.lift = lerpf(float(nd.lift), target, minf(delta * 12.0, 1.0))
		root.position = (nd.base as Vector3) + Vector3(0, float(nd.lift) + drop, 0)
		var model: Node3D = nd.model
		if key == _hover or key == _sel:
			model.rotation.y += delta * (1.6 if key == _hover else 0.8)
			model.rotation.z = lerpf(model.rotation.z, 0.25, minf(delta * 8.0, 1.0))
		else:
			model.rotation.y = lerp_angle(model.rotation.y, 0.0, minf(delta * 6.0, 1.0))
			model.rotation.z = lerpf(model.rotation.z, 0.0, minf(delta * 8.0, 1.0))
	if _tooltip.visible:
		var mp := get_viewport().get_mouse_position()
		_tooltip.position = (mp + Vector2(18, 18)).min(get_viewport_rect().size - _tooltip.size - Vector2(8, 8))


# --- mouse --------------------------------------------------------------------------------------------------------------

func _on_gui_input(event: InputEvent) -> void:
	if _closing:
		return
	if event is InputEventMouseMotion:
		_set_hover(_pick((event as InputEventMouseMotion).position))
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var mb := event as InputEventMouseButton
		var key := _pick(mb.position)
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_sel = key
			_show_actions()
			if mb.double_click and key != "":
				_default_action(key)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and key != "":
			_sel = key
			_default_action(key)


func _pick(pos: Vector2) -> String:
	var scale_v := Vector2(_vp.size) / _container.size if _container.size.x > 0.0 else Vector2.ONE
	var p := pos * scale_v
	var from := _cam.project_ray_origin(p)
	var q := PhysicsRayQueryParameters3D.create(from, from + _cam.project_ray_normal(p) * 20.0)
	var hit := _vp.find_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not (hit.collider as Object).has_meta("key"):
		return ""
	return str((hit.collider as Object).get_meta("key"))


func _set_hover(key: String) -> void:
	_hover = key
	if key == "" or not _nodes.has(key):
		_tooltip.hide()
		return
	var nd: Dictionary = _nodes[key]
	var id := str(nd.id)
	var def := ItemDB.get_item(id)
	var g: Dictionary = nd.gear
	var lines: Array[String] = []
	if g.is_empty():
		lines.append(str(def.name) + ("  x%d" % int(nd.count) if int(nd.count) > 1 else ""))
		lines.append("Weight %.1f   Value %d" % [CarryRules.item_weight(def) * int(nd.count), roundi(float(def.value) * int(nd.count))])
		if not SurvivalRules.use_def(def).is_empty():
			lines.append("Right click: use")
		_tip_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	else:
		lines.append(GearRules.display_name(g))
		lines.append(_describe(g))
		lines.append("Weight %.1f   Value %d" % [GearRules.weight(g), roundi(float(def.value))])
		_tip_label.add_theme_color_override("font_color", GearRules.rarity_color(str(g.rarity)))
	_tip_label.text = "\n".join(lines)
	_tooltip.reset_size()
	_tooltip.show()


# --- actions ---------------------------------------------------------------------------------------------------------------

func _show_actions() -> void:
	for c in _act_box.get_children():
		c.queue_free()
	if _sel == "" or not _nodes.has(_sel) or _closing:
		_actions.hide()
		return
	var nd: Dictionary = _nodes[_sel]
	var g: Dictionary = nd.gear
	var id := str(nd.id)
	if g.is_empty():
		_act_title.text = str(ItemDB.get_item(id).name) + ("  x%d" % int(nd.count) if int(nd.count) > 1 else "")
		if not SurvivalRules.use_def(ItemDB.get_item(id)).is_empty():
			_btn("Use", _on_use)
		_btn("Drop", _on_drop.bind(1))
		if int(nd.count) > 1:
			_btn("Drop all", _on_drop.bind(int(nd.count)))
	else:
		_act_title.text = GearRules.display_name(g)
		var slot := _equipped_slot(int(g.uid))
		var kind := GearRules.kind_of(str(g.id))
		if kind == "gun":
			if slot != "gun1":
				_btn("Slot 1", _on_equip.bind("gun1"))
			if slot != "gun2":
				_btn("Slot 2", _on_equip.bind("gun2"))
		elif slot == "":
			_btn("Equip", _on_equip.bind(""))
		if slot != "":
			_btn("Unequip", _on_unequip)
		_btn("Drop", _on_drop.bind(1))
	_actions.show()


func _btn(text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(cb)
	_act_box.add_child(b)


func _default_action(key: String) -> void:
	if not _nodes.has(key):
		return
	var nd: Dictionary = _nodes[key]
	var g: Dictionary = nd.gear
	if g.is_empty():
		if not SurvivalRules.use_def(ItemDB.get_item(str(nd.id))).is_empty():
			_on_use()
		return
	var slot := _equipped_slot(int(g.uid))
	if slot != "":
		_on_unequip()
	elif GearRules.kind_of(str(g.id)) == "gun":
		_on_equip("gun1" if _player.inventory.equipped("gun1").is_empty() else ("gun2" if _player.inventory.equipped("gun2").is_empty() else "gun1"))
	else:
		_on_equip("")


func _equipped_slot(uid: int) -> String:
	var equip: Dictionary = _player.inventory.model.equip
	for slot: String in equip:
		if int(equip[slot]) == uid:
			return slot
	return ""


func _on_use() -> void:
	if _sel.begins_with("i:") and is_instance_valid(_player):
		_player.item_use.request(_sel.trim_prefix("i:"))
		close()


func _on_equip(slot: String) -> void:
	if not _nodes.has(_sel):
		return
	var g: Dictionary = _nodes[_sel].gear
	if g.is_empty():
		return
	if slot == "":
		var slots := GearRules.slots_for(str(g.id))
		if slots.is_empty():
			return
		slot = slots[0]
	_player.inventory.request_equip.rpc_id(1, int(g.uid), slot)


func _on_unequip() -> void:
	if not _nodes.has(_sel):
		return
	var g: Dictionary = _nodes[_sel].gear
	var slot := _equipped_slot(int(g.get("uid", 0))) if not g.is_empty() else ""
	if slot != "":
		_player.inventory.request_unequip.rpc_id(1, slot)


func _on_drop(n: int) -> void:
	var drops := get_tree().get_first_node_in_group("world_drops")
	if _sel == "" or drops == null:
		return
	if _sel.begins_with("g:"):
		drops.request_drop_gear.rpc_id(1, int(_sel.trim_prefix("g:")))
	else:
		drops.request_drop.rpc_id(1, _sel.trim_prefix("i:"), n)


func _update_header() -> void:
	var inv: InventoryHolder = _player.inventory
	var t := CarryRules.load_tuning()
	var cap := float(t.carry_capacity)
	var pieces := []
	for s: String in GearRules.ARMOR_SLOTS:
		var g: Dictionary = inv.equipped(s)
		if not g.is_empty():
			pieces.append(g)
	_header.text = "Caps %d      Carry %.1f / %.0f      Armor %d%%" % [inv.count("bottle_cap"), inv.weight, cap,
		roundi(GearRules.total_resist(pieces) * 100.0)]
	if inv.weight >= cap * float(t.stuck_ratio):
		_header.text += "      TOO HEAVY - barely moving"
		_header.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
	elif inv.weight > cap:
		_header.text += "      OVERWEIGHT - slowed, no sprint"
		_header.add_theme_color_override("font_color", Color(1.0, 0.7, 0.3))
	else:
		_header.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))


# One line about a gear instance.
static func _describe(g: Dictionary) -> String:
	var parts: Array[String] = []
	var id := str(g.id)
	if GearRules.is_armor(id):
		parts.append("Blocks %d%% of damage" % roundi(GearRules.armor_dr(g) * 100.0))
	else:
		var w := GearRules.weapon_stats(g)
		var kind := str(w.get("kind", ""))
		if kind == "gun":
			var pellets := int(w.get("pellets", 1.0))
			parts.append("Damage %d%s" % [roundi(float(w.damage)), (" x%d" % pellets) if pellets > 1 else ""])
			if w.has("charge"):  # D-219
				parts.append(str(w.get("card", "")))
				parts.append("Charge %.1f s, reload %.1f s" % [float(w.charge.seconds), float(w.reload_time)])
				parts.append("Loads: 1 %s a shot" % ItemDB.get_item(str(w.ammo_item)).get("name", w.ammo_item))
				return "   ".join(parts)
			parts.append("%.1f shots/s%s" % [1.0 / float(w.fire_interval), " auto" if bool(w.get("auto", false)) else ""])
			parts.append("Mag %d (%s)" % [int(w.mag_size), ItemDB.get_item(str(w.ammo_item)).get("name", w.ammo_item)])
		elif kind == "thrown":
			parts.append("Damage %d, comes back" % roundi(float(w.damage)))
		else:
			parts.append("Damage %d, %.1f swings/s" % [roundi(float(w.damage)), 1.0 / float(w.swing_interval)])
	parts.append("Condition %d%%" % roundi(float(g.cond) * 100.0))
	var mods: Array[String] = []
	for m: String in g.get("mods", []):
		mods.append(str(ItemDB.get_item(m).get("name", m)))
	if not mods.is_empty():
		parts.append("Mods: " + ", ".join(mods))
	return "   ".join(parts)
