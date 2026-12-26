# CrowdClips - D-216 the background people's own clips (sitting, talking, dancing: data/crowd/activities.json "clips") put on a
# body beside the ones CharacterAnimator gave it, as "crowd/<key>". Sums run on a worker thread, one body at a time and never
# load() there (D-213: that hangs); clips are kept per skeleton, so the second evening costs nothing. A Mixamo file that is not on
# this machine gives way to the entry's "else" clip. Depends on: HumanoidRetarget (its pure helpers), DataLoader.
class_name CrowdClips
extends RefCounted

const PATH := "res://data/crowd/activities.json"

static var _data: Dictionary = {}
static var _made := {}      # skeleton rest + key -> Animation
static var _src := {}       # file -> its scene, instanced once (detached; read by the worker)
static var _busy := false
static var _task := -1


static func data() -> Dictionary:
	if _data.is_empty():
		_data = DataLoader.load_json(PATH)
	return _data


# Adds `keys` to the body, waiting for the worker where they are new. False if the body went away meanwhile.
static func give(anim: CharacterAnimator, keys: Array) -> bool:
	var skel := anim.skeleton()
	var player := anim._player
	if skel == null or player == null:
		return is_instance_valid(anim)
	var tree := anim.get_tree()
	var skel_path := String(player.get_node(player.root_node).get_path_to(skel))
	var rest := _rest_key(skel) + skel_path
	var todo := []
	for key: String in keys:
		if not _made.has(rest + key):
			todo.append(key)
	if not todo.is_empty():
		var rig := _bare(skel)
		while _busy:
			await tree.process_frame
		_busy = true
		var jobs := []
		for key: String in todo:
			var c := _entry(key)
			if c.is_empty():
				continue
			var from := str(c.from)
			if not _src.has(from):
				if not ResourceLoader.has_cached(from):  # read in the background, built here
					ResourceLoader.load_threaded_request(from)
					while ResourceLoader.load_threaded_get_status(from) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
						await tree.process_frame
				var inst := (load(from) as PackedScene).instantiate()
				for sk: Skeleton3D in inst.find_children("*", "Skeleton3D", true, false):
					if sk.get_bone_count() > 0:
						sk.get_bone_global_rest(0)
				_src[from] = inst
				await tree.process_frame
			jobs.append([rest + key, _src[from], c])
		_task = WorkerThreadPool.add_task(_fit.bind(jobs, rig, skel_path), false, "crowd clips")
		while not WorkerThreadPool.is_task_completed(_task):
			await tree.process_frame
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		for j: Array in jobs:
			if j.size() > 3:
				_made[j[0]] = j[3]
		rig.free()
		_busy = false
	if not is_instance_valid(anim) or anim._player != player or not is_instance_valid(player):
		return false
	var lib := player.get_animation_library("crowd") if player.has_animation_library("crowd") else AnimationLibrary.new()
	anim._def = anim._def.duplicate()
	anim._def.clips = (anim._def.clips as Dictionary).duplicate()
	for key: String in keys:
		if _made.has(rest + key) and not lib.has_animation(key):
			lib.add_animation(key, _made[rest + key])
		if lib.has_animation(key):
			anim._def.clips["crowd_" + key] = "crowd/" + key
	if not player.has_animation_library("crowd"):
		player.add_animation_library("crowd", lib)
	return true


# The clip entry, or its "else" when the file is missing.
static func _entry(key: String) -> Dictionary:
	var c: Dictionary = data().clips.get(key, {})
	while c.has("from") and not ResourceLoader.exists(str(c.from)):
		c = c.get("else", {})
	return c


# Worker thread: only sums.
static func _fit(jobs: Array, rig: Skeleton3D, skel_path: String) -> void:
	for j: Array in jobs:
		var inst: Node = j[1]
		var c: Dictionary = j[2]
		var ap := inst.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var src := inst.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var clip := StringName(str(c.get("clip", "*")))
		if str(clip) == "*":
			for an: StringName in ap.get_animation_list():
				if str(an) != "RESET":
					clip = an
					break
		if not ap.has_animation(clip):
			continue
		var map := HumanoidRetarget._pairs(src, rig)
		var a := HumanoidRetarget._clip(ap.get_animation(clip), src, rig, String(ap.get_node(ap.root_node).get_path_to(src)), skel_path,
			map, HumanoidRetarget._rig(src, rig, map), float(c.get("relax_legs", 0.0)), bool(c.get("mirror", false)), float(c.get("level_head", 0.0)))
		a.loop_mode = Animation.LOOP_LINEAR
		CharacterAnimator._flatten_root(a)
		j.append(a)


# The same bones and rests without meshes, outside the tree: a worker may read it.
static func _bare(skel: Skeleton3D) -> Skeleton3D:
	var r := Skeleton3D.new()
	for i in skel.get_bone_count():
		r.add_bone(skel.get_bone_name(i))
	for i in skel.get_bone_count():
		r.set_bone_parent(i, skel.get_bone_parent(i))
		r.set_bone_rest(i, skel.get_bone_rest(i))
	r.get_bone_global_rest(0)
	return r


static func _rest_key(skel: Skeleton3D) -> String:
	var k := str(skel.get_bone_count())
	for i in range(0, skel.get_bone_count(), 5):
		k += str(skel.get_bone_global_rest(i).origin.snappedf(0.0005))
	return k


# At the end of the game (CrowdPerson, when the last one leaves).
static func drop_sources() -> void:
	if _busy:
		return
	for n: Node in _src.values():
		n.free()
	_src.clear()
