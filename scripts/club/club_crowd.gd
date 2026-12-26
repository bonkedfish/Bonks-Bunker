# ClubCrowd - D-216 the guests and staff of Sweet Sensations and what moves them: they dance as hard as the track, throw their hands up
# through the build, throw their hands up at the drop, clap and shout when a number ends, those at the stage throw notes. Some go
# round between stool, dance floor, booth and street (stops). What is overheard: CrowdChatter; the DJ's calls: ClubMic.
# Who, where, doing what: data/club/<club id>.json "people" (place entries of CrowdStage + role: floor, rail, dj).
# Depends on: CrowdStage / CrowdPerson, CrowdChatter, ClubSet, ClubMusic, ClubNotes, ClubMic.
class_name ClubCrowd
extends Node3D

var stage: CrowdStage
var _roles: Array[String] = []
var _zones: Array[String] = []   # "street" / "balcony": only there while you are, too
var _zone_in := 0.0
var _trimmed: Array[CrowdPerson] = []
var mic: ClubMic
var _chatter: CrowdChatter
var _notes: ClubNotes
var _music: ClubMusic
var _key := -1
var _toss_in := 6.0
var _clapped := -1
var _rng := RandomNumberGenerator.new()


func setup(cfg: Dictionary, music: ClubMusic) -> void:
	_music = music
	stage = CrowdStage.new()
	stage.gap = 1  # the room fills while you are still in the street
	add_child(stage)
	_notes = ClubNotes.new()
	add_child(_notes)
	_chatter = CrowdChatter.new()
	add_child(_chatter)
	_chatter.setup(str(cfg.chatter))
	mic = ClubMic.new(_chatter.data.mic)
	var few := Graphics.tier == "low"
	var i := 0
	for d: Dictionary in cfg.people:
		i += 1
		if few and i % 2 == 0 and not bool(d.get("staff", false)):
			continue
		var pl := _place(d)
		pl.erase("role")
		pl.erase("zone")
		pl.seed = hash(str(d.id) + str(i))
		pl.near = 500.0  # ClubFloor decides when there is a crowd at all
		if d.has("stops"):
			var first := pl.duplicate()
			first.via = PackedVector3Array()
			var stops := []
			for st: Dictionary in d.stops:
				stops.append(_place(st))
			pl.stops = stops if (stops[-1].pos as Vector3).is_equal_approx(pl.pos) else [first] + stops
			if pl.stops == stops:  # the last stop is where they start
				pl.stops = [stops[-1]] + stops.slice(0, stops.size() - 1)
		stage.add(pl)
		_roles.append(str(d.get("role", "")))
		_zones.append(str(d.get("zone", "")))
		_trimmed.append(null)


# Reads and fits everybody's body ahead (dancers too), in the order they will be placed.
static func warm(cfg: Dictionary) -> void:
	var ids := []
	for id: String in ClubDancers.MODELS:
		ids.append(CrowdStage.cast(id))
	for d: Dictionary in cfg.people:
		var id := CrowdStage.cast(d.id)
		if not id.begins_with("look:") and not ids.has(id):
			ids.append(id)
	ids = ids.filter(func(id: String) -> bool: return not CrowdStage._warmed.has(id))
	for id: String in ids:
		CrowdStage._warmed[id] = true
	if not ids.is_empty():
		CharacterAnimator.warm_clips(ids, true)


# Numbers of the data file -> Vector3s, radians, ints.
static func _place(d: Dictionary) -> Dictionary:
	var pl := {}
	for k: String in d:
		match k:
			"stops": pass
			"pos", "gaze", "out": pl[k] = _v(d[k])
			"yaw": pl[k] = deg_to_rad(float(d[k]))
			"talk_of", "talk_slot", "talk_seed": pl[k] = int(d[k])
			"route", "via":
				var r := PackedVector3Array()
				for q: Array in d[k]:
					r.append(_v(q))
				pl[k] = r
			_: pl[k] = d[k]
	return pl


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func tick(delta: float, now: ClubSet.Now, player: Node3D, me: Vector3) -> void:  # me: the eyes, global
	var heat := now.energy
	if now.section == "build" or now.section == "break":  # it comes back up before the drop
		heat = lerpf(now.energy, 0.95, clampf(1.0 - now.section_left / 14.0, 0.0, 1.0))
	var e := clampf(remap(heat, 0.3, 1.0, 0.45, 1.3), 0.4, 1.3)
	var eyes := to_local(me)
	for i in stage.people.size():
		var p := stage.people[i]
		if p:
			p.energy = e
			if _trimmed[i] != p:
				_trimmed[i] = p
				trim(p, _zones[i] != "street")
			p.visible = ClubCrowd.seen_from(eyes, p.position)
			p.beat_s = now.beat_s * (2.0 if now.style == "half" else 1.0)
	_zone_in -= delta
	if _zone_in <= 0.0:
		_zone_in = 0.5
		var at := eyes
		for i in _zones.size():
			if _zones[i] == "":
				continue
			var gone := at.z > -10.6 if _zones[i] == "street" else at.y < 3.0
			if gone != stage.hidden.has(i):
				stage.set_hidden(i, gone)
	stage.tick(me, delta, now.next_beat)
	_notes.tick(delta)
	_chatter.tick(delta, player)
	var star := posmod(now.track, 3)
	mic.tick(delta, get_tree(), to_global(Vector3(0, 3, 4)), _music.loudness > 0.5, str(_music.club_set.tracks[now.track].title), star)
	var key := now.track * 100 + now.section_i
	if key != _key:
		var first := _key < 0
		_key = key
		if now.section_i == 0 and not first:
			mic.call_out("start")
		if now.drop and not first:
			_all("floor", "hands_up", 0.8, 3.0)
			_all("rail", "cheer", 0.5, 2.0)
			_music.crowd("cheer")
			mic.call_out("drop")
	if now.left < 1.6 and _clapped != now.track:  # the end of a number
		_clapped = now.track
		_all("", "clap", 0.85, 5.0)
		_music.crowd("applause")
		mic.call_out("end")
		for k in 3:
			_toss()
	elif now.left > 10.0 and _clapped == now.track:
		_clapped = -1
	_toss_in -= delta * (1.0 if now.energy > 0.6 else 0.35)
	if _toss_in <= 0.0:
		_toss_in = _rng.randf_range(3.5, 9.0)
		_toss()


func _all(role: String, kind: String, share: float, seconds: float) -> void:
	for i in stage.people.size():
		var p := stage.person(i)
		if p and not p.staff and (role == "" or _roles[i] == role) and _rng.randf() < share:
			p.react(kind, seconds * _rng.randf_range(0.8, 1.2))


func _toss() -> void:
	var rail := []
	for i in stage.people.size():
		if _roles[i] == "rail" and stage.person(i):
			rail.append(i)
	if rail.is_empty():
		return
	var p := stage.person(rail[_rng.randi() % rail.size()])
	p.react("toss", 1.2)
	var to := to_local(p.gaze)
	to.y = 0.72
	await get_tree().create_timer(0.55).timeout
	if is_instance_valid(p) and p.ready_now and is_inside_tree():
		_notes.throw(to_local(p.palm(0)), to.lerp(to_local(p.global_position), 0.15) * Vector3(1, 0, 1) + Vector3.UP * 0.72, 4 + _rng.randi() % 4)


# Draw calls: indoors nobody is drawn into the moon's shadow maps again; eyeballs are a separate mesh, seen from near only.
static func trim(p: Node, indoors: bool) -> void:
	for n: Node in p.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if indoors:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if str(g.name).begins_with("Eyes"):
			g.visibility_range_end = 9.0


# From the street only what stands in line with the front door and the lobby's opening can be seen. Local points.
static func seen_from(eyes: Vector3, at: Vector3) -> bool:
	if eyes.z > -15.3 or at.z < -14.8:
		return true
	var d := at - eyes
	for gate: Vector2 in [Vector2(-15.0, 1.7), Vector2(-11.0, 2.3)]:  # z of the opening, half width with a body's width to spare
		if at.z > gate.x and absf(eyes.x + d.x * (gate.x - eyes.z) / d.z) > gate.y:
			return false
	return at.y < 3.0


# How many are there and seen, by the part of the house they stand in now: "dance", "bar", "stage", "booths", "balcony", "street", "hall".
func by_part() -> Dictionary:
	var out := {"dance": 0, "bar": 0, "stage": 0, "booths": 0, "balcony": 0, "street": 0, "hall": 0}
	for p in stage.people:
		if p and p.ready_now:
			var q := p.position
			var part := "hall"
			if q.y > 3.0: part = "balcony"
			elif q.z < -15.0: part = "street"
			elif absf(q.x) < 3.7 and q.z > -8.3 and q.z < -2.9: part = "dance"
			elif q.x < -6.2 and q.z > -9.2 and q.z < 2.4: part = "bar"
			elif q.x > 7.4 and q.z > -10.8 or (q.x < -7.4 and q.z > 2.4): part = "booths"
			elif absf(q.x) < 5.0 and q.z >= -2.9: part = "stage"
			out[part] += 1
	return out


func built() -> int:
	return stage.people.filter(func(p: CrowdPerson) -> bool: return p != null and p.ready_now).size()
