# NpcFacesTest - D-215: every NPC of data/npcs stands in an event site turned by some angle, a player walks up to 2.2 m, and its
# shoulders must end up square to him (30 deg) - and it must wear one of the realistic bodies, not a stand-in or an old kit model.
# Pictures tests/_look/npcface_<id>.png, result tests/_look/npc_faces.txt ("N failure(s)").
# Depends on: tests/look_bench.gd, EncounterSite, ResidentNpc, data/npcs, data/art/character_models.json.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const TURNS := [0.0, 70.0, 135.0, 180.0, -110.0]


func _ready() -> void:
	var b: Node = Bench.new()
	add_child(b)
	await b.start("zz npcs", "npcface")
	b.hour(15.5)
	var v: Array = await b.spot("street")
	var eye: Vector3 = v[0]
	var ahead: Vector3 = ((v[1] - eye) * Vector3(1, 0, 1)).normalized()
	var models: Dictionary = DataLoader.load_json(CharacterAnimator.DATA_PATH).models
	var i := 0
	for f in DirAccess.get_files_at("res://data/npcs"):
		var id := f.trim_suffix(".remap").get_basename()
		var at := eye + ahead * 2.2
		at.y = b.ground_y(at)
		var site := EncounterSite.new()
		b.main.add_child(site)
		site.global_position = at
		site.rotation.y = deg_to_rad(TURNS[i % TURNS.size()])
		site.build(9, "test", {"npc": {"id": id, "at": [0, 0, 0], "yaw": 40.0 * i}}, 1, self)
		i += 1
		while not site.has_node("Npc"):  # D-216 comes once its files are read
			await get_tree().process_frame
		var npc: Node3D = site.get_node("Npc")
		npc.visible = true
		await b.shot(id, eye + Vector3.DOWN * 0.35, at + Vector3.UP * 1.05, 3.0)
		var a: CharacterAnimator = npc.get_node("Body")
		var want := str(npc.def.get("model", ""))
		var path := str(models.get(a._model_id, {}).get("path", ""))
		b.check(a._model_id == want and path != "" and not path.contains("/ubc/"), "%s wears %s (asked for %s, %s)" % [id, a._model_id, want, path.get_file()])
		var to: Vector3 = (b.me.global_position - at) * Vector3(1, 0, 1)
		var off := rad_to_deg(absf(_facing(a.skeleton()).signed_angle_to(to, Vector3.UP)))
		b.check(off < 30.0, "%s faces the player (%.0f deg off, site turned %.0f)" % [id, off, TURNS[(i - 1) % TURNS.size()]])
		site.queue_free()
		await get_tree().process_frame
	b.finish("npc_faces.txt")


# Where the shoulders point, flat.
func _facing(sk: Skeleton3D) -> Vector3:
	var l := -1
	var r := -1
	for n in sk.get_bone_count():
		var s := sk.get_bone_name(n).to_lower()
		if s.ends_with("upperarm_l") or s.ends_with("leftarm"):
			l = n
		elif s.ends_with("upperarm_r") or s.ends_with("rightarm"):
			r = n
	if l < 0 or r < 0:
		return Vector3.ZERO
	var across := sk.global_transform * sk.get_bone_global_pose(r).origin - sk.global_transform * sk.get_bone_global_pose(l).origin
	return Vector3.UP.cross(across * Vector3(1, 0, 1)).normalized()
