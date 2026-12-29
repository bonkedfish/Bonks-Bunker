# StrideClip - D-214: what a walk / run clip does with its feet, read once from the clip itself on this skeleton: how
# far the body gets per cycle (the standing foot's way back under the hips, so the clip's true ground speed), how that
# is spread over the cycle (a heavy walk surges and drags) and when each foot stands. The animator plays the clip by
# distance with it (phase_at), the host lets a zombie's own speed breathe with it (pace) and FootPlant knows which foot
# to hold. Metres in the character node's frame (y up, -z ahead) at the model's own size.
# Presentation, but plain sums: no nodes. Cached per animation + scale. Depends on: HumanoidRetarget (bone names).
class_name StrideClip
extends RefCounted

const N := 96           # samples a cycle
const LOW_M := 0.045    # a foot this near the ground can be the standing one (1.8 m body)
const WALK_MPS := 2.4   # slower than this (1.8 m body) is a walk: one foot always stands
const MIN_PACE := 0.35  # of the mean: a clip never stops dead between steps

static var _cache := {}
static var read_us := 0  # the slowest read so far (tests)

var length := 1.0           # s
var stride := 0.0           # m a cycle (two steps)
var way := PackedFloat32Array()    # N + 1: metres covered at sample k
var pace := PackedFloat32Array()   # N: ground speed there / mean speed
var stand_l := PackedFloat32Array()  # N: 0..1 this foot stands
var stand_r := PackedFloat32Array()
var _even := 1.0
var _even_for := -1.0
var down_l := 0.0           # phase where the left foot comes down (lines clips up with each other)
var start := [0.0, 0.0]     # phases to set off from standing: the left / the right foot just passing the other


# legs: FootPlant.Legs of this skeleton; to_node: skeleton space -> character node space.
# way: D-226 rad the clip walks against where it faces (a side-step, a backpedal): its feet are measured along that.
static func of(a: Animation, skel: Skeleton3D, legs: Array, to_node: Transform3D, skel_path: String, way := 0.0) -> StrideClip:
	var key := "%d:%.4f:%.2f" % [a.get_instance_id(), to_node.basis.get_scale().y, way]
	to_node = Transform3D(Basis(Vector3.UP, -way), Vector3.ZERO) * to_node
	if not _cache.has(key):
		var s := StrideClip.new()
		var t0 := Time.get_ticks_usec()
		s._read(a, skel, legs, to_node, skel_path)
		read_us = maxi(read_us, Time.get_ticks_usec() - t0)
		_cache[key] = s
	return _cache[key]


# Mean ground speed of the clip at normal playback, m/s.
func speed() -> float:
	return stride / maxf(length, 0.01)


# Metres into the cycle at clip phase 0..1.
func way_at(phase: float) -> float:
	var f := fposmod(phase, 1.0) * N
	var k := mini(int(f), N - 1)
	return lerpf(way[k], way[k + 1], f - k)


# Clip phase 0..1 at `m` metres into the cycle.
func phase_at(m: float) -> float:
	m = fposmod(m, stride)
	var lo := 0
	var hi := N
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if way[mid] <= m:
			lo = mid
		else:
			hi = mid
	return (lo + (m - way[lo]) / maxf(way[hi] - way[lo], 0.00001)) / N


# The speed (times the mean) of a body that takes `surge` of the clip's own speed-up and drag: evens out to 1 over time.
func pulse(phase: float, surge: float) -> float:
	if surge != _even_for:
		_even_for = surge
		var time := 0.0
		for k in N:
			time += pace[k] / (1.0 + surge * (pace[k] - 1.0)) / N
		_even = time
	return (1.0 + surge * (curve(pace, phase) - 1.0)) * _even


# Smooth lookup of one of the per-sample curves.
static func curve(c: PackedFloat32Array, phase: float) -> float:
	var f := fposmod(phase, 1.0) * N
	var k := int(f) % N
	return lerpf(c[k], c[(k + 1) % N], f - int(f))


func _read(a: Animation, skel: Skeleton3D, legs: Array, to_node: Transform3D, skel_path: String) -> void:
	length = maxf(a.length, 0.05)
	var big: float = to_node.basis.get_scale().y * _hip_rest(skel, legs[0])  # leg length stands in for the size
	var low := LOW_M * clampf(big / 0.9, 0.5, 2.0)
	var z := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]  # heel l, ball l, heel r, ball r
	var h := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var tracks := {}  # bone -> [rotation track, position track, rest]
	for f in 2:
		for b: int in legs[f].chain:
			var path := NodePath(skel_path + ":" + skel.get_bone_name(b))
			tracks[b] = [a.find_track(path, Animation.TYPE_ROTATION_3D), a.find_track(path, Animation.TYPE_POSITION_3D), skel.get_bone_rest(b)]
	for k in N:
		var t := a.length * k / N
		for f in 2:
			var chain: PackedInt32Array = legs[f].chain  # root .. ball
			var g := Transform3D.IDENTITY
			var at := [Vector3.ZERO, Vector3.ZERO]
			for b in chain:
				g = g * _pose(a, tracks[b], t)
				if b == legs[f].foot:
					at[0] = to_node * g.origin
				elif b == legs[f].ball:
					at[1] = to_node * g.origin
			for p in 2:
				z[f * 2 + p].append((at[p] as Vector3).z)
				h[f * 2 + p].append((at[p] as Vector3).y - float(legs[f].rest_h[p]))
	var back := [PackedFloat32Array(), PackedFloat32Array()]  # m/s each foot's lower end moves back under the body
	var up := [PackedFloat32Array(), PackedFloat32Array()]
	var dt := length / N
	var ground := INF
	for p in 4:
		for k in N:
			ground = minf(ground, h[p][k])
	for f in 2:
		for k in N:
			var hh: float = h[f * 2][k]
			var hb: float = h[f * 2 + 1][k]
			var w := smoothstep(-0.02, 0.02, hb - hh)  # 1 = on the heel
			var vh: float = (z[f * 2][(k + 1) % N] - z[f * 2][(k + N - 1) % N]) / (2.0 * dt)
			var vb: float = (z[f * 2 + 1][(k + 1) % N] - z[f * 2 + 1][(k + N - 1) % N]) / (2.0 * dt)
			back[f].append(lerpf(vb, vh, w))
			up[f].append(minf(hh, hb) - ground)
	var raw := PackedFloat32Array()
	var sum := 0.0
	var seen := 0
	var rest := low * 2.6  # the leg it rests on may float this much while the other one swings past, toe on the ground
	for k in N:
		var best := -1.0
		for f in 2:
			if up[f][k] < low or (up[f][k] < rest and back[f][k] > 0.0 and back[1 - f][k] < 0.0):
				best = maxf(best, back[f][k])
		raw.append(best)
		if best > 0.0:
			sum += best
			seen += 1
	if seen == 0:
		stride = 0.0
		return
	var mean := sum / seen
	for k in N:  # in the air, or both feet lifting: the body coasts on
		if raw[k] < mean * MIN_PACE:
			raw[k] = mean if raw[k] < 0.0 else mean * MIN_PACE
	for i in 6:
		raw = _smooth(raw)
	way.resize(N + 1)
	way[0] = 0.0
	for k in N:
		way[k + 1] = way[k] + 0.5 * (raw[k] + raw[(k + 1) % N]) * dt
	stride = way[N]
	mean = speed()
	var walks := mean < WALK_MPS * clampf(big / 0.9, 0.5, 2.0)
	if not walks:  # a run lands and leaves on the ground, not above it
		low *= 0.75
		rest = low
	for k in N:
		pace.append(raw[k] / mean)
	for f in 2:
		var c := PackedFloat32Array()
		for k in N:
			var off := absf(back[f][k] - raw[k])
			if (up[f][k] < low or (up[f][k] < rest and back[1 - f][k] < 0.0)) and back[f][k] > 0.4 * raw[k] and (up[1 - f][k] >= low or back[1 - f][k] <= back[f][k]):
				c.append(1.0)  # the one the body rests on, even while it gives a little
				continue
			c.append((1.0 - smoothstep(0.15 * mean, 0.5 * mean, off)) * (1.0 - smoothstep(low, low * 2.0, up[f][k])))
		if f == 0:
			stand_l = _smooth(c)
		else:
			stand_r = _smooth(c)
	for k in N:  # while one swings the other one carries it all, even if the clip lets it creep (both off: a run's flight)
		var most := maxf(stand_l[k], stand_r[k])
		if not walks:
			break
		if most > 0.3:
			stand_l[k] /= most
			stand_r[k] /= most
		else:  # a walk has no flight: the one not swinging still has the weight
			stand_l[k] = 1.0 if back[0][k] >= back[1][k] else 0.0
			stand_r[k] = 1.0 - stand_l[k]
	down_l = _rise(stand_l) / float(N)
	for f in 2:
		var best := INF
		for k in N:
			var apart := absf(z[0][k] - z[2][k])
			if (stand_l if f == 0 else stand_r)[k] < 0.3 and (stand_r if f == 0 else stand_l)[k] > 0.7 and apart < best:
				best = apart
				start[f] = k / float(N)


# First sample of the longest standing stretch.
static func _rise(c: PackedFloat32Array) -> int:
	var best := 0
	var most := 0
	for k in N:
		if c[k] >= 0.5 and c[(k + N - 1) % N] < 0.5:
			var n := 0
			while n < N and c[(k + n) % N] >= 0.5:
				n += 1
			if n > most:
				most = n
				best = k
	return best


static func _smooth(c: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := c.size()
	for k in n:
		out.append(0.25 * c[(k + n - 1) % n] + 0.5 * c[k] + 0.25 * c[(k + 1) % n])
	return out


static func _hip_rest(skel: Skeleton3D, leg: Dictionary) -> float:
	return skel.get_bone_global_rest(leg.thigh).origin.y - skel.get_bone_global_rest(leg.foot).origin.y


static func _pose(a: Animation, tr: Array, t: float) -> Transform3D:
	var rest: Transform3D = tr[2]
	return Transform3D(Basis(a.rotation_track_interpolate(tr[0], t)) if tr[0] >= 0 else rest.basis,
		a.position_track_interpolate(tr[1], t) if tr[1] >= 0 else rest.origin)
