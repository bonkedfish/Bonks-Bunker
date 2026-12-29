# LookFiles - D-227: the pictures and models a body is dressed with (baked zombie looks, occlusion tables, fabrics, hair, skins, hand-held things), read in the background
# before the body is put together. Read on the spot by the first body of a kind they stopped the game for 40-150 ms.
#   LookFiles.prepare(id, keep)   asks for everything model `id` will load; one model after the other, next = true puts it first
#   LookFiles.is_ready(id)        true once it is in memory (or there is nothing to wait for)
#   LookFiles.fetch(path)         what the dressing code calls instead of load(): in memory if prepared, else read now and noted in `late` (tests: must stay empty)
# keep: held for good (enemies: they come again and again). Else let go LEFT_S after nobody asked any more; by then the materials hold what is in use.
# Which files: two rounds, first the ones the model's entry names, then those its own materials lead to (ZombieLook.files, CharacterShading.files, SurfaceDetail.files
# say the same as their loading code does: change both together; tests/body_cost.tscn finds what they forget).
# Depends on: CharacterAnimator (model_def, look_files), ResourceLoader.
class_name LookFiles
extends RefCounted

const LEFT_S := 60.0
const AT_ONCE := 6

static var late := PackedStringArray()   # "model: path" read on the spot
static var building := ""                # whose body is being put together (for `late`)
static var _held := {}                   # path -> Resource
static var _paths := {}                  # model id -> its paths, once it is ready
static var _keep := {}                   # model id -> true
static var _asked := {}                  # model id -> ms when somebody last asked
static var _queue: Array[String] = []
static var _running := false
static var _gen := 0


static func prepare(id: String, keep := false, next := false) -> void:
	if id == "":
		return
	_asked[id] = Time.get_ticks_msec()
	if keep:
		_keep[id] = true
	if _paths.has(id):
		return
	var at := _queue.find(id)
	if at < 0:
		if next:
			_queue.push_front(id)
		else:
			_queue.append(id)
	elif next and at > 0:
		_queue.push_front(_queue.pop_at(at))
	if not _running:
		_running = true
		_run(_gen)


static func is_ready(id: String) -> bool:
	return id == "" or _paths.has(id) or not _running


static func fetch(path: String) -> Resource:
	if _held.has(path):
		return _held[path]
	if not ResourceLoader.has_cached(path) and late.size() < 200 and ResourceLoader.exists(path):
		late.append("%s: %s" % [building, path])
	return load(path)


static func release() -> void:
	_gen += 1
	_running = false
	_queue.clear()
	for d: Dictionary in [_held, _paths, _keep, _asked]:
		d.clear()


static func _run(gen: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	while gen == _gen and not _queue.is_empty():
		var id: String = _queue.pop_front()
		var def := CharacterAnimator.model_here(id)
		var paths := {}
		var ok := await _read(CharacterAnimator.look_files(def), paths, gen)
		if ok and gen == _gen:
			await tree.process_frame
			if gen != _gen:
				return
			var more := CharacterAnimator.more_look_files(def, _held.get(str(def.get("path", ""))) as PackedScene)
			await tree.process_frame
			await _read(more, paths, gen)
		if gen != _gen:
			return
		_paths[id] = paths.keys()
		_let_go()
	if gen == _gen:
		_running = false


# Every file into memory, AT_ONCE at a time.
static func _read(list: Array, into: Dictionary, gen: int) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var todo := list.filter(func(p: String) -> bool: return p != "" and ResourceLoader.exists(p))
	var way := {}
	while not todo.is_empty() or not way.is_empty():
		while way.size() < AT_ONCE and not todo.is_empty():
			var p: String = todo.pop_back()
			into[p] = true
			if not _held.has(p) and not way.has(p) and ResourceLoader.load_threaded_request(p) == OK:
				way[p] = true
		for p: String in way.keys():
			var st := ResourceLoader.load_threaded_get_status(p)
			if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				continue
			way.erase(p)
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				_held[p] = ResourceLoader.load_threaded_get(p)
		await tree.process_frame
		if gen != _gen:
			return false
	return true


# The files of models nobody asked for in a while (not the kept ones').
static func _let_go() -> void:
	var now := Time.get_ticks_msec()
	var used := {}
	for id: String in _paths.keys():
		if _keep.has(id) or now - int(_asked.get(id, 0)) < LEFT_S * 1000.0:
			for p: String in _paths[id]:
				used[p] = true
		else:
			_paths.erase(id)
	for p: String in _held.keys():
		if not used.has(p):
			_held.erase(p)
