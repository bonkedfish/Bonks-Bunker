# ChargeRules - D-219 a gun that is charged by holding the trigger (weapons.json "charge": {seconds, hold_s, drain}), pure numbers.
# Hold: the charge rises to full in `seconds`. Let go when full: it fires. Let go early: nothing is fired, the charge drains away
# `drain` times as fast. Held full longer than hold_s it fires by itself. The host decides with it, the owning client mirrors it.
class_name ChargeRules
extends RefCounted


# The charge (s) after one step. held = trigger down and the gun loaded and ready.
static func step(charge: float, held: bool, delta: float, c: Dictionary) -> float:
	if held:
		return charge + delta
	return maxf(minf(charge, float(c.seconds)) - delta * float(c.get("drain", 2.0)), 0.0)


# Does it fire now? charge = before this step.
static func fires(charge: float, held: bool, c: Dictionary) -> bool:
	return charge >= float(c.seconds) and (not held or charge >= float(c.seconds) + float(c.get("hold_s", 3.0)))


# 0..1 for looks, sound and the bar.
static func share(charge: float, c: Dictionary) -> float:
	return clampf(charge / maxf(float(c.get("seconds", 1.0)), 0.01), 0.0, 1.0)
