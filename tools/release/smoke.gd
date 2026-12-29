# Smoke - D-221: starts a finished build for 2500 frames (shaders, loading, start menu) and gives back what it printed. A build that hangs (deadlock at the start) is stopped after
# LIMIT_S and reported, instead of blocking the exporter for ever. Static; used by export_local.gd and release.gd. Depends on: nothing.
extends RefCounted

const LIMIT_S := 240


# {code: 0 fine / 1 crashed or ended badly / 2 hung, text, seconds}
static func run(exe: String) -> Dictionary:
	var path := ProjectSettings.globalize_path("res://tests/_look/smoke.log")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	DirAccess.remove_absolute(path)
	var pid := OS.create_process(exe, ["--quit-after", "2500", "--log-file", path])
	var t0 := Time.get_ticks_msec()
	while pid > 0 and OS.is_process_running(pid) and Time.get_ticks_msec() - t0 < LIMIT_S * 1000:
		OS.delay_msec(500)
	var hung := pid > 0 and OS.is_process_running(pid)
	if hung:
		OS.kill(pid)
		OS.delay_msec(1500)
	var text := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	var code := 2 if hung else (0 if pid > 0 and OS.get_process_exit_code(pid) == 0 else 1)
	if code == 0 and not text.contains("Boot: game files read"):
		code = 1  # it ended before the start menu
	return {"code": code, "text": text, "seconds": (Time.get_ticks_msec() - t0) / 1000.0}
