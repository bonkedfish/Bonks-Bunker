# RouletteRules - D-200 pure single-zero (European) roulette for the casino: the wheel order and colours, bet kinds
# and payouts, and the spin as a small deterministic physics run from a seed: the wheel turns and slows, the ball runs
# the other way round the track losing speed to air and rolling friction, leaves the track at drop_speed, spirals in
# past the diamond deflectors (random kicks), hops between pockets and settles in one - the pocket it settles in is
# the result. Every peer runs the same spin from the seed (host sends seed + result; the result wins if they differ).
# Bets: "n:<0-36>" 35:1, "red" / "black" / "odd" / "even" / "low" / "high" 1:1, "dozen:<1-3>" / "column:<1-3>" 2:1.
# Depends on: DataLoader (tuning).
class_name RouletteRules
extends RefCounted

const PATH := "res://data/casino/casino.json"
const WHEEL := [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9,
	22, 18, 29, 7, 28, 12, 35, 3, 26]
const REDS := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
const DT := 1.0 / 60.0

static var _t: Dictionary = {}


static func tuning() -> Dictionary:
	if _t.is_empty():
		_t = DataLoader.load_json(PATH).get("roulette", {})
	return _t


static func color_of(n: int) -> String:
	return "green" if n == 0 else ("red" if REDS.has(n) else "black")


static func valid_bet(kind: String) -> bool:
	if kind in ["red", "black", "odd", "even", "low", "high"]:
		return true
	var p := kind.split(":")
	if p.size() != 2 or not p[1].is_valid_int():
		return false
	var v := int(p[1])
	match p[0]:
		"n": return v >= 0 and v <= 36
		"dozen", "column": return v >= 1 and v <= 3
	return false


# Chips returned (stake included) for `amount` on `kind` when `n` comes up.
static func payout(kind: String, amount: int, n: int) -> int:
	var win := false
	var mult := 2
	match kind:
		"red": win = n != 0 and REDS.has(n)
		"black": win = n != 0 and not REDS.has(n)
		"odd": win = n != 0 and n % 2 == 1
		"even": win = n != 0 and n % 2 == 0
		"low": win = n >= 1 and n <= 18
		"high": win = n >= 19
		_:
			var p := kind.split(":")
			var v := int(p[1])
			match p[0]:
				"n":
					win = n == v
					mult = 36
				"dozen":
					win = n != 0 and (n - 1) / 12 + 1 == v
					mult = 3
				"column":
					win = n != 0 and (n - 1) % 3 + 1 == v
					mult = 3
	return amount * mult if win else 0


static func label(kind: String) -> String:
	var p := kind.split(":")
	match p[0]:
		"n": return p[1]
		"dozen": return ["1st 12", "2nd 12", "3rd 12"][int(p[1]) - 1]
		"column": return "Column %s" % p[1]
	return kind.capitalize()


# The spin from `seed`: {result: number, frames: PackedVector4Array (wheel angle, ball angle, ball radius, ball height)
# at 1/30 s, seconds}. Angles in radians, world-fixed (the ball's pocket angle turns with the wheel).
static func spin(seed: int, t: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var ww := rng.randf_range(float(t.wheel_speed[0]), float(t.wheel_speed[1]))
	var wa := rng.randf() * TAU
	var bw := -rng.randf_range(float(t.ball_speed[0]), float(t.ball_speed[1]))
	var ba := rng.randf() * TAU
	var r := float(t.track_r)
	var h := 0.0
	var phase := 0  # 0 track, 1 spiral in, 2 hopping, 3 settled
	var bounces := rng.randi_range(int(t.bounces[0]), int(t.bounces[1]))
	var hop_v := 0.0
	var rel := 0.0  # ball angle relative to the wheel once in the pockets
	var frames := PackedVector4Array()
	var step := 0
	var time := 0.0
	var settled_for := 0.0
	var n := WHEEL.size()
	var slot := TAU / n
	while time < 40.0:
		ww *= 1.0 - float(t.wheel_decay) * DT
		wa += ww * DT
		match phase:
			0:
				bw += (-bw * float(t.ball_air) - signf(bw) * float(t.ball_friction)) * DT
				ba += bw * DT
				if absf(bw) < float(t.drop_speed):
					phase = 1
			1:
				bw += (ww - bw) * 0.9 * DT  # rubbing on the cone drags it toward the wheel's turn
				ba += bw * DT
				r -= 0.12 * DT * 6.0
				if r <= float(t.deflector_r) and rng.randf() < 0.06:  # a diamond knocks it
					bw += rng.randf_range(float(t.deflector_kick[0]), float(t.deflector_kick[1])) * (1.0 if rng.randf() < 0.5 else -1.0)
					h = 0.012
				if r <= float(t.pocket_r):
					r = float(t.pocket_r)
					phase = 2
					rel = wrapf(ba - wa, 0.0, TAU)
					hop_v = 1.2
			2:
				var rel_w := (bw - ww) * 0.6
				rel = wrapf(rel + rel_w * DT, 0.0, TAU)
				bw += (ww - bw) * 3.0 * DT
				h += hop_v * DT
				hop_v -= 9.8 * 0.35 * DT
				if h <= 0.0:
					h = 0.0
					if bounces > 0:
						bounces -= 1
						hop_v = rng.randf_range(0.25, 0.7) * (bounces + 1) / 4.0
						bw += rng.randf_range(-1.5, 1.5)
					elif absf(bw - ww) < 0.4:
						phase = 3
						rel = (floor(rel / slot) + 0.5) * slot
				ba = wa + rel
			3:
				ba = wa + rel
				settled_for += DT
				if settled_for > 1.0:
					break
		h = maxf(h - 0.02 * DT, 0.0) if phase == 1 else h
		if step % 2 == 0:
			frames.append(Vector4(wa, ba, r, h))
		step += 1
		time += DT
	var idx := int(floor(wrapf(ba - wa, 0.0, TAU) / slot)) % n
	return {"result": WHEEL[idx], "frames": frames, "seconds": frames.size() / 30.0, "pocket": idx}
