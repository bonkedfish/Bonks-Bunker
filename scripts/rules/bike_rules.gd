# BikeRules — pure motorcycle rules (D-083): the bikes from data/vehicles/bikes.json, and one physics tick of a ridden
# bike: clutch (engagement 0..1, eases out over clutch_release_s), a free-revving engine that locks to the rear wheel as
# the clutch comes out, gears with a rev limiter, a torque curve, brakes, rolling / engine braking and drag (top speed
# comes out of the top gear's redline), stalling (clutch out in gear below stall rpm), fuel, lean-steering (turn rate
# from lean and speed, a slow paddle-turn when nearly stopped) and pitch (throttle / clutch-kick wheelies, brake
# stoppies, leaning back / forward, free pitch in the air). Also: when a bike crashes, crash damage, refuelling, and
# which bike (if any) is parked in a map cell for a world.
# D-124 chassis(): suspension (a spring-damper per end in fractions of travel: brake dive, drive squat, the lifted
# end of a wheelie / stoppie unloading, bumps from the ground), forgiving skids (braking while steering at speed, or
# a power slide leaned over on the gas in 1st / 2nd: the tail steps out as far as you steer, the slide adds turn,
# never a crash) and
# rider_shift() (how far the rider leans past the bike and shifts fore / aft / sideways).
# State `s` is a Dictionary mutated in place (no allocation per tick): speed (m/s along the heading, < 0 = pushed back),
# rpm, free_rpm, gear (0 = neutral), clutch, lean (rad, + = right), pitch (rad, + = nose up), pitch_rate, yaw_rate
# (d rotation.y / dt), drive (m/s^2 last tick), engine (running), limiter, stalled / out_of_gas (set on the tick it
# happens; the caller clears them), fuel (litres); D-124: fork / shock (0..1 of travel compressed), fork_v / shock_v,
# skid (0..1), slide (rad, + = nose right of the direction of travel).
# D-223 (realistic but forgiving), further state: thr = how far the throttle is open (it takes a moment), bf / br = pressure on the front / rear
# brake (front builds slower, takes most of the work, never locks; the rear may lock and slide), decel = m/s^2 the brakes gave, lean_v = roll rate (the
# bike falls into a turn and rises out of it, heavy ones slowly), bar = the slow-speed steering, lock / spin = rear wheel locked / spinning 0..1,
# mu / drag / rough = the ground under the wheels (BikeSurface sets them), way = m ridden (bumps).
# Inputs: throttle / brake 0..1, steer -1..1 (+ = right), rider -1..1 (+ = lean back), clutch_held.
# Pure: no scene or rendering dependencies. Depends on: DataLoader.
class_name BikeRules
extends RefCounted

const PATH := "res://data/vehicles/bikes.json"
const GRAVITY := 9.8
const SCHEMA := {"note": TYPE_STRING, "tuning": TYPE_DICTIONARY, "bikes": TYPE_DICTIONARY}
const BIKE_SCHEMA := {
	"name": TYPE_STRING, "gear_top_kmh": TYPE_ARRAY, "idle_rpm": TYPE_FLOAT, "redline_rpm": TYPE_FLOAT,
	"accel": TYPE_FLOAT, "torque": TYPE_ARRAY, "wheelie": TYPE_FLOAT, "lean_deg": TYPE_FLOAT, "brake": TYPE_FLOAT,
	"tank_l": TYPE_FLOAT, "engine": TYPE_STRING, "spawn_weight": TYPE_FLOAT, "shape": TYPE_DICTIONARY, "travel_m": TYPE_FLOAT,
	"schemes": TYPE_ARRAY,
	"mass_kg": TYPE_FLOAT, "agility": TYPE_FLOAT, "engine_brake": TYPE_FLOAT, "offroad": TYPE_FLOAT, "near": TYPE_ARRAY,
}
const TUNING_KEYS := ["clutch_release_s", "stall_rpm_frac", "rev_up_rpm_s", "rev_down_rpm_s", "rolling_mps2",
	"engine_brake_mps2", "low_speed_turn", "turn_grip", "full_lean_mps", "gravity_pitch", "rider_pitch", "air_pitch",
	"pitch_damping", "pitch_spring", "clutch_kick", "stoppie", "loop_deg", "endo_deg", "land_pitch_deg", "land_vy", "impact_mps",
	"crash_safe_mps", "crash_damage_per_mps", "crash_damage_max", "knock_off_damage", "back_push_mps", "idle_lpm",
	"full_lpm", "gas_can_l", "spawn_chance", "dismount_max_mps", "zombie_hit_mps", "zombie_damage_per_mps",
	"zombie_hit_slow", "parked_view_m", "sound_m", "susp_static", "susp_spring", "susp_damping", "dive_per_mps2",
	"squat_per_mps2", "bump_gain", "skid_min_mps", "skid_full_mps", "skid_rate", "slide_deg", "slide_rate", "slide_turn",
	"throttle_s", "front_brake_s", "rear_brake_s", "front_share", "load_shift", "drive_share", "grip_lean", "counter_steer", "gyro_mps", "bar_rate", "rough_susp",
	"ledge_m", "ledge_slow", "rider_lean_extra", "rider_shift_m", "rider_hang_m", "engine_gear_pitch"]

static var _data: Dictionary = {}


# The whole file, validated once ({} when it is broken).
static func data() -> Dictionary:
	if _data.is_empty():
		var d := DataLoader.load_validated(PATH, SCHEMA)
		if d.is_empty():
			return {}
		for key: String in TUNING_KEYS:
			if typeof(d.tuning.get(key)) != TYPE_FLOAT:
				push_error("BikeRules: tuning '%s' missing or not a number" % key)
				return {}
		for id: String in d.bikes:
			if not DataLoader.validate(d.bikes[id], BIKE_SCHEMA, PATH + ":" + id):
				return {}
		_data = d
	return _data


static func tuning() -> Dictionary:
	return data().get("tuning", {})


static func bike(id: String) -> Dictionary:
	return data().get("bikes", {}).get(id, {})


static func has_bike(id: String) -> bool:
	return data().get("bikes", {}).has(id)


static func new_state(fuel: float) -> Dictionary:
	return {"speed": 0.0, "rpm": 0.0, "free_rpm": 0.0, "gear": 0, "clutch": 1.0, "lean": 0.0, "pitch": 0.0,
		"pitch_rate": 0.0, "yaw_rate": 0.0, "drive": 0.0, "engine": fuel > 0.0, "limiter": false, "stalled": false,
		"out_of_gas": false, "fuel": fuel, "fork": 0.3, "fork_v": 0.0, "shock": 0.3, "shock_v": 0.0, "skid": 0.0,
		"slide": 0.0,
		"thr": 0.0, "bf": 0.0, "br": 0.0, "decel": 0.0, "lean_v": 0.0, "bar": 0.0, "lock": 0.0, "spin": 0.0, "mu": 1.0, "drag": 0.0, "rough": 0.0, "way": 0.0}


static func gears(b: Dictionary) -> int:
	return (b.gear_top_kmh as Array).size()


# Road speed (m/s) at the redline in gear g (1-based); 0 for neutral.
static func top_mps(b: Dictionary, g: int) -> float:
	var tops: Array = b.gear_top_kmh
	return float(tops[clampi(g, 1, tops.size()) - 1]) / 3.6 if g > 0 else 0.0


# Torque fraction at rpm fraction x (0..1 of the redline), linear between the data points.
static func torque(b: Dictionary, x: float) -> float:
	var pts: Array = b.torque
	if x <= float(pts[0][0]):
		return float(pts[0][1])
	for i in range(1, pts.size()):
		if x <= float(pts[i][0]):
			var a: Array = pts[i - 1]
			var c: Array = pts[i]
			return lerpf(float(a[1]), float(c[1]), (x - float(a[0])) / maxf(float(c[0]) - float(a[0]), 0.0001))
	return float(pts[pts.size() - 1][1])


# Sequential box: N <-> 1 <-> 2 ... Only with the clutch pulled in (D-083: manual with clutch). True when it shifted.
static func shift(s: Dictionary, b: Dictionary, want: int) -> bool:
	var g := int(s.gear)
	var w := clampi(want, 0, gears(b))
	if w == g or float(s.clutch) > 0.5:
		return false
	s.gear = g + signi(w - g)  # one step per tick
	return true


static func step(s: Dictionary, b: Dictionary, t: Dictionary, throttle: float, brake: float, steer: float,
		rider: float, clutch_held: bool, on_floor: bool, dt: float) -> void:
	var g := int(s.gear)
	var redline := float(b.redline_rpm)
	var idle := float(b.idle_rpm)
	var running := bool(s.engine)
	s.thr = move_toward(float(s.thr), throttle, dt / float(t.throttle_s) * (1.0 if throttle > float(s.thr) else 2.0))
	var thr := float(s.thr) if running else 0.0
	var mu := float(s.mu)
	var v1 := top_mps(b, 1)
	var vg := top_mps(b, g)
	var wheel := absf(float(s.speed)) / vg * redline if g > 0 else 0.0
	# Clutch: in at once, out over clutch_release_s; on the gas below idle-speed it slips longer (a launch), with no
	# gas it bites at the normal pace (so dumping it from a standstill stalls).
	var rate := 1.0 / float(t.clutch_release_s)
	if g > 0 and thr > 0.1:
		rate *= clampf(wheel / idle, 0.2, 1.0)
	s.clutch = 0.0 if clutch_held else minf(float(s.clutch) + rate * dt, 1.0)
	var e := float(s.clutch) if g > 0 else 0.0
	# Engine: revs freely toward the throttle; the clutch blends it onto the rear wheel.
	var target := idle + thr * (redline - idle) if running else 0.0
	var free := float(s.free_rpm)
	free = move_toward(free, target, (float(t.rev_up_rpm_s) if target > free else float(t.rev_down_rpm_s)) * redline / 10500.0 * dt)  # big slow engines pick up revs slowly
	var rpm := lerpf(free, wheel, e) if g > 0 else free
	if e >= 1.0 and running:
		free = wheel  # locked to the wheel: a later clutch pull starts from here
	s.limiter = false
	var drive := 0.0
	if running and g > 0:
		drive = thr * torque(b, clampf(rpm / redline, 0.0, 1.0)) * float(b.accel) * (v1 / vg) * e
		if rpm >= redline:
			drive = 0.0
			s.limiter = true
			rpm = redline
			free = minf(free, redline)
	s.free_rpm = free
	var hold := mu * GRAVITY * float(t.drive_share)  # what the rear tyre can pass on: past it the wheel spins
	s.spin = move_toward(float(s.spin), clampf(drive / maxf(hold, 0.1) - 1.0, 0.0, 1.0) if on_floor else 0.0, 5.0 * dt)
	drive = minf(drive, hold)
	var engine_brake := 0.0
	if g > 0 and e > 0.5 and thr < 0.05:
		engine_brake = float(b.engine_brake) * float(t.engine_brake_mps2) * clampf(rpm / redline, 0.0, 1.0) * (v1 / vg) * e
	var vtop := top_mps(b, gears(b))
	var drag_k := float(b.accel) * (v1 / vtop) * torque(b, 1.0) / (vtop * vtop) * 0.85  # top gear just reaches its redline
	var speed := float(s.speed)
	var stop := _brakes(s, b, t, brake, rider, absf(speed), dt) if on_floor else 0.0
	s.decel = stop
	s.way = fmod(float(s.way) + speed * dt, 1000.0)
	if on_floor:
		speed += drive * dt
		if speed > 0.0:
			var dec := stop + float(s.drag) + float(t.rolling_mps2) + engine_brake + drag_k * speed * speed
			speed = maxf(speed - dec * dt, 0.0)
		if brake > 0.5 and speed <= 0.3 and (g == 0 or e < 0.5 or not running):
			speed = move_toward(speed, -float(t.back_push_mps), 3.0 * dt)  # paddle it backwards
		elif speed < 0.0 and brake <= 0.5:
			speed = move_toward(speed, 0.0, 3.0 * dt)
	else:
		speed -= signf(speed) * drag_k * speed * speed * dt
	s.speed = speed
	# Stall: clutch out, in gear, wheel too slow for the engine.
	if running and g > 0 and e >= 1.0 and wheel < idle * float(t.stall_rpm_frac) and speed >= 0.0:
		s.engine = false
		s.stalled = true
		running = false
	s.rpm = rpm if running else 0.0
	s.drive = drive
	# Lean + turn rate.
	var v := absf(speed)
	var full := clampf(v / float(t.full_lean_mps), 0.0, 1.0)
	# D-223 weight: the bike rolls into the lean like something heavy (critically damped, never past it), slower at speed (the wheels are gyroscopes) and with
	# less lean where the ground gives less grip: it runs wide there instead of falling.
	var most := deg_to_rad(float(b.lean_deg)) * lerpf(1.0, clampf(mu, 0.3, 1.0), float(t.grip_lean))
	var quick := float(b.agility) / (1.0 + v / float(t.gyro_mps))
	var lean_v := float(s.lean_v) + ((steer * most * full - float(s.lean)) * quick * quick - 2.0 * quick * float(s.lean_v)) * dt
	s.lean_v = lean_v
	s.lean = clampf(float(s.lean) + lean_v * dt, -most * 1.02, most * 1.02) if absf(float(s.lean)) <= most else move_toward(float(s.lean), 0.0, 2.0 * dt)
	s.bar = move_toward(float(s.bar), steer, float(t.bar_rate) * dt)
	var turn := lerpf(float(s.bar) * float(t.low_speed_turn) * clampf(0.35 + v * 0.65, 0.0, 1.0), GRAVITY * tan(float(s.lean)) * float(t.turn_grip) / maxf(v, 0.1),
		clampf((v - 2.0) / 4.0, 0.0, 1.0))
	turn -= lean_v * float(t.counter_steer) * clampf((v - 6.0) / 12.0, 0.0, 1.0)  # a push the other way starts the turn
	if speed < 0.0:
		turn = -turn * 0.5
	s.yaw_rate = -turn if on_floor else 0.0
	# Pitch.
	var p := float(s.pitch)
	var w := float(s.pitch_rate)
	var grav := float(t.gravity_pitch)
	var spring := float(t.pitch_spring)  # with gravity: a steady throttle holds a steady wheelie / stoppie angle
	if on_floor:
		var kick := float(t.clutch_kick) * maxf(free - wheel, 0.0) / 1000.0 * thr if g > 0 and e > 0.0 and e < 1.0 else 0.0
		var up := float(b.wheelie) * drive + kick + maxf(rider, 0.0) * float(t.rider_pitch)
		var down := float(t.stoppie) * stop * clampf(v / 5.0, 0.0, 1.0) * (1.0 + maxf(-rider, 0.0) * 0.6) \
			+ maxf(-rider, 0.0) * float(t.rider_pitch)
		if p > 0.0 or (p == 0.0 and up > grav):  # wheelie: rear wheel down
			w += (up - grav * cos(p) - spring * p - brake * float(b.brake) * 0.6 - float(t.pitch_damping) * w) * dt
			p += w * dt
			if p < 0.0:
				p = 0.0
				w = 0.0
		elif p < 0.0 or (p == 0.0 and down > grav):  # stoppie: front wheel down
			w += (-down + grav * cos(p) - spring * p - float(t.pitch_damping) * w) * dt
			p += w * dt
			if p > 0.0:
				p = 0.0
				w = 0.0
		else:
			p = 0.0
			w = 0.0
	else:
		w += (rider * float(t.air_pitch) - 0.4 * w) * dt
		p += w * dt
	s.pitch = p
	s.pitch_rate = w
	# Fuel.
	if running:
		s.fuel = maxf(float(s.fuel) - (float(t.idle_lpm) + float(t.full_lpm) * thr * clampf(rpm / redline, 0.0, 1.0)) * dt / 60.0, 0.0)
		if float(s.fuel) <= 0.0:
			s.engine = false
			s.out_of_gas = true


# D-223: m/s^2 the brakes give this tick. Pressure builds up; braking throws the weight on the front wheel, which can then take more and never locks; the rear
# gets light and locks when pressed hard, which only makes it slide (chassis()). Leaning back (rider > 0) = the rear brake alone.
static func _brakes(s: Dictionary, b: Dictionary, t: Dictionary, brake: float, rider: float, v: float, dt: float) -> float:
	var front := brake * (1.0 - clampf(rider, 0.0, 1.0) * 0.85)
	s.bf = move_toward(float(s.bf), front, dt / float(t.front_brake_s) * (1.0 if front > float(s.bf) else 3.0))
	s.br = move_toward(float(s.br), brake, dt / float(t.rear_brake_s) * (1.0 if brake > float(s.br) else 3.0))
	var share := float(t.front_share)
	var most := float(b.brake)
	var shift := float(t.load_shift) * float(s.decel) / GRAVITY  # weight on the front wheel: 0.5 at rest
	var grip := float(s.mu) * GRAVITY * 1.05
	var f := minf(float(s.bf) * most * share, grip * clampf(0.5 + shift, 0.0, 0.95))
	var hold := grip * clampf(0.5 - shift, 0.05, 1.0)
	var want := float(s.br) * most * (1.0 - share)
	if rider > 0.0:
		want *= 1.0 + rider * 0.6
	else:  # an ordinary squeeze: the rider's foot eases off before the wheel stands still (a chirp on the road, a skid on loose ground)
		want = minf(want, hold * lerpf(1.35, 1.08, clampf((float(s.mu) - 0.5) * 2.0, 0.0, 1.0)))
	s.lock = move_toward(float(s.lock), clampf((want / maxf(hold, 0.1) - 1.0) * 2.5, 0.0, 1.0) if v > 2.0 else 0.0, 6.0 * dt)
	return f + minf(want, hold)


# How hard the brakes work, 0..1 of the bike's best (what chassis() and the look take for "brake").
static func braking(s: Dictionary, b: Dictionary) -> float:
	return clampf(float(s.decel) / maxf(float(b.brake), 0.1), 0.0, 1.0)


# D-223, for the look: how far the bars are turned (rad, + = right) at this speed, turn rate (d rotation.y / dt) and roll rate: far at walking pace, a hair at
# speed, and for a moment the other way when the bike is tipped into a turn (counter-steering).
static func bar_angle(speed: float, yaw_rate: float, lean_v: float, wheelbase: float) -> float:
	var v := maxf(absf(speed), 1.0)
	var a := atan(wheelbase * -yaw_rate * (1.0 if speed >= -0.1 else -1.0) / v) * lerpf(1.0, 0.45, clampf((v - 3.0) / 9.0, 0.0, 1.0))
	return clampf(a - lean_v * 0.055 * clampf((v - 3.0) / 8.0, 0.0, 1.0), -0.62, 0.62)


# D-223, for the look: the small sway of a bike at walking pace (rad of roll), out of the metres ridden; none when stopped or above ~15 km/h.
static func wobble(speed: float, way: float) -> float:
	var v := absf(speed)
	return (sin(way * 2.1) + 0.6 * sin(way * 3.7 + 1.0)) * 0.016 * smoothstep(0.2, 1.0, v) * (1.0 - smoothstep(2.0, 4.5, v))


# D-124: one tick of the chassis, right after step(): suspension, skid and slide. ground_dv = how much faster the
# ground pushed the bike up this tick (m/s; a landing is + its fall speed).
static func chassis(s: Dictionary, b: Dictionary, t: Dictionary, throttle: float, brake: float, steer: float,
		on_floor: bool, ground_dv: float, dt: float) -> void:
	var v := absf(float(s.speed))
	var p := float(s.pitch)
	var rest := float(t.susp_static)
	var decel := brake * float(b.brake) * clampf(v / 2.0, 0.0, 1.0) if on_floor else 0.0
	var drive := maxf(float(s.drive), 0.0) if on_floor else 0.0
	var fork_t := clampf(rest + decel * float(t.dive_per_mps2) - drive * float(t.squat_per_mps2) * 0.5, 0.0, 1.0)
	var shock_t := clampf(rest + drive * float(t.squat_per_mps2) - decel * float(t.dive_per_mps2) * 0.4, 0.0, 1.0)
	if not on_floor:
		fork_t = 0.0  # in the air both ends hang out
		shock_t = 0.0
	elif p > 0.02:
		fork_t = 0.0  # wheelie: the front is off the ground
	elif p < -0.02:
		shock_t = 0.0  # stoppie: the rear is
	var kick := maxf(ground_dv, 0.0) * float(t.bump_gain) if on_floor else 0.0
	if on_floor and float(s.rough) > 0.0:  # uneven ground works both ends, the rear one wheelbase later
		var amp := float(s.rough) * float(t.rough_susp) * clampf(v / 6.0, 0.0, 1.0)
		var w := float(s.way)
		fork_t = clampf(fork_t + amp * _bumps(w), 0.0, 1.0)
		shock_t = clampf(shock_t + amp * _bumps(w - 1.45), 0.0, 1.0)
	var k := float(t.susp_spring)
	var c := float(t.susp_damping)
	var fv := float(s.fork_v) + (k * (fork_t - float(s.fork)) - c * float(s.fork_v)) * dt + kick
	var sv := float(s.shock_v) + (k * (shock_t - float(s.shock)) - c * float(s.shock_v)) * dt + kick
	var f := float(s.fork) + fv * dt
	var sh := float(s.shock) + sv * dt
	if f < 0.0 or f > 1.0:  # topped / bottomed out
		f = clampf(f, 0.0, 1.0)
		fv = 0.0
	if sh < 0.0 or sh > 1.0:
		sh = clampf(sh, 0.0, 1.0)
		sv = 0.0
	s.fork = f
	s.fork_v = fv
	s.shock = sh
	s.shock_v = sv
	# Skid: braking while steering at speed (some even straight from high speed), or a power slide on the gas leaned
	# over in 1st / 2nd. Forgiving: it eases in and out and only ever helps the turn.
	var target := 0.0
	if on_floor and v > float(t.skid_min_mps) and absf(p) < 0.1:
		var fast := clampf((v - float(t.skid_min_mps)) / maxf(float(t.skid_full_mps) - float(t.skid_min_mps), 0.1), 0.0, 1.0)
		target = brake * fast * (0.35 + 0.65 * absf(steer))
		var g := int(s.gear)
		var lean_max := deg_to_rad(float(b.lean_deg))
		if g >= 1 and g <= 2 and bool(s.engine):
			target = maxf(target, throttle * clampf((absf(float(s.lean)) - lean_max * 0.5) / (lean_max * 0.5), 0.0, 1.0))
		target = maxf(target, maxf(float(s.lock) * lerpf(0.5, 1.0, fast), float(s.spin) * 0.8))  # D-223 the rear wheel locked or spinning
	s.skid = move_toward(float(s.skid), clampf(target, 0.0, 1.0), float(t.skid_rate) * dt)
	# D-133: the tail only steps out while you steer (it used to swing out on straight braking and on any lean -
	# bikes looked like they drifted sideways); the skid itself (sound) still comes on straight braking.
	var slide_to := steer * float(s.skid) * deg_to_rad(float(t.slide_deg)) * clampf(1.6 - 0.6 * float(s.mu), 1.0, 1.4)  # further on loose ground
	s.slide = move_toward(float(s.slide), slide_to, float(t.slide_rate) * dt)


static func _bumps(w: float) -> float:
	return (sin(w * 1.9) + sin(w * 4.3 + 0.7) * 0.7 + sin(w * 9.1 + 2.1) * 0.4) * 0.5


# D-124: the extra turn a slide gives (d rotation.y / dt, same convention as yaw_rate) - the forgiving part.
static func slide_yaw_rate(s: Dictionary, t: Dictionary) -> float:
	return -float(s.slide) * float(t.slide_turn)


# D-124: the rider's weight shift for the look: x = extra roll past the bike (rad, same sign as lean), y = fore / aft
# (m, + = back), z = sideways hang toward the inside of the turn (m, + = right). drive / pitch / brake decel move them
# back and forth; rider (-1 forward .. +1 back, the lean keys) adds to it.
static func rider_shift(lean: float, drive: float, pitch: float, rider: float, lean_max_deg: float, t: Dictionary) -> Vector3:
	var fore := clampf((drive / 10.0) + pitch * 0.5 + rider * 0.5, -1.0, 1.0) * float(t.rider_shift_m)
	var lean_frac := clampf(lean / maxf(deg_to_rad(lean_max_deg), 0.01), -1.0, 1.0)
	return Vector3(lean * float(t.rider_lean_extra), fore, lean_frac * float(t.rider_hang_m))


# B: the engine restarts with fuel, and the clutch in or in neutral.
static func can_start(s: Dictionary) -> bool:
	return not bool(s.engine) and float(s.fuel) > 0.0 and (int(s.gear) == 0 or float(s.clutch) < 0.5)


static func start(s: Dictionary, b: Dictionary) -> void:
	s.engine = true
	s.free_rpm = float(b.idle_rpm)


# Crash reasons ("" = none).
static func pitch_crash(s: Dictionary, t: Dictionary) -> String:
	if float(s.pitch) > deg_to_rad(float(t.loop_deg)):
		return "looped it"
	if float(s.pitch) < -deg_to_rad(float(t.endo_deg)):
		return "went over the bars"
	return ""


# D-214 solid curbs: the vertical speed a tick starts with. Riding up something small (a curb, a sidewalk edge: less than
# HOP_CLIMB_M gained so far) never throws the bike in the air; a real hill or ramp still does.
const HOP_CLIMB_M := 0.4


static func ride_vy(vy: float, on_floor: bool, climb: float, gravity: float, dt: float) -> float:
	if not on_floor:
		return vy - gravity * dt
	return vy if climb >= HOP_CLIMB_M else minf(vy, 0.0)


# Height gained in one go: grows while the wheels climb, starts over when the ground levels out or drops.
static func climb_after(climb: float, rise: float, on_floor: bool) -> float:
	return climb + rise if on_floor and rise > 0.002 else 0.0


# D-221 what is left of the speed after rolling over a ledge `height` m high ("ledge_slow" of it is gone at ledge_m).
static func ledge_speed(speed: float, height: float, t: Dictionary) -> float:
	return speed * (1.0 - float(t.ledge_slow) * clampf(height / float(t.ledge_m), 0.0, 1.0))


static func landing_crash(pitch: float, vy: float, t: Dictionary) -> String:
	if vy < -float(t.land_vy):
		return "landed too hard"
	if absf(pitch) > deg_to_rad(float(t.land_pitch_deg)):
		return "landed crooked"
	return ""


static func impact_crash(speed_before: float, speed_after: float, t: Dictionary) -> String:
	return "hit something" if speed_before - speed_after > float(t.impact_mps) else ""


static func crash_damage(speed: float, t: Dictionary) -> float:
	return clampf((absf(speed) - float(t.crash_safe_mps)) * float(t.crash_damage_per_mps), 0.0, float(t.crash_damage_max))


# [new fuel, gas cans used] filling from `cans` gas cans.
static func refuel(fuel: float, cans: int, b: Dictionary, t: Dictionary) -> Array:
	var used := 0
	var tank := float(b.tank_l)
	while used < cans and fuel < tank - 0.05:
		fuel = minf(fuel + float(t.gas_can_l), tank)
		used += 1
	return [fuel, used]


# The bike parked in map cell `cell` of the world with seed `world_seed`, or {} for none:
# {model, scheme, fuel, marker (index into marker_count road markers), yaw, offset [x, z]}. Same answer every time. at = the cell's middle on the map: a bike
# with "near" [x, z, metres] is only found around there (D-223 the police bike downtown).
static func cell_bike(world_seed: int, cell: Vector2i, marker_count: int, at := Vector2.INF) -> Dictionary:
	var d := data()
	if d.is_empty() or marker_count <= 0:
		return {}
	var t: Dictionary = d.tuning
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, cell.x, cell.y, "bike"])
	if rng.randf() >= float(t.spawn_chance):
		return {}
	var total := 0.0
	for id: String in d.bikes:
		total += _weight_at(d.bikes[id], at)
	var pick := rng.randf() * total
	var model := ""
	for id: String in d.bikes:
		if _weight_at(d.bikes[id], at) <= 0.0:
			continue
		model = id
		pick -= _weight_at(d.bikes[id], at)
		if pick <= 0.0:
			break
	var b: Dictionary = d.bikes[model]
	var fs: Array = t.get("fuel_spawn", [0.2, 0.6])
	return {"model": model, "scheme": rng.randi() % (b.schemes as Array).size(),
		"fuel": snappedf(float(b.tank_l) * rng.randf_range(float(fs[0]), float(fs[1])), 0.1),
		"marker": rng.randi() % marker_count, "yaw": rng.randf() * TAU,
		"offset": [rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5)]}


static func _weight_at(b: Dictionary, at: Vector2) -> float:
	var near: Array = b.near
	if near.size() == 3 and (at == Vector2.INF or at.distance_to(Vector2(near[0], near[1])) > float(near[2])):
		return 0.0
	return float(b.spawn_weight)
