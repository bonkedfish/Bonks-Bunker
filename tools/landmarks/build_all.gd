# BuildAll - D-191: re-runs every LandmarkKit builder (each in its own headless Godot process, one after another)
# and gathers their logs into tests/_look/build_all.txt. Use after changing LandmarkKit, PropFit or
# data/art/interior_props.json or the sign styles (D-197: + archway, Yanney Park, collection point, co-op elevator). Depends on: the build_<id>.tscn scenes listed below.
extends Node

const BUILDERS := ["kenwood", "kearney_high", "chillers_hq", "downtown_bars", "big_apple", "country_club", "rv_park",
	"merryman", "centennial_pool", "pois", "cope_stadium", "archway", "yanney_park", "collection_point", "coop_elevator", "bunge_elevator", "futsal_court", "casino", "dropzone", "bonk_home"]
const LOGS := {"chillers_hq": "chillers", "downtown_bars": "downtown_bars", "pois": "pois", "yanney_park": "yanney"}


func _ready() -> void:
	var out := PackedStringArray()
	var only := FileAccess.get_file_as_string("res://tests/_look/build_all_in.txt").split(",", false) if FileAccess.file_exists("res://tests/_look/build_all_in.txt") else PackedStringArray()
	for b: String in BUILDERS:
		if not only.is_empty() and not b in only:  # names with commas in tests/_look/build_all_in.txt = only these
			continue
		var t0 := Time.get_ticks_msec()
		var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"res://tools/landmarks/build_%s.tscn" % b])
		var log_path := "res://tests/_look/%s_build.txt" % str(LOGS.get(b, b))
		var msg := FileAccess.get_file_as_string(log_path) if FileAccess.file_exists(log_path) else "(no log)"
		out.append("%s: exit %d in %.0f s | %s" % [b, code, (Time.get_ticks_msec() - t0) / 1000.0, msg])
	var f := FileAccess.open("res://tests/_look/build_all.txt", FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	get_tree().quit()
