#!/usr/bin/env python3
"""find_lots.py - D-227 where the town's car parks are: reads the map and writes data/map/parking_lots.json (run from the project root, about a minute; run it again after a change of the map, the landmarks
or data/art/parking.json, then rebuild the cells it prints). A lot = an OSM parking outline, or (none drawn) the ground round the parking aisles, minus streets with their walks, buildings, water, the
landmarks' own ground and other_ground. In it: stalls along every aisle (or along rows of our own where the map has none), kerbs, islands, lamps, wheel stops, cart returns, signs.
All in map metres (x east, z south). Read by tools/map_import/parking/parking_lots.gd. Needs shapely 2.1+, numpy."""
import glob, json, math, random, sys
import numpy as np
from shapely import constrained_delaunay_triangles, make_valid
from shapely.geometry import LineString, MultiPolygon, Point, Polygon, box
from shapely.ops import linemerge, unary_union
from shapely.strtree import STRtree

T = json.load(open("data/art/parking.json")); CFG = json.load(open("data/map/import_config.json")); ST = json.load(open("data/art/streets.json"))
LAT, LON = CFG["center_lat"], CFG["center_lon"]; S = 111320.0 * math.cos(math.radians(LAT))
loc = lambda g: ((g["lon"] - LON) * S, -(g["lat"] - LAT) * 110540.0)
A = CFG["area"]; CELL = CFG["cell_size_m"]; X0, Z0 = A["x_min_m"], A["z_min_m"]; MAP = box(X0, Z0, X0 + A["cells_x"] * CELL, Z0 + A["cells_z"] * CELL)
WIDTH = {"motorway": 14, "trunk": 12, "primary": 12, "secondary": 10, "tertiary": 9, "residential": 7.5, "unclassified": 7, "living_street": 6, "service": 4.5, "track": 3}  # build_cells.gd ROAD_WIDTHS
PITCH, DEEP, HALF, LEAST = (T["stall"][k] for k in ("pitch_m", "depth_m", "aisle_half_m", "aisle_half_least_m"))
r2 = lambda v: round(float(v), 2)
polys = lambda g: [] if g is None or g.is_empty else [g] if g.geom_type == "Polygon" else [q for p in getattr(g, "geoms", []) for q in polys(p)]
lines = lambda g: [] if g is None or g.is_empty else [g] if g.geom_type == "LineString" else [q for p in getattr(g, "geoms", []) for q in lines(p)]


def ways(path):
    return [(e["id"], [loc(g) for g in e["geometry"]], e.get("tags", {})) for e in json.load(open(path))["elements"] if e["type"] == "way" and e.get("geometry")]


def landmark_ground():
    """What the landmarks stand on, on the map; and the OSM ways they take away."""
    out = []; gone = set(); lm = json.load(open("data/map/landmarks.json")); lm.update(json.load(open("data/map/pois.json")).get("pois", {}))
    def rect(l, r):
        a = math.radians(l.get("rotation_deg", 0)); x, z = (l["lon"] - LON) * S, -(l["lat"] - LAT) * 110540.0
        return Polygon([(x + u * math.cos(a) + v * math.sin(a), z - u * math.sin(a) + v * math.cos(a)) for u, v in ((r[0], r[1]), (r[2], r[1]), (r[2], r[3]), (r[0], r[3]))])
    for k, l in lm.items():
        if not isinstance(l, dict) or "lat" not in l: continue
        gone |= set(l.get("replaces_osm_ways", [])) | set(l.get("replaces_roads", []))
        if k in T["skip_landmarks"]: continue
        out += [rect(l, r).buffer(.05) for r in l.get("no_plant_rects", []) + l.get("ground_holes", [])]
    for f in glob.glob("data/landmarks/places/*.json"):  # the places bring asphalt of their own
        for p in json.load(open(f))["places"].values():
            a = math.radians(p["rot"]); w = lambda u, v: (p["at"][0] + u * math.cos(a) + v * math.sin(a), p["at"][1] - u * math.sin(a) + v * math.cos(a))
            for t in p.get("out", []):
                if t[0] in ("lot", "walk") and len(t) > 4: out += [Polygon([w(q[0], q[1]), w(q[2], q[1]), w(q[2], q[3]), w(q[0], q[3])]).buffer(.02) for q in t[4]["rects"]]
    return out, gone


def opened(g, r): return g.buffer(-r, join_style="mitre").buffer(r, join_style="mitre", mitre_limit=2.0).intersection(g)


def find():
    W = ways(CFG["source_path"].replace("res://", "")); own, gone = landmark_ground(); W = [w for w in W if w[0] not in gone]
    walk = ST["sidewalk"]["parkway_m"] + ST["sidewalk"]["width_m"] + .1
    streets = [(LineString(p), WIDTH[t["highway"]] / 2 + (walk if t["highway"] in ST["sidewalk_kinds"] else .35), t) for _, p, t in W if t.get("highway") in WIDTH and t["highway"] != "service" and len(p) > 1]
    paths = [LineString(p).buffer(1.1) for _, p, t in W if t.get("highway") in ("footway", "path", "cycleway", "pedestrian") and t.get("footway") != "crossing" and len(p) > 1]
    service = [(LineString(p), t) for _, p, t in W if t.get("highway") == "service" and len(p) > 1]
    houses = [make_valid(Polygon(p)) for _, p, t in W if "building" in t and len(p) > 3]
    for b in json.load(open(CFG["buildings_path"].replace("res://", "")))["buildings"]:  # Microsoft's, where the map has none
        q = make_valid(Polygon([loc({"lon": c[0], "lat": c[1]}) for c in b["coords"]]))
        if q.area > 8: houses.append(q)
    water = [Polygon(p).buffer(2) for _, p, t in W if t.get("natural") == "water" and len(p) > 3]
    R = ways("data/map/source/kearney_rail_parking.osm.json"); rail = [LineString(p).buffer(6.5) for _, p, t in R if t.get("railway") == "rail"]
    outlines = [(i, make_valid(Polygon(p)), t) for i, p, t in R if t.get("amenity") == "parking" and len(p) > 3 and t.get("parking") != "street_side"]
    aisles = [g for g, t in service if t.get("service") == "parking_aisle"]
    other = [box(*r) for k, r in T["others_ground"].items() if k != "note"]
    drawn = unary_union([p for _, p, _ in outlines])
    more = unary_union([g.buffer(HALF + DEEP + .2, cap_style="flat", join_style="mitre") for a in aisles for g in lines(a.difference(drawn))])
    more = more.buffer(4.5, join_style="mitre", mitre_limit=2).buffer(-4.5, join_style="mitre", mitre_limit=2)
    near = STRtree(houses)
    all_ = unary_union([drawn, more]).intersection(MAP.buffer(-3))
    taken = unary_union([g.buffer(h, cap_style="round") for g, h, _ in streets] + paths + [houses[i].buffer(1.0, join_style="mitre") for i in near.query(all_, predicate="dwithin", distance=2)] + water + rail + own + other)
    lots = [p.simplify(.12) for g in polys(all_.difference(taken)) for p in polys(opened(g, 1.3)) if p.area > 60]
    # a lot nothing leads to gets a drive to the nearest road
    hard = unary_union([houses[i].buffer(.6) for i in near.query(all_, predicate="dwithin", distance=50)] + water + rail + own + other + [g.buffer(h - (walk_of(t) if h > 6 else 0)) for g, h, t in streets]); roads = [(g, WIDTH[t["highway"]] / 2) for g, _, t in streets if t["highway"] not in ("motorway", "trunk", "motorway_link")] + [(g, 2.25) for g, _ in service]
    for k, p in enumerate(lots):
        if any(g.distance(p) < 2.4 for g, _ in service): continue
        best = None
        for g, h in sorted(roads, key=lambda r: r[0].distance(p))[:8]:
            if g.distance(p) > 60: continue
            for u in np.arange(0, p.exterior.length, 2.0):
                a = p.exterior.interpolate(u); b = g.interpolate(g.project(a)); L = a.distance(b)
                if not 1 < L < 60 or (best and L > best[0]): continue
                d = ((b.x - a.x) / L, (b.y - a.y) / L); q = LineString([(a.x - d[0] * 3, a.y - d[1] * 3), (b.x, b.y)]).buffer(3.2, cap_style="flat"); r = [z for z in polys(q.difference(hard)) if z.distance(a) < .01]
                if r and r[0].area > .8 * (6.4 * max(L + 3 - h - .3, 1)) and r[0].intersection(p).area > 6: best = (L, r[0])
        if best: lots[k] = max(polys(unary_union([p, best[1]]).buffer(.05, join_style="mitre").simplify(.1)), key=lambda z: z.area)
        else: print("no way to", [round(v) for v in p.centroid.coords[0]], round(p.area))
    lots.sort(key=lambda p: (round(p.centroid.x), round(p.centroid.y)))
    return lots, outlines, service, streets, houses, W, unary_union(own), taken


def seg_rect(a, d, u0, u1, v0, v1):
    n = (-d[1], d[0]); q = lambda u, v: (a[0] + d[0] * u + n[0] * v, a[1] + d[1] * u + n[1] * v)
    return Polygon([q(u0, v0), q(u1, v0), q(u1, v1), q(u0, v1)])


def axis(p):
    """Its main direction, and how long and wide it is."""
    c = list(p.minimum_rotated_rectangle.exterior.coords); e = [(math.dist(c[i], c[i + 1]), c[i], c[i + 1]) for i in range(2)]; e.sort(key=lambda q: -q[0]); L, a, b = e[0]
    return ((b[0] - a[0]) / L, (b[1] - a[1]) / L), L, e[1][0], a if ((c[2][0] - a[0]) * -(b[1] - a[1]) + (c[2][1] - a[1]) * (b[0] - a[0])) >= 0 else b


def blocks(p):
    """A lot of several arms cut into them, along its longest edges."""
    from shapely.ops import split
    if p.area > .82 * p.convex_hull.area: return [p]
    q = p.simplify(1.0); c = list(q.exterior.coords)[:-1]; a = max(range(len(c)), key=lambda i: math.dist(c[i], c[i - 1])); d = ((c[a][0] - c[a - 1][0]), (c[a][1] - c[a - 1][1])); L = math.hypot(*d); d = (d[0] / L * 900, d[1] / L * 900); out = [p]; s = 1 if q.exterior.is_ccw else -1
    for i in range(len(c)):
        u, v, w = c[i - 1], c[i], c[(i + 1) % len(c)]
        if s * ((v[0] - u[0]) * (w[1] - v[1]) - (v[1] - u[1]) * (w[0] - v[0])) < -.2 * math.dist(u, v) * math.dist(v, w):
            cut = LineString([(v[0] - d[0], v[1] - d[1]), (v[0] + d[0], v[1] + d[1])]); out = [z for g in out for z in polys(split(g, cut))]
    return [z for z in out if z.area > 90]


def own_aisles(p):
    """Rows of our own for a lot whose aisles nobody has drawn."""
    b = blocks(p)
    if len(b) > 1 or b and b[0] is not p: return [q for z in b for q in rows_in(z)]
    return rows_in(p)


def rows_in(p):
    d, L, w, a = axis(p); n = (-d[1], d[0]); m = p.minimum_rotated_rectangle.centroid; out = []
    k = max(1, round(w / 16.6)) if w > 14.5 else 1; step = w / k
    for i in range(k):
        v = -w / 2 + step * (i + .5) if w > 14.5 else -w / 2 + min(DEEP + HALF + .2, max(w - HALF, w / 2))
        c = (m.x + n[0] * v, m.y + n[1] * v); g = LineString([(c[0] - d[0] * L, c[1] - d[1] * L), (c[0] + d[0] * L, c[1] + d[1] * L)]).intersection(p.buffer(-3.0))
        out += [q for q in lines(g) if q.length > 6]
    return out


def simple(p):
    """A polygon with holes cut into pieces without."""
    if not p.interiors: return [p]
    h = max(p.interiors, key=lambda r: Polygon(r).area); c = Polygon(h).centroid; x0, z0, x1, z1 = p.bounds
    return [q for b in (box(x0 - 1, z0 - 1, c.x, z1 + 1), box(c.x, z0 - 1, x1 + 1, z1 + 1)) for g in polys(p.intersection(b)) if g.area > .02 for q in simple(g)]


def lay(i, p, ctx):
    outlines, service, streets, houses, near_h, doors, W = ctx; rng = random.Random(227000 + round(p.centroid.x) * 7 + round(p.centroid.y)); area = p.area
    tag = next((t for _, q, t in outlines if q.intersects(p) and q.intersection(p).area > .4 * area), {})
    concrete = str(tag.get("surface", "")).startswith("concrete") or (tag.get("surface") is None and rng.random() < T["concrete_share"])
    lanes = [(g, t.get("service") == "parking_aisle") for g, t in service if g.intersects(p)]
    marked = [g for g, a in lanes if a and g.intersection(p).length > 6]
    if sum(g.intersection(p).length for g in marked) * 2 * DEEP < .22 * area: marked += [q for g in own_aisles(p) for q in lines(g.difference(unary_union([m.buffer(HALF + DEEP) for m in marked]) if marked else Point(0, 0))) if q.length > 6]
    segs = []
    for g in marked:
        c = list(g.simplify(.4).coords)
        segs += [(a, b) for a, b in zip(c, c[1:]) if math.dist(a, b) > 5]
    segs.sort(key=lambda s: -math.dist(*s)); free = p.buffer(.06); through = unary_union([g.buffer(2.35, cap_style="flat") for g, a in lanes if not a] or [Point(0, 0)])
    rows = []; full = Polygon(); drive = unary_union([LineString(s).buffer(LEAST - .05, cap_style="flat") for s in segs] or [Point(0, 0)])
    for a, b in segs:
        L = math.dist(a, b); d = ((b[0] - a[0]) / L, (b[1] - a[1]) / L); n = int((L - .2) / PITCH); u0 = (L - n * PITCH) / 2
        for sd in (1, -1):
            best = []
            for h in (HALF, LEAST):  # a wide aisle where there is room
                ok = []
                for k in range(n):
                    r = seg_rect(a, d, u0 + k * PITCH, u0 + (k + 1) * PITCH, min(sd * h, sd * (h + DEEP)), max(sd * h, sd * (h + DEEP))); q = r.buffer(-.12)
                    ok.append(free.contains(q) and not full.intersects(q) and not drive.intersects(q) and not through.intersects(q))
                if sum(ok) > sum(best and best[1] or []) + (1 if h == LEAST else 0): best = (h, ok)
            if not best: continue
            h, ok = best; k = 0
            while k < n:
                if not ok[k]: k += 1; continue
                e = k
                while e < n and ok[e]: e += 1
                if e - k >= T["stall"]["least_in_row"]:
                    m = sd * (h + DEEP / 2); s0 = u0 + k * PITCH; o = (a[0] + d[0] * s0 - d[1] * m, a[1] + d[1] * s0 + d[0] * m); full = full.union(seg_rect(a, d, s0, u0 + e * PITCH, min(sd * h, sd * (h + DEEP)), max(sd * h, sd * (h + DEEP))))
                    rows.append({"o": o, "d": d, "n": e - k, "out": (-d[1] * sd, d[0] * sd), "a": (a, d, sd * h)})
                k = e
    # islands: the first and last place of a long row, kerbed, with what is left of a tree
    islands = []; mouths = unary_union([g.buffer(WIDTH["service"] / 2 + .5) for g, a in lanes] or [Point(0, 0)]); I = T["island"]; trees = area > I["least_lot_m2"] and rng.random() < I["share"] and not concrete
    inner = p.buffer(-1.0)
    for r in rows:
        r["skip"] = set()
        if trees and r["n"] >= I["least_stalls_in_row"]:
            for k in (0, r["n"] - 1):
                q = seg_rect((r["o"][0], r["o"][1]), r["d"], k * PITCH + .3, (k + 1) * PITCH - .3, -DEEP / 2 + .35, DEEP / 2 - .1).buffer(-.5).buffer(.5)
                if inner.contains(q): islands.append((q, k, r)); r["skip"].add(k)
    edge = [q.buffer(.75) for q, _, _ in islands]; merged = [q for q in polys(unary_union(edge).buffer(-.75))] if edge else []   # two back to back become one
    ground = p.difference(unary_union(merged)) if merged else p
    # doors: where people walked in, blue places near it
    hs = [houses[j] for j in near_h.query(p, predicate="dwithin", distance=T["blue_stalls"]["near_door_m"]) if houses[j].area > 220]; door = min(hs, key=lambda q: -q.area + q.distance(p) * 25) if hs else None
    st = []
    for ri, r in enumerate(rows):
        for k in range(r["n"]):
            if k in r["skip"]: continue
            u = (k + .5) * PITCH; st.append({"p": (r["o"][0] + r["d"][0] * u, r["o"][1] + r["d"][1] * u), "r": ri, "k": k, "use": ""})
    if door is not None and area > 350:
        for q in sorted(st, key=lambda q: Point(q["p"]).distance(door))[:T["blue_stalls"]["per_lot"]]: q["use"] = "blue"
    C = T["corral"]; shop = door is not None and door.area > 900 and (doors.get(id(door), "") in ("retail", "supermarket", "commercial", "yes", "")) and area > C["least_lot_m2"]
    if shop:
        mid = [q for q in st if q["use"] == "" and 1 < q["k"] < rows[q["r"]]["n"] - 2]; rng.shuffle(mid)
        for q in mid[:max(1, len(st) // C["stalls_per_corral"])]: q["use"] = "corral"
    # the pieces the asphalt is drawn in: rows (with lines), lanes (with wheel tracks), the rest
    parts = []; left = ground
    for r in rows:
        ks = [k for k in range(r["n"])]; runs = []; blue = {q["k"] for q in st if rows[q["r"]] is r and q["use"] == "blue"}
        for k in ks:
            kind = "blue" if k in blue else "row"
            if runs and runs[-1][0] == kind and runs[-1][2] == k: runs[-1][2] = k + 1
            else: runs.append([kind, k, k + 1])
        for kind, k0, k1 in runs:
            g = seg_rect(r["o"], r["d"], k0 * PITCH, k1 * PITCH, -DEEP / 2, DEEP / 2)
            for q in polys(g.intersection(left)):
                if q.area > .05: parts += [(kind, s, r["o"], r["d"]) for s in simple(q)]
            left = left.difference(g.buffer(.001, join_style="mitre"))
    for a, b in segs:
        L = math.dist(a, b); d = ((b[0] - a[0]) / L, (b[1] - a[1]) / L); g = seg_rect(a, d, 0, L, -LEAST, LEAST)
        for q in polys(g.intersection(left)):
            if q.area > .3: parts += [("lane", s, a, d) for s in simple(q)]
        left = left.difference(g)
    for g, isa in lanes:
        if isa: continue
        c = list(g.coords)
        for a, b in zip(c, c[1:]):
            L = math.dist(a, b)
            if L < 4: continue
            d = ((b[0] - a[0]) / L, (b[1] - a[1]) / L); q0 = seg_rect(a, d, 0, L, -LEAST, LEAST)
            for q in polys(q0.intersection(left)):
                if q.area > .3: parts += [("lane", s, a, d) for s in simple(q)]
            left = left.difference(q0)
    d0 = axis(p)[0]; c0 = (p.centroid.x, p.centroid.y)
    parts += [("rest", s, c0, d0) for q in polys(left) if q.area > .02 for s in simple(q)]
    # kerbs: round the lot (open where something drives in) and round the islands
    K = T["kerb"]; kerbs = []
    if rng.random() < K["share_of_lots"] and area > 250:
        opening = unary_union([mouths] + [g.buffer(h - (walk_of(t) if h > 6 else 0) + .2) for g, h, t in streets if g.distance(p) < 12])
        for ring in [p.exterior, *p.interiors]:
            g = LineString(ring.coords).difference(opening)
            for q in lines(linemerge(g) if g.geom_type == "MultiLineString" else g):
                run = []; pieces = max(1, int(q.length / 3.0))
                for k in range(pieces):
                    if rng.random() < K["gap_share"] * (1 if pieces > 2 else 0): run.append(None); continue
                    run.append((q.length * k / pieces, q.length * (k + 1) / pieces))
                kerbs += [c for c in cuts(q, run) if c.length > 1.0]
    def grass_side(c):  # every run is written so that the asphalt lies on the other side of (-dz, dx)
        k = max(range(len(c) - 1), key=lambda j: math.dist(c[j], c[j + 1])); a, b = c[k], c[k + 1]; L = math.dist(a, b); q = Point((a[0] + b[0]) / 2 - (b[1] - a[1]) / L * .08, (a[1] + b[1]) / 2 + (b[0] - a[0]) / L * .08)
        return c[::-1] if ground.contains(q) else c
    kerb = [[[r2(x), r2(z)] for x, z in grass_side(list(q.simplify(.02).coords))] for q in kerbs] + [[[r2(x), r2(z)] for x, z in grass_side(list(Polygon(m.exterior).simplify(.03).exterior.coords))] for m in merged]
    # what stands about
    lamps = []; La = T["lamp"]; ok_at = lambda x, z, r=.5: not mouths.buffer(r).contains(Point(x, z)) and not drive.buffer(r).contains(Point(x, z))
    if area > La["least_lot_m2"]:
        cand = [(m.centroid.x, m.centroid.y, 0.0) for m in merged]
        for r in rows:
            for k in range(1, r["n"]):  # at the head of the row, on a line between two places
                u = k * PITCH; v = DEEP / 2 + .12; x = r["o"][0] + r["d"][0] * u + r["out"][0] * v; z = r["o"][1] + r["d"][1] * u + r["out"][1] * v
                if p.buffer(.4).contains(Point(x, z)): cand.append((x, z, math.atan2(-r["out"][0], -r["out"][1])))
        for x, z, yaw in cand:
            if all(math.dist((x, z), q[:2]) > La["spacing_m"] for q in lamps) and ok_at(x, z) and not any(math.dist((x, z), q["p"]) < 2.4 for q in st): lamps.append((x, z, yaw))
    stops = []; Ws = T["wheel_stop"]
    for ri, r in enumerate(rows):
        if rng.random() < Ws["share_of_rows"]: stops += [(q["p"][0] + r["out"][0] * (DEEP / 2 - .55), q["p"][1] + r["out"][1] * (DEEP / 2 - .55), math.atan2(r["d"][0], r["d"][1]) + rng.uniform(-.06, .06) + math.pi / 2) for q in st if q["r"] == ri and q["use"] != "corral" and rng.random() < Ws["share_of_stalls"]]
    signs = []
    for q in st:
        r = rows[q["r"]]
        if q["use"] == "blue" and rng.random() < .75: x, z = q["p"][0] + r["out"][0] * (DEEP / 2 + .1), q["p"][1] + r["out"][1] * (DEEP / 2 + .1); signs.append((x, z, math.atan2(-r["out"][0], -r["out"][1]), "blue"))
    e = p.exterior; want = 0 if area < 500 else 1 if area < 3000 else 2
    for _ in range(40):
        if want == 0: break
        u = rng.random() * e.length; a, b = e.interpolate(u), e.interpolate((u + .5) % e.length); d = (b.x - a.x, b.y - a.y); L = math.hypot(*d) or 1; n = (-d[1] / L, d[0] / L); n = n if p.contains(Point(a.x + n[0] * .4, a.y + n[1] * .4)) else (-n[0], -n[1]); x, z = a.x - n[0] * .35, a.y - n[1] * .35
        if a.distance(mouths) < 1.0 or a.distance(mouths) > 14 or any(g.distance(Point(x, z)) < h - 2 for g, h, _ in streets): continue
        signs.append((x, z, math.atan2(*n), rng.choice(["customers", "tow", "no_parking"] if door is not None else ["no_parking", "tow", "hour"]))); want -= 1
    plants = []
    for m in merged:
        c = m.centroid; k = rng.random(); plants.append((c.x + rng.uniform(-.3, .3), c.y + rng.uniform(-.3, .3), "tree_bare" if k < .45 else "tree_honey_locust" if k < .62 else "tree_juniper" if k < .74 else "tall_grass"))
        for _ in range(rng.randint(2, 5)):
            q = (c.x + rng.uniform(-1.4, 1.4), c.y + rng.uniform(-1.4, 1.4))
            if m.buffer(-.35).contains(Point(q)): plants.append((*q, rng.choice(["tall_grass", "dead_grass", "tree_lilac", "tall_grass"])))
    lamps = [l for l in lamps if all(math.dist(l[:2], q[:2]) > .7 or q[2] == "tall_grass" for q in plants)] or lamps[:1]
    # lines that fill the lot: for keeping plants and props off (reach 1.5) and for the even bed under it (reach 3)
    def comb(inset, step):
        g = p.buffer(-inset); d, n = d0, (-d0[1], d0[0]); x0, z0, x1, z1 = p.bounds; R = math.hypot(x1 - x0, z1 - z0); out = []
        for k in range(-int(R / step) - 1, int(R / step) + 2):
            c = (c0[0] + n[0] * k * step, c0[1] + n[1] * k * step); out += [[r2(v) for xy in (q.coords[0], q.coords[-1]) for v in xy] for q in lines(LineString([(c[0] - d[0] * R, c[1] - d[1] * R), (c[0] + d[0] * R, c[1] + d[1] * R)]).intersection(g)) if q.length > .3]
        return out
    fr = lambda o, d: [r2(o[0]), r2(o[1]), round(d[0], 4), round(d[1], 4)]
    return {"id": "lot_%d_%d" % (round(p.centroid.x), round(p.centroid.y)), "surface": "lot_concrete" if concrete else "lot", "area": round(area), "shop": bool(shop),
            "parts": [[k, *fr(o, d), [r2(v) for xy in q.exterior.coords[:-1] for v in xy]] for k, q, o, d in parts if q.area > .03],
            "far": [[r2(v) for xy in q.exterior.coords[:-1] for v in xy] for g in polys(p.simplify(.8)) for q in simple(g)],
            "fill": comb(1.3, 2.3), "bed": comb(2.5, 5.0), "kerb": kerb,
            "stalls": [[r2(q["p"][0]), r2(q["p"][1]), round(math.atan2(*rows[q["r"]]["out"]), 3), q["use"]] for q in st],
            "stops": [[r2(v) for v in q] for q in stops], "lamps": [[r2(v) for v in q] for q in lamps], "signs": [[r2(q[0]), r2(q[1]), r2(q[2]), q[3]] for q in signs], "plants": [[r2(q[0]), r2(q[1]), q[2]] for q in plants]}


def walk_of(t): return ST["sidewalk"]["parkway_m"] + ST["sidewalk"]["width_m"] if t["highway"] in ST["sidewalk_kinds"] else 0


def cuts(q, run):
    from shapely.ops import substring
    out = []; a = None
    for r in run + [None]:
        if r is None:
            if a is not None: out.append(substring(q, a, b)); a = None
        else: a = r[0] if a is None else a; b = r[1]
    return out


def cells_of(p):
    x0, z0, x1, z1 = p.bounds; return {(i, j) for i in range(int((x0 - X0) // CELL), int((x1 - X0) // CELL) + 1) for j in range(int((z0 - Z0) // CELL), int((z1 - Z0) // CELL) + 1) if 0 <= i < A["cells_x"] and 0 <= j < A["cells_z"] and p.intersects(box(X0 + i * CELL, Z0 + j * CELL, X0 + (i + 1) * CELL, Z0 + (j + 1) * CELL))}


def main():
    lots, outlines, service, streets, houses, W, own, taken = find(); kinds = {}
    for _, p, t in W:
        if "building" in t and len(p) > 3:
            c = Polygon(p).centroid; kinds[(round(c.x), round(c.y))] = t.get("shop") and "retail" or t["building"]
    doors = {id(h): kinds.get((round(h.centroid.x), round(h.centroid.y)), "") for h in houses}; near_h = STRtree(houses); out = []; cells = set()
    for i, p in enumerate(lots):
        q = lay(i, p, (outlines, service, streets, houses, near_h, doors, W))
        if not q["stalls"] and q["area"] < 200: continue
        out.append(q); cells |= cells_of(p.buffer(12.0))   # the ground is evened out up to 12 m beside it
    head = {"note": "D-227 made by tools/map_import/parking/find_lots.py; do not edit. parts [kind, frame x, z, direction x, z, [x, z, ...]], stalls [x, z, yaw of its head, use].", "cells": sorted([list(c) for c in cells], key=lambda c: (c[1], c[0]))}
    open("data/map/parking_lots.json", "w").write(json.dumps(head)[:-1] + ', "lots": [\n' + ",\n".join(json.dumps(q, separators=(",", ":")) for q in out) + "\n]}\n")
    n = lambda k: sum(len(q[k]) for q in out)
    print("%d lots, %d m2, %d stalls, %d pieces, %d kerb runs, %d lamps, %d stops, %d signs, %d plants; %d cells" % (len(out), sum(q["area"] for q in out), n("stalls"), n("parts"), n("kerb"), n("lamps"), n("stops"), n("signs"), n("plants"), len(cells)))
    return out, cells


if __name__ == "__main__": main()
