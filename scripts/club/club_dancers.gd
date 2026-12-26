# ClubDancers - D-216 the dancers of Sweet Sensations: three share the stage, one of them is this track's star at the runway tip;
# when a new track starts the next star walks out along the runway while the last one walks back to her pole (everything from the
# DJ set's clock, so it is the same for every peer). One more on the balcony stage. Dances change on the bar, from a list that suits
# the track, played at a speed that lands the clip on whole bars. Bodies and outfits: mx_dancer_1..3 as they are (D-201, D-210).
# Places: data/club/<club id>.json "dancers". Depends on: CharacterAnimator, ClubSet.
class_name ClubDancers
extends Node3D

const MODELS := ["mx_dancer_1", "mx_dancer_2", "mx_dancer_3"]

var _cfg: Dictionary
var _girls: Array[Dictionary] = []   # {root, anim, i, has: {pulse: Array}, left, clip, pose_in}
var _built := 0


func setup(cfg: Dictionary) -> void:
	_cfg = cfg


# One body at a time, once it is read and fitted in the background (D-216: 125-149 ms each otherwise); true while there is one to build.
func build_next() -> bool:
	if _built >= 4:
		return false
	var i := _built
	var model: String = MODELS[(i + (1 if i == 3 else 0)) % 3]
	if not CharacterAnimator.is_warm(model):
		return true
	_built += 1
	var root := Node3D.new()
	add_child(root)
	var anim := CharacterAnimator.new()
	root.add_child(anim)
	anim.set_model(model)
	var has := {}
	for style: String in _cfg.dances:
		has[style] = (_cfg.dances[style] as Array).filter(func(k: String) -> bool: return anim.clip_length(k) > 0.0)
	_girls.append({"root": root, "anim": anim, "i": i, "has": has, "left": 0.0, "clip": "", "dancing": false, "acc": 0.0})
	return _built < 4


func clear() -> void:
	for g in _girls:
		(g.root as Node).queue_free()
	_girls.clear()
	_built = 0


# The star's place in local space (what the guests look at).
func star() -> Vector3:
	var s: Array = _cfg.stage[0]
	return Vector3(s[0], float(s[1]) + 1.1, s[2])


# Which stage place dancer g has during track k: 0 = runway tip, 1 / 2 = the poles.
static func place_of(g: int, k: int) -> int:
	var at := [0, 1, 2]
	for t in posmod(k, 6):  # each new star swaps places with the last one
		var next := (t + 1) % 3
		var was: int = at[next]
		at[t % 3] = was
		at[next] = 0
	return at[g]


# Position (xyz) and yaw (w) of dancer g, t seconds into track k.
func spot(g: int, k: int, t: float) -> Vector4:
	var to: Array = _cfg.stage[place_of(g, k)]
	var from: Array = _cfg.stage[place_of(g, k - 1 if posmod(k, 6) > 0 else 5)]
	var a := Vector3(from[0], from[1], from[2])
	var b := Vector3(to[0], to[1], to[2])
	var u := (t - float(_cfg.walk_from_s)) / float(_cfg.walk_s)
	if a.is_equal_approx(b) or u >= 1.0:
		return Vector4(b.x, b.y, b.z, deg_to_rad(float(to[3])))
	if u <= 0.0:
		return Vector4(a.x, a.y, a.z, deg_to_rad(float(from[3])))
	# pole -> front of the stage -> down the runway, keeping to her side so the two pass each other
	var side := float(_cfg.pass_m) * (1.0 if b.z < a.z else -1.0)
	var bend := Vector3(side, a.y, float(_cfg.turn_z))
	var tip := Vector3(side, a.y, -0.1)
	var pts := [a, bend, tip, b] if b.z < a.z else [a, tip, bend, b]
	var total := 0.0
	for i in 3:
		total += (pts[i] as Vector3).distance_to(pts[i + 1])
	var go := u * total
	for i in 3:
		var l := (pts[i] as Vector3).distance_to(pts[i + 1])
		if go <= l or i == 2:
			var p: Vector3 = (pts[i] as Vector3).lerp(pts[i + 1], clampf(go / maxf(l, 0.01), 0.0, 1.0))
			var d: Vector3 = (pts[i + 1] as Vector3) - (pts[i] as Vector3)
			return Vector4(p.x, p.y, p.z, atan2(-d.x, -d.z))
		go -= l
	return Vector4(b.x, b.y, b.z, 0.0)


func tick(delta: float, now: ClubSet.Now, me: Vector3) -> void:
	for g in _girls:
		var root: Node3D = g.root
		var anim: CharacterAnimator = g.anim
		var i: int = g.i
		var walking := false
		if i < 3:
			var s := spot(i, now.track, now.t)
			var p := Vector3(s.x, s.y, s.z)
			walking = p.distance_to(root.position) > 0.0005 and p.distance_to(root.position) < 0.5
			root.position = p
			root.rotation.y = lerp_angle(root.rotation.y, s.w, 1.0 - exp(-delta * 6.0))
		else:
			var v: Array = _cfg.vip
			root.position = Vector3(v[0], v[1], v[2])
			root.rotation.y = deg_to_rad(float(v[3]))
		root.visible = ClubCrowd.seen_from(me, root.position)
		g.acc = float(g.acc) + delta
		var d := me.distance_to(root.position)
		if d > 14.0 and float(g.acc) < (0.05 if d < 25.0 else 0.12):  # far away: a pose now and then
			continue
		var step: float = g.acc
		g.acc = 0.0
		if walking:
			g.left = 0.0
			anim.one_shot("", 0.0)
		else:
			_dance(g, now, step)
		anim.update(step, false, false, 100.0, false, false)


func _dance(g: Dictionary, now: ClubSet.Now, delta: float) -> void:
	g.left = float(g.left) - delta
	if float(g.left) > 0.0:
		return
	var list: Array = g.has.get(now.style, [])
	if list.is_empty():
		return
	var anim: CharacterAnimator = g.anim
	var clip: String = list[posmod(hash(now.id) + now.bar / 8 + int(g.i) * 2, list.size())]
	var secs := anim.clip_length(clip)
	var bar := now.beat_s * 4.0
	var bars := maxf(roundf(secs / bar), 1.0)
	var rate := clampf(secs / (bars * bar), 0.82, 1.2)
	if now.style == "slow":
		rate *= 0.85
	g.left = secs / rate - 0.03
	g.clip = clip
	anim.one_shot(clip, float(g.left) + 0.2)
	anim._oneshot_rate = rate


func count() -> int:
	return _girls.size()
