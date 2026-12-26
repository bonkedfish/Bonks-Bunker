# FpKickLeg — D-209 your own kicking leg in first person while playing futsal: a jeans shin and a trainer hung from
# the hip (on the body, so it turns with you but not with your pitch - you see it when you look down at the ball, like
# Rematch), swung back then through on every shot / pass / chip (harder and higher for a charged shot), hidden
# otherwise. Built in code, no shadow; presentation only. Depends on: nothing.
class_name FpKickLeg
extends Node3D

const HIP := Vector3(0.16, 0.92, 0.05)   # right hip on the body (body frame, -Z forward)
const SWING_S := 0.32

var _t := -1.0
var _power := 0.5
var _leg: Node3D


func _ready() -> void:
	position = HIP
	_leg = Node3D.new()
	add_child(_leg)
	var jeans := StandardMaterial3D.new()
	jeans.albedo_color = Color(0.17, 0.22, 0.32)
	jeans.roughness = 0.95
	var shoe := StandardMaterial3D.new()
	shoe.albedo_color = Color(0.92, 0.92, 0.9)
	shoe.roughness = 0.6
	var sole := StandardMaterial3D.new()
	sole.albedo_color = Color(0.12, 0.12, 0.12)
	var thigh := _part(CapsuleMesh.new(), jeans, Vector3(0, -0.22, 0))
	(thigh.mesh as CapsuleMesh).radius = 0.085
	(thigh.mesh as CapsuleMesh).height = 0.5
	var shin := _part(CapsuleMesh.new(), jeans, Vector3(0, -0.62, 0))
	(shin.mesh as CapsuleMesh).radius = 0.065
	(shin.mesh as CapsuleMesh).height = 0.48
	var foot := _part(BoxMesh.new(), shoe, Vector3(0, -0.86, -0.07))
	(foot.mesh as BoxMesh).size = Vector3(0.11, 0.09, 0.28)
	var bottom := _part(BoxMesh.new(), sole, Vector3(0, -0.905, -0.07))
	(bottom.mesh as BoxMesh).size = Vector3(0.115, 0.02, 0.29)
	visible = false


func _part(mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_leg.add_child(mi)
	return mi


# power 0..1 (the charge); chip / lob lift the follow-through a little more.
func kick(power: float) -> void:
	_t = 0.0
	_power = clampf(power, 0.15, 1.0)
	visible = true


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	var k := _t / SWING_S
	if k >= 1.0:
		_t = -1.0
		visible = false
		return
	# back-lift for the first 30 %, then through the ball and up into the follow-through
	var back := deg_to_rad(28.0 + 22.0 * _power)
	var through := deg_to_rad(-(45.0 + 45.0 * _power))
	var a := lerpf(0.0, back, k / 0.3) if k < 0.3 else lerpf(back, through, ease((k - 0.3) / 0.7, 0.6))
	_leg.rotation = Vector3(-a, deg_to_rad(-8.0), deg_to_rad(4.0))  # +a swings the foot back (+Z), -a forward
