# HumanoidRetarget — plays one humanoid skeleton's clips on another whose rest pose differs (D-131): the Quaternius
# UAL clips (T-pose rest) on the MakeHuman "Game engine" bodies (A-pose rest, elbows bent). Bones pair up by name,
# ignoring case ("Head" = "head"); the root never moves. For every paired bone the target rest is first turned so
# the bone points the way the source bone points at rest (direction to its first paired child; leaves turn with
# their parent) - the "virtual" rest. Each frame the source bone's world rotation change from its rest is applied
# to that virtual rest, then made local to the target parent. The pelvis' position is kept, scaled by the two
# pelvis heights (its offset from rest, so the hips stay where the target's are). Only the clips asked for are made, sampled at 30 fps. Cached per target file + clip set.
# Presentation only; never affects gameplay. Depends on: nothing.
class_name HumanoidRetarget
extends RefCounted

const FPS := 30.0

static var _libs: Dictionary = {}  # cache key -> AnimationLibrary


# Library for a target skeleton `skel` whose AnimationPlayer sits at `root`. source_path: a scene with an
# AnimationPlayer and the Skeleton3D its clips animate. clips: {key: source clip name}; each clip is renamed to its key.
static func library(cache_key: String, root: Node, skel: Skeleton3D, source_path: String, clips: Dictionary) -> AnimationLibrary:
	if _libs.has(cache_key):
		return _libs[cache_key]
	var lib := AnimationLibrary.new()
	_libs[cache_key] = lib
	var src_scene := load(source_path) as PackedScene
	if src_scene == null:
		push_warning("HumanoidRetarget: can't load %s" % source_path)
		return lib
	var inst := src_scene.instantiate()
	var players := inst.find_children("*", "AnimationPlayer", true, false)
	var skels := inst.find_children("*", "Skeleton3D", true, false)
	if players.is_empty() or skels.is_empty():
		inst.free()
		return lib
	var ap := players[0] as AnimationPlayer
	var src := skels[0] as Skeleton3D
	var src_path := String(ap.get_node(ap.root_node).get_path_to(src))
	var map := _pairs(src, skel)
	var rig := _rig(src, skel, map)
	var tgt_path := String(root.get_path_to(skel))
	for key: String in clips:
		var name := StringName(str(clips[key]))
		if not ap.has_animation(name):
			continue
		lib.add_animation(key, _clip(ap.get_animation(name), src, skel, src_path, tgt_path, map, rig))
	inst.free()
	return lib


# target bone index -> source bone index, for bones whose lower-case names match (not the roots).
static func _pairs(src: Skeleton3D, tgt: Skeleton3D) -> Dictionary:
	var by_name := {}
	for i in src.get_bone_count():
		if src.get_bone_parent(i) >= 0:
			by_name[src.get_bone_name(i).to_lower()] = i
	var map := {}
	for t in tgt.get_bone_count():
		var n := tgt.get_bone_name(t).to_lower()
		if tgt.get_bone_parent(t) >= 0 and by_name.has(n):
			map[t] = by_name[n]
	return map


# Rest data both ways: global rest rotations, the target's virtual rest, pelvis heights.
static func _rig(src: Skeleton3D, tgt: Skeleton3D, map: Dictionary) -> Dictionary:
	var src_g := []
	for i in src.get_bone_count():
		src_g.append(src.get_bone_global_rest(i).basis.get_rotation_quaternion())
	var tgt_g := []
	for t in tgt.get_bone_count():
		tgt_g.append(tgt.get_bone_global_rest(t).basis.get_rotation_quaternion())
	var fix := {}  # target bone -> world rotation turning its rest direction onto the source's
	for t in tgt.get_bone_count():  # parents come before children in these skeletons
		var f := Quaternion.IDENTITY
		var p := tgt.get_bone_parent(t)
		if fix.has(p):
			f = fix[p]
		if map.has(t):
			for c in tgt.get_bone_children(t):
				if map.has(c):
					var dt := tgt.get_bone_global_rest(c).origin - tgt.get_bone_global_rest(t).origin
					var ds := src.get_bone_global_rest(map[c]).origin - src.get_bone_global_rest(map[t]).origin
					if dt.length() > 0.0001 and ds.length() > 0.0001:
						f = Quaternion(dt.normalized(), ds.normalized())
					break
		fix[t] = f
	var virt := {}
	for t: int in map:
		virt[t] = (fix[t] as Quaternion) * (tgt_g[t] as Quaternion)
	var sp := src.find_bone(_name_ci(src, "pelvis"))
	var tp := tgt.find_bone(_name_ci(tgt, "pelvis"))
	var ratio := 1.0
	if sp >= 0 and tp >= 0 and src.get_bone_global_rest(sp).origin.y > 0.01:
		ratio = tgt.get_bone_global_rest(tp).origin.y / src.get_bone_global_rest(sp).origin.y
	return {"src_g": src_g, "tgt_g": tgt_g, "virt": virt, "pelvis_s": sp, "pelvis_t": tp, "ratio": ratio}


static func _name_ci(skel: Skeleton3D, want: String) -> String:
	for i in skel.get_bone_count():
		if skel.get_bone_name(i).to_lower() == want:
			return skel.get_bone_name(i)
	return ""


static func _clip(a: Animation, src: Skeleton3D, tgt: Skeleton3D, src_path: String, tgt_path: String,
		map: Dictionary, rig: Dictionary) -> Animation:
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
				var s: int = map[t]
				var delta := (sg[s] as Quaternion) * (src_g[s] as Quaternion).inverse()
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
			var tparent := tgt.get_bone_parent(tp)
			var t_world := tgt.get_bone_global_rest(tp).origin + (s_world - src.get_bone_global_rest(sp).origin) * float(rig.ratio)
			out.position_track_insert_key(pos_track, time,
				tgt.get_bone_global_rest(tparent).affine_inverse() * t_world if tparent >= 0 else t_world)
	return out
