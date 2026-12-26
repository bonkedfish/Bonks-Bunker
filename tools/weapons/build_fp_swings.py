# build_fp_swings.py - D-213: writes the first-person melee swing clips (fp_swing_*) into data/weapons/weapon_anims.json.
# A swing is easier to write as "where is the grip, where does the tip point, where does the edge face" than as turns, so
# KEYS below are [t, grip m (camera space: right, up, back), tip direction, edge direction, left hand free, twist] and this
# works out the clip's offset / rotation from the weapon's rest pose (gun_feel.json fp_melee grip_m / rot_deg).
# A round bat has no edge (None): it is rolled so that both wrists stay straightest. WRIST gives how each hand sits on the
# weapon (its place from the grip and wrist -> knuckles, as tests/fp_motion.gd prints them); the run prints how far each
# wrist has to bend per key (deg from the forearm, which comes from hand_grips.json anchor_*): keep it under ~55 in view.
# t: 0..1 of the clip; "hit" = the t the blow lands (Viewmodel stretches the clip so that is the weapon's windup; keep
# windup / hit at or under the weapon's swing_interval). None = the rest pose. Run: python3 tools/weapons/build_fp_swings.py
# Depends on: numpy, scipy.
import json, os, re
import numpy as np
from scipy.spatial.transform import Rotation as R

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
ANIMS = os.path.join(ROOT, "data/weapons/weapon_anims.json")
FEEL = os.path.join(ROOT, "data/weapons/gun_feel.json")

GRIPS = os.path.join(ROOT, "data/weapons/hand_grips.json")
WRIST = {
	"bat_baseball": [([0.021, 0.033, -0.076], [0.14, -0.8, -0.59]), ([-0.021, 0.033, 0.019], [-0.14, -0.8, -0.59])],
	"axe_fire": [([0.038, 0.016, -0.094], [-0.08, -0.8, -0.59]), ([-0.035, 0.017, 0.012], [0.1, -0.72, -0.68])],
	"knife_combat": [([0.041, 0.018, -0.013], [-0.24, -0.83, -0.5])],
}

SWINGS = {
	# flat, right to left through the middle of the view
	"fp_swing_bat_a": ("bat_baseball", 0.27, [
		[0.0, None], [0.13, [0.27, -0.13, -0.32], [0.6, 0.8, 0.1], None, 0], [0.21, [0.2, -0.17, -0.44], [0.75, 0.5, -0.45], None, 0],
		[0.27, [0.08, -0.2, -0.52], [0.05, 0.42, -0.9], None, 0], [0.34, [-0.05, -0.23, -0.48], [-0.8, 0.3, -0.5], None, 0],
		[0.48, [-0.12, -0.3, -0.42], [-0.9, 0.1, -0.4], None, 0], [0.72, [0.08, -0.36, -0.43], [-0.35, 0.5, -0.8], None, 0], [1.0, None]]),
	# back again, from the left, rising a little
	"fp_swing_bat_b": ("bat_baseball", 0.27, [
		[0.0, None], [0.13, [-0.04, -0.22, -0.4], [-0.75, 0.65, -0.2], None, 0], [0.21, [0.0, -0.22, -0.47], [-0.65, 0.4, -0.65], None, 0],
		[0.27, [0.06, -0.2, -0.52], [0.0, 0.42, -0.9], None, 0], [0.34, [0.17, -0.18, -0.48], [0.7, 0.45, -0.55], None, 0],
		[0.48, [0.24, -0.19, -0.4], [0.7, 0.7, -0.1], None, 0], [0.75, [0.24, -0.28, -0.42], [0.2, 0.85, -0.5], None, 0], [1.0, None]]),
	# overhead chop, edge down
	"fp_swing_axe_a": ("axe_fire", 0.34, [
		[0.0, None], [0.2, [0.14, -0.06, -0.34], [0.12, 0.98, 0.12], [0, 0.1, -1], 0], [0.28, [0.11, -0.06, -0.44], [0.06, 0.93, -0.35], [0, -0.35, -0.93], 0],
		[0.34, [0.07, -0.18, -0.52], [0.0, 0.55, -0.84], [0, -0.84, -0.55], 0], [0.41, [0.05, -0.34, -0.5], [-0.02, 0.05, -1.0], [0, -1, -0.05], 0],
		[0.54, [0.05, -0.42, -0.46], [-0.05, -0.1, -1.0], [0, -1, 0.1], 0], [0.8, [0.15, -0.36, -0.43], [-0.05, 0.4, -0.9], [0, -0.9, -0.4], 0], [1.0, None]]),
	# diagonal, high right to low left
	"fp_swing_axe_b": ("axe_fire", 0.34, [
		[0.0, None], [0.19, [0.26, -0.1, -0.34], [0.5, 0.85, 0.05], [-0.3, 0.1, -0.95], 0], [0.28, [0.19, -0.12, -0.44], [0.55, 0.72, -0.42], [-0.45, -0.15, -0.88], 0],
		[0.34, [0.08, -0.2, -0.52], [0.05, 0.52, -0.85], [-0.45, -0.75, -0.48], 0], [0.41, [-0.04, -0.3, -0.48], [-0.6, 0.3, -0.75], [-0.6, -0.75, -0.2], 0],
		[0.54, [-0.06, -0.4, -0.44], [-0.65, 0.2, -0.7], [-0.45, -0.85, -0.1], 0], [0.8, [0.13, -0.36, -0.43], [-0.25, 0.4, -0.85], [0, -1, -0.45], 0], [1.0, None]]),
	# slash, right to left
	"fp_swing_knife_a": ("knife_combat", 0.2, [
		[0.0, None], [0.09, [0.25, -0.13, -0.38], [0.45, 0.75, -0.5], [-0.6, -0.1, -0.8], 1], [0.2, [0.04, -0.13, -0.54], [-0.1, 0.5, -0.86], [-0.85, -0.45, -0.25], 1],
		[0.31, [-0.12, -0.18, -0.47], [-0.75, 0.35, -0.55], [-0.6, -0.65, -0.45], 1], [0.48, [-0.1, -0.24, -0.42], [-0.7, 0.4, -0.6], [-0.5, -0.75, -0.4], 1], [1.0, None]]),
	# thrust, the blade rolled flat
	"fp_swing_knife_b": ("knife_combat", 0.2, [
		[0.0, None], [0.09, [0.2, -0.19, -0.33], [-0.1, 0.5, -0.86], [-0.3, -0.8, -0.5], 1], [0.2, [0.06, -0.13, -0.62], [-0.05, 0.36, -0.93], [-0.5, -0.8, -0.3], 1],
		[0.3, [0.05, -0.14, -0.6], [-0.08, 0.36, -0.93], [-0.55, -0.75, -0.3], 1], [0.55, [0.13, -0.2, -0.44], [-0.25, 0.5, -0.83], [-0.2, -0.85, -0.45], 1], [1.0, None]]),
}


def frame(tip, edge):
	z = -np.array(tip, float); z /= np.linalg.norm(z)
	y = -np.array(edge, float); y -= z * y.dot(z); y /= np.linalg.norm(y)
	return R.from_matrix(np.column_stack([np.cross(y, z), y, z]))


# Degrees each wrist bends with the weapon turned by `r` (Rotation) and its grip at `grip`.
def strain(weapon, r, grip, fp):
	out = []
	for (at, kn), side in zip(WRIST[weapon], ("right", "left")):
		arm = grip + r.apply(at) - np.array(fp["anchor_" + side])
		out.append(np.degrees(np.arccos(np.clip(r.apply(kn).dot(arm) / np.linalg.norm(arm) / np.linalg.norm(kn), -1, 1))))
	return out


# A bat along `tip`, rolled for the straightest wrists, but not jumping away from the roll before (`last` Rotation).
def roll_for_wrists(weapon, tip, grip, fp, last):
	best = None
	up = [0, -1, -0.2] if abs(tip[1]) < 0.9 else [0, 0, -1]
	for d in range(0, 360, 3):
		f = frame(tip, up)
		f = R.from_rotvec(-f.as_matrix()[:, 2] * np.radians(d)) * f
		cost = max(strain(weapon, f, grip, fp)) + 0.12 * np.degrees((f * last.inv()).magnitude())
		if best is None or cost < best[0]:
			best = (cost, f)
	return best[1]


def clip(cid, weapon, hit, keys, feel, fp):
	rest = feel["fp_melee"][weapon]
	x, y, z = rest["rot_deg"]
	base = R.from_euler("YXZ", [y, x, z], degrees=True)
	grip = np.array(rest["grip_m"])
	prev = base
	out, last = [], np.zeros(3)
	for k in keys:
		off, e = np.zeros(3), np.zeros(3)
		free = 1 if weapon == "knife_combat" else 0
		if k[1] is not None:
			off = np.array(k[1]) - grip
			now = frame(k[2], k[3]) if k[3] is not None else roll_for_wrists(weapon, k[2], np.array(k[1]), fp, prev)
			turn = now * base.inv()
			prev = now
			free = k[4]
			yy, xx, zz = turn.as_euler("YXZ", degrees=True)
			alts = [np.array([xx, yy, zz]), np.array([180 - xx, yy + 180, zz + 180])]
			alts = [a - 360 * np.round((a - last) / 360) for a in alts]
			e = min(alts, key=lambda a: np.abs(a - last).sum())
			last = e
		print("%-18s t %.2f wrists %s" % (cid, k[0], [round(float(x)) for x in strain(weapon, R.from_euler("YXZ", [e[1], e[0], e[2]], degrees=True) * base, grip + off, fp)]))
		out.append([k[0], [round(float(v), 4) for v in off], [round(float(v), 1) for v in e], free])
	return {"spline": True, "hit": hit, "keys": out}


def main():
	feel = json.load(open(FEEL))
	fp = json.load(open(GRIPS))["fp"]
	text = open(ANIMS).read()
	for cid, (weapon, hit, keys) in SWINGS.items():
		line = '\t\t"%s": %s' % (cid, json.dumps(clip(cid, weapon, hit, keys, feel, fp)))
		if re.search(r'^\t\t"%s": .*$' % cid, text, re.M):
			text = re.sub(r'^\t\t"%s": .*?(,?)$' % cid, lambda m: line + m.group(1), text, flags=re.M)
		else:
			text = text.replace('\n\t},\n\t"weapons": {', ',\n' + line + '\n\t},\n\t"weapons": {', 1)
	json.loads(text)
	open(ANIMS, "w").write(text)


main()
