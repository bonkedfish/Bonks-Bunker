# PeopleLook - D-212: how characters and zombies sit in the real game light. In the street by Bonk's house and in a
# room: every creator body x outfit (front / side / back, plus close-ups of the women's tee), the friend / raider
# models and the zombies, at noon, low sun, dusk and night; also logs triangles and the cost of a crowd.
# Tag in tests/_look/people_tag.txt; phases in tests/_look/people_only.txt (empty = all; words: outfits armed cast npcs zombies
# room perf). Shots people_<tag>_*.png, results tests/_look/people_<tag>.txt.
# Depends on: tests/look_bench.gd, CharacterAnimator, AppearanceRules, ZombieLook.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const OUTFITS := [["female_avg", "casual", 1, "ponytail"], ["female_heavy", "casual", 2, "bob"], ["female_avg", "shorts", 3, "long"],
	["female_heavy", "shorts", 1, "ponytail"], ["male_avg", "casual", 0, "short"], ["male_heavy", "casual", 3, "afro"],
	["male_avg", "work", 0, "slicked"], ["male_heavy", "work", 2, "short"]]
const NPCS := ["mx_bonk", "mx_meekachu", "mx_hunter", "mx_evan", "mx_john_pork", "mx_dancer_1", "mx_dancer_2", "mx_dancer_3"]
const CAST := ["raider_gunner_m", "raider_scout_f", "raider_brute_m", "raider_brute_f", "raider_boss", "retriever_m", "suit_handler",
	"suit_watcher", "survivor_lis", "survivor_matt", "survivor_sam", "survivor_shaun", "ubc_scavenger_m", "ubc_drifter_m",
	"ubc_mechanic_m", "ubc_ranger_f", "ubc_medic_f", "ubc_punk_f"]
const ZOMBIES := ["mx_warzombie", "mx_zombiegirl", "mx_parasite", "mx_copzombie", "mx_warrok", "mx_ch10"]

var b: Node
var people: Array[CharacterAnimator] = []
var only := ""
var armed := false


func _process(delta: float) -> void:
	for p in people:
		p.update(delta, false, false, 100.0, armed, false)


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	var tag := FileAccess.get_file_as_string("res://tests/_look/people_tag.txt").strip_edges()
	only = FileAccess.get_file_as_string("res://tests/_look/people_only.txt").strip_edges()
	await b.start("zz people look", "people_" + tag)
	b.hour(12.5)
	var st: Array = await b.spot("street")
	var f: Vector3 = ((st[1] - st[0]) * Vector3(1, 0, 1)).normalized()
	var at: Vector3 = st[0] + f * 6.0 + f.cross(Vector3.UP).normalized() * 1.9  # clear of the kerb trees
	for vm in b.me.find_children("*", "Node3D", true, false):
		if "viewmodel" in str(vm.name).to_lower():
			(vm as Node3D).visible = false  # the player's own gun floated into the shots
	at.y = b.ground_y(at) + 0.07
	if _on("outfits"):
		for half in 2:
			_lineup(OUTFITS.slice(half * 4, half * 4 + 4), at, f, 0.95)
			await get_tree().create_timer(1.0).timeout
			await _views("outfit%d" % half, at, f, true)
			if half == 0:
				await _close("tee_avg", 0, f)
				await _close("tee_heavy", 1, f)
			else:
				await _close("shirt_avg", 0, f)
	if _on("armed"):  # raiders and Suits as the AI holds them: first weapon slot, aiming, then dead
		_lineup(["raider_gunner_m", "raider_brute_f", "raider_boss", "retriever_m"], at, f, 1.3)
		armed = true
		for p in people:
			p.set_weapon_slot(0)
		await get_tree().create_timer(1.2).timeout
		await _views("armed", at, f, false)
		armed = false
	if _on("cast"):
		for k in ceili(CAST.size() / 4.0):
			_lineup(CAST.slice(k * 4, k * 4 + 4), at, f, 1.0)
			await get_tree().create_timer(1.0).timeout
			await _views("cast%d" % k, at, f, true)
			await _close("cast%d_face" % k, 1, f, 0.55)
	if _on("npcs"):
		for half in 2:
			_lineup(NPCS.slice(half * 4, half * 4 + 4), at, f, 1.0)
			await get_tree().create_timer(1.0).timeout
			await _views("npc%d" % half, at, f, true)
			await _close("npc%d_face" % half, 0, f, 0.55)
	if _on("zombies"):
		for half in 2:
			_lineup(ZOMBIES.slice(half * 4, half * 4 + 4), at, f, 1.25)
			await get_tree().create_timer(1.0).timeout
			await _views("zombie%d" % half, at, f, true)
			await _close("zombie%d_close" % half, 0, f, 0.8)
	if _on("perf"):
		b.hour(12.5)
		_lineup(OUTFITS + ZOMBIES, at, f, 0.7)
		await get_tree().create_timer(1.0).timeout
		b.cam.fov = 60.0
		b.look(at - f * 7.0 + Vector3.UP * 1.6, at + Vector3.UP)
		await get_tree().create_timer(2.0).timeout
		await b.perf("16 people + zombies in the street")
		_clear()
		await b.perf("street without them")
	if _on("room"):
		b.hour(12.5)
		var rm: Array = await b.spot("interior")
		var rf: Vector3 = ((rm[1] - rm[0]) * Vector3(1, 0, 1)).normalized()
		var ra: Vector3 = rm[0] + rf * minf(2.4, rm[0].distance_to(rm[1]) - 0.6)
		var hit: Dictionary = b.me.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ra, ra + Vector3.DOWN * 3.0, 1))
		ra.y = hit.position.y if not hit.is_empty() else rm[0].y - 1.6
		_lineup([OUTFITS[0], OUTFITS[4], ZOMBIES[0]], ra, rf, 0.9)
		b.cam.fov = 60.0
		await b.shot("room", rm[0], ra + Vector3.UP * 1.0, 3.0)
		b.hour(23.0)
		await b.shot("room_night", rm[0], ra + Vector3.UP * 1.0, 3.0)
	_clear()
	b.finish("people_%s.txt" % tag)


func _on(phase: String) -> bool:
	return only == "" or phase in only.split(" ", false)


func _clear() -> void:
	for p in people:
		p.queue_free()
	people.clear()


func _lineup(ids: Array, at: Vector3, f: Vector3, gap: float) -> void:
	_clear()
	var side := f.cross(Vector3.UP).normalized()
	for i in ids.size():
		var a := CharacterAnimator.new()
		add_child(a)
		var p := at + side * (i - (ids.size() - 1) * 0.5) * gap
		a.global_position = Vector3(p.x, maxf(at.y, b.ground_y(p) + 0.07) if at.y - b.ground_y(p) < 0.5 else at.y, p.z)
		a.rotation.y = atan2(f.x, f.z)  # faces the camera
		a.set_meta("yaw", a.rotation.y)
		if ids[i] is Array:
			var look := AppearanceRules.default_look()
			look.body = ids[i][0]
			look.outfit = ids[i][1]
			look.skin = ids[i][2]
			look.hair = ids[i][3]
			look.height = 3 if str(ids[i][0]).begins_with("female") else 5
			a.set_model(AppearanceRules.model_of(look), false, AppearanceRules.dress(look))
		else:
			a.set_model(str(ids[i]))
			if str(ids[i]) in ZOMBIES:
				ZombieLook.vary(ZombieLook.dress(a), 100 + i)
		people.append(a)


func _turn(deg: float) -> void:
	for p in people:
		p.rotation.y = float(p.get_meta("yaw")) + deg_to_rad(deg)


func _views(label: String, at: Vector3, f: Vector3, times: bool) -> void:
	b.cam.fov = 45.0
	var eye := at - f * 4.0 + Vector3.UP * 1.35
	var mid := at + Vector3.UP * 0.98
	for v: Array in [["front", 0.0], ["side", 90.0], ["back", 180.0]]:
		_turn(v[1])
		await b.shot("%s_%s" % [label, v[0]], eye, mid, 0.6)
	_turn(25.0)
	if times:
		for t: Array in [["low", 7.6], ["dusk", 19.6], ["night", 23.0]]:
			b.hour(t[1])
			await b.shot("%s_%s" % [label, t[0]], eye, mid, 1.5)
		b.hour(12.5)
	_turn(0.0)


func _close(label: String, i: int, f: Vector3, dist := 1.15) -> void:
	b.cam.fov = 50.0
	for j in people.size():
		people[j].visible = j == i
	var p := people[i]
	var h := p.global_position + Vector3.UP * (1.3 if dist > 1.0 else 1.5)
	for v: Array in [["front", 0.0], ["quarter", 40.0], ["side", 90.0], ["back", 180.0]]:
		p.rotation.y = float(p.get_meta("yaw")) + deg_to_rad(v[1])
		await b.shot("%s_%s" % [label, v[0]], h - f * dist + Vector3.UP * 0.05, h, 0.5)
	for q in people:
		q.visible = true
	p.rotation.y = float(p.get_meta("yaw"))
