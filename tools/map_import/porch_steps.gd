# PorchSteps - D-214: the front steps of the generated houses (HouseDetails._door: two 17 cm boxes in front of the door or
# the porch deck) are solid, but nobody can step up 17 cm. apply() lays a collider ramp over the noses of the steps, from
# the landing down to the ground or path in front of them, however far down that is. What is drawn stays as it is.
# Used by build_cells.gd (new cells) and solidify_cells.gd (cells that exist already), after solid_ground.gd.
# Offline only. Depends on: ground_tris.gd, the box order and sizes of house_details.gd, data/art/building_looks.json.
extends RefCounted

const GroundTris := preload("res://tools/map_import/ground_tris.gd")
const VERSION := 1
const META := "porch_steps"
const BOX := 30          # vertices of one HouseDetails._box: front, top, bottom, right, left, 6 each
const STEP_W := 1.5      # m, HouseDetails._door
const MOST := 2.5        # m, the longest ramp


# Walkable boxes of the cell's houses, from the drawn trim: {step: [...], deck: [...]} of {c: middle of the top,
# out: away from the house, right, w, d: size in metres, tris: the drawn top}.
static func boxes(cell: Node) -> Dictionary:
	var res := {"step": [], "deck": []}
	var trim := cell.get_node_or_null("Buildings/Trim") as MeshInstance3D
	if trim == null or trim.mesh == null:
		return res
	var det: Dictionary = DataLoader.load_json("res://data/art/building_looks.json").details
	var size := {"step": Vector2(STEP_W, float(det.door.step_d_m)), "deck": Vector2(float(det.porch.w_m), float(det.porch.d_m))}
	var v := GroundTris._corners(trim.mesh)
	var i := 0
	while i + BOX <= v.size():
		var kind := ""
		var t := i + 6  # top: back left, back right, front right, back left, front right, front left
		if v[t].is_equal_approx(v[t + 3]) and v[t + 2].is_equal_approx(v[t + 4]) and absf(v[t].y - v[t + 2].y) < 0.001 \
				and v[t + 2].is_equal_approx(v[i + 2]):
			var has := Vector2(v[t].distance_to(v[t + 1]), v[t + 1].distance_to(v[t + 2]))
			for k: String in size:
				if has.distance_to(size[k]) < 0.01:
					kind = k
		if kind == "":
			i += 3  # planks, digits and rafters in between: find the next box
			continue
		res[kind].append({"c": (v[t] + v[t + 2]) * 0.5, "out": (v[t + 2] - v[t + 1]).normalized(),
			"right": (v[t + 1] - v[t]).normalized(), "w": size[kind].x, "d": size[kind].y,
			"tris": PackedVector3Array([v[t], v[t + 1], v[t + 2], v[t], v[t + 2], v[t + 5]])})
		i += BOX
	return res


# How many stairs got a ramp; -1 when the cell was done before. around: GroundTris.paving() of the cells next to it.
static func apply(cell: Node3D, around: Array) -> int:
	if cell.has_meta(META):
		return -1
	cell.set_meta(META, VERSION)
	var body := cell.get_node_or_null("Buildings") as StaticBody3D
	var steps: Array = boxes(cell).step
	if body == null or steps.is_empty():
		return 0
	var look := GroundTris.new()
	look.add(GroundTris.terrain(cell), "terrain")
	for p: Dictionary in [GroundTris.paving(cell)] + around:
		for kind: String in p:
			look.add(p[kind], kind)
	var faces := PackedVector3Array()
	var count := 0
	for i in range(0, steps.size() - 1, 2):  # pairs: the landing, then the step below it
		var a: Dictionary = steps[i]
		var b: Dictionary = steps[i + 1]
		var out: Vector3 = a.out
		var fall: float = (a.c.y - b.c.y) / float(a.d)
		if fall <= 0.0 or absf((b.c - a.c).dot(out) - float(a.d)) > 0.02:
			continue  # not two steps of one stair
		var nose: Vector3 = a.c + out * float(a.d) * 0.5
		if look.top(nose.x + out.x * 0.05, nose.z + out.z * 0.05)[0] > nose.y - 0.02:
			continue  # the ground reaches the landing
		var side: Vector3 = a.right * float(a.w) * 0.5
		var feet: Array[Vector3] = []
		for s: Vector3 in [-side, side]:  # each edge goes on down the line of the noses until it is in the ground
			var run := 0.1
			while run < MOST:
				var p := nose + s + out * run
				if look.top(p.x, p.z)[0] >= nose.y - run * fall:
					break
				run += 0.05
			feet.append(nose + s + out * run + Vector3.DOWN * run * fall)
		var l := nose - side
		var r := nose + side
		var down := Vector3.DOWN * 0.6
		faces.append_array([l, r, feet[1], l, feet[1], feet[0],  # the ramp, and its two sides down into the ground
			l, feet[0], l + down, r, r + down, feet[1]])
		count += 1
	if count > 0:
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		var c := CollisionShape3D.new()
		c.name = "StepRamps"
		c.shape = shape
		body.add_child(c)
	return count
