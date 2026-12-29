# BikeRider — riding a motorcycle (D-083), Player child "Bike".
#   Host:  host_mount() (from BikeDirector) puts the player on a bike; Player._simulate hands every intent to
#          simulate() while mounted (the host's result is the truth); host_tick() packs `net_state` each tick, drops
#          the rider if they go down or swim; crashes (BikeRules: looping, going over the bars, bad landings, hitting
#          something, a big hit) throw the rider off with damage; stalls / running dry are told to the rider. Bikes ridden
#          into zombies hurt them. Requests from the rider: start (B), get off (F, only when slow), refuel (R, stopped,
#          uses gas cans).
#   Owner: the same simulate() predicts the bike; the gear the rider picked (E / Q, only with the clutch - Shift - held)
#          travels with every intent; reconcile() nudges speed / heading / pitch onto the host's numbers using the
#          prediction history. Mouse look orbits a third-person chase camera (V: first person) that drifts back behind
#          the bike; BikeHud shows speed, gear, revs, clutch, fuel. No weapons: the viewmodel is hidden and Player
#          masks fire / reload.
#   Everyone: draws the bike under the rider (BikeModel: lean, wheelie / stoppie pitch, springs, wheels, bars, levers, gauges, lamps), sits the rider's body on
#          it (BikeSeat -> RidePose, also getting on and off), plays the sounds (BikeSound). Other players' bikes: BikeReplay.
# Replicated by the player's Sync: net_ride ("id|model|scheme", "" = on foot; on change) and net_state (always):
# [speed, heading, pitch, pitch_rate, lean, rpm, gear, flags (1 engine, 2 limiter, 4 clutch in), clutch, fuel,
#  fork, shock, slide, skid, accel, work] (D-124: suspension 0..1 of travel, the slide angle, skid 0..1, m/s^2 along; D-223 work: + how far the throttle
#  is open, - how hard it brakes).
# D-124 chassis: simulate() also runs BikeRules.chassis (suspension, skids, slides) on the host and the owner; every
# peer draws the frame sitting down on its suspension over the wheels, the tail stepping out in a slide, the rider
# leaning past the bike and shifting with the gas / brakes (BikeRules.rider_shift).
# D-223: the ground's grip (BikeSurface) by the name of its body and the weather's wetness, the same here and on the host. First person (V): the rider's own
# arms, the bars and the clocks from the eyes of the seated body.
# D-221: BikeGround moves the body, so that ledges, joints and kerbs are rolled over and only real walls stop the bike.
# Depends on: BikeRules, BikeGround, BikeModel, BikeSeat, BikeReplay, BikeSurface, BikeSound, BikeHud, BikeDirector (group "bike_director"), Player (parent: head,
# camera, viewmodel, body, health, life, inventory, velocity, yaw / pitch, is_local, peer_id), HUD (group "hud"), Sfx.
class_name BikeRider
extends Node3D

const BikeGround := preload("res://scripts/vehicles/bike_ground.gd")
const StepSmoother := preload("res://scripts/player/step_smoother.gd")
const FLAG_JUMP := 1
const FLAG_SPRINT := 2
const FLAG_CROUCH := 4
const HISTORY := 128  # = Player.HISTORY_SIZE
const CAM_3P := Vector3(0.0, 0.45, 3.6)
const CAM_MASK := 1
const LOOK_LIMIT := 2.6
const RECENTER_AFTER := 1.2
const RECENTER_RATE := 1.8
const ZOMBIE_HIT_COOLDOWN := 0.6
const TYRE_ROUND := 0.07      # D-223 m: a leaning bike rolls onto the side of its round tyres
const MOUNT_S := 1.0          # D-223 getting on / off
const DISMOUNT_S := 0.75
const SURFACE_EVERY := 5      # ticks between two looks at the ground

var net_ride := ""
var net_state := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0.3, 0.3, 0, 0, 0, 0])

var bike_id := ""
var model := ""
var scheme := 0
var heading := 0.0
var want_gear := 0     # owner: the gear the rider picked (sent with each intent)
var look_rel := 0.0    # owner: camera yaw relative to the bike
var third_person := true

var mounted: bool:
	get:
		return net_ride != ""

var _s: Dictionary = BikeRules.new_state(0.0)
var _b: Dictionary = {}
var _t: Dictionary = {}
var _ride_seen := ""
var _pivot: Node3D
var _look: BikeModel          # D-223 the bike itself (child of _pivot)
var _seat: BikeSeat
var _left: Node3D             # D-223 the pivot of a bike just got off: the body swings off it
var _yaw_rate := 0.0          # d heading / dt as drawn
var _roll_rate := 0.0
var _surface := "road"
var _surface_in := 0
var _wet_node: Node
var _eye := Vector3.INF
var _stands := false
var _accel := 0.0     # host / owner: smoothed m/s^2 along the heading
var _ground_vy := 0.0
var _ground := BikeGround.new()  # D-221 moves the body: rolls over ledges, never thrown in the air by a curb (D-214)
var _smooth := StepSmoother.new()  # D-214 the camera eases over curbs
var _vis_fork := 0.3
var _vis_shock := 0.3
var _vis_slide := 0.0
var _vis_skid := 0.0
var _vis_accel := 0.0
var _vis_work := 0.0
var _sound: BikeSound
var _hud: BikeHud
var _h_speed := PackedFloat32Array()
var _h_heading := PackedFloat32Array()
var _h_pitch := PackedFloat32Array()
var _since_look := 0.0
var _vis_heading := 0.0
var _vis_pitch := 0.0
var _vis_lean := 0.0
var _hits: Dictionary = {}  # host: zombie instance id -> msec of the last hit
var _hint_cd := 0.0
var _heard_gear := 0
var _body_ready := false
var replay := BikeReplay.new()  # D-204 / D-223 other players' bikes: the host's packets, drawn at NetClock.view_tick() like positions

@onready var player: Node = get_parent()


func _ready() -> void:
	_t = BikeRules.tuning()
	_h_speed.resize(HISTORY)
	_h_heading.resize(HISTORY)
	_h_pitch.resize(HISTORY)
	($"../Health" as Health).damaged.connect(_on_damaged)


# D-204 / D-221: each packet's numbers are kept with the host tick they are from; the bike is drawn at the same moment as its rider.
func on_state(tick: int) -> void:
	if multiplayer.is_server() or player.is_local or not mounted:
		return
	replay.push(tick, net_state)


# --- host ----------------------------------------------------------------------------------------

func host_mount(id: String, rec: Dictionary) -> void:
	bike_id = id
	model = str(rec.model)
	scheme = int(rec.scheme)
	_b = BikeRules.bike(model)
	_s = BikeRules.new_state(float(rec.fuel))
	_s.free_rpm = float(_b.idle_rpm) if bool(_s.engine) else 0.0
	heading = float(rec.yaw)
	player.global_position = Vector3(rec.pos[0], rec.pos[1] + 0.05, rec.pos[2])
	player.velocity = Vector3.ZERO
	_ground.reset()
	want_gear = 0
	_pack()
	net_ride = "%s|%s|%d" % [id, model, scheme]
	_note.rpc_id(player.peer_id, "On the %s. Hold Shift (clutch), E for 1st, ease off Shift with W. F gets off." % str(_b.name))


func host_record() -> Dictionary:
	var p: Vector3 = player.global_position
	return {"model": model, "scheme": scheme, "fuel": snappedf(float(_s.fuel), 0.01), "pos": [p.x, p.y, p.z],
		"yaw": snappedf(heading, 0.001), "tipped": false}


func host_dismount(tipped: bool) -> void:
	if not mounted:
		return
	var side := Vector3(cos(heading), 0.0, -sin(heading))  # the bike's right
	var pos: Vector3 = player.global_position
	if not tipped:  # the bike stays where it was, the rider steps off to its left
		var step := -side * 0.9
		if not player.test_move(player.global_transform, step):
			player.global_position += step
	var dir := get_tree().get_first_node_in_group("bike_director")
	if dir:
		dir.host_park(bike_id, model, scheme, float(_s.fuel), pos, heading, tipped)
	net_ride = ""
	bike_id = ""


func host_tick(_delta: float) -> void:
	if not mounted:
		return
	if player.life.net_state != LifeState.ALIVE or player.water == MovementRules.Water.SWIM:
		host_dismount(true)
		return
	_pack()


func _pack() -> void:
	var flags := (1 if bool(_s.engine) else 0) | (2 if bool(_s.limiter) else 0) | (4 if float(_s.clutch) < 0.5 else 0)
	net_state[0] = float(_s.speed)  # in place: no allocation per tick
	net_state[1] = heading
	net_state[2] = float(_s.pitch)
	net_state[3] = float(_s.pitch_rate)
	net_state[4] = float(_s.lean)
	net_state[5] = float(_s.rpm)
	net_state[6] = float(_s.gear)
	net_state[7] = float(flags)
	net_state[8] = float(_s.clutch)
	net_state[9] = float(_s.fuel)
	net_state[10] = float(_s.fork)
	net_state[11] = float(_s.shock)
	net_state[12] = float(_s.slide)
	net_state[13] = float(_s.skid)
	net_state[14] = _accel
	net_state[15] = _work()


# + throttle, - brakes, for the look and the sound.
func _work() -> float:
	var brk := BikeRules.braking(_s, _b) if absf(float(_s.speed)) > 0.4 else 0.0
	return -brk if brk > 0.03 else float(_s.thr)


func _host_crash(why: String, speed: float) -> void:
	var fwd := Vector3(-sin(heading), 0.0, -cos(heading))
	host_dismount(true)
	player.velocity = fwd * speed * 0.6 + Vector3.UP * (2.5 + absf(speed) * 0.1)
	_sfx.rpc("bike_crash")
	var dmg := BikeRules.crash_damage(speed, _t)
	if dmg > 0.0:
		player.health.apply_damage(dmg, 0)
	_note.rpc_id(player.peer_id, "Crashed - %s" % why)


# D-224 host: the tornado has him.
func host_blown_off() -> void:
	if multiplayer.is_server() and mounted:
		_host_crash("the wind took it", float(_s.speed))


func _on_damaged(amount: float, attacker: int) -> void:
	if multiplayer.is_server() and mounted and attacker != 0 and amount >= float(_t.knock_off_damage):
		_host_crash("knocked off", float(_s.speed))


func _host_hit_zombies(fwd: Vector3) -> void:
	var speed := float(_s.speed)
	if speed < float(_t.zombie_hit_mps):
		return
	var front: Vector3 = player.global_position + fwd * 0.7 + Vector3.UP * 0.8
	var now := Time.get_ticks_msec()
	for z: Node in get_tree().get_nodes_in_group("hittable"):
		if not ("net_enemy" in z) or not z.net_active or not (z is Node3D):
			continue
		if (z as Node3D).global_position.distance_to(front - Vector3.UP * 0.8) > 1.3:
			continue
		var key := z.get_instance_id()
		if now - int(_hits.get(key, -100000)) < int(ZOMBIE_HIT_COOLDOWN * 1000.0):
			continue
		_hits[key] = now
		z.health.apply_damage(speed * float(_t.zombie_damage_per_mps), player.peer_id)
		_s.speed = speed * (1.0 - (1.0 - float(_t.zombie_hit_slow)) * clampf(180.0 / float(_b.mass_kg), 0.4, 1.5))  # D-223 a heavy bike hardly notices
		speed = float(_s.speed)


@rpc("any_peer", "call_local", "reliable")
func request_dismount() -> void:
	if not _from_rider() or not mounted:
		return
	if absf(float(_s.speed)) > float(_t.dismount_max_mps):
		_note.rpc_id(player.peer_id, "Slow down to get off")
		return
	host_dismount(false)


@rpc("any_peer", "call_local", "reliable")
func request_start() -> void:
	if not _from_rider() or not mounted or bool(_s.engine):
		return
	if float(_s.fuel) <= 0.0:
		_note.rpc_id(player.peer_id, "Out of gas - R with a gas can")
	elif BikeRules.can_start(_s):
		BikeRules.start(_s, _b)
		_sfx.rpc("bike_start")
	else:
		_note.rpc_id(player.peer_id, "Pull the clutch (Shift) or shift to neutral to start it")


@rpc("any_peer", "call_local", "reliable")
func request_refuel() -> void:
	if not _from_rider() or not mounted:
		return
	if absf(float(_s.speed)) > 1.0:
		_note.rpc_id(player.peer_id, "Stop to refuel")
		return
	var cans: int = player.inventory.count("gas_can")
	if cans <= 0:
		_note.rpc_id(player.peer_id, "No gas can")
		return
	var r := BikeRules.refuel(float(_s.fuel), cans, _b, _t)
	if int(r[1]) <= 0:
		_note.rpc_id(player.peer_id, "The tank is full")
		return
	player.inventory.host_remove("gas_can", int(r[1]))
	_s.fuel = float(r[0])
	_sfx.rpc("bike_refuel")
	_note.rpc_id(player.peer_id, "Filled up with %d gas can%s: %d%%" % [int(r[1]), "" if int(r[1]) == 1 else "s",
		roundi(100.0 * float(_s.fuel) / float(_b.tank_l))])


func _from_rider() -> bool:
	if not multiplayer.is_server():
		return false
	var sender := multiplayer.get_remote_sender_id()
	return sender == player.peer_id or (sender == 0 and player.is_local) or (sender == 1 and player.is_local)


func _exit_tree() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server() and mounted and is_inside_tree():
		host_dismount(false)


# --- host + owner: one tick of riding -------------------------------------------------------------

func simulate(move: Vector2, flags: int, gear: int) -> void:
	if _b.is_empty():
		return
	var dt := get_physics_process_delta_time()
	var host := multiplayer.is_server()
	var throttle := clampf(-move.y, 0.0, 1.0)
	var brake := clampf(move.y, 0.0, 1.0)
	var steer := clampf(move.x, -1.0, 1.0)
	var rider := (1.0 if flags & FLAG_JUMP else 0.0) - (1.0 if flags & FLAG_CROUCH else 0.0)
	if BikeRules.shift(_s, _b, gear) and player.is_local:
		Sfx.play_local("bike_shift")
	var on_floor: bool = player.is_on_floor()
	var vy: float = player.velocity.y
	var before := float(_s.speed)
	var y0: float = player.global_position.y
	_feel_ground(on_floor)
	BikeRules.step(_s, _b, _t, throttle, brake, steer, rider, (flags & FLAG_SPRINT) != 0, on_floor, dt)
	heading = wrapf(heading + float(_s.yaw_rate) * dt, -PI, PI)
	player.rotation.y = heading
	player.head.rotation.y = wrapf(player.yaw - heading, -PI, PI)
	var fwd := Vector3(-sin(heading), 0.0, -cos(heading))
	var after: float = _ground.move(player, fwd, float(_s.speed), player._gravity, dt)  # D-221 low ledges are rolled over
	# D-124 chassis: how much harder the ground pushed the bike up this tick (a landing is its fall speed).
	var now_floor: bool = player.is_on_floor()
	var gvy: float = (player.global_position.y - y0) / maxf(dt, 0.0001) if on_floor and now_floor else 0.0
	var ground_dv := gvy - _ground_vy if on_floor and now_floor else (-vy if now_floor and not on_floor else 0.0)
	_ground_vy = gvy
	BikeRules.chassis(_s, _b, _t, float(_s.thr), BikeRules.braking(_s, _b), steer, now_floor, ground_dv, dt)
	_accel = lerpf(_accel, (float(_s.speed) - before) / maxf(dt, 0.0001), 0.2)
	if now_floor:  # a slide swings the heading further into the turn
		heading = wrapf(heading + BikeRules.slide_yaw_rate(_s, _t) * dt, -PI, PI)
		player.rotation.y = heading
	var hit_zombie := false
	for i in player.get_slide_collision_count():
		var c: Object = player.get_slide_collision(i).get_collider()
		if c is Node and (c as Node).is_in_group("hittable") and not (c as Node).is_in_group("players"):
			hit_zombie = true
	if float(_s.speed) > 0.0:
		_s.speed = clampf(after, 0.0, float(_s.speed))  # walls and kerbs take speed away
	elif float(_s.speed) < 0.0:
		_s.speed = clampf(after, float(_s.speed), 0.0)
	var why := ""
	if not on_floor and player.is_on_floor():  # landed: the lifted wheel comes down
		why = BikeRules.landing_crash(float(_s.pitch), vy, _t)
		_s.pitch = clampf(float(_s.pitch), 0.0, 0.5) * 0.5
		_s.pitch_rate = 0.0
	if not host:
		_s.stalled = false
		_s.out_of_gas = false
		return
	if why == "" and not hit_zombie:
		why = BikeRules.impact_crash(before, after, _t)
	if why == "":
		why = BikeRules.pitch_crash(_s, _t)
	if why != "":
		_host_crash(why, before)
		return
	_host_hit_zombies(fwd)
	if bool(_s.stalled):
		_s.stalled = false
		_sfx.rpc("bike_stall")
		_note.rpc_id(player.peer_id, "Stalled - B restarts it (clutch in or neutral)")
	if bool(_s.out_of_gas):
		_s.out_of_gas = false
		_sfx.rpc("bike_stall")
		_note.rpc_id(player.peer_id, "Out of gas - R refuels from a gas can")


# D-223: what the wheels stand on, a dozen times a second (host and prediction read the same bodies).
func _feel_ground(on_floor: bool) -> void:
	_surface_in -= 1
	if _surface_in > 0 or not on_floor:
		return
	_surface_in = SURFACE_EVERY
	var from: Vector3 = player.global_position + Vector3.UP * 0.4
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.9, 1, [player.get_rid()])
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	_surface = BikeSurface.of_body(str((hit.collider as Node).name) if hit.collider is Node else "", _t)
	if _wet_node == null or not is_instance_valid(_wet_node):
		_wet_node = get_tree().get_first_node_in_group("weather")
	BikeSurface.apply(_s, _b, _t, _surface, float(_wet_node.wet.x) if _wet_node else 0.0)


# --- owner: prediction bookkeeping ----------------------------------------------------------------

# The look yaw the owner sends: the bike's heading plus where the camera is turned.
func look_yaw() -> float:
	return wrapf(heading + look_rel, -PI, PI)


func look(dx: float, dy: float) -> void:
	look_rel = clampf(look_rel - dx, -LOOK_LIMIT, LOOK_LIMIT)
	player.pitch = clampf(player.pitch - dy, -1.2, 1.2)
	player.head.rotation.x = player.pitch
	player.yaw = look_yaw()
	_since_look = 0.0


func record(seq: int) -> void:
	var i := seq % HISTORY
	_h_speed[i] = float(_s.speed)
	_h_heading[i] = heading
	_h_pitch[i] = float(_s.pitch)


# Host numbers for intent `ack` vs what this client predicted after it: shift the present by the difference.
func reconcile(ack: int, seq: int) -> void:
	if not mounted or _b.is_empty() or ack <= 0 or seq - ack >= HISTORY:
		return
	var i := ack % HISTORY
	var ds := net_state[0] - _h_speed[i]
	var dh := angle_difference(_h_heading[i], net_state[1])
	var dp := net_state[2] - _h_pitch[i]
	if absf(ds) > 0.4:
		_s.speed = float(_s.speed) + ds
		for k in HISTORY:
			_h_speed[k] += ds
	if absf(dh) > 0.03:
		heading = wrapf(heading + dh, -PI, PI)
		for k in HISTORY:
			_h_heading[k] += dh
	if absf(dp) > 0.08:
		_s.pitch = float(_s.pitch) + dp
		for k in HISTORY:
			_h_pitch[k] += dp
	_s.engine = (int(net_state[7]) & 1) != 0  # starting / stalling is the host's call
	_s.fuel = net_state[9]


# --- owner input ---------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not mounted or not player.is_local or player.cutscene or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var handled := true
	if event.is_action_pressed("bike_shift_up") or event.is_action_pressed("bike_shift_down"):
		var up := event.is_action_pressed("bike_shift_up")
		if Input.is_action_pressed("sprint"):
			want_gear = clampi(want_gear + (1 if up else -1), 0, BikeRules.gears(_b))
		else:
			_hint("Pull the clutch first: hold Shift, then E / Q")
	elif event.is_action_pressed("bike_dismount"):
		request_dismount.rpc_id(1)
	elif event.is_action_pressed("ride"):
		request_start.rpc_id(1)
	elif event.is_action_pressed("reload"):
		request_refuel.rpc_id(1)
	elif event.is_action_pressed("bike_camera"):
		third_person = not third_person
		if not third_person:  # the clocks come into view
			player.pitch = minf(player.pitch, -deg_to_rad(_seat.fp_down_deg()))
			player.head.rotation.x = player.pitch
	elif event.is_action_pressed("interact") or event.is_action_pressed("weapon_1") or event.is_action_pressed("weapon_2"):
		pass  # no looting, talking or weapons from the saddle
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _hint(text: String) -> void:
	if _hint_cd > 0.0:
		return
	_hint_cd = 3.0
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.show_toast(text, 2.5)


# --- every peer: look and sound --------------------------------------------------------------------

func _process(delta: float) -> void:
	_hint_cd = maxf(_hint_cd - delta, 0.0)
	if net_ride != _ride_seen:
		_apply_ride()
	if not mounted:
		if _left:
			_swing_off(delta)
		return
	var local_sim: bool = multiplayer.is_server() or player.is_local
	var speed := float(_s.speed) if local_sim else net_state[0]
	var was_heading := _vis_heading
	var was_lean := _vis_lean
	if local_sim:
		_vis_heading = heading
		_vis_pitch = float(_s.pitch)
		_vis_lean = float(_s.lean)
		_vis_fork = float(_s.fork)
		_vis_shock = float(_s.shock)
		_vis_slide = float(_s.slide)
		_vis_skid = float(_s.skid)
		_vis_accel = _accel
		_vis_work = _work()
	elif not replay.is_empty():  # other players' bikes: the host's numbers at the moment the rider is drawn (D-204), between the ticks too (D-223)
		var st := replay.sample(player.view_time() + Engine.get_physics_interpolation_fraction(), delta)
		var k := 1.0 - exp(-15.0 * delta)
		speed = st[0]
		_vis_heading = st[1]
		_vis_pitch = st[2]
		_vis_lean = st[4]
		_vis_fork = st[10]
		_vis_shock = st[11]
		_vis_slide = st[12]
		_vis_skid = st[13]
		_vis_accel = lerpf(_vis_accel, st[14], k)  # noisy (m/s^2): still smoothed
		_vis_work = lerpf(_vis_work, st[15], k)
		player.show_remote_between()
		player.rotation.y = _vis_heading
		player.head.rotation.y = wrapf(player.net_yaw - _vis_heading, -PI, PI)
	var ease := 1.0 - exp(-12.0 * delta)
	_yaw_rate = lerpf(_yaw_rate, clampf(angle_difference(was_heading, _vis_heading) / maxf(delta, 0.002), -4.0, 4.0), ease)
	_roll_rate = lerpf(_roll_rate, clampf((_vis_lean - was_lean) / maxf(delta, 0.002), -4.0, 4.0), ease)
	var gear_now := int(_s.gear) if local_sim else int(net_state[6])
	if gear_now != _heard_gear:  # other riders' shifts (the rider hears their own from simulate)
		_seat.shifted(gear_now > _heard_gear)
		_heard_gear = gear_now
		if not player.is_local:
			Sfx.play_at("bike_shift", player.global_position)
	var flags := int(net_state[7])
	var rpm := float(_s.rpm) if local_sim else net_state[5]
	var engine_on := bool(_s.engine) if local_sim else (flags & 1) != 0
	var limiter := bool(_s.limiter) if local_sim else (flags & 2) != 0
	var clutch := float(_s.clutch) if local_sim else net_state[8]
	_draw_bike(delta, speed, rpm, clutch, engine_on)
	if not local_sim:
		_feel_ground(true)  # only for the sound of it
	_sound.update(rpm, engine_on, limiter, delta, clampf(_vis_work, 0.0, 1.0), gear_now, _vis_skid, speed, _surface in ["grass", "dirt"])
	if player.is_local:
		_owner_view(delta, speed)
		if _hud:
			_hud.show_state(absf(speed), int(_s.gear), rpm, float(_b.redline_rpm), float(_s.clutch) < 0.5, float(_s.fuel),
				float(_b.tank_l), engine_on, limiter)


# D-223 the bike and the body on it, from the numbers shown this frame.
func _draw_bike(delta: float, speed: float, rpm: float, clutch: float, engine_on: bool) -> void:
	var p: Dictionary = _look.p
	_seat.on = minf(_seat.on + delta / MOUNT_S * (1.0 + absf(speed)), 1.0)
	var on := _seat.on
	var stand := 1.0 - smoothstep(0.70, 0.98, on)  # it stands on its kickstand until the rider sits
	var lean := _vis_lean + BikeRules.wobble(speed, _look.spin_r * float(p.r_r)) + lerpf(_seat.lean_extra, -_look.stand_lean(), stand)
	var pt := Vector3(0, 0, (p.axle_r as Vector3).z if _vis_pitch >= 0.0 else (p.axle_f as Vector3).z)  # wheelie: rear contact, stoppie: front
	_pivot.transform = Transform3D(Basis(Vector3.UP, -_vis_slide) * Basis(Vector3.BACK, -lean), Vector3.UP * TYRE_ROUND * (1.0 - cos(lean))) \
		* BikeModel.about(pt, Basis(Vector3.RIGHT, _vis_pitch))
	# D-124: the frame sits down on its suspension over the wheels.
	var travel := float(_b.travel_m)
	var rest := float(_t.susp_static)
	var bars := BikeRules.bar_angle(speed, _yaw_rate, _roll_rate, float(_b.shape.wheelbase))
	_look.pose((_vis_fork - rest) * travel, (_vis_shock - rest) * travel, lerpf(bars, -BikeModel.STEER_PARK, stand))
	_look.stand(stand)
	if (stand > 0.5) != _stands:
		_stands = stand > 0.5
		Sfx.play_at("bike_stand", player.global_position)
	_look.roll(speed * delta, speed * delta if _vis_pitch < 0.06 else 0.0)
	_look.levers(1.0 - clutch, clampf(-_vis_work, 0.0, 1.0))
	_look.gauges(absf(speed) * 3.6, rpm)
	_look.lamps(engine_on, _vis_work < -0.03)
	_seat.first_person = player.is_local and not third_person
	var see := Vector2.ZERO
	if not player.is_local:
		see = Vector2(player.head.rotation.y, player.net_pitch)
	elif not third_person:
		see = Vector2(look_rel, player.pitch)
	var tilt := _pivot.transform * _look.frame.transform
	_seat.update(delta, speed, _vis_lean, _yaw_rate, _vis_accel, _vis_pitch, _vis_work, clutch, see, _look.steer_xf(), tilt)
	player.body.transform = tilt


func _owner_view(delta: float, speed: float) -> void:
	_since_look += delta
	if third_person and _since_look > RECENTER_AFTER and absf(speed) > 3.0:
		look_rel = move_toward(look_rel, 0.0, RECENTER_RATE * delta)
		player.yaw = look_yaw()
	player.head.rotation.y = look_rel
	var cam: Camera3D = player.camera
	if not _body_ready:
		_body_ready = player.body.skeleton() != null or player.body.set_model(player._model_id())  # D-211 already dressed
	player.body.visible = true
	player.body.hide_head = not third_person
	player.body.update(delta, false, false, player.health.current, false, false)
	if third_person:
		_eye = Vector3.INF
		cam.rotation.z = 0.0
		var want: Vector3 = player.head.global_transform * CAM_3P
		var from: Vector3 = player.head.global_position
		var q := PhysicsRayQueryParameters3D.create(from, want, CAM_MASK, [player.get_rid()])
		var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
		var dist := CAM_3P.length()
		if not hit.is_empty():
			dist = maxf(from.distance_to(hit.position) - 0.25, 0.4)
		cam.position = CAM_3P.normalized() * dist
		cam.position.y += _smooth.step(player.global_position, player.is_on_floor(), delta)
	else:  # D-223 out of the eyes of the seated body: its own hands, the bars and the clocks in view
		var at: Vector3 = player.body.transform * _seat.pose.eye
		_eye = at if _eye == Vector3.INF else _eye.lerp(at, 1.0 - exp(-14.0 * delta))
		at = _eye + Vector3.UP * _smooth.step(player.global_position, player.is_on_floor(), delta)
		cam.position = (player.head as Node3D).transform.affine_inverse() * at
		cam.rotation.z = -_vis_lean * 0.6


# Mount / dismount on this peer, from net_ride.
func _apply_ride() -> void:
	_ride_seen = net_ride
	replay.clear()
	_drop_left()
	var on := net_ride != ""
	if on:
		var parts := net_ride.split("|")
		bike_id = parts[0]
		model = parts[1]
		scheme = int(parts[2])
		_b = BikeRules.bike(model)
		if not multiplayer.is_server():
			_s = BikeRules.new_state(net_state[9])
			_s.engine = (int(net_state[7]) & 1) != 0
			_s.free_rpm = float(_b.idle_rpm) if bool(_s.engine) else 0.0
			heading = net_state[1]
			want_gear = int(net_state[6])
		_vis_heading = heading
		_build_visual()
		_heard_gear = int(net_state[6])
	else:
		_get_off()
	player.body.on_bike = on or _left != null
	if player.is_local:
		player.viewmodel.visible = not on
		if on:
			look_rel = 0.0
			var hud := get_tree().get_first_node_in_group("hud")
			if hud:
				_hud = BikeHud.new()
				hud.add_child(_hud)
		else:
			if _hud:
				_hud.queue_free()
				_hud = null
			player.head.rotation.y = 0.0
			player.rotation.y = player.yaw
			player.camera.position = Vector3.ZERO
			player.camera.rotation.z = 0.0
			player.body.visible = false
			player.show_held_weapon()


func _build_visual() -> void:
	if _pivot:
		_pivot.queue_free()
	_pivot = Node3D.new()
	add_child(_pivot)
	_look = BikeModel.new()
	_pivot.add_child(_look)
	_look.setup(model, scheme, bike_id)
	_seat = BikeSeat.new()
	_seat.setup(_look, _b, _t)
	_seat.on = 0.0 if absf(net_state[0]) < 1.0 else 1.0  # already riding when this PC first sees it
	player.body.ride_pose = _seat.pose
	_stands = _seat.on < 0.5
	_eye = Vector3.INF
	_yaw_rate = 0.0
	_roll_rate = 0.0
	_sound = BikeSound.new()
	_pivot.add_child(_sound)
	_sound.setup(str(_b.engine), float(_b.redline_rpm), float(_t.sound_m), _t, player.is_local, str(_b.engine) in ["vtwin", "bigtwin", "boxer"])


# D-223 off the bike. A body others see swings its leg over and steps down beside the bike it left (already parked there by the host); your own view is back
# behind your eyes at once.
func _get_off() -> void:
	if _pivot == null:
		return
	if not player.is_local and _seat.on >= 1.0 and absf(net_state[0]) < float(_t.dismount_max_mps) + 0.5 and player.life.net_state == LifeState.ALIVE:
		_left = _pivot
		_left.set_meta("at", _pivot.global_transform)
		_look.visible = false
		_sound.queue_free()
	else:
		_pivot.queue_free()
		player.body.transform = Transform3D.IDENTITY
		player.body.clear_ride_pose()
	_pivot = null
	_look = null
	_sound = null


func _swing_off(delta: float) -> void:
	_seat.on -= delta / DISMOUNT_S
	var at: Transform3D = _left.get_meta("at")
	if _seat.on <= 0.0 or player.global_position.distance_to(at.origin) > 1.6:
		_drop_left()
		player.body.on_bike = false
		return
	_seat.update(delta, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, Vector2.ZERO, Transform3D.IDENTITY, Transform3D.IDENTITY)
	player.body.global_transform = Transform3D(Basis(Vector3.UP, at.basis.get_euler().y), at.origin)


func _drop_left() -> void:
	if _left == null:
		return
	_left.queue_free()
	_left = null
	player.body.transform = Transform3D.IDENTITY
	player.body.clear_ride_pose()


@rpc("authority", "call_local", "reliable")
func _note(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.show_toast(text, 3.0)


@rpc("authority", "call_local", "unreliable")
func _sfx(id: String) -> void:
	if player.is_local:
		Sfx.play_local(id)
	else:
		Sfx.play_at(id, player.global_position + Vector3.UP * 0.6)
