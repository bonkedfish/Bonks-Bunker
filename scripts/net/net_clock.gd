# NetClock — shared simulation tick for lag compensation, and the way in to everything that is streamed (child "State", NetState).
# Host: counts physics ticks; every snapshot packet carries the count (D-221; before: a synchronizer of its own).
# Client: ClockFilter turns the stamps into the host tick being *shown* now; it goes back with every intent, so the host can rewind hitboxes to it.
# Group: "net_clock". Used by: Player, Zombie, Companion, BikeRider (view_tick), CombatWorld (rewind_tick), TrainingDummy.
# Depends on: ClockFilter, NetState, data/net/sync.json.
class_name NetClock
extends Node

const TUNING_PATH := "res://data/net/sync.json"

static var tuning: Dictionary = {}

var tick := 0
var net_tick := 0  # newest host tick heard of
var state: NetState
var _filter: ClockFilter


static func load_tuning() -> Dictionary:
	if tuning.is_empty():
		tuning = DataLoader.load_json(TUNING_PATH)
	return tuning


func _ready() -> void:
	add_to_group("net_clock")
	process_physics_priority = -100  # the time moves on before anything is drawn at it
	_filter = ClockFilter.new(load_tuning().clock, Engine.physics_ticks_per_second, 1.0 / float(tuning.snapshot_hz))
	state = NetState.new()
	state.name = "State"
	add_child(state)


func _physics_process(delta: float) -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		tick += 1
		net_tick = tick
	else:
		_filter.step(delta, Time.get_ticks_usec() / 1000000.0)


# Client: a packet of the host's tick `t` came in.
func hear(t: int) -> void:
	net_tick = maxi(net_tick, t)
	_filter.hear(t, Time.get_ticks_usec() / 1000000.0)


# Host: the current tick. Client: the host tick being displayed right now (fractional).
func view_tick() -> float:
	if multiplayer.is_server():
		return float(tick)
	return _filter.tick() if _filter.heard > 0 else float(net_tick)


# Client: how far behind the host's newest packets the picture runs (s).
func delay() -> float:
	return _filter.delay


# Host: clamp a client's claimed view tick so nobody can rewind further than allowed or into the future.
func rewind_tick(requested: float, max_rewind_seconds: float) -> float:
	var oldest := tick - max_rewind_seconds * Engine.physics_ticks_per_second
	return clampf(requested, oldest, float(tick))
