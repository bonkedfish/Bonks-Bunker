# ClubFloor - D-201 / D-216 brings Sweet Sensations to life around the local player: music from the street on (ClubMusic), the light show
# (ClubLights), the dancers (ClubDancers) and the crowd (ClubCrowd), each built when you come near and dropped when you leave, one body
# at a time. Placed by the landmark (tools/landmarks/bar_building.gd) with club_id = data/club/<club_id>.json.
# Presentation only: everything follows the world clock, so it is the same on every peer without traffic. yaw 0 = facing the street (local -z).
# Depends on: ClubMusic, ClubLights, ClubDancers, ClubCrowd, ClubWear (D-217), DataLoader, data/club/music.json.
class_name ClubFloor
extends Node3D

@export var club_id := "sweet_sensations"

var music: ClubMusic
var lights: ClubLights
var dancers: ClubDancers
var crowd: ClubCrowd
var _cfg: Dictionary = {}
var _tracks: Dictionary = {}
var _wear: Dictionary = {}
var _wait := 0
var _outside := INF


const SHADERS := ["res://shaders/club_led.gdshader", "res://shaders/club_ball.gdshader", "res://shaders/club_dots.gdshader",
	"res://shaders/club_haze.gdshader", "res://shaders/club_beam.gdshader", "res://shaders/club_laser.gdshader"]
var _files: AheadLoader  # D-216 read in the background from 90 m on


func _ready() -> void:
	add_to_group("club_floors")


# D-221 LandmarkLooks loaded the room's meshes again: their materials start without the wear.
func looks_shown() -> void:
	if not _cfg.is_empty():
		ClubWear.dress(get_parent(), _wear)


func _process(delta: float) -> void:
	var me := get_tree().get_first_node_in_group("local_player") as Node3D
	if me == null:
		return
	var p := to_local(me.global_position)
	var eyes := _ears(p)
	_outside = minf(_from_walls(p), _from_walls(eyes))
	if _cfg.is_empty():
		if _outside > 90.0 or not LandmarkLooks.shown(get_parent()):
			return
		_cfg = DataLoader.load_json("res://data/club/%s.json" % club_id)
		_tracks = DataLoader.load_json("res://data/club/music.json")
		if _cfg.is_empty() or _tracks.is_empty():
			set_process(false)
			return
		_wear = ClubWear.read(_cfg)  # D-217
		ClubWear.dress(get_parent(), _wear)
		_files = AheadLoader.new(ClubMusic.files(_tracks) + SHADERS)
	if not _files.is_ready():
		return
	var near: Dictionary = _cfg.near
	music = _keep(music, float(near.music_m), _make_music) as ClubMusic
	if music == null:
		for part: Node in [lights, dancers, crowd]:
			if part:
				part.queue_free()
		lights = null
		dancers = null
		crowd = null
		return
	music.tick(delta, eyes)
	lights = _keep(lights, float(near.lights_m), _make_lights) as ClubLights
	if lights:
		lights.tick(delta, music.clock)
	dancers = _keep(dancers, float(near.people_m), _make_dancers) as ClubDancers
	crowd = _keep(crowd, float(near.people_m), _make_crowd) as ClubCrowd
	if dancers:
		_wait -= 1
		if _wait <= 0:
			_wait = 5
			dancers.build_next()
		dancers.tick(delta, music.clock, eyes)
	if crowd:
		crowd.tick(delta, music.clock, me, to_global(eyes))


static func _from_walls(p: Vector3) -> float:
	return Vector3(maxf(absf(p.x) - 11.0, 0.0), 0.0, maxf(absf(p.z) - 15.0, 0.0)).length()


func _ears(p: Vector3) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	return to_local(cam.global_position) if cam else p + Vector3.UP * 1.6


# Makes a part when you come within `near` of the walls, frees it 12 m past that.
func _keep(part: Node, near: float, make: Callable) -> Node:
	if part == null and _outside < near and _wait <= 0:
		_wait = 3  # parts come one after the other
		return make.call()
	if part and _outside > near + 12.0:
		part.queue_free()
		return null
	if part == null:
		_wait -= 1
	return part


func _make_music() -> Node:
	var m := ClubMusic.new()
	m.position = Vector3(0, 2.0, 2.0)
	add_child(m)
	m.setup(_cfg.sound, _tracks)
	CharacterAnimator.warm_clips(ClubDancers.MODELS, true)
	ClubCrowd.warm(_cfg)  # their bodies are read and fitted in the background from here on
	return m


func _make_lights() -> Node:
	var l := ClubLights.new()
	add_child(l)
	l.setup(_cfg.lights, get_parent())
	ClubWear.show_strength(l, float(_wear.strength))  # the LED screens
	return l


func _make_dancers() -> Node:
	var d := ClubDancers.new()
	add_child(d)
	d.setup(_cfg.dancers)
	return d


func _make_crowd() -> Node:
	var c := ClubCrowd.new()
	add_child(c)
	c.setup(_cfg, music)
	return c


func dance_count() -> int:
	return dancers.count() if dancers else 0
