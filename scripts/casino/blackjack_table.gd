# BlackjackTable - D-200 a blackjack table on the casino floor (CasinoTable): five seats round the curved side (two
# kept by AI patrons), a dealer behind the straight side. Host: while anyone sits, rounds run: bet window
# (bet_seconds, AI patrons bet too) -> the deal one card at a time (deal_seconds) -> each seat acts in turn (AI by
# basic strategy, people with Hit / Stand / Double within act_seconds, else stand) -> the dealer draws -> payouts
# (chips onto the winners' inventories) -> next round. Rules: BlackjackRules. Every peer: the dealer's hand takes cards out of
# the shoe to their spots (TableCards), bets slide from a player's stack to the circle and on to whoever wins them
# (TableChips), a small tag at the cards shows the total, one at the rail the name; people react to what they get (D-216).
# The dealer's hole card stays face down (the state sent to peers hides it) until the dealer plays.
# Depends on: CasinoTable, CasinoKit, CasinoMesh, TableCards, TableChips, TableDemo, CrowdStage, BlackjackRules, Cards.
class_name BlackjackTable
extends CasinoTable

const FELT_Y := 0.9
const SEAT_R := 1.5
const SPOT_R := 0.82
const SIT_R := 1.4
const SHOE := Vector3(0.6, FELT_Y + 0.03, -0.1)
const DISCARD := Vector3(-0.62, FELT_Y + 0.004, -0.16)
const RACK := Vector3(-0.17, FELT_Y + 0.012, -0.27)
const EDGE_C := Vector2(0, -0.3)  # the curved rail's centre

static var _mesh: ArrayMesh

var state: Dictionary = {}     # synced (no shoe; dealer hole hidden)
var _s: Dictionary = {}        # host: the full state
var _t: Dictionary
var _rng := RandomNumberGenerator.new()
var _timer := 0.0
var _deal: Array = []          # host: who gets the next cards
var _bet_local := 2
var view: Dictionary = {}      # what is shown (state, or the patrons' own rounds)
var _demo: RefCounted = null
var _was_real := true
var _felt := TableCards.new()
var _chips := TableChips.new()
var _names: Array[Label3D] = []
var _totals: Array[Label3D] = []
var _dealer_label: Label3D
var _turn_ring: MeshInstance3D
var _patron := {}              # seat -> index in crowd
var _shown_phase := ""
var _shown_bets := [0, 0, 0, 0, 0]
var _shown_turn := -9
var _stack := [0, 0, 0, 0, 0]  # what lies in front of a patron (looks only)


func _seat_points() -> Array:
	var out := []
	for i in 5:
		var a := lerpf(deg_to_rad(155.0), deg_to_rad(25.0), i / 4.0)
		out.append(Vector3(cos(a) * SEAT_R, 0.0, sin(a) * SEAT_R))
	return out


func _dir(i: int) -> Vector3:
	var a := lerpf(deg_to_rad(155.0), deg_to_rad(25.0), i / 4.0)
	return Vector3(cos(a), 0.0, sin(a))


func _sitter(i: int) -> Dictionary:
	var p := _dir(i) * SIT_R
	return {"pos": p, "yaw": atan2(p.x, p.z), "seat_h": 0.64, "foot_h": 0.22, "table_h": FELT_Y + 0.04, "act": "sit_play",
		"table_ahead": Vector2(p.x, p.z).distance_to(EDGE_C) - 1.26, "aim": _dir(i) * 0.12 + Vector3(0, FELT_Y - 0.05, 0), "gaze": Vector3(0, FELT_Y + 0.1, -0.1)}


# Where seat i keeps its own chips.
func _home(i: int) -> Vector3:
	var d := _dir(i)
	return d * 0.76 + Vector3(-d.z, 0, d.x) * 0.2 + Vector3(0, FELT_Y, 0)


func _spot(i: int) -> Vector3:
	return _dir(i) * SPOT_R + Vector3(0, FELT_Y, 0)


func _seat_label(i: int) -> String:
	return "Play blackjack (seat %d)" % (i + 1)


func _seat_free(i: int) -> bool:
	return int(peers[i]) == 0 and not CasinoKit.ints(_t.get("ai_seats", [])).has(i)


func _build() -> void:
	_t = BlackjackRules.tuning()
	_rng.randomize()
	_bet_local = int(_t.min_bet)
	if _mesh == null:
		var sts := CasinoMesh.tools(["print_blackjack", "rail", "wood", "black", "brass", "leather", "drink"])
		var outline := CasinoMesh.arc_pts(EDGE_C, 1.17, 0.0, PI, 28)
		CasinoMesh.slab(sts.print_blackjack, outline, FELT_Y - 0.02, FELT_Y)
		CasinoMesh.sweep(sts.rail, CasinoMesh.arc_pts(EDGE_C, 1.23, 0.0, PI, 28), FELT_Y, 0.085, 0.045, false, 12)
		CasinoMesh.sweep(sts.brass, CasinoMesh.arc_pts(EDGE_C, 1.145, 0.0, PI, 28), FELT_Y + 0.004, 0.008, 0.006, false, 6)
		CasinoMesh.box(sts.wood, Vector3(-1.3, FELT_Y - 0.07, -0.37), Vector3(1.3, FELT_Y + 0.012, -0.3))
		CasinoMesh.slab(sts.wood, CasinoMesh.arc_pts(EDGE_C, 1.22, 0.0, PI, 28), FELT_Y - 0.1, FELT_Y - 0.03)
		CasinoMesh.apron(sts.wood, sts.brass, CasinoMesh.arc_pts(EDGE_C, 1.19, 0.0, PI, 28), FELT_Y - 0.1, false)
		CasinoMesh.lathe(sts.wood, Vector3(0, 0, 0.12), PackedVector2Array([Vector2(0.5, 0.0), Vector2(0.5, 0.05), Vector2(0.42, 0.09), Vector2(0.24, 0.2),
			Vector2(0.2, 0.42), Vector2(0.27, 0.66), Vector2(0.42, 0.8)]), 20)
		CasinoMesh.sweep(sts.brass, CasinoMesh.arc_pts(Vector2(0, 0.12), 0.46, 0.0, TAU, 24), 0.055, 0.012, 0.012, false, 6)
		CasinoMesh.box(sts.black, Vector3(0.55, FELT_Y, -0.28), Vector3(0.72, FELT_Y + 0.075, 0.0))  # the shoe
		CasinoMesh.box(sts.black, Vector3(0.545, FELT_Y, 0.0), Vector3(0.725, FELT_Y + 0.03, 0.05))
		CasinoMesh.box(sts.black, Vector3(-0.72, FELT_Y, -0.26), Vector3(-0.54, FELT_Y + 0.003, -0.05))  # discards
		CasinoMesh.box(sts.black, Vector3(-0.73, FELT_Y, -0.27), Vector3(-0.72, FELT_Y + 0.05, -0.05))
		CasinoMesh.box(sts.black, Vector3(-0.34, FELT_Y, -0.29), Vector3(0.34, FELT_Y + 0.01, -0.2))  # the chip rack
		CasinoMesh.box(sts.brass, Vector3(-0.35, FELT_Y, -0.2), Vector3(0.35, FELT_Y + 0.02, -0.193))
		for i in 5:
			var p := _dir(i) * SIT_R
			CasinoMesh.stool(sts.brass, sts.leather, p, Vector2(-p.x, -p.z), 0.64)
			var a := lerpf(deg_to_rad(146.0), deg_to_rad(16.0), i / 4.0)  # between the elbows
			CasinoMesh.cup(sts.brass, sts.black, sts.drink, Vector3(EDGE_C.x + cos(a) * 1.23, FELT_Y + 0.044, EDGE_C.y + sin(a) * 1.23), i in [0, 3])
		_mesh = CasinoMesh.finish(sts)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.5, FELT_Y, 1.5)
	cs.shape = box
	cs.position = Vector3(0, FELT_Y * 0.5, 0.35)
	body.add_child(cs)
	add_child(body)
	add_child(_felt)
	add_child(_chips)
	_felt.shoe = SHOE
	_felt.discard = DISCARD
	for k in 4:  # the house's money
		_chips.put("rack%d" % k, [1400, 400, 90, 14][k], RACK + Vector3(k * 0.125 - 0.06, 0, 0.02), true)
	for i in 5:
		_names.append(CasinoKit.tag(self, _dir(i) * 1.12 + Vector3(0, FELT_Y + 0.15, 0), 0.036, 6.0))
		_totals.append(CasinoKit.tag(self, _dir(i) * 0.55 + Vector3(0, FELT_Y + 0.075, 0), 0.036, 6.0))
	_dealer_label = CasinoKit.tag(self, Vector3(0.0, FELT_Y + 0.075, 0.02), 0.03, 6.0)
	_turn_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.066
	tm.outer_radius = 0.076
	tm.rings = 32
	tm.ring_segments = 6
	_turn_ring.mesh = tm
	_turn_ring.material_override = CasinoKit.mat("glow")
	_turn_ring.scale.y = 0.2
	_turn_ring.visible = false
	add_child(_turn_ring)
	var cast: Dictionary = people_data().blackjack
	var n := int(str(name)) if str(name).is_valid_int() else maxi(int(str(name).get_slice("_", str(name).get_slice_count("_") - 1)), 0)
	_dealer_i = add_npc(Vector3(0, 0, -0.7), PI, str((cast.dealers as Array)[n % (cast.dealers as Array).size()]), "deal",
		{"table_h": FELT_Y, "table_ahead": 0.33, "gaze": Vector3(0, FELT_Y + 0.25, 0.9), "kind": "dealer", "staff": true})
	var guests: Array = cast.patrons[n % (cast.patrons as Array).size()]
	for i: int in _t.ai_seats:
		var more := _sitter(i)
		more.erase("pos")
		more.erase("yaw")
		more.erase("aim")
		more.erase("act")
		more.merge({"kind": "card_player", "speaker": ["Lou", "Dee", "Marv", "June", "Ray"][i % 5]})
		_patron[i] = add_npc(_sitter(i).pos, float(_sitter(i).yaw), str(guests[_patron.size() % guests.size()]), "sit_play", more)
		_stack[i] = 60 + absi(hash(str(get_path()) + str(i))) % 180
	if multiplayer.is_server():
		_s = BlackjackRules.new_table(_t, _rng)
		for i: int in _t.ai_seats:
			_s.seats[i].who = -1
			_s.seats[i].name = ["Lou", "Dee", "Marv", "June", "Ray"][i % 5]
	state = _public(_s) if not _s.is_empty() else {}


# --- host ------------------------------------------------------------------------------------------------------------

func _public(s: Dictionary) -> Dictionary:
	var out := {"phase": s.phase, "seats": s.seats.duplicate(true), "dealer": (s.dealer as Array).duplicate(),
		"turn": s.turn, "msg": s.msg, "timer": _timer}
	if not bool(s.hole_shown) and (out.dealer as Array).size() >= 2:
		out.dealer[1] = 52
	return out


func _publish() -> void:
	state = _public(_s)
	_sync.rpc(state)


@rpc("authority", "call_local", "reliable")
func _sync(st: Dictionary) -> void:
	state = st


func _sync_to(peer: int) -> void:
	_sync.rpc_id(peer, state)


func _on_sit(peer: int, i: int) -> void:
	_s.seats[i].who = peer
	_s.seats[i].name = CasinoKit.name_of(get_tree(), peer)
	if _s.phase == "bet" and _timer <= 0.0:
		_timer = float(_t.bet_seconds)
	_publish()


func _on_stand(_peer: int, i: int) -> void:
	_s.seats[i].who = 0
	_s.seats[i].name = ""
	if int(_s.turn) == i:
		BlackjackRules.act(_s, i, "stand")
	_publish()


func _humans() -> bool:
	for p: int in peers:
		if p != 0:
			return true
	return false


@rpc("any_peer", "call_local", "reliable")
func request_bet(amount: int) -> void:
	var p := _sender()
	if p == null or _s.phase != "bet":
		return
	var i := peers.find(int(p.peer_id))
	if i < 0 or int(_s.seats[i].bet) > 0:
		return
	amount = clampi(amount, int(_t.min_bet), int(_t.max_bet))
	if not CasinoKit.take(p, amount):
		toast(int(p.peer_id), "Not enough chips - buy some at the cage")
		return
	_s.seats[i].bet = amount
	var all_in := true
	for k in peers.size():
		if int(peers[k]) != 0 and int(_s.seats[k].bet) == 0:
			all_in = false
	if all_in:
		_timer = minf(_timer, 1.0)
	_publish()


@rpc("any_peer", "call_local", "reliable")
func request_act(kind: String) -> void:
	var p := _sender()
	if p == null or _s.phase != "play":
		return
	var i := peers.find(int(p.peer_id))
	if i < 0 or int(_s.turn) != i:
		return
	if kind == "double":
		if not BlackjackRules.can_double(_s, i) or not CasinoKit.take(p, int(_s.seats[i].bet)):
			return
	BlackjackRules.act(_s, i, kind)
	_timer = float(_t.act_seconds)
	_publish()


func _host_tick(delta: float) -> void:
	if _s.is_empty():
		return
	_timer -= delta
	match str(_s.phase):
		"bet":
			if not _humans():
				_timer = 0.0
				return
			if _timer > 0.0:
				return
			var any_human_bet := false
			for i in peers.size():
				if int(peers[i]) != 0 and int(_s.seats[i].bet) > 0:
					any_human_bet = true
			if not any_human_bet:
				_timer = float(_t.bet_seconds)
				_s.msg = "Place your bets"
				_publish()
				return
			for i: int in _t.ai_seats:
				_s.seats[i].bet = _rng.randi_range(int(_t.ai_bet[0]), int(_t.ai_bet[1]))
			_s.phase = "deal"
			_s.msg = "Dealing"
			_deal = BlackjackRules.deal_order(_s)
			_timer = 0.3
			_publish()
		"deal":
			if _timer > 0.0:
				return
			if _deal.is_empty():
				BlackjackRules.start_play(_s)
				_timer = float(_t.act_seconds) if _turn_human() else 1.0
				if int(_s.turn) < 0:
					_s.phase = "dealer"
					_s.hole_shown = true
				_publish()
				return
			BlackjackRules.deal_to(_s, int(_deal.pop_front()))
			_timer = float(_t.deal_seconds)
			_publish()
		"play":
			var i := int(_s.turn)
			if i < 0:
				return
			if int(_s.seats[i].who) == -1 or int(peers[i]) == 0:
				if _timer <= 0.0:
					var up: int = _s.dealer[0]
					BlackjackRules.act(_s, i, BlackjackRules.ai_action(_s.seats[i].hand, up) if int(_s.seats[i].who) == -1 else "stand")
					_timer = float(_t.act_seconds) if _turn_human() else 0.9
					_publish()
			elif _timer <= 0.0:
				BlackjackRules.act(_s, i, "stand")
				_timer = float(_t.act_seconds) if _turn_human() else 0.9
				_publish()
			if str(_s.phase) == "dealer":
				_timer = 0.8
		"dealer":
			if _timer > 0.0:
				return
			if BlackjackRules.dealer_draws(_s, _t):
				BlackjackRules.deal_to(_s, -1)
				_timer = float(_t.deal_seconds) + 0.3
				_publish()
				return
			BlackjackRules.settle(_s, _t)
			for i in peers.size():
				if int(peers[i]) != 0 and int(_s.seats[i].paid) > 0:
					CasinoKit.give(CasinoKit.player(get_tree(), int(peers[i])), int(_s.seats[i].paid))
			var d := Cards.bj_total(_s.dealer).x
			_s.msg = "Dealer busts" if d > 21 else "Dealer has %d" % d
			_timer = float(_t.settle_seconds)
			_publish()
		"done":
			if _timer > 0.0:
				return
			BlackjackRules.new_round(_s, _t, _rng)
			_timer = float(_t.bet_seconds)
			_publish()


func _turn_human() -> bool:
	var i := int(_s.turn)
	return i >= 0 and int(peers[i]) != 0


# --- every peer ----------------------------------------------------------------------------------------------------

func _local_tick(delta: float) -> void:
	if state.is_empty():
		return
	var me := CasinoKit.local_player(get_tree())
	if me == null or me.global_position.distance_to(global_position) > 26.0:
		return
	_choose_view(delta)
	_felt.dealer = crowd.person(_dealer_i)
	for i in 5:
		var st: Dictionary = view.seats[i]
		var a := lerpf(deg_to_rad(155.0), deg_to_rad(25.0), i / 4.0)
		var d := _dir(i)
		_felt.lay(str(i), st.hand, d * (SPOT_R - 0.17) + Vector3(0, FELT_Y + 0.002, 0),
			Vector3(-d.z, 0, d.x) * -0.021 + d * -0.026 + Vector3(0, 0.0007, 0), a)
		var res := str(st.result)
		var tot := Cards.bj_total(st.hand).x if not (st.hand as Array).is_empty() else 0
		_totals[i].text = "" if tot == 0 else (str(tot) if res == "" else "%d  %s" % [tot, res])
		_totals[i].modulate = Color(1, 0.86, 0.45) if int(view.turn) == i or int(st.paid) > int(st.bet) else (Color(0.75, 0.72, 0.68) if res != "" else Color.WHITE)
		_names[i].text = "" if i == my_seat() or int(st.who) == 0 else str(st.name)  # your own seat: the HUD says it
	_felt.lay("d", view.dealer, Vector3(-0.11, FELT_Y + 0.002, -0.08), Vector3(0.071, 0.0, 0.0), PI * 0.5)
	var shown: Array = (view.dealer as Array).filter(func(c: int) -> bool: return c < 52)
	_dealer_label.text = str(Cards.bj_total(shown).x) if not shown.is_empty() else ""
	_felt.tick(delta)
	_money(me)
	_chips.tick(delta)
	_moods()


# Bets, wins and losses as chips on the move (once per change of the synced state).
func _money(me: Node) -> void:
	var phase := str(view.phase)
	var settled := phase == "done" and _shown_phase != "done" and _shown_phase != ""
	var fresh := _shown_phase == ""
	for i in 5:
		var st: Dictionary = view.seats[i]
		var own := int(_stack[i]) if _patron.has(i) else (CasinoKit.chips(me) if i == my_seat() else (80 if int(st.who) > 0 else 0))
		var bet := int(st.bet)
		var was := int(_shown_bets[i])
		if bet > was and phase != "done":
			if fresh:
				_chips.put("bet%d" % i, bet, _spot(i))
			else:
				var late := 0.0 if int(st.who) > 0 else 0.15 + 0.35 * ((i * 7) % 3)
				_chips.move(bet - was, _home(i), _spot(i), 0.45, late, "bet%d" % i, bet)
				_put_hand(i, _home(i), _spot(i))
				if _patron.has(i):
					_stack[i] = maxi(int(_stack[i]) - (bet - was), 12)
		elif bet == 0 and was > 0 and phase != "done":
			_chips.put("bet%d" % i, 0, _spot(i))
		_shown_bets[i] = bet
		if settled and bet > 0:
			var paid := int(st.paid)
			_chips.put("bet%d" % i, 0 if paid == 0 else bet, _spot(i))
			if paid == 0:
				_chips.move(bet, _spot(i), RACK, 0.55, 0.5 + i * 0.12)
			else:
				if paid > bet:
					_chips.move(paid - bet, RACK, _spot(i) + _dir(i).rotated(Vector3.UP, 0.5) * 0.07, 0.5, 0.5 + i * 0.25, "won%d" % i, paid - bet)
				if _patron.has(i):
					_stack[i] = mini(int(_stack[i]) + paid, 400)
		elif _shown_phase == "done" and phase != "done":  # they take what they won
			var won := _chips.shown("won%d" % i)
			_chips.put("won%d" % i, 0, _spot(i))
			if was > 0 and (won > 0 or _chips.shown("bet%d" % i) > 0):
				_chips.put("bet%d" % i, 0, _spot(i))
				_chips.move(was + won, _spot(i), _home(i), 0.5)
				_put_hand(i, _spot(i), _home(i))
		_chips.put("own%d" % i, own, _home(i), true)
	if settled and _felt.dealer:
		_felt.dealer.from = to_global(RACK)
		_felt.dealer.point = to_global(Vector3(0, FELT_Y, 0.4))
		_felt.dealer.react("sweep")


func _put_hand(i: int, from: Vector3, to: Vector3) -> void:
	var p := at_seat(i, int(_patron.get(i, -1)))
	if p:
		p.from = to_global(from)
		p.point = to_global(to)
		p.react("push")


# Faces and hands: what a hand did to people.
func _moods() -> void:
	var phase := str(view.phase)
	var turn := int(view.turn)
	if phase == "play" and turn != _shown_turn and turn >= 0:
		var p := at_seat(turn, int(_patron.get(turn, -1)))
		if p and _patron.has(turn):
			p.react(["tap", "chin", "wave_off", "tap"][randi() % 4])
		for k: int in _patron:
			var q := crowd.person(int(_patron[k]))
			if q:
				q.watch(to_global(_spot(turn)), 2.5)
		if _felt.dealer:
			_felt.dealer.watch(to_global(_dir(turn) * SIT_R + Vector3(0, 1.4, 0)), 3.0)
	_shown_turn = turn
	if phase != _shown_phase and phase == "done" and _shown_phase != "":
		for i in 5:
			var st: Dictionary = view.seats[i]
			var p := at_seat(i, int(_patron.get(i, -1)))
			if p == null or int(st.bet) <= 0:
				continue
			var gain := int(st.paid) - int(st.bet)
			if i == my_seat() and gain != 0:
				tell("big_win" if gain >= 50 else ("win" if gain > 0 else ("bust" if str(st.result) == "Bust" else "lose")))
			if str(st.result) == "Blackjack!":
				p.react("cheer", 2.4)
				CrowdStage.shout(get_tree(), p.global_position + Vector3.UP, "clap", 5.0, 0.6, p)
			elif gain > 0:
				p.react(["fist_pump", "laugh", "cheer"][randi() % 3], 1.4)
			elif gain < 0:
				p.react(["groan", "shrug", "groan"][randi() % 3])
	_ring(phase, turn)
	_shown_phase = phase


func _ring(phase: String, turn: int) -> void:
	_turn_ring.visible = phase == "play" and turn >= 0
	if _turn_ring.visible:
		_turn_ring.position = _spot(turn) + Vector3(0, 0.002, 0)


# What is shown: the real game while a player sits here, else the patrons' own rounds (TableDemo).
func _choose_view(delta: float) -> void:
	var real := peers.any(func(p: int) -> bool: return p != 0)
	if real != _was_real:
		_was_real = real
		_demo = null if real else TableDemo.Blackjack.new(_t, (state.seats as Array).map(func(s: Dictionary) -> String: return str(s.name)))
		_chips.clear(["bet", "won", "pot"])
		_shown_bets.fill(0)
		_shown_phase = "bet"
	if _demo:
		_demo.tick(delta)
		view = _demo.state
	else:
		view = state


func _hud_update(h: CasinoHud, seat: int) -> void:
	var me := CasinoKit.local_player(get_tree())
	var chips := CasinoKit.chips(me)
	var st: Dictionary = state.seats[seat]
	var lines := str(state.msg)
	var buttons := []
	var bet_v := -1
	match str(state.phase):
		"bet":
			if int(st.bet) == 0:
				bet_v = _bet_local
				buttons.append(["place", "Place bet", chips >= _bet_local])
				lines += "  (%d to %d)" % [int(_t.min_bet), int(_t.max_bet)]
			else:
				lines += "  -  %d on the circle" % int(st.bet)
		"play":
			if int(state.turn) == seat:
				var two := (st.hand as Array).size() == 2
				buttons = [["hit", "Hit", true], ["stand", "Stand", true], ["double", "Double", two and chips >= int(st.bet)]]
				lines = "Your move: %d" % Cards.bj_total(st.hand).x
	if not (st.hand as Array).is_empty() and str(state.phase) != "play":
		lines += "   you: %d %s" % [Cards.bj_total(st.hand).x, str(st.result)]
	h.keep_clear = 0.4
	h.show_panel("Blackjack", lines, chips, bet_v, buttons)


func _on_button(id: String) -> void:
	var steps: Array = CasinoKit.ints(_t.bet_steps)
	var mine := seats.body(my_seat())
	if mine and id in ["hit", "stand"]:
		mine.react("tap" if id == "hit" else "wave_off")
	match id:
		"bet+":
			var k := steps.find(_bet_local)
			_bet_local = int(steps[mini(k + 1, steps.size() - 1)])
		"bet-":
			var k := steps.find(_bet_local)
			_bet_local = int(steps[maxi(k - 1, 0)])
		"place":
			request_bet.rpc_id(1, _bet_local)
		"hit", "stand", "double":
			request_act.rpc_id(1, id)
