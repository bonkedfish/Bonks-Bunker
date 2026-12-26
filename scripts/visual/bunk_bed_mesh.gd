# BunkBedMesh — D-205 a realistic steel bunk bed built in code (the bunker's bunks were coloured boxes): square-tube
# posts and rails, spring decks, foot-end ladder rungs and an upper guard rail in one painted-metal surface; rounded
# mattresses, a wool blanket folded over each foot end and a pillow at each head in their own textured surfaces
# (world triplanar, so no UVs). One shared ArrayMesh. Numbers: data/art/bunk_bed.json. Depends on: DataLoader,
# SurfaceTextures (fabric materials).
class_name BunkBedMesh
extends RefCounted

const DATA_PATH := "res://data/art/bunk_bed.json"

static var _meshes: Dictionary = {}  # guard rail side (+1 / -1 on z) -> ArrayMesh


# The bunk with its upper guard rail on the +z side (side 1) or the -z side (-1).
static func mesh(side := 1) -> ArrayMesh:
	if not _meshes.has(side):
		_meshes[side] = _build(DataLoader.load_json(DATA_PATH), side)
	return _meshes[side]


static func _build(d: Dictionary, side: int) -> ArrayMesh:
	var L := float(d.length)
	var W := float(d.width)
	var H := float(d.height)
	var t := float(d.tube)
	var hx := L * 0.5 - t * 0.5
	var hz := W * 0.5 - t * 0.5
	var frame := _st()
	for x: float in [-hx, hx]:  # posts
		for z: float in [-hz, hz]:
			_box(frame, Vector3(x, H * 0.5, z), Vector3(t, H, t))
	var decks: Array = d.decks
	var springs := _st()
	for dy: float in decks:
		for z: float in [-hz, hz]:  # side rails (angle iron, a bit deeper)
			_box(frame, Vector3(0, dy, z), Vector3(L, t * 1.6, t))
		for x: float in [-hx, hx]:  # end rails
			_box(frame, Vector3(x, dy, 0), Vector3(t, t * 1.6, W))
		_box(springs, Vector3(0, dy + t * 0.55, 0), Vector3(L - t * 2.0, 0.012, W - t * 2.0))  # spring deck
		for i in 7:  # cross straps under the deck
			_box(frame, Vector3(-hx + L * (i + 0.5) / 7.0, dy + t * 0.2, 0), Vector3(0.025, 0.012, W - t))
	for x: float in [-hx, hx]:  # head / foot boards: top rail and a mid rail per end
		_box(frame, Vector3(x, H - t * 0.5, 0), Vector3(t, t, W))
		_box(frame, Vector3(x, float(decks[0]) + 0.3, 0), Vector3(t * 0.8, t * 0.8, W))
	for y: float in d.ladder_rungs:  # ladder rungs at the foot end
		_box(frame, Vector3(hx, y, 0), Vector3(t * 0.8, t * 0.8, W))
	var gr: Dictionary = d.guard_rail
	var gy := float(decks[1]) + float(gr.height)
	var gl := float(gr.length)
	_box(frame, Vector3(-hx + gl * 0.5, gy, hz * side), Vector3(gl, t * 0.8, t * 0.8))
	_box(frame, Vector3(-hx + gl, (float(decks[1]) + gy) * 0.5, hz * side), Vector3(t * 0.8, gy - float(decks[1]), t * 0.8))
	var mat_frame := StandardMaterial3D.new()
	var fc: Array = d.frame_color
	mat_frame.albedo_color = Color(fc[0], fc[1], fc[2])
	mat_frame.metallic = 0.45
	mat_frame.roughness = 0.55
	var mat_spring := StandardMaterial3D.new()
	var sc: Array = d.spring_color
	mat_spring.albedo_color = Color(sc[0], sc[1], sc[2])
	mat_spring.metallic = 0.6
	mat_spring.roughness = 0.45
	# soft goods
	var m: Dictionary = d.mattress
	var b: Dictionary = d.blanket
	var p: Dictionary = d.pillow
	var mats := _st()
	var blankets := _st()
	var pillows := _st()
	var mt := float(m.thick)
	var ins := float(m.inset)
	var ml := L - ins * 2.0
	var mw := W - ins * 2.0
	for dy: float in decks:
		var top := dy + t * 0.6 + mt
		_rounded(mats, Vector3(0, top - mt * 0.5, 0), Vector3(ml, mt, mw), float(m.round))
		var bl := ml * float(b.cover)  # the blanket over the foot part, its sides hanging down
		var bx := ml * 0.5 - bl * 0.5 + 0.01
		var bt := float(b.thick)
		var hang := float(b.hang)
		_box(blankets, Vector3(bx, top + bt * 0.5, 0), Vector3(bl, bt, mw + bt * 2.0 + 0.01))
		for z: float in [-1.0, 1.0]:
			_box(blankets, Vector3(bx, top - hang * 0.5 + bt * 0.5, z * (mw * 0.5 + bt * 0.5 + 0.005)), Vector3(bl, hang, bt))
		_box(blankets, Vector3(bx + bl * 0.5 + bt * 0.5, top - hang * 0.5 + bt * 0.5, 0), Vector3(bt, hang, mw + bt * 2.0 + 0.01))
		var ps: Array = p.size
		var psz := Vector3(ps[0], ps[1], ps[2])
		_rounded(pillows, Vector3(-ml * 0.5 + psz.x * 0.5 + 0.04, top + psz.y * 0.5 - 0.02, 0), psz, float(p.round))
	var out := ArrayMesh.new()
	for pair: Array in [[frame, mat_frame], [springs, mat_spring], [mats, _fabric(m)], [blankets, _fabric(b)], [pillows, _fabric(p)]]:
		var st: SurfaceTool = pair[0]
		st.generate_tangents()
		st.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, pair[1])
	return out


static func _fabric(e: Dictionary) -> Material:
	var tn: Array = e.tint
	var tm := SurfaceTextures.make({"texture": e.texture, "tile_m": e.tile_m, "gain": 1.0}, Color(tn[0], tn[1], tn[2]))
	if tm:
		return tm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(tn[0], tn[1], tn[2]) * 0.6
	return m


static func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _box(st: SurfaceTool, c: Vector3, s: Vector3) -> void:
	var bm := BoxMesh.new()
	bm.size = s
	st.append_from(bm, 0, Transform3D(Basis.IDENTITY, c))


# A box with rounded edges and corners (radius r): a subdivided box whose points are pulled onto the rounded shape.
static func _rounded(st: SurfaceTool, c: Vector3, s: Vector3, r: float) -> void:
	var bm := BoxMesh.new()
	bm.size = s
	bm.subdivide_width = 8
	bm.subdivide_height = 3
	bm.subdivide_depth = 6
	var arr := bm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var h := s * 0.5
	var inner := Vector3(maxf(h.x - r, 0.0), maxf(h.y - r, 0.0), maxf(h.z - r, 0.0))
	for i in v.size():
		var q := v[i].clamp(-inner, inner)
		var dir := v[i] - q
		if dir.length() > 0.0001:
			v[i] = q + dir.normalized() * r
			n[i] = dir.normalized()
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.append_from(am, 0, Transform3D(Basis.IDENTITY, c))
