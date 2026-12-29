# CellBuild - D-221: puts one loaded map cell into the world a few milliseconds per frame instead of all at once (1,500 nodes took 25-40 ms on adding).
# The scene is made in one go outside the tree, taken apart, and its branches are added again in order: ground first, then the big solid things, then the rest.
# Names and places in the tree end up exactly as in the file. Used by WorldStreamer. Depends on: nothing.
class_name CellBuild
extends RefCounted

const SPLIT_OVER := 24  # a branch with more children than this is added piece by piece
const TAKE_OVER := ["LootSpots", "Navigation"]
const FIRST := ["Terrain", "Buildings", "Street_", "Rail"]  # collision and what everybody sees first

var cell: Vector2i
var light := false
var root: Node3D
var finished := false
var taken_over := PackedStringArray()

var slowest := ""  # the piece that took longest in the last step, and its ms
var slowest_ms := 0.0

var _todo: Array = []  # [parent, node]
var _next := 0
var _solid := 0  # so many of them are the ground, the walls and the streets


# old: the version of the cell that is in the world now, if any; its TAKE_OVER branches will be moved over by the caller instead of made twice.
func _init(at: Vector2i, is_light: bool, scene: PackedScene, old: Node = null) -> void:
	cell = at
	light = is_light
	root = scene.instantiate() as Node3D
	var first: Array = []
	var rest: Array = []
	for n: Node in root.get_children():
		var early := FIRST.any(func(p: String) -> bool: return str(n.name).begins_with(p))
		var list := first if early else rest
		n.owner = null  # (else the engine writes a warning for every piece, which costs more than adding it)
		root.remove_child(n)
		if old and str(n.name) in TAKE_OVER and old.has_node(NodePath(n.name)):
			taken_over.append(str(n.name))
			n.free()
			continue
		list.append([root, n])
		if n.get_child_count() > SPLIT_OVER and not n is CollisionObject3D:
			for c: Node in n.get_children():
				c.owner = null
				n.remove_child(c)
				list.append([n, c])
	_todo = first + rest
	_solid = first.size()


# Adds pieces for about ms milliseconds (at least one); true when the cell is complete. each: called with every piece added.
func step(ms: float, each: Callable) -> bool:
	var t := Time.get_ticks_usec()
	var was := t
	slowest_ms = 0.0
	while _next < _todo.size():
		var item: Array = _todo[_next]
		_next += 1
		(item[0] as Node).add_child(item[1])
		each.call(item[1])
		var now := Time.get_ticks_usec()
		if (now - was) / 1000.0 > slowest_ms:
			slowest_ms = (now - was) / 1000.0
			slowest = str((item[1] as Node).name)
		was = now
		if now - t > ms * 1000.0:
			break
	finished = _next >= _todo.size()
	return finished


# D-227: only what one stands on, in one go; the rest comes with step() as usual. For a player who is there already.
func add_ground(each: Callable) -> void:
	while not has_ground():
		step(0.0, each)


func has_ground() -> bool:
	return _next >= _solid


# Not wanted any more: everything that is not in the tree yet goes; the root (with what is) is left to the caller.
func cancel() -> void:
	for i in range(_todo.size() - 1, _next - 1, -1):
		(_todo[i][1] as Node).free()
	_todo.clear()
	_next = 0
	finished = true
