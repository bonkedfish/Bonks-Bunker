#!/usr/bin/env python3
"""club_turf.py - D-227 the grass and the planting of the Kearney Country Club. Rewrites the paint layers of data/landmarks/country_club_paint.json (the shapes stay as the map gave
them: mown grass with lanes and a fringe on the holes the new members still keep, dry, bare and overgrown on the others) and writes data/landmarks/country_club_plants.json (old trees,
hedges' neighbours, flower beds near the house; high grass and flowers on the holes that went wild). Run from the project root after a change; both are read by build_cells.
The lies of the golf game come from data/golf/country_club_course.json and do not depend on any of this."""
import json, math, random
PAINT, PLANTS = "data/landmarks/country_club_paint.json", "data/landmarks/country_club_plants.json"
AT = (-153.0, -2394.0)
HOLES = json.load(open("data/golf/country_club_course.json"))["holes"]
KEPT = {1, 2, 9, 10, 11, 18}          # the holes the greens committee still mows (all within sight of the house)
GROUPS = {"fairway": 3, "green": 2}   # the lanes run three ways on fairways, two on greens
R = random.Random(2271)


def mid(poly): return (sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly))


def seg_dist(p, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]; t = max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / max(dx * dx + dz * dz, 1e-6)))
    return math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dz)


def hole_of(mat, m):
    if mat == "green": return min(range(18), key=lambda i: math.dist(m, HOLES[i]["cup"])) + 1
    if mat == "tee": return min(range(18), key=lambda i: math.dist(m, HOLES[i]["tee"])) + 1
    return min(range(18), key=lambda i: seg_dist(m, HOLES[i]["tee"], HOLES[i]["cup"])) + 1


def inside(p, poly):
    c = False; j = len(poly) - 1
    for i in range(len(poly)):
        (x1, z1), (x2, z2) = poly[i], poly[j]
        if (z1 > p[1]) != (z2 > p[1]) and p[0] < (x2 - x1) * (p[1] - z1) / (z2 - z1) + x1: c = not c
        j = i
    return c


def materials():
    base = {"fairway": {"texture": "grass_dry", "tile_m": 1.9, "edge_m": 2.6, "noise_m": 6.0, "breakup": .9}, "tee": {"texture": "grass_dry", "tile_m": 1.3, "edge_m": .5, "noise_m": 3.0, "breakup": .5},
            "green": {"texture": "grass_dry", "tile_m": .8, "edge_m": .9, "noise_m": 3.0, "breakup": .5}}
    kept = {"fairway": {"color": [.50, .60, .33], "stripe_m": 5.5, "stripe_gain": .10, "fringe_m": 3.2, "fringe_tint": [.90, .94, .84], "dry": .42, "dry_tint": [1.42, 1.16, .86], "dry_m": 31.0, "bare": .12},
            "tee": {"color": [.42, .55, .29], "stripe_m": 1.2, "stripe_gain": .07, "fringe_m": .6, "fringe_tint": [.86, .92, .8], "dry": .35, "dry_tint": [1.4, 1.15, .85], "dry_m": 9.0, "bare": .5},
            "green": {"color": [.40, .56, .28], "stripe_m": 1.5, "stripe_gain": .09, "fringe_m": 1.7, "fringe_tint": [.74, .82, .66], "dry": .22, "dry_tint": [1.35, 1.12, .8], "dry_m": 14.0, "bare": .08}}
    wild = {"fairway": {"color": [.58, .57, .35], "fringe_m": 2.0, "fringe_tint": [.95, .95, .9], "dry": .85, "dry_tint": [1.30, 1.08, .80], "dry_m": 27.0, "bare": .42, "stripe_m": 5.5, "stripe_gain": .025},
            "tee": {"color": [.52, .54, .31], "dry": .8, "dry_tint": [1.3, 1.08, .8], "dry_m": 8.0, "bare": .7},
            "green": {"color": [.50, .54, .30], "fringe_m": 1.7, "fringe_tint": [.82, .85, .72], "dry": .8, "dry_tint": [1.38, 1.10, .78], "dry_m": 11.0, "bare": .6}}
    out = {}
    for m in ("fairway", "tee", "green"):
        for state, src in (("kept", kept), ("wild", wild)):
            for g in range(GROUPS.get(m, 1) if "stripe_m" in src[m] else 1):
                a = math.radians(18 + 180.0 / 3.3 * g + (30 if m == "green" else 0))
                out["%s_%s%s" % (m, state, g or "")] = {**base[m], **src[m], **({"stripe_dir": [round(math.cos(a), 3), round(math.sin(a), 3)]} if "stripe_m" in src[m] else {})}
    return out


def paint():
    d = json.load(open(PAINT)); mats = materials()
    for k in ("bunker", "path"): mats[k] = d["materials"][k]
    mats["bunker"] = {**mats["bunker"], "dry": .5, "dry_tint": [.80, .84, .72], "dry_m": 9.0, "bare": .3, "bare_col": [.20, .21, .11]}
    for p in d["polys"]:
        m = p["mat"].split("_")[0]
        if m == "bunker": continue
        n = hole_of(m, mid(p["poly"])); st = "kept" if n in KEPT else "wild"; g = n % GROUPS.get(m, 1)
        k = "%s_%s%s" % (m, st, g or ""); p["mat"] = k if k in mats else "%s_%s" % (m, st)
    used = {p["mat"] for p in d["polys"]} | {p["mat"] for p in d["paths"]}
    order = [k for k in mats if k in used and k[0] == "f"] + [k for k in mats if k in used and k[0] == "t"] + [k for k in mats if k in used and k[0] == "g"] + ["bunker", "path"]
    d["materials"] = {k: mats[k] for k in order}; d["layers"] = order
    json.dump(d, open(PAINT, "w")); return d


def plants(d):
    """Map metres. Near the house by hand (its frame), on the course where nobody mows."""
    out = []
    def put(kind, x, z): out.append([kind, round(x + AT[0], 2), round(z + AT[1], 2)])
    trees = {"tree_bur_oak": [(-33.5, 9), (30.5, 13.5), (-37, -27), (10.5, 41), (14, 78), (46, 48), (-45, 84)],
             "tree_elm": [(-31, 24), (6.5, 17.6), (-13.5, 38), (31, -47), (-20, -44), (34, 27), (12.4, 62), (-28, 71)],
             "tree_maple": [(-31.6, -6), (16, 21.6), (-34.5, 39.5), (21, 55), (4, -47), (49, 34)],
             "tree_hackberry": [(-46, 58), (56, 34), (101, 52), (100, 77), (-42, 20)],
             "tree_spruce": [(-31, -36), (-35.5, -39), (55.5, -40), (56, -33), (57, -20), (-14, 110), (18, 108), (52, 84), (62, 85), (74, 86), (87, 85.5)],
             "tree_catalpa": [(23, 34), (-24, 40)], "tree_siberian_elm": [(-52, 70), (61, 2)]}
    for z in (106.5, 88.5, 78.2, 64.5): trees["tree_elm"] += [(-8.6 + R.uniform(-.5, .5), z), (13.4 + R.uniform(-.5, .5), z - 3.5)]
    for k, ps in trees.items():
        for x, z in ps: put(k, x, z)
    # beds: rows of flowers with low evergreens, along the terrace, round the circle, by the gate, at the walls
    def bed(x0, z0, x1, z1, n, wide=1.0, bush=("tree_juniper", "tree_lilac", "tree_bush_round"), every=5, grass=.18):
        for i in range(n):
            t = (i + .5) / n; dx, dz = x1 - x0, z1 - z0; L = math.hypot(dx, dz); s = R.uniform(-wide / 2, wide / 2)
            k = bush[(i // every) % len(bush)] if bush and i % every == every // 2 else ("tall_grass" if R.random() < grass else "wildflowers")
            put(k, x0 + dx * t - dz / L * s, z0 + dz * t + dx / L * s)
    bed(-5.0, 8.7, 9.6, 8.7, 26, 1.1); bed(14.2, 8.7, 26.4, 8.7, 22, 1.1); bed(-25.0, 6.6, -25.0, 13.0, 9, 1.0); bed(-5.0, 5.0, -5.0, 8.0, 5, .6, None)
    for a0, a1 in ((32, 72), (112, 150), (208, 252), (290, 330)):
        for i in range(12):
            a = math.radians(a0 + (a1 - a0) * (i + .5) / 12); r = 14.0 + R.uniform(0, 1.1)
            put("tree_juniper" if i % 6 == 3 else "wildflowers", -15 + r * math.sin(a), 18.5 + r * math.cos(a))
    for i in range(26):
        a = i * 2.4; r = 1.9 + 2.6 * ((i % 13) / 13.0); put("wildflowers", -15 + r * math.sin(a), 18.5 + r * math.cos(a))
    for s in (-1, 1): bed(2.3 + s * 6.4, 101.2, 2.3 + s * 13.6, 101.6, 12, .9, ("tree_juniper",), 6)
    bed(-26.4, -19.0, -26.4, -6.0, 12, .7, ("tree_lilac",), 4); bed(27.6, 0.5, 27.6, 7.0, 8, .8); bed(17.0, -5.0, 26.5, -5.0, 1, .1, None)
    bed(-34, 43.0, -8, 43.0, 16, 1.0, ("tree_bush_round", "tree_lilac"), 3, .5)
    for x, z in ((-30.4, -30.8), (-28.6, -33.4), (15.6, -44), (22, -44.6), (28.2, 9.8), (-3.4, 12.6), (14.8, 12.8), (-29.4, 15.6)): put("tree_lilac", x, z)
    near = len(out)
    # the wild holes: grass up to the knee, thicker along the edges
    lx, lz = -153.0 - AT[0], -2394.0 - AT[1]
    for p in d["polys"]:
        m, st = p["mat"].split("_")[0], p["mat"]
        if "wild" not in st or m == "tee": continue
        xs, zs = [q[0] for q in p["poly"]], [q[1] for q in p["poly"]]; area = (max(xs) - min(xs)) * (max(zs) - min(zs))
        want = int(min(70, area / 260)) if m == "fairway" else 7; tries = 0
        while want > 0 and tries < 900:
            tries += 1; x, z = R.uniform(min(xs), max(xs)), R.uniform(min(zs), max(zs))
            if not inside((x, z), p["poly"]) or math.sin(x * .061 + z * .023) + math.sin(z * .07 - x * .018) < .1: continue
            if any(math.dist((x, z), h["cup"]) < 3.5 or math.dist((x, z), h["tee"]) < 5 for h in HOLES): continue
            put("tall_grass" if R.random() < .8 else "wildflowers", x, z); want -= 1
            for _ in range(R.randint(1, 3)): put("tall_grass", x + R.uniform(-1.5, 1.5), z + R.uniform(-1.5, 1.5))
    json.dump({"note": "Written by tools/places/club/club_turf.py (D-227): change it there. Map metres.", "plants": out}, open(PLANTS, "w"))
    print("club turf: %d layers, %d plants by the house, %d on the wild holes" % (len(d["layers"]), near, len(out) - near))


if __name__ == "__main__": plants(paint())
