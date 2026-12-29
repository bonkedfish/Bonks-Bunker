# PlaceDoor - D-224 a door that really opens and shuts (motel rooms, the armoury, the pharmacy cage, the projection room, the morgue ...). The node stands at the hinge, the leaf runs along
# its +X; E on it (group "sport_spots") asks the host, who checks range and the key, and every peer swings it. key_item "" = never locked; a door once unlocked stays so for
# everybody (PlaceDoors saves it). Zombies and companions: the map's paths go through every doorway, the shut leaf holds them until somebody opens it.
# Its collider is only made in the game (group "landmark_loader"), so the cell builder's navmesh leaves the way open. Placed by tools/landmarks/places.
# Depends on: GymLook (materials, small meshes), SignMaker (fonts), NetState (joining players), Sfx, group "place_doors" (PlaceDoors), ItemDB names, HUD (toasts).
class_name PlaceDoor
extends StaticBody3D

const LAYER := 9          # world + interactables
const REACH := 3.6
const SWING_S := 0.7

@export var door_id := ""
@export var display_name := "Door"
@export var key_item := ""
@export var width := 0.95
@export var height := 2.15
@export var look := "motel"     # motel | steel | cage | wood | cell | cooler
@export var color := Color(0.4, 0.3, 0.22)
@export var number := ""
@export var swing_deg := -96.0

static var solid_always := false  # tests
static var _meshes := {}

var open := false
var unlocked := false
var _shut_yaw := 0.0
var _shape: CollisionShape3D


func _ready() -> void:
	add_to_group("place_doors")
	add_to_group("no_merge")
	add_to_group("sport_spots")
	set_meta("target", self)
	set_meta("index", 0)
	unlocked = key_item == ""
	_shut_yaw = rotation.y
	collision_layer = LAYER
	collision_mask = 0
	_draw()
	if solid_always or get_tree().get_first_node_in_group("landmark_loader"):
		_shape = CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(width, height, 0.06)
		_shape.shape = b
		_shape.position = Vector3(width * 0.5, height * 0.5, 0)
		add_child(_shape)
	_label()
	NetState.on_join(self, func(peer: int) -> void:
		if open or (unlocked and key_item != ""):
			_set_state.rpc_id(peer, open, unlocked, true), true)


# E, from any player (index unused): only the host acts.
@rpc("any_peer", "call_local", "reliable")
func request_use(_index: int) -> void:
	if not multiplayer.is_server():
		return
	var peer := multiplayer.get_remote_sender_id()
	peer = peer if peer != 0 else 1
	var who: Node3D = null
	for p in get_tree().get_nodes_in_group("players"):
		if int(p.get("peer_id")) == peer:
			who = p
	if who == null or who.health.is_dead() or who.global_position.distance_to(to_global(Vector3(width * 0.5, 0.9, 0))) > REACH:
		return
	if not unlocked:
		if who.inventory.count(key_item) < 1:
			_say.rpc_id(peer, "Locked. It wants the %s." % _key_name())
			return
		_set_state.rpc(true, true, false)
		return
	_set_state.rpc(not open, unlocked, false)


@rpc("authority", "call_local", "reliable")
func _set_state(now_open: bool, now_unlocked: bool, at_once: bool) -> void:
	var turned := now_open != open
	open = now_open
	unlocked = now_unlocked
	_label()
	if not turned:
		return
	var goal := _shut_yaw + (deg_to_rad(swing_deg) if open else 0.0)
	if at_once or not is_inside_tree():
		rotation.y = goal
		return
	Sfx.play_at("revolver_open" if look in ["steel", "cage", "cell", "cooler"] else "prop_thud", global_position + Vector3.UP, 0.5 if open else 0.7, -6.0)
	var t := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK if open else Tween.TRANS_CUBIC)
	t.tween_property(self, "rotation:y", goal, SWING_S)
	if not open:
		t.tween_callback(func() -> void: Sfx.play_at("door_slam", global_position + Vector3.UP, 1.1, -10.0))


@rpc("authority", "call_local", "reliable")
func _say(text: String) -> void:
	Sfx.play_at("pistol_9mm_dry", global_position + Vector3.UP, 0.6, -6.0)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.show_toast(text, 3.0)


# Host, from the save: 0 shut, 1 open, 2 unlocked and shut.
func host_restore(state: int) -> void:
	_set_state.rpc(state == 1, true, true)


func _key_name() -> String:
	return str(ItemDB.get_item(key_item).get("name", key_item)) if key_item != "" else ""


func _label() -> void:
	set_meta("display_name", "%s %s" % [("Shut" if open else ("Open" if unlocked else "Unlock")), display_name])


func _draw() -> void:
	var key := [look, color, width, height]
	if not _meshes.has(key):
		_meshes[key] = _leaf()
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.visibility_range_end = 70.0
	add_child(mi)
	if number != "":
		for s: float in [1.0, -1.0]:
			var l := Label3D.new()
			l.text = number
			l.font = SignMaker.font("oswald")
			l.font_size = 48
			l.pixel_size = 0.0026
			l.outline_size = 0
			l.shaded = true
			l.double_sided = false
			l.modulate = Color(0.86, 0.80, 0.62)
			l.position = Vector3(width * 0.5, 1.62, 0.031 * s)
			l.rotation.y = 0.0 if s > 0.0 else PI
			l.visibility_range_end = 25.0
			add_child(l)


func _leaf() -> ArrayMesh:
	var p := GymLook.Parts.new()
	var w := width
	var h := height
	var steel := GymLook.mat("w_metal", Color(0.62, 0.62, 0.60), 1.0, 0.5, 0.6, true)
	var dark := GymLook.mat("", Color(0.06, 0.06, 0.065), 1.0, 0.5, 0.3)
	match look:
		"cage", "cell":
			var step := 0.13 if look == "cell" else 0.075
			var bar := GymLook.mat("w_metal", Color(0.30, 0.31, 0.32) if look == "cell" else Color(0.5, 0.5, 0.48), 0.8, 0.6, 0.5, true)
			var n := int(w / step)
			for i in n + 1:
				var x := w * i / n
				p.tube(Vector3(x, 0.02, 0), Vector3(x, h, 0), 0.013 if look == "cell" else 0.004, bar, 8 if look == "cell" else 4)
			for y: float in [0.06, h * 0.45, h * 0.52, h - 0.04]:
				p.box(Vector3(w * 0.5, y, 0), Vector3(w, 0.06, 0.03), bar)
			if look == "cage":
				for i in int(h / step):
					p.tube(Vector3(0, i * step, 0), Vector3(w, i * step, 0), 0.004, bar, 4)
			p.box(Vector3(w - 0.12, h * 0.485, 0), Vector3(0.2, 0.2, 0.07), steel)
			p.box(Vector3(w - 0.12, h * 0.47, 0.037), Vector3(0.02, 0.05, 0.004), dark)
		"cooler":
			p.box(Vector3(w * 0.5, h * 0.5, 0), Vector3(w, h - 0.02, 0.10), GymLook.mat("w_metal", Color(0.72, 0.73, 0.72), 1.2, 0.6, 0.4, true))
			p.box(Vector3(w * 0.5, h * 0.2, 0.052), Vector3(w * 0.92, h * 0.34, 0.006), steel)
			p.tube(Vector3(w - 0.1, 0.9, 0.11), Vector3(w - 0.1, 1.25, 0.11), 0.016, steel)
			p.box(Vector3(w - 0.1, 1.07, 0.08), Vector3(0.05, 0.42, 0.05), steel)
		_:
			var skin := GymLook.mat("w_wood" if look in ["motel", "wood"] else "w_metal", color * 1.9, 1.1, 0.85, 0.0, true)
			var edge := GymLook.mat("w_wood" if look in ["motel", "wood"] else "w_metal", color * 1.4, 1.1, 0.9, 0.0, true)
			p.box(Vector3(w * 0.5, h * 0.5, 0), Vector3(w, h - 0.02, 0.044), skin)
			if look in ["motel", "wood"]:
				for s: float in [1.0, -1.0]:
					for q: Array in [[0.30, 0.52], [1.10, 0.86]]:   # raised panels
						for x: float in [0.28, 0.72]:
							p.box(Vector3(w * x, q[0] + float(q[1]) * 0.5, 0.024 * s), Vector3(w * 0.34, float(q[1]) * 0.9, 0.012), edge)
			else:
				for s: float in [1.0, -1.0]:
					p.box(Vector3(w * 0.5, 0.16, 0.024 * s), Vector3(w * 0.94, 0.26, 0.006), steel)
				p.box(Vector3(w * 0.72, 1.55, 0), Vector3(0.18, 0.5, 0.05), dark)
			for s: float in [1.0, -1.0]:
				p.box(Vector3(w - 0.08, 0.98, 0.026 * s), Vector3(0.05, 0.22, 0.008), steel)
				p.tube(Vector3(w - 0.08, 0.98, 0.03 * s), Vector3(w - 0.08, 0.98, 0.07 * s), 0.011, steel)
				p.tube(Vector3(w - 0.08, 0.98, 0.065 * s), Vector3(w - 0.20, 0.98, 0.065 * s), 0.010, steel)
			for y: float in [0.25, h * 0.5, h - 0.25]:
				p.tube(Vector3(0, y - 0.05, 0.026), Vector3(0, y + 0.05, 0.026), 0.012, steel)
	return p.mesh()
