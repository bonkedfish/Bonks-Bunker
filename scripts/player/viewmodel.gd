# Viewmodel — local player's first-person view (D-045): the player's survivor model in first-person mode ("Arms",
# a CharacterAnimator showing only arms + the selected weapon).
# Visual only. The old box Pistol/Bat stay hidden: Pistol/Muzzle still marks where tracers start.
# D-123: the arms hold the weapon with its GunPose animations - draw / holster on a switch, reload, kick, melee swing.
# D-199: the weapon is placed by this script (CharacterAnimator.fp_place): a gun at the hip low and to the right,
# pointing where the crosshair meets the world, and aimed down sights with its sight line on the screen centre at
# ads_eye_m in front of the eye (the camera zooms by feel.ads_zoom as before).
# D-213: on that pose ride the shot kick (D-122 feel.vm_kick), the lowered sprint pose (D-211) and the small life of
# HandMotion (breathing, sway, steps, landings) and HandFidget (idle); melee weapons and fists have their own hip pose
# and two swings each (the clip is stretched so its "hit" key lands on the weapon's windup). Reloads and swings hush
# the rest. Numbers: data/weapons/gun_feel.json fp_*, per-gun feel fp_hip / ads_eye_m / sight in weapons.json.
# With a golf disc out (D-117) the weapon is put away and DiscThrower drives the arms' throw pose (hide_weapon).
# D-146: the arms wear player_gear.json "fp" (sleeve cuffs, wrist wraps); the weapon in hand gets WeaponWear.
# Depends on: children Arms (CharacterAnimator), Pistol (with Muzzle) and Bat, HandMotion, HandFidget, GunPose, DataLoader.
extends Node3D

@onready var muzzle: Marker3D = $Pistol/Muzzle
@onready var arms: CharacterAnimator = $Arms

var motion := HandMotion.new()
var fidget := HandFidget.new()

var _rest_position: Vector3
var _armed := true
var _mesh := "Pistol"
var _weapon_id := ""
var _disc_out := false
var _kick_amt := 0.0            # 1 right after a shot, easing to 0
var _kick := Vector3.ZERO        # back, up (m), tilt (deg) of the last gun
var _ads := 0.0
var _ads_on := false
var _ads_speed := 14.0
var _kick_return := 14.0
var _t: Dictionary = {}
var _hip := Vector3(0.15, -0.14, -0.34)  # this gun's hip sight point (camera space)
var _eye := 0.2                          # this gun's sight distance aimed
var _converge := 15.0
var _melee: Dictionary = {}              # fp_melee entry of the melee weapon in hand
var _hip_basis := Basis.IDENTITY
var _run_basis := Basis.IDENTITY         # D-211 / D-213 sprint pose: turn and offset
var _run_off := Vector3.ZERO
var _arc_off := Vector3.ZERO             # D-213 raising the sights: the bow in the path
var _arc_rot := Vector3.ZERO
var _pose_due := false                   # a switch: _set_pose waits for the holster
var _posed_id := "-"
var _quiet := 0.0                        # 0..1 a reload or a swing hushes the small motion
var _swing_no := 0
var _fists_left := 0.0  # D-211 s the bare arms stay up for a punch
var _fists_up := DampedSpring.new()
var _punch_r: GunPose.Clip
var _punch_l: GunPose.Clip
var _punch_t := 1.0
var _punch_s := 0.5
var _guard: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]  # right / left fist: place, turn
var _s := GunPose.Sample.new()


func _ready() -> void:
	_rest_position = position
	_t = GunFeelRules.tuning()
	_ads_speed = float(_t.get("ads_speed", 14.0))
	_kick_return = float(_t.get("vm_kick_return", 14.0))
	_converge = float(_t.get("fp_converge_m", 15.0))
	_arc_off = GunPose._v3(_t.fp_motion.aim.arc_m)
	_arc_rot = GunPose._v3(_t.fp_motion.aim.arc_deg)
	var g: Dictionary = _t.fp_melee.fists
	_guard = [GunPose._v3(g.right[0]), GunPose._v3(g.right[1]), GunPose._v3(g.left[0]), GunPose._v3(g.left[1])]
	_set_class("")


func set_arms_model(id: String, dress := {}) -> void:
	var def := CharacterAnimator.model_def(id)
	if def.has("retarget_from"):  # D-213: a MakeHuman body shows its own arms (FpArms), sleeves and skin; no hair or wear
		var own := dress.duplicate()
		own.parts = []
		own.wear = []
		arms.set_model(id, true, own)
		return
	var cuffs := {"extra_gear": DataLoader.load_json("res://data/art/player_gear.json").get("fp", [])}  # D-146 sleeves, wraps
	arms.set_model(str(def.get("fp_model", id)), true, cuffs)  # base-body models use a survivor's arms + guns


# The weapon in hand (D-087): its kit mesh name ("" = empty hands) and whether it's a gun (gun idle / walk clips).
func show_weapon(mesh: String, armed: bool, weapon_id := "") -> void:
	_mesh = mesh
	_armed = armed
	_weapon_id = weapon_id
	arms.set_weapon("" if _disc_out else mesh, weapon_id)
	_pose_due = true
	if arms.gun_action_playing() != "holster":
		_set_pose()


# Where the weapon in hand rests and how it moves; on a switch only once the old one is down (D-213).
func _set_pose() -> void:
	_pose_due = false
	var weapon_id := _weapon_id
	if weapon_id != _posed_id:
		_posed_id = weapon_id
		_set_class(weapon_id)
	var feel: Dictionary = WeaponDB.get_weapon(weapon_id).get("feel", {}) if weapon_id != "" else {}  # D-199
	_eye = float(feel.get("ads_eye_m", _t.get("fp_ads_eye_m", 0.2)))
	var sg: Array = feel.get("sight", _t.get("fp_sight", [0.02, 0.006]))
	arms.fp_sight = Vector2(float(sg[0]), float(sg[1]))
	_melee = _t.fp_melee.get(weapon_id, {}) if not _armed else {}
	if _melee.has("rot_deg"):  # D-213: grip point and turn of a melee weapon at rest
		_hip = GunPose._v3(_melee.grip_m)
		_hip_basis = Basis.from_euler(GunPose._v3(_melee.rot_deg) * (PI / 180.0))
	else:
		_hip = GunPose._v3(feel.get("fp_hip", _t.get("fp_hip", [0.15, -0.14, -0.34])))
		_hip_basis = Basis.looking_at(Vector3(0.0, 0.0, -_converge) - _hip, Vector3.UP)


# D-213: the weapon's weight class sets how it lags and bobs and which idle fidgets and sprint pose it has.
func _set_class(weapon_id: String) -> void:
	var cls := str(_t.fp_motion.class_of.get(weapon_id, "long"))
	motion.setup(_t, cls)
	fidget.setup(_t, cls)
	var sp: Dictionary = _t.fp_sprint
	sp = sp.get(cls, sp)
	_run_basis = Basis.from_euler(Vector3(float(sp.pitch_deg), float(sp.yaw_deg), float(sp.roll_deg)) * (PI / 180.0))
	_run_off = GunPose._v3(sp.offset_m)


# A golf disc is out (D-117): no weapon in the hand, empty-hand clips; put away: the weapon comes back.
func hide_weapon(on: bool) -> void:
	_disc_out = on
	if not on:
		arms.stop_throw()
	arms.set_weapon("" if on else _mesh, _weapon_id)


# D-211: are the first-person arms on screen? Empty hands show your own body's arms instead, except mid-punch.
func shows_arms() -> bool:
	return visible and arms.visible and not _disc_out


func _process(delta: float) -> void:
	_fists_left = maxf(_fists_left - delta, 0.0)
	if _pose_due and arms.gun_action_playing() != "holster":
		_set_pose()
	arms.visible = _disc_out or _fists_left > 0.0 or _pose_due or not (_weapon_id in ["", "fists"])
	var was := _ads
	_ads = move_toward(_ads, 1.0 if _ads_on else 0.0, delta * _ads_speed * 0.25)
	if _ads == 1.0 and was < 1.0:  # the stock settles against the shoulder (the sights stay centred)
		motion.jolt(Vector3(0.0, 0.0, float(_t.fp_motion.aim.settle_mps)), Vector3(0.0, 0.0, float(_t.fp_motion.aim.settle_roll_dps)))
	var kr := exp(-_kick_return * delta)
	_kick_amt = maxf(_kick_amt * kr - (1.0 - kr) / _kick_return, 0.0)
	position = _rest_position
	if visible:
		_place(delta)
		arms.riding = owner != null and "riding" in owner and owner.riding  # on the Meepo: no walk/run bob (D-065)
		if arms.gun_parts:  # D-213 parts: the slide stays back on an empty magazine, the AR stock clears the eye
			arms.gun_parts.aim = _ads
			arms.gun_parts.empty = owner != null and "weapons" in owner and owner.weapons.net_mag <= 0
		arms.update(delta, false, false, 100.0, _armed and not _disc_out, false)


# D-199: the weapon's pose this frame in camera space (Arms sits on the camera while this node is at rest): hip pose
# blended to the sight line on the screen centre, plus the kick, the sprint pose and D-213's motion about the grip.
func _place(delta: float) -> void:
	var act := arms.gun_action_playing()
	var hush := act == "reload" or act.begins_with("fp_swing") or _punch_t < 1.0
	_quiet = move_toward(_quiet, 1.0 if hush else 0.0, delta * float(_t.fp_motion.quiet_per_s))
	var run := Input.is_action_pressed("sprint") and not _ads_on and _kick_amt < 0.05 and act == "" and _punch_t >= 1.0
	var body := owner as Node3D
	var a := _ads * _ads * (3.0 - 2.0 * _ads)
	motion.step(delta, get_parent() as Node3D, body, a, _quiet, run)
	fidget.step(delta, act == "" and not _ads_on and _kick_amt <= 0.0 and motion.speed < 0.3 and motion.turn.length() < 0.15
		and not Input.is_anything_pressed() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		and not (body != null and "cutscene" in body and body.cutscene))
	var arc := sin(a * PI)
	var kk := _kick_amt * lerpf(1.0, float(_t.get("fp_ads_kick_scale", 0.5)), a)
	var goff := arms.fp_grip_offset()  # grip seen from the sight point, in the weapon's axes
	var place := Transform3D(_hip_basis, _hip)
	if not _melee.is_empty():
		place.origin -= _hip_basis * goff
	place = place.interpolate_with(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -_eye)), a)
	place.origin += motion.pos + Vector3(0.0, _kick.y, _kick.x) * kk + _arc_off * arc
	var r := motion.rot + _arc_rot * arc + Vector3(_kick.z * kk, 0.0, 0.0)
	place = _turned(place, goff * (1.0 - a), Vector3.ZERO, r)  # held at the grip; aimed, about the sight line
	if fidget.playing():
		place = _turned(place, goff, fidget.off, fidget.rot)
	arms.fp_left = fidget.left
	var e := motion.sprint * (1.0 - a)  # D-211: lowered and canted in while running flat out
	if absf(e) > 0.0005:
		place.origin += _run_off * e
		place.basis = Basis.IDENTITY.slerp(_run_basis, e) * place.basis
	arms.fp_place = place
	arms.fp_place_on = (_mesh != "" or _pose_due) and not _disc_out
	_place_fists(delta, e)


# Moves (m) and turns (deg) `place` in its own axes about the point `pivot` of it.
static func _turned(place: Transform3D, pivot: Vector3, off: Vector3, deg: Vector3) -> Transform3D:
	var b := place.basis * Basis.from_euler(deg * (PI / 180.0))
	return Transform3D(b, place * (pivot + off) - b * pivot)


# D-213 bare fists: guard, jab / cross, down again; the arms put the hands there (fp_fist_r / fp_fist_l).
func _place_fists(delta: float, run: float) -> void:
	var on := _mesh == "" and not _disc_out and _fists_left > 0.0 and not _pose_due
	arms.fp_fists_on = on
	if not on:
		_fists_up.reset()
		return
	var g: Dictionary = _t.fp_melee.fists
	_punch_t = minf(_punch_t + delta / _punch_s, 1.0)
	var up := _fists_up.step(Vector3(1.0 if _fists_left > float(g.drop_s) else 0.0, 0, 0), float(g.raise_hz), 0.8, delta).x
	var low := Vector3(0.0, float(g.low_m) * (1.0 - up + run * 0.3), 0.0) + motion.pos
	arms.fp_fist_r = _fist(_guard[0], _guard[1], _punch_r, low)
	arms.fp_fist_l = _fist(_guard[2], _guard[3], _punch_l, low)


func _fist(at: Vector3, deg: Vector3, clip: GunPose.Clip, low: Vector3) -> Transform3D:
	_s.off = Vector3.ZERO
	_s.rot = Vector3.ZERO
	if clip != null and _punch_t < 1.0:
		GunPose.sample_into(clip, _punch_t, _s)
	return Transform3D(Basis.from_euler((deg + _s.rot + motion.rot) * (PI / 180.0)), at + _s.off + low)


# Where the held gun's sight line is (global), INF with none (tests, D-199).
func sight_point() -> Vector3:
	return arms.fp_sight_global()


# One shot (D-122): feel.vm_kick = [back m, up m, tilt deg]; _process eases it back.
func kick(feel: Dictionary) -> void:
	var k: Array = feel.get("vm_kick", [0.05, 0.012, 4.0])
	_kick = Vector3(float(k[0]), float(k[1]), float(k[2]))
	_kick_amt = 1.0
	arms.gun_kick()


# A reload started (D-123): the arms' reload clip over the weapon's reload time.
func reload(seconds: float) -> void:
	arms.gun_action("reload", seconds)


# D-219 a charging railgun shakes in the hands, more the fuller it is.
func tremble(share: float) -> void:
	var a := share * share * lerpf(1.0, 0.4, _ads)
	motion.jolt(Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * 0.012 * a, Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 1.6 * a)


# Where shots leave the gun in hand (the old Pistol/Muzzle marker when nothing is shown).
func muzzle_point() -> Vector3:
	var tip := arms.weapon_tip(-global_basis.z.normalized())
	return muzzle.global_position if tip == Vector3.INF else tip


# Aiming down sights (D-122; D-199 _place lines the sights up).
func set_aim(on: bool) -> void:
	_ads_on = on


# A melee swing whose blow lands `windup` seconds from now (D-213: two variants take turns).
func swing(windup: float) -> void:
	_swing_no += 1
	var second := _swing_no % 2 == 0
	if _mesh == "":
		var g: Dictionary = _t.fp_melee.fists
		_fists_left = windup + float(g.stay_s)
		var pair: Array = g.punches[1 if second else 0]
		_punch_r = GunPose.clip(str(pair[0]))
		_punch_l = GunPose.clip(str(pair[1]))
		_punch_s = _swing_seconds(str(pair[0]), windup)
		_punch_t = 0.0
		arms.one_shot("attack", windup + 0.4)
		return
	var kind := "fp_swing2" if second else "fp_swing"
	if arms.has_gun_action(kind):
		arms.gun_action(kind, _swing_seconds(str(GunPose.weapon(_weapon_id)[kind]), windup))
	else:
		arms.gun_action("swing")


# The clip's length that puts its "hit" (0..1) at `windup` seconds.
func _swing_seconds(clip_id: String, windup: float) -> float:
	return maxf(windup, 0.05) / float(GunPose.data().clips.get(clip_id, {}).get("hit", 0.3))


# D-213: the blow landed (CombatWorld's hit confirmation): the weapon jars back in the hands.
func hit_jolt() -> void:
	if _melee.is_empty():
		return
	motion.jolt(GunPose._v3(_melee.jolt_mps), GunPose._v3(_melee.jolt_dps))
