# RebuildLandmarks - D-218: bakes the map cells under the big landmarks again (their walls and furniture are in the cells' navmesh), one block after
# another, each in its own Godot process. Blocks = [first row, last row, first column, last column]; build_cells saves whole bands of three rows.
# Blocks already "exit 0" in the log are skipped (delete the log for a full run); a block that hangs is ended after 12 minutes and tried once more.
# Run share_cell_meshes, build_grass_masks and landmark_floors afterwards. Log: tests/_look/rebuild_landmarks.txt. Depends on: rebuild_rows.gd.
extends Node

const BLOCKS := {"stadium, chillers, country club": [0, 2, 14, 17], "bunge elevator": [0, 2, 28, 28], "yanney north": [9, 11, 13, 14], "yanney south": [12, 14, 13, 14], "downtown, merryman": [3, 5, 20, 22], "gillies": [6, 8, 21, 22],
	"high school": [9, 11, 8, 9], "kenwood": [9, 11, 15, 16], "big apple": [12, 14, 19, 19], "archway": [15, 17, 36, 36], "rv park": [15, 17, 26, 26],
	"places: hospital, target, walgreens": [0, 2, 21, 22], "places: qdoba, theatre, police": [3, 5, 21, 22], "places: mcdonalds 25th": [3, 5, 25, 25], "places: 2nd avenue": [9, 11, 21, 21],
	"places: menards, stores, motel 6": [12, 14, 20, 21], "places: gas by the interstate": [15, 17, 20, 21], "places: conoco": [18, 20, 20, 20],  # D-224
	"new: old futsal lot": [3, 5, 22, 22], "new: west lincolnway park": [3, 5, 8, 9],  # D-227
	"new: regional hospital": [9, 11, 11, 12], "new: college": [6, 11, 8, 9], "new: hotels, tru": [12, 14, 16, 17], "new: hotels, crowne plaza": [12, 14, 18, 19], "new: hotels, 2nd avenue": [12, 14, 20, 21],
	"new: hotels, holiday inn": [15, 17, 19, 21], "new: hotels, express": [18, 20, 20, 20],  # D-226
	"new: country club west": [0, 2, 11, 13], "new: country club east": [0, 2, 14, 17],  # D-227 (the whole course: grass, planting, drives, clubhouse)
	"new: the bricks": [3, 5, 21, 22],  # D-227 (brick streets, fronts, open houses)
	"new: collins park": [6, 8, 23, 24],
	"new: lots, campus north 1": [0, 2, 7, 8], "new: lots, campus north 2": [0, 2, 11, 11], "new: lots, campus north 3": [0, 2, 13, 15], "new: lots, campus north 4": [0, 2, 16, 18], "new: lots, campus north 5": [0, 2, 21, 23],
	"new: lots, campus and downtown 1": [3, 5, 9, 11], "new: lots, campus and downtown 2": [3, 5, 13, 16], "new: lots, campus and downtown 3": [3, 5, 18, 18], "new: lots, campus and downtown 4": [3, 5, 21, 22],
	"new: lots, middle 1": [6, 8, 9, 10], "new: lots, middle 2": [6, 8, 14, 14], "new: lots, middle 3": [6, 8, 21, 22],
	"new: lots, high school to 2nd avenue 1": [9, 11, 7, 10], "new: lots, high school to 2nd avenue 2": [9, 11, 11, 13], "new: lots, high school to 2nd avenue 3": [9, 11, 14, 16], "new: lots, high school to 2nd avenue 4": [9, 11, 18, 21], "new: lots, high school to 2nd avenue 5": [9, 11, 24, 25],
	"new: lots, south 1": [12, 14, 13, 13], "new: lots, south 2": [12, 14, 16, 19], "new: lots, south 3": [12, 14, 20, 22],
	"new: lots, interstate 1": [15, 17, 8, 9], "new: lots, interstate 2": [15, 17, 17, 20], "new: lots, interstate 3": [15, 17, 35, 37],
	"new: lots, platte 1": [18, 20, 17, 20],  # D-227 N
	"new: viaduct 2nd avenue north": [3, 5, 21, 21], "new: viaduct 2nd avenue south": [6, 8, 21, 21], "new: viaduct 30th avenue": [6, 8, 8, 8], "new: viaduct avenue m north": [0, 2, 27, 27],
	"new: viaduct avenue m south": [3, 5, 27, 27], "new: viaduct e 22nd": [3, 5, 24, 25], "new: highway 10 over the tracks": [0, 2, 39, 39], "new: highway 10 over i-80": [15, 17, 38, 39], "new: highway 10 river": [12, 14, 39, 39],
	"new: bridge e 1st over i-80": [15, 17, 27, 27], "new: bridge 2nd over i-80": [15, 17, 20, 20], "new: bridge yanney avenue over i-80": [15, 17, 13, 13], "new: bridges central avenue": [12, 14, 22, 22], "new: bridge avenue m creek": [12, 14, 27, 27],
	"new: bridge 30th channel": [12, 14, 8, 8], "new: bridge 2nd creek": [12, 14, 20, 21], "new: bridges university, tower hill": [0, 2, 14, 15], "new: foot bridge unk": [3, 5, 15, 15], "new: bridge country club lane": [0, 2, 11, 11],
	"new: bridge rolling hills": [3, 5, 5, 5], "new: bridge cottonmill": [3, 5, 0, 0], "new: foot bridge the links": [0, 2, 2, 2], "new: bridges w 11th, trails": [9, 11, 13, 14], "new: foot bridge yanney": [12, 14, 13, 14], "new: foot bridge archway": [15, 17, 36, 36],  # D-227 V
	"new: railway w 1": [6, 8, 0, 3], "new: railway w 2": [6, 8, 4, 7], "new: railway 30th to canal 1": [6, 8, 8, 10], "new: railway 30th to canal 2": [6, 8, 11, 13], "new: railway canal to 5th 1": [6, 8, 14, 16], "new: railway canal to 5th 2": [6, 8, 17, 20],
	"new: railway downtown": [3, 5, 18, 20], "new: railway depot": [3, 5, 21, 23], "new: railway yard": [3, 5, 24, 27], "new: railway m avenue to 25th": [3, 5, 28, 31], "new: railway elevator": [0, 2, 27, 30], "new: railway e 1": [0, 2, 31, 34], "new: railway e 2": [0, 2, 35, 39],
	"new: old railway 1": [6, 8, 25, 28], "new: old railway 2": [6, 8, 29, 33], "new: old railway 3": [6, 8, 34, 39]}  # D-227 T


const LOG := "res://tests/_look/rebuild_landmarks.txt"
const LIMIT_S := 720.0


func _ready() -> void:
	var out := FileAccess.get_file_as_string(LOG) if FileAccess.file_exists(LOG) else ""
	var only := ""  # `-- --only=places` = the blocks whose name begins so
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").replace("_", " ")  # run_chain cuts at spaces: new:_railway
	for b: String in BLOCKS:
		if not b.begins_with(only):
			continue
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
