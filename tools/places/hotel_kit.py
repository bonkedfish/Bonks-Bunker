"""hotel_kit.py - D-226 the drawing board for the hotels (used by hotel_plans.py): a building of many storeys put together from wings with a corridor and rooms on both sides.
Frame of a place: x across, z front (-) to back (+), y up from the ground, origin at `at` on the map, turned by `rot` (as in the other places). All hotels share the floor heights
LEVELS, so they share their materials. A guest room is drawn once in its own frame: u along the corridor, v from its door (0) to its window (D); `mir` = the mirrored one next door.
What a plan consists of: tools/landmarks/places/tall_shell.gd. Pieces: hotel_front.gd, hotel_rooms.gd, hotel_halls.gd, water_park.gd and the older piece files."""
import json, math, random

LEVELS = [.12, 4.32, 7.52, 10.72, 13.92]
UP = 3.2
CLOSED = ["drawn"] * 9 + ["half"] * 5 + ["sheer"] * 3 + ["bare"] * 3 + ["broken"] * 2 + ["boards"]   # how a window was left


def world(at, rot, x, z):
    a = math.radians(rot); return at[0] + x * math.cos(a) + z * math.sin(a), at[1] - x * math.sin(a) + z * math.cos(a)


def local(at, rot, X, Z):
    a = math.radians(rot); X -= at[0]; Z -= at[1]; return X * math.cos(a) - Z * math.sin(a), X * math.sin(a) + Z * math.cos(a)


class Hotel:
    def __init__(s, key, name, seed, floors, at, rot, w, d, **kw):
        s.key = key; s.R = random.Random(seed); s.n = floors; s.top = LEVELS[floors - 1] + UP if floors > 1 else kw.pop("roof", 4.32); s.LV = LEVELS[:floors]
        s.d = dict(name=name, at=[round(at[0], 2), round(at[1], 2)], rot=round(rot, 2), w=w, d=d, top=s.top, levels=s.LV, room_h=[3.6] + [2.75] * (floors - 1), roof_y=s.top, **kw)
        for k in ("outer", "skins", "slabs", "tris", "roofs", "parts", "rooms", "out", "in", "lights", "loot", "spawns", "doors", "cars"): s.d[k] = []
        s.texts = {}; s.spot = {}; s.S = {}; s.d["wells"] = {}; s.d["both"] = []; s.busy = set()

    # --- the shell -------------------------------------------------------------------------------------------------
    def outer(s, axis, at, a, b, dir, y0=-.6, y1=None):
        s.d["outer"].append({"axis": axis, "at": at, "from": min(a, b), "to": max(a, b), "dir": dir, "y0": y0, "y1": s.top if y1 is None else y1, "holes": []}); return s.d["outer"][-1]

    def hole(s, axis, at, dir, s0, s1, y0, y1, kind, **o):
        for w in s.d["outer"]:
            if w["axis"] == axis and abs(w["at"] - at) < .02 and w["dir"] == dir and w["from"] - .01 <= s0 and w["to"] + .01 >= s1 and w["y0"] <= y0 + .01 and w["y1"] >= y1 - .01:
                w["holes"].append([round(s0, 3), round(s1, 3), round(y0, 3), round(y1, 3), kind, o]); return
        raise SystemExit("%s: no wall for a hole at %s %s %s..%s y %s" % (s.key, axis, at, s0, s1, y0))

    def skin(s, axis, at, a, b, dir, out, bands, **o): s.d["skins"].append([axis, at, min(a, b), max(a, b), dir, out, bands, o])
    def slab(s, lv, x0, z0, x1, z1): s.d["slabs"].append([lv, x0, z0, x1, z1])
    def roof(s, x0, z0, x1, z1, y=None, mat="asphalt", color=(.30, .29, .28)): s.d["roofs"].append([x0, z0, x1, z1, s.top if y is None else y, mat, list(color)])
    def well(s, lv, x0, z0, x1, z1): s.d["wells"].setdefault(str(lv), []).append([round(v, 3) for v in (min(x0, x1), min(z0, z1), max(x0, x1), max(z0, z1))])
    def tri(s, lv, pts, **o): s.d["tris"].append([lv, [[round(a, 3), round(b, 3)] for a, b in pts], o])

    # --- the inside ------------------------------------------------------------------------------------------------
    def part(s, axis, at, a, b, holes=(), lv=0, **o):
        if lv: o["lv"] = lv
        row = [axis, round(at, 3), round(min(a, b), 3), round(max(a, b), 3), [list(h) for h in holes], o]
        for q in s.d["parts"]:  # the same wall asked for by both neighbours
            if q[0] == axis and abs(q[1] - at) < .01 and q[5].get("lv", 0) == lv and abs(q[2] - row[2]) < .01 and abs(q[3] - row[3]) < .01: q[4] += [h for h in row[4] if h not in q[4]]; return
        s.d["parts"].append(row)

    def room(s, x0, z0, x1, z1, look, lv=0, **o):
        if lv: o["lv"] = lv
        s.d["rooms"].append([round(min(x0, x1), 3), round(min(z0, z1), 3), round(max(x0, x1), 3), round(max(z0, z1), 3), look, o])

    def put(s, name, x, z, yaw=0, lv=0, **o):
        if lv: o["lv"] = lv
        s.d["in"].append([name, round(x, 3), round(z, 3), round(yaw % 360, 1), o])

    def out(s, name, x, z, yaw=0, **o): s.d["out"].append([name, round(x, 3), round(z, 3), round(yaw % 360, 1), o])
    def lamp(s, x, y, z, c, e, rng, lv=0, **o): s.d["lights"].append([round(x, 2), y, round(z, 2), list(c), e, rng, dict(o, **({"lv": lv} if lv else {}))])
    def loot(s, id, name, table, x, z, size, lv=0, yaw=0, **o): s.d["loot"].append([id, name, table, round(x, 3), round(z, 3), list(size), yaw, dict(o, **({"lv": lv} if lv else {}))])
    def spawn(s, id, enemy, x, z, yaw=0, lv=0): s.d["spawns"].append([id, enemy, round(x, 3), round(z, 3), yaw, lv])
    def door(s, id, x, z, yaw, w, lv=0, **o): s.d["doors"].append([id, round(x, 3), round(z, 3), yaw % 360, w, dict(o, **({"lv": lv} if lv else {}))])

    def note(s, id, look, x, y, z, yaw=0, lv=0, title="", text="", out=False, **o):
        """Something to read (scripts/world/place_note.gd); place and words go to data/lore/hotels_<file>.json. o: flag, requires, before, sound."""
        assert id not in s.texts, id; s.spot[id] = dict(place=s.key, at=[round(x, 3), round(y + (0 if out else LEVELS[lv]), 3), round(z, 3)], yaw=round((yaw + (180 if look == "wall" else 0)) % 360, 1), look=look)  # (given like a picture: back to the wall)
        assert len(text) < 900, (id, len(text)); s.texts[id] = dict(title=title, text=text, **o)

    # --- modules along a corridor ------------------------------------------------------------------------------------
    # o = (x, z, yaw, mirrored, W): the corner of a module by the corridor
    def at(s, o, u, v):
        u = o[4] - u if o[3] else u; a = math.radians(o[2]); return o[0] + u * math.cos(a) + v * math.sin(a), o[1] - u * math.sin(a) + v * math.cos(a)

    def putm(s, o, name, u, v, yaw=0, lv=0, **opt): x, z = s.at(o, u, v); s.put(name, x, z, (-yaw if o[3] else yaw) + o[2], lv, **opt)
    def lampm(s, o, u, y, v, c, e, rng, lv): x, z = s.at(o, u, v); s.lamp(x, y, z, c, e, rng, lv)
    def lootm(s, o, id, name, table, u, v, size, lv, yaw=0, **opt): x, z = s.at(o, u, v); s.loot(id, name, table, x, z, size, lv, ((-yaw if o[3] else yaw) + o[2]) % 360, **opt)
    def spawnm(s, o, id, enemy, u, v, lv): x, z = s.at(o, u, v); s.spawn(id, enemy, x, z, s.R.randint(0, 359), lv)

    def notem(s, o, id, look, u, y, v, yaw=0, lv=0, **k): x, z = s.at(o, u, v); s.note(id, look, x, y, z, (-yaw if o[3] else yaw) + o[2], lv, **k)

    def wallm(s, o, u0, v0, u1, v1, holes=(), lv=0, **opt):
        a, b = s.at(o, u0, v0), s.at(o, u1, v1); axis = "x" if abs(a[1] - b[1]) < .01 else "z"; k = 0 if axis == "x" else 1; hs = []
        for m, w, *rest in holes:
            p = s.at(o, m, v0) if abs(v0 - v1) < .01 else s.at(o, u0, m); hs.append([round(p[k], 3), w, *rest])
        s.part(axis, a[1 - k], a[k], b[k], hs, lv, **opt)

    def roomm(s, o, u0, v0, u1, v1, look, lv=0, **opt):
        a, b = s.at(o, u0, v0), s.at(o, u1, v1)
        if "lid_uv" in opt: q = opt.pop("lid_uv"); c, e = s.at(o, q[0], q[1]), s.at(o, q[2], q[3]); opt["lid_rect"] = [round(v, 3) for v in (min(c[0], e[0]), min(c[1], e[1]), max(c[0], e[0]), max(c[1], e[1]))]
        s.room(a[0], a[1], b[0], b[1], look, lv, **opt)

    def windowm(s, o, u0, u1, v, y0, y1, kind, **opt):
        a, b = s.at(o, u0, v), s.at(o, u1, v); yaw = o[2] % 360; axis = "x" if yaw in (0, 180) else "z"; k = 0 if axis == "x" else 1; dir = {0: 1, 90: 1, 180: -1, 270: -1}[int(yaw)]
        s.hole(axis, round(a[1 - k], 3), dir, min(a[k], b[k]), max(a[k], b[k]), y0, y1, kind, **opt)

    def modules(s, axis, side, first, n, zc, cw, W, D):
        """The frames of n modules along one side of a corridor (its middle at zc, cw wide); side -1 = towards -z / -x. Every second one is mirrored, so baths lie back to back."""
        r = []
        for i in range(n):
            a = first + i * W; m = bool(i % 2)
            if axis == "x": r.append((a, zc + cw / 2, 0, m, W) if side > 0 else (a + W, zc - cw / 2, 180, m, W))
            else: r.append((zc + cw / 2, a + W, 90, m, W) if side > 0 else (zc - cw / 2, a, 270, m, W))
        return r

    def shut_window(s, o, D, lv, w=1.9, y=(.24, 2.34), u=None, **opt):
        u = o[4] / 2 if u is None else u; y0 = LEVELS[lv]; st = opt.pop("st", None) or s.R.choice(CLOSED)
        s.windowm(o, u - w / 2, u + w / 2, D, y0 + y[0], y0 + y[1], "hw_shut", st=st, **opt)

    def words(s): return {k: dict(s.spot[k], **v) for k, v in s.texts.items()}

    # --- writing ---------------------------------------------------------------------------------------------------
    def done(s):
        if s.d.get("ground_only"): return s.d
        gaps = [(m if q[0] == "x" else q[1], q[1] if q[0] == "x" else m, w / 2, q[5].get("lv", 0), q[0]) for q in s.d["parts"] for m, w, *_ in q[4]]; loose = ("hk_cart", "luggage_cart", "garden", "water_jugs", "table", "crate", "suitcase", "bookshelf_x", "crates_mil")
        front = lambda t: any(lv == t[4].get("lv", 0) and abs((t[1] - x) if ax == "x" else (t[2] - z)) < hw + .72 and abs((t[2] - z) if ax == "x" else (t[1] - x)) < .8 for x, z, hw, lv, ax in gaps)
        s.d["in"] = [t for t in s.d["in"] if not (t[0] in loose and front(t))]  # nothing stands before a door
        s.d["box"] = s.d.get("box") or [-s.d["w"] / 2, -s.d["d"] / 2, s.d["w"] / 2, s.d["d"] / 2]; s.d.setdefault("foot", [s.d["box"]]); return s.d


def compact(v): return json.dumps(v, ensure_ascii=False)


def write(places, path, note):
    rows = []
    for k, d in places.items():
        body = []
        for a, v in d.items():
            if a in ("in", "out", "parts", "rooms", "lights", "loot", "spawns", "doors", "outer", "skins"): body.append('\t\t\t"%s": [\n%s\n\t\t\t]' % (a, ",\n".join("\t\t\t\t" + compact(e) for e in v)) if v else '\t\t\t"%s": []' % a)
            else: body.append('\t\t\t"%s": %s' % (a, compact(v)))
        rows.append('\t\t"%s": {\n%s\n\t\t}' % (k, ",\n".join(body)))
    s = '{\n\t"note": "%s",\n\t"places": {\n%s\n\t}\n}\n' % (note, ",\n".join(rows)); json.loads(s); open(path, "w").write(s); print(path, len(s) // 1024, "KB", list(places))
