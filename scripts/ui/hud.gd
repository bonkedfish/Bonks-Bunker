# HUD — D-156 bottle caps on change (bottom right, with a clink); reload progress bar under the ammo line (D-122); crosshair, health + food/water (D-046) + active effects with seconds left (D-052), weapon/ammo, hit marker, and a status line (downed / bleed-out /
# revive / respawning, "Hold E to revive" near a downed teammate, or "Using Bandage 40%") for the local player.
# Polls the local player's replicated state each frame but only rebuilds text when a value changes.
# Also shows short notes from the host ("Game saved", quest news) via show_toast() (queued, one at a time), the
# tracked quest's current objective + distance (top right, D-054) and a boss bar for the nearest live boss.
# Health / food / water / Meepo / effects are icon chips in StatusBar (D-066); the Minimap sits top left (D-067).
# D-221 every text here stands on a CaptionBox as big as the text.
# Group: "hud". Depends on: Player (groups "local_player", "players"), WeaponHolder, LifeState, StatusBar, Minimap, CaptionBox.
extends Control

const HIT_MARKER_TIME := 0.15
const StatusBar := preload("res://scripts/ui/status_bar.gd")
const Minimap := preload("res://scripts/ui/minimap.gd")

@onready var health_label: Label = $Health
@onready var ammo_label: Label = $Ammo
@onready var hit_marker: Label = $HitMarker
@onready var death_label: Label = $Death

var _hit_timer := 0.0
var _last_health := -1.0
var _last_load := -1
var _last_effects: Dictionary = {}
var _last_meepo := Vector2i(-2, -2)
var _last_needs := Vector2i(-1, -1)
var _last_ammo := Vector4i(-1, -1, -1, -1)
var _last_weapon := ""
var _ident_left := 0.0      # D-221 the weapon's name and condition are read 4x a second (and on every ammo / slot change)
var _last_status := Vector4i(-1, -1, -1, -1)
var _revive_target: Node = null
var _scan_timer := 0.0
var _toast: Label
var _toast_left := 0.0
var _toast_queue: Array = []
var _tracker: Label
var _map: Control
var _in_match := false  # D-226 a futsal match has its own picture: no map, no quest, no ammo line
var _tracker_timer := 0.0
var _boss: Label
var _quests: Node
var _book: Node
var status: Control
var _reload_bg: ColorRect    # reload progress under the ammo line (D-122)
var _reload_fill: ColorRect
var _caps: Label             # D-156 bottle caps, shown for a few seconds when the count changes
var _caps_left := 0.0
var _last_caps := -1


func _ready() -> void:
	add_to_group("hud")
	add_to_group("bottom_prompts")  # D-211 captions move above it
	hit_marker.hide()
	CaptionBox.fit(death_label, 0, false, Vector2i(16, 4))
	CaptionBox.fit(ammo_label, -1, true)
	death_label.hide()
	health_label.hide()
	status = StatusBar.new()
	status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	status.offset_left = 16.0
	status.offset_top = -96.0
	status.offset_right = 1200.0
	status.offset_bottom = -14.0
	add_child(status)
	_map = Minimap.new()
	add_child(_map)
	_reload_bg = ColorRect.new()
	_reload_bg.color = Color(0, 0, 0, 0.55)
	_reload_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reload_bg.visible = false
	ammo_label.add_child(_reload_bg)
	_reload_fill = ColorRect.new()
	_reload_fill.color = Color(1.0, 0.82, 0.35)
	_reload_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reload_bg.add_child(_reload_fill)
	_toast = Label.new()
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_top = 24.0
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 18)
	_toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_toast.add_theme_constant_override("outline_size", 6)
	CaptionBox.fit(_toast)
	_toast.hide()
	add_child(_toast)
	# Tracked quest (top right) and the boss bar (top centre, under the toast line).
	_tracker = _outlined_label(10)  # D-202: 40% smaller (was 16)
	_tracker.add_theme_constant_override("outline_size", 4)
	_tracker.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_tracker.offset_top = 30.0
	_tracker.offset_right = -16.0
	_tracker.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_tracker.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	CaptionBox.fit(_tracker, -1, false, Vector2i(8, 4))
	add_child(_tracker)
	_boss = _outlined_label(20)
	_boss.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss.offset_top = 56.0
	_boss.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_boss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
	CaptionBox.fit(_boss)
	_boss.hide()
	add_child(_boss)
	_caps = _outlined_label(18)
	_caps.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_caps.offset_right = -16.0
	_caps.offset_bottom = -50.0
	_caps.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_caps.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_caps.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	CaptionBox.fit(_caps, -1, true)
	_caps.hide()
	add_child(_caps)
	_quests = get_tree().get_first_node_in_group("quests")
	_book = get_tree().get_first_node_in_group("quest_book")


func _outlined_label(font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	return l


func show_toast(text: String, seconds: float) -> void:
	if _toast_left > 0.0:  # one at a time: the rest wait their turn
		_toast_queue.append([text, seconds])
		return
	_toast.text = text
	# never wider than the room between the minimap and the quest box: longer notes break into lines
	var most := get_viewport_rect().size.x * 0.42
	var wide := _toast.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 18).x > most
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
	_toast.custom_minimum_size.x = most if wide else 0.0
	_toast.offset_left = 0.0
	_toast.offset_right = 0.0
	_toast.reset_size()
	_toast.show()
	_toast_left = seconds


func show_hit_marker(killed: bool) -> void:
	hit_marker.modulate = Color(1.0, 0.25, 0.2) if killed else Color.WHITE
	hit_marker.show()
	_hit_timer = HIT_MARKER_TIME


func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toast.hide()
			if not _toast_queue.is_empty():
				var next: Array = _toast_queue.pop_front()
				show_toast(str(next[0]), float(next[1]))
	if _hit_timer > 0.0:
		_hit_timer -= delta
		if _hit_timer <= 0.0:
			hit_marker.hide()

	var player := get_tree().get_first_node_in_group("local_player")
	if player == null or player.cutscene:  # no player yet, or the ace replay (D-076) has the screen
		if visible:
			hide()
		return
	if not visible:
		show()

	var hp: float = player.health.current
	var load_state := _load_state(player.inventory.weight)
	var needs := Vector2i(ceili(player.needs.net_hunger), ceili(player.needs.net_thirst))
	var fx: Dictionary = player.effects.net_effects
	var mp := Vector2i(roundi(player.meepo.net_battery), int(player.meepo.net_riding)) if player.meepo.has_board() else Vector2i(-1, -1)
	if hp != _last_health or load_state != _last_load or needs != _last_needs or fx != _last_effects or mp != _last_meepo:
		_last_meepo = mp
		_last_health = hp
		_last_load = load_state
		_last_needs = needs
		_last_effects = fx
		var warn: String = ("HUNGRY/THIRSTY - no sprint   " if player.needs.is_low() else "") + ["", "OVERWEIGHT", "TOO HEAVY"][load_state]
		status.set_state(hp, needs.x, needs.y, mp, fx, warn.strip_edges())

	_tracker_timer -= delta
	if _tracker_timer <= 0.0:
		_tracker_timer = 0.25
		_in_match = FutsalMatch.of(player) != null
		_map.away = _in_match
		_update_tracker(player)
	_scan_timer -= delta
	if _scan_timer <= 0.0:
		_scan_timer = 0.1  # rescan for a downed teammate 10x/sec, not every frame
		_revive_target = _nearest_downed_teammate(player)
	_update_status(player)
	_update_caps(player, delta)

	var w: WeaponHolder = player.weapons
	var slot: int = player.selected_slot
	var state := Vector4i(slot, w.net_mag, w.net_reserve, int(w.net_reloading) + 2 * w.net_slot)
	var weapon := w.weapon_in_slot(slot)
	_ident_left -= delta
	var ident := _last_weapon
	if _ident_left <= 0.0 or state != _last_ammo:
		_ident_left = 0.25
		ident = "%s|%s" % [weapon.get("name", ""), weapon.get("cond", 1.0)]
	if state != _last_ammo or ident != _last_weapon:
		_last_ammo = state
		_last_weapon = ident
		var text := str(weapon.get("name", ""))
		if weapon.has("cond"):  # rolled gear (D-087): condition, name in its rarity colour
			text += "  %d%%" % roundi(float(weapon.cond) * 100.0)
		ammo_label.modulate = GearRules.rarity_color(str(weapon.get("rarity", "standard")))
		if weapon.get("kind", "") == "gun" and w.net_slot == slot:
			text += "   %d / %d" % [w.net_mag, w.net_reserve]
			if w.net_reloading:
				text += "   RELOADING"
		ammo_label.text = text
	var line_on: bool = ammo_label.text != "" and not player.house_rules() and not _in_match  # D-221 weapons away: no ammo line
	if ammo_label.visible != line_on:
		ammo_label.visible = line_on
	var rp: float = w.reload_progress() if w.net_slot == slot else -1.0
	if rp < 0.0 and w.charge_share() > 0.0:  # D-219 the same bar fills while a railgun charges
		rp = w.charge_share()
	if _reload_bg.visible != (rp >= 0.0):
		_reload_bg.visible = rp >= 0.0
	if rp >= 0.0:
		_reload_bg.position = Vector2(0.0, ammo_label.size.y + 2.0)
		_reload_bg.size = Vector2(ammo_label.size.x, 5.0)
		_reload_fill.size = Vector2(ammo_label.size.x * rp, 5.0)


# D-156 bottle caps: when the local player's count changes, "+N caps  (total)" for a few seconds, and a clink
# when it went up. Not shown for the first reading (loading in).
func _update_caps(player: Node, delta: float) -> void:
	var caps: int = player.inventory.count("bottle_cap")
	if caps != _last_caps:
		if _last_caps >= 0:
			var d := caps - _last_caps
			_caps.text = "%s%d caps   (%d)" % ["+" if d > 0 else "", d, caps]
			_caps.show()
			_caps_left = 3.0
			if d > 0:
				Sfx.play_local("cap_pickup")
		_last_caps = caps
	if _caps_left > 0.0:
		_caps_left -= delta
		if _caps_left <= 0.0:
			_caps.hide()


# Status line (the "Death" label): downed / bleed-out / being revived, dead, or reviving a teammate.
func _update_status(player: Node) -> void:
	var life: LifeState = player.life
	var kind := 0  # 0 none, 1 downed, 2 dead, 3 revive hint, 4 reviving, 5 search prompt, 6 talk prompt, 7 using,
	# 8 take a dropped item, 9 use the workbench, 10 disc golf course box (a: 0 start, 1 join, 2 playing),
	# 11 Drop Zone spot (a = its instance id), 12 a ladder, 13 at the top of one (D-219)
	var a := 0
	var b := 0
	if life.net_state == LifeState.DOWNED:
		kind = 1
		a = ceili(life.net_bleed_left)
		b = roundi(life.net_revive_progress * 100.0)
	elif life.net_state == LifeState.DEAD:
		kind = 2
	elif player.item_use.net_use_item != "":
		kind = 7
		a = player.item_use.net_use_item.hash()
		b = roundi(player.item_use.net_use_progress * 100.0)
	elif is_instance_valid(_revive_target) and _revive_target.life.is_downed():
		b = roundi(_revive_target.life.net_revive_progress * 100.0)
		kind = 4 if b > 0 else 3
	elif player.looked_container != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		kind = 5
		a = player.looked_container.get_index()
		b = 1 if player.looked_container.net_remaining == 0 else 0
	elif player.looked_talkable != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		kind = 6
		a = 1 if player.looked_talkable.is_in_group("bonk") else 2
	elif player.looked_pickup > 0 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		kind = 8
		a = player.looked_pickup
	elif player.looked_workbench != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		kind = 9
	elif player.looked_course_box != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		kind = 10
		var dg := get_tree().get_first_node_in_group("disc_golf")
		var e: Dictionary = dg.my_entry() if dg else {}
		a = 0 if dg == null or not dg.round_active else (2 if not e.is_empty() and not e.done and not e.left else 1)
	elif player.looked_sport_spot != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		kind = 11
		a = player.looked_sport_spot.get_instance_id()
	elif player.climb.active() and player.climb.at_top():  # D-219 ladders
		kind = 13
	elif player.looked_ladder != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		kind = 12
	var line_state := Vector4i(kind, a, b, 0)
	if line_state == _last_status:
		return
	_last_status = line_state
	death_label.visible = kind != 0
	match kind:
		1:
			death_label.text = "DOWNED - bleeding out %ds" % a
			if b > 0:
				death_label.text += "\nBeing revived %d%%" % b
		2:
			death_label.text = "You bled out - respawning..."
		3:
			death_label.text = "Hold E to revive"
		4:
			death_label.text = "Reviving %d%%" % b
		5:
			death_label.text = "E  Search %s%s" % [player.looked_container.display_name, "  (empty)" if b == 1 else ""]
		6:
			death_label.text = "E  Talk to %s" % player.looked_talkable.display_name
		7:
			death_label.text = "Using %s  %d%%" % [ItemDB.get_item(player.item_use.net_use_item).get("name", "?"), b]
		8:
			var drops := get_tree().get_first_node_in_group("world_drops")
			death_label.text = "E  Take %s" % (drops.display_name(a) if drops else "")
		9:
			death_label.text = "E  Use %s" % player.looked_workbench.display_name
		10:
			var course := str(player.looked_course_box.get_meta("display_name", "disc golf"))
			death_label.text = ["E  Start a round at %s" % course, "E  Join the round (from hole 1)", "Round in progress - Q for the scorecard"][a]
		11:
			death_label.text = "E  %s" % str(player.looked_sport_spot.get_meta("display_name", ""))
		12:
			death_label.text = "E  Climb the ladder"
		13:
			death_label.text = "E  Step off     Space  Let go"


# 0 fine, 1 overweight (slowed, no sprint), 2 stuck.
func _load_state(weight: float) -> int:
	var t := CarryRules.load_tuning()
	var cap := float(t.get("carry_capacity", 60.0))
	if weight >= cap * float(t.get("stuck_ratio", 1.25)):
		return 2
	return 1 if weight > cap else 0


func _nearest_downed_teammate(player: Node) -> Node:
	var range_sq: float = pow(CombatRules.load_tuning().get("revive_range", 2.0), 2)
	var best: Node = null
	for p in get_tree().get_nodes_in_group("players"):
		if p == player or not p.life.is_downed():
			continue
		var d: float = player.global_position.distance_squared_to(p.global_position)
		if d <= range_sq:
			best = p
			range_sq = d
	return best


# Tracked quests (up to 3, D-064): name, current objective (with count) and distance to its marker; plus the boss bar.
func _update_tracker(player: Node) -> void:
	var text := ""
	if _book == null:
		_book = get_tree().get_first_node_in_group("quest_book")
	if _quests == null:
		_quests = get_tree().get_first_node_in_group("quests")
	if _quests and _book:
		var ids: Array[String] = _book.tracked_quests()
		for id: String in ids.slice(0, 3):
			var q: Dictionary = QuestRules.defs()[id]
			var i := QuestRules.current(q, _quests.flags)
			if i >= 0:
				var o: Dictionary = q.objectives[i]
				text += ("\n\n" if text != "" else "") + "%s\n%s" % [q.name, o.text]
				if int(o.get("count", 1)) > 1:
					text += "  (%d / %d)" % [int(_quests.flags.get(str(o.flag), 0)), int(o.count)]
				var at: Vector3 = _quests.objective_position(o)
				if at != Vector3.INF:
					var d: float = player.global_position.distance_to(at)
					text += "\n%s" % ("%.1f km" % (d / 1000.0) if d >= 1000.0 else "%d m" % roundi(d))
	if text != _tracker.text:
		_tracker.text = text
	_tracker.visible = text != "" and not _in_match and not (_book and _book.visible)
	var boss: Node = null
	var best := 60.0
	for b in get_tree().get_nodes_in_group("bosses"):
		var d: float = b.global_position.distance_to(player.global_position)
		if d < best and not b.health.is_dead():
			best = d
			boss = b
	_boss.visible = boss != null and not (_book and _book.visible)
	if boss:
		var n := clampi(ceili(boss.health.current / boss.health.max_health * 30.0), 0, 30)
		_boss.text = "%s\n%s%s" % [str(boss.display_name).to_upper() + (" - " + str(boss.boss_line) if boss.boss_line != "" else ""), "|".repeat(n), ".".repeat(30 - n)]


# The "E  Search ..." / downed line under the crosshair.
func prompt_rects() -> Array[Rect2]:
	if not death_label.visible:
		return []
	var r := death_label.get_global_rect()
	return [Rect2(r.position, Vector2(r.size.x, death_label.get_minimum_size().y))]
