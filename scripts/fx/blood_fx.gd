# BloodFx — session 12-11 job 2a: blood on hit, presentation only (every peer makes its own from what it sees; the
# host decided the damage). Replaces the old flat red tint that spread over the whole body (zombie_skin "blood").
#   Wounds: pooled Decals that ride the bone nearest the hit (placed each frame from the bone pose), projecting only
#           onto bodies (render layer 12): a wet, glossy red wound with a dark crusted rim and flecks, turning darker
#           and rougher as it dries (dry_s), gone after life_s. At most per_zombie on one body (the oldest goes).
#   Spray:  pooled one-shot GPUParticles3D bursts of droplets flung along the shot (more for headshots and big hits),
#           falling under gravity; drips: a few slow drops falling off a fresh wound for drip_s.
#   Ground / wall: BloodDecals (D-139) splats under the body and on the wall the shot was heading for, bigger for
#           headshots and big hits.
# Hit points: CombatWorld tells every peer where each drawn shot / swing ended (note_shot / note_point); a zombie that
# loses health asks hit_on() for the latest end near it, so the wound sits where the shot landed. No shot near it
# (bursts, other damage): the chest, facing this peer's camera.
# Pools sized by quality tier, made once; _process only walks live entries and allocates nothing. Created on first use
# (BloodFx.of) under the current scene. Numbers: data/art/zombie_look.json "hit_wounds" / "spray" / "drips".
# Depends on: ZombieLook (tuning), BloodDecals, Graphics (tier).
class_name BloodFx
extends Node3D

const BODY_LAYER := 2048  # render layer 12: CharacterAnimator bodies (D-173)
const NOTES := 16

static var _tex := {}  # "albedo" / "wet" / "dry" / "normal" -> Texture2D

var _t: Dictionary
var _clock := 0.0
var _rng := RandomNumberGenerator.new()
# wounds
var _decals: Array[Decal] = []
var _w_skel: Array[Skeleton3D] = []
var _w_bone := PackedInt32Array()
var _w_local: Array[Transform3D] = []
var _w_born := PackedFloat64Array()  # -1 = free
var _w_owner: Array[Node] = []
var _w_dry := PackedByteArray()
var _live := 0
# spray + drips
var _spray: Array[GPUParticles3D] = []
var _spray_i := 0
var _drips: Array[GPUParticles3D] = []
var _d_wound := PackedInt32Array()  # drip emitter -> wound index (-1 free)
var _d_until := PackedFloat64Array()
# shot ends every peer saw: [point, dir, time]
var _n_at := PackedVector3Array()
var _n_dir := PackedVector3Array()
var _n_t := PackedFloat64Array()
var _n_i := 0
var _n_kind: Array[String] = []  # D-214 F: "shot" / "pellets" / "melee"


static func of(tree: SceneTree) -> BloodFx:
	var bf := tree.get_first_node_in_group("blood_fx") as BloodFx
	if bf == null and tree.current_scene:
		bf = BloodFx.new()
		bf.name = "BloodFx"
		tree.current_scene.add_child(bf)
	return bf


func _ready() -> void:
	add_to_group("blood_fx")
	_rng.randomize()
	var all := ZombieLook.data()
	_t = {"wounds": all.get("hit_wounds", {}), "spray": all.get("spray", {}), "drips": all.get("drips", {})}
	if _tex.is_empty():
		_make_textures()
	var tier := str(Graphics.tier)
	var wt: Dictionary = _t.wounds
	for i in int(wt.get("pool_by_tier", {}).get(tier, 24)):
		var d := Decal.new()
		d.texture_albedo = _tex.albedo
		d.texture_orm = _tex.wet
		d.texture_normal = _tex.normal
		d.cull_mask = BODY_LAYER
		d.normal_fade = 0.35
		d.upper_fade = 0.15
		d.lower_fade = 0.15
		d.distance_fade_enabled = true
		d.distance_fade_begin = float(wt.get("draw_m", 30.0))
		d.distance_fade_length = 5.0
		d.visible = false
		add_child(d)
		_decals.append(d)
		_w_skel.append(null)
		_w_bone.append(-1)
		_w_local.append(Transform3D.IDENTITY)
		_w_born.append(-1.0)
		_w_owner.append(null)
		_w_dry.append(0)
	for i in int(_t.spray.get("pool_by_tier", {}).get(tier, 6)):
		_spray.append(_emitter(int(_t.spray.get("amount", 40)), float(_t.spray.get("life_s", 0.8)), true, _t.spray))
	for i in int(_t.drips.get("pool_by_tier", {}).get(tier, 4)):
		var p := _emitter(int(_t.drips.get("amount", 6)), float(_t.drips.get("life_s", 1.2)), false, _t.drips)
		_drips.append(p)
		_d_wound.append(-1)
		_d_until.append(0.0)
	_n_at.resize(NOTES)
	_n_dir.resize(NOTES)
	_n_t.resize(NOTES)
	_n_t.fill(-100.0)
	_n_kind.resize(NOTES)


# Every peer: a drawn shot / pellet / thrown hit ended at `to` (CombatWorld).
func note_shot(from: Vector3, to: Vector3, kind := "shot") -> void:
	_n_kind[_n_i] = kind
	_n_at[_n_i] = to
	_n_dir[_n_i] = (to - from).normalized() if to.distance_squared_to(from) > 1e-6 else Vector3.ZERO
	_n_t[_n_i] = _clock
	_n_i = (_n_i + 1) % NOTES


# A swing / ping that landed at `at` (direction: from this peer's camera).
func note_point(at: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	note_shot(cam.global_position if cam else at + Vector3.BACK, at, "melee")


# The latest noted end within `reach` of the segment feet .. feet + up * height in the last `window_s`: [point, dir, kind],
# or [] when none.
func hit_on(feet: Vector3, height: float, reach: float, window_s := 0.6) -> Array:
	var best := -1
	for k in NOTES:
		if _clock - _n_t[k] > window_s:
			continue
		var p := _n_at[k]
		var y := clampf(p.y - feet.y, 0.0, height)
		if p.distance_to(feet + Vector3.UP * y) <= reach and (best < 0 or _n_t[k] > _n_t[best]):
			best = k
	if best < 0:
		return []
	var when := _n_t[best]
	_n_t[best] = -100.0  # one note per hit
	for k in NOTES:  # D-214 F: the other pellets of that shell in this body are the same hit
		if _n_kind[best] == "pellets" and _n_t[k] == when and _n_at[k].distance_to(_n_at[best]) < height:
			_n_t[k] = -100.0
	return [_n_at[best], _n_dir[best], _n_kind[best]]


# A hit on a body: wound at `at` (shot travelling along `dir`) on the bone of `skel` nearest it, a droplet burst, a
# drip, and ground / wall splats. `heavy` 0..1 = share of max health the hit took; `head` = headshot.
func hit(owner_node: Node, skel: Skeleton3D, at: Vector3, dir: Vector3, heavy: float, head: bool, feet: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(at) > float(_t.spray.get("draw_m", 45.0)) + 20.0:
		return  # too far to see any of it
	if dir == Vector3.ZERO:
		dir = (at - cam.global_position).normalized() if cam else Vector3.FORWARD
	var mult := (float(_t.spray.get("headshot_mult", 2.0)) if head else 1.0) * (1.0 + heavy * float(_t.spray.get("heavy_mult", 2.0)))
	var wi := _wound(owner_node, skel, at, dir, head, heavy)
	_burst(at, dir, mult)
	if wi >= 0:
		_drip(wi)
	var bd := BloodDecals.of(get_tree())
	if bd == null:
		return
	var dt: Dictionary = ZombieLook.data().decals
	var size := _rng.randf_range(float(dt.hit_size_m[0]), float(dt.hit_size_m[1])) * minf(mult, 2.5) ** 0.5
	var q := PhysicsRayQueryParameters3D.create(at, at + dir * float(dt.wall_reach_m), 1)
	var w := get_world_3d().direct_space_state.intersect_ray(q)  # the spatter the shot carries past the body
	if not w.is_empty() and _rng.randf() < float(dt.wall_chance) * minf(mult, 2.0):
		bd.splat(w.position, w.normal, size * 1.2)
	if _rng.randf() < float(dt.ground_chance) * minf(mult, 1.5):
		var g := feet + Vector3(dir.x, 0.0, dir.z).normalized() * _rng.randf_range(0.2, 0.9) * minf(mult, 2.0)
		bd.splat(g + Vector3.UP * 0.05, Vector3.UP, size)


# D-214 F: a dead zombie's body became a corpse (Corpses): its wounds stay on that body.
func move_to(from: Node, to: Node) -> void:
	for i in _decals.size():
		if _w_born[i] >= 0.0 and _w_owner[i] == from:
			_w_owner[i] = to


# The body's wounds go (pooled body reused / freed).
func clear_for(owner_node: Node) -> void:
	for i in _decals.size():
		if _w_born[i] >= 0.0 and _w_owner[i] == owner_node:
			_free_wound(i)


func live_wounds(owner_node: Node = null) -> int:
	var n := 0
	for i in _decals.size():
		if _w_born[i] >= 0.0 and (owner_node == null or _w_owner[i] == owner_node):
			n += 1
	return n


func live_sprays() -> int:
	var n := 0
	for p in _spray:
		if p.emitting:
			n += 1
	return n


func _wound(owner_node: Node, skel: Skeleton3D, at: Vector3, dir: Vector3, head: bool, heavy: float) -> int:
	if skel == null or _decals.is_empty():
		return -1
	var to_skel := skel.global_transform.affine_inverse()
	var lp := to_skel * at
	var ld := (to_skel.basis * dir).normalized()
	var bone := -1
	var bd := INF
	var centre := lp
	for b in skel.get_bone_count():  # the bone whose segment (to its first child) passes nearest the shot line
		var o := skel.get_bone_global_pose(b).origin
		var kids := skel.get_bone_children(b)
		var e := skel.get_bone_global_pose(kids[0]).origin if kids.size() > 0 else o
		var ab := e - o
		var best_q := lp
		var best_d := INF
		for k in 5:  # walk the segment; the point on the shot line (from the hit end in to 40 cm past it) nearest it
			var q := o + ab * (float(k) / 4.0)
			var s := clampf((q - lp).dot(ld), -0.1, 0.4)
			var d := (lp + ld * s).distance_to(q)
			if d < best_d:
				best_d = d
				best_q = lp + ld * s
		if best_d < bd:
			bd = best_d
			bone = b
			centre = best_q
	if bone < 0:
		return -1
	at = skel.global_transform * centre  # the decal sits inside the limb and projects out through both sides
	var mine := 0
	var oldest_mine := -1
	var free := -1
	var oldest := -1
	for i in _decals.size():
		if _w_born[i] < 0.0:
			if free < 0:
				free = i
			continue
		if oldest < 0 or _w_born[i] < _w_born[oldest]:
			oldest = i
		if _w_owner[i] == owner_node:
			mine += 1
			if oldest_mine < 0 or _w_born[i] < _w_born[oldest_mine]:
				oldest_mine = i
	var wt: Dictionary = _t.wounds
	var i := oldest_mine if mine >= int(wt.get("per_zombie", 4)) else (free if free >= 0 else oldest)
	if _w_born[i] >= 0.0:
		_free_wound(i)
	var up := -dir  # the decal projects down its -Y: point +Y back out of the body toward the shooter (normal_fade
	# keeps it off surfaces facing away)
	var side := up.cross(Vector3.UP if absf(up.y) < 0.9 else Vector3.FORWARD).normalized()
	var bas := Basis(side, up, side.cross(up)).rotated(up, _rng.randf() * TAU)
	var bone_g := skel.global_transform * skel.get_bone_global_pose(bone)
	_w_local[i] = bone_g.affine_inverse() * Transform3D(bas, at)
	_w_skel[i] = skel
	_w_bone[i] = bone
	_w_owner[i] = owner_node
	_w_born[i] = _clock
	_w_dry[i] = 0
	var sz := _rng.randf_range(float(wt.size_m[0]), float(wt.size_m[1])) * (float(wt.get("head_size_mult", 0.8)) if head else 1.0) * (1.0 + heavy)
	var dec := _decals[i]
	dec.size = Vector3(sz, float(wt.get("depth_m", 0.22)), sz)
	dec.texture_orm = _tex.wet
	dec.modulate = Color(1, 1, 1, 1)
	dec.global_transform = bone_g * _w_local[i]
	dec.visible = true
	_live += 1
	return i


func _free_wound(i: int) -> void:
	_decals[i].visible = false
	_w_born[i] = -1.0
	_w_skel[i] = null
	_w_owner[i] = null
	_live -= 1
	for k in _drips.size():
		if _d_wound[k] == i:
			_d_wound[k] = -1
			_drips[k].emitting = false


func _burst(at: Vector3, dir: Vector3, mult: float) -> void:
	if _spray.is_empty():
		return
	var p := _spray[_spray_i]
	_spray_i = (_spray_i + 1) % _spray.size()
	var st: Dictionary = _t.spray
	p.global_transform = Transform3D(Basis.looking_at(dir if absf(dir.y) < 0.99 else dir + Vector3(0.01, 0, 0)), at)
	p.amount_ratio = clampf(float(st.get("base_ratio", 0.35)) * mult, 0.1, 1.0)
	p.restart()


func _drip(wi: int) -> void:
	for k in _drips.size():
		if _d_wound[k] < 0 or _clock > _d_until[k]:
			_d_wound[k] = wi
			_d_until[k] = _clock + float(_t.drips.get("drip_s", 3.0))
			_drips[k].emitting = true
			return


func _process(delta: float) -> void:
	_clock += delta
	if _live == 0:
		return
	var wt: Dictionary = _t.wounds
	var dry := float(wt.get("dry_s", 20.0))
	var life := float(wt.get("life_s", 120.0))
	for i in _decals.size():
		if _w_born[i] < 0.0:
			continue
		var sk := _w_skel[i]
		if not is_instance_valid(sk) or not sk.is_inside_tree() or _clock - _w_born[i] > life:
			_free_wound(i)
			continue
		var d := _decals[i]
		d.global_transform = sk.global_transform * sk.get_bone_global_pose(_w_bone[i]) * _w_local[i]
		var age := _clock - _w_born[i]
		var dk := clampf(age / dry, 0.0, 1.0)  # wet red -> dark crusted brown
		d.modulate = Color(1.0 - 0.45 * dk, 1.0 - 0.55 * dk, 1.0 - 0.55 * dk, 1.0 - clampf((age - life + 10.0) / 10.0, 0.0, 1.0))
		if dk >= 1.0 and _w_dry[i] == 0:
			_w_dry[i] = 1
			d.texture_orm = _tex.dry
	for j in _drips.size():
		var wi := _d_wound[j]
		if wi < 0:
			continue
		if _clock > _d_until[j] or _w_born[wi] < 0.0:
			_drips[j].emitting = false
			_d_wound[j] = -1
			continue
		_drips[j].global_position = _decals[wi].global_position


func _emitter(amount: int, life: float, one_shot: bool, s: Dictionary) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = one_shot
	p.explosiveness = 0.95 if one_shot else 0.0
	p.emitting = false
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	var sp: Array = s.get("speed", [1.5, 4.5])
	pm.direction = Vector3(0, 0, -1)
	pm.spread = float(s.get("spread_deg", 25.0))
	pm.initial_velocity_min = float(sp[0])
	pm.initial_velocity_max = float(sp[1])
	pm.gravity = Vector3(0, -9.8, 0)
	var sz: Array = s.get("size_m", [0.012, 0.03])
	pm.scale_min = float(sz[0])
	pm.scale_max = float(sz[1])
	if not one_shot:
		pm.direction = Vector3(0, -1, 0)
		pm.spread = 8.0
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.03
	p.process_material = pm
	var q := QuadMesh.new()  # a round glossy drop (stretched along its fall by the billboard's velocity align)
	q.size = Vector2(1, 1.6)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex.drop
	m.albedo_color = Color(s.get("color", [0.32, 0.015, 0.01])[0], s.get("color", [0.32, 0.015, 0.01])[1], s.get("color", [0.32, 0.015, 0.01])[2])
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.roughness = 0.15
	m.metallic_specular = 0.7
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	q.material = m
	p.draw_pass_1 = q
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	add_child(p)
	return p


# Generated once (no downloads): the wound (wet core, darker crusted rim, flecks), its ORM wet / dry (roughness in
# G), a bumpy normal map, and a round drop for the particles.
func _make_textures() -> void:
	var px := 64
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.09
	var alb := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var wet := Image.create(px, px, false, Image.FORMAT_RGB8)
	var dry := Image.create(px, px, false, Image.FORMAT_RGB8)
	var hgt := PackedFloat32Array()
	hgt.resize(px * px)
	var flecks: Array[Vector3] = []
	for k in 9:
		var a := float(k) * 2.39
		var r := px * (0.3 + 0.1 * sin(a * 2.7))
		flecks.append(Vector3(px * 0.5 + cos(a) * r, px * 0.5 + sin(a) * r, px * (0.025 + 0.02 * absf(sin(a * 4.0)))))
	for y in px:
		for x in px:
			var d := Vector2(x - px * 0.5, y - px * 0.5).length() / (px * 0.5) + noise.get_noise_2d(x, y) * 0.22
			var core := 1.0 - smoothstep(0.18, 0.3, d)       # the hole: near black-red
			var blood := 1.0 - smoothstep(0.42, 0.55, d)     # wet blood round it
			var rim := smoothstep(0.32, 0.48, d) * blood     # darker crusted edge
			var f := 0.0
			for fl in flecks:
				f = maxf(f, 1.0 - smoothstep(fl.z * 0.6, fl.z, Vector2(x - fl.x, y - fl.y).length()))
			var a := maxf(blood, f)
			var c := Color(0.36, 0.02, 0.015).lerp(Color(0.14, 0.01, 0.008), rim * 0.8).lerp(Color(0.05, 0.0, 0.0), core)
			alb.set_pixel(x, y, Color(c.r, c.g, c.b, a))
			wet.set_pixel(x, y, Color(1.0, 0.12 + rim * 0.25, 0.0))
			dry.set_pixel(x, y, Color(1.0, 0.55 + rim * 0.2, 0.0))
			hgt[y * px + x] = blood * 0.6 + rim * 0.5 - core * 0.8 + f * 0.4
	var nrm := Image.create(px, px, false, Image.FORMAT_RGB8)
	for y in px:
		for x in px:
			var dx := hgt[y * px + mini(x + 1, px - 1)] - hgt[y * px + maxi(x - 1, 0)]
			var dy := hgt[mini(y + 1, px - 1) * px + x] - hgt[maxi(y - 1, 0) * px + x]
			var n := Vector3(-dx * 2.0, -dy * 2.0, 1.0).normalized()
			nrm.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	var drop := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x - 7.5, y - 7.5).length() / 7.5
			drop.set_pixel(x, y, Color(1, 1, 1, 1.0 - smoothstep(0.7, 1.0, d)))
	for img: Image in [alb, wet, dry, nrm, drop]:
		img.generate_mipmaps()
	_tex.albedo = ImageTexture.create_from_image(alb)
	_tex.wet = ImageTexture.create_from_image(wet)
	_tex.dry = ImageTexture.create_from_image(dry)
	_tex.normal = ImageTexture.create_from_image(nrm)
	_tex.drop = ImageTexture.create_from_image(drop)
