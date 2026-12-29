# BikeSound - D-083, D-223: everything a ridden motorcycle sounds like, on every PC from the few numbers it knows. Engine: four loops by revs (idle, low, mid, high), each made
# on the gas and rolling off it; the two nearest bands play, pitched by the revs, crossfaded by revs and by how far the throttle is open; the limiter chops them; shutting the
# throttle at high revs lets a few pops go in the exhaust. With speed: tyres on road or loose ground, wind round the rider (only his own ears), chain rattle or shaft
# hum; the skid by the ground. Heard from afar: quieter, duller (attenuation filter), and higher or lower as it comes or goes. Silent and stopped out of hearing.
# Loops: assets/audio/bike_engine/<engine>_<band>_<on|off>.ogg, bike_loop/*.ogg (tools/audio/build_bike_sounds.py); revs of the loops: data/audio/bike_engines.json; levels:
# tuning "sound" in data/vehicles/bikes.json. Presentation only. No allocation per frame. Depends on: DataLoader, Sfx ("bike_pop"), the "SFX" bus.
class_name BikeSound
extends Node3D

const META_PATH := "res://data/audio/bike_engines.json"
const DIR := "res://assets/audio/bike_engine/"
const LOOPS := "res://assets/audio/bike_loop/"
const BANDS := ["idle", "low", "mid", "high"]
const C := 343.0             # m/s

static var _meta: Dictionary = {}
static var _streams: Dictionary = {}  # path -> looping AudioStreamOggVorbis, shared by all bikes

var _on: Array[AudioStreamPlayer3D] = []
var _off: Array[AudioStreamPlayer3D] = []
var _band_rpm := PackedFloat32Array()
var _road: AudioStreamPlayer3D
var _loose: AudioStreamPlayer3D
var _wind: AudioStreamPlayer3D
var _drive: AudioStreamPlayer3D
var _skid_road: AudioStreamPlayer3D
var _skid_loose: AudioStreamPlayer3D
var _max_m := 90.0
var _redline := 9000.0
var _db: Dictionary
var _gear_pitch := 0.0
var _own := false
var _chop := 0.0
var _load := 0.0
var _hot := 0.0          # the throttle was open at high revs: what is left of that
var _pops := 0
var _pop_in := 0.0
var _pop_rate := 1.0
var _dist := -1.0
var _doppler := 1.0


# own = the rider at this PC (he hears the wind). shaft = shaft or belt instead of a chain.
func setup(engine: String, redline: float, max_m: float, t: Dictionary, own := false, shaft := false) -> void:
	_max_m = max_m
	_redline = redline
	_own = own
	_db = t.sound
	_gear_pitch = float(t.engine_gear_pitch)
	_pop_rate = float((_db.pops as Dictionary).get(engine, 1.0))
	if _meta.is_empty():
		_meta = DataLoader.load_json(META_PATH)
	var rpms: Dictionary = _meta.get("engines", {}).get(engine, {})
	for band: String in BANDS:
		_band_rpm.append(float(rpms.get(band, 3000.0)))
		_on.append(_loop(DIR + "%s_%s_on.ogg" % [engine, band], 9.0, 1.0))
		_off.append(_loop(DIR + "%s_%s_off.ogg" % [engine, band], 9.0, 1.0))
	_road = _loop(LOOPS + "road.ogg", 4.0, 0.5)
	_loose = _loop(LOOPS + "loose.ogg", 4.0, 0.5)
	_drive = _loop(LOOPS + ("shaft.ogg" if shaft else "chain.ogg"), 3.0, 0.3)
	_skid_road = _loop(LOOPS + "skid_road.ogg", 7.0, 0.8)
	_skid_loose = _loop(LOOPS + "skid_loose.ogg", 6.0, 0.6)
	if own:
		_wind = _loop(LOOPS + "wind.ogg", 6.0, 0.3)
		_wind.position.y = 1.4


func _loop(path: String, unit: float, reach: float) -> AudioStreamPlayer3D:
	if not _streams.has(path):
		var s := load(path) as AudioStreamOggVorbis
		if s:
			s.loop = true
		_streams[path] = s
	var p := AudioStreamPlayer3D.new()
	p.stream = _streams[path]
	p.bus = "SFX"
	p.max_distance = _max_m * reach
	p.unit_size = unit
	p.volume_db = -80.0
	p.attenuation_filter_cutoff_hz = 4200.0  # far off only the thump is left
	p.attenuation_filter_db = -20.0
	p.position.y = 0.4
	add_child(p)
	return p


# load 0..1 = throttle open; skid 0..1; speed m/s; loose = off the road.
func update(rpm: float, engine_on: bool, limiter: bool, delta: float, gas: float, gear: int, skid: float, speed: float, loose: bool) -> void:
	var cam := get_viewport().get_camera_3d()
	var d := cam.global_position.distance_to(global_position) if cam else INF
	if d > _max_m:
		_quiet()
		return
	if not _own:  # it comes nearer: higher; it goes away: lower
		if _dist >= 0.0 and delta > 0.0:
			_doppler = lerpf(_doppler, C / maxf(C + clampf((d - _dist) / delta, -90.0, 90.0), 100.0), 1.0 - exp(-6.0 * delta))
		_dist = d
	_load = lerpf(_load, gas, 1.0 - exp(-14.0 * delta))
	_engine(rpm, engine_on, limiter, delta, gear)
	_exhaust_pops(rpm, engine_on, gas, delta)
	var v := absf(speed)
	var roll := clampf(v / 30.0, 0.0, 1.0)
	_level(_road, 0.0 if loose else sqrt(roll), float(_db.tyre_db), 0.75 + roll * 0.6)
	_level(_loose, clampf(v / 14.0, 0.0, 1.0) if loose else 0.0, float(_db.tyre_db) + 3.0, 0.8 + roll * 0.5)
	_level(_drive, clampf(v / 16.0, 0.0, 1.0), float(_db.drive_db), clampf(v / 14.0, 0.4, 2.4))
	if _wind:
		var w := clampf(v / 45.0, 0.0, 1.2)
		_level(_wind, w * w, float(_db.wind_db), 0.7 + w * 0.6)
	_level(_skid_road, 0.0 if loose else clampf(skid * 1.4 - 0.25, 0.0, 1.0), float(_db.skid_db), 0.9 + 0.25 * clampf(v / 20.0, 0.0, 1.0))
	_level(_skid_loose, clampf(skid * 1.3, 0.0, 1.0) if loose else 0.0, float(_db.skid_db) + 1.0, 0.85 + 0.3 * clampf(v / 20.0, 0.0, 1.0))


func _engine(rpm: float, engine_on: bool, limiter: bool, delta: float, gear: int) -> void:
	_chop = fmod(_chop + delta * 17.0, 1.0)
	var cut := -16.0 if limiter and _chop < 0.5 else 0.0
	var r := maxf(rpm, 300.0)
	var tone := (1.0 + _gear_pitch * maxf(float(gear) - 1.0, 0.0)) * _doppler
	var push := smoothstep(0.02, 0.45, _load)
	for i in _band_rpm.size():
		var w := 0.0
		if engine_on:
			var lo := log(_band_rpm[i - 1]) if i > 0 else -INF
			var mid := log(_band_rpm[i])
			var hi := log(_band_rpm[i + 1]) if i < _band_rpm.size() - 1 else INF
			var x := log(r)
			if x <= mid:
				w = 1.0 if i == 0 else clampf((x - lo) / (mid - lo), 0.0, 1.0)
			else:
				w = 1.0 if i == _band_rpm.size() - 1 else clampf((hi - x) / (hi - mid), 0.0, 1.0)
		w = sin(w * PI * 0.5)  # equal power
		var pitch := clampf(r / _band_rpm[i] * tone, 0.4, 2.4)
		var db := float(_db.engine_db) + cut
		_level(_on[i], w * sin(push * PI * 0.5), db + lerpf(0.0, float(_db.load_db), _load), pitch)
		_level(_off[i], w * cos(push * PI * 0.5), db, pitch)


func _exhaust_pops(rpm: float, engine_on: bool, gas: float, delta: float) -> void:
	var revs := rpm / _redline
	if gas > 0.45 and revs > 0.5:
		_hot = minf(_hot + delta * 1.5, 1.0)
		_pops = 0
	elif gas < 0.06 and _hot > 0.35 and engine_on and revs > 0.35:
		_pops = int(round((1.0 + 5.0 * randf() * _hot) * _pop_rate))
		_pop_in = randf_range(0.05, 0.16)
		_hot = 0.0
	else:
		_hot = maxf(_hot - delta * 0.8, 0.0)
	if _pops > 0:
		_pop_in -= delta
		if _pop_in <= 0.0:
			_pops -= 1
			_pop_in = randf_range(0.04, 0.24)
			Sfx.play_at("bike_pop", global_position + Vector3.UP * 0.3, randf_range(0.9, 1.15), randf_range(-7.0, 0.0))


func _level(p: AudioStreamPlayer3D, amount: float, db: float, pitch: float) -> void:
	if amount < 0.012:
		if p.playing:
			p.stop()
		return
	p.pitch_scale = maxf(pitch, 0.05)
	p.volume_db = db + linear_to_db(amount)
	if not p.playing:
		p.play(randf() * 1.5)


func _quiet() -> void:
	_dist = -1.0
	for c in get_children():
		if (c as AudioStreamPlayer3D).playing:
			(c as AudioStreamPlayer3D).stop()
