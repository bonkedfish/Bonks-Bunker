# SlotsRules - D-200 pure three-reel slot machine: each reel is the same strip of symbol ids (data casino.json
# slots.strip); a spin picks a stop per reel (centre line), the paytable pays the first line that matches left to
# right ('any' matches anything). return_rate() works out the machine's long-run return exactly from the strip.
# Depends on: DataLoader (tuning).
class_name SlotsRules
extends RefCounted

const PATH := "res://data/casino/casino.json"

static var _t: Dictionary = {}


static func tuning() -> Dictionary:
	if _t.is_empty():
		_t = DataLoader.load_json(PATH).get("slots", {})
	return _t


static func spin(t: Dictionary, rng: RandomNumberGenerator) -> PackedInt32Array:
	var n: int = (t.strip as Array).size()
	return PackedInt32Array([rng.randi_range(0, n - 1), rng.randi_range(0, n - 1), rng.randi_range(0, n - 1)])


static func symbols_at(t: Dictionary, stops: PackedInt32Array) -> Array:
	var strip: Array = t.strip
	return [strip[stops[0]], strip[stops[1]], strip[stops[2]]]


# Multiple of the bet won by three symbols (0 = nothing).
static func pays(t: Dictionary, syms: Array) -> int:
	for row: Array in t.paytable:
		var want: Array = row[0]
		var ok := true
		for k in 3:
			if str(want[k]) != "any" and str(want[k]) != str(syms[k]):
				ok = false
				break
		if ok:
			return int(row[1])
	return 0


# Long-run fraction of bets paid back (all strip^3 stops).
static func return_rate(t: Dictionary) -> float:
	var strip: Array = t.strip
	var n := strip.size()
	var total := 0
	for a in n:
		for b in n:
			for c in n:
				total += pays(t, [strip[a], strip[b], strip[c]])
	return float(total) / float(n * n * n)
