# CellTidy - D-224: after new houses went into a saved cell: nothing may stand in a new wall, porch or flight of steps. Props and loot on a
# deck are lifted onto it, those inside a wall go (with their collider and loot box); ivy that lost its wall and graffiti in the air go; the
# loose door panels of D-151 (door_ajar) go everywhere. Offline only. Depends on: nothing (needs a renderer: MultiMesh places, not --headless).
extends RefCounted

const FAR := 1.2   # m, ivy and wall art farther than this from every wall hang in the air

var root: Node3D
var moved := 0
var gone := 0

var _houses: Array = []    # [plan, middle, reach]
var _dropped: Array[Vector2] = []
var _lifted := {}          # Vector2i (cm / 10) -> how far up


func _init(cell: Node3D, plans: Array) -> void:
	root = cell
	for p: Dictionary in plans:
		var reach := 0.0
		for w: Dictionary in p.wings:
			reach = maxf(reach, (w.rect as Rect2).get_center().length() + (w.rect as Rect2).size.length() * 0.5)
		_houses.append([p, p.origin, reach + 4.0])


func run() -> void:
	for holder: String in ["Clutter", "Vegetation"]:
		var h := root.get_node_or_null(holder)
		if h == null:
			continue
		for c in h.get_children():
			if c is MultiMeshInstance3D and c.multimesh:
				_things(c, str(c.name))
	var solid := root.get_node_or_null("Clutter/Colliders")
	if solid:
		for c in solid.get_children():
			_follow(c as Node3D)
	var loot := root.get_node_or_null("LootSpots")
	if loot:
		for c in loot.get_children():
			if not c.has_meta("house"):
				_follow(c as Node3D)
	var phys := root.get_node_or_null("PhysSpots")
	if phys and phys.has_meta("spots"):
		var keep: Array = []
		for s: Array in phys.get_meta("spots"):
			var r := where(Vector2(s[1].x, s[1].z))
			if r[0] == "in":
				gone += 1
				continue
			if r[0] == "deck" and s[1].y < float(r[1]):
				s[1] = Vector3(s[1].x, float(r[1]) + 0.01, s[1].z)
			keep.append(s)
		phys.set_meta("spots", keep)
	var art := root.get_node_or_null("WallArt")
	if art:
		for d in art.get_children():
			if _off_wall(Vector2(d.position.x, d.position.z), 0.7):
				art.remove_child(d)
				d.free()
				gone += 1


# ["" free, "in" a wall or room, "deck" on a porch or steps, height of the deck]
func where(p: Vector2) -> Array:
	for h: Array in _houses:
		if p.distance_to(h[1]) > float(h[2]):
			continue
		var plan: Dictionary = h[0]
		var q := Vector2((p - plan.origin).dot(plan.right), (p - plan.origin).dot(plan.out))
		for w: Dictionary in plan.wings:
			if w.role != "porch" and (w.rect as Rect2).grow(0.05).has_point(q):
				return ["in", 0.0]
		for s: Rect2 in plan.solids:
			if s.has_point(q):
				return ["deck", float(plan.top) + float(plan.floor) - 0.02]
	return ["", 0.0]


# Is this map point farther than most from the walls of every house near it - though one is near?
func _off_wall(p: Vector2, most: float) -> bool:
	var near := false
	var best := INF
	for h: Array in _houses:
		if p.distance_to(h[1]) > float(h[2]) + 2.0:
			continue
		near = true
		var plan: Dictionary = h[0]
		var q := Vector2((p - plan.origin).dot(plan.right), (p - plan.origin).dot(plan.out))
		for w: Dictionary in plan.wings:
			if w.role == "porch":
				continue
			var r: Rect2 = w.rect
			var c := q.clamp(r.position, r.end)
			var d := c.distance_to(q) if not r.has_point(q) else minf(minf(q.x - r.position.x, r.end.x - q.x), minf(q.y - r.position.y, r.end.y - q.y))
			best = minf(best, d)
	return near and best > most


var top_y := 0.0   # the eave over the last point asked about


# Height of the wall ivy at this point can climb; -1 beside doors, garage doors and windows.
func _ivy_room(p: Vector2) -> float:
	var best := 0.3
	var room := -1.0
	for h: Array in _houses:
		if p.distance_to(h[1]) > float(h[2]):
			continue
		var plan: Dictionary = h[0]
		var q := Vector2((p - plan.origin).dot(plan.right), (p - plan.origin).dot(plan.out))
		for w: Dictionary in plan.walls:
			if not w.low:
				continue
			var rel := q - (w.a as Vector2)
			var t := rel.dot(w.right)
			var d := absf(rel.dot(w.out))
			if t < -0.1 or t > float(w.len) + 0.1 or d > best:
				continue
			best = d
			room = float(w.y1)
			top_y = float(plan.top) + float(w.y1)
			for o: Dictionary in w.holes:
				if absf(t - float(o.t)) < float(o.w) * 0.5 + (0.45 if o.kind in ["door", "back_door", "patio", "garage"] else 0.1):
					room = -1.0
	return room


func _things(mmi: MultiMeshInstance3D, name: String) -> void:
	var mm := mmi.multimesh
	var keep: Array[Transform3D] = []
	var from := PackedInt32Array()   # which instance each kept one was
	var changed := false
	var ivy := name.begins_with("ivy") or name.begins_with("vine")
	var hang := name.begins_with("hanging_sign")
	for i in mm.instance_count:
		var xf := mm.get_instance_transform(i)
		var at := mmi.transform * xf.origin
		var p := Vector2(at.x, at.z)
		if name.begins_with("door_ajar"):
			changed = true
			gone += 1
			continue
		if ivy:
			var top := _ivy_room(p) if not _off_wall(p, 0.25) else -1.0
			if top < 1.2:
				changed = true
				gone += 1
				continue
			var tall := mm.mesh.get_aabb().end.y * xf.basis.y.length()
			if at.y + tall > top_y + 0.05:   # it ends under the eave
				xf.basis = xf.basis.scaled_local(Vector3(1.0, clampf((top_y - at.y) / maxf(tall, 0.1), 0.3, 1.0), 1.0))
				changed = true
			keep.append(xf)
			from.append(i)
			continue
		if hang:
			keep.append(xf)
			from.append(i)
			continue
		var r := where(p)
		if r[0] == "in":
			changed = true
			gone += 1
			_dropped.append(p)
			continue
		if r[0] == "deck" and at.y < float(r[1]) - 0.03:
			if mm.mesh.get_aabb().size.y * xf.basis.get_scale().y > 2.2 or name.contains("grass") or name.contains("bush") or name.contains("weed") or name.contains("litter"):
				changed = true
				gone += 1
				_dropped.append(p)
				continue
			changed = true
			moved += 1
			_lifted[Vector2i((p * 10.0).round())] = float(r[1]) - at.y
			xf.origin += Vector3.UP * (float(r[1]) - at.y)
		keep.append(xf)
		from.append(i)
	if not changed:
		return
	if keep.is_empty():
		mmi.get_parent().remove_child(mmi)
		mmi.free()
		return
	var old := mm
	mm = mm.duplicate() as MultiMesh
	mm.instance_count = 0
	mm.instance_count = keep.size()
	for i in keep.size():
		mm.set_instance_transform(i, keep[i])
		if old.use_colors:
			mm.set_instance_color(i, old.get_instance_color(from[i]))
		if old.use_custom_data:
			mm.set_instance_custom_data(i, old.get_instance_custom_data(from[i]))
	mmi.multimesh = mm


# A collider or loot box goes, or goes up, with the thing it belongs to.
func _follow(c: Node3D) -> void:
	var p := Vector2(c.position.x, c.position.z)
	for g in _dropped:
		if p.distance_to(g) < 0.5:
			c.get_parent().remove_child(c)
			c.free()
			return
	var r := where(p)
	if r[0] == "in":
		c.get_parent().remove_child(c)
		c.free()
		gone += 1
		return
	var up: Variant = _lifted.get(Vector2i((p * 10.0).round()))
	if up != null:
		c.position.y += float(up)
