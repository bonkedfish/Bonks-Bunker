# FightRing - D-227 the fist-fight ladder in Kearney Combat: a node of that place's scene (plan key "nodes"), on every peer. At the desk (seats of CasinoTable, its HUD) a player puts caps on
# himself; friends may bet on him or on the other one; then he climbs into the ring, the gate shuts, a bell, and only fists count. Six fighters one after the other, then the belt.
# Host decides everything: caps, bets, who is in the ring, the bell, who won. The other fighter is an ordinary LairDirector body (marker "ringman_<n>", enemy with "duel": it only sees the
# challenger, Zombie._perceive asks sees()). The challenger is not killed: the last blow leaves him on 1 health (Health.down_once) and he has lost. Weapons stay away in the whole house (SafeZones
# "only_weapons"); the challenger gets his bare fists (Player / WeaponHolder ask fists()). _state goes to everybody and to whoever joins. Saved per player's character (group
# "fight_ladder", SaveDirector). Numbers, places, people: data/tuning/fight_ladder.json. Rules: FightLadderRules (pure).
# Depends on: CasinoTable, CasinoHud, LairDirector (group "lair_director"), SaveDirector (key_of), HUD, Sfx.
class_name FightRing
extends CasinoTable

enum Phase { IDLE, BETS, WALK, COUNT, FIGHT, OVER }

const CAP := "bottle_cap"
const PATH := "res://data/tuning/fight_ladder.json"

static var challenger := 0        # every peer: who may use his fists, and whom the other one sees
static var bell := false          # every peer: the fight is on

var t: Dictionary = DataLoader.load_json(PATH)
var phase := Phase.IDLE           # every peer, from _state
var rung := 0
var peer := 0
var who_name := ""
var stake := 0
var defending := false
var left := 0.0                   # seconds of this phase
var cards := {}                   # host: save key -> card
var _mine := {"best": 0, "won": 0, "lost": 0, "belt": false}   # my own card, told by the host
var _bets := {}                   # host: peer -> [on the challenger?, caps]
var _my_bet := []
var _marker: Marker3D
var _serial := 0
var _gate: CollisionShape3D
var _lairs: Node
var _downed := false


func _ready() -> void:
	super()
	add_to_group("fight_ladder")
	var body := StaticBody3D.new()
	body.name = "Gate"
	_gate = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.7, 1.4, 0.08)
	_gate.shape = b
	_gate.disabled = true
	body.add_child(_gate)
	body.position = Vector3(float(t.ring.at[0]), float(t.ring.floor_y) + 0.7, float(t.ring.gate_z))
	add_child(body)
	tree_exiting.connect(func() -> void:
		challenger = 0
		bell = false)


# Every peer: may this player hit with his bare hands although weapons are away here?
static func fists(id: int) -> bool:
	return id != 0 and id == challenger


# What a body with "duel" may go for (Zombie._perceive, on the PC that runs it).
static func sees(target: Node) -> bool:
	return bell and "peer_id" in target and int(target.get("peer_id")) == challenger


# --- desk and people -----------------------------------------------------------------------------------------------------

func _seat_points() -> Array:
	return (t.desk as Array).map(func(q: Array) -> Vector3: return Vector3(q[0], 0.12, q[1]))


func _seat_label(_i: int) -> String:
	return "The book: fight or bet"


func _build() -> void:
	for q: Dictionary in t.crowd:
		add_npc(Vector3(q.at[0], 0.12, q.at[1]), deg_to_rad(float(q.yaw)), str(q.role), str(q.act), {"near": 26.0, "table_h": float(q.get("table_h", 0.0))} if q.has("table_h") else {"near": 26.0})


func _hud_update(h: CasinoHud, _seat: int) -> void:
	var me := CasinoKit.local_player(get_tree())
	var caps := int(me.inventory.count(CAP))
	var buttons := []
	var r: Dictionary = t.rungs[rung]
	if phase == Phase.IDLE:
		var next := FightLadderRules.rung(_mine, t, int(_mine.won))
		var d := FightLadderRules.defends(_mine, t)
		r = t.rungs[next]
		for n: int in CasinoKit.ints(t.stakes):
			buttons.append(["fight%d" % n, "%d on me" % n, caps >= n])
		h.show_panel("The ladder: rung %d of %d" % [next + 1, (t.rungs as Array).size()], "%s. %s\n%s for 1%s     Caps: %d     Won %d, lost %d" % [r.name, r.line,
			_odds(float(t.champion.again_pays) if d else float(r.pays)), "  (you defend the belt)" if d else "", caps, int(_mine.won), int(_mine.lost)], caps, -1, buttons)
	elif phase == Phase.BETS and peer != multiplayer.get_unique_id():
		if _my_bet.is_empty():
			for n: int in CasinoKit.ints(t.stakes).slice(0, 3):
				buttons.append(["him%d" % n, "%d on %s" % [n, who_name], caps >= n])
				buttons.append(["other%d" % n, "%d on %s" % [n, r.name], caps >= n])
		h.show_panel("%s against %s" % [who_name, r.name], "Bets close in %d s.     %s pays %s, %s pays %s%s" % [ceili(left), who_name, _odds(float(t.champion.again_pays) if defending else float(r.pays)), r.name, _odds(float(r.house_pays)),
			"" if _my_bet.is_empty() else "\nYour %d caps are on %s." % [int(_my_bet[1]), who_name if _my_bet[0] else str(r.name)]], caps, -1, buttons)
	else:
		h.show_panel("The ladder", "%s against %s. The book is shut." % [who_name, r.name], caps, -1, [])


static func _odds(x: float) -> String:
	return str(int(x)) if is_equal_approx(x, roundf(x)) else "%.1f" % x


func _on_button(id: String) -> void:
	if id.begins_with("fight"):
		request_fight.rpc_id(1, int(id.substr(5)))
	elif id.begins_with("him"):
		request_bet.rpc_id(1, true, int(id.substr(3)))
	elif id.begins_with("other"):
		request_bet.rpc_id(1, false, int(id.substr(5)))


@rpc("any_peer", "call_local", "reliable")
func request_fight(caps: int) -> void:
	var p := _sender()
	if p == null or phase != Phase.IDLE or not peers.has(int(p.peer_id)) or not FightLadderRules.stake_ok(caps, int(p.inventory.count(CAP)), t):
		return
	var card := _card(int(p.peer_id))
	p.inventory.host_remove(CAP, caps)
	_bets.clear()
	stake = caps
	rung = FightLadderRules.rung(card, t, int(card.won))
	defending = FightLadderRules.defends(card, t)
	peer = int(p.peer_id)
	who_name = str(p.net_name)
	var others := get_tree().get_nodes_in_group("players").filter(func(q: Node) -> bool: return int(q.get("peer_id")) > 0 and q != p).size()
	_enter(Phase.BETS, float(t.bets_s) if others > 0 else float(t.bets_alone_s))


@rpc("any_peer", "call_local", "reliable")
func request_bet(on_him: bool, caps: int) -> void:
	var p := _sender()
	if p == null or phase != Phase.BETS or int(p.peer_id) == peer or _bets.has(int(p.peer_id)) or not peers.has(int(p.peer_id)) or not FightLadderRules.stake_ok(caps, int(p.inventory.count(CAP)), t):
		return
	p.inventory.host_remove(CAP, caps)
	_bets[int(p.peer_id)] = [on_him, caps]
	_your_bet.rpc_id(int(p.peer_id), on_him, caps)


@rpc("authority", "call_local", "reliable")
func _your_bet(on_him: bool, caps: int) -> void:
	_my_bet = [on_him, caps]


# --- the evening, host ----------------------------------------------------------------------------------------------------------

func _enter(to: Phase, seconds: float) -> void:
	_state.rpc({"phase": to, "rung": rung, "peer": peer, "name": who_name, "stake": stake, "defending": defending, "left": seconds})


func _host_tick(delta: float) -> void:
	if phase == Phase.IDLE:
		return
	left -= delta
	var p := CasinoKit.player(get_tree(), peer)
	if phase != Phase.OVER and (p == null or not is_instance_valid(p)):
		_finish(false, "%s has left the building." % who_name)
		return
	match phase:
		Phase.BETS:
			if left <= 0.0:
				for i in peers.size():
					if int(peers[i]) == peer:
						_stand(i)
				_other_enters()
				_enter(Phase.WALK, float(t.walk_s))
		Phase.WALK:
			if p.health.is_dead() or left <= 0.0:
				_finish(false, "%s did not show up." % who_name)
			elif FightLadderRules.in_ring(to_local(p.global_position), t, -0.35) and _other() != null:
				_enter(Phase.COUNT, float(t.count_s))
		Phase.COUNT:
			if left <= 0.0:
				_downed = false
				p.health.down_once = true
				if not p.health.downed.is_connected(_on_down):
					p.health.downed.connect(_on_down)
				_enter(Phase.FIGHT, float(t.round_s))
		Phase.FIGHT:
			var o := _other()
			if _downed or p.health.is_dead():
				_finish(false, "")
			elif o != null and o.health.is_dead() or (o == null and _lairs != null and _marker != null and _lairs.host_was_killed(str(_marker.name))):
				_finish(true, "")
			elif not FightLadderRules.in_ring(to_local(p.global_position), t, 1.2):
				_finish(false, "%s left the ring." % who_name)
			elif left <= 0.0:
				_finish(false, "Time. The house wins a draw.")
		Phase.OVER:
			if left <= 0.0:
				_clear_ring()
				peer = 0
				_enter(Phase.IDLE, 0.0)


func _on_down() -> void:
	_downed = true


func _other() -> Node3D:
	if _lairs == null:
		_lairs = get_tree().get_first_node_in_group("lair_director")
	return _lairs.host_body(str(_marker.name)) if _lairs != null and _marker != null and is_instance_valid(_marker) else null


func _other_enters() -> void:
	_clear_ring()
	_serial += 1
	_marker = Marker3D.new()
	_marker.name = "ringman_%d" % _serial
	_marker.set_meta("enemy", str(t.rungs[rung].enemy))
	add_child(_marker)
	_marker.position = Vector3(float(t.ring.corner[0]), float(t.ring.floor_y) + 0.05, float(t.ring.corner[1]))
	_marker.rotation.y = deg_to_rad(45.0)
	_marker.add_to_group("lair_spawns")


func _clear_ring() -> void:
	if _marker != null and is_instance_valid(_marker):
		_marker.queue_free()
	_marker = null
	if _lairs:
		_lairs.host_release("ringman_")


func _finish(won: bool, why: String) -> void:
	var p := CasinoKit.player(get_tree(), peer)
	var name_2 := str(t.rungs[rung].name)
	if p != null:
		p.health.down_once = false
		if p.health.downed.is_connected(_on_down):
			p.health.downed.disconnect(_on_down)
		if not p.health.is_dead():
			p.health.current = maxf(p.health.current, float(t.after_health))
		if phase == Phase.FIGHT:
			var key := _key(peer)
			var before := _card(peer)
			var card := FightLadderRules.after(before, rung, won, t)
			cards[key] = card
			_card_rpc.rpc_id(peer, card)
			if won:
				p.inventory.host_add(CAP, FightLadderRules.pays(stake, rung, defending, t))
				if card.belt and not before.belt:
					p.inventory.host_add(str(t.champion.item), 1)
					p.inventory.host_add(CAP, int(t.champion.caps))
					toast(peer, "The belt is yours. So is everybody who wants it.")
	for id: int in _bets:
		var q := CasinoKit.player(get_tree(), id)
		if q == null:
			continue
		var b: Array = _bets[id]
		var back := int(b[1]) if phase != Phase.FIGHT else 0  # no fight: every bet goes back
		if phase == Phase.FIGHT and bool(b[0]) == won:
			back = FightLadderRules.pays(int(b[1]), rung, defending, t) if won else FightLadderRules.house_pays(int(b[1]), rung, t)
		if back > 0:
			q.inventory.host_add(CAP, back)
		toast(id, "The book pays you %d caps" % back if back > 0 else "Your %d caps stay in the book" % int(b[1]))
	_bets.clear()
	_say.rpc(why if why != "" else ("%s is down! %s takes %d caps." % [name_2, who_name, FightLadderRules.pays(stake, rung, defending, t)] if won else "%s is down. %s puts his shirt back on." % [who_name, name_2]), won)
	_enter(Phase.OVER, float(t.over_s))


# --- told to everybody -----------------------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _state(st: Dictionary) -> void:
	var was := phase
	phase = int(st.phase) as Phase
	rung = clampi(int(st.rung), 0, (t.rungs as Array).size() - 1)
	peer = int(st.peer)
	who_name = str(st.name)
	stake = int(st.stake)
	defending = bool(st.defending)
	left = float(st.left)
	if phase in [Phase.IDLE, Phase.BETS]:
		_my_bet = [] if phase == Phase.IDLE or was != Phase.BETS else _my_bet
	challenger = peer if phase in [Phase.COUNT, Phase.FIGHT] else 0
	bell = phase == Phase.FIGHT
	_gate.set_deferred("disabled", not phase in [Phase.COUNT, Phase.FIGHT])
	if was == phase or not is_inside_tree():
		return
	var here := to_global(Vector3(float(t.ring.at[0]), 2.0, float(t.ring.at[1])))
	match phase:
		Phase.WALK:
			_tell_near("%s, rung %d: %s. Into the ring." % [who_name, rung + 1, t.rungs[rung].name])
		Phase.COUNT:
			_tell_near("Hands up...")
		Phase.FIGHT:
			Sfx.play_at("ring_bell", here, 1.0)
			_tell_near("Fight!")
		Phase.OVER:
			Sfx.play_at("ring_bell", here, 0.9)


@rpc("authority", "call_local", "reliable")
func _say(text: String, won: bool) -> void:
	_tell_near(text)
	if is_inside_tree():
		Sfx.play_at("futsal_crowd_goal" if won else "futsal_crowd_ooh", to_global(Vector3(-1.0, 1.6, 3.0)), 1.0)
	for i in range(1, (t.crowd as Array).size()):
		var c := crowd.person(i)
		if c:
			c.react("cheer" if won else "groan", 3.0)


func _tell_near(text: String) -> void:
	var me := CasinoKit.local_player(get_tree())
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and me and me.global_position.distance_to(global_position) < 30.0:
		hud.show_toast(text, 3.0)


@rpc("authority", "call_local", "reliable")
func _card_rpc(card: Dictionary) -> void:
	_mine = FightLadderRules.clean(card)


func _on_sit(who: int, _i: int) -> void:
	_card_rpc.rpc_id(who, _card(who))


func _sync_to(to: int) -> void:
	_state.rpc_id(to, {"phase": phase, "rung": rung, "peer": peer, "name": who_name, "stake": stake, "defending": defending, "left": left})


func _local_tick(delta: float) -> void:
	if not multiplayer.is_server():
		left = maxf(left - delta, 0.0)


# --- saved ---------------------------------------------------------------------------------------------------------------------------------

func _key(id: int) -> String:
	var s := get_tree().get_first_node_in_group("save_director")
	var k: String = s.key_of(id) if s else ""
	return k if k != "" else "peer_%d" % id


func _card(id: int) -> Dictionary:
	return FightLadderRules.clean(cards.get(_key(id), {}))


func host_save_state() -> Dictionary:
	var out := {}
	for k: String in cards:
		if not k.begins_with("peer_"):
			out[k] = cards[k]
	return out


func host_load_state(saved: Variant) -> void:
	cards.clear()
	if saved is Dictionary:
		for k: String in saved:
			cards[k] = FightLadderRules.clean(saved[k])
