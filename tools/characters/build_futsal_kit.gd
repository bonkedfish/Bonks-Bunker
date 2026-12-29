# BuildFutsalKit - D-226 football kits for the futsal court, made from our own MakeHuman bodies (CC0): shirt, shorts and socks are the body's own skin, moved
# outwards and let hang (a shirt falls from chest and shoulder blades, sleeves and trouser legs widen to a straight hem), with the body's own bone weights, so
# they follow every move and never let skin through; what lies under them is cut out of the body. Shoes come from the outfit exports.
# Writes assets/characters/futsal_kit/kit_<body>.scn (skeleton, body, shoes, cloth), used by FutsalFigure; the colours are kit_<team>_<number>.res,
# made here from the pictures tools/characters/paint_futsal_kit.py leaves in a folder (-- --paint=<folder>). UV: v 0..0.55 shirt (u round the body, 0.25 = front, 0.75 = back; sleeves in u 0..0.1), 0.55..0.8 shorts, 0.8..1 socks.
# Run: godot --headless --path . res://tools/characters/build_futsal_kit.tscn. Depends on: assets/characters/makehuman_parts.
extends Node

const DIR := "res://assets/characters/makehuman_parts/"
const OUT := "res://assets/characters/futsal_kit/kit_%s.scn"
const BODIES := {"male_avg": "outfit_casual_male_avg", "male_heavy": "outfit_casual_male_heavy", "female_avg": "outfit_shorts_female_avg", "female_heavy": "outfit_shorts_female_heavy"}
const RINGS := 60
const SECTORS := 48

var _rest := {}
var _names := PackedStringArray()


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--paint="):
			_paint(arg.trim_prefix("--paint="))
	for b: String in BODIES:
		_build(b)
	get_tree().quit()


func _paint(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".png"):
			var img := Image.load_from_file(dir.path_join(f))
			img.generate_mipmaps()
			img.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_SRGB)
			print(f, " ", ResourceSaver.save(ImageTexture.create_from_image(img), OUT.get_base_dir().path_join(f.get_basename() + ".res"), ResourceSaver.FLAG_COMPRESS))


func _build(b: String) -> void:
	# The skeleton and the shoes of the outfit export; the whole skin from the body export (the women's body files carry a man's skeleton: bound anew).
	var m: Node3D = load(DIR + "%s.fbx" % BODIES[b]).instantiate()
	var skel: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	_rest = {}
	for i in skel.get_bone_count():
		_rest[skel.get_bone_name(i)] = skel.get_bone_global_rest(i).origin
	for ap: Node in m.find_children("*", "AnimationPlayer", true, false):
		ap.get_parent().remove_child(ap)
		ap.free()
	var holder: Node = null
	var to_skel := NodePath()
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		holder = mi.get_parent()
		to_skel = mi.skeleton
		if not (str(mi.name).begins_with("shoes") or str(mi.name).begins_with("high-poly")):  # (its eyes)
			mi.get_parent().remove_child(mi)
			mi.free()
	var other: Node3D = load(DIR + "body_%s.fbx" % b).instantiate()
	var src: MeshInstance3D = null
	for mi: MeshInstance3D in other.find_children("*", "MeshInstance3D", true, false):
		if str(mi.name).begins_with("body_"):
			src = mi
	var skin := Skin.new()
	_names = PackedStringArray()
	for i in src.skin.get_bind_count():
		var bn := str(src.skin.get_bind_name(i))
		_names.append(bn)
		skin.add_named_bind(bn, skel.get_bone_global_rest(skel.find_bone(bn)).affine_inverse())
	var made := _cut(src.mesh)
	for part: Array in [[str(src.name), made[0]], ["kit_cloth", made[1]]]:
		var mi := MeshInstance3D.new()
		mi.name = part[0]
		mi.mesh = part[1]
		mi.skin = skin
		holder.add_child(mi)
		mi.skeleton = to_skel
	other.free()
	for n: Node in m.find_children("*", "", true, false):
		n.owner = m
	var ps := PackedScene.new()
	ps.pack(m)
	print("kit_%s: body %d -> %d tris, cloth %d tris, err %d" % [b, made[2], (made[0] as ArrayMesh).surface_get_array_index_len(0) / 3, (made[1] as ArrayMesh).surface_get_array_index_len(0) / 3,
		ResourceSaver.save(ps, OUT % b, ResourceSaver.FLAG_COMPRESS)])
	m.free()


# [body without what is covered, cloth, triangles before]
func _cut(src: Mesh) -> Array:
	var a := src.surface_get_arrays(0)
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / at.size()
	var n := at.size()
	var hip_y: float = _rest.thigh_l.y
	var hem := hip_y - 0.105
	var neck: Vector3 = _rest.neck_01
	# per vertex: how much of it is torso / arm / leg / shin, and how far along the limb
	var torso := PackedFloat32Array()
	var arm := PackedFloat32Array()
	var thigh := PackedFloat32Array()
	var calf := PackedFloat32Array()
	var foot := PackedFloat32Array()
	var side := PackedInt32Array()
	for x: Variant in [torso, arm, thigh, calf, foot]:
		x.resize(n)
	side.resize(n)
	for i in n:
		side[i] = 1 if at[i].x > 0.0 else -1
		for k in per:
			var w := ws[i * per + k]
			if w <= 0.0:
				continue
			var bn := _names[bones[i * per + k]]
			if bn.begins_with("spine") or bn.begins_with("clavicle") or bn == "pelvis" or bn == "Root":
				torso[i] += w
			elif bn.begins_with("upperarm"):
				arm[i] += w
			elif bn.begins_with("thigh"):
				thigh[i] += w
			elif bn.begins_with("calf"):
				calf[i] += w
			elif bn.begins_with("foot") or bn.begins_with("ball"):
				foot[i] += w
	# how wide the torso is, by height and direction; then let it hang
	var top := neck.y
	var wide := PackedFloat32Array()
	wide.resize(RINGS * SECTORS)
	var low := hem - 0.03
	for i in n:
		if torso[i] + thigh[i] < 0.6 or at[i].y < low or at[i].y > top:
			continue
		var r := Vector2(at[i].x, at[i].z - _axis_z(at[i].y))
		var ring := clampi(int((at[i].y - low) / (top - low) * RINGS), 0, RINGS - 1)
		var sec := int(fposmod(r.angle(), TAU) / TAU * SECTORS) % SECTORS
		wide[ring * SECTORS + sec] = maxf(wide[ring * SECTORS + sec], r.length())
	for pass_n in 3:  # holes
		for ring in RINGS:
			for sec in SECTORS:
				if wide[ring * SECTORS + sec] <= 0.0:
					wide[ring * SECTORS + sec] = maxf(wide[ring * SECTORS + (sec + 1) % SECTORS], wide[ring * SECTORS + (sec + SECTORS - 1) % SECTORS])
	var step := (top - low) / RINGS
	for ring in range(RINGS - 2, -1, -1):
		for sec in SECTORS:
			var above := wide[(ring + 1) * SECTORS + sec]
			var y := low + ring * step
			var fall := 0.16 if y < hip_y + 0.38 else 0.5   # below the ribs it hangs, above it follows the body
			wide[ring * SECTORS + sec] = maxf(wide[ring * SECTORS + sec], above - fall * step)
	for k in 5:  # soft
		var w2 := wide.duplicate()
		for ring in RINGS:
			for sec in SECTORS:
				var sum := 0.0
				for q: Array in [[0, 0], [0, 1], [0, SECTORS - 1], [1, 0], [-1, 0]]:
					sum += wide[clampi(ring + int(q[0]), 0, RINGS - 1) * SECTORS + (sec + int(q[1])) % SECTORS]
				w2[ring * SECTORS + sec] = maxf(sum / 5.0, wide[ring * SECTORS + sec] * 0.985)
		wide = w2
	# cloth: every vertex of the skin once per garment it belongs to
	var c_at := PackedVector3Array()
	var c_uv := PackedVector2Array()
	var c_of := PackedInt32Array()
	var c_idx := PackedInt32Array()
	var seen := {}
	var keep := PackedInt32Array()
	for t in idx.size() / 3:
		var v := [idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]]
		var covered := true
		for part in 3:  # 0 shirt, 1 shorts, 2 socks
			var got := []
			var inside := 0
			for i: int in v:
				got.append(_place(part, at[i], torso[i], arm[i], thigh[i], calf[i], foot[i], side[i], hem, neck, wide, low, top))
				inside += 1 if got[-1][0] == 2 else (-9 if got[-1][0] == 0 else 0)
			if inside <= 0:
				continue
			for k in 3:
				var id := Vector2i(part, v[k])
				if not seen.has(id):
					seen[id] = c_at.size()
					c_at.append(got[k][1])
					c_uv.append(got[k][2])
					c_of.append(v[k])
				c_idx.append(seen[id])
		for i: int in v:
			if not _hidden(at[i], torso[i], arm[i], thigh[i], calf[i], foot[i], side[i], hem, neck):
				covered = false
		if not covered:
			keep.append_array(PackedInt32Array(v))
	var ca := []
	ca.resize(Mesh.ARRAY_MAX)
	ca[Mesh.ARRAY_VERTEX] = c_at
	ca[Mesh.ARRAY_NORMAL] = _round_normals(c_at, c_idx)
	ca[Mesh.ARRAY_TEX_UV] = c_uv
	ca[Mesh.ARRAY_INDEX] = c_idx
	_skin_of(ca, c_of, bones, ws, per)
	var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0
	var cloth := ArrayMesh.new()
	cloth.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ca, [], {}, flags)
	var mat := StandardMaterial3D.new()
	mat.resource_name = "futsal_kit"
	mat.roughness = 0.9
	mat.metallic_specular = 0.25
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.surface_set_material(0, mat)
	# the body, only the vertices still used
	var to_new := {}
	var b_of := PackedInt32Array()
	var b_idx := PackedInt32Array()
	for i in keep:
		if not to_new.has(i):
			to_new[i] = b_of.size()
			b_of.append(i)
		b_idx.append(to_new[i])
	var ba := []
	ba.resize(Mesh.ARRAY_MAX)
	for ch: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV]:
		var from: Variant = a[ch]
		var into: Variant = from.duplicate()
		into.resize(b_of.size())
		for k in b_of.size():
			into[k] = from[b_of[k]]
		ba[ch] = into
	var tan: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	if not tan.is_empty():
		var tn := PackedFloat32Array()
		for i in b_of:
			for q in 4:
				tn.append(tan[i * 4 + q])
		ba[Mesh.ARRAY_TANGENT] = tn
	ba[Mesh.ARRAY_INDEX] = b_idx
	_skin_of(ba, b_of, bones, ws, per)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ba, [], {}, flags)
	out.surface_set_material(0, src.surface_get_material(0))
	return [out, cloth, idx.size() / 3]


func _skin_of(into: Array, of: PackedInt32Array, bones: PackedInt32Array, ws: PackedFloat32Array, per: int) -> void:
	var bb := PackedInt32Array()
	var bw := PackedFloat32Array()
	for i in of:
		for k in per:
			bb.append(bones[i * per + k])
			bw.append(ws[i * per + k])
	into[Mesh.ARRAY_BONES] = bb
	into[Mesh.ARRAY_WEIGHTS] = bw


# The same normal for all corners at one place (the seams of the body's own texture would show).
func _round_normals(at: PackedVector3Array, idx: PackedInt32Array) -> PackedVector3Array:
	var sum := {}
	for t in idx.size() / 3:
		var p0 := at[idx[t * 3]]
		var p1 := at[idx[t * 3 + 1]]
		var p2 := at[idx[t * 3 + 2]]
		var n := (p2 - p0).cross(p1 - p0)  # Godot's front faces wind clockwise
		for q: Vector3 in [p0, p1, p2]:
			var k := Vector3i((q * 5000.0).round())
			sum[k] = (sum.get(k, Vector3.ZERO) as Vector3) + n
	var out := PackedVector3Array()
	for q in at:
		out.append((sum.get(Vector3i((q * 5000.0).round()), Vector3.UP) as Vector3).normalized())
	return out


func _axis_z(y: float) -> float:
	var a: Vector3 = _rest.pelvis
	var b: Vector3 = _rest.neck_01
	return lerpf(a.z, b.z, clampf((y - a.y) / (b.y - a.y), 0.0, 1.0)) + 0.01


func _along(p: Vector3, a: Vector3, b: Vector3) -> Array:  # [share of the way a -> b, point on the axis]
	var ab := b - a
	var k := (p - a).dot(ab) / ab.length_squared()
	return [k, a + ab * k]


func _neck_line(p: Vector3, neck: Vector3) -> float:
	return neck.y - 0.03 - 0.5 * clampf(p.z - neck.z, -0.04, 0.12)


# Where this point of the skin goes as cloth: [0 = not this garment, 1 = just past its edge (pulled back onto it), 2 = inside; place; uv]
func _place(part: int, p: Vector3, torso: float, arm: float, thigh: float, calf: float, foot: float, side: int, hem: float, neck: Vector3, wide: PackedFloat32Array,
		low: float, top: float) -> Array:
	var sd := "_l" if side > 0 else "_r"
	match part:
		0:
			if arm > 0.5:
				var q := _along(p, _rest["upperarm" + sd], _rest["lowerarm" + sd])
				var k: float = q[0]
				if k > 0.74:
					return [0, p, Vector2.ZERO]
				var ax: Vector3 = q[1]
				var cut := 0.62
				if k > cut:
					ax = _rest["upperarm" + sd].lerp(_rest["lowerarm" + sd], cut)
				var off := p - (q[1] as Vector3)
				var grow := lerpf(0.012, 0.03, clampf(k / cut, 0.0, 1.0))
				# the outside of the shoulder keeps its shape; the sleeve stands off more toward its hem
				var out := ax + off + off.normalized() * grow
				return [1 if k > cut else 2, out, Vector2(clampf(k, 0.0, 1.0) * 0.1, 0.05 + 0.4 * fposmod(atan2(off.z, off.y), TAU) / TAU)]
			if torso + thigh + arm < 0.5 or foot + calf > 0.2:
				return [0, p, Vector2.ZERO]
			var line := _neck_line(p, neck)
			if p.y < hem - 0.07 or p.y > line + 0.025:
				return [0, p, Vector2.ZERO]
			var y := clampf(p.y, hem, line)
			var r := Vector2(p.x, p.z - _axis_z(p.y))
			var ang := fposmod(r.angle(), TAU)
			var ring := clampf((y - low) / (top - low) * RINGS - 0.5, 0.0, RINGS - 1.001)
			var sec := ang / TAU * SECTORS - 0.5
			var r0 := int(ring)
			var s0 := posmod(int(floorf(sec)), SECTORS)
			var s1 := (s0 + 1) % SECTORS
			var fs := sec - floorf(sec)
			var w0 := lerpf(wide[r0 * SECTORS + s0], wide[r0 * SECTORS + s1], fs)
			var w1 := lerpf(wide[(r0 + 1) * SECTORS + s0], wide[(r0 + 1) * SECTORS + s1], fs)
			var hang := lerpf(w0, w1, ring - r0)
			var free := 1.0 - smoothstep(neck.y - 0.24, neck.y - 0.14, y)  # round the shoulders it lies on the body
			var len_now := maxf(r.length(), 0.001)
			var want := lerpf(len_now + 0.009, maxf(hang, len_now) + 0.014, free) + 0.03 * clampf((neck.y - 0.35 - y) / 0.3, 0.0, 1.0)  # over the shorts
			# folds: shallow, more toward the hem
			want += sin(ang * 9.0 + y * 7.0) * 0.004 * free * clampf((neck.y - 0.2 - y) / 0.3, 0.0, 1.0)
			var o := r / len_now * want
			var up := 0.007 if free < 0.5 else 0.0
			var back := 0.25 + (ang / TAU - 0.25)  # +z = front = angle 90 deg -> u 0.25
			return [2 if p.y >= hem and p.y <= line else 1, Vector3(o.x, y + up, o.y + _axis_z(y)), Vector2(0.1 + 0.9 * fposmod(back, 1.0), 0.54 * (1.0 - (y - hem) / (top - hem)))]
		1:
			if thigh + torso < 0.6 or arm > 0.2 or p.y > hem + 0.13:
				return [0, p, Vector2.ZERO]
			var a: Vector3 = _rest["thigh" + sd]
			var b: Vector3 = _rest["calf" + sd]
			var q2 := _along(p, a, b)
			var k2: float = q2[0]
			if k2 > 0.7:
				return [0, p, Vector2.ZERO]
			var cut2 := 0.6
			var ax2: Vector3 = q2[1]
			var off2 := p - ax2
			if k2 > cut2:
				ax2 = a.lerp(b, cut2)
			var grow2 := lerpf(0.01, 0.042, clampf(k2 / cut2, 0.0, 1.0)) + sin(atan2(off2.z, off2.x) * 5.0 + k2 * 4.0) * 0.004 * clampf(k2 * 2.0, 0.0, 1.0)
			var flat := Vector3(off2.x, 0.0, off2.z).normalized()
			var o2 := ax2 + off2 + flat * grow2
			if o2.x * side < 0.004 and k2 > 0.02:
				o2.x = 0.004 * side
			return [1 if k2 > cut2 else 2, o2, Vector2(fposmod(atan2(off2.z, off2.x) / TAU, 1.0), 0.55 + 0.25 * clampf(0.12 + k2 * 1.35, 0.0, 1.0))]
		2:
			if calf + foot < 0.6:
				return [0, p, Vector2.ZERO]
			var a3: Vector3 = _rest["calf" + sd]
			var b3: Vector3 = _rest["foot" + sd]
			var q3 := _along(p, a3, b3)
			var k3: float = q3[0]
			if k3 < 0.1 or foot > 0.97:
				return [0, p, Vector2.ZERO]
			var ax3: Vector3 = q3[1]
			var off3 := p - ax3
			if k3 < 0.2:
				ax3 = a3.lerp(b3, 0.2)
			return [1 if k3 < 0.2 else 2, ax3 + off3 + off3.normalized() * (0.007 if k3 > 0.26 else 0.01), Vector2(fposmod(atan2(off3.z, off3.x) / TAU, 1.0), 0.8 + 0.2 * clampf(k3, 0.0, 1.0))]
	return [0, p, Vector2.ZERO]


# Skin nobody can see: under the cloth, with a margin at every hem, and the feet in the shoes.
func _hidden(p: Vector3, torso: float, arm: float, thigh: float, calf: float, foot: float, side: int, hem: float, neck: Vector3) -> bool:
	var sd := "_l" if side > 0 else "_r"
	if foot > 0.5:
		return true
	if calf > 0.5:
		return float(_along(p, _rest["calf" + sd], _rest["foot" + sd])[0]) > 0.27
	if arm > 0.5:
		return float(_along(p, _rest["upperarm" + sd], _rest["lowerarm" + sd])[0]) < 0.5
	if thigh > 0.5:
		return float(_along(p, _rest["thigh" + sd], _rest["calf" + sd])[0]) < 0.5
	return torso + arm + thigh > 0.6 and p.y < _neck_line(p, neck) - 0.03
