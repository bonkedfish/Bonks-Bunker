# ClubSet - D-216 pure maths of the club's DJ set: which track, beat, bar and section are on at a given second of the world
# clock (so every peer hears the same without any traffic), and how strongly the lights may answer. The set repeats every
# set_seconds; six sets fill DayNight's 48-minute day. No nodes, no rendering. Data: data/club/music.json "tracks" (written by
# tools/audio/build_club_tracks.py). Depends on: nothing.
class_name ClubSet
extends RefCounted

# What is on now; reused, nothing is allocated per frame.
class Now extends RefCounted:
	var track := -1
	var id := ""
	var t := 0.0            # s into the track
	var left := 0.0         # s until the next track
	var beat := 0.0         # beats into the track
	var beat_s := 0.5
	var next_beat := 0.0    # s to the next beat
	var bar := 0
	var section := ""
	var section_i := 0
	var in_section := 0.0   # beats since the section began
	var section_left := 0.0 # beats until it ends
	var energy := 0.5
	var next_energy := 0.5
	var drop := false
	var style := ""

const MIN_FLASH_S := 0.34  # never more than 3 flashes a second (photosensitive epilepsy guideline)

var tracks: Array = []
var length := 1.0


func _init(data: Dictionary) -> void:
	tracks = data.get("tracks", [])
	length = maxf(float(data.get("set_seconds", 1.0)), 1.0)


# The world clock in seconds (hour 0..24 of a day that lasts day_seconds) -> second of the set.
func at_hour(hour: float, day_seconds: float) -> float:
	return fposmod(hour / 24.0 * day_seconds, length)


func fill(now: Now, set_t: float) -> void:
	set_t = fposmod(set_t, length)
	var i := tracks.size() - 1
	while i > 0 and float(tracks[i].start) > set_t:
		i -= 1
	var tr: Dictionary = tracks[i]
	now.track = i
	now.id = tr.id
	now.style = tr.pulse
	now.t = set_t - float(tr.start)
	now.beat_s = 60.0 / float(tr.bpm)
	now.beat = now.t / now.beat_s
	now.next_beat = (ceilf(now.beat + 0.0001) - now.beat) * now.beat_s
	now.bar = int(now.beat / 4.0)
	now.left = float(tr.bars) * 4.0 * now.beat_s - now.t
	var secs: Array = tr.sections
	var s := secs.size() - 1
	while s > 0 and float(secs[s].bar) > now.beat / 4.0:
		s -= 1
	var sec: Dictionary = secs[s]
	now.section_i = s
	now.section = sec.name
	now.drop = now.section == "drop"
	now.in_section = now.beat - float(sec.bar) * 4.0
	now.section_left = (float(sec.bar) + float(sec.bars)) * 4.0 - now.beat
	now.energy = float(sec.energy)
	now.next_energy = float(secs[s + 1].energy) if s + 1 < secs.size() else float(tracks[(i + 1) % tracks.size()].sections[0].energy)


# 1 on the beat, falling to 0 before the next (how much the lamps breathe with the kick).
static func pulse(now: Now) -> float:
	var f := now.beat - floorf(now.beat)
	if now.style == "half":  # trap: the weight is on every second beat
		f = fposmod(now.beat, 2.0) * 0.5
	return pow(1.0 - f, 2.2)


# The whole-room flash: only on the first two bars of a drop and its last bar, one per beat, and never closer than
# MIN_FLASH_S. Returns 0..1; 0 always when flashing is reduced.
static func strobe(now: Now, reduced: bool) -> float:
	if reduced or not now.drop or now.beat_s < MIN_FLASH_S:
		return 0.0
	if now.in_section >= 8.0 and now.section_left > 4.0:
		return 0.0
	var s := (now.beat - floorf(now.beat)) * now.beat_s
	return clampf(1.0 - s / 0.09, 0.0, 1.0)
