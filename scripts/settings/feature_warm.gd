# FeatureWarm - D-221 F: shows the renderer in the first frames which features this tier will use: lamp and flashlight shadows, a reflection probe, SSAO,
# the edge smoothing of the main picture. Godot builds the shader pipelines of a mesh while it loads, but only for features it has met; the first probe
# or shadow lamp of a session otherwise makes one more pipeline for every material already in memory, in the middle of the game (a long hitch on a
# PC without a driver cache). A tiny world of its own, gone after FRAMES. Added by the Graphics autoload before anything loads. Depends on: nothing.
class_name FeatureWarm
extends SubViewport

const FRAMES := 6

var _left := FRAMES


static func add_to(parent: Node, tier: Dictionary, main: Viewport) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var w := world(tier, main)
	w.name = "FeatureWarm"
	parent.add_child.call_deferred(w)


# The tiny world itself, camera at the origin's front (ShaderWarm draws in one too).
static func world(tier: Dictionary, main: Viewport) -> FeatureWarm:
	var w := FeatureWarm.new()
	w.size = Vector2i(64, 64)
	w.own_world_3d = true
	w.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	w.msaa_3d = main.msaa_3d
	w.positional_shadow_atlas_size = 256
	var cam := Camera3D.new()
	cam.position.z = 3.0
	w.add_child(cam)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ssao_enabled = bool(tier.get("ssao", false))
	w.add_child(env)
	var ball := MeshInstance3D.new()
	ball.mesh = SphereMesh.new()
	w.add_child(ball)
	if int(tier.get("light_shadows", 0)) > 0:
		for l: Light3D in [OmniLight3D.new(), SpotLight3D.new()]:
			l.position.z = 2.0
			l.shadow_enabled = true
			w.add_child(l)
	if bool(tier.get("interior_probes", false)):
		var probe := ReflectionProbe.new()
		probe.size = Vector3(8, 8, 8)
		w.add_child(probe)
	return w


func _process(_delta: float) -> void:
	if get_parent() is ShaderWarm:
		return  # that one ends itself
	_left -= 1
	if _left <= 0:
		queue_free()
