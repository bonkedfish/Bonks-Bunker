# WeatherDirector — "Weather" node added by Main (group "weather", same path on every peer) (D-099).
#   Host: runs the schedule (WeatherRules: clear / fog / rain / storm, random lengths) or the state the host forced
#         from the pause menu (request_mode), sends each change to everyone; in a storm it calls lightning: most
#         strikes far away (flash + thunder), some aimed at a player standing outside - a warning on their screen
#         and a glow on the ground, then the strike warn_s later where they stood: damage falls off over radius_m,
#         players under a roof take none. Tells zombies to hear less (hearing_mult) and disc golf to blow harder
#         (storm_wind).
#   Every peer: D-136 wets the surfaces in rain and dries them after (WeatherRules.wet_step -> global shader
#         uniforms wetness / puddles; D-145 hosts AmbientParticles; D-142 `rain` for rain rings on water and puddles); D-137 sets the foliage wind (wind_dir / wind_strength / wind_gust) for the
#         weather. Blends rain / storm / fog levels toward the state, drives Atmosphere.set_weather (clouds, sky,
#         fog, sun, flashes), rain streaks around the camera (not indoors), WeatherSound (rain bed, thunder after the
#         sound's travel time), and draws the bolts.
# D-162: dust storms (state "dust": Atmosphere.set_dust browns sky and fog, strong wind) and, after one, the host may
# call a rare blood-red sunset (_sky_event, sent to everyone and to joiners); clouds roll in storms (Atmosphere);
# ScreenRain runs drops down the screen outside in rain; CharacterWeather soaks / dusts the people you can see.
# D-224: acid storm, radiation storm, tornado, ash fall, snow. The host picks the next weather warn_s ahead and tells everyone (HUD line, sirens, the sky already
# turns: omen); dangerous ones are rare (WeatherRules.weight_of; how long the world has been played and the time since the last one are saved). `air` holds the
# levels of WeatherRules.AIR; children do the rest: WeatherHazards (host: what it does to players), WeatherDead (zombies in it), WeatherFlakes (snow, ash, fallout,
# steam), Tornado (the funnel, its wind), StormSound (sizzle, clicks, siren, roar). Snow and ash that fell go to SeasonDirector, acid puddles to the street shaders.
# Depends on: WeatherHazards, WeatherDead, WeatherFlakes, Tornado, StormSound, HazardRules, TornadoRules, FlashSetting, SeasonDirector (sibling "Season"),
# ScreenRain, CharacterWeather, WeatherRules, WeatherSound, Atmosphere (sibling "Atmosphere"), DropZone.toast (HUD toasts), Player
# (group "players": peer_id, health, is_local).
class_name WeatherDirector
extends Node3D

const ROOF_MASK := 1
const WARN_MAX_S := 90.0
const SNOW_COLOR := Color(0.9, 0.92, 0.95)
const RAIN_COLOR := Color(0.75, 0.8, 0.9, 0.35)
const WHITE_BOLT := Color(0.9, 0.92, 1.0)

static var step_db := 0.0    # D-224: footsteps are this much quieter on snow and ash (Zombie)

var state := "clear"
var mode := "auto"           # "auto" or a forced state (host's pause menu)
var levels := Vector3.ZERO   # (rain, storm, fog) now, blended
var wet := Vector2.ZERO      # D-136 (wetness, puddles) 0..1
var dust := 0.0              # D-162 dust storm 0..1, blended
var air := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])  # D-224 acid, rad, gale, ash, snow (WeatherRules.AIR), blended
var acid_ground := 0.0       # D-224 how strong the acid in the puddles still is
var fallen_snow := 0.0       # D-224 lying on the ground
var fallen_ash := 0.0
var coming := ""             # D-224 the dangerous weather everybody has been warned of ("" = none)
var tornado: Tornado
var hazards: WeatherHazards
var storm_sound: StormSound
var _air_to := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _omen_to := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _look := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _next := ""              # host: picked ahead, "" = not yet
var _age_s := 0.0            # host: how long this world has been played
var _since_danger := INF     # host: seconds since the last dangerous weather ended
var _season: Node
var _acid_sent := -1.0
var _rain_mat: StandardMaterial3D
var _rad_bolt := Color(0.45, 1.0, 0.4)
var _acid_rain := Color(0.6, 0.8, 0.2, 0.5)
var _covered := false
var _any_air := false        # something falls or blows that a roof keeps off
var red_sky := 0.0           # D-162 the red-sunset event 0..1, blended
var _red_left := 0.0         # seconds the red sunset still has
var indoors := false         # D-162 read by ScreenRain (the camera is under a roof)
var _wet_sent := Vector2(-1.0, -1.0)
var _rain_sent := -1.0  # D-142
var _wind_sent := Vector2(-1.0, -1.0)
var _wind_dir_in := 0.0
var _clock_s := 0.0
var _daynight: Node

var _t: Dictionary
var _rng := RandomNumberGenerator.new()
var _left := 0.0             # host: seconds until the next state
var _strike_in := 0.0        # host: seconds until the next lightning
var _flash := 0.0
var _atmos: Node
var _sound: WeatherSound
var _rain: GPUParticles3D
var _bolt: MeshInstance3D
var _bolt_mesh: ImmediateMesh
var _bolt_time := 0.0
var _glow: MeshInstance3D
var _roof_timer := 0.0
var _indoors := false
var _skip: Array[RID] = []


func _ready() -> void:
	add_to_group("weather")
	_t = WeatherRules.tuning()
	_rng.randomize()
	_atmos = get_parent().get_node_or_null("Atmosphere")
	state = str(_t.start)
	_left = WeatherRules.duration_s(state, _rng, _t)
	_strike_in = _rng.randf_range(float(_t.lightning.interval_s[0]), float(_t.lightning.interval_s[1]))
	_rad_bolt = _col(_t.rad_bolt_color)
	_acid_rain = _col(_t.acid_rain_color)
	_sound = WeatherSound.new()
	add_child(_sound)
	_build_rain()
	add_child(AmbientParticles.new())  # D-145 leaves, insects, smoke, breath
	add_child(ScreenRain.new())  # D-162
	add_child(CharacterWeather.new())  # D-162
	storm_sound = StormSound.new()  # D-224
	add_child(storm_sound)
	add_child(WeatherFlakes.new())
	tornado = Tornado.new()
	tornado.name = "Tornado"
	add_child(tornado)
	hazards = WeatherHazards.new()
	hazards.name = "Hazards"  # its RPCs need the same path everywhere
	add_child(hazards)
	add_child(WeatherDead.new())
	_bolt_mesh = ImmediateMesh.new()
	_bolt = MeshInstance3D.new()
	_bolt.mesh = _bolt_mesh
	_bolt.material_override = _unshaded(Color(0.9, 0.92, 1.0), false)
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.visible = false
	add_child(_bolt)
	var torus := TorusMesh.new()
	torus.inner_radius = 3.6
	torus.outer_radius = 4.5
	torus.ring_segments = 4
	_glow = MeshInstance3D.new()
	_glow.mesh = torus
	_glow.material_override = _unshaded(Color(0.65, 0.75, 1.0, 0.55), true)
	_glow.visible = false
	add_child(_glow)
	NetState.on_join(self, _on_peer_connected)  # D-221


# D-162 the current lightning flash 0..1 (ScreenRain).
func flash_level() -> float:
	return _flash


func hearing_mult() -> float:
	return WeatherRules.hearing_mult(levels, _t) * lerpf(1.0, float(_t.cover_ground.hearing), clampf(maxf(fallen_snow, fallen_ash) / 0.4, 0.0, 1.0))


# D-224: nothing solid above this point (a body's feet).
func is_outside(pos: Vector3) -> bool:
	return not _under_roof(pos)


func storm_wind(wind: Vector2, rng: RandomNumberGenerator) -> Vector2:
	return WeatherRules.storm_wind(wind, levels.y, rng, _t)


# --- host ---------------------------------------------------------------------------------------

# Host's pause menu: "auto" or a state to hold.
@rpc("any_peer", "call_local", "reliable")
func request_mode(new_mode: String) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() not in [0, 1, multiplayer.get_unique_id()]:
		return
	if new_mode != "auto" and not (_t.states as Dictionary).has(new_mode):
		return
	mode = new_mode
	var next := state if new_mode == "auto" else new_mode
	_next = ""
	_left = WeatherRules.duration_s(next, _rng, _t)
	_set_state.rpc(next, mode)


func _host_tick(delta: float) -> void:
	if get_tree().get_first_node_in_group("players") != null:
		_age_s += delta
		_since_danger = 0.0 if WeatherRules.is_danger(state, _t) else _since_danger + delta
	if mode == "auto":
		_left -= delta
		if _next == "" and _left <= WARN_MAX_S:  # D-224 picked ahead, so there is time to warn
			_next = WeatherRules.pick_next(state, _rng, _t, {"age_s": _age_s + _left, "since_danger_s": _since_danger + _left,
				"night": _daynight.night() if _daynight else 0.0, "season": _season_now()})
		if _next != "" and coming == "" and WeatherRules.warn_s(_next, _t) > 0.0 and _left <= WeatherRules.warn_s(_next, _t):
			_warn_all.rpc(_next)
		if _left <= 0.0:
			var next := _next
			_next = ""
			_left = WeatherRules.duration_s(next, _rng, _t)
			_set_state.rpc(next, mode)
	if state == "tornado" and mode != "auto" and not tornado.is_going():  # held by the host: another one comes
		_host_tornado()
	if levels.y < 0.6:
		return
	_strike_in -= delta
	if _strike_in > 0.0:
		return
	var l: Dictionary = _t.lightning
	_strike_in = _rng.randf_range(float(l.interval_s[0]), float(l.interval_s[1]))
	var outside: Array[Node3D] = []
	for p in get_tree().get_nodes_in_group("players"):
		if "peer_id" in p and not p.health.is_dead() and not _under_roof((p as Node3D).global_position):
			outside.append(p)
	if not outside.is_empty() and _rng.randf() < float(l.near_chance):
		var target: Node3D = outside[_rng.randi() % outside.size()]
		var off: Array = l.offset_m
		var at := target.global_position + Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU) * _rng.randf_range(float(off[0]), float(off[1]))
		_warn.rpc(at, int(target.peer_id))
		get_tree().create_timer(float(l.warn_s)).timeout.connect(_host_strike.bind(at))
		return
	var who: Node3D = get_tree().get_first_node_in_group("local_player")
	var any_players := get_tree().get_nodes_in_group("players")
	if not any_players.is_empty():
		who = any_players[_rng.randi() % any_players.size()]
	if who == null:
		return
	var fd: Array = l.far_dist_m
	var far := who.global_position + Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU) * _rng.randf_range(float(fd[0]), float(fd[1]))
	_strike.rpc(far)


func _host_strike(at: Vector3) -> void:
	_strike.rpc(at)
	for p in get_tree().get_nodes_in_group("players"):
		if not "peer_id" in p or p.health.is_dead():
			continue
		var pos := (p as Node3D).global_position
		var dmg := WeatherRules.strike_damage(Vector2(pos.x - at.x, pos.z - at.z).length(), _t)
		if dmg > 0.0 and not _under_roof(pos):
			p.health.apply_damage(dmg, 0)


# Something solid (not a tree) within roof_check_m above head height.
func _under_roof(pos: Vector3) -> bool:
	var from := pos + Vector3.UP * 1.8
	var to := from + Vector3.UP * float(_t.lightning.roof_check_m)
	var space := get_world_3d().direct_space_state
	for i in 4:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, ROOF_MASK, _skip))
		if hit.is_empty():
			return false
		if hit.collider is CollisionObject3D and (hit.collider as Node).name == "Colliders":  # trees are no shelter
			_skip.append((hit.collider as CollisionObject3D).get_rid())
			continue
		return true
	return false


func _on_peer_connected(peer: int) -> void:
	if multiplayer.is_server():
		_set_state.rpc_id(peer, state, mode)
		if coming != "":
			_warn_all.rpc_id(peer, coming)
		_catch_up.rpc_id(peer, levels, air, wet, Vector3(acid_ground, fallen_snow, fallen_ash))
		if tornado.is_going():
			_tornado_go.rpc_id(peer, tornado.plan, tornado.elapsed)
		if _red_left > 0.0:
			_sky_event.rpc_id(peer, _red_left)


# --- every peer -----------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _set_state(new_state: String, new_mode: String) -> void:
	if multiplayer.is_server() and state == "dust" and new_state != "dust":  # D-162 a dust storm just ended
		var d: Dictionary = _t.get("dust", {})
		if _rng.randf() < float(d.get("red_sunset_chance", 0.0)):
			_sky_event.rpc(float(d.get("red_sunset_s", 1500.0)))
	var changed := new_state != state
	if changed:
		_say(state, "end")
		_say(new_state, "start")
	state = new_state
	mode = new_mode
	coming = ""
	_air_to = WeatherRules.air_levels(state, _t)
	_omen_to.fill(0.0)
	if new_state != "clear":
		_sound.prepare()
	storm_sound.prepare(new_state)
	if new_state != "tornado":
		tornado.lift()
	elif multiplayer.is_server() and changed:
		_host_tornado()


# D-224: it is coming (warn_s before it starts): a line on the HUD, the sky begins to turn, sirens for a tornado.
@rpc("authority", "call_local", "reliable")
func _warn_all(next: String) -> void:
	coming = next
	_omen_to = WeatherRules.air_levels(next, _t)
	storm_sound.prepare(next)
	_say(next, "warn")


# D-224 a joiner's sky, puddles and snow are where everybody else's are.
@rpc("authority", "call_remote", "reliable")
func _catch_up(now: Vector3, air_now: PackedFloat32Array, wet_now: Vector2, ground: Vector3) -> void:
	levels = now
	if air_now.size() == air.size():
		air = air_now
	wet = wet_now
	acid_ground = ground.x
	fallen_snow = ground.y
	fallen_ash = ground.z


@rpc("authority", "call_local", "reliable")
func _tornado_go(plan: PackedFloat32Array, elapsed: float) -> void:
	tornado.begin(plan, elapsed)
	if state != "tornado":  # he joined while it was going back up
		tornado.lift()


# Host: where it comes down and which way it goes: past somebody who is outdoors, never near the bunker.
func _host_tornado() -> void:
	var t: Dictionary = HazardRules.tuning().tornado
	var near := Vector2.ZERO
	var out := false
	for p: Node3D in get_tree().get_nodes_in_group("players"):
		var here := not _under_roof(p.global_position)
		if (here and not out) or (here == out and _rng.randf() < 0.5):
			near = Vector2(p.global_position.x, p.global_position.z)
			out = here
	var home := get_tree().root.find_child("bonk_bunker", true, false) as Node3D
	var bunker := Vector2(home.global_position.x, home.global_position.z) if home else Vector2(-41.8, 0.4)
	var away := float(t.new_world_bunker_m if _age_s < float(t.new_world_min) * 60.0 else t.bunker_m)
	_tornado_go.rpc(TornadoRules.plan(_rng, near, bunker, away, t), 0.0)


func _season_now() -> String:
	if _season == null:
		_season = get_parent().get_node_or_null("Season")
	return str(_season.season) if _season else ""


func _say(about: String, when: String) -> void:
	var line := str((HazardRules.tuning().say.get(about, {}) as Dictionary).get(when, ""))
	if line != "":
		DropZone.toast(self, line, 6.0)


# --- save (D-224) ---------------------------------------------------------------------------------

func host_save_state() -> Dictionary:
	return {"age_s": _age_s, "since_danger_s": minf(_since_danger, 1.0e9), "snow": fallen_snow, "ash": fallen_ash}


func host_load_state(saved: Variant) -> void:
	var d: Dictionary = saved if typeof(saved) == TYPE_DICTIONARY else {}
	_age_s = float(d.get("age_s", 0.0))
	_since_danger = float(d.get("since_danger_s", 1.0e9))
	fallen_snow = float(d.get("snow", 0.0))
	fallen_ash = float(d.get("ash", 0.0))
	_next = ""


# D-162 the host's rare sky event: a blood-red sunset for the next `seconds`.
@rpc("authority", "call_local", "reliable")
func _sky_event(seconds: float) -> void:
	_red_left = seconds


@rpc("authority", "call_local", "reliable")
func _warn(at: Vector3, peer: int) -> void:
	_glow.global_position = at + Vector3.UP * 0.1
	_glow.visible = true
	get_tree().create_timer(float(_t.lightning.warn_s)).timeout.connect(func() -> void: _glow.visible = false)
	if peer == multiplayer.get_unique_id():
		DropZone.toast(self, "Your hair stands up... LIGHTNING! Get under a roof!", 2.0)


@rpc("authority", "call_local", "reliable")
func _strike(at: Vector3) -> void:
	_sound.prepare()
	var cam := get_viewport().get_camera_3d()
	var dist := cam.global_position.distance_to(at) if cam else 500.0
	_flash = clampf(1.2 - dist / 900.0, 0.25, 1.0)
	_draw_bolt(at)
	_sound.thunder(dist, float(_t.lightning.sound_speed_mps))


func _process(delta: float) -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_host_tick(delta)
	var to := WeatherRules.levels(state, _t)
	if coming != "":  # D-224 the omen: clouds and colour, no rain yet
		var next := WeatherRules.levels(coming, _t)
		to = to.max(Vector3(0.0, next.y, next.z) * float(_t.danger.omen))
	levels = WeatherRules.blend(levels, to, delta, _t)
	var step := delta / float(_t.blend_seconds)
	for i in air.size():
		air[i] = move_toward(air[i], _air_to[i], step)
		_look[i] = move_toward(_look[i], maxf(_air_to[i], _omen_to[i] * float(_t.danger.omen)), step)
	_surfaces(delta)
	_flash = maxf(0.0, _flash - delta * 2.5)
	dust = move_toward(dust, WeatherRules.dust_level(state, _t), delta / float(_t.blend_seconds))
	_red_left = maxf(0.0, _red_left - delta)
	red_sky = move_toward(red_sky, 1.0 if _red_left > 0.0 else 0.0, delta / 30.0)
	if _flash > 0.0 and FlashSetting.reduced():
		_flash = minf(_flash, float(_t.calm_flash))
	if _atmos and _atmos.has_method("set_weather"):
		var bolt := WHITE_BOLT.lerp(_rad_bolt, air[1])
		if air[1] > 0.0 and _bolt.visible:
			(_bolt.material_override as StandardMaterial3D).albedo_color = bolt
		_atmos.set_air(_look, bolt)
		_atmos.set_weather(levels.x, levels.y, levels.z, _flash)
		_atmos.set_dust(dust)
		_atmos.set_red_sky(red_sky)
	_bolt_time -= delta
	if _bolt.visible and _bolt_time <= 0.0:
		_bolt.visible = false
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_roof_timer -= delta
	if _roof_timer <= 0.0:
		_roof_timer = 0.5
		_any_air = levels.x > 0.01 or air[0] + air[1] + air[2] + air[3] + air[4] > 0.01
		_indoors = _any_air and _under_roof(cam.global_position - Vector3.UP * 1.6)
		indoors = _indoors
		var lean := 0.05 + levels.y * 0.12 + air[2] * 0.4  # D-224 a gale drives the rain sideways
		var from := WeatherRules.wind_dir(_clock_s, _t)
		if levels.x > 0.01:  # D-224 green in acid; drops are no lamps at night
			var lit := lerpf(0.35, 1.0, float(_atmos.lit)) if _atmos else 1.0
			var c := RAIN_COLOR.lerp(_acid_rain, air[0])
			_rain_mat.albedo_color = Color(c.r * lit, c.g * lit, c.b * lit, c.a)
		(_rain.process_material as ParticleProcessMaterial).direction = Vector3(from.x * lean, -1.0, from.y * lean)
	_rain.global_position = cam.global_position + Vector3.UP * float(_t.rain.height_m) * 0.5
	_rain.amount_ratio = 0.0 if _indoors else levels.x
	_rain.emitting = levels.x > 0.01 and not _indoors
	_sound.set_rain(levels.x, _indoors)


# D-136 / D-137: global shader uniforms, only re-sent when they move (no per-frame work for the GPU side).
func _surfaces(delta: float) -> void:
	if _daynight == null:
		_daynight = get_parent().get_node_or_null("DayNight")
	var sun: float = 1.0 - (_daynight.night() if _daynight else 0.0)
	wet = WeatherRules.wet_step(wet, levels.x, sun, delta, _t)
	if absf(wet.x - _wet_sent.x) > 0.002 or absf(wet.y - _wet_sent.y) > 0.002:
		_wet_sent = wet
		RenderingServer.global_shader_parameter_set("wetness", wet.x)
		RenderingServer.global_shader_parameter_set("puddles", wet.y)
	if absf(levels.x - _rain_sent) > 0.01 or (levels.x == 0.0 and _rain_sent != 0.0):  # D-142 rain rings
		_rain_sent = levels.x
		RenderingServer.global_shader_parameter_set("rain", levels.x)
	acid_ground = HazardRules.acid_left(acid_ground, air[0], delta, HazardRules.tuning())  # D-224
	if absf(acid_ground - _acid_sent) > 0.01 or (acid_ground == 0.0 and _acid_sent != 0.0):
		_acid_sent = acid_ground
		RenderingServer.global_shader_parameter_set("acid", acid_ground)
	if air[3] + air[4] + fallen_snow + fallen_ash > 0.0 or _covered:
		_ground_cover(delta)
	var wind := WeatherRules.wind_for(levels, _t)
	if dust > 0.001:  # D-162 a dust storm blows hard
		var dw: Array = _t.get("dust", {}).get("wind", [0.85, 0.9])
		wind = wind.lerp(Vector2(dw[0], dw[1]), dust)
	if absf(wind.x - _wind_sent.x) > 0.005 or absf(wind.y - _wind_sent.y) > 0.005:
		_wind_sent = wind
		RenderingServer.global_shader_parameter_set("wind_strength", wind.x)
		RenderingServer.global_shader_parameter_set("wind_gust", wind.y)
	_clock_s += delta
	_wind_dir_in -= delta
	if _wind_dir_in <= 0.0:  # the direction turns slowly: once a second is plenty
		_wind_dir_in = 1.0
		RenderingServer.global_shader_parameter_set("wind_dir", WeatherRules.wind_dir(_clock_s, _t))


# D-224: snow and ash settle and go again; the season's shaders show it.
func _ground_cover(delta: float) -> void:
	var g: Dictionary = _t.cover_ground
	fallen_snow = WeatherRules.settle(fallen_snow, air[4], float(g.snow_max), delta, _t)
	fallen_ash = WeatherRules.settle(fallen_ash, air[3], float(g.ash_max), delta, _t)
	if _season == null:
		_season = get_parent().get_node_or_null("Season")
		if _season == null:
			return
	var most := maxf(fallen_snow, fallen_ash)
	_covered = most > 0.0
	step_db = float(g.step_db) * clampf(most / 0.35, 0.0, 1.0)
	_season.set_weather_cover(most, SNOW_COLOR.lerp(_col(g.ash_color), fallen_ash / maxf(fallen_snow + fallen_ash, 0.001)))


func _col(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]), float(c[3]) if c.size() > 3 else 1.0)


func _build_rain() -> void:
	var r: Dictionary = _t.rain
	_rain = GPUParticles3D.new()
	_rain.amount = int(r.max_particles)
	_rain.lifetime = float(r.height_m) / float(r.fall_mps) * 1.6
	_rain.visibility_aabb = AABB(Vector3(-r.area_m, -r.height_m, -r.area_m), Vector3(r.area_m * 2, r.height_m * 2, r.area_m * 2))
	_rain.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(float(r.area_m), 0.5, float(r.area_m))
	pm.direction = Vector3(0.05, -1, 0)
	pm.spread = 3.0
	pm.initial_velocity_min = float(r.fall_mps)
	pm.initial_velocity_max = float(r.fall_mps) * 1.15
	pm.gravity = Vector3.ZERO
	pm.particle_flag_align_y = true
	_rain.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.015, 0.55)
	var mat := _unshaded(RAIN_COLOR, true)
	_rain_mat = mat
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA  # D-224 no posts of light when a drop falls past the lens
	mat.distance_fade_min_distance = 0.8
	mat.distance_fade_max_distance = 3.0
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.billboard_keep_scale = true
	quad.material = mat
	_rain.draw_pass_1 = quad
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.top_level = true
	add_child(_rain)


func _draw_bolt(at: Vector3) -> void:
	_bolt_mesh.clear_surfaces()
	_bolt_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var p := at + Vector3(_rng.randf_range(-20, 20), 260.0, _rng.randf_range(-20, 20))
	var steps := 14
	for i in steps:
		var f := float(i + 1) / steps
		var q := p.lerp(at, 1.0 / (steps - i)) + Vector3(_rng.randf_range(-6, 6), 0, _rng.randf_range(-6, 6)) * (1.0 - f)
		if i == steps - 1:
			q = at
		for w in 3:  # three strands for a thicker look
			var o := Vector3(w * 0.25, 0, -w * 0.2)
			_bolt_mesh.surface_add_vertex(p + o)
			_bolt_mesh.surface_add_vertex(q + o)
		if _rng.randf() < 0.3 and i < steps - 3:  # a fork
			_bolt_mesh.surface_add_vertex(q)
			_bolt_mesh.surface_add_vertex(q + Vector3(_rng.randf_range(-25, 25), -_rng.randf_range(10, 30), _rng.randf_range(-25, 25)))
		p = q
	_bolt_mesh.surface_end()
	_bolt.visible = true
	_bolt_time = 0.18


func _unshaded(col: Color, alpha: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
