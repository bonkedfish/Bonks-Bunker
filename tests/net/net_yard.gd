# NetYard - a small co-op world for the net tests: flat ground with walls, navmesh, clock, combat, both enemy pools, players (D-221 N).
# The same nodes with the same names as Main, so RPC paths and ids are the game's. Depends on: the game's scripts, BotPlayer.
class_name NetYard
extends Node3D

const PLAYER := preload("res://scenes/player.tscn")
const HALF := 700.0


class Ground extends Node3D:  # stands in for WorldStreamer: everything is loaded, nothing spawns by itself
	var want_near := {}
	var near_loaded := {}
	var holes := {}   # cells this peer "has not loaded"
	var grid := self

	func has_index() -> bool:
		return false

	func cell_of(p: Vector3) -> Vector2i:
		return Vector2i(floori(p.x / 256.0), floori(p.z / 256.0))

	func is_loaded(c: Vector2i) -> bool:
		return not holes.has(c)

	func settled_at(p: Vector3) -> bool:
		return is_loaded(cell_of(p))


var players: Node3D
var ground: Ground
var walls: Array[AABB] = []


func build() -> void:
	name = "Main"
	var clock := Node.new()
	if FileAccess.get_file_as_string("res://scripts/net/net_clock.gd").contains("$Sync"):  # the clock before D-221
		var cs := MultiplayerSynchronizer.new()
		cs.name = "Sync"
		cs.replication_interval = 0.05
		cs.replication_config = SceneReplicationConfig.new()
		cs.replication_config.add_property(NodePath(".:net_tick"))
		clock.add_child(cs)
	_named("NetClock", "res://scripts/net/net_clock.gd", "net_clock", clock)
	_named("Tracers", "res://scripts/fx/tracer_pool.gd", "tracers")
	_named("Combat", "res://scripts/combat/combat_world.gd", "combat_world")
	ground = Ground.new()
	ground.name = "World"
	ground.add_to_group("world_streamer")
	add_child(ground)
	_floor()
	_named("Zombies", "res://scripts/ai/zombie_director.gd", "zombie_director")
	_named("Lairs", "res://scripts/ai/lair_director.gd", "lair_director")
	players = Node3D.new()
	players.name = "Players"
	add_child(players)
	var sp := MultiplayerSpawner.new()
	sp.name = "PlayerSpawner"
	sp.spawn_function = _make_player
	add_child(sp)
	sp.spawn_path = sp.get_path_to(players)


func spawn_player(id: int, at: Vector3) -> Node3D:
	return $PlayerSpawner.spawn([id, at])


func _make_player(d: Array) -> Node:
	var p := PLAYER.instantiate()
	p.set_script(load("res://tests/net/bot_player.gd"))
	p.name = str(d[0])
	p.position = d[1]
	p.net_position = d[1]
	return p


func player(id: int) -> Node3D:
	return players.get_node_or_null(str(id)) as Node3D


# Host: wake the i-th street zombie as `type` at `at`.
func wake(i: int, type: String, at: Vector3) -> Node:
	var z: Node = $Zombies.get_node("Zombie%d" % i)
	z.net_enemy = type
	z.activate(at)
	return z


func _named(n: String, script: String, group: String, node: Node = Node3D.new()) -> void:
	node.name = n
	node.set_script(load(script))
	node.add_to_group(group)
	add_child(node)


func _floor() -> void:
	_box(Vector3(HALF * 2, 1, HALF * 2), Vector3(0, -0.5, 0))
	var reg := NavigationRegion3D.new()
	var nm := NavigationMesh.new()
	nm.vertices = PackedVector3Array([Vector3(-HALF, 0, -HALF), Vector3(-HALF, 0, HALF), Vector3(HALF, 0, HALF), Vector3(HALF, 0, -HALF)])
	nm.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	reg.navigation_mesh = nm
	add_child(reg)


func _box(size: Vector3, at: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	b.position = at
	add_child(b)
