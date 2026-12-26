# FetchFonts - D-197: downloads the sign fonts listed in data/art/fonts.json (Google Fonts repository, SIL OFL /
# Apache 2.0) into res://assets/fonts/<id>.ttf and writes assets/fonts/LICENSES.txt. Skips files already there.
# Log: tests/_look/fetch_fonts.txt. Depends on: DataLoader.
extends Node

const OUT := "res://assets/fonts"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var cfg := DataLoader.load_json("res://data/art/fonts.json")
	var log := PackedStringArray()
	var lic := PackedStringArray(["Sign fonts (D-197) from the Google Fonts repository, https://github.com/google/fonts", ""])
	for id: String in cfg.fonts:
		var f: Dictionary = cfg.fonts[id]
		lic.append("%s.ttf: %s (%s)  %s%s" % [id, str(f.path).get_file().uri_decode(), f.license, cfg.base_url, f.path])
		var path := "%s/%s.ttf" % [OUT, id]
		if FileAccess.file_exists(path):
			continue
		var req := HTTPRequest.new()
		add_child(req)
		req.download_file = ProjectSettings.globalize_path(path)
		req.request(str(cfg.base_url) + str(f.path))
		var res: Array = await req.request_completed
		req.queue_free()
		log.append("%s: result %d http %d" % [id, res[0], res[1]])
		await get_tree().create_timer(0.5).timeout
	var c := FileAccess.open(OUT + "/LICENSES.txt", FileAccess.WRITE)
	c.store_string("\n".join(lic) + "\n")
	c.close()
	var g := FileAccess.open("res://tests/_look/fetch_fonts.txt", FileAccess.WRITE)
	g.store_string("\n".join(log) + "\nDONE\n")
	g.close()
	get_tree().quit()
