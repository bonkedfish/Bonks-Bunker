# GymBoard - the scoreboard over the centre circle of the gym (D-218): a steel cube on chains, four faces with a clock that counts for the
# fight. States from DetentionFight: 0 hangs, 1 about to fall (shakes, sparks, a ring on the floor), then down in fall_s, 2 lies on the floor
# (solid). Node origin = floor under it. Placed by tools/landmarks/khs_gym.gd as "GymBoard". Depends on: GymLook, SignMaker (font), DetentionFight.
class_name GymBoard
extends StaticBody3D

var _fight: Node
var _cube: Node3D
var _chains: MeshInstance3D
var _clock: Array[Label3D] = []
var _names: Array[Label3D] = []
var _state := 0
var _t := 0.0
var _shown := ""
var _shape: CollisionShape3D


func _ready() -> void:
	add_to_group("no_merge")
	collision_layer = 1
	collision_mask = 0
	var g := DataLoader.load_json("res://data/landmarks/khs_gym.json")
	var b: Dictionary = g.board
	var half := float(b.half)
	var h := float(b.height)
	set_meta("hang", float(b.hang_y) - float(g.floor_y))
	_shape = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(half * 2.0, h, half * 2.0)
	_shape.shape = bs
	_shape.position.y = h * 0.5
	_shape.disabled = true
	add_child(_shape)
	_cube = Node3D.new()
	_cube.position.y = float(get_meta("hang"))
	add_child(_cube)
	var paint := GymLook.mat("metal_panel", Color(0.10, 0.14, 0.30), 1.6, 0.75, 0.35, true)
	var frame := GymLook.mat("metal_panel", Color(0.78, 0.6, 0.2), 1.2, 0.7, 0.5, true)
	var glass := GymLook.mat("", Color(0.012, 0.012, 0.014), 1.0, 0.18, 0.1, true)
	var p := GymLook.Parts.new()
	p.box(Vector3(0, h * 0.5, 0), Vector3(half * 2.0 - 0.1, h - 0.06, half * 2.0 - 0.1), paint)
	for y: float in [0.05, h - 0.05]:
		for k in 4:
			var turn := Basis(Vector3.UP, k * PI * 0.5)
			p.box(turn * Vector3(0, y, half - 0.03), Vector3(half * 2.0, 0.12, 0.12), frame, Vector3(0, k * 90.0, 0))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			p.box(Vector3(x * (half - 0.03), h * 0.5, z * (half - 0.03)), Vector3(0.13, h, 0.13), frame)
	for k in 4:
		var turn := Basis(Vector3.UP, k * PI * 0.5)
		p.box(turn * Vector3(0, h * 0.62, half - 0.03), Vector3(1.9, 0.8, 0.05), glass, Vector3(0, k * 90.0, 0))
		for x: float in [-1.42, 1.42]:
			p.box(turn * Vector3(x, h * 0.62, half - 0.03), Vector3(0.72, 0.62, 0.05), glass, Vector3(0, k * 90.0, 0))
		p.box(turn * Vector3(0, h * 0.2, half - 0.03), Vector3(3.7, 0.46, 0.04), GymLook.mat("plaster_wall", Color(0.82, 0.78, 0.66), 1.0, 0.8, 0.0, true), Vector3(0, k * 90.0, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = p.mesh()
	_cube.add_child(mi)
	for k in 4:
		var turn := Basis(Vector3.UP, k * PI * 0.5)
		_clock.append(_label(turn, Vector3(0, h * 0.62, half + 0.005), "bebas", 210, Color(1.0, 0.22, 0.06)))
		for side: Array in [[-1.42, "22", "COLLECTED"], [1.42, "25", "QUOTA"]]:
			var n := _label(turn, Vector3(side[0], h * 0.62, half + 0.005), "bebas", 130, Color(1.0, 0.5, 0.07))
			n.text = side[1]
			_names.append(n)
			var tape := _label(turn, Vector3(float(side[0]) * 0.72, h * 0.2, half + 0.005), "marker", 72, Color(0.3, 0.03, 0.03))
			tape.text = side[2]
			tape.shaded = true
	_chains = MeshInstance3D.new()
	var c := GymLook.Parts.new()
	var steel := GymLook.mat("metal_panel", Color(0.35, 0.35, 0.36), 0.6, 0.6, 0.8)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			c.tube(Vector3(x * half * 0.8, 0, z * half * 0.8), Vector3(x * half * 0.55, float(g.roof_y) - float(b.hang_y) - h - 1.2, z * half * 0.55), 0.025, steel, 6)
	_chains.mesh = c.mesh()
	_chains.position.y = float(get_meta("hang")) + h
	add_child(_chains)


func setup(fight: Node) -> void:
	_fight = fight


# since: how long that has been so (a peer that joins in the middle).
func show_state(state: int, since: float) -> void:
	if state == _state:
		return
	_state = state
	_t = since
	_shape.set_deferred("disabled", state != 2)
	if state == 0:
		_cube.position = Vector3(0, float(get_meta("hang")), 0)
		_cube.rotation = Vector3.ZERO
	elif state == 2:
		_cube.position = Vector3.ZERO
		_cube.rotation = Vector3(deg_to_rad(2.5), deg_to_rad(7.0), deg_to_rad(-3.0))
	_chains.scale.y = 1.0 if state != 2 else 0.6


func _process(delta: float) -> void:
	if _fight == null:
		return
	_t += delta
	if _state == 1:
		var fight_t: Dictionary = _fight.t.board
		var fall := _t - float(fight_t.warn_s)
		if fall < 0.0:
			var k := clampf(_t / float(fight_t.warn_s), 0.0, 1.0)
			_cube.rotation = Vector3(sin(_t * 9.0) * 0.012, 0.0, sin(_t * 7.3) * 0.02) * k + Vector3(0, 0, 0.06 * smoothstep(0.55, 0.6, k))
		else:
			var k := clampf(fall / float(fight_t.fall_s), 0.0, 1.0)
			_cube.position.y = lerpf(float(get_meta("hang")), 0.0, k * k)
	var text := _time()
	if text != _shown:
		_shown = text
		for l in _clock:
			l.text = text
		for l in _names:
			l.visible = int(_fight.stage) != HunterFightRules.Stage.OVER


func _time() -> String:
	var s := 0
	match int(_fight.stage):
		HunterFightRules.Stage.SNIPE:
			s = int(_fight.stage_t)
		HunterFightRules.Stage.DARK, HunterFightRules.Stage.CUT:
			s = ceili(_fight.clock)
		HunterFightRules.Stage.BOARD, HunterFightRules.Stage.BRAWL:
			return "00:00" if fmod(_t, 1.4) < 1.0 else ""
		HunterFightRules.Stage.OVER:
			return ""
		_:
			return "LATE"
	return "%02d:%02d" % [s / 60, s % 60]


func _label(turn: Basis, at: Vector3, font: String, size: int, color: Color) -> Label3D:
	var l := Label3D.new()
	l.font = SignMaker.font(font)
	l.font_size = size
	l.pixel_size = 0.0042
	l.outline_size = 0
	l.double_sided = false
	l.modulate = color
	l.transform = Transform3D(turn, turn * at)
	l.visibility_range_end = 95.0
	_cube.add_child(l)
	return l
