# DampedSpring - D-213: a mass on a spring for three numbers at once (metres or degrees), solved exactly per step, so it
# moves the same at 30 and at 144 fps. freq_hz = how fast it answers, damping < 1 = overshoots a little and settles.
# push() gives it a sudden speed (a landing, a hit). Depends on: nothing.
class_name DampedSpring
extends RefCounted

var x := Vector3.ZERO
var v := Vector3.ZERO


func step(target: Vector3, freq_hz: float, damping: float, delta: float) -> Vector3:
	var w := TAU * freq_hz
	var z := clampf(damping, 0.05, 0.99)
	var wd := w * sqrt(1.0 - z * z)
	var e := exp(-z * w * delta)
	var c := cos(wd * delta)
	var s := sin(wd * delta) / wd
	var d := x - target
	x = target + (d * c + (v + d * z * w) * s) * e
	v = (v * c - (v * z * w + d * w * w) * s) * e
	return x


func push(speed: Vector3) -> void:
	v += speed


func reset() -> void:
	x = Vector3.ZERO
	v = Vector3.ZERO
