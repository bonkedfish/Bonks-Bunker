# CrowdMoves - D-216 the hand moves, grips and hand rests of data/crowd/activities.json read once into flat tracks, so posing a
# body looks nothing up by name: a Track is one hand's way (when, near which anchor, where, which grip), a Curve a number
# over 0..1. Anchors are places on the person (ANCHORS); CrowdPerson knows where they are now.
# Depends on: CrowdClips (the data), CrowdBody.turn_of, HandPose.
class_name CrowdMoves
extends RefCounted

const ANCHORS := ["hold", "table", "lap", "chest", "mouth", "face", "over", "side", "point", "from", "belt"]
enum {HOLD, TABLE, LAP, CHEST, MOUTH, FACE, OVER, SIDE, POINT, FROM, BELT}


class Grip:
	extends RefCounted
	var turn: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]  # right, left
	var fingers: Array[HandPose.Grip] = [null, null]


class Track:
	extends RefCounted
	var t := PackedFloat32Array()
	var anchor := PackedInt32Array()
	var at := PackedVector3Array()
	var grip: Array[Grip] = []


class Move:
	extends RefCounted
	var name := ""
	var seconds := 1.0
	var loop := false
	var rate := Vector2(0.9, 1.12)
	var speed := 9.0
	var right: Track = null
	var left: Track = null
	var nod := PackedVector2Array()
	var shake := PackedVector2Array()
	var lean := PackedVector2Array()
	var twist := PackedVector2Array()
	var hop := PackedVector2Array()


static var _moves := {}
static var _grips := {}


static func move(id: String) -> Move:
	if not _moves.has(id):
		var d: Dictionary = CrowdClips.data().moves.get(id, {})
		var m: Move = null
		if not d.is_empty():
			m = Move.new()
			m.name = id
			m.seconds = float(d.s)
			m.loop = bool(d.get("loop", false))
			var r: Array = d.get("rate", [0.9, 1.12])
			m.rate = Vector2(r[0], r[1])
			m.speed = float(d.get("speed", 9.0))
			m.right = track(d.right) if d.has("right") else null
			m.left = track(d.left) if d.has("left") else null
			for k: String in ["nod", "shake", "lean", "twist", "hop"]:
				var c := PackedVector2Array()
				for e: Array in d.get(k, []):
					c.append(Vector2(e[0], float(e[1]) if k == "hop" else deg_to_rad(float(e[1]))))
				m.set(k, c)
		_moves[id] = m
	return _moves[id]


# keys [[t, anchor, x, y, z, grip], ...]
static func track(keys: Array) -> Track:
	var tr := Track.new()
	for k: Array in keys:
		tr.t.append(float(k[0]))
		tr.anchor.append(ANCHORS.find(str(k[1])))
		tr.at.append(Vector3(k[2], k[3], k[4]) if k.size() > 4 else Vector3.ZERO)
		tr.grip.append(grip(str(k[5])) if k.size() > 5 else null)
	return tr


static func grip(id: String) -> Grip:
	if not _grips.has(id):
		var d: Dictionary = CrowdClips.data().grips.get(id, {})
		var g := Grip.new()
		var p: Array = d.palm
		var f: Array = d.fingers
		var curl: Dictionary = CrowdClips.data().curls.get(str(d.pose), {})
		for i in 2:
			g.turn[i] = CrowdBody.turn_of(Vector3(p[0], p[1], p[2]), Vector3(f[0], f[1], f[2]), 1.0 if i == 0 else -1.0)
			var side := "right" if i == 0 else "left"
			g.fingers[i] = HandPose._read({"curl": curl, "hold": [0, 0, 0]}, side) if not curl.is_empty() else HandPose.grip("pose:" + str(d.pose), side)
		_grips[id] = g
	return _grips[id]


static func curve(c: PackedVector2Array, t: float) -> float:
	if c.is_empty():
		return 0.0
	for i in range(1, c.size()):
		if t <= c[i].x:
			return lerpf(c[i - 1].y, c[i].y, smoothstep(c[i - 1].x, c[i].x, t))
	return c[-1].y
