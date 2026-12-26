# FetchPolyPizza - D-193: downloads single models from Poly Pizza (poly.pizza; CC0 or CC-BY) listed in
# data/art/polypizza_models.json {id: {page, glb, title, author, license}} into res://assets/props/polypizza/<id>.glb
# and rewrites assets/props/polypizza/CREDITS.txt from the list (CC-BY needs the author named). Skips files already
# there. Log: tests/_look/fetch_polypizza.txt. Depends on: DataLoader.
extends Node

const OUT := "res://assets/props/polypizza"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var list: Dictionary = DataLoader.load_json("res://data/art/polypizza_models.json").get("models", {})
	var log := PackedStringArray()
	var credits := PackedStringArray(["Models from Poly Pizza (https://poly.pizza). CC-BY ones: Creative Commons Attribution 3.0/4.0, credit below.", ""])
	for id: String in list:
		var m: Dictionary = list[id]
		credits.append("%s: \"%s\" by %s (%s) %s" % [id, m.title, m.author, m.license, m.page])
		var path := "%s/%s.glb" % [OUT, id]
		if FileAccess.file_exists(path):
			continue
		var req := HTTPRequest.new()
		add_child(req)
		req.download_file = ProjectSettings.globalize_path(path)
		req.request(str(m.glb))
		var res: Array = await req.request_completed
		req.queue_free()
		log.append("%s: result %d http %d" % [id, res[0], res[1]])
		await get_tree().create_timer(1.0).timeout  # gentle on their server
	var c := FileAccess.open(OUT + "/CREDITS.txt", FileAccess.WRITE)
	c.store_string("\n".join(credits) + "\n")
	c.close()
	var f := FileAccess.open("res://tests/_look/fetch_polypizza.txt", FileAccess.WRITE)
	f.store_string("\n".join(log))
	f.close()
	get_tree().quit()
