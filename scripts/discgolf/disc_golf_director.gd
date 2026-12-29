# DiscGolfDirector — disc golf rounds with the party (D-069), main.tscn node "DiscGolf", group "disc_golf".
#   Host:  E at a course box starts a round for every living player within start_radius_m (or joins / restarts the
#          one pressing it), handing out any missing discs. Validates throw intents (in the round, alive, carries
#          the disc, standing at their lie / tee, not already throwing), simulates the whole flight at once on the
#          fixed step (DiscFlightRules + physics rays for ground, walls and trunks, tree crowns from the planted
#          trees, DiscGolfRules for the basket), counts the stroke and sends the path to everyone; when the disc
#          has landed on screen it moves the lie, scores holed / picked-up holes and announces them. A finished card
#          rolls the reward tables (par or better / finish / ace) and updates the world best (quest flags
#          "dg_best_<course>", "dg_rounds_<course>", saved with the world). Players who wander leave_m outside the
#          course drop out. While a round runs, zombies in the park are cleared and none spawn there.
#          Group play (D-076): one thrower at a time (`turn`): tee shots first in tee order (best score on the last
#          hole first, ties random), then whoever is furthest from the basket (DiscGolfRules.next_thrower); a hole
#          is done when everyone has holed out or picked up, then the group moves to the next tee. Late joiners
#          start at the group's hole. Wind (`wind`, D-076) shifts every wind_shift_s during a round and goes into
#          every flight. An ace starts the AceReplay on every peer.
#          D-082: a drunk / high thrower's throw goes off (DiscGolfRules.impaired_throw); a disc in the water is +1
#          and played from where it crossed onto the water; course records (DiscRecordsRules) per player, saved
#          with the world through SaveDirector (host_load_records / host_save_records), shown on the record boards.
#          D-117: every throw has a style (backhand, forehand, putt, tomahawk, roller - DiscFlightRules.style); a
#          roller that lands on its edge rolls along the ground (DiscFlightRules.roll_step) until it falls over.
#          D-119: the course box hands out only the starter discs (tuning starter_discs; the rest are bought from
#          John Pork); each release slips by its plastic (DiscFlightRules.slip) and each disc beats in as it's thrown
#          (`wear`, per player character per disc id, saved with the world through SaveDirector; flies worn()).
#   Every peer: the scorecard (`card` + `turn`, synced whole on change), disc flights played back from the host's
#          path (one pooled disc per player, left lying at the lie) with a DiscTracer line kept until the thrower
#          walks up to the disc, the ace replay, the disc golf HUD, minimap basket + tee. The thrower's swing is drawn
#          by their body (CharacterAnimator.start_throw) for others and by DiscThrower for themselves; the disc leaves
#          the hand at the swing's release point.
# Depends on: DiscFlightRules, DiscGolfRules, DiscTracer, AceReplay, DiscMesh, DiscCourse (group "disc_courses"), LootDB, LootRules, ItemDB, LifeState,
# Players (group "players"), ZombieDirector (group "zombie_director"), WorldStreamer (group "world_streamer"),
# QuestDirector (group "quests"), HUD (group "hud"), DiscGolfHud, Sfx (contact sounds, D-077).
class_name DiscGolfDirector
extends Node3D

signal card_changed

const DiscGolfHud := preload("res://scripts/ui/disc_golf_hud.gd")
const DiscMesh := preload("res://scripts/discgolf/disc_mesh.gd")
const GROUND_MASK := 1
const WATER_MASK := 32  # water surfaces (lakes, canals); the lake bed is on its own layer
const CHECK_SECONDS := 0.5
const TREE_GRID := 12.0
const TOAST_SECONDS := 4.0
const MAX_THROW_LEAD := 0.6  # s: others see the disc leave the hand this long after the throw (the swing, D-082)
# Contact sounds along a flight (D-077), by kind: chains (caught or spat out), basket tray / pole, tree branches,
# trunk or wall, landing on the ground.
const HIT_SOUNDS := ["disc_chains", "disc_basket_clank", "disc_tree", "disc_thud", "disc_land"]

var round_active := false
var round_course := ""
# peer id -> {hole, throws, strokes: Array[int], lie: Vector3, out (finished this hole), done, left}
var card: Dictionary = {}
var turn := 0             # peer whose throw it is (0 = nobody can throw right now)
var wind := Vector2.ZERO  # m/s in map x / z, the way it blows (D-076)
var records: Dictionary = {}  # course id -> DiscRecordsRules record set (D-082); host-owned, saved with the world
var wear: Dictionary = {}     # player save key -> {disc id: 0 new .. 1 beaten in} (D-119); host-owned, saved

var _t: Dictionary
var _rng := RandomNumberGenerator.new()
var _check := 0.0
var _in_flight: Dictionary = {}  # host: peer -> [seconds left, rest, holed, shot: [path, rolls, disc, style], water drop]
var _order: Array = []           # host: tee order for the current hole (peers)
var _wind_left := 0.0            # host: seconds to the next wind shift
var _announced := []             # host: [peer, hole, throws] of the last throw announced
var _trees: Array = []           # host: [base: Vector3, height, bare, to_local: Transform3D, tree_shape or {}], gathered again after cells load
var _tree_grid: Dictionary = {}  # host: Vector2i -> Array of indexes into _trees
var _trees_dirty := true         # host: a cell overlapping the course loaded since the trees were gathered
var _visual: Dictionary = {}     # peer -> {node: MeshInstance3D, path, rolls, t, hand, spin}
var _replay: AceReplay


func _ready() -> void:
	add_to_group("activities")  # D-202: Player.busy_activity() asks has_player
	add_to_group("disc_golf")
	_t = DiscFlightRules.tuning()
	_rng.randomize()
	var streamer := get_tree().get_first_node_in_group("world_streamer")
	if streamer and streamer.has_signal("cell_loaded"):
		streamer.cell_loaded.connect(_on_cell_loaded.bind(streamer))
	NetState.on_join(self, _on_peer_connected)  # D-221
	var hud := get_node_or_null("../UI/HUD")
	if hud:
		hud.add_child.call_deferred(DiscGolfHud.new())


# --- queries (every peer) ---------------------------------------------------------------------

func course_node(id := "") -> DiscCourse:
	if id == "":
		id = round_course
	for c in get_tree().get_nodes_in_group("disc_courses"):
		if id == "" or c.course_id == id:
			return c
	return null


func my_entry() -> Dictionary:
	return card.get(multiplayer.get_unique_id(), {})


# Basket of the local player's current hole, or Vector3.INF when not playing.
func local_target() -> Vector3:
	var e := my_entry()
	var c := course_node()
	if not round_active or e.is_empty() or e.done or e.left or c == null:
		return Vector3.INF
	return c.basket_position(int(e.hole))


# Tee pad of the local player's current hole, or Vector3.INF when not playing (minimap, D-076).
func local_tee() -> Vector3:
	var e := my_entry()
	var c := course_node()
	if not round_active or e.is_empty() or e.done or e.left or c == null:
		return Vector3.INF
	return c.tee_position(int(e.hole))


# True while you're playing a hole and it isn't your throw (D-076).
func waiting_turn() -> bool:
	var e := my_entry()
	return round_active and not e.is_empty() and not e.done and not e.left and turn != multiplayer.get_unique_id()


# "Wait - P2 is throwing" for whoever can't throw yet.
func wait_text() -> String:
	if my_entry().get("out", false):
		return "Done this hole - waiting for the group"
	if turn == 0:
		return "Waiting for the group"
	return "Wait - %s %s" % [player_label(turn), "is throwing" if not is_flying(turn) else "- disc in flight"]


func is_flying(peer: int) -> bool:
	return _visual.has(peer) and float(_visual[peer].t) < _duration(_visual[peer].path)


# "You" for yourself, everyone else by their character name (D-092), for toasts and the turn banner.
func player_label(peer: int) -> String:
	if peer == multiplayer.get_unique_id():
		return "You"
	return player_name(peer)


# The character's name (yours too), for scorecard rows.
func player_name(peer: int) -> String:
	var p := _player(peer)
	var n := str(p.get("net_name")) if p != null else ""
	return n if n != "" else "Player"


# That player's map colour (PlayerColors, D-092).
func player_color(peer: int) -> Color:
	var p := _player(peer)
	return PlayerColors.color(int(p.get("net_color"))) if p != null else Color(0.85, 0.85, 0.85)


# At the round's course (its bounds + 40 m): the scorecard only shows here (D-071).
func near_course(pos: Vector3) -> bool:
	var c := course_node()
	return c != null and c.bounds().grow(40.0).has_point(Vector2(pos.x, pos.z))


# Zombie spawns are refused inside a course while a round runs (ZombieDirector asks).
func blocks_spawn(point: Vector3) -> bool:
	var c := course_node()
	return round_active and c != null and c.bounds().grow(30.0).has_point(Vector2(point.x, point.z))


# --- requests (any peer -> host) ----------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func request_start(course_id: String) -> void:
	var p := _sender_player()
	var c := course_node(course_id)
	if p == null or c == null or _flat(p.global_position).distance_to(_flat(c.box_position())) > float(_t.box_use_m) + 1.0:
		return
	if round_active and round_course != course_id:  # one round at a time
		_say.rpc_id(p.peer_id, "A round is on at %s - finish it there first" % course_node().course.name)
		return
	if round_active and round_course == course_id:
		var e: Dictionary = card.get(p.peer_id, {})
		if e.is_empty() or e.done or e.left:
			var hole := _group_hole()
			_host_join(p, c, hole)
			_order.append(p.peer_id)
			_say_p.rpc(p.peer_id, "{p} joined the round at hole %s" % DiscGolfRules.hole_label(c.course, hole))
			_host_next_turn()
			_host_sync()
		return
	card.clear()
	_in_flight.clear()
	round_active = true
	round_course = course_id
	for q in get_tree().get_nodes_in_group("players"):
		if "disc" in q and not q.health.is_dead() and q.global_position.distance_to(c.box_position()) <= float(_t.start_radius_m):
			_host_join(q, c)
	_order = DiscGolfRules.tee_order(_scores(0), _rng)  # hole 1: random
	_host_clear_zombies()
	if _trees_dirty:
		_gather_trees(c)  # once at the start (a few tens of ms), so throws don't hitch
	_host_new_wind(true)
	_say.rpc("Round on at %s: %d holes, par %d. Press 3 for your discs." % [c.course.name, c.hole_count(), DiscGolfRules.par_total(c.course)])
	_host_next_turn()
	_host_sync()


@rpc("any_peer", "call_local", "reliable")
func request_throw(disc_id: String, power: float, yaw: float, pitch: float, tilt: float, style_id: String) -> void:
	var p := _sender_player()
	if p == null or not round_active or not card.has(p.peer_id) or _in_flight.has(p.peer_id):
		return
	var e: Dictionary = card[p.peer_id]
	var c := course_node()
	if e.done or e.left or e.out or c == null or p.life.net_state != LifeState.ALIVE:
		return
	if _host_next_turn():  # judged by what is so now, not by the last look (up to CHECK_SECONDS old): the thrower may have gone down since (D-227)
		_host_sync()
	if p.peer_id != turn or not _in_flight.is_empty():  # one thrower at a time (D-076)
		_say_turn.rpc_id(p.peer_id, turn)
		return
	if not DiscFlightRules.is_disc(disc_id) or p.inventory.count(disc_id) <= 0:
		return
	var reach := float(_t.tee_radius_m) if int(e.throws) == 0 else float(_t.lie_radius_m)
	if _flat(p.global_position).distance_to(_flat(e.lie)) > reach + 0.5:
		return
	var off := DiscGolfRules.impaired_throw(power, yaw, tilt, p.effects.impairment(), _rng, _t)  # drunk / high (D-082)
	power = off.x
	yaw = off.y
	tilt = off.z
	var disc: Dictionary = DiscFlightRules.discs()[disc_id]
	var slip := DiscFlightRules.slip(disc, _t, _rng)  # base plastic slips more than premium (D-119)
	yaw += slip.x
	tilt += slip.y
	var key := _save_key(p.peer_id)
	var w := float((wear.get(key, {}) as Dictionary).get(disc_id, 0.0))
	var cl := DiscGolfRules.clamp_throw(power, tilt, _t)
	var from: Vector3 = p.global_position + Vector3.UP * float(_t.launch_height_m)
	if not DiscFlightRules.styles().has(style_id):
		style_id = "backhand"
	var f := DiscFlightRules.launch(DiscFlightRules.worn(disc, w, _t), cl.x, from, yaw,
		DiscFlightRules.launch_pitch(clampf(pitch, -1.5, 1.5), _t), cl.y, DiscFlightRules.style(style_id), _t)
	f.wind = Vector3(wind.x, 0.0, wind.y) * float(_t.wind_effect)
	var out := _simulate(f, c.basket_position(int(e.hole)), c)
	e.throws = int(e.throws) + 1
	var trees := 0
	var contacts: PackedFloat32Array = out[4]
	for i in range(1, contacts.size(), 2):
		if HIT_SOUNDS[int(contacts[i])] == "disc_tree":
			trees += 1
	if not wear.has(key):
		wear[key] = {}
	wear[key][disc_id] = DiscFlightRules.wear_after(w, disc, trees, _t)
	e["wear"] = (wear[key] as Dictionary).duplicate()  # the HUD shows it (card is synced)
	var drop := _shore_drop(out[0], c) if out[5] else Vector3.INF  # in the water: throw again from the shore (D-082)
	_in_flight[p.peer_id] = [_duration(out[0]) + 0.2 + MAX_THROW_LEAD, out[2], out[3], [out[0], out[1], disc_id, style_id], drop]
	_play.rpc(p.peer_id, disc_id, out[0], out[1], style_id, out[4])


# --- host ---------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not (multiplayer.has_multiplayer_peer() and multiplayer.is_server()):
		return
	for peer: int in _in_flight.keys():
		var fl: Array = _in_flight[peer]
		fl[0] = float(fl[0]) - delta
		if float(fl[0]) <= 0.0:
			_in_flight.erase(peer)
			_host_land(peer, fl[1], fl[2], fl[3], fl[4])
	if round_active:
		_wind_left -= delta
		if _wind_left <= 0.0:
			_host_new_wind(false)
	_check -= delta
	if _check > 0.0:
		return
	_check = CHECK_SECONDS
	if round_active:
		_host_check_players()
		_host_clear_zombies()
		if _host_next_turn():  # the thrower went down, or got back up
			_host_sync()


func _host_join(p: Node, c: DiscCourse, hole := 0) -> void:
	for id: Variant in _t.get("starter_discs", []):  # the catalog is bought from John Pork (D-119)
		if p.inventory.count(str(id)) <= 0:
			p.inventory.host_add(str(id), 1)
	var strokes: Array = []
	strokes.resize(c.hole_count())
	strokes.fill(0)
	card[p.peer_id] = {"hole": hole, "throws": 0, "strokes": strokes, "lie": c.tee_position(hole), "out": false, "done": false, "left": false,
		"wear": (wear.get(_save_key(p.peer_id), {}) as Dictionary).duplicate()}


# A disc has come to rest (its flight has played out on screen). shot = [path, rolls, disc id, style] for the ace
# replay. drop = where to play from after the disc went into the water (Vector3.INF: it didn't).
func _host_land(peer: int, rest: Vector3, holed: bool, shot: Array = [], drop := Vector3.INF) -> void:
	if not card.has(peer):
		return
	var e: Dictionary = card[peer]
	var c := course_node()
	var hole := int(e.hole)
	if drop != Vector3.INF:  # penalty stroke, play from the shore where it went in (D-082)
		e.throws = int(e.throws) + int(_t.water_penalty)
		rest = drop
		_water_drop.rpc(peer, drop)
		_say_p.rpc(peer, "{p} - in the water: +%d, drop on the shore" % int(_t.water_penalty))
	if holed or int(e.throws) >= int(_t.max_strokes):
		var par := int(c.course.holes[hole].par)
		e.strokes[hole] = int(e.throws)
		e.out = true
		e.lie = c.basket_position(hole) if holed else rest
		var what := DiscGolfRules.score_name(int(e.throws), par) if holed else "picked up at %d" % int(e.throws)
		_say_p.rpc(peer, "{p} - hole %s: %s" % [DiscGolfRules.hole_label(c.course, hole), what])
		if holed:
			_host_record(c, peer, func(rec: Dictionary, key: String, who: String) -> Dictionary:
				return DiscRecordsRules.hole_done(rec, key, who, hole, int(e.throws), c.hole_count()))
		if holed and int(e.throws) == 1 and shot.size() >= 4:
			var ft := roundi(_flat(shot[0][0]).distance_to(_flat(c.basket_position(hole))) * 3.28084)
			_ace.rpc(peer, shot[2], shot[0], shot[1], shot[3], hole, ft)
	else:
		e.lie = rest
	_host_advance(c)
	_host_next_turn()
	_host_settle()
	_host_sync()


# When everyone still playing has finished the hole: tee order from its scores, everyone to the next tee (or done).
func _host_advance(c: DiscCourse) -> void:
	var playing: Array = []
	for peer: int in card:
		var e: Dictionary = card[peer]
		if not e.done and not e.left:
			if not e.out:
				return
			playing.append(peer)
	if playing.is_empty():
		return
	var hole := int(card[playing[0]].hole)
	_order = DiscGolfRules.tee_order(_scores(hole), _rng)
	for peer: int in playing:
		var e: Dictionary = card[peer]
		e.hole = hole + 1
		e.throws = 0
		e.out = false
		if int(e.hole) >= c.hole_count():
			e.done = true
			e.lie = c.basket_position(hole)
			_host_finish(peer, c)
		else:
			e.lie = c.tee_position(int(e.hole))


# Who throws now. Returns true if it changed (_host_sync announces it).
func _host_next_turn() -> bool:
	if not _in_flight.is_empty():
		return false
	var prev := turn
	var c := course_node()
	var state := {}
	if round_active and c != null:
		for peer: int in card:
			var e: Dictionary = card[peer]
			var p := _player(peer)
			if e.done or e.left or e.out or p == null or p.life.net_state != LifeState.ALIVE:
				continue
			state[peer] = {"throws": int(e.throws), "away": _flat(e.lie).distance_to(_flat(c.basket_position(int(e.hole))))}
	turn = DiscGolfRules.next_thrower(_order, state)
	return turn != prev


# Strokes on `hole` of everyone still in the round (players without a score yet count 0).
func _scores(hole: int) -> Dictionary:
	var out := {}
	for peer: int in card:
		var e: Dictionary = card[peer]
		if not e.left:
			out[peer] = int(e.strokes[hole])
	return out


# The hole the group is on (late joiners start here).
func _group_hole() -> int:
	for e: Dictionary in card.values():
		if not e.done and not e.left:
			return int(e.hole)
	return 0


func _host_new_wind(first: bool) -> void:
	wind = DiscFlightRules.next_wind(Vector2.ZERO if first else wind, _rng, _t)
	var weather := get_tree().get_first_node_in_group("weather")
	if weather:
		wind = weather.storm_wind(wind, _rng)  # storms blow harder (D-099)
	var shift: Array = _t.wind_shift_s
	_wind_left = _rng.randf_range(float(shift[0]), float(shift[1]))
	_set_wind.rpc(wind, not first)


func _host_finish(peer: int, c: DiscCourse) -> void:
	var e: Dictionary = card[peer]
	var total := 0
	for s: Variant in e.strokes:
		total += int(s)
	var par := DiscGolfRules.par_total(c.course)
	var complete: bool = not e.strokes.has(0)  # joined late: no par reward, no record
	var tiers := DiscGolfRules.reward_tiers(e.strokes, c.course)
	if not complete:
		tiers[0] = "finish"
	var got := {}
	var p := _player(peer)
	for tier: String in tiers:
		var items := LootRules.roll(LootDB.get_table(str(_t.rewards[tier])), _rng)
		for id: String in items:
			got[id] = int(got.get(id, 0)) + int(items[id])
			if p:
				p.inventory.host_add(id, int(items[id]))
	var names := PackedStringArray()
	for id: String in got:
		names.append("%s x%d" % [ItemDB.get_item(id).get("name", id), got[id]])
	_say_p.rpc(peer, "{p} finished %s: %d (%s)%s" % [c.course.name, total, DiscGolfRules.to_par_text(total, par),
		("  -  " + ", ".join(names)) if not names.is_empty() else ""])
	if complete:
		_host_record(c, peer, func(rec: Dictionary, key: String, who: String) -> Dictionary:
			return DiscRecordsRules.round_done(rec, key, who, total, c.hole_count()))
	var quests := get_tree().get_first_node_in_group("quests")
	if quests and complete:
		var best_flag := "dg_best_" + c.course_id
		var best := int(quests.flags.get(best_flag, 0))
		if best == 0 or total < best:
			quests.host_add_count(best_flag, total - best)
			if best > 0:
				_say.rpc("New course record: %d (%s)" % [total, DiscGolfRules.to_par_text(total, par)])
		quests.host_add_count("dg_rounds_" + c.course_id)


# Drops cards of players who left the game, drops out wanderers, ends the round when nobody is still playing.
func _host_check_players() -> void:
	var c := course_node()
	if c == null:
		return
	var area := c.bounds().grow(float(_t.leave_m))
	var changed := false
	for peer: int in card.keys():
		var p := _player(peer)
		var e: Dictionary = card[peer]
		if p == null:
			card.erase(peer)
			_in_flight.erase(peer)
			changed = true
		elif not e.done and not e.left and not area.has_point(_flat(p.global_position)):
			e.left = true
			_in_flight.erase(peer)
			_say_p.rpc(peer, "{p} left the course - out of the round")
			changed = true
	if changed:
		_host_advance(c)
		_host_next_turn()
		_host_settle()
		_host_sync()


func _host_settle() -> void:
	for e: Dictionary in card.values():
		if not e.done and not e.left:
			return
	round_active = false


func _host_clear_zombies() -> void:
	var c := course_node()
	var zd := get_tree().get_first_node_in_group("zombie_director")
	if c == null or zd == null:
		return
	var area := c.bounds().grow(15.0)
	for z in zd.get_children():
		if z.get("net_active") and area.has_point(_flat(z.global_position)):
			z.deactivate()


func _host_sync() -> void:
	_sync_card.rpc(round_active, round_course, card, turn)
	if turn != 0 and card.has(turn) and card.size() > 1:  # tell everyone who's up (not when playing alone)
		var now := [turn, int(card[turn].hole), int(card[turn].throws)]
		if now != _announced:
			_announced = now
			_say_turn.rpc(turn)


func _on_peer_connected(peer: int) -> void:
	if multiplayer.is_server():
		_sync_card.rpc_id(peer, round_active, round_course, card, turn)
		_set_wind.rpc_id(peer, wind, false)
		for id: String in records:
			_sync_records.rpc_id(peer, id, records[id])


# --- host: course records (D-082) ----------------------------------------------------------------

# Applies `change(rec, player_key, name) -> rec` to this course's records for that player, then shows everyone.
func _host_record(c: DiscCourse, peer: int, change: Callable) -> void:
	var saves := get_tree().get_first_node_in_group("save_director")
	var key: String = saves.key_of(peer) if saves and saves.has_method("key_of") else ""
	if key == "":
		key = "peer_%d" % peer  # no save running (tests): still show it this session
	var p := _player(peer)
	var who: String = p.net_name if p and "net_name" in p and str(p.net_name) != "" else ("Host" if peer == 1 else "Guest")
	records[c.course_id] = change.call(records.get(c.course_id, {}), key, who)
	_sync_records.rpc(c.course_id, records[c.course_id])


func host_load_records(saved: Dictionary) -> void:
	records = saved.duplicate(true)
	for id: String in records:
		_sync_records.rpc(id, records[id])


func host_save_records() -> Dictionary:
	return records.duplicate(true)


func host_load_wear(saved: Dictionary) -> void:
	wear = saved.duplicate(true)


func host_save_wear() -> Dictionary:
	return wear.duplicate(true)


# Host: the save key of a peer's character (as course records use it), or "peer_<id>" with no save running.
func _save_key(peer: int) -> String:
	var saves := get_tree().get_first_node_in_group("save_director")
	var key: String = saves.key_of(peer) if saves and saves.has_method("key_of") else ""
	return key if key != "" else "peer_%d" % peer


# The whole flight at once: returns [path, rolls, rest position, holed, contacts as [time, kind] pairs for sounds,
# in the water].
func _simulate(f: DiscFlightRules.Flight, basket: Vector3, c: DiscCourse) -> Array:
	var dt := 1.0 / float(_t.step_hz)
	var every := maxi(1, roundi(float(_t.step_hz) / float(_t.sample_hz)))
	var path := PackedVector3Array([f.pos])
	var rolls := PackedFloat32Array([f.roll])
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = GROUND_MASK
	q.exclude = c.body_rids()
	var wq := PhysicsRayQueryParameters3D.new()
	wq.collision_mask = WATER_MASK
	wq.collide_with_areas = true
	var in_water := false
	if _trees_dirty:
		_gather_trees(c)
	var holed := false
	var hits: Array = []
	var landed := false
	var slide := 0.0
	var cooldown := 0.0
	var floor_y := f.pos.y - 60.0
	var restitution := float(_t.restitution)
	var steps := 0
	while f.time < float(_t.max_flight_s):
		var prev := f.pos
		if not landed:
			DiscFlightRules.step(f, dt, _t)
			var contact := DiscGolfRules.basket_contact(f.pos - basket, prev - basket, f.vel.length(), _t)
			if contact != DiscGolfRules.Basket.NONE:
				_add_hit(hits, f.time, 1 if contact in [DiscGolfRules.Basket.BOUNCE, DiscGolfRules.Basket.TOP] else 0)
			if contact == DiscGolfRules.Basket.CATCH:
				f.pos = basket + Vector3(0.0, 0.62, 0.0) + Vector3(f.vel.x, 0.0, f.vel.z).normalized() * 0.08
				holed = true
				break
			elif contact == DiscGolfRules.Basket.SPIT:
				f.pos = prev
				f.vel = Vector3(-f.vel.x, 0.0, -f.vel.z) * 0.2
			elif contact == DiscGolfRules.Basket.TOP:  # on the lid / band from above: it slides off the side (D-133)
				var off := Vector3(prev.x - basket.x, 0.0, prev.z - basket.z)
				if off.length() < 0.01:
					off = -Vector3(f.vel.x, 0.0, f.vel.z)
				off = off.normalized() if off.length() > 0.001 else Vector3.BACK
				f.pos = prev + Vector3.UP * 0.02
				f.vel = off * maxf(1.5, Vector2(f.vel.x, f.vel.z).length() * 0.4) + Vector3.UP * 0.8
			elif contact == DiscGolfRules.Basket.BOUNCE:
				var radial := Vector3(prev.x - basket.x, 0.0, prev.z - basket.z).normalized()
				f.pos = prev
				f.vel = f.vel.bounce(radial if radial != Vector3.ZERO else Vector3.BACK) * restitution
			cooldown -= dt
			if cooldown <= 0.0 and _canopy_hit(f, prev.distance_to(f.pos)):
				cooldown = 0.2
				_add_hit(hits, f.time, 2)
			wq.from = prev
			wq.to = f.pos
			var splash := space.intersect_ray(wq)
			if not splash.is_empty():  # into the water: it stops there (D-082)
				f.pos = splash.position
				in_water = true
				_add_hit(hits, f.time, 4)
				break
			q.from = prev
			q.to = f.pos
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				var n: Vector3 = hit.normal
				f.pos = hit.position + n * 0.03
				if n.y > 0.6:
					landed = true
					if not DiscFlightRules.start_rolling(f):  # a roller on its edge rolls on (D-117)
						f.vel = Vector3(f.vel.x, 0.0, f.vel.z) * 0.35
					_add_hit(hits, f.time, 4)
				else:
					_add_hit(hits, f.time, 3)
					f.vel = f.vel.bounce(n) * restitution
					f.roll *= 0.5
			if f.pos.y < floor_y:
				break
		elif f.rolling:  # on its edge along the ground (D-117): follow the ground, stop at obstacles and water
			q.from = f.pos + Vector3.UP
			q.to = f.pos + Vector3.DOWN * 2.0
			var under := space.intersect_ray(q)
			if not DiscFlightRules.roll_step(f, under.normal if not under.is_empty() else Vector3.UP, dt):
				f.roll = 0.0
				break
			var next := f.pos + f.vel * dt
			q.from = f.pos + Vector3.UP * 0.1
			q.to = next + Vector3.UP * 0.1
			if not space.intersect_ray(q).is_empty():
				_add_hit(hits, f.time, 3)
				f.roll = 0.0
				break  # rolled into something and fell over
			wq.from = next + Vector3.UP
			wq.to = next + Vector3.DOWN * 2.0
			var wet_r := space.intersect_ray(wq)
			if not wet_r.is_empty():
				f.pos = wet_r.position
				in_water = true
				break
			q.from = next + Vector3.UP
			q.to = next + Vector3.DOWN * 2.0
			var ground_r := space.intersect_ray(q)
			if ground_r.is_empty():
				break  # rolled off an edge with nothing under it
			next.y = ground_r.position.y + 0.1  # standing on its edge: its centre a disc radius up
			f.pos = next
		else:
			var v := f.vel.length()
			if v < 0.2 or slide > float(_t.max_slide_s):
				break
			f.vel *= maxf(0.0, v - float(_t.slide_friction) * dt) / v
			var next := f.pos + f.vel * dt
			q.from = f.pos + Vector3.UP * 0.15
			q.to = next + Vector3.UP * 0.15
			if not space.intersect_ray(q).is_empty():
				break  # slid into something
			wq.from = next + Vector3.UP
			wq.to = next + Vector3.DOWN * 2.0
			var wet := space.intersect_ray(wq)
			if not wet.is_empty():  # slid off the bank into the water
				f.pos = wet.position
				in_water = true
				break
			q.from = next + Vector3.UP
			q.to = next + Vector3.DOWN * 2.0
			var ground := space.intersect_ray(q)
			if not ground.is_empty():
				next.y = ground.position.y + 0.03
			f.pos = next
			f.time += dt
			slide += dt
		steps += 1
		if steps % every == 0:
			path.append(f.pos)
			rolls.append(f.roll)
	if f.rolling and not in_water:  # fell over: it lies flat on the ground
		q.from = f.pos + Vector3.UP
		q.to = f.pos + Vector3.DOWN * 2.0
		var flat := space.intersect_ray(q)
		if not flat.is_empty():
			f.pos.y = flat.position.y + 0.03
	path.append(f.pos)
	rolls.append(f.roll)
	return [path, rolls, f.pos, holed, PackedFloat32Array(hits), in_water]


# Where a disc that went into the water is played from (D-082): the last point of its flight that was over dry
# ground (where it crossed onto the water, the real OB rule), stepped back a little, on the ground.
func _shore_drop(path: PackedVector3Array, c: DiscCourse) -> Vector3:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collide_with_areas = true
	for i in range(path.size() - 1, -1, -1):
		var p := path[i]
		q.collision_mask = WATER_MASK
		q.from = p + Vector3.UP * 60.0
		q.to = p + Vector3.DOWN * 60.0
		if not space.intersect_ray(q).is_empty():
			continue  # still over the water
		var back := path[maxi(i - 2, 0)]  # a step further from the water
		q.collision_mask = GROUND_MASK
		q.exclude = c.body_rids()
		q.from = back + Vector3.UP * 60.0
		q.to = back + Vector3.DOWN * 60.0
		var ground := space.intersect_ray(q)
		if not ground.is_empty():
			return ground.position + Vector3.UP * 0.03
		q.exclude = []
	return path[0]


# One sound per contact: the same kind again within 0.15 s is the same hit.
static func _add_hit(hits: Array, time: float, kind: int) -> void:
	var n := hits.size()
	if n >= 2 and int(hits[n - 1]) == kind and time - float(hits[n - 2]) < 0.15:
		return
	hits.append(time)
	hits.append(kind)


# Tree crowns: true (and the disc knocked down) when this step clips a branch.
func _canopy_hit(f: DiscFlightRules.Flight, metres: float) -> bool:
	var key := Vector2i(floori(f.pos.x / TREE_GRID), floori(f.pos.z / TREE_GRID))
	for i: int in _tree_grid.get(key, []):
		var tree: Array = _trees[i]
		var shape: Dictionary = tree[4]
		var touch := DiscFlightRules.Canopy.NONE
		if not shape.is_empty():  # the branches and leaf clumps actually drawn (D-091)
			touch = DiscFlightRules.canopy_contact((tree[3] as Transform3D) * f.pos, shape,
				DiscFlightRules.DISC_RADIUS_M / float(tree[1]))
		elif DiscFlightRules.in_canopy(f.pos, tree[0], tree[1], tree[2]):
			touch = DiscFlightRules.Canopy.LEAVES
		if touch == DiscFlightRules.Canopy.NONE:
			continue
		if touch == DiscFlightRules.Canopy.LEAVES and _rng.randf() >= DiscFlightRules.canopy_hit_chance(metres, tree[2], _t):
			return false
		var slow: Array = _t.canopy_slow
		var speed := f.vel.length() * _rng.randf_range(float(slow[0]), float(slow[1]))
		var kick := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 0.3), _rng.randf_range(-1.0, 1.0)) * 0.9
		f.vel = (f.vel.normalized() + kick).normalized() * speed
		f.roll += _rng.randf_range(-0.6, 0.6)
		return true
	return false


# Planted trees near the course from the loaded cells' vegetation (base, height = instance scale), bucketed by crown.
func _gather_trees(c: DiscCourse) -> void:
	_trees_dirty = false
	_trees.clear()
	_tree_grid.clear()
	var streamer := get_tree().get_first_node_in_group("world_streamer")
	if streamer == null:
		return
	var area := c.bounds().grow(40.0)
	for cell: Vector2i in streamer.near_loaded:
		if not streamer.grid.rect_of(cell).intersects(area):
			continue
		var veg: Node = streamer.near_loaded[cell].get_node_or_null("Vegetation")
		if veg == null:
			continue
		for mmi in veg.get_children():
			if not (mmi is MultiMeshInstance3D and str(mmi.name).begins_with("tree_")):
				continue
			var bare := str(mmi.name).begins_with("tree_bare")
			var mm: MultiMesh = mmi.multimesh
			var shape: Dictionary = mm.mesh.get_meta("tree_shape", {}) if mm.mesh else {}
			var reach := DiscFlightRules.canopy_reach(shape) if not shape.is_empty() else 0.42
			for i in mm.instance_count:
				var xf: Transform3D = mmi.global_transform * MeshPlaces.at(mm, i)
				if not area.has_point(_flat(xf.origin)):
					continue
				var h := xf.basis.y.length()
				var idx := _trees.size()
				_trees.append([xf.origin, h, bare, xf.affine_inverse(), shape])
				var r := reach * h
				for gx in range(floori((xf.origin.x - r) / TREE_GRID), floori((xf.origin.x + r) / TREE_GRID) + 1):
					for gz in range(floori((xf.origin.z - r) / TREE_GRID), floori((xf.origin.z + r) / TREE_GRID) + 1):
						var k := Vector2i(gx, gz)
						if not _tree_grid.has(k):
							_tree_grid[k] = []
						_tree_grid[k].append(idx)


func _on_cell_loaded(cell: Vector2i, streamer: Node) -> void:
	var c := course_node()
	if c != null and streamer.grid.rect_of(cell).intersects(c.bounds().grow(40.0)):
		_trees_dirty = true


func _sender_player() -> Node:
	if not multiplayer.is_server():
		return null
	var peer := multiplayer.get_remote_sender_id()
	if peer == 0:
		peer = multiplayer.get_unique_id()
	var p := _player(peer)
	return null if p == null or p.health.is_dead() else p


func _player(peer: int) -> Node:
	for p in get_tree().get_nodes_in_group("players"):
		if "disc" in p and p.peer_id == peer:  # people, not Bonk
			return p
	return null


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _duration(path: PackedVector3Array) -> float:
	return maxf(0.0, path.size() - 1) / float(_t.sample_hz)


# --- every peer -------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _sync_card(active: bool, course_id: String, new_card: Dictionary, new_turn: int) -> void:
	round_active = active
	round_course = course_id
	card = new_card
	turn = new_turn
	for peer: int in _visual.keys():  # a disc teed off a new hole, or a player out of the round: put it away
		var e: Dictionary = card.get(peer, {})
		if (e.is_empty() or e.left or int(e.throws) == 0) and not is_flying(peer):
			_visual[peer].node.visible = false
			_visual[peer].tracer.visible = false
	card_changed.emit()


@rpc("authority", "call_local", "reliable")
func _set_wind(new_wind: Vector2, announce: bool) -> void:
	wind = new_wind
	if announce and round_active and not my_entry().is_empty():
		_toast("Wind shift: %d mph from the %s" % [roundi(wind.length() / DiscFlightRules.MPH), DiscFlightRules.wind_from(wind)])


@rpc("authority", "call_local", "reliable")
func _say_turn(peer: int) -> void:
	if peer == 0 or my_entry().is_empty() or not card.has(peer):
		return
	var e: Dictionary = card[peer]
	var where := "on the tee" if int(e.get("throws", 0)) == 0 else "away"
	_toast("Your throw (%s)" % where if peer == multiplayer.get_unique_id() else "%s is throwing (%s)" % [player_label(peer), where])


@rpc("authority", "call_local", "reliable")
func _ace(peer: int, disc_id: String, path: PackedVector3Array, rolls: PackedFloat32Array, style_id: String, hole: int, ft: int) -> void:
	var c := course_node()
	if c == null:
		return
	if _replay == null:
		_replay = AceReplay.new()
		add_child(_replay)
	var who := player_label(peer)
	var hole_text := DiscGolfRules.hole_label(c.course, hole)
	_replay.play(path, rolls, DiscMesh.mesh(disc_id), float(DiscFlightRules.style(style_id).get("hand", 1.0)), c.basket_position(hole),
		"%s ACED HOLE %s  -  %d ft" % ["YOU" if who == "You" else who.to_upper(), hole_text, ft],
		"%s  -  hole %s  -  %d ft  -  %s" % [who, hole_text, ft, ItemDB.get_item(disc_id).get("name", disc_id)])


@rpc("authority", "call_local", "reliable")
func _play(peer: int, disc_id: String, path: PackedVector3Array, rolls: PackedFloat32Array, style_id: String,
		hits: PackedFloat32Array) -> void:
	if not _visual.has(peer):
		var mi := MeshInstance3D.new()
		add_child(mi)
		var line := DiscTracer.new()
		add_child(line)
		_visual[peer] = {"node": mi, "tracer": line}
	var v: Dictionary = _visual[peer]
	var lead := 0.0
	var thrower := _player(peer)
	if thrower and thrower.is_local and "disc" in thrower:  # your own swing is already under way (D-117)
		lead = minf(thrower.disc.time_to_release(), MAX_THROW_LEAD)
	elif thrower and "body" in thrower:  # everyone else sees the swing (D-082 / D-117)
		lead = minf(thrower.body.start_throw(style_id, disc_id), MAX_THROW_LEAD)
	v.node.mesh = DiscMesh.mesh(disc_id)
	v.node.visible = lead <= 0.0  # it's in their hand until the release
	v.tracer.show_path(path)
	v.path = path
	v.rolls = rolls
	v.t = -lead
	var st := DiscFlightRules.style(style_id)
	v.hand = float(st.get("hand", 1.0))
	v.spin = float(st.get("spin", 1.0))
	v.hits = hits
	v.hit_i = 0


# Course records changed: update this course's board(s) (D-082).
@rpc("authority", "call_local", "reliable")
func _sync_records(course_id: String, rec: Dictionary) -> void:
	records[course_id] = rec
	var course: Dictionary = DiscGolfRules.courses().get(course_id, {})
	if course.is_empty():
		return
	var text := DiscRecordsRules.board_text(rec, course)
	for b in get_tree().get_nodes_in_group("record_boards"):
		if str(b.get_meta("course_id", "")) == course_id:
			b.text = text


# The disc went in the water: it shows at the drop spot on the shore (D-082).
@rpc("authority", "call_local", "reliable")
func _water_drop(peer: int, drop: Vector3) -> void:
	if not _visual.has(peer):
		return
	var v: Dictionary = _visual[peer]
	v.node.global_position = drop
	v.node.basis = Basis()
	v.node.visible = true
	v.path = PackedVector3Array([drop, drop])
	v.rolls = PackedFloat32Array([0.0, 0.0])
	v.t = 99.0
	v.hits = PackedFloat32Array()
	v.hit_i = 0


@rpc("authority", "call_local", "reliable")
func _say(text: String) -> void:
	_toast(text)


# Like _say, with {p} = that player's name as each peer calls them ("You" or their character name).
@rpc("authority", "call_local", "reliable")
func _say_p(peer: int, text: String) -> void:
	_toast(text.replace("{p}", player_label(peer)))


func _toast(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.show_toast(text, TOAST_SECONDS)


func _process(delta: float) -> void:
	for peer: int in _visual:
		var v: Dictionary = _visual[peer]
		if not v.has("path"):
			continue
		if float(v.t) < 0.0:  # still in the thrower's hand (D-082)
			v.t = float(v.t) + delta
			v.node.visible = float(v.t) >= 0.0
			continue
		if not v.node.visible:
			continue
		var path: PackedVector3Array = v.path
		var dur := _duration(path)
		if v.tracer.visible and float(v.t) >= dur:  # the line stays until the thrower walks up to the disc
			var thrower := _player(peer)
			if thrower and _flat(thrower.global_position).distance_to(_flat(path[path.size() - 1])) <= float(_t.lie_radius_m):
				v.tracer.visible = false
		if float(v.t) >= dur + 1.0:
			continue
		v.t = float(v.t) + delta
		v.tracer.set_progress(clampf(float(v.t) / dur, 0.0, 1.0) if dur > 0.0 else 1.0)
		var k := clampf(float(v.t) / dur, 0.0, 1.0) * (path.size() - 1) if dur > 0.0 else float(path.size() - 1)
		var i := mini(int(k), path.size() - 2) if path.size() > 1 else 0
		var a := path[i]
		var b := path[mini(i + 1, path.size() - 1)]
		var w := clampf(k - i, 0.0, 1.0)
		var rolls: PackedFloat32Array = v.rolls
		var roll := lerpf(rolls[i], rolls[mini(i + 1, rolls.size() - 1)], w)
		var dir := Vector3(b.x - a.x, 0.0, b.z - a.z)
		var yaw: float = atan2(-dir.x, -dir.z) if dir.length() > 0.001 else v.node.rotation.y
		var moving := float(v.t) < dur
		v.node.global_position = a.lerp(b, w)
		var hits: PackedFloat32Array = v.hits
		while int(v.hit_i) + 1 < hits.size() and float(v.t) >= hits[int(v.hit_i)]:
			Sfx.play_at(HIT_SOUNDS[int(hits[int(v.hit_i) + 1])], v.node.global_position)
			v.hit_i = int(v.hit_i) + 2
		if not moving:  # lies flat - upside down if it came down past vertical (tomahawk, D-117)
			roll = PI if absf(rolls[rolls.size() - 1]) > PI * 0.5 else 0.0
		v.node.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, -roll) \
			* Basis(Vector3.UP, float(v.t) * 40.0 * float(v.hand) * float(v.get("spin", 1.0)) if moving else 0.0)


# D-202: is this peer playing here (no weapons meanwhile)?
func has_player(peer: int) -> bool:
	return round_active and card.has(peer)
