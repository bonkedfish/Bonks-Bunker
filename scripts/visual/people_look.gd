# PeopleLook - D-216: makes several people out of one body: from a seed another colour of one garment, another hair colour,
# another skin where the body allows it, hat or glasses left at home, height and build +-4 %. Looks only, the same on every peer.
#   anim.set_model(id, false, PeopleLook.variant(id, seed))      seed 0 = the person as designed
# What may change is per model: "vary" in data/art/character_models.json (written by tools/characters/build_people.py from
# people.json); the colour sets are in data/art/people_look.json. No material of its own per variant except hair (one per colour).
# Depends on: DataLoader, CharacterAnimator (calls apply), shaders/cloth_detail.gdshader (cloth_turn, turn_rect).
class_name PeopleLook
extends RefCounted

const DATA_PATH := "res://data/art/people_look.json"
const MODELS_PATH := "res://data/art/character_models.json"


# The "extra" for CharacterAnimator.set_model. Unknown models and those without "vary" only change in size.
static func variant(id: String, rng_seed: int) -> Dictionary:
	if rng_seed == 0:
		return {}
	var def: Dictionary = DataLoader.load_json(MODELS_PATH).models.get(id, {})
	if def.is_empty() or not def.has("height_m"):
		return {}
	var d := DataLoader.load_json(DATA_PATH)
	var vary: Dictionary = def.get("vary", {})
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%d" % [id, rng_seed])
	var size := float(d.size_vary)
	var out := {"build": rng.randf_range(1.0 - size, 1.0 + size)}
	var h := float(def.height_m)
	if vary.has("height_bare") and rng.randf() < float(d.leave_hat):
		h = float(vary.height_bare)
		out["hide_mesh_re"] = str(def.get("hide_mesh_re", "^$")) + "|^GearOpt$"
	out["height_m"] = h * rng.randf_range(1.0 - size, 1.0 + size)
	var turns: Array = vary.get("turns", [])
	var t := posmod(rng_seed - 1, turns.size() + 1)  # neighbouring seeds never share a colour; the last one: as designed
	if t < turns.size():
		var e: Array = turns[t]
		out["cloth_turn"] = [deg_to_rad(float(e[0])), float(e[1]), float(e[2]) if e.size() > 2 else 1.0]
		out["turn_rect"] = vary.rect
	var tints: Array = d.hair.get(str(vary.get("hair", "")), [])
	if not tints.is_empty() and def.has("parts"):
		var parts: Array = (def.parts as Array).duplicate(true)
		for p: Dictionary in parts:
			p["tint"] = tints[rng.randi_range(0, tints.size() - 1)]
		out["parts"] = parts
	var skins: Array = vary.get("skins", [])
	var s := rng.randi_range(0, skins.size())
	if s < skins.size():
		out["skin_texture"] = str(def.skin_texture).get_base_dir().path_join(str(skins[s]))
	return out


# Called by CharacterAnimator once the body is dressed and scaled to its height.
static func apply(model: Node3D, def: Dictionary) -> void:
	if def.has("build"):
		var b := float(def.build)
		model.scale *= Vector3(b, 1.0, b)
	if not def.has("cloth_turn"):
		return
	var t: Array = def.cloth_turn
	var r: Array = def.turn_rect
	for mi: MeshInstance3D in model.find_children("cloth_*", "MeshInstance3D", true, false):
		mi.set_instance_shader_parameter("cloth_turn", Vector4(t[0], t[1], t[2], 0.0))
		mi.set_instance_shader_parameter("turn_rect", Vector4(r[0], r[1], r[2], r[3]))
