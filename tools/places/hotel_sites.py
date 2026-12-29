"""hotel_sites.py - D-226 the grounds round the hotels: asphalt between the parking aisles the map already has, painted stalls, kerbed beds, light masts, a pylon by the road, parked cars.
site(...) makes a place that has only an outside. The lots are found, not drawn: a region minus the map's streets, minus every building, cut into rectangles in the site's own frame."""
import glob, json, math
from shapely.geometry import LineString, Polygon, Point, box
from shapely.ops import unary_union
from shapely import affinity, prepare, contains_xy
import numpy as np
from hotel_kit import Hotel, world, local

CFG = json.load(open("data/map/import_config.json")); S = 111320.0 * math.cos(math.radians(CFG["center_lat"]))
HALF = {"motorway": 7, "trunk": 6.5, "primary": 6.5, "secondary": 5.5, "tertiary": 5, "residential": 4.5, "unclassified": 4, "motorway_link": 4, "service": 2.2}
_ways = {}; _ways_dem = {}


def _raster():
    if "dem" not in _ways_dem:
        from PIL import Image
        _ways_dem["dem"] = np.array(Image.open("data/map/source/kearney_landmarks_elevation.tif")); _ways_dem["b"] = json.load(open("data/map/source/kearney_landmarks_elevation.tif.json"))["bbox"]
    return _ways_dem["dem"], _ways_dem["b"]


def _raw(x, z):
    a, b = _raster(); H, W = a.shape; px = (CFG["center_lon"] + x / S - b[0]) / (b[2] - b[0]) * W - .5; py = (b[3] - CFG["center_lat"] + z / 110540.0) / (b[3] - b[1]) * H - .5; i, j = int(px), int(py); f, g = px - i, py - j
    return float((a[j, i] * (1 - f) + a[j, i + 1] * f) * (1 - g) + (a[j + 1, i] * (1 - f) + a[j + 1, i + 1] * f) * g)


def ground_y(x, z): return _raw(x, z) - _raw(0, 0)   # as scripts/world/height_field.gd


def ways():
    if not _ways:
        for f in ["data/map/source/kearney_landmarks.osm.json"]:
            for e in json.load(open(f))["elements"]:
                if e["type"] == "way" and "geometry" in e: _ways[e["id"]] = ([((g["lon"] - CFG["center_lon"]) * S, -(g["lat"] - CFG["center_lat"]) * 110540.0) for g in e["geometry"]], e.get("tags", {}))
    return _ways


def taken(region, clear=()):
    """What a lot must keep off: streets with their kerbs, buildings with a strip of green, water, the hotels' own things (rects in their frames)."""
    out = []
    for p, t in ways().values():
        if len(p) < 2: continue
        g = LineString(p)
        if not g.intersects(region.buffer(10)): continue
        k = t.get("highway")
        if k in HALF: out.append(g.buffer(HALF[k] + (.12 if k == "service" else 2.6)))
        elif "building" in t or t.get("natural") == "water": out.append(Polygon(p).buffer(4.0)) if len(p) > 3 else None
    return unary_union([q for q in out if q is not None] + list(clear))


def rect_world(at, rot, x0, z0, x1, z1): return Polygon([world(at, rot, *p) for p in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))])


def lots(at, rot, region, clear, least=(5.0, 9.0), most=14):
    """The largest rectangles (1 m raster in the frame at / rot) that fit into the free part of a region."""
    free = region.difference(taken(region, clear)); xs = [local(at, rot, *p) for p in region.exterior.coords]; x0, x1 = math.floor(min(p[0] for p in xs)), math.ceil(max(p[0] for p in xs)); z0, z1 = math.floor(min(p[1] for p in xs)), math.ceil(max(p[1] for p in xs))
    f = affinity.affine_transform(free, [math.cos(math.radians(rot)), -math.sin(math.radians(rot)), math.sin(math.radians(rot)), math.cos(math.radians(rot)), 0, 0]); o = local(at, rot, 0, 0); f = affinity.translate(f, *o)
    gx, gz = np.meshgrid(np.arange(x0, x1) + .5, np.arange(z0, z1) + .5); ok = contains_xy(f.buffer(-.72), gx, gz); out = []
    while len(out) < most:
        h = np.zeros(ok.shape[1], int); best = (0, None)
        for r in range(ok.shape[0]):
            h = np.where(ok[r], h + 1, 0); st = []
            for c in range(len(h) + 1):
                v = h[c] if c < len(h) else 0
                while st and h[st[-1]] >= v:
                    t = h[st.pop()]; l = st[-1] + 1 if st else 0; w = c - l
                    if min(t, w) >= least[0] and max(t, w) >= least[1] and t * w > best[0]: best = (t * w, (l, r - t + 1, c, r + 1))
                st.append(c)
        if best[1] is None: break
        a, b, c, d = best[1]; ok[b:d, a:c] = False; out.append([float(x0 + a), float(z0 + b), float(x0 + c), float(z0 + d)])
    return out


def site(key, name, seed, at, rot, regions, clear=(), pylons=(), cars=0, stalls=True, **kw):
    """A place that has only an outside (the Crowne's lots lie too far from it to be its own)."""
    h = Hotel(key, name, seed, 1, at, rot, 10, 10, silent=True, ground_only=True, ways=[], **kw)
    for k in ("levels", "room_h", "roof_y", "outer", "skins", "slabs", "tris", "roofs", "parts", "rooms", "wells", "both", "top", "w", "d"): h.d.pop(k)
    pave(h, regions, clear, cars, stalls)
    for X, Z, yaw, boards, hh in pylons: x, z = local(at, rot, X, Z); h.out("pole_sign", x, z, yaw, h=hh, gap=1.9, pole=[.24, .235, .23], boards=boards)
    return h


def ground_of(h):
    """What a hotel stands on and keeps free, on the map."""
    q = h.d.get("box"); at, rot = h.d["at"], h.d["rot"]; r = [rect_world(at, rot, *q).buffer(2.4)] if q else []
    return r + [rect_world(at, rot, *q).buffer(.3) for t in h.d["out"] if t[0] in ("walk", "lot") for q in t[4]["rects"]]


def other_lots():
    """The levelled ground of the landmarks that were there before, with its slope."""
    out = []
    for l in json.load(open("data/map/landmarks.json")).values():
        if not isinstance(l, dict) or "lat" not in l or "terrain_y" in l: continue
        at = ((l["lon"] - CFG["center_lon"]) * S, -(l["lat"] - CFG["center_lat"]) * 110540.0)
        for r in ([l["terrain_pad"]] if "terrain_pad" in l else []) + l.get("terrain_pads", []): q = rect_world(at, l.get("rotation_deg", 0), *r).envelope; out.append(q.buffer(l.get("terrain_pad_blend_m", 10)))
    return out


def streets(region, more):
    return unary_union([LineString(p).buffer(HALF[t["highway"]] + more) for p, t in ways().values() if t.get("highway") in HALF and t["highway"] != "service" and len(p) > 1 and LineString(p).intersects(region.buffer(20))])


def grounds(h, others, reach=30, most=4, cars=7, board=None):
    """Its own parking on its own side of the streets, and a pylon by the nearest street. others = ground nobody else may take; what this one takes is added."""
    x0, z0, x1, z1 = h.d["box"]; at, rot = h.d["at"], h.d["rot"]; house = rect_world(at, rot, x0, z0, x1, z1); region = rect_world(at, rot, x0 - reach, z0 - reach - 4, x1 + reach, z1 + reach - 4); big = streets(region, 4.0)
    own = region.difference(big); own = max(own.geoms, key=lambda g: g.intersection(house).area) if own.geom_type == "MultiPolygon" else own
    mine = ground_of(h); pave(h, [own], others + mine, cars, True, most)
    if board:
        best = None; no = unary_union(others + ground_of(h)); lanes = taken(region)
        for p, t in ways().values():
            if t.get("highway") not in HALF or t["highway"] in ("service", "motorway", "motorway_link") or len(p) < 2: continue
            g = LineString(p); u = g.project(Point(*at)); hw = HALF[t["highway"]]
            for du in range(-90, 91, 6):
                if not 0 < u + du < g.length: continue
                a, b = g.interpolate(max(0, u + du - 1)), g.interpolate(min(g.length, u + du + 1)); L = math.hypot(b.x - a.x, b.y - a.y) or 1; tx, tz = (b.x - a.x) / L, (b.y - a.y) / L; c = g.interpolate(u + du)
                for sd in (-1, 1):
                    q = Point(c.x - tz * sd * (hw + 6.2), c.y + tx * sd * (hw + 6.2)); d = q.distance(house)
                    if d > 60 or not own.buffer(3).contains(q) or no.distance(q) < 1.2 or lanes.distance(q) < .6: continue
                    e = d + abs(du) * .15 - 9 * (local(at, rot, q.x, q.y)[1] < z0)
                    if best is None or e < best[0]: best = (e, q, tx, tz)
        if best: x, z = local(at, rot, best[1].x, best[1].y); yaw = math.degrees(math.atan2(best[2], best[3])) - rot; h.out("pole_sign", x, z, round(yaw, 1), h=9.4, gap=1.7, pole=[.24, .235, .23], boards=board)
    others += mine + ground_of(h)


def pave(h, regions, clear, cars=0, stalls=True, most=14):
    d = h.d; R = h.R; at, rot = d["at"], d["rot"]
    rects = [q for g in regions for q in lots(at, rot, g if hasattr(g, 'exterior') else Polygon(g), clear, most=most)]; rows = []
    for q in rects:
        w, dp = q[2] - q[0], q[3] - q[1]
        if not stalls or min(w, dp) < 4.8 or max(w, dp) < 10: continue
        long_x = w >= dp; L = max(w, dp) - 1.0; n = int(L / 2.7); m = (L - n * 2.7) / 2 + .5; two = min(w, dp) >= 10.6
        if long_x: rows.append([q[0] + m, q[1] + .1, 0, n]); rows += [[q[2] - m, q[3] - .1, 180, n]] if two else []
        else: rows.append([q[0] + .1, q[3] - m, 90, n]); rows += [[q[2] - .1, q[1] + m, 270, n]] if two else []
        if max(w, dp) > 16:  # masts and beds at the ends
            if long_x: h.out("lamp_pole", q[0] + .4 + L / 2, (q[1] + q[3]) / 2 if two else q[3] - .5, 0, h=8.5, lit=False, lean=R.choice([0, 0, 4]))
            else: h.out("lamp_pole", (q[0] + q[2]) / 2 if two else q[2] - .5, q[1] + .4 + L / 2, 90, h=8.5, lit=False, lean=R.choice([0, 0, -3]))
    if rects: h.d["out"].insert(0, ["lot", 0, 0, 0, {"rects": rects, "stalls": [[round(v, 2) for v in r] for r in rows], "color": [.23, .225, .22]}])
    free = [(r, i) for r in rows for i in range(r[3])]; R.shuffle(free)
    if cars:
        have = json.load(open("data/vehicles/car_shapes.json")); F = json.load(open("data/vehicles/car_fleet.json")); pl = F["places"]["parking"]; use = {k: v["use"].get("parking", 0) for k, v in F["bodies"].items() if v["use"].get("parking", 0) > 0 and have.get(k + ".closed", {}).get("length_m", 9) < 6.0}
        def pick(w): k = [q for q in w if w[q] > 0]; return R.choices(k, [w[q] for q in k])[0]
        for (x, z, yaw, n), i in free[:cars]:
            a = math.radians(yaw); u, v = (i + .5) * 2.7, 2.7; cx, cz = x + u * math.cos(a) + v * math.sin(a), z - u * math.sin(a) + v * math.cos(a)
            b = pick(use); q = F["bodies"][b]; state = pick({t: v for t, v in pl["states"].items() if "%s.%s" % (b, t) in have})
            d["cars"].append(["%s.%s" % (b, state), round(cx, 2), round(cz, 2), round((yaw + R.choice([0, 180]) + R.uniform(-5, 5)) % 360, 1), int(R.choice(q["paints"])), int(R.choice(q["second"])), int(R.choices([m[0] for m in q["modes"]], [m[1] for m in q["modes"]])[0]), round(R.uniform(*pl["wear"]), 2), round(R.random(), 3)])
