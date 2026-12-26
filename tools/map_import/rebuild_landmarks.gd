# RebuildLandmarks - D-218: bakes the map cells under the big landmarks again (their walls and furniture are in the cells' navmesh), one block after
# another, each in its own Godot process. Blocks = [first row, last row, first column, last column]; build_cells saves whole bands of three rows.
# Blocks already "exit 0" in the log are skipped (delete the log for a full run); a block that hangs is ended after 12 minutes and tried once more.
# Run share_cell_meshes, build_grass_masks and landmark_floors afterwards. Log: tests/_look/rebuild_landmarks.txt. Depends on: rebuild_rows.gd.
extends Node

const BLOCKS := {"stadium, chillers, country club": [0, 2, 14, 17], "bunge elevator": [0, 2, 28, 28], "yanney north": [9, 11, 13, 14], "yanney south": [12, 14, 13, 14], "downtown, merryman": [3, 5, 20, 22], "gillies": [6, 8, 21, 22],
	"high school": [9, 11, 8, 9], "kenwood": [9, 11, 15, 16], "big apple": [12, 14, 19, 19], "archway": [15, 17, 36, 36], "rv park": [15, 17, 26, 26]}


const LOG := "res://tests/_look/rebuild_landmarks.txt"
const LIMIT_S := 720.0


func _ready() -> void:
	var out := FileAccess.get_file_as_string(LOG) if FileAccess.file_exists(LOG) else ""
	for b: String in BLOCKS:
		for attempt in 2:
			if out.contains(b + ": exit 0"):
				break
			var t0 := Time.get_ticks_msec()
			var args := ["--path", ProjectSettings.globalize_path("res://"), "res://tools/map_import/rebuild_rows.tscn", "--"]
			for v: int in BLOCKS[b]:
				args.append(str(v))
			var pid := OS.create_process(OS.get_executable_path(), args)
			while OS.is_process_running(pid) and Time.get_ticks_msec() - t0 < LIMIT_S * 1000.0:
				await get_tree().create_timer(1.0).timeout
			var code := OS.get_process_exit_code(pid)
			if OS.is_process_running(pid):
				OS.kill(pid)
				code = -99
			out += "%s: exit %d in %.0f s\n" % [b, code, (Time.get_ticks_msec() - t0) / 1000.0]
			var f := FileAccess.open(LOG, FileAccess.WRITE)
			f.store_string(out)
			f.close()
	var end := FileAccess.open(LOG, FileAccess.WRITE)
	end.store_string(out + "DONE\n")
	end.close()
	get_tree().quit()
