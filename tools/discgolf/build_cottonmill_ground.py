# build_cottonmill_ground — D-129: Cottonmill's ground from the hole lines in data/discgolf/courses.json, matched to
# the user's photos of the course: (1) data/landmarks/cottonmill_paint.json - leaf litter around every tee and
# basket and down each fairway (soft edges), a worn dirt path from each tee pad to its basket; (2) rewrites
# data/discgolf/cottonmill_trees.json - the traced tree spots kept, kinds re-picked to the photo mix (mostly cedars
# and pines, some spruce, bare cottonwoods / dead trees), plus "leaf_litter" drifts (3D fallen leaves) around the
# tees, baskets and along the paths. Deterministic (fixed seed); re-run after changing a hole, then rebuild the
# Cottonmill cells (tools/map_import/rebuild_cottonmill.tscn). Run from the project root: python3 tools/discgolf/build_cottonmill_ground.py
# Depends on: nothing but the data files.
import json
import math
import random

COURSES = "data/discgolf/courses.json"
TREES = "data/discgolf/cottonmill_trees.json"
PAINT = "data/landmarks/cottonmill_paint.json"
TREE_MIX = [("tree_cedar", 40), ("tree_pine", 25), ("tree_spruce", 10), ("tree_bare", 25)]  # cottonwoods are bare in the photos
LEAF_HALF_W = 9.0      # leaf litter half-width down a fairway, m
LEAF_SPOT_R = 10.0     # leaf litter round a tee / basket
PATH_W = 3.8           # worn dirt path width incl. its soft edges (the fade is the dirt material's edge_m)
PATH_WIGGLE = 0.45     # the path wanders up to this far either side of the straight line, m
PATH_FROM_TEE = 1.2    # path starts at the pad's front edge (DiscCourse puts the tee point 1.2 m from it)
PATH_TO_BASKET = 2.5   # and stops this short of the basket


def circle(c, r, n=16):
    return [[round(c[0] + r * math.cos(i * math.tau / n), 2), round(c[1] + r * math.sin(i * math.tau / n), 2)] for i in range(n)]


def main():
    course = json.load(open(COURSES, encoding="utf-8"))["cottonmill"]
    ox, oz = course["box"]
    loc = lambda p: (p[0] - ox, p[1] - oz)
    rng = random.Random(129)
    polys, paths, leaves = [], [], []
    for h in course["holes"]:
        line = [loc(h["tee"])] + [loc(v) for v in h.get("via", [])] + [loc(h["basket"])]
        tee, basket = line[0], line[-1]
        polys.append({"mat": "leaves", "poly": circle(tee, LEAF_SPOT_R)})
        polys.append({"mat": "leaves", "poly": circle(basket, LEAF_SPOT_R)})
        for a, b in zip(line, line[1:]):
            d = (b[0] - a[0], b[1] - a[1])
            n = math.hypot(*d)
            if n < 0.5:
                continue
            u = (d[0] / n, d[1] / n)
            s = (-u[1] * LEAF_HALF_W, u[0] * LEAF_HALF_W)
            polys.append({"mat": "leaves", "poly": [[round(a[0] - s[0], 2), round(a[1] - s[1], 2)], [round(b[0] - s[0], 2), round(b[1] - s[1], 2)],
                                                    [round(b[0] + s[0], 2), round(b[1] + s[1], 2)], [round(a[0] + s[0], 2), round(a[1] + s[1], 2)]]})
        # the path: trimmed at both ends
        pts = [list(p) for p in line]
        for end, cut in ((0, PATH_FROM_TEE), (-1, PATH_TO_BASKET)):
            p, q = pts[end], pts[1 if end == 0 else -2]
            d = (q[0] - p[0], q[1] - p[1])
            n = math.hypot(*d)
            pts[end] = [p[0] + d[0] / n * min(cut, n * 0.4), p[1] + d[1] / n * min(cut, n * 0.4)]
        # wander: points every ~4 m pushed sideways by two slow sine waves (never at the ends)
        wavy = [pts[0]]
        ph1, ph2 = rng.random() * math.tau, rng.random() * math.tau
        dist = 0.0
        for a, b in zip(pts, pts[1:]):
            d = (b[0] - a[0], b[1] - a[1])
            n = math.hypot(*d)
            steps = max(1, int(n / 4.0))
            for k in range(1, steps + 1):
                t = k / steps
                q = [a[0] + d[0] * t, a[1] + d[1] * t]
                if not (b is pts[-1] and k == steps):
                    w = PATH_WIGGLE * (0.6 * math.sin((dist + n * t) / 9.0 + ph1) + 0.4 * math.sin((dist + n * t) / 3.7 + ph2))
                    q = [q[0] - d[1] / n * w, q[1] + d[0] / n * w]
                wavy.append(q)
            dist += n
        width = round(PATH_W * rng.uniform(0.88, 1.12), 2)
        paths.append({"mat": "dirt", "width": width, "line": [[round(p[0], 2), round(p[1], 2)] for p in wavy]})
        # 3D leaf drifts: round the tee (off the pad), round the basket, along both path edges
        dirn = (line[1][0] - tee[0], line[1][1] - tee[1])
        dn = math.hypot(*dirn)
        dirn = (dirn[0] / dn, dirn[1] / dn)
        k = 0
        while k < 16:
            a, r = rng.random() * math.tau, rng.uniform(1.6, 6.0)
            p = (tee[0] + math.cos(a) * r, tee[1] + math.sin(a) * r)
            along = (p[0] - tee[0]) * dirn[0] + (p[1] - tee[1]) * dirn[1]
            side = -(p[0] - tee[0]) * dirn[1] + (p[1] - tee[1]) * dirn[0]
            if abs(along) < 2.3 and abs(side) < 1.2:
                continue
            leaves.append(p)
            k += 1
        for _ in range(12):
            a, r = rng.random() * math.tau, rng.uniform(1.0, 5.0)
            leaves.append((basket[0] + math.cos(a) * r, basket[1] + math.sin(a) * r))
        for a, b in zip(pts, pts[1:]):
            d = (b[0] - a[0], b[1] - a[1])
            n = math.hypot(*d)
            u = (d[0] / n, d[1] / n)
            t = rng.uniform(0, 3)
            while t < n:
                for sgn in (-1, 1):
                    off = sgn * rng.uniform(PATH_W * 0.35, PATH_W * 0.5 + 2.2)
                    leaves.append((a[0] + u[0] * t - u[1] * off, a[1] + u[1] * t + u[0] * off))
                t += rng.uniform(5.0, 8.0)
    paint = {
        "note": "Cottonmill disc golf ground (D-129), generated by tools/discgolf/build_cottonmill_ground.py from the hole lines in data/discgolf/courses.json; landmark-local to cottonmill_dgc (origin = the course box). Leaf litter (Poly Haven 'Leaves Forest Ground', CC0) round every tee and basket and down each fairway, fading out over edge_m; a worn dirt path from each tee pad to its basket that wanders a little and fades into the leaves at its edges (the user's photos).",
        "materials": {
            "leaves": {"texture": "leaf_litter", "tile_m": 1.6, "color": [0.95, 0.92, 0.88], "edge_m": 5.0, "noise_m": 9.0, "breakup": 1.0},
            "dirt": {"texture": "gravel_shoulder", "tile_m": 3.0, "color": [0.82, 0.78, 0.72], "edge_m": 1.4, "noise_m": 4.0, "breakup": 0.9},
        },
        "layers": ["leaves", "dirt"],
        "polys": polys,
        "paths": paths,
    }
    json.dump(paint, open(PAINT, "w", encoding="utf-8"), indent="\t")
    trees = json.load(open(TREES, encoding="utf-8"))
    total = sum(w for _, w in TREE_MIX)
    plants = []
    for e in trees["plants"]:
        if e[0] == "leaf_litter":
            continue
        kind = e[0]
        if kind != "tree_bare":
            r = random.Random(f"{e[1]:.1f},{e[2]:.1f}").random() * total
            for k, w in TREE_MIX:
                r -= w
                if r < 0:
                    kind = k
                    break
        plants.append([kind, e[1], e[2]])
    plants += [["leaf_litter", round(p[0] + ox, 2), round(p[1] + oz, 2)] for p in leaves]
    trees["plants"] = plants
    trees["note"] = trees["note"].split(" D-129:")[0] + " D-129: kinds re-picked to the user's photos (mostly cedar / pine, some spruce, bare trees for the leafless cottonwoods) and leaf_litter drifts (3D fallen leaves) round the tees, baskets and paths, by tools/discgolf/build_cottonmill_ground.py."
    json.dump(trees, open(TREES, "w", encoding="utf-8"), separators=(", ", ": "))
    from collections import Counter
    print("paint: %d leaf shapes, %d dirt paths; plants: %s" % (len(polys), len(paths), dict(Counter(p[0] for p in plants))))


if __name__ == "__main__":
    main()
