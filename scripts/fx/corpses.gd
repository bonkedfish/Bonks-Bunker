# Corpses - D-214 bodies falling and bodies lying about. Every peer makes its own, looks only: who is dead, loot, kill
# credit and when a zombie goes back to its pool (zombies.json corpse_seconds) are the host's business and unchanged.
#   fall():  a body dies here: a free Ragdoll takes over its skeleton. False (too far, all busy): the caller plays the clip.
#   adopt(): the zombie goes back to its pool: its posed body stays here as a corpse, still falling if it was, and the
#            zombie gets another body of the same model in exchange - one a finished corpse left, else a new one (built
#            ahead: want() is called at the moment of death, _process builds one body at a time).
# A settled corpse costs nothing but its drawing: no animation, no physics; its wounds stay on it (BloodFx.move_to).
# Limits by graphics tier. Which body goes first and how: data/tuning/ragdoll.json "corpses" (oldest out of sight; one in
# view only sinks away when it has to). Created on first use (Corpses.of) under the current scene; group "corpses".
# Depends on: Ragdoll, BodyRig, CharacterAnimator, BloodFx, Graphics (tier), Sfx.
class_name Corpses
extends Node3D

class Body:
	var anim: CharacterAnimator
	var born := 0.0
	var sink := -1.0      # seconds of sinking left, -1 = lying there
	var floor_y := 0.0
	var shadow := true

var falling: Array[Ragdoll] = []    # all of them; active ones are falling
var lying: Array[Body] = []
var _t: Dictionary
var _c: Dictionary
var _max := 12
var _spares: Array[CharacterAnimator] = []
var _wanted: Array = []             # [model id, extra] to build ahead
var _clock := 0.0
var _check := 0.0
var _thud_at := -10.0


static func of(tree: SceneTree) -> Corpses:
	var c := tree.get_first_node_in_group("corpses") as Corpses
	if c == null and tree.current_scene:
		c = Corpses.new()
		c.name = "Corpses"
		tree.current_scene.add_child(c)
	return c


func _ready() -> void:
	add_to_group("corpses")
	_t = BodyRig.tuning()
	_c = _t.corpses
	var tier := str(Graphics.tier)
	_max = int(_c.max.get(tier, 12))
	for i in int(_t.slots.get(tier, 8)):
		falling.append(Ragdoll.new())


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for r in falling:
			r.free_rids()


# --- falling ----------------------------------------------------------------------------------------------------------

# body: the character that just died where it stands. kind: "shot" | "pellets" | "melee" | "burst" | "other" (launch
# speeds in ragdoll.json), at / dir: where and which way it was hit (world), frac: share of max health the hit took.
func fall(body: CharacterAnimator, height: float, vel: Vector3, at: Vector3, dir: Vector3, kind: String, frac: float, head: bool) -> bool:
	var skel := body.skeleton()
	var rig := BodyRig.of(body._model_id, skel)
	if rig == null or not is_inside_tree():
		return false
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(body.global_position) > float(_t.far_m):
		return false
	var slot: Ragdoll = null
	for r in falling:
		if not r.active:
			slot = r
			break
		if r.age > 2.5 and (slot == null or r.age > slot.age):
			slot = r  # nearly done: it stays as it lies now
	if slot == null:
		return false
	var lt: Dictionary = _t.launch
	var kick := float(lt.get(kind, lt.other)) * minf(float(lt.floor) + float(lt.gain) * frac, float(lt.cap))
	if head:
		kick *= float(lt.head)
	slot.launch(skel, rig, height, float(_t.widths.get(body._model_id, 1.0)), vel, at, dir, kick, head, body._hidden_bones,
		_t.trunks.get(body._model_id, {}))
	if body._held and body._held.visible:
		var arm := rig.parts[rig.by_name["lowerarm_l" if body._held_left else "lowerarm_r"]]
		if arm.tip >= 0:
			slot.hold(body._held, arm.tip)
	body.limp = 1.0
	return true


# Still falling (or null): used by a feigner that gets up, and by tests.
func ragdoll_of(body: CharacterAnimator) -> Ragdoll:
	for r in falling:
		if r.active and r.skel == body.skeleton():
			return r
	return null


func let_go(body: CharacterAnimator) -> void:
	var r := ragdoll_of(body)
	if r:
		r.stop()


# A blast throws bodies that are still falling.
func blast(at: Vector3, radius: float) -> void:
	for r in falling:
		r.shove(at, float(_t.launch.burst) * 0.6, radius)


func _physics_process(delta: float) -> void:
	var snd: Dictionary = _t.sound
	for r in falling:
		if not r.active:
			continue
		r.step(delta)
		if r.thud > 0.0 and _clock - _thud_at > float(snd.gap_s):
			_thud_at = _clock
			var where := r.skel.global_transform * r.skel.get_bone_global_pose(r._rig.parts[0].bone).origin if r.skel else Vector3.INF
			if where.is_finite():
				PlantReactor.disturb(where, 0.75, 0.85)  # D-219 G a body falls into the grass
				Sfx.play_at(str(snd.event), where, clampf(1.15 - r.thud * 0.05, 0.8, 1.1), clampf(r.thud - 3.0, -6.0, 4.0))


# --- lying ------------------------------------------------------------------------------------------------------------

# A body of this model will be needed soon (its zombie just died).
func want(model_id: String, extra: Dictionary) -> void:
	for a in _spares:
		if is_instance_valid(a) and a._model_id == model_id:
			return
	if _wanted.size() < 4:
		_wanted.append([model_id, extra])


# The zombie's `body` stays here as a corpse; returns the body the zombie wears from now on (not in the tree yet).
func adopt(body: CharacterAnimator, extra: Dictionary) -> CharacterAnimator:
	var model_id := body._model_id
	body.reparent(self, true)
	body.body_pose = null  # the zombie's own habits go on with its next body
	var c := Body.new()
	c.anim = body
	c.born = _clock
	c.floor_y = body.position.y
	lying.append(c)
	for m: Node in body.find_children("*", "GeometryInstance3D", true, false):
		var gi := m as GeometryInstance3D
		if gi.visibility_range_end <= 0.0:
			gi.visibility_range_end = float(_c.draw_m)
	_trim()
	var fresh: CharacterAnimator = null
	for i in _spares.size():
		if _spares[i]._model_id == model_id:
			fresh = _spares[i]
			_spares.remove_at(i)
			break
	if fresh == null:
		for i in _wanted.size():
			if _wanted[i][0] == model_id:
				_wanted.remove_at(i)
				break
		fresh = _build(model_id, extra)
	remove_child(fresh)
	fresh.visible = true
	fresh.transform = Transform3D.IDENTITY
	for m: Node in fresh.find_children("*", "GeometryInstance3D", true, false):
		if is_equal_approx((m as GeometryInstance3D).visibility_range_end, float(_c.draw_m)):
			(m as GeometryInstance3D).visibility_range_end = 0.0
	return fresh


func _build(model_id: String, extra: Dictionary) -> CharacterAnimator:
	var a := CharacterAnimator.new()
	a.name = "Body"
	a.visible = false
	add_child(a)
	a.set_model(model_id, false, extra)
	return a


func _process(delta: float) -> void:
	_clock += delta
	if not _wanted.is_empty():
		var w: Array = _wanted.pop_front()
		_spares.append(_build(w[0], w[1]))
	for i in range(lying.size() - 1, -1, -1):
		var c := lying[i]
		if c.anim.limp < 1.0:  # no ragdoll: the death clip plays out
			c.anim.update(delta, false, true, 0.0)
			if _clock - c.born > 5.0:
				c.anim.limp = 1.0
		if c.sink >= 0.0:
			c.sink -= delta
			c.anim.position.y = c.floor_y - float(_c.sink_m) * (1.0 - maxf(c.sink, 0.0) / float(_c.sink_s))
			if c.sink <= 0.0:
				_retire(i)
	_check -= delta
	if _check > 0.0 or lying.is_empty():
		return
	_check = 0.5
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for i in range(lying.size() - 1, -1, -1):
		var c := lying[i]
		var d := cam.global_position.distance_to(c.anim.global_position)
		var age := _clock - c.born
		if d > float(_c.gone_m) or (age > float(_c.life_s) and not _seen(c, cam)):
			_retire(i)
			continue
		if age > float(_c.hard_s) and c.sink < 0.0:
			c.sink = float(_c.sink_s)
		var sh := d < float(_c.shadow_m)
		if sh != c.shadow:
			c.shadow = sh
			for m: Node in c.anim.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _seen(c: Body, cam: Camera3D) -> bool:
	var at := c.anim.global_position + Vector3.UP * 0.3
	return cam.global_position.distance_to(at) < float(_c.unseen_m) and (cam.is_position_in_frustum(at)
		or cam.is_position_in_frustum(at + cam.global_basis.x * 1.2) or cam.is_position_in_frustum(at - cam.global_basis.x * 1.2))


# Over the limit: the oldest nobody sees goes now; when all are in view the oldest starts to sink.
func _trim() -> void:
	var cam := get_viewport().get_camera_3d()
	var over := -_max
	for c in lying:
		if c.sink < 0.0:
			over += 1
	while over > 0:
		over -= 1
		var pick := -1
		for i in lying.size():
			if lying[i].sink < 0.0 and (cam == null or not _seen(lying[i], cam)):
				pick = i
				break
		if pick >= 0:
			_retire(pick)
			continue
		for c in lying:
			if c.sink < 0.0:
				c.sink = float(_c.sink_s)
				break
	while lying.size() > _max + 4:  # a massacre in full view: no more than four sinking at once
		_retire(0)


# This corpse is over: its body waits for the next zombie of that model.
func _retire(i: int) -> void:
	var c := lying[i]
	lying.remove_at(i)
	let_go(c.anim)
	var bf := BloodFx.of(get_tree())
	if bf:
		bf.clear_for(c.anim)
	var same := 0
	for a in _spares:
		same += 1 if a._model_id == c.anim._model_id else 0
	if _spares.size() >= int(_c.spares) or same >= 2:
		c.anim.queue_free()
		return
	c.anim.visible = false
	c.anim.rouse()
	_spares.append(c.anim)
