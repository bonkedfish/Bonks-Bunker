# ClipSpline - D-213: samples a GunPose.Clip marked "spline" as one flowing curve through its keys (Hermite, slopes
# from the neighbouring keys, at rest at both ends), so a swing or a draw doesn't stop at every key like the default
# ease does. Depends on: GunPose (Clip, Sample).
class_name ClipSpline
extends RefCounted


static func sample_into(c: GunPose.Clip, t: float, out: GunPose.Sample) -> void:
	var n := c.times.size()
	t = clampf(t, c.times[0], c.times[n - 1])
	var i := 0
	while i < n - 2 and t > c.times[i + 1]:
		i += 1
	var h := maxf(c.times[i + 1] - c.times[i], 0.0001)
	var u := clampf((t - c.times[i]) / h, 0.0, 1.0)
	var u2 := u * u
	var u3 := u2 * u
	var a := 2.0 * u3 - 3.0 * u2 + 1.0
	var b := 1.0 - a
	var ta := (u3 - 2.0 * u2 + u) * h
	var tb := (u3 - u2) * h
	var ga := 1.0 / maxf(c.times[i + 1] - c.times[i - 1], 0.0001) if i > 0 else 0.0  # 1 / time between the neighbours
	var gb := 1.0 / maxf(c.times[i + 2] - c.times[i], 0.0001) if i < n - 2 else 0.0
	var p := maxi(i - 1, 0)
	var q := mini(i + 2, n - 1)
	out.off = c.offs[i] * a + c.offs[i + 1] * b + (c.offs[i + 1] - c.offs[p]) * (ga * ta) + (c.offs[q] - c.offs[i]) * (gb * tb)
	out.rot = c.rots[i] * a + c.rots[i + 1] * b + (c.rots[i + 1] - c.rots[p]) * (ga * ta) + (c.rots[q] - c.rots[i]) * (gb * tb)
	out.twist = c.twists[i] * a + c.twists[i + 1] * b + (c.twists[i + 1] - c.twists[p]) * (ga * ta) + (c.twists[q] - c.twists[i]) * (gb * tb)
	out.left = lerpf(c.lefts[i], c.lefts[i + 1], b)
	out.left_at = c.ats[i].lerp(c.ats[i + 1], b)
