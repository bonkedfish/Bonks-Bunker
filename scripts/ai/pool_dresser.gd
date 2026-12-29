# PoolDresser - D-221: gives the pooled enemies of ZombieDirector and LairDirector their bodies while the start menu is up, one a frame, each as soon as
# CharacterAnimator has its files and clips ready in the background. The first body of a kind took ~250 ms when it read its own files: ten kinds one after the
# other before the first picture. The pool's nodes themselves are there from the start. Main starts no session before is_settled().
# Depends on: CharacterAnimator (is_warm), Zombie (setup, pick_model).
class_name PoolDresser
extends Node

const PATIENCE_MS := 60000  # then a body is made with whatever is there

var _bare: Array = []  # [zombie, model id, def, enemy id, perception hz, corpse seconds]
var _since := Time.get_ticks_msec()
var _heavy: Array[String] = []
var _listed := false
static var _rehearsed := {}   # (two pools, one rehearsal)


# enemy_id "" = leave the zombie's net_enemy alone.
func add(z: Node, i: int, def: Dictionary, enemy_id: String, hz: float, corpse_s: float) -> void:
	LookFiles.prepare(z.pick_model(def, i), true)  # D-227
	_bare.append([z, z.pick_model(def, i), def, enemy_id, hz, corpse_s])


func models() -> Array:
	var out := {}
	for b: Array in _bare:
		out[b[1]] = true
	return out.keys()


func is_settled() -> bool:
	return _bare.is_empty()


func _process(_delta: float) -> void:
	if _bare.is_empty():
		_rehearse()
		return
	for i in _bare.size():
		var b: Array = _bare[i]
		if (CharacterAnimator.is_warm(b[1]) and LookFiles.is_ready(b[1])) or Time.get_ticks_msec() - _since > PATIENCE_MS:
			_bare.remove_at(i)
			if b[3] != "":
				b[0].net_enemy = b[3]
			b[0].setup(b[2], b[4], b[5])
			return


# D-227: enemies whose first body needs things fitted or built (goggles, shoulder plates: 75-170 ms) are put together once in the menu and thrown away; what was
# made for them stays. One a frame, after the pool, and never while somebody plays.
func _rehearse() -> void:
	if not _listed:
		_listed = true
		for id: String in EnemyDB.all_ids():
			for m: String in EnemyDB.get_enemy(id).get("models", []):
				var def := CharacterAnimator.model_def(m)
				if (def.has("wear") or def.has("gear")) and not _heavy.has(m) and not _rehearsed.has(m):
					_heavy.append(m)
					LookFiles.prepare(m, true)
	if _heavy.is_empty() or not get_tree().get_nodes_in_group("players").is_empty():
		set_process(false)
		return
	if not (CharacterAnimator.is_warm(_heavy[0]) and LookFiles.is_ready(_heavy[0])):
		return
	var id: String = _heavy.pop_front()
	_rehearsed[id] = true
	var a := CharacterAnimator.new()
	a.visible = false
	add_child(a)
	a.set_model(id)
	a.queue_free()
