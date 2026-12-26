# GymBox - the gym of Kearney High without the rest of the school, for tests and pictures (D-218): slab, plain outer walls with the same doors,
# roof, KhsGym inside, saved to tests/_look/gym_only.scn (same frame as the school). Run the scene to write it, or call build().
# Depends on: tools/landmarks/khs_gym.gd, LandmarkKit.
extends Node

const OUT := "res://tests/_look/gym_only.scn"
const Gym := preload("res://tools/landmarks/khs_gym.gd")


func _ready() -> void:
	print(build())
	get_tree().quit()


static func build() -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var k := LandmarkKit.new("KearneyHigh", {"shell": {"texture": "brick_red", "tile_m": 2.0, "color": [0.8, 0.68, 0.6]}})
	k.block(Vector3(-97, -2, 40), Vector3(-46, 0.12, 122), "shell")
	k.block(Vector3(-97, 10.2, 40), Vector3(-51, 10.6, 122), "shell")
	k.block(Vector3(-97.15, -2, 39.85), Vector3(-50.85, 10.2, 40.15), "shell")
	k.block(Vector3(-97.15, -2, 121.85), Vector3(-50.85, 10.2, 122.15), "shell")
	var at := 40.0
	for z: float in [60.0, 105.0, 124.0]:
		k.block(Vector3(-51.15, 0, at), Vector3(-50.85, 10.2, minf(z - 1.5, 122.0)), "shell")
		k.block(Vector3(-51.15, 2.42, z - 1.5), Vector3(-50.85, 10.2, minf(z + 1.5, 122.5)), "shell")
		at = z + 1.5
	k.block(Vector3(-97.15, 0, 40), Vector3(-96.85, 6.6, 114.5), "shell")
	k.block(Vector3(-97.15, 0, 117.5), Vector3(-96.85, 6.6, 122), "shell")
	k.block(Vector3(-97.15, 2.62, 114.5), Vector3(-96.85, 6.6, 117.5), "shell")
	k.block(Vector3(-97.15, 8.8, 40), Vector3(-96.85, 10.2, 122), "shell")
	at = 40.0
	for z: float in [46, 54, 62, 70, 78, 86, 94, 102, 110, 123.5]:
		k.block(Vector3(-97.15, 6.6, at), Vector3(-96.85, 8.8, z - 1.5), "shell")
		at = z + 1.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 2702
	Gym.build(k, {}, rng)
	var boss := Marker3D.new()
	boss.name = "khs_gym_boss"
	boss.position = Vector3(-74, 0.17, 81)
	boss.set_meta("enemy", "hunter_conner")
	boss.set_meta("requires", "hunter_fight")
	boss.add_to_group("lair_spawns", true)
	k.root.add_child(boss)
	return k.save(OUT)
