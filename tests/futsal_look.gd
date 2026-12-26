# FutsalLook - D-198 shots and checks of the downtown futsal court in the real game: the local player joins BLUE
# (host, offline), a match starts with five AI players, and the bench takes an overview, the player's own view at
# kick-off, two action shots from the sideline and a close-up of an AI player; logs the score / phase / possession
# changes over a minute of play, whether the Mixamo soccer clips loaded on the bodies, and perf. Results:
# tests/_look/futsal_look_result.txt, shots futsal_look_<shot>.png (D-207: futsal_look_replay.png during a goal replay,
# futsal_look_seq_0..5.png an AI player in motion). Depends on: tests/look_bench.gd, FutsalMatch.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz futsal look", "futsal_look")
	b.hour(16.0)
	b.weather("clear", true)
	var court := get_tree().root.find_child("futsal_court", true, false) as Node3D
	if court == null:  # landmarks stream in: go near first
		await b.go(Vector3(1980.3, 300.0, -1577.6))
		await get_tree().create_timer(4.0).timeout
		court = get_tree().root.find_child("futsal_court", true, false) as Node3D
	var m := get_tree().get_first_node_in_group("futsal_matches") as FutsalMatch
	b.check(m != null, "the futsal match node is in the world")
	if m == null:
		b.finish("futsal_look_result.txt")
		return
	var at := func(x: float, y: float, z: float) -> Vector3: return m.global_transform * Vector3(x, y, z)
	await b.go(at.call(0.0, 1.0, -8.0))
	m.request_use(0)
	await get_tree().create_timer(0.5).timeout
	b.check((m.meta.peers as Array).has(multiplayer.get_unique_id()), "E at the blue gate puts the player on BLUE")
	await b.shot("overview", at.call(14.0, 9.0, -22.0), at.call(0.0, 0.0, 0.0), 4.0)
	await b.perf("overview")
	await b.go(at.call(0.0, 1.0, -8.0))  # back on the court after the overview camera
	await get_tree().create_timer(maxf(float(m.t.match.start_delay) - 7.5, 0.5)).timeout
	b.check(str(m.s.phase) in ["kickoff", "play"], "the match starts (phase %s)" % m.s.phase)
	await b.shot("kickoff_view", at.call(0.0, 1.1, -8.0), at.call(0.0, 0.6, 6.0), 0.5)
	var changes := 0
	var last := -1
	var replay_shot := false
	var loco_seen := {}
	for i in 60:
		for k in 10:  # D-207: catch the goal replay on screen
			await get_tree().create_timer(0.1).timeout
			for bi in 6:  # D-209 which jog clips the AI bodies use
				var br := m.get_node_or_null("Bot_%d" % bi) as Node3D
				if br and br.visible:
					var lk := str((br.get_node("Body") as CharacterAnimator).loco_key)
					loco_seen[lk] = int(loco_seen.get(lk, 0)) + 1
			if not replay_shot and float(m._replay_t) > 1.0:
				replay_shot = true
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/futsal_look_replay.png"))
				b.lines.append("shot futsal_look_replay.png")
		if int(m.s.owner) >= 0 and int(m.s.owner) != last:
			changes += 1
			last = int(m.s.owner)
		if (i == 20 or i == 40) and float(m._replay_t) < 0.0:
			var bp: Vector3 = m.global_transform * (m.s.ball_p as Vector3)
			await b.shot("action_%d" % i, at.call(-9.5, 2.4, clampf((m.s.ball_p as Vector3).z, -12.0, 12.0)), bp, 0.2)
	b.lines.append("after a minute: %s %d - %d %s, phase %s, possession changes %d" % [m.t.match.team_names[0],
		int(m.s.score[0]), int(m.s.score[1]), m.t.match.team_names[1], m.s.phase, changes])
	b.check(changes >= 4, "the ball changes hands in play (%d)" % changes)
	b.lines.append("D-209 AI body clips (samples): %s" % str(loco_seen))
	b.check(loco_seen.size() >= 4, "AI bodies backpedal / side-step / stand ready, not just jog forward (%d clip kinds)" % loco_seen.size())
	b.check(m._boards.size() == 2 and m._boards[0].text.contains("BLUE"), "score boards over the court: '%s'" % (m._boards[0].text.replace("\n", " / ") if m._boards.size() > 0 else ""))
	var goals := int(m.s.score[0]) + int(m.s.score[1])
	b.check(goals == 0 or int(m.replays) >= 1, "D-207 goal replays shown: %d for %d goals" % [int(m.replays), goals])
	var cam_ok: bool = get_viewport().get_camera_3d() != m._replay_cam or float(m._replay_t) >= 0.0
	b.check(cam_ok, "the player's camera is back after the replay")
	var clips := 0
	var bot: Node3D = null
	for i in 6:
		var root := m.get_node_or_null("Bot_%d" % i) as Node3D
		if root and root.visible:
			bot = root
			var anim := root.get_node("Body") as CharacterAnimator
			for k: String in ["futsal_shot", "futsal_pass", "futsal_tackle", "futsal_shot_run", "futsal_receive"]:
				if anim.clip_length(k) > 0.0:
					clips += 1
	b.check(clips > 0, "Mixamo soccer clips on the AI bodies: %d (of 5 kinds x 5 bodies)" % clips)
	if bot:  # D-207: a strip of frames of one AI player from the side, to judge its motion
		for f in 6:
			b.look(bot.global_position + m.global_basis.x * 5.0 + Vector3.UP * 1.4, bot.global_position + Vector3.UP * 0.9)
			await get_tree().create_timer(0.15).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/futsal_look_seq_%d.png" % f))
		await b.shot("bot_close", bot.global_position + bot.global_basis.z * -3.0 + Vector3.UP * 1.5, bot.global_position + Vector3.UP * 1.0, 0.2)
	await b.perf("play")
	b.finish("futsal_look_result.txt")
