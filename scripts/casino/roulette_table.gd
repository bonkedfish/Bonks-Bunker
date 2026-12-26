# RouletteTable - D-200 the casino's single-zero roulette (CasinoTable): the wheel at one end, the betting layout on
# the felt, five places along the side. While anyone stands at it: a betting window (bet_seconds from the first chip)
# where people click spots on the HUD board (chip size with the stepper; Clear takes your chips back), then the
# croupier spins: the host picks a seed, RouletteRules.spin runs the physics to the pocket, every peer plays the same
# spin (wheel turning, ball round the track, down past the diamonds, hopping into a pocket), then winning bets are
# paid onto inventories and the number joins the history. Chips sit on the layout where they were bet, for everyone.
# D-216: a real bowl (lathe: ball track, eight diamonds, sloped number ring, brass-walled pockets, turret), the croupier spins it
# by hand, everybody's eyes follow the ball; while no player sits there the croupier spins for the patrons (looks only).
# Depends on: CasinoTable, CasinoKit, CasinoMesh, TableChips, CrowdStage, RouletteRules.
class_name RouletteTable
extends CasinoTable

const FELT_Y := 0.9
const WHEEL_C := Vector3(-0.95, FELT_Y, 0.0)
const LAYOUT_C := Vector3(0.45, FELT_Y + 0.001, 0.0)
const LAYOUT_W := 1.6
const LAYOUT_D := 0.58

const BALL_R := 0.0105

static var _mesh: ArrayMesh
static var _rotor_mesh: ArrayMesh

var state: Dictionary = {}   # synced: phase, bets [[peer, kind, amount]], history, msg, seed, result, timer
var _t: Dictionary
var _rng := RandomNumberGenerator.new()
var _timer := 0.0
var _chip_local := 1
var _wheel: Node3D
var _ball: MeshInstance3D
var _spin: Dictionary = {}    # every peer: the spin being shown {frames, t}
var _chips := TableChips.new()
var _sign: Label3D
var _shown_seed := 0
var _shown_totals := {}
var _shown_phase := ""
var _patron := {}             # seat -> index in crowd
var _idle_in := 8.0           # s until the croupier spins for the patrons
var _settled := 0.0
var _marker: MeshInstance3D   # the dolly on the winning number


func _seat_points() -> Array:
	var out := []
	for i in 4:
		out.append(Vector3(-0.15 + i * 0.5, 0.0, 0.95))
	out.append(Vector3(1.6, 0.0, 0.0))
	return out


func _sitter(i: int) -> Dictionary:
	var end := i == 4
	var rolls := not _spin.is_empty()  # the ball is on its way: you lean over to the wheel
	var p := Vector3(1.86, 0, 0.02) if end else Vector3(-0.15 + i * 0.5, 0.0, 0.94)
	return {"pos": p, "yaw": PI * 0.5 if end else 0.0, "seat_h": 0.64, "foot_h": 0.22, "table_h": FELT_Y + 0.04, "table_ahead": 0.29, "act": "sit_play",
		"aim": WHEEL_C + Vector3(0, -0.06, 0.1) if rolls else Vector3(lerpf(p.x, WHEEL_C.x, 0.25) if not end else 0.6, FELT_Y - 0.04, 0.0),
		"shift": (Vector3(WHEEL_C.x, 0.0, 0.25) - p) * Vector3(0.55, 0, 0.55) + Vector3(0, 0.22, 0) if rolls else Vector3.ZERO, "gaze": LAYOUT_C}


func _seat_label(_i: int) -> String:
	return "Play roulette"


func _build() -> void:
	_t = RouletteRules.tuning()
	_rng.randomize()
	if _mesh == null:
		var sts := CasinoMesh.tools(["felt", "rail", "wood", "brass", "leather", "black", "drink"])
		CasinoMesh.box(sts.felt, Vector3(-0.42, FELT_Y - 0.03, -0.55), Vector3(1.45, FELT_Y, 0.55))
		CasinoMesh.box(sts.wood, Vector3(-1.5, FELT_Y - 0.1, -0.58), Vector3(1.5, FELT_Y - 0.03, 0.58))
		CasinoMesh.box(sts.wood, Vector3(-1.5, FELT_Y - 0.03, -0.58), Vector3(-0.42, FELT_Y + 0.004, 0.58))
		var edge := PackedVector2Array([Vector2(-0.42, 0.59), Vector2(1.36, 0.59), Vector2(1.45, 0.56), Vector2(1.5, 0.47), Vector2(1.5, -0.47), Vector2(1.45, -0.56), Vector2(1.36, -0.59), Vector2(-0.42, -0.59)])
		CasinoMesh.sweep(sts.rail, edge, FELT_Y, 0.08, 0.042, false, 12)
		CasinoMesh.apron(sts.wood, sts.brass, PackedVector2Array([Vector2(-1.5, 0.56), Vector2(1.36, 0.56), Vector2(1.47, 0.46), Vector2(1.47, -0.46), Vector2(1.36, -0.56), Vector2(-1.5, -0.56)]), FELT_Y - 0.1, true)
		for x: float in [-0.95, 0.75]:
			CasinoMesh.lathe(sts.wood, Vector3(x, 0, 0), PackedVector2Array([Vector2(0.4, 0.0), Vector2(0.4, 0.05), Vector2(0.32, 0.09), Vector2(0.17, 0.2),
				Vector2(0.15, 0.42), Vector2(0.22, 0.66), Vector2(0.38, 0.8)]), 18)
		CasinoMesh.lathe(sts.wood, WHEEL_C, PackedVector2Array([Vector2(0.52, 0.0), Vector2(0.52, 0.09), Vector2(0.505, 0.118), Vector2(0.475, 0.13), Vector2(0.445, 0.124),
			Vector2(0.43, 0.108), Vector2(0.415, 0.093), Vector2(0.395, 0.088), Vector2(0.357, 0.05), Vector2(0.357, 0.0)]), 48)
		CasinoMesh.lathe(sts.brass, WHEEL_C, PackedVector2Array([Vector2(0.438, 0.1235), Vector2(0.432, 0.127), Vector2(0.426, 0.1235)]), 48)
		for k in 8:  # the diamonds that knock the ball
			var a := TAU * (k + 0.5) / 8.0
			var c := WHEEL_C + Vector3(cos(a) * 0.377, 0.069, sin(a) * 0.377)
			CasinoMesh.lathe(sts.brass, c, PackedVector2Array([Vector2(0.0, -0.004), Vector2(0.014 if k % 2 == 0 else 0.009, 0.001), Vector2(0.0, 0.009)]), 4)
		for i in 5:
			var sit := _sitter(i)
			var look := Vector3.FORWARD.rotated(Vector3.UP, float(sit.yaw))
			CasinoMesh.stool(sts.brass, sts.leather, sit.pos, Vector2(look.x, look.z), 0.64)
			if i < 4:
				CasinoMesh.cup(sts.brass, sts.black, sts.drink, Vector3(sit.pos.x - 0.25, FELT_Y + 0.041, 0.59), i % 2 == 1)
		_mesh = CasinoMesh.finish(sts)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	add_child(mi)
	var lay := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(LAYOUT_W, LAYOUT_D)
	q.material = CasinoKit.mat("print_roulette")
	lay.mesh = q
	lay.rotation.x = -PI * 0.5
	lay.position = LAYOUT_C + Vector3(0, 0.001, 0)
	lay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lay)
	_wheel = Node3D.new()
	_wheel.position = WHEEL_C
	add_child(_wheel)
	var head := MeshInstance3D.new()
	head.mesh = _rotor()
	_wheel.add_child(head)
	_ball = MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = BALL_R
	bm.height = BALL_R * 2.0
	bm.radial_segments = 14
	bm.rings = 8
	bm.material = CasinoKit.mat("ball")
	_ball.mesh = bm
	_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ball)
	_ball.position = WHEEL_C + Vector3(float(_t.track_r), _bowl_y(float(_t.track_r)), 0)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.95, FELT_Y, 1.1)
	cs.shape = box
	cs.position = Vector3(-0.025, FELT_Y * 0.5, 0)
	body.add_child(cs)
	add_child(body)
	add_child(_chips)
	for k in 5:  # the croupier's chips beside the wheel
		_chips.put("rack%d" % k, [900, 250, 70, 14, 600][k], Vector3(-0.3 + k * 0.1, FELT_Y, -0.46), true)
	_marker = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	CasinoMesh.lathe(st, Vector3.ZERO, PackedVector2Array([Vector2(0.016, 0.0), Vector2(0.016, 0.006), Vector2(0.006, 0.014), Vector2(0.005, 0.04), Vector2(0.01, 0.05), Vector2(0.0, 0.058)]), 12)
	_marker.mesh = st.commit()
	_marker.material_override = CasinoKit.mat("brass")
	_marker.visible = false
	add_child(_marker)
	_sign = CasinoKit.tag(self, WHEEL_C + Vector3(0, 0.3, 0), 0.04, 8.0)
	_dealer_i = add_npc(Vector3(-0.42, 0, -0.93), PI, str(people_data().roulette.dealer), "deal", {"table_h": FELT_Y, "table_ahead": 0.31, "gaze": LAYOUT_C, "kind": "croupier", "staff": true})
	var guests: Dictionary = people_data().roulette.patrons
	for k: String in guests:
		var more := _sitter(int(k))
		for e: String in ["pos", "yaw", "aim", "act"]:
			more.erase(e)
		more["kind"] = "roulette"
		_patron[int(k)] = add_npc(_sitter(int(k)).pos, float(_sitter(int(k)).yaw), str(guests[k]), "sit_play", more)
	state = {"phase": "bet", "bets": [], "history": [], "msg": "Place your bets", "seed": 0, "result": -1, "timer": 0.0}


# The turning part: sloped ring with the numbers, pocket floor, cone, brass walls between the pockets, turret.
static func _rotor() -> ArrayMesh:
	if _rotor_mesh:
		return _rotor_mesh
	var sts := CasinoMesh.tools(["wheel_face", "brass"])
	CasinoMesh.lathe(sts.wheel_face, Vector3.ZERO, PackedVector2Array([Vector2(0.355, 0.03), Vector2(0.355, 0.05), Vector2(0.345, 0.0505), Vector2(0.283, 0.032), Vector2(0.279, 0.013),
		Vector2(0.21, 0.011), Vector2(0.205, 0.03), Vector2(0.12, 0.046), Vector2(0.05, 0.062)]), 74, 0.36)
	for k in 37:
		var a := TAU * k / 37.0
		var d := Vector2(cos(a), sin(a))
		var s := d.orthogonal() * 0.0011
		CasinoMesh.slab(sts.brass, PackedVector2Array([d * 0.207 + s, d * 0.281 + s, d * 0.281 - s, d * 0.207 - s]), 0.011, 0.03)
	CasinoMesh.lathe(sts.brass, Vector3.ZERO, PackedVector2Array([Vector2(0.06, 0.058), Vector2(0.05, 0.07), Vector2(0.022, 0.078), Vector2(0.016, 0.1), Vector2(0.024, 0.115),
		Vector2(0.013, 0.13), Vector2(0.009, 0.15), Vector2(0.014, 0.16), Vector2(0.0, 0.17)]), 20)
	for k in 4:
		var d := Vector2.RIGHT.rotated(TAU * k / 4.0 + 0.4)
		CasinoMesh.sweep(sts.brass, PackedVector2Array([d * 0.01, d * 0.06]), 0.122, 0.0045, 0.0045, false, 6)
		CasinoMesh.lathe(sts.brass, Vector3(d.x, 0, d.y) * 0.063, PackedVector2Array([Vector2(0.0, 0.113), Vector2(0.009, 0.122), Vector2(0.0, 0.131)]), 8)
	_rotor_mesh = CasinoMesh.finish(sts)
	return _rotor_mesh


# Height of the ball's middle over the felt at radius r of the bowl.
static func _bowl_y(r: float) -> float:
	if r < 0.281:
		return 0.012 + BALL_R
	if r < 0.35:
		return lerpf(0.032, 0.05, (r - 0.281) / 0.069) + BALL_R
	return lerpf(0.05, 0.09, clampf((r - 0.35) / 0.045, 0.0, 1.0)) + BALL_R


# --- host --------------------------------------------------------------------------------------------------------------

func _publish() -> void:
	state.timer = _timer
	_sync.rpc(state)


@rpc("authority", "call_local", "reliable")
func _sync(st: Dictionary) -> void:
	state = st
	if str(st.phase) == "spin" and int(st.seed) != _shown_seed:
		_shown_seed = int(st.seed)
		_show_spin(int(st.seed))


# Every peer: this spin from now on, thrown by the croupier.
func _show_spin(sd: int) -> void:
	var sp := RouletteRules.spin(sd, _t)
	_spin = {"frames": sp.frames, "t": 0.0, "result": int(sp.result), "dropped": false}
	_marker.visible = false
	Sfx.play_at("casino_ball", to_global(WHEEL_C))
	var d := crowd.person(_dealer_i)
	if d:
		d.point = to_global(WHEEL_C + Vector3(0.3, 0.12, -0.25))
		d.react("spin")


func _sync_to(peer: int) -> void:
	_sync.rpc_id(peer, state)


func _humans() -> bool:
	for p: int in peers:
		if p != 0:
			return true
	return false


@rpc("any_peer", "call_local", "reliable")
func request_bet(kind: String, amount: int) -> void:
	var p := _sender()
	if p == null or str(state.phase) != "bet" or not peers.has(int(p.peer_id)) or not RouletteRules.valid_bet(kind):
		return
	amount = clampi(amount, int(_t.min_bet), int(_t.max_bet))
	if not CasinoKit.take(p, amount):
		toast(int(p.peer_id), "Not enough chips - buy some at the cage")
		return
	(state.bets as Array).append([int(p.peer_id), kind, amount])
	_chips_sfx.rpc()
	if _timer <= 0.0 or _timer > float(_t.bet_seconds):
		_timer = float(_t.bet_seconds)
	state.msg = "Bets close soon"
	_publish()


@rpc("authority", "call_local", "unreliable")
func _chips_sfx() -> void:
	Sfx.play_at("casino_chips", to_global(LAYOUT_C))


@rpc("any_peer", "call_local", "reliable")
func request_clear() -> void:
	var p := _sender()
	if p == null or str(state.phase) != "bet":
		return
	var back := 0
	var keep := []
	for b: Array in state.bets:
		if int(b[0]) == int(p.peer_id):
			back += int(b[2])
		else:
			keep.append(b)
	state.bets = keep
	CasinoKit.give(p, back)
	_publish()


func _host_tick(delta: float) -> void:
	if state.is_empty():
		return
	if _timer > 0.0:
		_timer -= delta
	match str(state.phase):
		"bet":
			if (state.bets as Array).is_empty() or _timer > 0.0:
				return
			var sd := _rng.randi()
			var sp := RouletteRules.spin(sd, _t)
			state.phase = "spin"
			state.seed = sd
			state.result = int(sp.result)
			state.msg = "No more bets"
			_timer = float(sp.seconds) + 0.5
			_publish()
		"spin":
			if _timer > 0.0:
				return
			var n := int(state.result)
			var hist: Array = state.history
			hist.push_front(n)
			if hist.size() > 10:
				hist.resize(10)
			var won := {}
			for b: Array in state.bets:
				var pay := RouletteRules.payout(str(b[1]), int(b[2]), n)
				if pay > 0:
					won[int(b[0])] = int(won.get(int(b[0]), 0)) + pay
			for peer: int in won:
				CasinoKit.give(CasinoKit.player(get_tree(), peer), int(won[peer]))
				toast(peer, "%d %s - you win %d chips" % [n, RouletteRules.color_of(n), int(won[peer])])
			state.msg = "%d %s" % [n, RouletteRules.color_of(n).to_upper()]
			state.phase = "paid"
			_timer = float(_t.settle_seconds)
			_publish()
		"paid":
			if _timer > 0.0:
				return
			state.bets = []
			state.phase = "bet"
			state.msg = "Place your bets"
			_publish()


# --- every peer --------------------------------------------------------------------------------------------------------------

func _local_tick(delta: float) -> void:
	var me := CasinoKit.local_player(get_tree())
	if me == null or me.global_position.distance_to(global_position) > 30.0:
		return
	var real := peers.any(func(p: int) -> bool: return p != 0) or not (state.bets as Array).is_empty()
	if not _spin.is_empty():
		var frames: PackedVector4Array = _spin.frames
		_spin.t = float(_spin.t) + delta
		var ft := minf(float(_spin.t) * 30.0, frames.size() - 1.001)
		var f := frames[int(ft)].lerp(frames[mini(int(ft) + 1, frames.size() - 1)], fposmod(ft, 1.0))  # D-216 between two steps too
		_wheel.rotation.y = -f.x
		_ball.position = WHEEL_C + Vector3(cos(f.y) * f.z, _bowl_y(f.z) + f.w, sin(f.y) * f.z)
		if not bool(_spin.dropped) and f.z <= float(_t.pocket_r) + 0.001:
			_spin.dropped = true
			Sfx.play_at("casino_ball_drop", to_global(WHEEL_C))
		_follow(float(_spin.t), frames.size() / 30.0)
		if ft >= frames.size() - 1.01 and (str(state.phase) != "spin" or not real):
			_landed(int(_spin.result), real)
			_spin = {}
	else:
		_settled += delta
		var turn := delta * 0.6
		_wheel.rotation.y -= turn  # turning on idly, the ball in its pocket or waiting on the track
		var p := (_ball.position - WHEEL_C).rotated(Vector3.UP, -turn)
		_ball.position = WHEEL_C + p
		if str(state.phase) == "bet" and not real:
			_idle_in -= delta
			if _idle_in <= 0.0:
				_idle_in = randf_range(16.0, 34.0)
				_show_spin(randi())
	for k: int in _patron:
		var g := crowd.person(int(_patron[k]))
		if g:  # a player takes the seat: the guest gets up and stands behind
			g.give_way(_sitter(k).pos + Vector3(0.45, 0.0, 0.75), int(peers[k]) == 0)
	_stakes(me)
	_chips.tick(delta)
	var hist: Array = state.get("history", [])
	var msg := str(state.msg) if real or str(state.phase) != "bet" else ""
	_sign.text = msg + ("\n" if msg != "" and not hist.is_empty() else "") + "   ".join(hist.slice(0, 6).map(func(n: int) -> String: return str(n)))
	_shown_phase = str(state.phase)


# Chips on the layout: they slide there from whoever bet them, and back or to the house when the number is out.
func _stakes(me: Node) -> void:
	var totals := {}
	var by := {}
	for b: Array in state.bets:
		totals[str(b[1])] = int(totals.get(str(b[1]), 0)) + int(b[2])
		by[str(b[1])] = int(b[0])
	for kind: String in totals:
		var n := int(totals[kind])
		var was := int(_shown_totals.get(kind, 0))
		var at := LAYOUT_C + _spot_local(kind) + Vector3(0, 0.002, 0)
		if n > was:
			var seat := peers.find(int(by[kind]))
			var home := _own(maxi(seat, 0))
			_chips.move(n - was, home, at, 0.4, 0.0, kind, n)
			var p := seats.body(seat)
			if p:
				p.from = to_global(home)
				p.point = to_global(at)
				p.react("push")
		elif n < was:
			_chips.put(kind, n, at)
	if str(state.phase) == "paid" and _shown_phase == "spin":
		for kind: String in totals:
			var at := LAYOUT_C + _spot_local(kind) + Vector3(0, 0.002, 0)
			var pay := RouletteRules.payout(kind, int(totals[kind]), int(state.result))
			if pay > 0:
				_chips.move(pay - int(totals[kind]), Vector3(-0.1, FELT_Y, -0.42), at + Vector3(0.05, 0, 0), 0.7, 1.2, "won", pay - int(totals[kind]))
			else:
				_chips.put(kind, 0, at)
				_chips.move(int(totals[kind]), at, Vector3(-0.1, FELT_Y, -0.42), 0.7, 0.8)
	elif str(state.phase) == "bet" and _shown_phase == "paid":
		for kind: String in _shown_totals:
			_chips.put(kind, 0, LAYOUT_C)
		_chips.put("won", 0, LAYOUT_C)
	else:
		for kind: String in _shown_totals:
			if not totals.has(kind):
				_chips.put(kind, 0, LAYOUT_C)
	_shown_totals = totals
	for i in peers.size():
		_chips.put("own%d" % i, (CasinoKit.chips(me) if i == my_seat() else 60) if int(peers[i]) != 0 else (90 if _patron.has(i) else 0), _own(i), true)


func _own(i: int) -> Vector3:
	return Vector3(1.38, FELT_Y, 0.16) if i == 4 else Vector3(-0.15 + i * 0.5 + 0.1, FELT_Y, 0.42)


# Eyes on the ball; they lean in when it drops.
func _follow(t: float, total: float) -> void:
	var step := int(t * 2.0)
	if step == int((t - 0.02) * 2.0):
		return
	var ball := _ball.global_position
	for i in peers.size():
		var p := at_seat(i, int(_patron.get(i, -1)))
		if p:
			p.watch(ball, 1.2)
			if absf(t - total * 0.62) < 0.26 and int(peers[i]) == 0:
				p.react("lean_in")
	var d := crowd.person(_dealer_i)
	if d:
		d.watch(ball, 1.2)
	CrowdStage.shout(get_tree(), ball, "agree", 3.5, 0.05)


# The number is out: the dolly goes on it, people take it as it comes.
func _landed(n: int, real: bool) -> void:
	_settled = 0.0
	_marker.visible = true
	_marker.position = LAYOUT_C + _spot_local("n:%d" % n) + Vector3(0.0, 0.002, -0.02)
	var d := crowd.person(_dealer_i)
	if d:
		d.from = to_global(Vector3(-0.1, FELT_Y, -0.35))
		d.point = _marker.global_position
		d.react("deal")
	var won := false
	for i in peers.size():
		var p := at_seat(i, int(_patron.get(i, -1)))
		if p == null:
			continue
		var gain := -1
		if int(peers[i]) != 0:
			gain = 0
			for b: Array in state.bets:
				if int(b[0]) == int(peers[i]):
					gain += RouletteRules.payout(str(b[1]), int(b[2]), n) - int(b[2])
		elif (n + i) % 3 == 0:
			gain = 1
		if i == my_seat() and not (state.bets as Array).is_empty():
			tell("big_win" if gain >= 50 else ("win" if gain > 0 else "lose"))
		if gain > 0:
			won = won or int(peers[i]) != 0
			p.react("cheer" if gain > 10 or randf() < 0.4 else "fist_pump", 2.2)
		elif gain < 0:
			p.react(["groan", "shrug", "groan"][randi() % 3])
	if won and real:
		CrowdStage.shout(get_tree(), global_position + Vector3(0, 1, 0), "clap", 6.0, 0.6)


# Layout spot of a bet (cells: x 0 = zero, 1..12 numbers, 13 = 2:1; rows 0..2 numbers, 3 dozens, 4 outside).
func _spot_local(kind: String) -> Vector3:
	var cx := 0.5
	var cy := 1.5
	var p := kind.split(":")
	match p[0]:
		"n":
			var n := int(p[1])
			if n > 0:
				cx = 1.5 + (n - 1) / 3
				cy = 2.5 - (n - 1) % 3
		"column":
			cx = 13.5
			cy = 3.5 - int(p[1])
		"dozen":
			cx = 3.0 + (int(p[1]) - 1) * 4.0
			cy = 3.5
		"low": cx = 2.0; cy = 4.5
		"even": cx = 4.0; cy = 4.5
		"red": cx = 6.0; cy = 4.5
		"black": cx = 8.0; cy = 4.5
		"odd": cx = 10.0; cy = 4.5
		"high": cx = 12.0; cy = 4.5
	return Vector3((cx / 14.0 - 0.5) * LAYOUT_W, 0.0, (cy / 5.0 - 0.5) * LAYOUT_D)


func _hud_update(h: CasinoHud, _seat: int) -> void:
	var me := CasinoKit.local_player(get_tree())
	var mine := 0
	var marked := {}
	for b: Array in state.bets:
		if int(b[0]) == multiplayer.get_unique_id():
			mine += int(b[2])
			marked[str(b[1])] = true
	var betting := str(state.phase) == "bet"
	var lines := str(state.msg)
	if betting:
		lines += "   numbers 35:1, dozens and columns 2:1, the rest 1:1"
	if mine > 0:
		lines += "   your bets: %d" % mine
	h.show_panel("Roulette", lines, CasinoKit.chips(me), _chip_local if betting else -1,
		[["clear", "Clear my bets", betting and mine > 0]])
	if not betting:
		h.show_grid([], 14)
		return
	var cells := []
	var red := Color(0.6, 0.06, 0.08)
	var blk := Color(0.08, 0.08, 0.09)
	var grn := Color(0.08, 0.4, 0.15)
	for r in 3:
		cells.append(["n:0", "0", grn, marked.has("n:0")] if r == 0 else ["", "", Color(0, 0, 0, 0), false])
		for c in 12:
			var n := 3 * c + 3 - r
			cells.append(["n:%d" % n, str(n), red if RouletteRules.REDS.has(n) else blk, marked.has("n:%d" % n)])
		cells.append(["column:%d" % (3 - r), "2:1", grn, marked.has("column:%d" % (3 - r))])
	cells.append(["", "", Color(0, 0, 0, 0), false])
	for kind: String in ["dozen:1", "dozen:2", "dozen:3", "low", "even", "red", "black", "odd", "high"]:
		var col := red if kind == "red" else (blk if kind == "black" else grn)
		cells.append([kind, RouletteRules.label(kind), col, marked.has(kind)])
	h.show_grid(cells, 14)


func _on_button(id: String) -> void:
	var steps: Array = CasinoKit.ints(_t.bet_steps)
	match id:
		"":
			return
		"bet+":
			_chip_local = int(steps[mini(steps.find(_chip_local) + 1, steps.size() - 1)])
		"bet-":
			_chip_local = int(steps[maxi(steps.find(_chip_local) - 1, 0)])
		"clear":
			request_clear.rpc_id(1)
		_:
			request_bet.rpc_id(1, id, _chip_local)
