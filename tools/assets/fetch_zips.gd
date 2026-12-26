# FetchZips - D-212: downloads zips named in tests/_look/fetch_zips.txt ("<name>;<url>|<url>..." per line, first url
# that answers 200 wins) to tests/_look/zips/<name>.zip, without unpacking, four at a time in a minimised window.
# Half-done files are .part, finished ones are skipped on a rerun. Log: tests/_look/fetch_zips_out.txt.
# Depends on: nothing (HTTPRequest).
extends Node

const DIR := "res://tests/_look/zips/"
var _log := PackedStringArray()
var _busy := 0


func _ready() -> void:
	get_window().mode = Window.MODE_MINIMIZED
	DirAccess.make_dir_recursive_absolute(DIR)
	for line in FileAccess.get_file_as_string("res://tests/_look/fetch_zips.txt").split("\n", false):
		var p := line.strip_edges().split(";", false)
		if p.size() < 2 or _log.has(p[0]):
			continue
		while _busy >= 4:
			await get_tree().create_timer(0.5).timeout
		_busy += 1
		_fetch(p[0], p[1].split("|", false))
	while _busy > 0:
		await get_tree().create_timer(0.5).timeout
	_say("DONE")
	get_tree().quit()


func _fetch(zip: String, urls: PackedStringArray) -> void:
	var out := ProjectSettings.globalize_path(DIR + zip + ".zip")
	if FileAccess.file_exists(out):
		_say("%s already there" % zip)
		_busy -= 1
		return
	for url in urls:
		var req := HTTPRequest.new()
		add_child(req)
		req.download_file = out + ".part"
		req.request(url)
		var res: Array = await req.request_completed
		req.queue_free()
		if int(res[0]) == HTTPRequest.RESULT_SUCCESS and int(res[1]) == 200:
			DirAccess.rename_absolute(out + ".part", out)
			_say("%s ok %s" % [zip, url])
			_busy -= 1
			return
	_say("%s FAILED" % zip)
	_busy -= 1


func _say(line: String) -> void:
	_log.append(line)
	var f := FileAccess.open("res://tests/_look/fetch_zips_out.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
