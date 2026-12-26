# GunParts - D-213 the moving parts of the gun in hand (slide, bolt, trigger, hammer, magazine, cylinder, pump,
# shells), presentation only. data/weapons/gun_parts.json says how each part of a weapon can move (travel, pivot,
# turn); a GunPose clip's "parts" tracks say when: {part: [[t, value 0..1], ...]} along that travel, or
# [t, [x, y, z] m, [pitch, yaw, roll] deg] for a part carried freely (a magazine in the hand). A clip's "hand" /
# "hand_r" tracks [[t, who, [x, y, z]], ...] say what the left / right hand holds: "" its normal place, "free" let go,
# or a part - then it follows that part exactly, so hand and magazine always touch.
# pose() reads the playing clips once a frame, fills Sample.left_at / right_at / left_grab / right_grab / left and,
# while attached, turns the gun mesh's bones: the baked mesh has one bone per part, driven straight through the
# RenderingServer (no skeleton nodes, no extra draw calls, no allocation). Detached it draws as the one merged mesh.
# Depends on: DataLoader, GunPose.
class_name GunParts
extends RefCounted

const PATH := "res://data/weapons/gun_parts.json"
const PULL_S := 0.09       # s the trigger stays pulled after a shot
const TRIGGER_RATE := 14.0  # 1/s
const FREE := -2           # hand key: let go
const REST := -1           # hand key: its normal place (support / grip)


class Part:
	extends RefCounted
	var name := ""
	var parent := -1
	var move := Vector3.ZERO
	var pivot := Vector3.ZERO
	var axis := Vector3.RIGHT
	var turn := 0.0        # rad
	var step := 0.0        # rad per shot
	var after_shot := 0.0
	var hand := Vector3.ZERO
	var grab := ""
	var on_support := false
	var on_aim := false


# One part's keys: value, free offset, free turn (deg), with slopes so it moves smoothly through them.
class Track:
	extends RefCounted
	var times := PackedFloat32Array()
	var val := PackedFloat32Array()
	var off := PackedVector3Array()
	var rot := PackedVector3Array()
	var dval := PackedFloat32Array()
	var doff := PackedVector3Array()
	var drot := PackedVector3Array()


class Hand:
	extends RefCounted
	var times := PackedFloat32Array()
	var who := PackedInt32Array()
	var off := PackedVector3Array()


# A clip's tracks matched to one weapon's parts.
class Tracks:
	extends RefCounted
	var parts: Array[Track] = []  # per part, null = not moved by this clip
	var left: Hand
	var right: Hand
	var unlock := 2.0             # t when a part held back on empty is let go


static var _data: Dictionary = {}
static var _sets: Dictionary = {}    # weapon id -> Array[Part]
static var _tracks: Dictionary = {}  # weapon id -> {clip id -> Tracks}

var parts: Array[Part] = []
var trigger := 0.0  # 0..1 how far the trigger is pulled (the finger follows it)
var empty := false  # the magazine is known to be empty: the slide stays back
var aim := 0.0      # 0..1 aiming down the sights (first person)
var _aim_was := 0.0
var _by_clip: Dictionary = {}  # clip id -> Tracks of this weapon
var _shots := 0
var _shot_age := 9.0
var _unlocked := false
var _lock := -1
var _lock_v := 0.0
var _trigger_i := -1
var _skel := RID()
var _mesh_rid := RID()
var _still := false      # nothing moved last frame: the bones are already right
# this frame's clips
var _act: Tracks
var _act_t := 0.0
var _kick: Tracks
var _kick_t := 1.0
var _support := Vector3.ZERO


# The parts of weapon `id`, or null if it has none.
static func make(id: String) -> GunParts:
	if _data.is_empty():
		_data = DataLoader.load_json(PATH)
	var def: Dictionary = _data.get("weapons", {}).get(id, {})
	if def.is_empty():
		return null
	var g := GunParts.new()
	if not _sets.has(id):
		_sets[id] = _read_parts(def.parts)
	g.parts = _sets[id]
	g._by_clip = _tracks.get_or_add(id, {})
	var lock: Array = def.get("lock", ["", 0.0])
	g._lock = _index(g.parts, str(lock[0]))
	g._lock_v = float(lock[1])
	g._trigger_i = _index(g.parts, "trigger")
	return g


static func _read_parts(def: Dictionary) -> Array[Part]:
	var out: Array[Part] = []
	for n: String in def:
		var d: Dictionary = def[n]
		var p := Part.new()
		p.name = n
		p.grab = str(d.get("grab", n))
		p.parent = _index(out, str(d.get("parent", "")))
		p.move = GunPose._v3(d.get("move", [0, 0, 0]))
		p.pivot = GunPose._v3(d.get("pivot", [0, 0, 0]))
		p.axis = GunPose._v3(d.get("axis", [1, 0, 0])).normalized()
		p.turn = deg_to_rad(float(d.get("turn", 0.0)))
		p.step = deg_to_rad(float(d.get("step", 0.0)))
		p.after_shot = float(d.get("after_shot", 0.0))
		p.on_aim = bool(d.get("aim", false))
		p.on_support = d.get("hand") is String
		if d.get("hand") is Array:
			p.hand = GunPose._v3(d.hand)
		out.append(p)
	return out


static func _index(list: Array[Part], n: String) -> int:
	for i in list.size():
		if list[i].name == n:
			return i
	return -1


# Draw the parts apart on this mesh instance (first person); false = back to the merged mesh.
func attach(instance: RID, on: bool) -> void:
	if on == _skel.is_valid() and instance == _mesh_rid:
		return
	_mesh_rid = instance
	if on:
		if not _skel.is_valid():
			_skel = RenderingServer.skeleton_create()
			RenderingServer.skeleton_allocate_data(_skel, parts.size() + 1)
			for i in parts.size() + 1:
				RenderingServer.skeleton_bone_set_transform(_skel, i, Transform3D.IDENTITY)
		RenderingServer.instance_attach_skeleton(instance, _skel)
	else:
		RenderingServer.instance_attach_skeleton(instance, RID())
		_free_skeleton()
	_still = false


func _free_skeleton() -> void:
	if _skel.is_valid():
		RenderingServer.free_rid(_skel)
		_skel = RID()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _skel.is_valid():
		RenderingServer.free_rid(_skel)


func shot() -> void:
	_shots += 1
	_shot_age = 0.0


# One frame: `act` / `kick` = the playing clips (null = none) at normalized times, support = the left hand's normal
# hold (gun space, m), out = the sample whose hand fields to fill.
func pose(delta: float, act: GunPose.Clip, act_t: float, kick: GunPose.Clip, kick_t: float, support: Vector3,
		out: GunPose.Sample) -> void:
	_support = support
	_act = _tracks_of(act) if act else null
	_act_t = act_t
	_kick = _tracks_of(kick) if kick and kick_t < 1.0 else null
	_kick_t = kick_t
	_shot_age += delta
	var was := trigger
	trigger = move_toward(trigger, 1.0 if _shot_age < PULL_S else 0.0, delta * TRIGGER_RATE * (3.0 if _shot_age < PULL_S else 1.0))
	if not empty:
		_unlocked = false
	elif _act and _act_t >= _act.unlock:
		_unlocked = true
	var hands := _act if _act and (_act.left or _act.right) else _kick
	if hands:
		var t := _act_t if hands == _act else _kick_t
		if hands.left:
			_hand(hands.left, hands, t, support, out, false)
		if hands.right:
			_hand(hands.right, hands, t, Vector3.ZERO, out, true)
	if not _skel.is_valid():
		return
	var moving := _act != null or _kick != null or trigger != was or _shot_age < 0.2 or _lock_now() > 0.0 or aim != _aim_was
	_aim_was = aim
	if not moving and _still:
		return
	_still = not moving
	for i in parts.size():
		RenderingServer.skeleton_bone_set_transform(_skel, i + 1, _xf(i, null, 0.0))


func _lock_now() -> float:
	return _lock_v if _lock >= 0 and empty and not _unlocked else 0.0


# Where part i is now (clip null), or at time t of `clip`: the transform from its place in the merged mesh.
func _xf(i: int, clip: Tracks, t: float) -> Transform3D:
	var p := parts[i]
	var tr: Track = null
	if clip:
		tr = clip.parts[i]
	elif _act and _act.parts[i]:
		tr = _act.parts[i]
		t = _act_t
	elif _kick and _kick.parts[i]:
		tr = _kick.parts[i]
		t = _kick_t
	var v := p.after_shot if _shots > 0 else 0.0
	var free := Vector3.ZERO
	var rot := Vector3.ZERO
	if tr:
		var k := _key(tr.times, t)
		var n := k + 1
		var h := maxf(tr.times[n] - tr.times[k], 0.0001)
		var u := clampf((t - tr.times[k]) / h, 0.0, 1.0)
		var u2 := u * u
		var u3 := u2 * u
		var a := 2.0 * u3 - 3.0 * u2 + 1.0
		var b := (u3 - 2.0 * u2 + u) * h
		var c := 3.0 * u2 - 2.0 * u3
		var d := (u3 - u2) * h
		v = tr.val[k] * a + tr.dval[k] * b + tr.val[n] * c + tr.dval[n] * d
		free = tr.off[k] * a + tr.doff[k] * b + tr.off[n] * c + tr.doff[n] * d
		rot = tr.rot[k] * a + tr.drot[k] * b + tr.rot[n] * c + tr.drot[n] * d
	if i == _trigger_i:
		v = trigger
	if p.on_aim:
		v = smoothstep(0.15, 0.85, aim)
	if i == _lock:
		v = maxf(v, _lock_now())
	var ang := p.turn * v
	if p.step != 0.0 and _shots > 0:  # the cylinder: the last shot's step is the one the kick clip turns
		ang += p.step * (_shots - 1 + (v if tr and tr == (_kick.parts[i] if _kick else null) else 1.0))
	var xf := Transform3D(Basis(p.axis, ang), Vector3.ZERO)
	xf.origin = p.pivot - xf.basis * p.pivot + p.move * v
	if p.parent >= 0:
		xf = _xf(p.parent, clip, t) * xf
	if free != Vector3.ZERO or rot != Vector3.ZERO:  # carried: along the gun's own axes, turning about its pivot
		var at := xf * p.pivot
		var r := Basis.from_euler(rot * (PI / 180.0))
		xf = Transform3D(r * xf.basis, r * (xf.origin - at) + at + free)
	return xf


# Fills the hand fields of `out` from hand track h at time t of clip c.
func _hand(h: Hand, c: Tracks, t: float, rest: Vector3, out: GunPose.Sample, right: bool) -> void:
	var k := _key(h.times, t)
	var n := k + 1
	var u := clampf((t - h.times[k]) / maxf(h.times[n] - h.times[k], 0.0001), 0.0, 1.0)
	var e := u * u * (3.0 - 2.0 * u)
	var at: Vector3
	var grab := ""
	if h.who[k] == h.who[n]:  # holding on to it (or staying put)
		at = _spot(h.who[k], rest, null, t) + h.off[k].lerp(h.off[n], e)
		if h.who[k] >= 0:
			grab = parts[h.who[k]].grab
	else:
		at = (_spot(h.who[k], rest, c, h.times[k]) + h.off[k]).lerp(_spot(h.who[n], rest, c, h.times[n]) + h.off[n], e)
		var w := h.who[k] if u < 0.25 else (h.who[n] if u > 0.6 else -1)
		if w >= 0:
			grab = parts[w].grab
	if right:
		out.right_at = at - rest
		out.right_grab = grab
		return
	out.left_at = at - rest
	out.left_grab = grab
	out.left = lerpf(1.0 if h.who[k] == FREE else 0.0, 1.0 if h.who[n] == FREE else 0.0, e)


func _spot(who: int, rest: Vector3, c: Tracks, t: float) -> Vector3:
	if who < 0:
		return rest
	return _xf(who, c, t) * (_support if parts[who].on_support else parts[who].hand)


static func _key(times: PackedFloat32Array, t: float) -> int:
	var i := 0
	while i < times.size() - 2 and t > times[i + 1]:
		i += 1
	return i


# --- reading the clips (once per weapon and clip) ---

func _tracks_of(clip: GunPose.Clip) -> Tracks:
	var got: Tracks = _by_clip.get(clip.id)
	if got:
		return got
	var out := Tracks.new()
	var src: Dictionary = clip.src.get("parts", {})
	for p in parts:
		out.parts.append(_read_track(src[p.name]) if src.has(p.name) else null)
	out.left = _read_hand(clip.src.get("hand", []))
	out.right = _read_hand(clip.src.get("hand_r", []))
	out.unlock = float(clip.src.get("unlock", 2.0))
	_by_clip[clip.id] = out
	return out


func _read_hand(keys: Array) -> Hand:
	if keys.is_empty():
		return null
	var h := Hand.new()
	for k: Array in keys:
		h.times.append(float(k[0]))
		var who := str(k[1])
		h.who.append(REST if who == "" else FREE if who == "free" else _index(parts, who))
		h.off.append(GunPose._v3(k[2]) if k.size() > 2 else Vector3.ZERO)
	return h


static func _read_track(keys: Array) -> Track:
	var tr := Track.new()
	for k: Array in keys:
		tr.times.append(float(k[0]))
		var free: bool = k[1] is Array
		tr.val.append(0.0 if free else float(k[1]))
		tr.off.append(GunPose._v3(k[1]) if free else Vector3.ZERO)
		tr.rot.append(GunPose._v3(k[2]) if k.size() > 2 else Vector3.ZERO)
	var n := tr.times.size()
	for i in n:  # slope through each key: the harmonic mean of both sides, 0 where it turns or rests (no overshoot)
		var a := i - 1 if i > 0 and i < n - 1 else i
		var h0 := tr.times[i] - tr.times[a]
		var h1 := (tr.times[i + 1] - tr.times[i]) if a != i else 0.0
		tr.dval.append(_slope(tr.val[i] - tr.val[a], h0, tr.val[i + 1] - tr.val[i], h1) if a != i else 0.0)
		var o := Vector3.ZERO
		var r := Vector3.ZERO
		if a != i:
			for ax in 3:
				o[ax] = _slope(tr.off[i][ax] - tr.off[a][ax], h0, tr.off[i + 1][ax] - tr.off[i][ax], h1)
				r[ax] = _slope(tr.rot[i][ax] - tr.rot[a][ax], h0, tr.rot[i + 1][ax] - tr.rot[i][ax], h1)
		tr.doff.append(o)
		tr.drot.append(r)
	return tr


static func _slope(d0: float, h0: float, d1: float, h1: float) -> float:
	var s0 := d0 / maxf(h0, 0.0001)
	var s1 := d1 / maxf(h1, 0.0001)
	return 2.0 * s0 * s1 / (s0 + s1) if s0 * s1 > 0.0 else 0.0
