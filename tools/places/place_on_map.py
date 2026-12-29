#!/usr/bin/env python3
"""place_on_map.py - D-224 puts the places of data/landmarks/places/*.json on the map (run from the project root; run again after changing "at", "rot", a footprint or a lot).
Writes, touching nothing else: their entries at the end of data/map/landmarks.json (lat / lon, the buildings they replace, level ground, no plants), their names for the map and
for discovery in data/map/places.json, and takes the old plain POIs they stand for ("poi": "poi_04") out of data/map/pois.json (the map keeps that place's id, so what a save
has already discovered stays discovered). Then checks: does a building, a lot or a solid piece outside stand on a street? Lines "ON ROAD" must be none.
Usage: python3 tools/places/place_on_map.py [--check]"""
import glob, json, math, re, sys
CFG = json.load(open("data/map/import_config.json")); LAT, LON = CFG["center_lat"], CFG["center_lon"]
S = 111320.0 * math.cos(math.radians(LAT)); loc = lambda la, lo: ((lo - LON) * S, -(la - LAT) * 110540.0)
MARK = "D-224 place"
HALF = {"motorway": 7, "trunk": 6.5, "primary": 6.5, "secondary": 5.5, "tertiary": 5, "residential": 4.5, "unclassified": 4, "motorway_link": 4, "service": 2.2}


def places():
    out = {}
    for f in sorted(glob.glob("data/landmarks/places/*.json")):
        out.update(json.load(open(f))["places"])
    return out


def world(p, x, z):  # local -> map; Basis(UP, rot): x -> (cos, -sin), z -> (sin, cos)
    a = math.radians(p["rot"]); return p["at"][0] + x * math.cos(a) + z * math.sin(a), p["at"][1] - x * math.sin(a) + z * math.cos(a)


def lots(p):
    r = []
    for t in p.get("out", []):
        if t[0] in ("lot", "walk") and len(t) > 4 and not t[4].get("up"):  # D-227 "up": it brings its own ground
            r += [(t[0], *q) for q in t[4]["rects"]]
    return r


def feet(p):  # the rects of ground its walls stand on (D-226 "foot": a house of many wings)
    if "w" not in p: return []  # D-226 only a car park
    return p.get("foot") or [[-p["w"] / 2, -p["d"] / 2, p["w"] / 2, p["d"] / 2]]


def circles(q):  # a rect covered by circles
    hw, hd = (q[2] - q[0]) / 2, (q[3] - q[1]) / 2; cx, cz = (q[0] + q[2]) / 2, (q[1] + q[3]) / 2; n = max(1, math.ceil(max(hw, hd) / min(hw, hd))); r = math.hypot(min(hw, hd), max(hw, hd) / n) + 1.0
    return [[round(cx, 1), round(cz - hd + 2 * hd * (i + .5) / n, 1), round(r, 1)] if hd >= hw else [round(cx - hw + 2 * hw * (i + .5) / n, 1), round(cz, 1), round(r, 1)] for i in range(n)]


def tiles(rects, t):  # D-227 "tile": a house that stands askew is entered in small squares (the map builder takes the map-axis box of every rect)
    out = []
    for q in rects:
        nx, nz = max(1, math.ceil((q[2] - q[0]) / t)), max(1, math.ceil((q[3] - q[1]) / t)); f = lambda i, j: (q[0] + (q[2] - q[0]) * i / nx, q[1] + (q[3] - q[1]) * j / nz)
        out += [[*f(i, j), *f(i + 1, j + 1)] for i in range(nx) for j in range(nz)]
    return out


def solid_points(p):
    """Things outside you could walk or drive into."""
    for t in p.get("out", []):
        if t[0] in ("pole_sign", "monument", "order_board", "dumpster", "lamp_pole", "flag_pole", "pump", "propane", "ice_box", "bench", "planter", "bin", "newspapers", "sandbags", "drum", "scrap_wall", "cart_shelter", "price_board", "air_machine", "tent", "queue_rail", "army_tent", "crates_mil", "flood_light"):
            yield t[0], t[1], t[2]
        if t[0] in ("walkway", "stairs_out"):
            a = math.radians(t[3]); L = t[4].get("w", 1.2) if t[0] == "walkway" else 0
            for u, v in ([(-L / 2, -t[4].get("d", 1.5)), (L / 2, -t[4].get("d", 1.5))] if L else [(0, 0), (5.4, 0)]): yield t[0], t[1] + u * math.cos(a) + v * math.sin(a), t[2] - u * math.sin(a) + v * math.cos(a)
        if t[0] in ("canopy", "porte", "h_porte"):
            a = math.radians(t[3])
            for q in t[4]["posts"]: yield "%s post" % t[0], t[1] + q[0] * math.cos(a) + q[1] * math.sin(a), t[2] - q[0] * math.sin(a) + q[1] * math.cos(a)


def main():
    P = places(); check = "--check" in sys.argv
    if not check:
        s = open("data/map/landmarks.json").read()
        s = re.sub(r',\n\t"[a-z0-9_]+": \{ "note": "%s[^\n]*\}(?=,?\n)' % MARK, "", s)
        rows = []
        for k, p in P.items():
            if '\n\t"%s": {"note"' % k in s: continue  # D-227 it has an entry of its own (a park: tools/places/parks)
            L = lots(p); F = feet(p)
            if p.get("street"):  # D-227 things that stand on the street: no ground of their own, nothing cleared
                e = {"note": "%s: %s. Built by tools/landmarks/places/build_places.tscn, entered by tools/places/place_on_map.py; do not edit here." % (MARK, p["name"]), "name": p["name"], "lat": round(LAT - p["at"][1] / 110540.0, 7), "lon": round(LON + p["at"][0] / S, 7),
                     "rotation_deg": p["rot"], "scene": "res://world/landmarks/places/%s.scn" % k, "stand_y": p["terrain_y"]}
                rows.append('\t"%s": { %s' % (k, json.dumps(e, ensure_ascii=False)[1:])); continue
            x0 = min([q[0] - 1 for q in F] + [q[1] for q in L]); z0 = min([q[1] - 1 for q in F] + [q[2] for q in L]); x1 = max([q[2] + 1 for q in F] + [q[3] for q in L]); z1 = max([q[3] + 1 for q in F] + [q[4] for q in L])
            level = {"terrain_pad": [round(v, 1) for v in (x0, z0, x1, z1)]}
            if "terrain_y" in p:  # D-226 every lot a pad of its own, under the houses' (tools/map_import/build_cells.gd)
                level = {"terrain_y": p["terrain_y"], "lot_pads": [[round(v, 1) for v in (q[1] - .6, q[2] - .6, q[3] + .6, q[4] + .6)] for q in L], "terrain_pads": [[round(v, 1) for v in (q[0] - 1.2, q[1] - 1.2, q[2] + 1.2, q[3] + 1.2)] for q in F] or [[-.5, -.5, .5, .5]]}
            if "tile" in p:
                F = tiles(F, p["tile"]); L = [(n, *q) for n in ("lot", "walk") for q in tiles([v[1:] for v in L if v[0] == n], p["tile"])]
                level = {"terrain_y": p["terrain_y"], "lot_pads": [[round(v, 1) for v in q[1:]] for q in L], "terrain_pads": [[round(v, 1) for v in q] for q in F + tiles(p.get("level", []), p["tile"])]}  # "level": more even ground of its own (gardens)
            ex = [c for q in F for c in circles(q)] + p.get("clear", [])
            e = {"note": "%s: %s. Built by tools/landmarks/places/build_places.tscn, entered by tools/places/place_on_map.py; do not edit here." % (MARK, p["name"]), "name": p["name"], "lat": round(LAT - p["at"][1] / 110540.0, 7), "lon": round(LON + p["at"][0] / S, 7),
                 "rotation_deg": p["rot"], "scene": "res://world/landmarks/places/%s.scn" % k, "replaces_osm_ways": p.get("ways", []), **({"replaces_roads": p["roads"]} if p.get("roads") else {}), "exclusions": ex, **level, "terrain_pad_blend_m": 5.0,
                 "no_plant_rects": [[round(q[0] - 1, 1), round(q[1] - 1, 1), round(q[2] + 1, 1), round(q[3] + 1, 1)] for q in F] + [[round(v, 1) for v in q[1:]] for q in L if q[0] == "lot"] + p.get("bare", []) + [[round(v, 1) for v in q] for q in tiles(p.get("level", []), p.get("tile", 9.0))], **p.get("entry", {})}  # D-227 "entry": what a place adds to its line itself (a park: its trees, paint, level ground)
            rows.append('\t"%s": { %s' % (k, json.dumps(e, ensure_ascii=False)[1:]))
        i = s.rstrip().rfind("\n}"); s = s[:i] + ",\n" + ",\n".join(rows) + "\n}\n"; json.loads(s); open("data/map/landmarks.json", "w").write(s)
        gone = {p["poi"] for p in P.values() if p.get("poi")}
        q = json.load(open("data/map/pois.json")); q["pois"] = {k: v for k, v in q["pois"].items() if k not in gone}; open("data/map/pois.json", "w").write(json.dumps(q, indent="\t"))
        m = open("data/map/places.json").read()
        m = re.sub(r',\n\t\t"[a-z0-9_]+": \{ "name": [^\n]*"d224": true \}(?=,?\n)', "", m)
        for k, p in P.items():
            if '\n\t\t"%s": {"name"' % k in m: continue
            if p.get("silent"): continue  # part of a neighbour that has the name
            row = '{ "name": %s, "size": "%s", "landmark": "%s", "radius_m": %s, "d224": true }' % (json.dumps(p["name"], ensure_ascii=False), p.get("map_size", "store"), k, p.get("radius", round(max(28.0, math.hypot(p["w"], p["d"]) / 2 + 12), 0)))
            if p.get("poi") and re.search(r'"%s": \{[^}]*\}' % p["poi"], m): m = re.sub(r'"%s": \{[^}]*\}' % p["poi"], lambda _: '"%s": %s' % (p["poi"], row.replace(', "d224": true', "")), m)
            elif not re.search(r'"landmark": "%s"' % k, m): j = m.rstrip().rfind("\n\t}"); m = m[:j] + ',\n\t\t"%s": %s' % (k, row) + m[j:]
        json.loads(m); open("data/map/places.json", "w").write(m)
    brick = json.load(open("data/map/main_street.json"))["ways"]  # D-227 downtown's brick streets are wider
    segs = []; gone = {i for p in P.values() for i in p.get("roads", [])}  # drop-off loops that are part of a place
    for e in json.load(open(CFG["source_path"].replace("res://", "")))["elements"]:
        t = e.get("tags", {}); h = brick[str(e["id"])]["half"] if str(e["id"]) in brick else HALF.get(t.get("highway"))
        if h and e.get("geometry") and e["id"] not in gone:
            g = [loc(q["lat"], q["lon"]) for q in e["geometry"]]; segs += [(a, b, h, t.get("name", t["highway"])) for a, b in zip(g, g[1:])]
    near = segs  # the streets round the place that is being looked at
    def road(x, z, more=0.0):
        best = None
        for a, b, h, n in near:
            if min(a[0], b[0]) - 12 > x or max(a[0], b[0]) + 12 < x or min(a[1], b[1]) - 12 > z or max(a[1], b[1]) + 12 < z: continue
            dx, dz = b[0] - a[0], b[1] - a[1]; q = dx * dx + dz * dz or 1; u = max(0, min(1, ((x - a[0]) * dx + (z - a[1]) * dz) / q)); d = math.hypot(x - a[0] - u * dx, z - a[1] - u * dz) - h - more
            if d < 0 and (best is None or d < best[0]): best = (d, n)
        return best
    bad = 0
    for k, p in P.items():
        R = max([110] + [abs(v) + 20 for q in feet(p) for v in q[:4]]); near = [q for q in segs if min(q[0][0], q[1][0]) - R < p["at"][0] < max(q[0][0], q[1][0]) + R and min(q[0][1], q[1][1]) - R < p["at"][1] < max(q[0][1], q[1][1]) + R]
        def grid(what, x0, z0, x1, z1):
            nonlocal bad; n = 0; w = None; ex = []
            for i in range(int((x1 - x0) / .75) + 2):
                for j in range(int((z1 - z0) / .75) + 2):
                    x, z = min(x0 + i * .75, x1), min(z0 + j * .75, z1); r = road(*world(p, x, z))
                    if r: n += 1; w = r[1]; ex.append((x, z))
            if n:
                bad += 1; print("ON ROAD  %-12s %s [%.1f %.1f %.1f %.1f]: %d points on %s, local x %.1f..%.1f z %.1f..%.1f" % (k, what, x0, z0, x1, z1, n, w, min(e[0] for e in ex), max(e[0] for e in ex), min(e[1] for e in ex), max(e[1] for e in ex)))
        for q in feet(p): grid("building", *q[:4])
        for q in lots(p): grid(*q)
        for n, x, z in ([] if p.get("street") else solid_points(p)):
            r = road(*world(p, x, z), .4)
            if r: bad += 1; print("ON ROAD  %-12s %s at %.1f %.1f: %s, %.1f m in" % (k, n, x, z, r[1], -r[0]))
    print("%d places, %d failure(s)" % (len(P), bad))


main()
