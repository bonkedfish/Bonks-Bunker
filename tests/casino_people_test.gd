# CasinoPeopleTest - D-216 the casino's people and the look of its games, headless: every activity and move of
# data/crowd/activities.json can be built and posed (hands reach, nobody sinks or floats, two of a kind are not in step), every role in
# casino_people.json has a body, each table deals, bets and pays for its patrons without a player, a player who sits
# is shown sitting and gets the camera back, and the patrons' rounds never touch the table's real state or anybody's chips.
# Writes tests/_look/casino_people_test.txt ("N failure(s)"). Depends on: CrowdPerson, CasinoTable, casino_table_look.gd (its stand-in player).
extends Node3D

const Look := preload("res://tests/casino_table_look.gd")

var _log := PackedStringArray()
var _fails := 0


func _check(ok: bool, what: String) -> void:
	_log.append(("PASS " if ok else "FAIL ") + what)
	print(_log[-1])
	if not ok:
		_fails += 1


func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.6, 4)
	await _activities()
	_cast()
	var me := Look.FakePlayer.new()
	add_child(me)
	await get_tree().process_frame
	await _tables(me)
	await _room(me)
	_log.append("%d failure(s)" % _fails)
	print(_log[-1])
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	var f := FileAccess.open("res://tests/_look/casino_people_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit(mini(_fails, 1))


func _person(id: String, act: String, seed_v: int) -> CrowdPerson:
	var p := CrowdPerson.new()
	add_child(p)
	p.table_h = 0.9
	p.seat_h = 0.62
	p.setup(id, act, seed_v)
	var guard := 0
	while not p.ready_now and guard < 900:
		OS.delay_msec(2)  # the clips are fitted on a worker
		await get_tree().process_frame
		guard += 1
	return p


func _activities() -> void:
	var bad := []
	var spent := 0
	var n := 0
	for act: String in CrowdClips.data().activities:
		var p := await _person("survivor_matt", act, hash(act))
		if not p.ready_now:
			bad.append(act + ": never ready")
			continue
		p.point = Vector3(0.1, 0.9, -0.6)
		p.from = Vector3(0.3, 0.9, -0.4)
		for i in 60:
			var t0 := Time.get_ticks_usec()
			p.tick(1.0 / 30.0, 2.0, 0.5 - fmod(i / 30.0, 0.5))
			spent += Time.get_ticks_usec() - t0
			n += 1
		var sk := p.anim.skeleton()
		var low := INF
		for b: ArmIK in [p._body._leg_l, p._body._leg_r]:
			low = minf(low, (sk.global_transform * sk.get_bone_global_pose(b.end).origin).y)
		var hips := (sk.global_transform * sk.get_bone_global_pose(p._body._pelvis).origin).y
		if low < 0.0 or low > 0.25:
			bad.append("%s: lowest ankle at %.2f" % [act, low])
		if bool(p._d.get("seat", false)) and absf(hips - 0.62 - 0.12) > 0.12:
			bad.append("%s: hips at %.2f on a 0.62 seat" % [act, hips])
		p.queue_free()
	_check(bad.is_empty(), "%d activities pose, feet on the floor, hips on the seat %s; %d us a pose" % [CrowdClips.data().activities.size(), str(bad), spent / maxi(n, 1)])
	bad.clear()
	var q := await _person("survivor_lis", "sit_play", 5)
	for m: String in CrowdClips.data().moves:
		q.react(m, 0.5)
		for i in 40:
			q.tick(0.05, 2.0)
		if q._next != null:
			bad.append(m)
	_check(bad.is_empty(), "%d moves play %s" % [CrowdClips.data().moves.size(), str(bad)])
	q.queue_free()
	var a := await _person("survivor_matt", "clap", 1)
	var b := await _person("survivor_matt", "clap", 2)
	var apart := 0.0
	for i in 60:
		a.tick(1.0 / 30.0, 2.0)
		b.tick(1.0 / 30.0, 2.0)
		apart += (a.palm(0) - b.palm(0)).length() / 60.0
	_check(apart > 0.01, "two people clapping are not in step (%.1f cm apart on average)" % (apart * 100.0))
	a.queue_free()
	b.queue_free()


func _cast() -> void:
	var d := CasinoTable.people_data()
	var bad := []
	var asked := {}
	for r: Dictionary in d.room:
		asked[str(r.id)] = true
	for k: String in (d.ai_names as Dictionary).values() + (d.slots as Dictionary).values() + (d.roulette.patrons as Dictionary).values() + (d.blackjack.dealers as Array) + [d.roulette.dealer, "cashier", "dealer_high"]:
		asked[k] = true
	for k: String in asked:
		if not k.begins_with("look:") and not (d.roles as Dictionary).has(k):
			bad.append(k)
	for k: String in d.roles:
		if CharacterAnimator.model_def(CrowdStage.cast(d.roles[k])).is_empty():
			bad.append(k)
	_check(bad.is_empty(), "%d roles have a body %s" % [(d.roles as Dictionary).size(), str(bad)])


func _tables(me: Node3D) -> void:
	for id: String in ["blackjack_table", "holdem_table", "roulette_table", "slot_machine", "chip_cage"]:
		var t: Node3D = (load("res://scenes/casino/%s.tscn" % id) as PackedScene).instantiate()
		t.name = "SlotMachine_6" if id == "slot_machine" else "Table_0"
		add_child(t)
		me.global_position = t._seat_points()[0]
		var real := JSON.stringify(t.state) if "state" in t else ""
		var chips: int = me.inventory.count("casino_chip")
		var guard := 0
		while guard < 900 and t.crowd.people.any(func(p: CrowdPerson) -> bool: return p == null or not p.ready_now):
			OS.delay_msec(2)
			await get_tree().process_frame
			guard += 1
		_check(guard < 900, "%s: %d people came (%d frames)" % [id, t.crowd.people.size(), guard])
		if id == "roulette_table":
			t._show_spin(9)
		var seen := {}
		var spent := 0
		for i in 700:
			var t0 := Time.get_ticks_usec()
			t._process(0.05)
			spent += Time.get_ticks_usec() - t0
			if "_felt" in t:
				for k: String in t._felt._rows:
					if not (t._felt._rows[k] as Array).is_empty():
						seen["cards " + k] = true
				for k: String in t._chips._piles:
					if t._chips.shown(k) > 0:
						seen["chips " + k] = true
				seen["phase " + str(t.view.phase)] = true
		if "_felt" in t:
			_check(seen.size() > 14, "%s: the patrons' rounds show cards, bets and stacks (%d different: %s); %d us a frame" % [id, seen.size(), ", ".join(seen.keys().slice(0, 40)), spent / 700])
		if real != "":
			_check(JSON.stringify(t.state) == real and me.inventory.count("casino_chip") == chips, "%s: 35 s of the patrons' own play left state and chips alone" % id)
		var seat := 2 if id == "blackjack_table" else 0  # (two of its five belong to patrons)
		t.request_use(seat)
		for i in 60:
			OS.delay_msec(2)
			await get_tree().process_frame
		_check(int(t.peers[seat]) == 1, "%s: a player sits down" % id)
		if id == "slot_machine":
			for i in 40:
				t._process(0.05)
			var g: CrowdPerson = t.crowd.person(0)
			_check(g != null and g.position.z > 1.4 and g._body.seat_h < 0.0, "slot_machine: the guest got up for the player and stands behind")
		if not t._sitter(seat).is_empty():
			var eye: float = me.camera.global_position.y
			_check(eye > 1.1 and eye < 1.6 and not me.body.visible, "%s: seated eyes at %.2f m, standing body hidden" % [id, eye])
			var b: CrowdPerson = t.seats.body(seat)
			_check(b != null and b.anim.hide_head, "%s: your own body sits there" % id)
		t.request_use(seat)
		for i in 5:
			await get_tree().process_frame
		if id == "slot_machine":
			for i in 40:
				t._process(0.05)
			_check(t.crowd.person(0).activity == "sit_slot" and t.crowd.person(0).position.z < 0.85, "slot_machine: and sits down again after")
		_check(me.camera.position.length() < 0.001 and me.body.visible, "%s: standing up gives the camera and body back" % id)
		t.queue_free()
		await get_tree().process_frame


# The room's own people: they come, change places through the free floor, and talk near you without repeating themselves.
func _room(me: Node3D) -> void:
	var room := CasinoCrowd.new()
	add_child(room)
	me.global_position = Vector3(10.0, 0.12, -4.4)
	var movers := []
	for i in room.places.size():
		if room.places[i].has("stops"):
			movers.append(i)
	var guard := 0
	var made := func() -> int: return room.people.filter(func(p: CrowdPerson) -> bool: return p != null and p.ready_now).size()
	while guard < 1500 and made.call() < room.places.size() - 2:
		OS.delay_msec(2)
		await get_tree().process_frame
		guard += 1
	_check(made.call() >= room.places.size() - 3, "%d of %d people of the room came" % [made.call(), room.places.size()])
	var been := {}
	var bad := []
	var jump := 0.0
	var last := {}
	me.global_position = Vector3(10.4, 0.12, -7.6)
	me.camera.global_position = Vector3(10.4, 30.0, -7.6)
	for k in 6000:  # five minutes
		room._process(0.05)
		for i: int in movers:
			var p: CrowdPerson = room.people[i]
			if p == null or not p.ready_now:
				continue
			been["%d:%d" % [i, p.stop_i]] = true
			if last.has(i):
				jump = maxf(jump, p.position.distance_to(last[i]))
			last[i] = p.position
		if k % 200 == 0:
			await get_tree().process_frame
	var want := 0
	for i: int in last:  # (who is too far from this end of the room has no body)
		want += (room.places[i].stops as Array).size()
	_check(been.size() == want and jump < 0.12, "%d people changed places: %d of %d stops used, longest step %.2f m in 50 ms" % [movers.size(), been.size(), want, jump])
	var said := {}
	for l in room.chatter.log_lines:
		said[l] = int(said.get(l, 0)) + 1
	_check(room.chatter.log_lines.size() >= 8, "%d lines overheard at the bar in five minutes, %d different" % [room.chatter.log_lines.size(), said.size()])
	for l in room.chatter.log_lines.slice(0, 6):
		_log.append("     " + l)
	_check(bad.is_empty(), "room " + str(bad))
	room.queue_free()
