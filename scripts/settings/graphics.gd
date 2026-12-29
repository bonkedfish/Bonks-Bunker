# Graphics — autoload: applies the chosen quality tier (D-038) and remembers the player's choice per PC
# in user://settings.cfg ("auto" or a tier name). "auto" picks from the GPU via GraphicsRules.
# Applies to the window (render scale, MSAA, FXAA, FPS cap, shadow atlas) and to nodes as they appear:
# WorldEnvironment (SSAO), DirectionalLight3D (shadows, shadow distance, D-135 cascades + split blending),
# Camera3D (view distance); D-135 also the soft-shadow filter and the volumetric fog volume size; D-171 the lamp
# (positional) shadow atlas and filter; D-172 SMAA and the cascade splits. setting() hands
# other nodes a tier value (Atmosphere reads light_shafts and shadows from it).
# D-221 F: SmoothGuard (child: lower resolution while the card is too slow), FeatureWarm (first frames).
# Depends on: GraphicsRules, SmoothGuard, FeatureWarm, data/tuning/graphics.json.
extends Node

signal tier_changed(tier: String)

const SETTINGS_PATH := "user://settings.cfg"

var choice := "auto"  # what the player picked
var tier := "medium"  # what's applied
var adapter_name := ""
var warm: ShaderWarm  # D-221 F the pipelines being built behind a black screen at the start
var guard: SmoothGuard  # D-221 F lowers the internal resolution while the card is too slow

var _tiers: Dictionary = {}


func _ready() -> void:
	var data := GraphicsRules.load_data()
	if data.is_empty():
		push_error("Graphics: bad graphics.json, leaving engine defaults")
		return
	_tiers = data.tiers
	adapter_name = RenderingServer.get_video_adapter_name()
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		choice = str(cfg.get_value("graphics", "tier", "auto"))
	get_tree().node_added.connect(_on_node_added)
	_apply()
	if ShaderWarm.wanted():
		warm = ShaderWarm.new()
		warm.name = "ShaderWarm"
		add_child(warm)
	else:
		FeatureWarm.add_to(self, _tiers[tier], get_tree().root)
	guard = SmoothGuard.new()
	guard.name = "SmoothGuard"
	add_child(guard)


# "auto", "low", "medium" or "high". Saved for next launch.
func set_choice(value: String) -> void:
	choice = value if value == "auto" or _tiers.has(value) else "auto"
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("graphics", "tier", choice)
	cfg.save(SETTINGS_PATH)
	_apply()


# The current tier's view distance (the streamer sizes the low-detail ring from it).
func get_view_distance() -> float:
	return float(_tiers.get(tier, {}).get("view_distance", 500.0))


func warming() -> bool:
	return is_instance_valid(warm)


# All values of the applied tier.
func values() -> Dictionary:
	return _tiers.get(tier, {})


# A value of the applied tier (D-135), or `default` if the tier doesn't have it.
func setting(key: String, default: Variant = null) -> Variant:
	return _tiers.get(tier, {}).get(key, default)


func auto_tier() -> String:
	var integrated := RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	return GraphicsRules.pick_tier(adapter_name, integrated, GraphicsRules.load_data().get("auto", {}))


func _apply() -> void:
	tier = auto_tier() if choice == "auto" else choice
	var t: Dictionary = _tiers[tier]
	TextureCap.install(int(t.get("texture_max", 0)))  # D-221 smaller textures on medium / low
	var vp := get_tree().root
	apply_scale(1.0)
	vp.msaa_3d = {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X}.get(int(t.msaa), Viewport.MSAA_DISABLED)
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if t.fxaa else Viewport.SCREEN_SPACE_AA_DISABLED
	if bool(t.get("smaa", false)):  # D-172 sharper edge AA than FXAA (wires, fences, roof lines), no temporal blur
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	Engine.max_fps = int(t.max_fps)
	RenderingServer.directional_shadow_atlas_set_size(int(t.shadow_atlas), true)
	RenderingServer.directional_soft_shadow_filter_set_quality({"hard": RenderingServer.SHADOW_QUALITY_HARD,
		"very_low": RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, "low": RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		"medium": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM}.get(str(t.get("soft_shadows", "low")), RenderingServer.SHADOW_QUALITY_SOFT_LOW))
	vp.positional_shadow_atlas_size = int(t.get("light_shadow_atlas", 2048))  # D-171 interior lamps + flashlight
	RenderingServer.positional_soft_shadow_filter_set_quality({"hard": RenderingServer.SHADOW_QUALITY_HARD,
		"very_low": RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, "low": RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		"medium": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM}.get(str(t.get("light_soft_shadows", "low")), RenderingServer.SHADOW_QUALITY_SOFT_LOW))
	RenderingServer.global_shader_parameter_set("wet_quality", 1.0 if bool(t.get("wet_puddles", true)) else 0.0)  # D-136
	RenderingServer.global_shader_parameter_set("foliage_detail", 1.0 if bool(t.get("foliage_flutter", true)) else 0.0)  # D-137
	RenderingServer.global_shader_parameter_set("detail_quality", 1.0 if bool(t.get("detail_grain", true)) else 0.0)  # D-141
	var ao := str(t.get("ssao_quality", "medium"))  # D-144
	RenderingServer.environment_set_ssao_quality({"very_low": RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, "low": RenderingServer.ENV_SSAO_QUALITY_LOW,
		"medium": RenderingServer.ENV_SSAO_QUALITY_MEDIUM}.get(ao, RenderingServer.ENV_SSAO_QUALITY_MEDIUM), ao == "very_low", 0.5, 2, 50.0, 300.0)
	for n in get_tree().get_nodes_in_group("map_decals"):
		_on_node_added(n)
	for n in get_tree().get_nodes_in_group("wall_art"):
		_on_node_added(n)
	if float(t.get("volumetric_size", 0.0)) > 0.0:
		RenderingServer.environment_set_volumetric_fog_volume_size(int(t.volumetric_size), int(t.volumetric_depth))
	for n in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		_on_node_added(n)
	for n in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		_on_node_added(n)
	for n in get_tree().root.find_children("*", "Camera3D", true, false):
		_on_node_added(n)
	print("Graphics: %s tier (%s) on %s" % [tier, choice, adapter_name])
	tier_changed.emit(tier)


# D-221 F: the tier's internal resolution x `by` (SmoothGuard).
func apply_scale(by: float) -> void:
	var t: Dictionary = _tiers[tier]
	var vp := get_tree().root
	var scale := maxf(float(t.render_scale) * by, 0.5)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = scale


func _on_node_added(n: Node) -> void:
	if not (n is VisualInstance3D or n is Camera3D or n is WorldEnvironment) or _tiers.is_empty():  # called for every node of every map cell
		return
	var t: Dictionary = _tiers[tier]
	if n is GeometryInstance3D and bool(t.get("smooth_lod", false)) and (n as GeometryInstance3D).visibility_range_end > 0.0:
		(n as GeometryInstance3D).visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF  # D-165 fade, not pop
	if n is Camera3D:
		n.far = float(t.view_distance)
	elif n is DirectionalLight3D:
		n.shadow_enabled = bool(t.shadows)
		n.directional_shadow_max_distance = float(t.shadow_distance)
		var splits := int(t.get("shadow_splits", 4.0))
		n.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if splits <= 1 else (
			DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if splits == 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
		n.directional_shadow_blend_splits = splits >= 4
		var at: Array = t.get("shadow_split_at", [])  # D-172 a tighter first cascade = crisper shadows near the player
		if at.size() == 3:
			n.directional_shadow_split_1 = float(at[0])
			n.directional_shadow_split_2 = float(at[1])
			n.directional_shadow_split_3 = float(at[2])
	elif n is Decal and n.is_in_group("map_decals"):  # D-141 decals baked into the map cells
		var m := float(t.get("map_decal_m", 60.0))
		n.visible = m > 0.0
		n.distance_fade_begin = m
	elif n is Decal and n.is_in_group("wall_art"):  # D-158 graffiti / ads / murals / rust on walls
		n.distance_fade_begin = float(t.get("wall_art_m", 60.0))
	elif n is WorldEnvironment and n.environment:
		n.environment.ssao_enabled = bool(t.ssao)
		n.environment.ssao_light_affect = float(t.get("contact_shadows", 0.0))  # D-165 soft contact shadows in sunlight
