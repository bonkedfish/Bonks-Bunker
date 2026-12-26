# SmokeLocal - one-run tool: reruns export_local's smoke test (600 frames) on today's dev build without exporting
# again (or the project itself when tests/_look/smoke_from_project.txt exists) and writes the run's exit code and last 60 output lines to tests/_look/smoke_local.txt, to see where a crash
# happens. Depends on: an existing C:/Users/Fishb/BonksAlpha/dev-<date>/BonksBunker.exe (tools/release/export_local).
extends Node


func _ready() -> void:
	await get_tree().process_frame
	var exe := "C:/Users/Fishb/BonksAlpha/dev-%s/BonksBunker.exe" % Time.get_date_string_from_system()
	var out := []
	var frames := "600"
	if FileAccess.file_exists("res://tests/_look/smoke_frames.txt"):  # a longer run
		frames = FileAccess.get_file_as_string("res://tests/_look/smoke_frames.txt").strip_edges()
	var args := ["--quit-after", frames, "--verbose"]
	if FileAccess.file_exists("res://tests/_look/smoke_exe.txt"):  # another build, e.g. an older dev folder
		exe = FileAccess.get_file_as_string("res://tests/_look/smoke_exe.txt").strip_edges()
	elif FileAccess.file_exists("res://tests/_look/smoke_from_project.txt"):  # run the project instead of the build
		exe = OS.get_executable_path()
		args = ["--path", ProjectSettings.globalize_path("res://").trim_suffix("/")] + args
	var user := FileAccess.get_file_as_string("res://tests/_look/smoke_user_args.txt").strip_edges() \
		if FileAccess.file_exists("res://tests/_look/smoke_user_args.txt") else ""
	if user != "":  # game args after "--", e.g. --check-models
		args += ["--"] + Array(user.split(" "))
	var code := OS.execute(exe, args, out, true)
	var lines := "\n".join(PackedStringArray(out)).split("\n")
	var tail := lines.slice(maxi(lines.size() - 60, 0))
	var f := FileAccess.open("res://tests/_look/smoke_local.txt", FileAccess.WRITE)
	f.store_string("exit %d, %d lines\n%s" % [code, lines.size(), "\n".join(tail)])
	f.close()
	get_tree().quit()
