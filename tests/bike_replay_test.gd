# BikeReplayTest - D-223: another player's bike must move as evenly as the bike itself (coop_test 13 measured 8.1 deg a tick on the copy against 3.1). No game, no
# network: BikeRules swings a bike from side to side at 60 ticks a second, a packet every third tick arrives 80 +- 30 ms later or not at all (2 and 10 %), and the
# guest draws it with 30, 60, 75, 144 and 240 frames a second through ClockFilter and BikeReplay. Compares the biggest step of lean and pitch and the evenness of the
# heading; the old way (whole ticks, nothing after the last packet) is measured too. Limits: 1.2 x with 2 % lost, 1.5 x with 10 %. Writes tests/_look/bike_replay.txt, last line "N failure(s)".
# Depends on: BikeRules, BikeReplay, ClockFilter, data/net/sync.json.
extends Node

const DT := 1.0 / 60.0
const SECONDS := 40.0

var _out := PackedStringArray()
var _fails := 0


func _ready() -> void:
	for loss: float in [0.02, 0.10]:
		for fps: float in [30.0, 60.0, 75.0, 144.0, 240.0]:
			_run(fps, loss)
	_out.append("%d failure(s)" % _fails)
	print("\n".join(_out))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/bike_replay.txt", FileAccess.WRITE)
	f.store_string("\n".join(_out))
	f.close()
	get_tree().quit(mini(_fails, 1))


func _run(fps: float, loss: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var t := BikeRules.tuning()
	var b := BikeRules.bike("dirt_250")
	var s := BikeRules.new_state(50.0)
	s.speed = 12.0
	s.gear = 3
	var heading := 0.0
	var packets: Array = []  # [arrives, tick, state]
	var own := 0.0
	var last := 0.0
	var ticks := int(SECONDS * 60.0)
	for i in ticks:  # the host
		var steer := 1.0 if fmod(i * DT, 2.4) < 1.2 else -1.0
		BikeRules.step(s, b, t, 0.3, 1.0 if fmod(i * DT, 7.0) > 6.2 else 0.0, steer, 0.0, false, true, DT)
		heading = wrapf(heading + float(s.yaw_rate) * DT, -PI, PI)
		own = maxf(own, absf(float(s.lean) - last))
		last = float(s.lean)
		if i % 3 == 0 and rng.randf() >= loss:
			var st := PackedFloat32Array([s.speed, heading, s.pitch, s.pitch_rate, s.lean, s.rpm, s.gear, 1, 1, 5, 0.3, 0.3, 0, 0, 0, 0])
			packets.append([i * DT + 0.08 + rng.randf_range(-0.03, 0.03), i, st])
	packets.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	# the guest: physics ticks and frames on its own clock
	var clock := ClockFilter.new(DataLoader.load_json("res://data/net/sync.json").clock, 60.0, 0.05)
	var replay := BikeReplay.new()
	var next := 0
	var next_tick := 0.0137
	var worst := 0.0
	var worst_old := 0.0
	var shown := INF
	var shown_old := INF
	var top := 0.0
	var backwards := 0
	var shown_way := INF
	var frame := 1.0 / fps
	var before := -frame
	var n := int(SECONDS * fps)
	for i in n:
		var now := i * frame + (rng.randf_range(-0.1, 0.1) * frame)  # frames never come quite evenly
		var dt := maxf(now - before, 0.001)
		before = now
		while next < packets.size() and float(packets[next][0]) <= now:
			clock.hear(packets[next][1], packets[next][0])
			replay.push(packets[next][1], packets[next][2])
			next += 1
		while next_tick <= now:
			clock.step(DT, next_tick)
			next_tick += DT
		if replay.is_empty() or now < 1.0:
			continue
		var part := clampf((now - (next_tick - DT)) / DT, 0.0, 1.0)
		var got := replay.sample(clock.tick() + part, dt)
		var old := _old(packets, next, clock.tick())
		if shown != INF:
			worst = maxf(worst, absf(got[4] - shown) / maxf(dt * 60.0, 0.25))
			worst_old = maxf(worst_old, absf(old - shown_old) / maxf(dt * 60.0, 0.25))
			var turn := angle_difference(shown_way, got[1])
			backwards += int(absf(got[4]) > 0.35 and turn * got[4] > 0.004)
		shown = got[4]
		shown_old = old
		shown_way = got[1]
		top = maxf(top, absf(got[4]))
	var good := worst <= own * (1.2 if loss < 0.05 else 1.5) and top > deg_to_rad(float(b.lean_deg)) * 0.85 and backwards == 0
	_fails += int(not good)
	_out.append("%s %3d frames/s, %2d %% lost: the bike's own biggest step %.2f deg a tick, the copy's %.2f (the old way %.2f), leaned up to %.0f deg, turned back %d times" % ["ok  " if good else "FAIL",
		int(fps), int(loss * 100.0), rad_to_deg(own), rad_to_deg(worst), rad_to_deg(worst_old), rad_to_deg(top), backwards])


# As it was: the last whole tick, and standing still after the newest packet.
func _old(packets: Array, next: int, at: float) -> float:
	var a: Array = []
	var b: Array = []
	for i in range(maxi(next - 12, 0), next):
		var p: Array = packets[i]
		if p[1] <= at and (a.is_empty() or p[1] > a[1]):
			a = p
		if p[1] > at and (b.is_empty() or p[1] < b[1]):
			b = p
	if a.is_empty():
		return float((b[2] as PackedFloat32Array)[4]) if not b.is_empty() else 0.0
	if b.is_empty():
		return (a[2] as PackedFloat32Array)[4]
	return lerpf((a[2] as PackedFloat32Array)[4], (b[2] as PackedFloat32Array)[4], (at - a[1]) / float(b[1] - a[1]))
