# OpenHouse - D-224: puts the houses you can walk into into a map cell, new or saved: node "OpenHouses" (scripts/world/house_rooms.gd) with their covers,
# loot boxes in LootSpots, a place for a zombie to be in some of them, and the walk map: porches cut out of it, and a way over the steps and through the
# rooms put in. Offline only. Used by build_cells.gd and house_swap.gd. Depends on: nav_cut.gd, walk_tiles.gd, house_rooms.gd (tool side), floor_plan.gd, LootContainer.
extends RefCounted

const NavCut := preload("res://tools/map_import/houses/nav_cut.gd")
const Rooms := preload("res://tools/map_import/houses/house_rooms.gd")
const Tiles := preload("res://tools/map_import/houses/walk_tiles.gd")
const RUNTIME := preload("res://scripts/world/house_rooms.gd")
const LOOT := preload("res://scripts/inventory/loot_container.gd")


# opens: cell.open_houses entries of house_maker.gd {plan, rooms (tool side), file, cover (Mesh)}; trim: material of the covers.
static func add(root: Node3D, opens: Array, trim: Material) -> void:
	var old := root.get_node_or_null("OpenHouses")
	if old:
		root.remove_child(old)
		old.free()
	for holder: String in ["LootSpots", "ZombieSpawns"]:
		var h := root.get_node_or_null(holder)
		if h:
			for c in h.get_children():
				if c.has_meta("house"):
					h.remove_child(c)
					c.free()
	if opens.is_empty():
		return
	var node := Node3D.new()
	node.name = "OpenHouses"
	node.set_script(RUNTIME)
	root.add_child(node)
	var list: Array = []
	for i in opens.size():
		var o: Dictionary = opens[i]
		var plan: Dictionary = o.plan
		var rooms: Rooms = o.rooms
		var at := space(plan)
		var cover := MeshInstance3D.new()
		cover.name = "Cover%d" % i
		cover.mesh = o.cover
		cover.material_override = trim
		cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(cover)
		var names := PackedStringArray()
		for k in rooms.loot.size():
			names.append(_loot(_holder(root, "LootSpots"), rooms.loot[k], at, "%s_%d" % [o.id, k]))
		var box := AABB()
		for w: Dictionary in plan.wings:
			if w.role == "porch":
				continue
			var q := Rooms.FloorPlan.flip(w.rect).grow(-0.05)
			var b := AABB(Vector3(q.position.x, 0.0, q.position.y), Vector3(q.size.x, float(w.eave) + 0.1, q.size.y))
			box = b if box.size == Vector3.ZERO else box.merge(b)
		list.append({"file": o.file, "at": at, "box": box, "loot": names, "rooms": rooms.boxes()})
		if rooms.rng.randf() < float(Rooms.data.zombie_share):
			var room: Dictionary = rooms.fp.rooms[rooms.rng.randi() % rooms.fp.rooms.size()]
			var free := _free_spot(rooms, room)
			if free != Vector3.INF:
				var m := Marker3D.new()
				m.name = "In%d" % i
				m.position = at * free
				m.set_meta("house", o.id)
				_holder(root, "ZombieSpawns").add_child(m)
	node.houses = list


# The house's room space (floor_plan.gd) in the world.
static func space(plan: Dictionary) -> Transform3D:
	return Transform3D(Basis(-Vector3(plan.right.x, 0, plan.right.y), Vector3.UP, Vector3(plan.out.x, 0, plan.out.y)), Vector3(plan.origin.x, plan.top, plan.origin.y))


static func _holder(root: Node3D, name: String) -> Node:
	var h := root.get_node_or_null(name)
	if h == null:
		h = Node3D.new()
		h.name = name
		root.add_child(h)
	return h


static func _loot(holder: Node, l: Dictionary, at: Transform3D, id: String) -> String:
	var body := StaticBody3D.new()
	body.name = "H_" + id
	body.collision_layer = 8   # hands find it; its solid part is in the cell's collider
	body.collision_mask = 0
	body.set_script(LOOT)
	body.set("container_id", "house_" + id)
	body.set("display_name", l.name)
	body.set("loot_table", l.table)
	body.set("size", l.size)
	body.set("kind", l.kind)
	body.set("streamed", true)
	body.set_meta("house", id)
	body.transform = at * Transform3D(Basis(Vector3.UP, l.yaw), l.at)
	var col := CollisionShape3D.new()
	col.name = "Collider"
	body.add_child(col)
	holder.add_child(body)
	return str(body.name)


static func _free_spot(rooms: Rooms, room: Dictionary) -> Vector3:
	var r: Rect2 = (room.rect as Rect2).grow(-0.5)
	if r.size.x < 0.1 or r.size.y < 0.1:
		return Vector3.INF
	var i := rooms.fp.rooms.find(room)
	for k in 20:
		var p := r.position + Vector2(rooms.rng.randf(), rooms.rng.randf()) * r.size
		if not rooms.fit.things.any(func(t: Dictionary) -> bool: return int(t.room) == i and float(t.h) > 0.3 and (t.area as Rect2).grow(0.35).has_point(p)):
			return Vector3(p.x, float(room.y) + 0.05, p.y)
	return Vector3.INF


# --- walk map --------------------------------------------------------------------------------

# solids: every new house's plan (cell.solids) with the porches and steps that stand in the way now. Returns how many open houses have a way in.
static func walk(root: Node3D, plans: Array, opens: Array) -> int:
	var region := root.get_node_or_null("Navigation") as NavigationRegion3D
	if region == null or region.navigation_mesh == null or region.navigation_mesh.get_polygon_count() == 0:
		return 0
	var nm := region.navigation_mesh.duplicate(true) as NavigationMesh
	var cut := NavCut.new(nm)
	for p: Dictionary in plans:
		if p.has("whole"):
			_round_the_house(cut, p)
		else:
			for s: Rect2 in p.get("solids", []):
				cut.cut(_outline(p, s.grow(0.38)))
	var ways := 0
	for o: Dictionary in opens:
		var at := space(o.plan)
		for e: Dictionary in o.plan.ways:   # front and back door
			if _way_in(cut, o, e, at):
				ways += 1
		for p: PackedVector3Array in Tiles.floors(o.rooms.fp, o.rooms.fit.things):
			var w := PackedVector3Array()
			for v in p:
				w.append(at * v)
			cut.add(w)
	cut.finish(nm)
	region.navigation_mesh = nm
	return ways


# The old houses filled the whole rectangle round their footprint (and were hollow, with pieces of walk map shut up in them and on their
# roofs). All that goes; the ground beside the new, smaller walls and porches is walkable.
static func _round_the_house(cut: NavCut, p: Dictionary) -> void:
	var all: Rect2 = (p.whole as Rect2).grow(0.62)
	for s: Rect2 in p.solids:
		all = all.merge(s.grow(0.4))
	var shut: Array[Rect2] = []
	for w: Dictionary in p.wings:
		shut.append((w.rect as Rect2).grow(0.45 if w.role != "porch" else 0.3))
	for s: Rect2 in p.solids:
		shut.append(s.grow(0.38))
	var free: Array[Rect2] = [all]
	var none: Array[Rect2] = []
	var tiles := Tiles._tiles(free, shut, none, none)
	var add: Array = []
	for q: Rect2 in tiles:
		if minf(q.size.x, q.size.y) < 0.29 or q.get_area() < 0.3:
			continue
		var poly := PackedVector3Array()
		for c: Vector2 in [q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]:
			var m: Vector2 = p.origin + p.right * c.x + p.out * c.y
			var y := float(p.top) + (float(p.ground_at.call(c)) if p.has("ground_at") else 0.0) + 0.1
			poly.append(Vector3(m.x, y, m.y))
		add.append(poly)
	cut.cut(_outline(p, all))
	for poly: PackedVector3Array in add:
		cut.add(poly)


static func _outline(plan: Dictionary, r: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		out.append(plan.origin + plan.right * q.x + plan.out * q.y)
	return out


# From the ground over the steps and the porch to the doorstep. e: {foot, right, out (house frame, Vector2), run, y, t_steps, t_door, depth, w}
static func _way_in(cut: NavCut, o: Dictionary, e: Dictionary, at: Transform3D) -> bool:
	var plan: Dictionary = o.plan
	var p := func(t: float, z: float, y: float) -> Vector3:
		var q: Vector2 = (e.a as Vector2) + (e.right as Vector2) * t + (e.out as Vector2) * z
		return Vector3(plan.origin.x + plan.right.x * q.x + plan.out.x * q.y, plan.top + y, plan.origin.y + plan.right.y * q.x + plan.out.y * q.y)
	var half := 0.4
	var ts := float(e.t_steps)
	var z0 := float(e.depth)
	var z1 := z0 + float(e.run) + 0.05
	var out := -1.0
	for k in 90:   # the nearest place in front of the steps where the old walk map begins
		var z := z1 + 0.1 * k
		var fine := true
		for t: float in [ts - half - 0.05, ts, ts + half + 0.05]:
			var q: Vector3 = p.call(t, z + 0.4, 0.0)
			var y := cut.height(Vector2(q.x, q.z), q.y)
			fine = fine and not is_nan(y) and absf(y - q.y) < 1.6
		if fine:
			out = z + 0.4
			break
	if out < 0.0:
		return false
	var a: Vector3 = p.call(ts - half, z1, 0.0)
	var b: Vector3 = p.call(ts + half, z1, 0.0)
	var c: Vector3 = p.call(ts + half, out, 0.0)
	var d: Vector3 = p.call(ts - half, out, 0.0)
	var yc := cut.height(Vector2(c.x, c.z), c.y)
	var yd := cut.height(Vector2(d.x, d.z), d.y)
	cut.cut(PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z), Vector2(d.x, d.z)]))
	c.y = yc
	d.y = yd
	a.y = yd
	b.y = yc
	cut.add(PackedVector3Array([a, b, c, d]))
	var e0: Vector3 = p.call(ts - half, z0, e.y)
	var e1: Vector3 = p.call(ts + half, z0, e.y)
	cut.add(PackedVector3Array([e0, e1, b, a]))
	var td := float(e.t_door)
	var g0: Vector3 = p.call(td - 0.2, 0.0, plan.floor)
	var g1: Vector3 = p.call(td + 0.2, 0.0, plan.floor)
	cut.add(PackedVector3Array([g0, g1, e1, e0]))
	return true
