# CrowdStage - D-216 a list of places where background people sit or stand: each body is built when the local player comes near
# (one body every few frames in the whole game, never all at once) and freed when they leave; tick() keeps the living ones going.
# A place: {id (model, [first choice, stand-in ...] or "look:<seed>" = a dressed MakeHuman body), act, pos, yaw (person's rotation.y),
# seed, near (m), + any CrowdPerson property (seat_h, table_h, table_ahead, foot_h, kind, staff, chat, talk_of, stops ...; gaze in the stage's space)}.
# shout() lets everybody around a place react (a jackpot). Depends on: CrowdPerson, CharacterAnimator, AppearanceRules.
class_name CrowdStage
extends Node3D

const GAP_FRAMES := 4           # between two new bodies, all stages together
const PLAIN := ["id", "act", "pos", "yaw", "seed", "near", "gaze", "route", "out", "via", "variant"]

static var _next_frame := 0
static var _warmed := {}

var places: Array[Dictionary] = []
var people: Array[CrowdPerson] = []   # one per place, null while it is not built
var hidden := {}                      # place index -> true: nobody there now (a player took the seat)
var gap := GAP_FRAMES                 # D-216 L frames between two bodies of this stage
var _look_in := 0.0


func add(place: Dictionary) -> int:
	places.append(place)
	people.append(null)
	return places.size() - 1


func person(i: int) -> CrowdPerson:
	return people[i] if i >= 0 and i < people.size() and people[i] and people[i].ready_now else null


func set_hidden(i: int, on: bool) -> void:
	if on:
		hidden[i] = true
		_free(i)
	else:
		hidden.erase(i)


# Somebody else sits there from now on.
func recast(i: int, id: Variant) -> void:
	if places[i].id == id:
		return
	places[i].id = id
	_free(i)


# Every frame. me: where the local player is; scale of nearness by `far` (a table's own limit).
func tick(me: Vector3, delta: float, beat := -1.0) -> void:
	_look_in -= delta
	var look := _look_in <= 0.0
	if look:
		_look_in = 0.35
	for i in places.size():
		var p := people[i]
		var d := me.distance_to(to_global(places[i].pos))
		if p:
			if look and d > float(places[i].near) + 5.0:
				_free(i)
			else:
				p.tick(delta, d, beat)
		elif d < float(places[i].near) and not hidden.has(i) and Engine.get_process_frames() >= _next_frame:
			_next_frame = Engine.get_process_frames() + gap
			_make(i)


# Model ids this stage will ask for: read and fitted in the background when the player comes near the building.
func warm() -> void:
	var ids := []
	for pl in places:
		var id := cast(pl.id)
		if not id.begins_with("look:") and not _warmed.has(id):
			_warmed[id] = true
			ids.append(id)
	if not ids.is_empty():
		CharacterAnimator.warm_clips(ids, true)


# The first id of a wish list whose body exists on this machine.
static func cast(want: Variant) -> String:
	var list: Array = want if want is Array else [want]
	for id: String in list:
		if id.begins_with("look:"):
			return id
		var def := CharacterAnimator.model_def(id)
		if not def.is_empty() and (not def.has("path") or ResourceLoader.exists(str(def.path))):
			return id
	return "survivor_matt"


# Everybody within `radius` of a global point turns to it, a share of them react.
static func shout(tree: SceneTree, at: Vector3, kind: String, radius: float, share := 0.7, but: Node = null) -> void:
	for n in tree.get_nodes_in_group("crowd"):
		var p := n as CrowdPerson
		if p == null or p == but or not p.ready_now or p.activity in ["guard", "serve", "deal", "count"]:
			continue
		var d := p.global_position.distance_to(at)
		if d < radius:
			p.watch(at, randf_range(1.8, 4.0))
			if randf() < share * (1.15 - d / radius):
				p.react(kind, randf_range(1.6, 3.2))


func _make(i: int) -> void:
	var pl := places[i]
	var p := CrowdPerson.new()
	p.add_to_group("crowd")
	add_child(p)
	p.position = pl.pos
	p.rotation.y = float(pl.yaw)
	for k: String in pl:
		if not k in PLAIN:
			p.set(k, pl[k])
	if pl.has("gaze"):
		p.gaze = to_global(pl.gaze)
	if pl.has("route"):
		p.route = pl.route
	people[i] = p
	var id := cast(pl.id)
	if id.begins_with("look:"):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id)
		var look := AppearanceRules.random_look(rng)
		look.hat = ""
		look.extra = ""
		look = AppearanceRules.sanitize(look)
		p.setup(AppearanceRules.model_of(look), str(pl.act), int(pl.seed), AppearanceRules.dress(look))
	else:
		p.setup(id, str(pl.act), int(pl.seed), PeopleLook.variant(id, int(pl.get("variant", 0))))  # D-216 L several looks of one body


func _free(i: int) -> void:
	if people[i]:
		people[i].queue_free()
		people[i] = null
