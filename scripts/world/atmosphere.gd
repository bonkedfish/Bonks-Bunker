# Atmosphere — "Atmosphere" node in main.tscn (D-044, D-099, D-110): applies the warm dusty look from
# data/art/atmosphere.json to the sibling WorldEnvironment (a cloud sky shader - shaders/sky_clouds.gdshader -
# ambient light, distance + height fog, filmic tonemap, contrast/saturation) and the sibling "Sun" light (angle,
# colour, energy, shadow softness). set_weather() blends it toward the weather (WeatherDirector, every frame while
# weather changes): more cloud, a darker greyer sky, thicker fog, a dimmer sun, and lightning flashes. The sky
# radiance updates incrementally (spread over frames: drifting clouds stay cheap). No volumetric fog, no extra
# passes. set_time_of_day() (DayNight, every frame) swings the sun across the sky, mirrors it into a moon after
# dark, and blends the whole look toward night: deep blue sky with stars, low blue light, dim ambient, drained
# colour. Weather and time of day are kept separately and re-combined, so either can change at any time.
# D-135: soft morning fog (DayNight passes the morning curve), golden low sun, and light shafts at low sun by
# tier (Graphics.setting("light_shafts")): "volumetric" switches Godot's volumetric fog on only while the sun is
# low and the sky clear, "scatter" brightens the fog toward the sun instead, "none" does neither. Shadows follow
# the tier too (weather can only turn them off, never on).
# D-221: by day outdoors the eye may only brighten a little (eye_adapt.min_outdoors): with the full range a look at a dark wall, a
# shadow, or one broken pixel (NaN counts as pitch dark on D3D12) doubled the exposure and the sky came back white for half a
# second. Under a roof (InteriorFade gives indoor 0..1) and at night the range is as it was.
# D-224: set_air() - how much acid, radiation, tornado sky, ash and snow is in the air (WeatherRules.AIR); each has a look in atmosphere.json "air_looks" that is
# blended over whatever the rest makes of sky, fog, sun and colour. At night only night_keep of it stays.
# Quality-tier switches (SSAO, shadows) stay with the Graphics autoload. Depends on: DataLoader, DayNightRules, WeatherRules, Graphics.
extends Node

const DATA_PATH := "res://data/art/atmosphere.json"
const SKY_SHADER := preload("res://shaders/sky_clouds.gdshader")

var _a: Dictionary = {}
var _env: Environment
var _sun: DirectionalLight3D
var _sky: ShaderMaterial
var _weather := Vector4.ZERO   # rain, storm, fog, flash - kept so time of day can re-apply them
var _night := 0.0
var _dusk := 0.0
var _day: Dictionary = {}      # the day/night tuning, once DayNight has handed it over
var _sun_height := 1.0         # 0 at the horizon, 1 overhead: dims the light morning and evening
var _morning := 0.0            # D-135 morning fog curve 0..1
var _low_sun := 0.0            # D-135 light shafts curve 0..1
var _golden := 0.0             # D-135 golden-hour warmth 0..1
var _shafts := "none"          # D-135 the tier's light_shafts
var _drift := Vector2.ZERO     # D-162 extra cloud drift while a storm rolls in
var _dust := 0.0               # D-162 dust storm 0..1
var _air := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])  # D-224
var _air_any := false
var _air_was := false
var _looks: Array[Dictionary] = []  # in WeatherRules.AIR order, colours ready made
var haze := Color.GRAY         # D-224 the fog's colour now (the tornado's funnel fades into it)
var lit := 1.0                 # D-224 how bright the open air is, 0..1 (unlit things in the air take it)
var exposure_mult := 1.0       # D-165 InteriorFade: brighter while the eye is adjusted to a dim interior
var fog_sink := 0.0            # D-224 C CraterPlace: the height fog lies this many metres lower (else a deep hole fills up with it)
var fog_mult := 1.0            # D-171 InteriorFade: little of the outdoor haze indoors
var eye_adapt := false         # D-172 tier: auto exposure on (InteriorFade then leaves exposure alone)
var indoor := 0.0              # D-221 InteriorFade: 0 outside .. 1 under a roof, eased
var _we: WorldEnvironment
var _eye: CameraAttributesPractical
var _eye_min := -1.0


func _ready() -> void:
	_a = DataLoader.load_json(DATA_PATH)
	if _a.is_empty():
		push_error("Atmosphere: %s missing or invalid, keeping scene defaults" % DATA_PATH)
		return
	if _a.has("interior_fade"):  # D-165
		var fade := InteriorFade.new()
		fade.name = "InteriorFade"
		add_child(fade)
	var we := get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	_we = we
	if we and we.environment:
		_env = we.environment
		_apply_env(_env, _a)
	_sun = get_parent().get_node_or_null("Sun") as DirectionalLight3D
	if _sun:
		_sun.rotation = Vector3(deg_to_rad(-float(_a.sun_elevation_deg)), deg_to_rad(float(_a.sun_azimuth_deg)), 0.0)
		_sun.light_color = _c(_a.sun_color)
		_sun.light_energy = float(_a.sun_energy)
		_sun.shadow_blur = float(_a.shadow_blur)
	Graphics.tier_changed.connect(func(_t: String) -> void: _on_tier())
	_on_tier()
	for k: String in WeatherRules.AIR:
		var l: Dictionary = (_a.get("air_looks", {}) as Dictionary).get(k, {})
		_looks.append({"sky": _c(l.sky), "cover": float(l.cover), "fog": _c(l.fog), "fog_density": float(l.fog_density), "sun": _c(l.sun), "sun_mult": float(l.sun_mult),
			"ambient_mult": float(l.ambient_mult), "saturation": float(l.saturation), "night_keep": float(l.night_keep), "glow": float(l.get("glow", 0.0))} if not l.is_empty() else {})
	set_weather(0.0, 0.0, 0.0, 0.0)


func _on_tier() -> void:
	_shafts = str(Graphics.setting("light_shafts", "none"))
	eye_adapt = bool(Graphics.setting("eye_adapt", false)) and _a.has("eye_adapt")
	if _we:  # D-172 the eye adjusts to how bright the view is, slowly (indoors / outdoors, night / day)
		if eye_adapt:
			var ea: Dictionary = _a.eye_adapt
			var ca := CameraAttributesPractical.new()
			ca.auto_exposure_enabled = true
			ca.auto_exposure_min_sensitivity = float(ea.min_sensitivity)
			ca.auto_exposure_max_sensitivity = float(ea.max_sensitivity)
			ca.auto_exposure_speed = float(ea.speed)
			ca.auto_exposure_scale = float(ea.scale)
			_we.camera_attributes = ca
			_eye = ca
			_eye_min = -1.0
		else:
			_eye = null
			_we.camera_attributes = null
	var ls: Dictionary = _a.get("light_shafts", {})
	if _env and not ls.is_empty():
		_env.volumetric_fog_enabled = false
		_env.volumetric_fog_anisotropy = float(ls.anisotropy)
		_env.volumetric_fog_albedo = _c(ls.albedo)
		_env.volumetric_fog_length = float(ls.length_m)
		_env.volumetric_fog_detail_spread = float(ls.detail_spread)
		_env.volumetric_fog_gi_inject = 0.0
		_env.volumetric_fog_ambient_inject = 0.0
		_env.volumetric_fog_sky_affect = 0.0
		_env.volumetric_fog_temporal_reprojection_enabled = true
	set_weather(_weather.x, _weather.y, _weather.z, _weather.w)


# rain / storm / fog 0..1 (blended by the caller), flash 0..1 (a lightning strike, fading).
func set_weather(rain: float, storm: float, fog: float, flash: float) -> void:
	if _a.is_empty():
		return
	_weather = Vector4(rain, storm, fog, flash)
	var gloom := clampf(maxf(rain * 0.6, storm), 0.0, 1.0)
	if _sky:
		_sky.set_shader_parameter("cloud_cover", clampf(float(_a.cloud_cover) + rain * 0.45 + storm * 0.6 + fog * 0.3, 0.0, 1.0))
		_sky.set_shader_parameter("storm", storm * 0.85 + fog * 0.25)
		_sky.set_shader_parameter("flash", flash)
		if storm > 0.001:  # D-162 rolling clouds: extra drift, accumulated so nothing jumps when it stops
			_drift += Vector2(_a.cloud_wind[0], _a.cloud_wind[1]) * storm * float(_a.get("storm_roll", 0.0)) * get_process_delta_time()
			_sky.set_shader_parameter("drift", _drift)
		_sky.set_shader_parameter("night", _night)
		_sky.set_shader_parameter("dusk", _dusk)
	if _env:
		var mf: Dictionary = _day.get("morning_fog", {})
		var morning := _morning * (1.0 - gloom * 0.6) * (1.0 - _night * 0.5)
		_env.fog_density = float(_a.fog_density) * (1.0 + rain * 1.5 + storm * 2.0) + float(_a.weather_fog_density) * fog \
			+ float(mf.get("density", 0.0)) * morning
		_env.fog_height_density = (float(_a.fog_height_density) + float(mf.get("height_density", 0.0)) * morning) * fog_mult
		_env.fog_height = float(_a.fog_height) - fog_sink
		var ls: Dictionary = _a.get("light_shafts", {})
		var shafts := _low_sun * (1.0 - gloom) * (1.0 - fog * 0.5) * (1.0 - _night)
		_env.fog_sun_scatter = float(_a.fog_sun_scatter) + (float(ls.get("scatter_add", 0.0)) * shafts if _shafts != "none" else 0.0)
		var vol := _shafts == "volumetric" and shafts > 0.02 and not ls.is_empty()
		_env.volumetric_fog_enabled = vol
		if vol:
			_env.volumetric_fog_density = float(ls.density) * shafts
		var fog_col := _c(_a.fog_color).lerp(_c(_a.storm_fog_color), maxf(gloom, fog * 0.7))
		if _dust > 0.001:  # D-162 dust storm: brown, thick
			fog_col = fog_col.lerp(_c(_a.dust_fog_color), _dust)
			_env.fog_density += float(_a.dust_fog_density) * _dust
		_env.fog_density *= fog_mult
		_env.fog_light_color = fog_col.lerp(_c(_day.get("night_fog_color", [0.09, 0.12, 0.2])), _night)
		_env.ambient_light_energy = lerpf(float(_a.ambient_energy) * (1.0 - gloom * 0.35),
			float(_day.get("night_ambient_energy", 0.17)), _night) + flash * 1.5
		_env.adjustment_saturation = lerpf(float(_a.saturation) * (1.0 - gloom * 0.3),
			float(_day.get("night_saturation", 0.62)), _night)
		_env.tonemap_exposure = lerpf(float(_a.exposure), float(_day.get("night_exposure", 1.15)), _night) * exposure_mult
	if _sun:
		var day_energy := float(_a.sun_energy) * _sun_height
		var night_energy := float(_day.get("moon_energy", 0.22))
		_sun.light_energy = lerpf(day_energy, night_energy, _night) * (1.0 - gloom * 0.7 - fog * 0.35) + flash * 2.0
		var sun_col := _c(_a.sun_color).lerp(_c(_day.get("low_sun", {}).get("color", _a.sun_color)), _golden)
		_sun.light_color = sun_col.lerp(_c(_day.get("moon_color", [0.6, 0.7, 1.0])), _night)
		# overcast: no hard shadows (and fewer shadow passes); never on where the tier has them off (D-135)
		_sun.shadow_enabled = gloom < 0.85 and bool(Graphics.setting("shadows", true))
	if _air_any or _air_was:
		_apply_air(storm * 0.85 + fog * 0.25, flash)
		_air_was = _air_any
	if _env:
		haze = _env.fog_light_color
	lit = lerpf(clampf(_sun_height * 1.2, 0.25, 1.0) * (1.0 - gloom * 0.45), 0.09, _night)


# D-224: the looks of acid, radiation, tornado, ash and snow over what set_weather has just set (it runs every frame, so nothing piles up).
func _apply_air(storm: float, flash: float) -> void:
	var sky := _c(_a.storm_color)
	var closed := 0.0  # a closed sky casts no hard shadows: they fade out (and then cost nothing)
	var glow := 0.0
	var cover := storm
	for i in _air.size():
		var k := _air[i]
		if k <= 0.001 or _looks[i].is_empty():
			continue
		var l := _looks[i]
		var keep := lerpf(1.0, float(l.night_keep), _night)
		sky = sky.lerp((l.sky as Color) * keep, k)
		cover = lerpf(cover, float(l.cover), k)
		glow += float(l.glow) * k
		closed = maxf(closed, k)
		if _env:
			_env.fog_light_color = _env.fog_light_color.lerp((l.fog as Color) * keep, k * 0.92)
			_env.fog_density = maxf(_env.fog_density + float(l.fog_density) * k * fog_mult, 0.0002)
			_env.ambient_light_energy *= lerpf(1.0, float(l.ambient_mult), k)
			_env.adjustment_saturation *= lerpf(1.0, float(l.saturation), k)
		if _sun:
			_sun.light_color = _sun.light_color.lerp(l.sun as Color, k * 0.85)
			_sun.light_energy = (_sun.light_energy - flash * 2.0) * lerpf(1.0, float(l.sun_mult), k) + flash * 2.0
	if _sun:
		_sun.shadow_opacity = 1.0 - closed
		if closed > 0.97:
			_sun.shadow_enabled = false
	if _sky:
		_sky.set_shader_parameter("storm_color", sky)
		_sky.set_shader_parameter("storm", cover)
		_sky.set_shader_parameter("cloud_cover", clampf(float(_a.cloud_cover) + maxf(cover, _weather.x * 0.45 + _weather.y * 0.6), 0.0, 1.0))
		_sky.set_shader_parameter("glow", glow)


# Levels in the order of WeatherRules.AIR, 0..1 (WeatherDirector, every frame before set_weather). flash = the lightning's colour.
func set_air(air: PackedFloat32Array, flash_color: Color) -> void:
	_air_any = false
	for i in mini(air.size(), _air.size()):
		_air[i] = air[i]
		_air_any = _air_any or air[i] > 0.001
	if _sky and (_air_any or _air_was):
		_sky.set_shader_parameter("flash_color", Vector3(flash_color.r, flash_color.g, flash_color.b))


# DayNight, every frame. elevation_deg is NEGATIVE at night; below the horizon the light is mirrored to the other
# side of the sky and recoloured, which is the moon. night 0..1, dusk 0..1 (orange at the horizon).
func set_time_of_day(elevation_deg: float, night: float, dusk: float, day: Dictionary, morning := 0.0) -> void:
	if _a.is_empty():
		return
	_day = day
	_night = night
	_dusk = dusk
	_morning = morning
	_low_sun = DayNightRules.low_sun(elevation_deg, day)
	_golden = DayNightRules.golden(elevation_deg, day)
	var azimuth := float(day.get("sun_azimuth_deg", _a.sun_azimuth_deg))
	var elev := elevation_deg
	if elev < 0.0:  # the moon: the same arc, mirrored across the horizon and half a turn round the sky
		elev = -elev
		azimuth += 180.0
	# D-135: sqrt - a low sun still lights the street gold instead of fading out (the old curve was ~0.1 at 5 deg)
	_sun_height = sqrt(clampf(sin(deg_to_rad(maxf(elev, 0.0))) * 1.15, 0.0, 1.0))
	if _sun:
		_sun.rotation = Vector3(deg_to_rad(-maxf(elev, 1.5)), deg_to_rad(azimuth), 0.0)
	if _sky:
		# the disc fades out as it meets the horizon, so neither the sun nor the moon pops in or out
		_sky.set_shader_parameter("disc", smoothstep(0.0, 6.0, elev))
		_sky.set_shader_parameter("night_top", _c(day.get("night_sky_top", [0.015, 0.03, 0.08])))
		_sky.set_shader_parameter("night_horizon", _c(day.get("night_sky_horizon", [0.06, 0.08, 0.16])))
		_sky.set_shader_parameter("night_cloud", _c(day.get("night_cloud_color", [0.16, 0.19, 0.28])))
		_sky.set_shader_parameter("night_cloud_shade", _c(day.get("night_cloud_shade", [0.05, 0.06, 0.11])))
		_sky.set_shader_parameter("dusk_color", _c(day.get("dusk_color", [1.0, 0.55, 0.28])))
		_sky.set_shader_parameter("star_strength", float(day.get("star_strength", 0.75)))
	set_weather(_weather.x, _weather.y, _weather.z, _weather.w)
	_step_eye()


# D-221 how far the eye may open right now (see the header).
func _step_eye() -> void:
	if _eye == null:
		return
	var ea: Dictionary = _a.eye_adapt
	var low := float(ea.min_sensitivity)
	var want := roundf(lerpf(float(ea.get("min_outdoors", low)), low, maxf(indoor, _night)))
	if want != _eye_min:
		_eye_min = want
		_eye.auto_exposure_min_sensitivity = want


func _apply_env(env: Environment, a: Dictionary) -> void:
	_sky = ShaderMaterial.new()
	_sky.shader = SKY_SHADER
	for k: String in ["top_color", "horizon_color", "ground_color", "cloud_color", "cloud_shade", "storm_color"]:
		_sky.set_shader_parameter(k, _c(a[k]))
	_sky.set_shader_parameter("curve", float(a.sky_curve))
	_sky.set_shader_parameter("wind", Vector2(a.cloud_wind[0], a.cloud_wind[1]))
	_sky.set_shader_parameter("cloud_scale", float(a.cloud_scale))
	if a.has("dust_color"):  # D-162
		_sky.set_shader_parameter("dust_color", _c(a.dust_color))
		_sky.set_shader_parameter("red_dusk_color", _c(a.red_dusk_color))
	if env.sky == null:
		env.sky = Sky.new()
	env.sky.sky_material = _sky
	env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.ambient_light_sky_contribution = float(a.ambient_sky_contribution)
	env.ambient_light_energy = float(a.ambient_energy)
	env.fog_enabled = true
	env.fog_light_color = _c(a.fog_color)
	env.fog_density = float(a.fog_density)
	env.fog_sun_scatter = float(a.fog_sun_scatter)
	env.fog_aerial_perspective = float(a.fog_aerial_perspective)
	env.fog_sky_affect = float(a.fog_sky_affect)
	env.fog_height = float(a.fog_height)
	env.fog_height_density = float(a.fog_height_density)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX if str(a.get("tonemapper", "filmic")) == "agx" else Environment.TONE_MAPPER_FILMIC  # D-172
	env.tonemap_white = float(a.tonemap_white)
	env.tonemap_exposure = float(a.exposure)
	env.adjustment_enabled = true
	env.adjustment_contrast = float(a.contrast)
	env.adjustment_saturation = float(a.saturation)


func _c(v: Array) -> Color:
	return Color(float(v[0]), float(v[1]), float(v[2]))


# D-162 dust storm level 0..1 (WeatherDirector, blended): browns the sky and thickens the fog with it.
func set_dust(d: float) -> void:
	if is_equal_approx(d, _dust):
		return
	_dust = d
	if _sky:
		_sky.set_shader_parameter("dust", d)


# D-162 the rare blood-red sunset after a dust storm, 0..1 (only shows while the sky has its dusk colour).
func set_red_sky(r: float) -> void:
	if _sky:
		_sky.set_shader_parameter("red_dusk", r)
