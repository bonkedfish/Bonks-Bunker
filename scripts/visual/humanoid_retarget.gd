# HumanoidRetarget — plays one humanoid skeleton's clips on another whose rest pose differs (D-131): the Quaternius
# UAL clips (T-pose rest) on the MakeHuman "Game engine" bodies (A-pose rest, elbows bent). Bones pair up by name,
# ignoring case ("Head" = "head"); the root never moves. For every paired bone the target rest is first turned so
# the bone points the way the source bone points at rest (direction to the paired child carrying on its chain -
# _chain_child, D-168; leaves turn with their parent) - the "virtual" rest. D-212: only limbs are lined up like
# that. Both rests are neutral standing people, but their torso joints sit at different depths inside the body
# (pelvis -> spine_01 points 15 deg forward on UAL, 20-32 deg back on MakeHuman), so lining up the torso pitched the
# pelvis ~40 deg and pushed chest and head out. Pelvis, spine, neck, head, collarbones and feet (OWN_REST) keep the
# target's own rest and only take the clip's movement; and because the joints sit at different heights too (MakeHuman's
# spine_03 at 39-44 % of the way from pelvis to neck, the clips' at 70 %), each spine bone takes the bend of the
# source bones over the same stretch of the back (_spine_mix) instead of its namesake's. Each frame the source bone's world rotation change from its rest is applied
# to that virtual rest, then made local to the target parent. The pelvis' position is kept, scaled by the two
# pelvis heights (its offset from rest, so the hips stay where the target's are). Only the clips asked for are made, sampled at 30 fps. Cached per target file + clip set.
# D-198: Mixamo sources work too - "mixamorig[N]:" / "mixamorig[N]_" prefixes are dropped and Mixamo's bone names are
# read as their game-engine names (Hips = pelvis, LeftUpLeg = thigh_l ...; MIXAMO), the root Hips pairs with the
# pelvis, and a clip name "*" takes the file's own (first) animation - one clip per Mixamo FBX.
# Presentation only; never affects gameplay. Depends on: nothing.
class_name HumanoidRetarget
extends RefCounted

const FPS := 30.0

const MIXAMO := {"hips": "pelvis", "spine": "spine_01", "spine1": "spine_02", "spine2": "spine_03", "neck": "neck_01",
	"head": "head", "shoulder": "clavicle", "arm": "upperarm", "forearm": "lowerarm", "hand": "hand", "upleg": "thigh",
	"leg": "calf", "foot": "foot", "toebase": "ball", "handthumb": "thumb", "handindex": "index", "handmiddle": "middle",
	"handring": "ring", "handpinky": "pinky"}

# D-212 bones (name starts) that keep the target's own rest: the clip bends them away from the body's natural stance.
const OWN_REST := ["pelvis", "spine", "neck", "head", "clavicle", "foot", "ball"]
const BENT_KNEE := 0.35  # rad

static var _libs: Dictionary = {}  # cache key -> AnimationLibrary (only read / written under _lock)
static var _lock := Mutex.new()    # D-213: CharacterAnimator.warm_clips fills the cache from a worker thread
static var _held: Dictionary = {}  # source path -> its scene, built once: a worker must not load() (it can hang there)


# Library for a target skeleton `skel` whose AnimationPlayer sits at `root`. source_path: a scene with an
# AnimationPlayer and the Skeleton3D its clips animate. clips: {key: source clip name}; each clip is renamed to its key.
# relax_legs (D-168): {clip key: 0..1} - that much of the source's leg bend and pelvis dip is taken out of the clip
# (thigh / calf / foot world turn eased back toward the target's rest, straight legs), for the UAL idles' wide,
# bent-knee "ready" stance on realistic bodies. mirrored (D-212): left and right swapped (a second idle for free).
# level_head (D-212): {clip key: 0..1} - that much of the head's downward tilt taken out (half of it at the neck).
static func library(cache_key: String, root: Node, skel: Skeleton3D, source_path: String, clips: Dictionary,
		relax_legs := {}, mirrored := false, level_head := {}) -> AnimationLibrary:
	_lock.lock()
	var known: AnimationLibrary = _libs.get(cache_key)
	_lock.unlock()
	if known:
		return known
	var lib := AnimationLibrary.new()
	var inst: Node = _held.get(source_path)
	var held := inst != null
	if not held:
		var src_scene := load(source_path) as PackedScene
		if src_scene == null:
			push_warning("HumanoidRetarget: can't load %s" % source_path)
			return _keep(cache_key, lib)
		inst = src_scene.instantiate()
	var players := inst.find_children("*", "AnimationPlayer", true, false)
	var skels := inst.find_children("*", "Skeleton3D", true, false)
	if players.is_empty() or skels.is_empty():
		if not held:
			inst.free()
		return _keep(cache_key, lib)
	var ap := players[0] as AnimationPlayer
	var src := skels[0] as Skeleton3D
	var src_path := String(ap.get_node(ap.root_node).get_path_to(src))
	var map := _pairs(src, skel)
	var rig := _rig(src, skel, map)
	var tgt_path := String(root.get_path_to(skel))
	for key: String in clips:
		var name := StringName(str(clips[key]))
		if str(name) == "*":  # D-198: the file's own clip
			for an: StringName in ap.get_animation_list():
				if str(an) != "RESET":
					name = an
					break
		if not ap.has_animation(name):
			continue
		lib.add_animation(key, _clip(ap.get_animation(name), src, skel, src_path, tgt_path, map, rig,
			float(relax_legs.get(key, 0.0)), mirrored, float(level_head.get(key, 0.0))))
	if not held:
		inst.free()
	return _keep(cache_key, lib)


# Main thread, before a worker's library() calls: the source files they will read, ready to use. No worker may be running.
static func hold(source_path: String, scene: PackedScene) -> void:
	if _held.has(source_path):
		return
	var inst := scene.instantiate()
	for sk: Skeleton3D in inst.find_children("*", "Skeleton3D", true, false):
		if sk.get_bone_count() > 0:
			sk.get_bone_global_rest(0)  # works out the bone order now: afterwards reading it changes nothing
	_held[source_path] = inst


static func drop_held() -> void:
	for n: Node in _held.values():
		n.free()
	_held.clear()


# Into the cache, finished; if another thread was first, its library is the one everybody uses.
static func _keep(cache_key: String, lib: AnimationLibrary) -> AnimationLibrary:
	_lock.lock()
	if not _libs.has(cache_key):
		_libs[cache_key] = lib
	var out: AnimationLibrary = _libs[cache_key]
	_lock.unlock()
	return out


# target bone index -> source bone index, for bones whose lower-case names match (not the roots).
static func _pairs(src: Skeleton3D, tgt: Skeleton3D) -> Dictionary:
	var by_name := {}
	for i in src.get_bone_count():
		var sn := canon(src.get_bone_name(i))
		if src.get_bone_parent(i) >= 0 or sn == "pelvis":
			by_name[sn] = i
	var map := {}
	for t in tgt.get_bone_count():
		var n := canon(tgt.get_bone_name(t))
		if (tgt.get_bone_parent(t) >= 0 or n == "pelvis") and by_name.has(n):
			map[t] = by_name[n]
	return map


# D-198: a bone name as the game-engine skeleton calls it, lower case (Mixamo names translated, prefixes dropped).
static func canon(bone: String) -> String:
	var n := bone.to_lower()
	if n.begins_with("mixamorig"):
		var cut := 9
		while cut < n.length() and (n[cut] in "0123456789:_"):
			cut += 1
		n = n.substr(cut)
		var side := ""
		if n.begins_with("left"):
			side = "_l"
			n = n.substr(4)
		elif n.begins_with("right"):
			side = "_r"
			n = n.substr(5)
		var digit := ""
		if n.length() > 0 and n[n.length() - 1] in "1234" and n.begins_with("hand"):
			digit = "_0" + n[n.length() - 1]
			n = n.substr(0, n.length() - 1)
		if MIXAMO.has(n):
			n = str(MIXAMO[n]) + digit + side
	return n


# Rest data both ways: global rest rotations, the target's virtual rest, pelvis heights.
static func _rig(src: Skeleton3D, tgt: Skeleton3D, map: Dictionary) -> Dictionary:
	var src_g := []
	for i in src.get_bone_count():
		src_g.append(src.get_bone_global_rest(i).basis.get_rotation_quaternion())
	var tgt_g := []
	for t in tgt.get_bone_count():
		tgt_g.append(tgt.get_bone_global_rest(t).basis.get_rotation_quaternion())
	# D-212: clips downloaded on a creature that rests with bent knees (Mixamo's Warrok: 41 deg - the futsal and zombie
	# clips) carry that crouch in every pose; a straight-legged body lines its legs up with hip -> ankle instead.
	var straighten := _knee(src) > BENT_KNEE and _knee(tgt) < BENT_KNEE
	var fix := {}  # target bone -> world rotation turning its rest direction onto the source's
	for t in tgt.get_bone_count():  # parents come before children in these skeletons
		var f := Quaternion.IDENTITY
		var p := tgt.get_bone_parent(t)
		if fix.has(p):
			f = fix[p]
		if map.has(t):
			var c := -1
			if _own_rest(tgt.get_bone_name(t)):
				f = Quaternion.IDENTITY
			else:
				c = _chain_child(tgt, t, map)
			if c >= 0:
				var dt := tgt.get_bone_global_rest(c).origin - tgt.get_bone_global_rest(t).origin
				var ds := src.get_bone_global_rest(map[c]).origin - src.get_bone_global_rest(map[t]).origin
				if straighten and (canon(tgt.get_bone_name(t)).begins_with("thigh") or canon(tgt.get_bone_name(t)).begins_with("calf")):
					ds = _leg_line(src, canon(tgt.get_bone_name(t)).right(2))
				if dt.length() > 0.0001 and ds.length() > 0.0001:
					f = Quaternion(dt.normalized(), ds.normalized())
		fix[t] = f
	var virt := {}
	for t: int in map:
		virt[t] = (fix[t] as Quaternion) * (tgt_g[t] as Quaternion)
	var sp := src.find_bone(_name_ci(src, "pelvis"))
	var tp := tgt.find_bone(_name_ci(tgt, "pelvis"))
	var ratio := 1.0
	if sp >= 0 and tp >= 0 and src.get_bone_global_rest(sp).origin.y > 0.01:
		ratio = tgt.get_bone_global_rest(tp).origin.y / src.get_bone_global_rest(sp).origin.y
	var foot := tgt.find_bone(_name_ci(tgt, "foot_l"))
	return {"ankle": tgt.get_bone_global_rest(foot).origin.y if foot >= 0 else 0.0, "src_g": src_g, "tgt_g": tgt_g, "virt": virt, "pelvis_s": sp, "pelvis_t": tp, "ratio": ratio,
		"per_step": straighten, "spine": _spine_mix(src, tgt, map), "collar": _collar_share(src, tgt, map), "soles_s": _soles(src, sp), "soles_t": _soles(tgt, tp)}


# D-212: target spine bone -> [[source bone, share], ...]: the source torso bones between the same two heights (0 =
# pelvis, 1 = neck), shares adding up to 1.
static func _spine_mix(src: Skeleton3D, tgt: Skeleton3D, map: Dictionary) -> Dictionary:
	var rows: Array = []  # torso bones low to high: [target bone, its height, source bone, its height]
	for t: int in map:
		var n := canon(tgt.get_bone_name(t))
		if n == "pelvis" or n == "neck_01" or n.begins_with("spine"):
			rows.append([t, tgt.get_bone_global_rest(t).origin.y, map[t], src.get_bone_global_rest(map[t]).origin.y])
	var out := {}
	if rows.size() < 3:
		return out
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	var low: Array = rows[0]
	var top: Array = rows[-1]
	for i in range(1, rows.size() - 1):  # not the pelvis or the neck
		var from := inverse_lerp(low[1], top[1], rows[i][1])
		var to := inverse_lerp(low[1], top[1], rows[i + 1][1])
		var parts: Array = []
		for j in rows.size() - 1:
			var share := minf(to, inverse_lerp(low[3], top[3], rows[j + 1][3])) - maxf(from, inverse_lerp(low[3], top[3], rows[j][3]))
			if share > 0.001:
				parts.append([rows[j][2], share / (to - from)])
		out[rows[i][0]] = parts
	return out


# D-212 how much of the clip's collarbone turn a body takes: all of it when both rest with the arms out (T), less the
# lower the target's own arms rest (MakeHuman, 41 deg from its sides: 46 %) - its shoulders are already part-way down
# and forward, and taking the whole T-to-hanging drop again made them slump.
static func _collar_share(src: Skeleton3D, tgt: Skeleton3D, map: Dictionary) -> float:
	var up := func(skel: Skeleton3D, arm: int, elbow: int) -> float:
		var d := skel.get_bone_global_rest(elbow).origin - skel.get_bone_global_rest(arm).origin
		return atan2(d.y, absf(d.x))
	for t: int in map:
		if canon(tgt.get_bone_name(t)) == "upperarm_l":
			var elbow := _chain_child(tgt, t, map)
			if elbow >= 0:
				return clampf(1.0 - (up.call(src, map[t], map[elbow]) - up.call(tgt, t, elbow)) / (PI * 0.5), 0.0, 1.0)
	return 1.0


# Rest bend of the left knee, rad.
static func _knee(skel: Skeleton3D) -> float:
	var at: Array[Vector3] = []
	for want: String in ["thigh_l", "calf_l", "foot_l"]:
		var i := skel.find_bone(_name_ci(skel, want))
		if i < 0:
			return 0.0
		at.append(skel.get_bone_global_rest(i).origin)
	return (at[1] - at[0]).angle_to(at[2] - at[1])


# Hip to ankle at rest seen from the front (no fore-aft part), for the "_l" / "_r" leg.
static func _leg_line(skel: Skeleton3D, side: String) -> Vector3:
	var d := skel.get_bone_global_rest(skel.find_bone(_name_ci(skel, "foot" + side))).origin \
		- skel.get_bone_global_rest(skel.find_bone(_name_ci(skel, "thigh" + side))).origin
	return Vector3(d.x, d.y, 0.0)


static func _own_rest(bone: String) -> bool:
	var n := canon(bone)
	return OWN_REST.any(func(s: String) -> bool: return n.begins_with(s))


# The paired child a bone "points at": the one carrying on the chain - same side suffix as the bone (spine_03 ->
# neck_01, not clavicle_l; pelvis -> spine_01, not a thigh), the middle finger for a hand; else the first paired.
static func _chain_child(tgt: Skeleton3D, t: int, map: Dictionary) -> int:
	var side := _side(canon(tgt.get_bone_name(t)))
	var best := -1
	var best_score := -1
	for c in tgt.get_bone_children(t):
		if not map.has(c):
			continue
		var n := canon(tgt.get_bone_name(c))
		var score := (2 if _side(n) == side else 0) + (1 if n.begins_with("middle") else 0)
		if score > best_score:
			best = c
			best_score = score
	return best


static func _side(bone: String) -> String:
	var n := bone.to_lower()
	return "l" if n.ends_with("_l") or n.ends_with(".l") else ("r" if n.ends_with("_r") or n.ends_with(".r") else "")


static func _name_ci(skel: Skeleton3D, want: String) -> String:
	for i in skel.get_bone_count():
		if canon(skel.get_bone_name(i)) == want:
			return skel.get_bone_name(i)
	return ""


static func _clip(a: Animation, src: Skeleton3D, tgt: Skeleton3D, src_path: String, tgt_path: String,
		map: Dictionary, rig: Dictionary, relax := 0.0, mirrored := false,
		level := 0.0) -> Animation:
	var from := map  # target bone -> source bone whose turn it takes: its own, or the other side's when mirrored
	if mirrored:
		var by_name := {}
		for t: int in map:
			by_name[canon(tgt.get_bone_name(t))] = map[t]
		from = {}
		for t: int in map:
			from[t] = by_name.get(_other_side(canon(tgt.get_bone_name(t))), map[t])
	var legs := {}  # target bones whose turn `relax` eases off
	if relax > 0.0:
		for t: int in map:
			var n := canon(tgt.get_bone_name(t))
			if n.begins_with("thigh") or n.begins_with("calf") or n.begins_with("foot"):
				legs[t] = true
	var collars := {}
	var heads := {}  # head / neck -> its part of `level`
	for t: int in map:
		if canon(tgt.get_bone_name(t)) in ["head", "neck_01"]:
			heads[t] = 1.0 if canon(tgt.get_bone_name(t)) == "head" else 0.5
		if canon(tgt.get_bone_name(t)).begins_with("clavicle"):
			collars[t] = true
	var rot_tracks := {}  # source bone -> track
	var pelvis_pos := -1
	for tr in a.get_track_count():
		var path := a.track_get_path(tr)
		if path.get_subname_count() == 0 or String(path.get_concatenated_names()) != src_path:
			continue
		var b := src.find_bone(String(path.get_concatenated_subnames()))
		if b < 0:
			continue
		if a.track_get_type(tr) == Animation.TYPE_ROTATION_3D:
			rot_tracks[b] = tr
		elif a.track_get_type(tr) == Animation.TYPE_POSITION_3D and b == int(rig.pelvis_s):
			pelvis_pos = tr
	var out := Animation.new()
	out.length = a.length
	var out_tracks := {}
	for t: int in map:
		var nt := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(nt, NodePath("%s:%s" % [tgt_path, tgt.get_bone_name(t)]))
		out_tracks[t] = nt
	var pos_track := -1
	if pelvis_pos >= 0 and int(rig.pelvis_t) >= 0:
		pos_track = out.add_track(Animation.TYPE_POSITION_3D)
		out.track_set_path(pos_track, NodePath("%s:%s" % [tgt_path, tgt.get_bone_name(int(rig.pelvis_t))]))
	var steps := maxi(int(ceil(a.length * FPS)), 1)
	var src_g: Array = rig.src_g
	var tgt_g: Array = rig.tgt_g
	var virt: Dictionary = rig.virt
	var spine: Dictionary = rig.spine
	var hips: Array[Vector3] = []
	var src_low := INF
	var tgt_low := INF
	var ups: Array[float] = []  # per frame: 1 = on its feet, 0 = down (crawling, dead: the scaled hips' height is right)
	var clear: Array[float] = []  # per frame: the least lift that keeps the feet out of the ground
	var lifts: Array[float] = []  # per frame, for a source whose legs were straightened (rig.per_step)
	for k in steps + 1:
		var time := minf(k / FPS, a.length)
		var sg := []  # source world rotations this frame
		sg.resize(src.get_bone_count())
		for i in src.get_bone_count():
			var local: Quaternion = a.rotation_track_interpolate(rot_tracks[i], time) if rot_tracks.has(i) \
				else src.get_bone_rest(i).basis.get_rotation_quaternion()
			var p := src.get_bone_parent(i)
			sg[i] = (sg[p] as Quaternion) * local if p >= 0 else local
		var tg := []
		tg.resize(tgt.get_bone_count())
		for t in tgt.get_bone_count():
			var p := tgt.get_bone_parent(t)
			var parent_g: Quaternion = tg[p] if p >= 0 else Quaternion.IDENTITY
			if map.has(t):
				var s: int = from[t]
				var delta := (sg[s] as Quaternion) * (src_g[s] as Quaternion).inverse()
				if spine.has(t):
					var sum := Vector4.ZERO
					for part: Array in spine[t]:
						var q := (sg[part[0]] as Quaternion) * (src_g[part[0]] as Quaternion).inverse()
						var v := Vector4(q.x, q.y, q.z, q.w)
						sum += v * float(part[1]) * (-1.0 if v.dot(sum) < 0.0 else 1.0)
					sum = sum.normalized()
					delta = Quaternion(sum.x, sum.y, sum.z, sum.w)
				if level > 0.0 and heads.has(t):
					var look := delta * Vector3.BACK
					var side := Vector3.UP.cross(look).normalized()
					delta = Quaternion(side, asin(clampf(look.y, -1.0, 0.0)) * level * float(heads[t])) * delta
				if collars.has(t):
					delta = Quaternion.IDENTITY.slerp(delta, float(rig.collar))
				if mirrored:
					delta = Quaternion(delta.x, -delta.y, -delta.z, delta.w)
				if legs.has(t):
					delta = delta.slerp(Quaternion.IDENTITY, relax)
				tg[t] = (delta * (virt[t] as Quaternion)).normalized()
				out.rotation_track_insert_key(out_tracks[t], time, (parent_g.inverse() * (tg[t] as Quaternion)).normalized())
			elif p >= 0:
				tg[t] = parent_g * tgt.get_bone_rest(t).basis.get_rotation_quaternion()
			else:
				tg[t] = tgt_g[t]
		if pos_track >= 0:
			var sp: int = rig.pelvis_s
			var tp: int = rig.pelvis_t
			var sparent := src.get_bone_parent(sp)
			var s_world: Vector3 = a.position_track_interpolate(pelvis_pos, time)
			if sparent >= 0:
				s_world = src.get_bone_global_rest(sparent) * s_world
			var moved := s_world - src.get_bone_global_rest(sp).origin
			# In the target's size; a foot rolled on its side sinks no deeper than half this body's own ankle height.
			var s_sole := maxf(_sole(src, sg, rig.soles_s, sp, s_world) * float(rig.ratio), -0.5 * float(rig.ankle))
			var up := smoothstep(0.25, 0.45, s_world.y / src.get_bone_global_rest(sp).origin.y)
			if mirrored:
				moved.x = -moved.x
			var t_world := tgt.get_bone_global_rest(tp).origin + moved * float(rig.ratio) * (1.0 - relax)
			var t_sole := _sole(tgt, tg, rig.soles_t, tp, t_world)
			if up > 0.5:
				src_low = minf(src_low, s_sole)
				tgt_low = minf(tgt_low, t_sole)
			hips.append(t_world)
			lifts.append(s_sole - t_sole)
			clear.append(-0.5 * float(rig.ankle) - t_sole)
			ups.append(up)
	if pos_track >= 0:  # D-212 lift / lower the whole clip so its lowest step touches the ground as the source's does
		# (each frame to its own step where the legs were straightened: the hips' height there was a crouch's)
		var lift := src_low - tgt_low if src_low < INF else 0.0
		var tparent := tgt.get_bone_parent(int(rig.pelvis_t))
		for k in hips.size():
			var at: Vector3 = hips[k] + Vector3.UP * maxf((lifts[k] if rig.per_step else lift) * ups[k], clear[k])
			out.position_track_insert_key(pos_track, minf(k / FPS, a.length),
				tgt.get_bone_global_rest(tparent).affine_inverse() * at if tparent >= 0 else at)
	return out


# D-212: lowest foot joint (heel / ball) against its rest height, with the bones' world turns `g` and the pelvis at `at`.
static func _sole(skel: Skeleton3D, g: Array, soles: Array, pelvis: int, at: Vector3) -> float:
	var low := INF
	for sole: Array in soles:  # [joint, ...up to the pelvis' child]
		var y := at.y
		var up := pelvis
		for i in range(sole.size() - 1, -1, -1):
			y += ((g[up] as Quaternion) * skel.get_bone_rest(sole[i]).origin).y
			up = sole[i]
		low = minf(low, y - skel.get_bone_global_rest(sole[0]).origin.y)
	return low


# The foot and ball joints with the bones between them and the pelvis.
static func _soles(skel: Skeleton3D, pelvis: int) -> Array:
	var out: Array = []
	for i in skel.get_bone_count():
		var n := canon(skel.get_bone_name(i))
		if not (n.begins_with("foot_") or n.begins_with("ball_")):
			continue
		var chain: Array = []
		var b := i
		while b >= 0 and b != pelvis:
			chain.append(b)
			b = skel.get_bone_parent(b)
		if b == pelvis:
			out.append(chain)
	return out


static func _other_side(bone: String) -> String:
	return bone.trim_suffix("_l") + "_r" if bone.ends_with("_l") else (bone.trim_suffix("_r") + "_l" if bone.ends_with("_r") else bone)
