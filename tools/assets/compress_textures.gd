# CompressTextures - D-213: sets the import of 3D textures that are still uncompressed in video memory (compress/mode 0)
# to video compression, at most 2048 px, with mipmaps. Prop colours: BC1 (1/8 of the memory); prop normal maps: BC5;
# characters, weapons and the world's own shader textures: BC7 (1/4). Palette textures (Kenney, Poly Pizza) are left
# alone: compression would bleed neighbouring swatches.
# Only .import files change; run tools/assets/import_assets.tscn afterwards. Folders and "go" (else a dry run) in
# tests/_look/compress_textures_in.txt. Log: tests/_look/compress_textures.txt. Depends on: nothing.
extends Node

const MIN_PX := 512


func _ready() -> void:
	get_window().mode = Window.MODE_MINIMIZED
	var go := false
	var dirs := PackedStringArray()
	for l in FileAccess.get_file_as_string("res://tests/_look/compress_textures_in.txt").split("\n", false):
		if l.strip_edges() == "go":
			go = true
		else:
			dirs.append(l.strip_edges())
	var files := PackedStringArray()
	for d in dirs:
		_find(d, files)
	var by_dir := {}
	var log := PackedStringArray(["DONE" if go else "DRY RUN"])
	for f in files:
		var t := FileAccess.get_file_as_string(f)
		if f.contains("/kenney/") or f.contains("/polypizza"):
			continue
		if not t.contains("importer=\"texture\"") or not t.contains("compress/mode=0"):
			continue
		var img := Image.load_from_file(f.trim_suffix(".import"))
		if img == null or maxi(img.get_width(), img.get_height()) < MIN_PX:
			continue
		var k := f.get_base_dir()
		var row: Array = by_dir.get_or_add(k, [0, 0.0, 0])
		row[0] += 1
		row[1] += img.get_width() * img.get_height() * 4 * 1.33 / 1048576.0
		row[2] = maxi(row[2], img.get_width())
		if go:
			var prop := f.begins_with("res://assets/props") or f.begins_with("res://assets/models")
			var nrm := f.get_file().to_lower().contains("_nor") or f.get_file().to_lower().contains("normal")
			if prop and nrm:
				t = t.replace("compress/normal_map=0", "compress/normal_map=1")
			elif not prop:
				t = t.replace("compress/high_quality=false", "compress/high_quality=true")
			t = t.replace("compress/mode=0", "compress/mode=2") \
				.replace("mipmaps/generate=false", "mipmaps/generate=true").replace("process/size_limit=0", "process/size_limit=2048") \
				.replace("detect_3d/compress_to=1", "detect_3d/compress_to=0")
			var w := FileAccess.open(f, FileAccess.WRITE)
			w.store_string(t)
			w.close()
	var sum := 0.0
	for k: String in by_dir:
		log.append("%4d textures %7.0f MB uncompressed, up to %d px  %s" % [by_dir[k][0], by_dir[k][1], by_dir[k][2], k])
		sum += by_dir[k][1]
	log.append("total %.0f MB" % sum)
	var o := FileAccess.open("res://tests/_look/compress_textures.txt", FileAccess.WRITE)
	o.store_string("\n".join(log))
	o.close()
	get_tree().quit()


func _find(dir: String, out: PackedStringArray) -> void:
	if FileAccess.file_exists(dir + "/.gdignore"):
		return
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".import"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		_find(dir + "/" + d, out)
