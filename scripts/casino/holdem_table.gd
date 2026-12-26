# HoldemTable - D-200 the casino's Texas Hold'em table (CasinoTable): six seats round an oval table, a dealer at the
# head. AI players fill every seat nobody sits in (a person sitting down takes the seat over at once - its AI folds),
# so one player alone gets a full table; friends sit at the same table. Hands only run while at least one person
# sits. Host: HoldemRules deals and judges; AI acts after a short think, people get act_seconds (then check / fold);
# streets are dealt with a pause; a person's stack IS their chip count (bets come off the inventory as they go in,
# winnings go back on). Each peer gets its own copy of the state with other players' hole cards hidden until a
# showdown shows them. Every peer: cards dealt by the dealer's hand (TableCards), stacks, bets and the pot as chips that
# move (TableChips), a small tag per seat (name, stack), the dealer button, people who peek, push, fold and curse (D-216).
# Depends on: CasinoTable, CasinoKit, CasinoMesh, TableCards, TableChips, TableDemo, CrowdStage, HoldemRules, Cards.
class_name HoldemTable
extends CasinoTable

const FELT_Y := 0.78
const RX := 1.35
const RZ := 0.85
const DECK := Vector3(-0.98, FELT_Y + 0.02, 0.08)
const MUCK := Vector3(-0.98, FELT_Y + 0.004, -0.14)
const POT := Vector3(0.02, FELT_Y, 0.2)
const SEAT_H := 0.47
const AI_NAMES := ["Doc", "Big Jim", "Tess", "Shorty", "Vee", "Hank", "Lula", "Otis"]

static var _mesh: ArrayMesh

var state: Dictionary = {}
var _s: Dictionary = {}
var _t: Dictionary
var _rng := RandomNumberGenerator.new()
var _timer := 0.0
var _last_stack := {}        # host: seat -> the human's stack last reconciled with their chips
var _raise_local := 4
var view: Dictionary = {}      # what is shown (state, or the patrons' own rounds)
var _demo: RefCounted = null
var _was_real := true
var _felt := TableCards.new()
var _chips := TableChips.new()
var _names: Array[Label3D] = []
var _button: MeshInstance3D
var _patron: Array[int] = []
var _cast_as: Array[String] = ["", "", "", "", "", ""]
var _shown_bets := [0, 0, 0, 0, 0, 0]
var _shown_in := [false, false, false, false, false, false]
var _shown_phase := "-"
var _shown_act := -1
var _shown_pot := 0


func _angle(i: int) -> float:
	return PI * 0.5 + TAU * i / 6.0


func _seat_points() -> Array:
	var out := []
	for i in 6:
		var a := _angle(i)
		out.append(Vector3(cos(a) * (RX + 0.55), 0.0, sin(a) * (RZ + 0.55)))
	return out


func _sitter(i: int) -> Dictionary:
	var a := _angle(i)
	var p := Vector3(cos(a) * (RX + 0.43), 0.0, sin(a) * (RZ + 0.43))
	var look := Vector3(cos(a) * RX * 0.45, 0, sin(a) * RZ * 0.25) - p
	return {"pos": p, "yaw": atan2(-look.x, -look.z), "seat_h": SEAT_H, "foot_h": 0.0, "table_h": FELT_Y + 0.04, "act": "sit_play",
		"table_ahead": 0.3, "aim": Vector3(cos(a) * RX * 0.1, FELT_Y - 0.15, sin(a) * RZ * 0.1), "gaze": Vector3(0, FELT_Y + 0.05, 0)}


func _at(i: int, share: float, aside := 0.0) -> Vector3:
	var a := _angle(i)
	return Vector3(cos(a) * RX * share, FELT_Y, sin(a) * RZ * share) + Vector3(-sin(a), 0, cos(a)) * aside


func _seat_label(i: int) -> String:
	return "Play Texas Hold'em (seat %d)" % (i + 1)


func _build() -> void:
	_t = HoldemRules.tuning()
	_rng.randomize()
	if _mesh == null:
		var sts := CasinoMesh.tools(["print_holdem", "rail", "wood", "black", "brass", "leather", "drink"])
		var pts := PackedVector2Array()
		var edge := PackedVector2Array()
		var trim := PackedVector2Array()
		for k in 48:
			var a := TAU * k / 48.0
			pts.append(Vector2(cos(a) * RX, sin(a) * RZ))
			edge.append(Vector2(cos(a) * (RX + 0.07), sin(a) * (RZ + 0.07)))
			trim.append(Vector2(cos(a) * (RX - 0.02), sin(a) * (RZ - 0.02)))
		CasinoMesh.slab(sts.print_holdem, pts, FELT_Y - 0.02, FELT_Y)
		CasinoMesh.slab(sts.wood, edge, FELT_Y - 0.1, FELT_Y - 0.03)
		CasinoMesh.sweep(sts.rail, edge, FELT_Y, 0.085, 0.045, true, 12)
		CasinoMesh.apron(sts.wood, sts.brass, trim, FELT_Y - 0.1, true)
		CasinoMesh.sweep(sts.brass, trim, FELT_Y + 0.003, 0.007, 0.006, true, 6)
		for x: float in [-0.62, 0.62]:
			CasinoMesh.lathe(sts.wood, Vector3(x, 0, 0), PackedVector2Array([Vector2(0.34, 0.0), Vector2(0.34, 0.05), Vector2(0.26, 0.09), Vector2(0.13, 0.17),
				Vector2(0.11, 0.35), Vector2(0.17, 0.55), Vector2(0.3, 0.7)]), 18)
		CasinoMesh.box(sts.black, Vector3(-1.1, FELT_Y, -0.02), Vector3(-0.92, FELT_Y + 0.012, 0.0))
		for i in 6:
			var sit := _sitter(i)
			var look := Vector3.FORWARD.rotated(Vector3.UP, float(sit.yaw))
			CasinoMesh.stool(sts.brass, sts.leather, sit.pos, Vector2(look.x, look.z), SEAT_H, true, 0.0)
			var a := _angle(i) + 0.33
			CasinoMesh.cup(sts.brass, sts.black, sts.drink, Vector3(cos(a) * (RX + 0.07), FELT_Y + 0.044, sin(a) * (RZ + 0.07)), i % 2 == 0)
		_mesh = CasinoMesh.finish(sts)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()  # (Jolt can't stretch a cylinder into the oval)
	box.size = Vector3(RX * 1.85, FELT_Y, RZ * 1.85)
	cs.shape = box
	cs.position.y = FELT_Y * 0.5
	body.add_child(cs)
	add_child(body)
	add_child(_felt)
	add_child(_chips)
	_felt.shoe = DECK
	_felt.discard = MUCK
	_dealer_i = add_npc(Vector3(-RX - 0.4, 0, 0), -PI * 0.5, "dealer_high", "deal",
		{"table_h": FELT_Y, "table_ahead": 0.3, "gaze": Vector3(0.3, FELT_Y + 0.2, 0), "near": 17.0, "kind": "dealer", "staff": true})
	for i in 6:
		_names.append(CasinoKit.tag(self, _at(i, 0.99) + Vector3(0, 0.15, 0), 0.036, 6.0))
		var more := _sitter(i)
		for k: String in ["pos", "yaw", "aim", "act"]:
			more.erase(k)
		more["near"] = 17.0
		more["kind"] = "high_roller"
		_patron.append(add_npc(_sitter(i).pos, float(_sitter(i).yaw), "tweed", "sit_play", more))
	_button = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.03
	bm.bottom_radius = 0.03
	bm.height = 0.007
	bm.radial_segments = 20
	bm.material = CasinoKit.mat("ball")
	_button.mesh = bm
	_button.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_button)
	var d := Label3D.new()
	d.text = "D"
	d.font_size = 48
	d.pixel_size = 0.0008
	d.modulate = Color(0.1, 0.1, 0.12)
	d.outline_size = 0
	d.rotation.x = -PI * 0.5
	d.position.y = 0.0042
	d.visibility_range_end = 4.0
	_button.add_child(d)
	if multiplayer.is_server():
		_s = HoldemRules.new_table(_t)
		for i in 6:
			_ai_into(i)
	state = _view(1)


func _ai_into(i: int) -> void:
	var st: Dictionary = _s.seats[i]
	st.who = -1
	var taken := (_s.seats as Array).map(func(o: Dictionary) -> String: return str(o.name))
	var free := AI_NAMES.filter(func(n: String) -> bool: return not taken.has(n))  # D-216 nobody sits here twice
	st.name = free[_rng.randi() % free.size()]
	st.stack = int(_t.ai_stack)


# --- host ----------------------------------------------------------------------------------------------------------

func _view(peer: int) -> Dictionary:
	if _s.is_empty():
		return {}
	var out := _s.duplicate(true)
	out.erase("deck")
	out["timer"] = _timer
	for i in (out.seats as Array).size():
		var st: Dictionary = out.seats[i]
		if int(st.who) != peer and not bool(st.shown) and not (st.hole as Array).is_empty():
			st.hole = [52, 52] if bool(st.in_hand) else []
	return out


func _publish() -> void:
	_reconcile()
	state = _view(multiplayer.get_unique_id())
	for peer in multiplayer.get_peers():
		_sync.rpc_id(peer, _view(peer))


@rpc("authority", "call_local", "reliable")
func _sync(st: Dictionary) -> void:
	state = st


func _sync_to(peer: int) -> void:
	_sync.rpc_id(peer, _view(peer))


# Human stacks are their chips: move what the table changed onto / off their inventory.
func _reconcile() -> void:
	for i in peers.size():
		var peer := int(peers[i])
		if peer == 0 or not _last_stack.has(i):
			continue
		var d := int(_s.seats[i].stack) - int(_last_stack[i])
		var p := CasinoKit.player(get_tree(), peer)
		if d < 0:
			CasinoKit.take(p, -d)
		elif d > 0:
			CasinoKit.give(p, d)
		_last_stack[i] = int(_s.seats[i].stack)


func _on_sit(peer: int, i: int) -> void:
	var st: Dictionary = _s.seats[i]
	if bool(st.in_hand):
		if int(_s.to_act) == i:
			HoldemRules.act(_s, i, "fold")
		else:
			st.in_hand = false
	st.who = peer
	st.name = CasinoKit.name_of(get_tree(), peer)
	st.stack = CasinoKit.chips(CasinoKit.player(get_tree(), peer))
	_last_stack[i] = int(st.stack)
	if _s.phase == "wait" or _s.phase == "showdown":
		_timer = minf(_timer, 2.0)
	_publish()


func _on_stand(_peer: int, i: int) -> void:
	var st: Dictionary = _s.seats[i]
	if bool(st.in_hand):
		if int(_s.to_act) == i:
			HoldemRules.act(_s, i, "fold")
		else:
			st.in_hand = false
	_reconcile()
	_last_stack.erase(i)
	_ai_into(i)
	st.in_hand = false
	_publish()


@rpc("any_peer", "call_local", "reliable")
func request_act(kind: String, amount: int) -> void:
	var p := _sender()
	if p == null:
		return
	var i := peers.find(int(p.peer_id))
	if i < 0 or int(_s.to_act) != i:
		return
	if HoldemRules.act(_s, i, kind, amount):
		_after_act()


func _after_act() -> void:
	if HoldemRules.street_over(_s):
		_timer = float(_t.deal_seconds) * 2.0
	else:
		_timer = _think_time()
	_publish()


func _think_time() -> float:
	var i := int(_s.to_act)
	if i < 0:
		return 0.5
	if int(_s.seats[i].who) == -1:
		return _rng.randf_range(float(_t.ai_think[0]), float(_t.ai_think[1]))
	return float(_t.act_seconds)


func _humans() -> bool:
	for p: int in peers:
		if p != 0:
			return true
	return false


func _host_tick(delta: float) -> void:
	if _s.is_empty():
		return
	_timer -= delta
	if _timer > 0.0:
		return
	var ph := str(_s.phase)
	if ph == "wait" or ph == "showdown":
		if not _humans():
			if ph == "showdown":
				_s.phase = "wait"
				_s.msg = "Take a seat to play"
				_publish()
			_timer = 1.0
			return
		for i in 6:
			var st: Dictionary = _s.seats[i]
			if int(st.who) == -1 and int(st.stack) < int(_t.big_blind):
				st.stack = int(_t.ai_stack)  # the AI rebuys
			elif int(st.who) > 0:
				st.stack = CasinoKit.chips(CasinoKit.player(get_tree(), int(st.who)))
				_last_stack[i] = int(st.stack)
		if not HoldemRules.can_start(_s, _t):
			_s.msg = "You need at least %d chips - buy some at the cage" % int(_t.big_blind)
			_s.phase = "wait"
			_timer = 2.0
			_publish()
			return
		HoldemRules.start_hand(_s, _t, _rng)
		_timer = float(_t.deal_seconds) * 4.0
		_publish()
		return
	if HoldemRules.hand_over_by_folds(_s) or ph == "showdown_pending":
		HoldemRules.showdown(_s)
		_timer = float(_t.between_hands)
		_publish()
		return
	if HoldemRules.street_over(_s):
		HoldemRules.next_street(_s)
		if str(_s.phase) == "showdown":
			HoldemRules.showdown(_s)
			_timer = float(_t.between_hands) + 2.0
		else:
			_timer = float(_t.deal_seconds) * 2.0 if int(_s.to_act) < 0 else _think_time()
		_publish()
		return
	var i := int(_s.to_act)
	if i < 0:
		return
	if int(_s.seats[i].who) == -1:
		var d: Array = HoldemRules.ai_decide(_s, i, _t, _rng)
		HoldemRules.act(_s, i, str(d[0]), int(d[1]))
	else:
		HoldemRules.act(_s, i, "check" if bool(HoldemRules.legal(_s, i).can_check) else "fold")
	_after_act()


# --- every peer ------------------------------------------------------------------------------------------------------

func _local_tick(delta: float) -> void:
	if state.is_empty():
		return
	var me := CasinoKit.local_player(get_tree())
	if me == null or me.global_position.distance_to(global_position) > 18.0:
		return
	_choose_view(delta)
	_felt.dealer = crowd.person(_dealer_i)
	for i in 6:  # hole cards first: they are dealt first
		var st: Dictionary = view.seats[i]
		var a := _angle(i)
		var base := _at(i, 0.78) + Vector3(0, 0.002, 0)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.036
		_felt.lay(str(i), st.hole if bool(st.in_hand) or bool(st.shown) else [], base - side, side * 2.0 + Vector3(0, 0.0007, 0), a)
	_felt.lay("board", view.board, Vector3(-0.15, FELT_Y + 0.002, -0.05), Vector3(0.075, 0, 0), PI * 0.5)
	_felt.tick(delta)
	_guests()
	_money()
	_chips.tick(delta)
	_moods()


# The bodies belong to the names; a player's seat has no patron.
func _guests() -> void:
	for i in 6:
		var st: Dictionary = view.seats[i]
		if int(st.who) == -1 and _cast_as[i] != str(st.name):
			_cast_as[i] = str(st.name)
			crowd.places[_patron[i]]["speaker"] = _cast_as[i]
			crowd.recast(_patron[i], who(str(people_data().ai_names.get(_cast_as[i], "tweed"))))
		crowd.set_hidden(_patron[i], int(st.who) != -1)
		var act := int(view.to_act) == i
		_names[i].text = "" if i == my_seat() or int(st.who) == 0 else "%s  %d" % [str(st.name), int(st.stack)]  # yours: the HUD
		_names[i].modulate = Color(1, 0.84, 0.4) if act else (Color.WHITE if bool(st.in_hand) else Color(0.6, 0.58, 0.55))
	var b := int(view.button)
	_button.visible = b >= 0
	if b >= 0:
		_button.position = _button.position.lerp(_at(b, 0.72, -0.17) + Vector3(0, 0.0035, 0), 0.08)


func _money() -> void:
	var pot := 0
	for i in 6:
		var st: Dictionary = view.seats[i]
		var bet := int(st.bet)
		var was := int(_shown_bets[i])
		pot += int(st.put) - bet
		_chips.put("own%d" % i, int(st.stack), _at(i, 0.86, 0.17), true)
		if bet > was:
			if _shown_phase == "-":
				_chips.put("bet%d" % i, bet, _at(i, 0.58))
			else:
				_chips.move(bet - was, _at(i, 0.86, 0.17), _at(i, 0.58), 0.4, 0.0, "bet%d" % i, bet)
				_push(i)
		elif bet < was:  # the street is over: into the middle
			_chips.put("bet%d" % i, bet, _at(i, 0.58))
			_chips.move(was - bet, _at(i, 0.58), POT, 0.45, 0.1 + 0.05 * i)
		_shown_bets[i] = bet
	if str(view.phase) == "showdown":
		if _shown_phase != "showdown" and _shown_phase != "-":  # to the winners
			_chips.put("pot", 0, POT)
			for p: Dictionary in view.pots:
				for w: int in p.winners:
					_chips.move(maxi(int(p.amount) / maxi((p.winners as Array).size(), 1), 1), POT, _at(w, 0.8, 0.1), 0.7, 0.9)
			if _felt.dealer:
				_felt.dealer.from = to_global(POT)
				_felt.dealer.point = to_global(Vector3(0.3, FELT_Y, 0.1))
				_felt.dealer.react("push")
	elif pot != _shown_pot:
		_chips.put("pot", pot, POT)
	_shown_pot = pot


func _push(i: int) -> void:
	var p := at_seat(i, _patron[i])
	if p:
		p.from = to_global(_at(i, 0.86, 0.17))
		p.point = to_global(_at(i, 0.6))
		p.react("push")


func _moods() -> void:
	var phase := str(view.phase)
	var act := int(view.to_act)
	if act != _shown_act and act >= 0:
		var p := at_seat(act, _patron[act])
		if p and int(view.seats[act].who) == -1:
			p.react(["peek", "chin", "stack", "peek", "lean_in"][randi() % 5])
		for i in 6:
			var q := crowd.person(_patron[i])
			if q and i != act and randf() < 0.6:
				q.watch(to_global(_sitter(act).pos + Vector3(0, 1.2, 0)), 2.2)
	_shown_act = act
	for i in 6:
		var st: Dictionary = view.seats[i]
		if bool(_shown_in[i]) and not bool(st.in_hand) and phase != "showdown":
			var p := at_seat(i, _patron[i])
			if p:
				p.react(["wave_off", "shrug"][randi() % 2])
		_shown_in[i] = bool(st.in_hand)
	if phase == "showdown" and _shown_phase != "showdown" and _shown_phase != "-":
		var won := []
		for p: Dictionary in view.pots:
			won.append_array(CasinoKit.ints(p.winners))
		var big: bool = (view.pots as Array).any(func(p: Dictionary) -> bool: return int(p.amount) >= 60)
		for i in 6:
			var st: Dictionary = view.seats[i]
			var p := at_seat(i, _patron[i])
			if i == my_seat() and int(st.put) > 0:
				tell(("big_win" if big else "win") if won.has(i) else "lose")
			if p == null:
				continue
			if won.has(i):
				p.react("cheer" if big else ["fist_pump", "laugh"][randi() % 2], 2.0)
			elif bool(st.shown):
				p.react("groan")
			elif randf() < 0.5:
				p.react(["agree", "laugh", "clap"][randi() % 3], 1.5)
	_shown_phase = phase


# What is shown: the real game while a player sits here, else the patrons' own rounds (TableDemo).
func _choose_view(delta: float) -> void:
	var real := peers.any(func(p: int) -> bool: return p != 0)
	if real != _was_real:
		_was_real = real
		_demo = null if real else TableDemo.Holdem.new(_t, (state.seats as Array).map(func(s: Dictionary) -> String: return str(s.name)))
		_chips.clear(["bet", "won", "pot"])
		_shown_bets.fill(0)
		_shown_pot = 0
		_shown_phase = "wait"
	if _demo:
		_demo.tick(delta)
		view = _demo.state
	else:
		view = state


func _hud_update(h: CasinoHud, seat: int) -> void:
	var me := CasinoKit.local_player(get_tree())
	var st: Dictionary = state.seats[seat]
	var lines := str(state.msg)
	var pot := 0
	for o: Dictionary in state.seats:
		pot += int(o.put)
	var hole: Array = st.hole
	if hole.size() == 2 and int(hole[0]) < 52:
		var all := hole + (state.board as Array)
		lines += "   you: %s %s" % [Cards.name_of(hole[0]), Cards.name_of(hole[1])]
		if all.size() >= 5:
			lines += " - " + Cards.hand_name(Cards.best_hand(all)).to_lower()
	lines += "   Pot %d" % pot
	var buttons := []
	var bet_v := -1
	if int(state.to_act) == seat:
		var to_call := mini(int(state.cur_bet) - int(st.bet), int(st.stack))
		var min_to := mini(int(state.cur_bet) + int(state.min_raise), int(st.bet) + int(st.stack))
		var max_to := int(st.bet) + int(st.stack)
		_raise_local = clampi(_raise_local, min_to, max_to)
		bet_v = _raise_local
		buttons.append(["fold", "Fold", true])
		buttons.append(["call", "Check" if to_call == 0 else "Call %d" % to_call, true])
		buttons.append(["raise", ("Bet to %d" if int(state.cur_bet) == 0 else "Raise to %d") % _raise_local, max_to > int(state.cur_bet)])
		buttons.append(["allin", "All in (%d)" % max_to, max_to > 0])
	h.keep_clear = 0.42
	h.show_panel("Hold'em %d / %d" % [int(_t.small_blind), int(_t.big_blind)], lines,
		CasinoKit.chips(me), bet_v, buttons)


func _on_button(id: String) -> void:
	var seat := my_seat()
	if seat < 0 or state.is_empty():
		return
	var st: Dictionary = state.seats[seat]
	var step := maxi(int(_t.big_blind), 1)
	var mine := seats.body(seat)
	if mine and (id == "fold" or id == "call" and int(state.cur_bet) <= int(st.bet)):
		mine.react("wave_off" if id == "fold" else "tap")
	match id:
		"bet+":
			_raise_local += step * (5 if _raise_local >= step * 20 else 1)
		"bet-":
			_raise_local -= step * (5 if _raise_local > step * 20 else 1)
		"fold":
			request_act.rpc_id(1, "fold", 0)
		"call":
			var to_call := int(state.cur_bet) - int(st.bet)
			request_act.rpc_id(1, "check" if to_call <= 0 else "call", 0)
		"raise":
			request_act.rpc_id(1, "raise", _raise_local)
		"allin":
			request_act.rpc_id(1, "allin", 0)
