# RebuildMany - D-227: builds the cells of many blocks of RebuildLandmarks anew, each cell ONCE, several builders at the same time. `-- --only=new:_lots,new:_railway [--not=new:_viaduct] [--at-once=3]`
# (names begin so, _ for a space; --not leaves out cells that also belong to those blocks). The cells are cut into tiles of at most 3 x 3; every tile is one rebuild_rows process (a cell belongs to one tile only, so no two write one file).
# A tile that fails or takes over 25 minutes is tried once more. Log: tests/_look/rebuild_many.txt, last line DONE or how many failed. With `--left` it goes on where the log ends.
# Depends on: rebuild_landmarks.gd (BLOCKS), rebuild_rows.tscn.
extends Node

const LOG := "res://tests/_look/rebuild_many.txt"
const LIMIT_S := 1500.0
const NEED_MB := 6500  # a builder of dense blocks grows to 9 GB: the next one starts only with that much memory left (the user's PC has 16 GB)

var _out := ""


func _ready() -> void:
	var only := PackedStringArray()
	var without := PackedStringArray()
	var at_once := 3
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").replace("_", " ").split(",")
		elif a.begins_with("--not="):
			without = a.trim_prefix("--not=").replace("_", " ").split(",")
		elif a.begins_with("--at-once="):
			at_once = int(a.trim_prefix("--at-once="))
		elif a == "--left" and FileAccess.file_exists(LOG):
			_out = FileAccess.get_file_as_string(LOG).replace("DONE\n", "")
	var tiles := tiles_of(only, without)
	_say("%d tiles, %d at once" % [tiles.size(), at_once])
	var open: Array = tiles.filter(func(t: Array) -> bool: return not _out.contains("%s: exit 0" % str(t))).map(func(t: Array) -> Dictionary: return {"t": t, "tries": 0})
	var busy: Array[Dictionary] = []
	var failed := 0
	while not open.is_empty() or not busy.is_empty():
		while busy.size() < at_once and not open.is_empty() and (busy.is_empty() or OS.get_memory_info().available / 1048576 > NEED_MB):
			var job: Dictionary = open.pop_front()
			var args := ["--path", ProjectSettings.globalize_path("res://"), "res://tools/map_import/rebuild_rows.tscn", "--"]
			for v: int in job.t:
				args.append(str(v))
			job.pid = OS.create_process(OS.get_executable_path(), args)
			job.t0 = Time.get_ticks_msec()
			job.tries += 1
			busy.append(job)  # 50 s apart: each writes the shared materials at its start, and shows by then how much memory it takes
			await get_tree().create_timer(50.0).timeout
		await get_tree().create_timer(1.0).timeout
		for job in busy.duplicate():
			var s: float = (Time.get_ticks_msec() - job.t0) / 1000.0
			var code := -99
			if OS.is_process_running(job.pid):
				if s < LIMIT_S:
					continue
				OS.kill(job.pid)
			else:
				code = OS.get_process_exit_code(job.pid)
			busy.erase(job)
			_say("%s: exit %d in %.0f s" % [str(job.t), code, s])
			if code != 0:
				if job.tries < 2:
					open.append(job)
				else:
					failed += 1
	_say("%d tiles failed" % failed if failed else "DONE")
	get_tree().quit(1 if failed else 0)


# Every cell of the wanted blocks once, in tiles [row, row, column, column].
static func tiles_of(only: PackedStringArray, without := PackedStringArray()) -> Array:
	var cells := {}
	var blocks: Dictionary = load("res://tools/map_import/rebuild_landmarks.gd").BLOCKS
	for b: String in blocks:
		for o in only:
			if b.begins_with(o):
				var q: Array = blocks[b]
				for r in range(q[0], q[1] + 1):
					for c in range(q[2], q[3] + 1):
						cells[Vector2i(c, r)] = true
	for b: String in blocks:
		for o in without:
			if b.begins_with(o):
				var q: Array = blocks[b]
				for r in range(q[0], q[1] + 1):
					for c in range(q[2], q[3] + 1):
						cells.erase(Vector2i(c, r))
	var res := []
	var keys := cells.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	for k: Vector2i in keys:
		if not cells.has(k):
			continue
		var w := 1
		while w < 3 and cells.has(k + Vector2i(w, 0)):
			w += 1
		var h := 1
		while h < 3 and range(w).all(func(i: int) -> bool: return cells.has(k + Vector2i(i, h))):
			h += 1
		for y in h:
			for x in w:
				cells.erase(k + Vector2i(x, y))
		res.append([k.y, k.y + h - 1, k.x, k.x + w - 1])
	return res


func _say(s: String) -> void:
	_out += s + "\n"
	print(s)
	var f := FileAccess.open(LOG, FileAccess.WRITE)
	f.store_string(_out)
	f.close()
