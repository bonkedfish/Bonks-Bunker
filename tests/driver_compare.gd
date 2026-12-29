# DriverCompare - D-221 runs scenes once with D3D12 and once with Vulkan and asks nvidia-smi for the memory really taken on the card (whole PC)
# every 5 s. Copies each probe's log to <log>_<driver>.txt. Log: tests/_look/driver_compare.txt. Depends on: tests/buffer_cost, tests/boot_probe.
extends Node

const JOBS := [["frame_bench", 420], ["boot_probe", 420]]
var _log := PackedStringArray()


func _ready() -> void:
	get_window().mode = Window.MODE_MINIMIZED
	_say("card before: %d MB" % _card())
	for job: Array in JOBS:
		for drv: String in ["d3d12", "vulkan"]:
			var pid := OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://").trim_suffix("/"),
				"--rendering-driver", drv, "--screen", str(get_window().current_screen), "res://tests/%s.tscn" % job[0]])
			var t0 := Time.get_ticks_msec()
			var peak := 0
			var curve := PackedStringArray()
			while OS.is_process_running(pid) and Time.get_ticks_msec() - t0 < int(job[1]) * 1000:
				await get_tree().create_timer(5.0).timeout
				var now := _card()
				peak = maxi(peak, now)
				curve.append(str(now))
			var late := OS.is_process_running(pid)
			if late:
				OS.kill(pid)  # our own child
			_say("%s %s: %d s%s, card peak %d MB, every 5 s: %s" % [job[0], drv, (Time.get_ticks_msec() - t0) / 1000, " (stopped)" if late else "", peak, " ".join(curve)])
			var f := "res://tests/_look/%s.txt" % job[0]
			if FileAccess.file_exists(f):
				DirAccess.copy_absolute(f, "res://tests/_look/%s_%s.txt" % [job[0], drv])
			await get_tree().create_timer(6.0).timeout
	_say("DONE")
	get_tree().quit()


func _card() -> int:
	var out := []
	OS.execute("nvidia-smi", ["--query-gpu=memory.used", "--format=csv,noheader,nounits"], out)
	return int(str(out[0])) if not out.is_empty() else -1


func _say(s: String) -> void:
	_log.append(s)
	var f := FileAccess.open("res://tests/_look/driver_compare.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
