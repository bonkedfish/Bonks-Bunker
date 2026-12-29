# ClubManners - D-227 the guest pass of the Kearney Country Club. A node of the clubhouse's scene (plan key "nodes"), on every peer. Once the party carries Harriet's pass (quest flag
# sq_club_pass) the members, the committee and the caddies (enemies with "manners": "kcc") leave players alone outside and in the rooms open to guests, as long as nobody forgets
# himself: a member hurt, or a guest seen upstairs, in the cellar, the kitchen or the ballroom, and it is over for everybody until all players have been gone for forget_s.
# Zombie asks polite(body, player) when it looks around, on whichever PC runs the body. Host decides; _state goes to everybody and to whoever joins.
# Numbers: data/tuning/club_manners.json. Depends on: LairDirector (group "lair_director"), QuestDirector (group "quests"), NetState.
class_name ClubManners
extends Node3D

const TUNING := "res://data/tuning/club_manners.json"
const CHECK_S := 0.5

var t: Dictionary
var broken := false              # every peer
var _pass := false
var _check := 0.0
var _gone := 0.0
var _quests: Node
var _lairs: Node


func _ready() -> void:
	add_to_group("club_manners")
	t = DataLoader.load_json(TUNING)
	if t.is_empty():
		set_physics_process(false)
		return
	NetState.on_join(self, func(id: int) -> void:
		if multiplayer.is_server():
			_state.rpc_id(id, broken))


@rpc("authority", "call_local", "reliable")
func _state(now: bool) -> void:
	broken = now


# Would this body let that player be?
func polite(p: Node3D) -> bool:
	return _pass and not broken and "peer_id" in p


# A room no guest has any business in (house frame)?
static func forbidden(q: Vector3, t: Dictionary) -> bool:
	for r: Array in t.private:
		if q.x > r[0] and q.x < r[3] and q.y > r[1] and q.y < r[4] and q.z > r[2] and q.z < r[5]:
			return true
	return false


func _physics_process(delta: float) -> void:
	_check -= delta
	if _check > 0.0:
		return
	_check = CHECK_S
	if _quests == null:
		_quests = get_tree().get_first_node_in_group("quests")
		_lairs = get_tree().get_first_node_in_group("lair_director")
		return
	_pass = QuestRules.flag_met(_quests.flags, str(t.flag))
	if not (_pass and multiplayer.has_multiplayer_peer() and multiplayer.is_server()):
		return
	var near := false
	var why := ""
	var strays := PackedVector3Array()   # guests where no guest belongs
	var home := global_transform.affine_inverse()
	for p: Node3D in get_tree().get_nodes_in_group("players"):
		if int(p.get("peer_id")) <= 0 or p.health.is_dead():
			continue
		var q := home * p.global_position
		near = near or Vector2(q.x, q.z).length() < float(t.near_m)
		if forbidden(q, t):
			strays.append(p.global_position)
	if broken:
		_gone = 0.0 if near else _gone + CHECK_S
		if _gone >= float(t.forget_s):
			_gone = 0.0
			_state.rpc(false)
		return
	if not near or _lairs == null:
		return
	var teller: Node = null
	for z: Node in _lairs.get_children():
		if "net_enemy" in z and z.net_active and str(z.def.get("manners", "")) == "kcc":
			if z.health.is_dead() or z.health.current < z.health.max_health - 0.5:
				why = "hurt"
				continue
			teller = z if teller == null else teller
			for s in strays:   # seen there: on the same storey and not far
				if why == "" and absf(s.y - z.global_position.y) < 2.0 and s.distance_to(z.global_position) < float(t.seen_m):
					why = "private"
					teller = z
	if why != "":
		_state.rpc(true)
		if teller:
			teller._bark(why)
