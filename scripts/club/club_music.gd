# ClubMusic - D-216 the sound of Sweet Sensations: the DJ set on two decks (each track rings out under the next), in step with
# the world clock (ClubSet), and how it reaches the listener: full and wide inside, thinner in the back rooms and upstairs,
# and from the street only the bass through the walls plus what comes out of the open door. Also the room itself: a crowd
# talking, glasses, cheers and applause. Buses "Club" (-> Music) and "ClubRoom" (-> SFX) carry the low-pass, made once.
# Sound zones: data/club/<club id>.json "sound". Local x / y / z of the club; the door is where the street hears it from.
# Depends on: ClubSet, DayNight (group "daynight"), the "Music" and "SFX" buses (Sfx autoload), assets/audio/club_music, club_crowd.
class_name ClubMusic
extends Node3D

const CROWD_DIR := "res://assets/audio/club_crowd/"
const DRIFT_S := 0.18       # further from the clock than this: jump back in step

var clock := ClubSet.Now.new()
var club_set: ClubSet
var loudness := 0.0         # 0..1 how loud it is here (tests, haptics)
var cutoff := 20000.0
var _cfg: Dictionary = {}
var _decks: Array[AudioStreamPlayer3D] = []
var _live := 0
var _playing := -1
var _talk: AudioStreamPlayer3D
var _shout: AudioStreamPlayer3D
var _clink: AudioStreamPlayer3D
var _clink_in := 2.0
var _set_t := 0.0
var _check_in := 0.0
var _daynight: Node
var _clips := {}
var _rng := RandomNumberGenerator.new()


const CROWD_FILES := ["applause_0", "applause_1", "cheer_0", "cheer_1", "cheer_2", "talk_loop", "clink_0", "clink_1", "clink_2"]


# Everything it will play, for AheadLoader.
static func files(music: Dictionary) -> Array:
	var out := []
	for t: Dictionary in music.tracks:
		out.append(str(t.file))
	for f: String in CROWD_FILES:
		out.append(CROWD_DIR + f + ".ogg")
	return out


func setup(cfg: Dictionary, music: Dictionary) -> void:
	_cfg = cfg
	club_set = ClubSet.new(music)
	_make_bus("Club", "Music")
	_make_bus("ClubRoom", "SFX")
	for i in 2:
		_decks.append(_player("Club", -4.0))
	_talk = _player("ClubRoom", -13.0)
	_shout = _player("ClubRoom", -5.0)
	_clink = _player("ClubRoom", -16.0)
	for f: String in CROWD_FILES:
		if ResourceLoader.exists(CROWD_DIR + f + ".ogg"):
			_clips[f] = load(CROWD_DIR + f + ".ogg")
	_set_t = _world_seconds()
	club_set.fill(clock, _set_t)


func _player(bus: String, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	p.attenuation_filter_cutoff_hz = 20500.0
	p.volume_db = db
	p.max_db = 0.0
	p.bus = bus
	add_child(p)
	return p


static func _make_bus(bus: String, to: String) -> void:
	if AudioServer.get_bus_index(bus) >= 0:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus)
	AudioServer.set_bus_send(i, to if AudioServer.get_bus_index(to) >= 0 else "Master")
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 200.0
	lp.db = AudioEffectFilter.FILTER_12DB
	AudioServer.add_bus_effect(i, lp)
	AudioServer.set_bus_volume_db(i, -60.0)


func _world_seconds() -> float:
	if not is_instance_valid(_daynight):
		_daynight = get_tree().get_first_node_in_group("daynight") if is_inside_tree() else null
	if _daynight:
		return club_set.at_hour(float(_daynight.hour), float((_daynight.tuning as Dictionary).get("day_seconds", 2880.0)))
	return fposmod(_set_t, club_set.length)


# Every frame while somebody is in hearing distance; me = listener in the club's local space.
func tick(delta: float, me: Vector3) -> void:
	_set_t = fposmod(_set_t + delta, club_set.length)
	_check_in -= delta
	if _check_in <= 0.0:
		_check_in = 2.0
		var want := _world_seconds()
		var off := absf(want - _set_t)
		if minf(off, club_set.length - off) > DRIFT_S:
			_set_t = want
	club_set.fill(clock, _set_t)
	_run_decks()
	_hear(delta, me)
	_room_life(delta)


func _run_decks() -> void:
	var p := _decks[_live]
	if clock.track != _playing:
		_playing = clock.track
		_live = 1 - _live  # the old deck rings out by itself
		p = _decks[_live]
		var path := str(club_set.tracks[clock.track].file)
		p.stream = load(path) if ResourceLoader.exists(path) else null
		if p.stream:
			p.play(clock.t)
	elif p.stream and p.playing and _check_in > 1.9:
		var pos := p.get_playback_position() + AudioServer.get_time_since_last_mix()
		if absf(pos - clock.t) > DRIFT_S:
			p.seek(clock.t)
		elif absf(pos - clock.t) > 0.03:
			_set_t += clampf(pos - clock.t, -0.04, 0.04)  # the lights follow what is heard


# How the building colours the sound at a place: x = level 0..1, y = low-pass Hz, z = 1 indoors (wide), 0 from one direction.
func hearing(me: Vector3) -> Vector3:
	var s: Dictionary = _cfg
	var h: Array = s.half
	var inside := absf(me.x) < float(h[0]) and absf(me.z) < float(h[1]) and me.y > -1.0 and me.y < float(s.top)
	if inside:
		for z: Dictionary in s.zones:
			var a: Array = z.box
			if me.x >= float(a[0]) and me.x <= float(a[3]) and me.y >= float(a[1]) and me.y <= float(a[4]) and me.z >= float(a[2]) and me.z <= float(a[5]):
				return Vector3(float(z.level), float(z.cutoff), 1.0)
		return Vector3(1.0, 20000.0, 1.0)
	# through the walls: only the kick and the bass
	var q := Vector3(maxf(absf(me.x) - float(h[0]), 0.0), 0.0, maxf(absf(me.z) - float(h[1]), 0.0)).length()
	var wall := float(s.wall_level) / (1.0 + q / 9.0)
	# out of the open door: a brighter sound right in front of it
	var door := Vector3(s.door[0], s.door[1], s.door[2])
	var dv := me - door
	var facing := clampf(-dv.normalized().z * 1.4, 0.0, 1.0) if dv.length() > 0.5 else 1.0
	var open := float(s.door_level) * facing / (1.0 + dv.length() / 5.0)
	var fade := clampf((float(s.hear_m) - q) / 15.0, 0.0, 1.0)
	return Vector3(maxf(wall, open) * fade, lerpf(float(s.wall_cutoff), float(s.door_cutoff), clampf(open / maxf(wall + open, 0.001) * 1.6 - 0.3, 0.0, 1.0)), 0.0)


func _hear(delta: float, me: Vector3) -> void:
	var h := hearing(me)
	var k := 1.0 - exp(-delta * 5.0)
	loudness = lerpf(loudness, h.x, k)
	cutoff = exp(lerpf(log(maxf(cutoff, 60.0)), log(h.y), k))
	var spread := lerpf(_decks[0].panning_strength, 0.0 if h.z > 0.5 else 1.0, k)
	for bus: String in ["Club", "ClubRoom"]:
		var i := AudioServer.get_bus_index(bus)
		if i < 0:
			continue
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(loudness, 0.001)))
		var lp := AudioServer.get_bus_effect(i, 0) as AudioEffectLowPassFilter
		lp.cutoff_hz = clampf(cutoff, 80.0, 20000.0)
		AudioServer.set_bus_effect_enabled(i, 0, cutoff < 18500.0)
	for p in _decks:
		p.panning_strength = spread
	_talk.panning_strength = spread


# Talk, glasses.
func _room_life(delta: float) -> void:
	if not _talk.playing and _clips.has("talk_loop"):
		var st: AudioStreamOggVorbis = _clips.talk_loop
		st.loop = true
		_talk.stream = st
		_talk.play(_rng.randf() * 10.0)
	_clink_in -= delta
	if _clink_in <= 0.0 and loudness > 0.6 and _clips.has("clink_0"):
		_clink_in = _rng.randf_range(2.0, 7.0)
		var bar: Array = _cfg.bar
		_clink.position = Vector3(bar[0], 1.2, lerpf(float(bar[1]), float(bar[2]), _rng.randf()))
		_clink.pitch_scale = _rng.randf_range(0.9, 1.15)
		_clink.stream = _clips["clink_%d" % (_rng.randi() % 3)]
		_clink.play()


# kind: "applause" | "cheer"
func crowd(kind: String) -> void:
	var n := 2 if kind == "applause" else 3
	var key := "%s_%d" % [kind, _rng.randi() % n]
	if _clips.has(key) and loudness > 0.02:
		_shout.stream = _clips[key]
		_shout.pitch_scale = _rng.randf_range(0.94, 1.06)
		_shout.play()


func _exit_tree() -> void:
	for bus: String in ["Club", "ClubRoom"]:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0:
			AudioServer.set_bus_volume_db(i, -60.0)
