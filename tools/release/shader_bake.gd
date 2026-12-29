# ShaderBake - D-221: compiles every shader of the game once, on this PC, so that a player's first start doesn't have to (minutes on an older card).
# Exports a small pack that holds only scenes/warm/*.scn (tools/shaders/collect_shaders) with Godot's shader baker on, and unpacks its shader
# files to build/baked_shaders; the export plugin addons/baked_shaders adds them to the real build. The baker can't see the whole game: it opens every
# scene at once and runs out of element ids with 800 map cells. Static; used by export_local.gd and release.gd. Needs a window (no --headless).
# Depends on: export_presets.cfg (a Windows preset), scenes/warm.
extends RefCounted

const OUT := "res://build/baked_shaders"
const PRESETS := "res://export_presets.cfg"
const NAME := "Shader bake"


# exec: Callable(exe, args) -> {code, text}. Returns how many shader files there are now, or -1 (text in log).
static func run(exec: Callable, log: Callable) -> int:
	var root := ProjectSettings.globalize_path("res://").trim_suffix("/")
	var was := FileAccess.get_file_as_string(PRESETS)
	var cfg := ConfigFile.new()
	if cfg.load(PRESETS) != OK or ShaderWarm.files().is_empty():
		log.call("shader bake: no presets or no scenes/warm")
		return -1
	var from := -1
	var next := 0
	while cfg.has_section("preset.%d" % next):
		if from < 0 and cfg.get_value("preset.%d" % next, "platform", "") == "Windows Desktop":
			from = next
		next += 1
	if from < 0:
		log.call("shader bake: no Windows preset")
		return -1
	for part: String in ["", ".options"]:
		for k in cfg.get_section_keys("preset.%d%s" % [from, part]):
			cfg.set_value("preset.%d%s" % [next, part], k, cfg.get_value("preset.%d%s" % [from, part], k))
	cfg.set_value("preset.%d" % next, "name", NAME)
	cfg.set_value("preset.%d" % next, "export_filter", "resources")
	cfg.set_value("preset.%d" % next, "export_files", ShaderWarm.files())
	cfg.set_value("preset.%d" % next, "include_filter", "")
	cfg.set_value("preset.%d.options" % next, "shader_baker/enabled", true)
	cfg.save(PRESETS)
	DirAccess.make_dir_recursive_absolute(root + "/build")
	var zip := root + "/build/shader_bake.zip"
	DirAccess.remove_absolute(zip)
	OS.set_environment("BONKS_BAKING", "1")
	var t0 := Time.get_ticks_msec()
	var r: Dictionary = exec.call(OS.get_executable_path(), ["--path", root, "--export-pack", NAME, zip])
	OS.unset_environment("BONKS_BAKING")
	var f := FileAccess.open(PRESETS, FileAccess.WRITE)
	f.store_string(was)
	f.close()
	var n := _unpack(zip)
	log.call("shader bake: exit %s, %d shader files in %.0f s" % [r.code, n, (Time.get_ticks_msec() - t0) / 1000.0])
	return n


static func _unpack(zip: String) -> int:
	var z := ZIPReader.new()
	if z.open(zip) != OK:
		return -1
	_clear(ProjectSettings.globalize_path(OUT))
	var n := 0
	for p in z.get_files():
		var at := p.find(".godot/shader_cache/")
		if at < 0 or p.ends_with("/"):
			continue
		var to := OUT + "/" + p.substr(at + ".godot/shader_cache/".length())
		DirAccess.make_dir_recursive_absolute(to.get_base_dir())
		var f := FileAccess.open(to, FileAccess.WRITE)
		f.store_buffer(z.read_file(p))
		f.close()
		n += 1
	z.close()
	return n


static func _clear(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		_clear(dir + "/" + d)
		DirAccess.remove_absolute(dir + "/" + d)
