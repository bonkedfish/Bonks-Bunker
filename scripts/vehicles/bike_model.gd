# BikeModel - D-223: one motorcycle to look at, with everything on it that moves: wheels, fork, swingarm, chain, bars, levers, gauge needles, kickstand, lamps.
# Near: one draw per moving part (at most 12); farther away one simpler mesh for the whole bike. setup(), then pose() each frame or park() once.
# Origin = the ground under the bike's middle. Presentation only. Depends on: BikeMesh, BikePaint, BikeRules (gear tops, redline).
class_name BikeModel
extends Node3D

const NEAR_M := 15.0       # the moving parts up to here ...
const MID_M := 48.0        # ... the whole bike in one mesh up to here, the plain one beyond
const TINY_M := 5.0        # needles
const STEER_PARK := 0.36   # rad: bars turned left on the stand
const STAND_UP := 1.62     # rad: how far the stand swings back

var id := ""
var frame: Node3D          # everything on the springs
var key := ""
var p: Dictionary = {}     # BikeMesh.points
var spin_f := 0.0          # rad the wheels have turned
var spin_r := 0.0
var steer := 0.0           # rad, + = right
var paint: ShaderMaterial
var lamps_on := false
var braking := false

var _n: Dictionary = {}    # part -> Node3D
var _chain := 0.0
var _needle := Vector2.ZERO
var _gauge_top := 160.0
var _rpm_top := 10000.0


# key = the text its wear comes from (the bike's id), the same on every PC. view_m = where it disappears.
func setup(bike_id: String, scheme: int, bike_key: String, view_m := 250.0) -> void:
	id = bike_id
	key = bike_key
	p = BikeMesh.points(id)
	var mats := BikePaint.make(id, scheme, key)
	paint = mats.solid
	var sh: Dictionary = BikeRules.bike(id).shape
	_gauge_top = float(sh.get("speedo_kmh", 160.0))
	_rpm_top = float(sh.get("tacho_rpm", 10000.0))
	frame = Node3D.new()
	add_child(frame)
	_part("body", frame, mats)
	_part("stand", frame, mats)
	var st := _part("steer", frame, mats)
	for part: String in ["lever_l", "lever_r", "needle_a", "needle_b"]:
		_part(part, st, mats)
	var low := _part("lower", st, mats)
	_part("fwheel", low, mats)
	var sw := _part("swing", frame, mats)
	_part("rwheel", sw, mats)
	for far: Array in [["mid", NEAR_M, MID_M], ["far", MID_M, view_m]]:
		var mi := MeshInstance3D.new()
		mi.mesh = BikeMesh.part(id, far[0])
		mi.material_override = paint
		mi.visibility_range_begin = far[1]
		mi.visibility_range_end = far[2]
		frame.add_child(mi)


func _part(part: String, parent: Node3D, mats: Dictionary) -> Node3D:
	var holder := Node3D.new()
	parent.add_child(holder)
	_n[part] = holder
	for s: String in ["", "_glass"]:
		var mesh := BikeMesh.part(id, part + s)
		if mesh == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mats.glass if s != "" else paint
		mi.visibility_range_end = TINY_M if part.begins_with("needle") else NEAR_M
		if s != "" or part.begins_with("needle") or part.begins_with("lever"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
	return holder


static func about(point: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b, point - b * point)


# fork / shock: m each end has sunk below its rest (+ = pressed in). steer_rad + = right.
func pose(fork: float, shock: float, steer_rad: float) -> void:
	var af: Vector3 = p.axle_f
	var ar: Vector3 = p.axle_r
	steer = steer_rad
	frame.transform = Transform3D(Basis(Vector3.RIGHT, atan2(shock - fork, ar.z - af.z)), Vector3(0, -(fork + shock) * 0.5, 0))
	var u: Vector3 = p.stem_dir
	(_n.steer as Node3D).transform = about(p.stem, Basis(u, -steer_rad))
	(_n.lower as Node3D).transform = Transform3D(Basis.IDENTITY, u * (fork / u.y))
	# the swingarm turns until the wheel is back on the ground
	var pv: Vector3 = p.pivot
	var arm := ar - pv
	var r := Vector2(arm.z, arm.y)
	var want := clampf((arm.y + shock * (ar.z - pv.z) / maxf(ar.z, 0.1) * 0.5 + shock * 0.5) / r.length(), -0.95, 0.95)
	(_n.swing as Node3D).transform = about(pv, Basis(Vector3.RIGHT, -(asin(want) - asin(r.y / r.length()))))


# Where the bars are now, in the bike's sprung frame.
func steer_xf() -> Transform3D:
	return (_n.steer as Node3D).transform


# The wheels turn by `way` m over the ground (front may slide: way_f).
func roll(way: float, way_f := INF) -> void:
	spin_r = fposmod(spin_r + way / float(p.r_r), TAU)
	spin_f = fposmod(spin_f + (way if way_f == INF else way_f) / float(p.r_f), TAU)
	(_n.rwheel as Node3D).transform = about(p.axle_r, Basis(Vector3.RIGHT, -spin_r))
	(_n.fwheel as Node3D).transform = about(p.axle_f, Basis(Vector3.RIGHT, -spin_f))
	if absf(way) > 0.00001:
		_chain = fposmod(_chain - way * 0.28, 0.0318 * 32.0)
		paint.set_shader_parameter("chain_shift", _chain)


# clutch / brake: 0..1 how far the levers are pulled.
func levers(clutch: float, brake: float) -> void:
	(_n.lever_l as Node3D).transform = about(p.hinge_l, Basis(p.leveraxis_l, clutch * 0.36))
	(_n.lever_r as Node3D).transform = about(p.hinge_r, Basis(p.leveraxis_r, brake * 0.26))


func gauges(kmh: float, rpm: float) -> void:
	for i in 2:
		var k := "needle_a" if i == 0 else "needle_b"
		if not p.has(k + "_at"):
			continue
		var part := clampf(kmh / _gauge_top if i == 0 else rpm / _rpm_top, 0.0, 1.0)
		var a := deg_to_rad(-130.0 + 260.0 * part)
		(_n[k] as Node3D).transform = about(p[k + "_at"], Basis(p[k + "_axis"], -a))


func lamps(on: bool, brake: bool) -> void:
	if on != lamps_on:
		lamps_on = on
		paint.set_shader_parameter("lamp", 1.0 if on else 0.0)
	if brake != braking:
		braking = brake
		paint.set_shader_parameter("brake_lamp", 1.0 if brake else 0.0)


func stand(down: float) -> void:
	(_n.stand as Node3D).transform = about(p.stand, Basis(Vector3.RIGHT, -STAND_UP * (1.0 - down)))


# Standing on its kickstand: leaned to the left until the foot is on the ground, bars turned; or lying on its left side.
func park(tipped: bool) -> void:
	levers(0.0, 0.0)
	gauges(0.0, 0.0)
	lamps(false, false)
	stand(0.0 if tipped else 1.0)
	pose(-0.02, -0.02, 0.0 if tipped else -STEER_PARK)
	if tipped:
		transform = lying()
	else:
		transform = Transform3D(Basis(Vector3.BACK, stand_lean()), Vector3.ZERO)


# rad the bike leans to the left on its stand.
func stand_lean() -> float:
	var f: Vector3 = p.stand_foot
	return atan2(f.y, absf(f.x))


# On its left side: resting on the tyres and the outermost of bar end, peg and engine.
func lying() -> Transform3D:
	var w := 0.05
	var most := PI
	for q: Vector3 in [p.grip_l + (p.grip_l as Vector3).sign() * Vector3(0.07, 0, 0), Vector3(-(p.peg_r as Vector3).x - 0.04, p.peg_r.y, 0), p.get("side_l", Vector3(-0.2, 0.5, 0))]:
		most = minf(most, atan2(q.y - 0.12, maxf(-q.x - w, 0.001)))
	var b := Basis(Vector3.BACK, most)
	return Transform3D(b, Vector3(0, -(b * Vector3(-w, 0.12, 0)).y, 0))
