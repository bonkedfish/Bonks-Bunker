# StormSound — D-224 W the sounds of the dangerous weathers, made in code (no sound files, 16-bit mono 22 kHz, on a worker thread the first time a storm is announced):
# acid (hissing and spitting on every surface), radiation (Geiger clicks, faster outside and with more dose in you; a deep hum), tornado (sirens over town from the
# nearest of the map's siren spots, and the roar of the funnel from where it stands, heard for kilometres), wind for ash and snow is the usual bed. Child of
# WeatherDirector, every peer, "Ambience" bus. Depends on: WeatherDirector (parent: air, indoors, state, coming), Tornado, HazardRules (siren spots).
class_name StormSound
extends Node3D

const RATE := 22050
const SIREN_M := 1400.0
const ROAR_M := 2600.0

var _w: WeatherDirector
var _acid: AudioStreamPlayer
var _hum: AudioStreamPlayer
var _click: AudioStreamPlayer
var _siren: AudioStreamPlayer
var _roar: AudioStreamPlayer
var _clips := {}
var _task := -1
var _click_in := 0.0
var _siren_level := 0.0


func _ready() -> void:
	_w = get_parent()
	_acid = _player("Ambience")
	_hum = _player("Ambience")
	_click = _player("SFX")
	_click.max_polyphony = 6
	_siren = _player("Ambience")
	_roar = _player("Ambience")


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	p.volume_db = -80.0
	add_child(p)
	return p


# A storm is on its way: have the clips ready.
func prepare(state: String) -> void:
	if _clips.is_empty() and _task < 0 and state in ["acid", "radiation", "tornado"]:
		_task = WorkerThreadPool.add_task(_generate)


func _process(delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if _task >= 0 or _clips.is_empty():
		return
	var out := 0.0 if _w.indoors else 1.0
	_level(_acid, "acid", _w.air[0] * lerpf(0.3, 1.0, out), -9.0)
	_level(_hum, "hum", _w.air[1] * lerpf(0.5, 1.0, out), -13.0)
	_geiger(delta, out)
	var warned: bool = _w.coming == "tornado" or (_w.state == "tornado" and Tornado.active != null)
	_siren_level = move_toward(_siren_level, 1.0 if warned else 0.0, delta / 5.0)
	var cam := get_viewport().get_camera_3d()
	_level(_siren, "siren", _siren_level * _siren_share(cam) * lerpf(0.4, 1.0, out), -7.0)
	var roar := 0.0
	if Tornado.active != null and cam:
		var d := Vector2(cam.global_position.x - Tornado.active.here.x, cam.global_position.z - Tornado.active.here.y).length()
		roar = Tornado.active.power * clampf(pow(1.0 - minf(d / ROAR_M, 1.0), 5.0), 0.0, 1.0)
		_roar.pitch_scale = lerpf(0.72, 1.0, clampf(1.0 - d / 400.0, 0.0, 1.0))
	_level(_roar, "roar", roar * lerpf(0.55, 1.0, out), 2.0)


func _level(p: AudioStreamPlayer, clip: String, level: float, db: float) -> void:
	if level <= 0.004:
		if p.playing:
			p.stop()
		return
	if not p.playing:
		p.stream = _clips[clip]
		p.play()
	p.volume_db = linear_to_db(level) + db


# How loud the nearest siren is here.
func _siren_share(cam: Camera3D) -> float:
	if cam == null:
		return 0.0
	var best := SIREN_M * 4.0
	for s: Array in HazardRules.tuning().tornado.sirens:
		best = minf(best, Vector2(cam.global_position.x - float(s[0]), cam.global_position.z - float(s[1])).length())
	return clampf(1.0 - best / (SIREN_M * 2.2), 0.06, 1.0)


# Clicks at random: few indoors, a rattle outside in the storm, and some for what is already in you.
func _geiger(delta: float, out: float) -> void:
	var rate := _w.air[1] * lerpf(1.2, 17.0, out)
	if rate <= 0.02:
		return
	_click_in -= delta
	if _click_in > 0.0:
		return
	_click_in = -log(maxf(randf(), 0.0001)) / rate
	_click.stream = _clips.click
	_click.volume_db = randf_range(-20.0, -13.0)
	_click.pitch_scale = randf_range(0.92, 1.1)
	_click.play()


# --- making them (worker thread) ---------------------------------------------------------------------------------------

func _generate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 224
	var made := {"acid": _wav(_make_acid(rng), true), "hum": _wav(_make_hum(rng), true), "click": _wav(_make_click(rng), false),
		"siren": _wav(_make_siren(), true), "roar": _wav(_make_roar(rng), true)}
	_clips = made


# High hiss with fat spits, like water in a hot pan.
func _make_acid(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := RATE * 4
	var out := PackedFloat32Array()
	out.resize(n)
	var low := 0.0
	var spit := 0.0
	for i in n:
		var w := rng.randf_range(-1.0, 1.0)
		low += (w - low) * 0.42
		if rng.randf() < 0.0011:
			spit = rng.randf_range(0.3, 1.0)
		spit *= 0.9965
		out[i] = (w - low) * (0.16 + spit * 0.6)
	return _loop_ends(out)


# The clouds hum: a few low tones that beat against each other.
func _make_hum(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := RATE * 8
	var out := PackedFloat32Array()
	out.resize(n)
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.02
		var v := sin(TAU * 55.0 * t) * 0.17 + sin(TAU * 55.5 * t) * 0.17 + sin(TAU * 110.25 * t) * 0.2 + sin(TAU * 220.75 * t) * 0.12 + sin(TAU * 331.5 * t) * 0.09 * (0.5 + 0.5 * sin(TAU * 0.25 * t))
		out[i] = v * 0.9 + low * 0.9
	return _loop_ends(out)


func _make_click(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.03)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = (rng.randf_range(-1.0, 1.0) * exp(-t * 900.0) + sin(TAU * 2600.0 * t) * exp(-t * 420.0) * 0.5) * 0.95
	return out


# A motor siren: winds up, holds, winds down, again and again, with the town's walls throwing it back.
func _make_siren() -> PackedFloat32Array:
	var n := RATE * 12
	var dry := PackedFloat32Array()
	dry.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var up := smoothstep(0.0, 4.5, t) * (1.0 - smoothstep(7.0, 12.0, t))
		phase += lerpf(215.0, 466.0, up) / RATE
		var s := phase * TAU
		var v := sin(s) * 0.5 + sin(s * 2.0) * 0.26 + sin(s * 3.0) * 0.2 + sin(s * 4.0) * 0.08 + sin(s * 5.0) * 0.07
		dry[i] = v * (0.22 + 0.78 * up)
	var out := PackedFloat32Array()
	out.resize(n)
	var low := 0.0
	for i in n:  # echoes, and the air between
		var v := dry[i] * 0.6 + dry[(i - 6400 + n) % n] * 0.34 + dry[(i - 14700 + n) % n] * 0.22 + dry[(i - 27000 + n) % n] * 0.13
		low += (v - low) * 0.3
		out[i] = low * 0.8
	return out


# The freight train everybody talks about: brown noise with a slow heave and a rattle in it.
func _make_roar(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := RATE * 7
	var out := PackedFloat32Array()
	out.resize(n)
	var b := 0.0
	var mid := 0.0
	var mid2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var w := rng.randf_range(-1.0, 1.0)
		b = clampf(b + w * 0.05, -1.0, 1.0) * 0.996
		mid += (w - mid) * 0.09
		mid2 += (mid - mid2) * 0.02
		var heave := 0.8 + 0.12 * sin(TAU * t * 5.0 / 7.0) + 0.08 * sin(TAU * t * 13.0 / 7.0)
		out[i] = (b * 0.6 + (mid - mid2) * 2.6 * (0.75 + 0.25 * sin(TAU * t * 41.0 / 7.0))) * heave
	return _loop_ends(out)


# The last 0.25 s melts into the first, so the loop has no step.
func _loop_ends(s: PackedFloat32Array) -> PackedFloat32Array:
	var m := int(RATE * 0.25)
	var n := s.size() - m
	for i in m:
		var k := float(i) / m
		s[i] = s[i] * sqrt(k) + s[n + i] * sqrt(1.0 - k)
	return s.slice(0, n)


func _wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = samples.size()
	return w
