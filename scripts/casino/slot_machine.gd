# SlotMachine - D-200 a three-reel slot machine (CasinoTable with one seat): sit (E), press Spin; the host takes the
# bet, SlotsRules picks the stops and pays the paytable onto the inventory; every peer spins the reels to those
# stops (left to right, spin_seconds each) on the cabinet's reel window (shaders/slot_reel.gdshader over a strip
# texture built once from assets/casino/slots.png in the data's strip order), with a light and a chime on a win.
# D-216: some machines have a guest (casino_people.json "slots") who plays them - reels turn, only to look at - until a player
# sits down; whoever wins reacts, and a jackpot turns heads all over the floor.
# Depends on: CasinoTable, CasinoKit, CasinoMesh, SlotCabinet (the room's; else a plain box), CrowdStage, SlotsRules, Sfx.
class_name SlotMachine
extends CasinoTable

const SYMS := ["cherry", "lemon", "bar", "bell", "seven", "loper"]

const CABINET := "res://scripts/casino/slot_cabinet.gd"

static var _mesh: ArrayMesh
static var _strip_mat: ShaderMaterial

var state: Dictionary = {"stops": [0, 7, 13], "spin": 0, "win": 0, "msg": ""}
var _t: Dictionary
var _rng := RandomNumberGenerator.new()
var _busy := 0.0
var _reels: Array[MeshInstance3D] = []
var _pos := PackedFloat32Array([0.0, 7.0, 13.0])
var _anim := {}             # reel -> [from, to, t, seconds]
var _shown_spin := 0
var _light: MeshInstance3D
var _label: Label3D
var _cabinet: MeshInstance3D
var _flash := 0.0
var _guest := -1            # index in crowd
var _guest_in := 4.0        # s until the guest presses again
var _demo_win := -1         # the guest's own result (-1 = the shown spin is a player's)
var _pay := []              # host: [peer, chips] paid when the last reel stops


func _seat_points() -> Array:
	return [Vector3(0, 0, 0.75)]


func _sitter(_i: int) -> Dictionary:
	return {"pos": Vector3(0, 0, 0.8), "yaw": 0.0, "seat_h": 0.66, "foot_h": 0.22, "table_h": 0.87, "table_ahead": 0.46, "act": "sit_slot",
		"aim": Vector3(0, 1.2, 0.14), "gaze": Vector3(0, 1.3, 0.14)}


func _seat_label(_i: int) -> String:
	return "Play the slots (%d chip a spin)" % int(SlotsRules.tuning().get("bet", 1))


func _build() -> void:
	_t = SlotsRules.tuning()
	_rng.randomize()
	if _mesh == null:
		var sts := CasinoMesh.tools(["cabinet", "black", "chrome"])
		CasinoMesh.box(sts.cabinet, Vector3(-0.32, 0.0, -0.3), Vector3(0.32, 1.05, 0.25))
		CasinoMesh.box(sts.cabinet, Vector3(-0.32, 1.05, -0.3), Vector3(0.32, 1.75, 0.12))
		CasinoMesh.box(sts.black, Vector3(-0.27, 1.15, 0.12), Vector3(0.27, 1.5, 0.14))
		CasinoMesh.box(sts.chrome, Vector3(-0.3, 1.02, 0.12), Vector3(0.3, 1.06, 0.32))
		CasinoMesh.box(sts.chrome, Vector3(0.33, 1.1, -0.05), Vector3(0.36, 1.45, -0.02))
		_mesh = CasinoMesh.finish(sts)
		_strip_mat = ShaderMaterial.new()
		_strip_mat.shader = load("res://shaders/slot_reel.gdshader")
		_strip_mat.set_shader_parameter("strip", _strip_texture(_t))
		_strip_mat.set_shader_parameter("count", float((_t.strip as Array).size()))
	if ResourceLoader.exists(CABINET):  # D-216 the room's own cabinets (six machines), told which one by the landmark ("theme")
		_cabinet = load(CABINET).attach(self, str(get_meta("theme", "loper7s")))
	else:
		_cabinet = MeshInstance3D.new()
		_cabinet.mesh = _mesh
		add_child(_cabinet)
	for k in 3:
		var r := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.152, 0.33) if ResourceLoader.exists(CABINET) else Vector2(0.15, 0.3)
		r.mesh = q
		r.material_override = _strip_mat
		r.position = Vector3(-0.17 + k * 0.17, 1.325, 0.145)
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.visibility_range_end = 20.0
		add_child(r)
		r.set_instance_shader_parameter("pos", _pos[k])
		_reels.append(r)
	_light = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.05
	sph.height = 0.1
	_light.mesh = sph
	_light.material_override = CasinoKit.mat("glow")
	_light.position = Vector3(0, 1.82, -0.1)
	_light.visible = false
	add_child(_light)
	_label = Label3D.new()
	_label.text = "LOPER 7s"
	_label.font_size = 64
	_label.pixel_size = 0.002
	_label.outline_size = 12
	_label.modulate = Color(1, 0.85, 0.3)
	_label.position = Vector3(0, 1.62, 0.125)
	_label.visibility_range_end = 20.0
	_label.visible = not ResourceLoader.exists(CABINET)
	add_child(_label)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.67, 2.05, 0.55)
	cs.shape = box
	cs.position = Vector3(0, 1.025, -0.025)
	body.add_child(cs)
	add_child(body)
	var guests: Dictionary = people_data().slots
	if guests.has(str(name)):
		var more := _sitter(0)
		for k: String in ["pos", "yaw", "aim", "act"]:
			more.erase(k)
		more["kind"] = "slots"
		more["near"] = 27.0
		_guest = add_npc(_sitter(0).pos, 0.0, str(guests[str(name)]), "sit_slot", more)
		_guest_in = randf_range(1.0, 9.0)


static func _strip_texture(t: Dictionary) -> ImageTexture:
	var src := (load("res://assets/casino/slots.png") as Texture2D).get_image()
	src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	var strip: Array = t.strip
	var img := Image.create(128, 128 * strip.size(), false, Image.FORMAT_RGBA8)
	for i in strip.size():
		var k := SYMS.find(str(strip[i]))
		img.blit_rect(src, Rect2i(0, k * 128, 128, 128), Vector2i(0, i * 128))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


@rpc("any_peer", "call_local", "reliable")
func request_spin() -> void:
	var p := _sender()
	if p == null or not peers.has(int(p.peer_id)) or _busy > 0.0:
		return
	if not CasinoKit.take(p, int(_t.bet)):
		toast(int(p.peer_id), "Not enough chips - buy some at the cage")
		return
	var stops := SlotsRules.spin(_t, _rng)
	var mult := SlotsRules.pays(_t, SlotsRules.symbols_at(_t, stops))
	var win := mult * int(_t.bet)
	_pay = [int(p.peer_id), win]
	var secs: Array = _t.spin_seconds
	_busy = float(secs[2]) + 0.2
	state = {"stops": [stops[0], stops[1], stops[2]], "spin": int(state.spin) + 1, "win": win,
		"msg": ("WIN %d!" % win) if win > 0 else "No win"}
	_sync.rpc(state)


@rpc("authority", "call_local", "reliable")
func _sync(st: Dictionary) -> void:
	state = st
	if int(st.spin) != _shown_spin:
		_shown_spin = int(st.spin)
		_demo_win = -1
		_roll(st.stops)
		var p := at_seat(0)
		if p:
			_press(p)


func _sync_to(peer: int) -> void:
	_sync.rpc_id(peer, state)


func _host_tick(delta: float) -> void:
	_busy -= delta
	if not _pay.is_empty() and _busy <= 0.2:
		CasinoKit.give(CasinoKit.player(get_tree(), int(_pay[0])), int(_pay[1]))
		_pay = []


# The guest's own spins: the same reels and odds, no chips, nothing sent.
func _guest_play(delta: float) -> void:
	var there := int(peers[0]) == 0
	var g := crowd.person(_guest)
	if g:  # a player wants the machine: the guest gets up and watches over their shoulder
		g.give_way(Vector3(0.5, 0.0, 1.6), there)
	if not there or not _anim.is_empty():
		return
	_guest_in -= delta
	if _guest_in > 0.0 or g == null:
		return
	_guest_in = randf_range(2.5, 9.0)
	var stops := SlotsRules.spin(_t, _rng)
	_demo_win = SlotsRules.pays(_t, SlotsRules.symbols_at(_t, stops))
	_press(g)
	_roll(stops)


func _press(p: CrowdPerson) -> void:
	p.point = to_global(Vector3(0.12, 0.88, 0.27))
	p.react("button")


func _roll(stops: Array) -> void:
	var n := float((_t.strip as Array).size())
	for k in 3:
		_anim[k] = [fmod(_pos[k], n), float(stops[k]) + n * (3 + k), 0.0, float((_t.spin_seconds as Array)[k])]
	_light.visible = false


# The last reel has stopped.
func _result(win: int) -> void:
	_light.visible = win > 0 and not ResourceLoader.exists(CABINET)
	_flash = clampf(0.4 + win * 0.02, 0.0, 1.0) if win > 0 else 0.0
	var p := at_seat(0, _guest)
	if win > 0:
		Sfx.play_at("casino_win", global_position + Vector3(0, 1.3, 0))
	if my_seat() == 0 and win >= 3:
		tell("big_win" if win >= 20 else "win")
	if win >= 3 and win < 15:  # the neighbours look over
		CrowdStage.shout(get_tree(), global_position + Vector3(0, 1.3, 0), "agree", 2.6, 0.35, p)
	if p and win >= 8:
		p.react("cheer", 3.0)
	elif p and win >= 3:
		p.react("fist_pump")
	elif p and win == 0 and randf() < 0.18:
		p.react(["groan", "shrug", "wave_off"][randi() % 3])
	if win >= 15:
		CrowdStage.shout(get_tree(), global_position + Vector3(0, 1.4, 0), "clap", 11.0 if win >= 50 else 6.0, 0.7, p)


func _local_tick(delta: float) -> void:
	if _guest >= 0:
		_guest_play(delta)
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 0.22, 0.0)
		_cabinet.set_instance_shader_parameter("flash", _flash)
	for k: int in _anim.keys():
		var a: Array = _anim[k]
		a[2] = float(a[2]) + delta / float(a[3])
		var u := clampf(float(a[2]), 0.0, 1.0)
		var e := 1.0 - pow(1.0 - u, 3.0)
		_pos[k] = lerpf(float(a[0]), float(a[1]), e)
		_reels[k].set_instance_shader_parameter("pos", _pos[k])
		_reels[k].set_instance_shader_parameter("blur", (1.0 - u) * 0.35)
		if u >= 1.0:
			_anim.erase(k)
			_pos[k] = fmod(_pos[k], float((_t.strip as Array).size()))
			var win := _demo_win if _demo_win >= 0 else int(state.win)
			if k == 2:
				_result(win)
			if k < 2 or win == 0:
				Sfx.play_at("casino_reel_stop", global_position + Vector3(0, 1.3, 0))


func _hud_update(h: CasinoHud, _seat: int) -> void:
	var me := CasinoKit.local_player(get_tree())
	var lines := "Lopers 100   sevens 50   bars 20   bells 15   cherries 10   lemons 8\ntwo cherries 3   one cherry 1"
	if not _anim.is_empty():
		lines = "Spinning..."
	elif str(state.msg) != "" and _shown_spin > 0:
		lines = str(state.msg) + "\n" + lines
	h.show_panel("Loper 7s - %d chip a spin" % int(_t.bet), lines, CasinoKit.chips(me), -1,
		[["spin", "Spin", _anim.is_empty() and CasinoKit.chips(me) >= int(_t.bet)]])


func _on_button(id: String) -> void:
	if id == "spin":
		request_spin.rpc_id(1)
