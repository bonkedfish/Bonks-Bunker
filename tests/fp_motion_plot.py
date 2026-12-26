# fp_motion_plot.py - D-213: draws the curves tests/fp_motion.gd wrote and prints the numbers that matter.
# Usage: python3 tests/fp_motion_plot.py out.png new_60.csv [before.csv] [t0 t1]   curves (new vs before)
#        python3 tests/fp_motion_plot.py --fps a_30.csv b_60.csv c_144.csv          largest difference between frame rates
# Depends on: numpy, matplotlib.
import sys
import numpy as np

COLS = "px py pz rx ry rz gx gy gz bx by bz ux uy uz sight_deg speed".split()


def load(path):
	rows = [l.strip().split(",") for l in open(path).read().splitlines()[1:]]
	return np.array([float(r[0]) for r in rows]), {c: np.array([float(r[i + 1]) for r in rows]) for i, c in enumerate(COLS)}, [r[-1] for r in rows]


def fps(paths):
	data = [load(p) for p in paths]
	at = np.arange(0.5, min(d[0][-1] for d in data), 1 / 60)
	for c, k, unit in [("px", 1000, "mm"), ("py", 1000, "mm"), ("pz", 1000, "mm"), ("rx", 1, "deg"), ("ry", 1, "deg"), ("rz", 1, "deg")]:
		r = [np.interp(at, d[0], d[1][c]) * k for d in data]
		out = []
		for x, p in zip(r, paths):
			d = np.abs(x - r[-1])
			out.append("%s p99 %.2f max %.2f at %.1fs" % (p.split("_")[-1][:-4], np.percentile(d, 99), d.max(), at[d.argmax()]))
		print("%s [%s] vs last (range %.1f): " % (c, unit, np.ptp(r[-1])) + " | ".join(out[:-1]))


def plot(out, new, old, t0, t1):
	import matplotlib
	matplotlib.use("Agg")
	import matplotlib.pyplot as plt
	plt.rcParams.update({"font.size": 9, "axes.edgecolor": "#c3c2b7", "text.color": "#0b0b0b", "axes.labelcolor": "#52514e",
		"xtick.color": "#52514e", "ytick.color": "#52514e"})
	fig, ax = plt.subplots(6, 1, figsize=(16, 13), sharex=True, facecolor="#ffffff")
	rows = [("px", 1000, "right mm"), ("py", 1000, "up mm"), ("pz", 1000, "back mm"), ("rx", 1, "pitch deg"), ("ry", 1, "yaw deg"), ("rz", 1, "roll deg")]
	for a, (c, k, name) in zip(ax, rows):
		if old:
			o = load(old)
			a.plot(o[0], o[1][c] * k, color="#f47230", lw=1.2, label="before")
		n = load(new)
		a.plot(n[0], n[1][c] * k, color="#257de0", lw=1.6, label="now")
		a.set_ylabel(name)
		a.set_facecolor("#ffffff")
		a.grid(color="#e1e0d9", lw=0.6)
		for s in ("top", "right"):
			a.spines[s].set_visible(False)
		m = (n[0] >= t0) & (n[0] <= t1)
		v = n[1][c][m] * k
		a.set_ylim(v.min() - 0.08 * np.ptp(v) - 0.1, v.max() + 0.08 * np.ptp(v) + 0.1)
	ax[0].legend(loc="upper right", frameon=False, ncol=2)
	ax[-1].set_xlim(t0, t1)
	ax[-1].set_xlabel("seconds")
	fig.suptitle("Where Viewmodel places the held weapon (camera space, before the animation clips)", x=0.01, ha="left")
	fig.tight_layout()
	fig.savefig(out, dpi=75)


if sys.argv[1] == "--fps":
	fps(sys.argv[2:])
else:
	a = sys.argv[2:]
	span = [float(x) for x in a if not x.endswith(".csv")] or [0.5, 58.5]
	csv = [x for x in a if x.endswith(".csv")]
	plot(sys.argv[1], csv[0], csv[1] if len(csv) > 1 else "", *span)
