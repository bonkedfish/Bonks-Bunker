#!/usr/bin/env python3
"""lincolnway_plan.py - D-227 West Lincolnway Park: where everything stands. From the map (OSM ways below) and the elevation file it writes
  data/landmarks/lincolnway/sites.json   three landmarks for tools/landmarks/lincolnway/build_lincolnway.tscn: lincolnway_park, lincolnway_stand, old_futsal_lot
  data/landmarks/lincolnway/paint.json   what is painted on the ground (soccer lines, infields, paths, bald spots): build_cells, tools/map_import/ground_paint.gd
  data/landmarks/lincolnway/plants.json  trees and tall grass (build_cells)
  data/map/landmarks.json, data/map/places.json   their own marked lines, nothing else (futsal_court too)
Real things: park 150675808, diamonds 134871591 134871592 134871581 134871583, drive 14018842, shelter 492769017, stand 492769003, playground 492769013, trail 151308771.
MAP METRES: x east, z south. A diamond = [home x, z, first line dir, third line dir, base path, outfield radius, lit]. Heights are those of the drawn ground (4 m squares, with the pads
of this file), so nothing floats. Run again after every change: python3 tools/places/lincolnway_plan.py. Depends on: numpy, Pillow."""
import json, math, os, random, re
import numpy as np
from PIL import Image

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
Image.MAX_IMAGE_PIXELS = None
J = lambda p: json.load(open(p.replace("res://", "")))
CFG = J("data/map/import_config.json"); LAT, LON = CFG["center_lat"], CFG["center_lon"]; MLA = 110540.0; MLO = 111320.0 * math.cos(math.radians(LAT))
_A = np.asarray(Image.open(CFG["elevation_path"].replace("res://", ""))).astype(np.float64); _H, _W = _A.shape; _bb = J(CFG["elevation_path"] + ".json")["bbox"]
rnd = random.Random(227)
OUT = "data/landmarks/lincolnway/"; MARK = "D-227 G"


def raw(x, z):
    px = min(max((x / MLO + LON - _bb[0]) / (_bb[2] - _bb[0]) * _W - .5, 0), _W - 1.001); py = min(max((_bb[3] - (LAT - z / MLA)) / (_bb[3] - _bb[1]) * _H - .5, 0), _H - 1.001)
    i, j = int(px), int(py); u, v = px - i, py - j
    return (_A[j, i] * (1 - u) + _A[j, i + 1] * u) * (1 - v) + (_A[j + 1, i] * (1 - u) + _A[j + 1, i + 1] * u) * v


DATUM = raw(0, 0)
# --- where -------------------------------------------------------------------------------------------------------
PARK = (-1540.0, -1600.0); ARENA = (-1519.0, -1668.5); STAND = (-1487.0, -1584.5); LOT = (1995.12, -1584.67)
LOT_RECT = (-1561.0, -1704.6, -1473.0, -1689.0); LOT_Y = 9.12
PADS = [  # [landmark, rect in map metres, height, blend] in the order build_cells lays them (keys sorted, lot pads first)
    ["futsal_court", (ARENA[0] - 25.5, ARENA[1] - 16.4, ARENA[0] + 25.5, ARENA[1] + 18.5), 8.46, 5.0],
    ["lincolnway_park", (LOT_RECT[0] - .6, LOT_RECT[1], LOT_RECT[2] + .6, LOT_RECT[3] + .6), LOT_Y - .03, 3.4],
    ["lincolnway_park", (-1514.5, -1505.5, -1483.5, -1489.5), 6.98, 3.4],
    ["lincolnway_stand", (-1494.5, -1613.0, -1479.0, -1576.0), 7.80, 5.0]]
FIELDS = {"one": (-1580.0, -1604.0, 100.0, 64.0), "two": (-1580.0, -1530.0, 100.0, 64.0), "three": (-1464.0, -1543.0, 32.0, 50.0), "four": (-1511.0, -1541.0, 28.0, 42.0)}  # middle, size x, size z
DIAMONDS = {"nw": [-1629.0, -1687.0, (1, 0), (0, 1), 18.3, 52, False], "sw": [-1615.0, -1441.5, (1, 0), (0, -1), 18.3, 52, False],
            "mid": [-1467.0, -1663.0, (1, 0), (0, 1), 27.4, 96, False], "se": [-1342.0, -1500.0, (-1, 0), (0, -1), 27.4, 97, True]}


def field_h(x, z):
    h = raw(x, z) - DATUM
    for _, (a, b, c, d), y, bl in PADS:
        q = math.hypot(max(a - x, 0, x - c), max(b - z, 0, z - d))
        if q <= 0: h = y
        elif q < bl: t = q / bl; h = y + (h - y) * t * t * (3 - 2 * t)
    return h


_memo = {}
def corner(i, j):
    if (i, j) not in _memo: _memo[(i, j)] = field_h(i * 4.0, j * 4.0)
    return _memo[(i, j)]


def ground(x, z):  # the drawn triangle: a-b-c / a-c-d
    i, j = math.floor(x / 4), math.floor(z / 4); u, v = x / 4 - i, z / 4 - j
    a, b, c, d = corner(i, j), corner(i + 1, j), corner(i + 1, j + 1), corner(i, j + 1)
    return a + (b - a) * u + (c - b) * v if u >= v else a + (c - d) * u + (d - a) * v


class Site:
    def __init__(s, key, at, name):
        s.key, s.at, s.y0 = key, at, field_h(*at); s.d = {"name": name, "at": list(at), "out": [], "loot": [], "spawns": [], "cars": [], "lights": [], "signs": []}
    def loc(s, x, z): return round(x - s.at[0], 2), round(z - s.at[1], 2)
    def up(s, x, z, low=False):
        return round((min(ground(x + a, z + b) for a in (-1, 0, 1) for b in (-1, 0, 1)) if low else ground(x, z)) - s.y0, 3)
    def put(s, piece, x, z, yaw=0, zone="d", low=False, **o):
        a, b = s.loc(x, z); s.d["out"].append([piece, a, b, round(yaw, 1), {"zone": zone, "up": round(s.up(x, z, low) + o.pop("dy", 0), 3), **o}])
    def loot(s, i, name, table, x, z, size, yaw=0, dy=0.0, **o):
        a, b = s.loc(x, z); s.d["loot"].append([i, name, table, a, b, size, yaw, {"out": True, "y": round(s.up(x, z) + dy, 3), **o}])
    def spawn(s, i, enemy, x, z, yaw=0, night=False):
        a, b = s.loc(x, z); s.d["spawns"].append([i, enemy, a, b, yaw, 0, {"up": s.up(x, z), "night": night}])
    def line(s, pts):  # map points -> [x, y, z] in the frame, cut at every 6 m so a fence follows the ground
        out = []
        for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
            n = max(1, round(math.hypot(x1 - x0, z1 - z0) / 6.0))
            out += [(x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * i / n) for i in range(n)]
        out.append(pts[-1]); return [[*s.loc(x, z)[:1], s.up(x, z), s.loc(x, z)[1]] for x, z in out]
    def fence(s, pts, zone, **o): s.d["out"].append(["wl_wire_fence", 0, 0, 0, {"zone": zone, "pts": s.line(pts), **o}])


face = lambda dx, dz: math.degrees(math.atan2(-dx, -dz))   # yaw at which a piece's front (-z) looks along (dx, dz)
P = Site("lincolnway_park", PARK, "West Lincolnway Park")
paint = {"polys": [], "paths": []}; plants = []; clear = []
def poly(mat, pts): paint["polys"].append({"mat": mat, "poly": [[round(x - PARK[0], 2), round(z - PARK[1], 2)] for x, z in pts]})
def path(mat, w, pts): paint["paths"].append({"mat": mat, "width": w, "line": [[round(x - PARK[0], 2), round(z - PARK[1], 2)] for x, z in pts]})
def blob(mat, x, z, rx, rz, n=14, seed=0):
    g = random.Random(seed + int(x * 7 + z * 13)); poly(mat, [(x + math.cos(t) * rx * k, z + math.sin(t) * rz * k) for t, k in ((math.tau * i / n, g.uniform(.72, 1.12)) for i in range(n))])


# --- soccer fields: turf that was mown once, lines in lengths that are gone, bald goal mouths ----------------------------
def lines(pts, w, gone):  # broken where the paint is gone
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        L = math.hypot(x1 - x0, z1 - z0); t = 0.0
        if L < 3: path("line_mown", w, [(x0, z0), (x1, z1)]) if rnd.random() > gone else None; continue
        while t < L:
            a = rnd.uniform(7, 22); b = min(L, t + a)
            path("line_mown", w, [(x0 + (x1 - x0) * t / L, z0 + (z1 - z0) * t / L), (x0 + (x1 - x0) * b / L, z0 + (z1 - z0) * b / L)]); t = b + (rnd.uniform(1.0, 6.0) if rnd.random() < gone * 1.6 else 0)
def ring(cx, cz, r, a0, a1, w, gone):
    n = max(6, int(abs(a1 - a0) * r / 1.6)); lines([(cx + math.cos(a0 + (a1 - a0) * i / n) * r, cz + math.sin(a0 + (a1 - a0) * i / n) * r) for i in range(n + 1)], w, gone)

def soccer(key, gone, full):
    cx, cz, W, H = FIELDS[key]; long_x = W > H; L, B = (W, H) if long_x else (H, W); at = (lambda a, b: (cx + a, cz + b)) if long_x else (lambda a, b: (cx - b, cz + a)); w = .16
    def rim(out, wob):  # the rectangle grown by out, its edge wandering by wob
        a, b = L / 2 + out, B / 2 + out; pts = []
        for (x0, z0), (x1, z1) in zip(((-a, -b), (a, -b), (a, b), (-a, b)), ((a, -b), (a, b), (-a, b), (-a, -b))):
            n = max(3, round(math.hypot(x1 - x0, z1 - z0) / 4.5)); pts += [at(x0 + (x1 - x0) * i / n + rnd.uniform(-wob, wob), z0 + (z1 - z0) * i / n + rnd.uniform(-wob, wob)) for i in range(n)]
        return pts
    poly("rough_mown", rim(2.6, .8)); poly("pitch_mown", rim(-(3.4 if gone < .4 else 6.5) if full else -2.4, 1.3 if full else .7))   # tall round the edge, short where they played
    lines([at(a, b) for a, b in ((-L / 2, -B / 2), (L / 2, -B / 2), (L / 2, B / 2), (-L / 2, B / 2), (-L / 2, -B / 2))], w, gone); lines([at(0, -B / 2), at(0, B / 2)], w, gone)
    r = 9.15 if full else 5.0; ring(*at(0, 0), r, 0, math.tau, w, gone * .7); blob("worn", *at(0, 0), 1.6, 1.3, seed=1)
    for e in (-1, 1):
        for bw, bl in (((40.3, 16.5), (18.3, 5.5)) if full else ((18.0, 8.0),)): lines([at(e * L / 2, -bw / 2), at(e * (L / 2 - bl), -bw / 2), at(e * (L / 2 - bl), bw / 2), at(e * L / 2, bw / 2)], w, gone)
        if full: a = math.acos(5.5 / 9.15); c = 0 if e < 0 else math.pi; c = c if long_x else c + math.pi / 2; ring(*at(e * (L / 2 - 11), 0), 9.15, c - a, c + a, w, gone)
        g = at(e * (L / 2 - 1.6), rnd.uniform(-.6, .6)); blob("worn", *g, *((2.6, 4.4) if long_x else (4.4, 2.6)), seed=2); blob("worn", *at(e * (L / 2 - (11 if full else 6)), 0), 1.5, 1.2, seed=3)
        for f in (-1, 1): P.put("corner_flag", *at(e * L / 2, f * B / 2), 0, "d", bare=rnd.random() < .4)
    return at, L, B

goal_yaw = {(-1, True): 90, (1, True): -90, (-1, False): 180, (1, False): 0}
def goal(key, e, zone, **o):
    cx, cz, W, H = FIELDS[key]; lx = W > H; L = W if lx else H; x, z = (cx + e * L / 2, cz) if lx else (cx, cz + e * L / 2); P.put("pitch_goal", x, z, goal_yaw[(e, lx)], zone, low=True, seed=int(abs(x)) % 97, **o)

soccer("one", .22, True); soccer("two", .45, True); soccer("three", .5, False); soccer("four", .35, False)
goal("one", -1, "outw", torn=.30); goal("one", 1, "outw", torn=.62)
goal("two", -1, "outw", torn=.45)
P.put("pitch_goal", -1527.2, -1531.6, -72, "outw", low=True, torn=.55, seed=12, fallen=True)
goal("three", -1, "oute", torn=.4, w=5.5, h=2.0, d=1.5); goal("three", 1, "oute", torn=.75, w=5.5, h=2.0, d=1.5)
goal("four", -1, "outw", torn=.2, w=4.88, h=1.98, d=1.4)
P.put("pitch_goal", -1501.5, -1523.4, 150, "outw", low=True, torn=.5, seed=5, w=4.88, h=1.98, d=1.4)
for x, z in ((-1628.4, -1605.0), (-1531.8, -1601.4), (-1629.0, -1528.8), (-1463.0, -1519.6), (-1511.6, -1560.3), (-1512.6, -1560.9), (-1484.0, -1700.0)): P.put("ball", x, z)
P.put("liner", -1589.0, -1637.4, 100); path("line_mown", .16, [(-1610.0, -1637.2), (-1590.4, -1637.4)]); P.put("cones", -1561.0, -1590.0, 12, n=6, gap=2.2); P.put("cones", -1602.0, -1583.0, -70, n=4, gap=1.8)
for x0, x1, z in ((-1592, -1584, -1569.2), (-1574, -1567, -1569.4)):   # benches between the two big fields
    P.put("stand", (x0 + x1) / 2, z, 180, "outw", w=x1 - x0, rows=3, wood=True, lost=.22)
P.put("stand", -1579.6, -1565.0, 0, "outw", w=8.0, rows=3, wood=True, lost=.3) if False else None
P.put("print_board", -1534.0, -1566.8, 200, "d", name="bracket", w=2.3, y=.7, roof=True)

# the crop duster on field two: it came in from the south-west over the ball diamond and stopped just past the centre circle
DUST = (-1573.0, -1533.5); hd = (0.90, -0.436); DY = face(*hd)
back = lambda m, side=0.0: (DUST[0] - hd[0] * m - hd[1] * side, DUST[1] - hd[1] * m + hd[0] * side)
P.put("duster", *DUST, DY, "outw", low=True, sink=.16); P.put("duster_wing", *back(13.0, -5.5), DY + 118, "outw"); P.put("duster_bits", *back(9.0, 1.5), 0); P.put("duster_bits", *back(21.0, -1.0), 80)
path("dirt", 3.4, [back(4.0), back(16.0, .4), back(30.0, -.3)]); path("dirt", 1.6, [back(30.0, -2.0), back(43.0, -2.4)]); path("dirt", 1.4, [back(28.0, 1.6), back(41.0, 1.3)]); blob("dirt", *back(-3.0), 4.2, 3.6)
for m, s, l, h, k in ((17, 2.0, 9.0, .55, 1), (27, 2.2, 8.0, .42, 2), (15, -2.1, 8.0, .50, 3), (26, -2.3, 9.0, .38, 4)): x, z = back(m, s); P.put("dirt_bank", x, z, DY + 90 + (180 if s < 0 else 0) if False else math.degrees(math.atan2(-hd[1], hd[0])) + (0 if s > 0 else 0), "outw", l=l, h=h, seed=k)
P.put("dirt_bank", *back(-4.6, 2.6), DY, "outw", l=5.2, h=.8, seed=5)
P.loot("duster_locker", "Duster's Tool Locker", "crater_plane", *back(3.6, 2.3), [.7, .45, .45], DY + 20)
P.loot("duster_bag", "Pilot's Bag", "story_stash", *back(7.0, -2.6), [.55, .35, .4], DY - 30, kind="bag")

# the team that never went home
P.put("team_camp", -1511.0, -1537.5, 8, "outw", color=[.42, .13, .12]); P.loot("camp_crate", "Team Kit Bag", "locker_room", -1509.2, -1535.2, [.8, .45, .5], 30, kind="bag"); P.loot("camp_cooler", "Team Cooler", "story_camp", -1513.6, -1542.4, [.6, .45, .4], -15)
P.put("wl_dummy", -1505.2, -1546.0, 200, "d", pose="stand", color=[.42, .13, .12])

# --- ball diamonds ----------------------------------------------------------------------------------------------------------
def diamond(key, zone):
    hx, hz, a, b, m, R, lit = DIAMONDS[key]; at = lambda u, v: (hx + a[0] * u + b[0] * v, hz + a[1] * u + b[1] * v); k = m / 27.4; pm = 18.44 * k
    mx = pm / math.sqrt(2); r = 29.0 * k; o = 1.6                       # skinned infield: arc round the mound, 1.6 m beyond the foul lines
    pts = [at(-o, -o)]; n = 18; t0 = math.atan2(-o - mx, math.sqrt(r * r - (o + mx) ** 2)); t1 = math.pi / 2 - t0
    pts += [at(mx + math.cos(t0 + (t1 - t0) * i / n) * r, mx + math.sin(t0 + (t1 - t0) * i / n) * r) for i in range(n + 1)]; poly("infield", pts)
    if m > 20:
        q = 3.2; poly("diamond_pitch_mown", [at(q, q), at(m - q * 1.3, q), at(m - q * .9, m - q * 1.2), at(m - q * 1.2, m - q * .9), at(q, m - q * 1.3)]); blob("infield", *at(mx, mx), 2.7, 2.7, seed=4)
    blob("infield", *at(.2, .2), 3.6, 3.6, seed=5)
    for u, v in ((1, 0), (0, 1)): lines([at(u * 1.5, v * 1.5), at(u * (R - 4), v * (R - 4))], .16, .45)
    out = (-(a[0] + b[0]) / math.sqrt(2), -(a[1] + b[1]) / math.sqrt(2)); P.put("wl_backstop", hx, hz, math.degrees(math.atan2(out[0], out[1])), zone, low=True, h=5.4 if m < 20 else 6.2)
    # bases: a frame whose +x runs along one foul line and -z along the other
    f, g = (a, b) if a[0] * b[1] - a[1] * b[0] < 0 else (b, a); yaw = math.degrees(math.atan2(-f[1], f[0])); y = lambda u, v: round(ground(hx + f[0] * u + g[0] * v, hz + f[1] * u + g[1] * v) - ground(hx, hz), 3)
    P.put("bases", hx, hz, yaw, "d", m=m, ys=[0, y(m, 0), y(m, m), y(0, m)])
    for (d, e), word in (((a, b), "HOME"), ((b, a), "GUEST")):
        s = 13.0 if m < 20 else 17.5; x, z = hx + d[0] * s - e[0] * 6.6, hz + d[1] * s - e[1] * 6.6; P.put("wl_dugout", x, z, face(*e), zone, low=True, w=7.0 if m > 20 else 6.0, word=word)
        q0, q1 = 6.4, s - 3.9; fz = lambda q, off=4.8: (hx + d[0] * q - e[0] * off, hz + d[1] * q - e[1] * off)
        P.fence([fz(q0), fz(q1)], "d" + zone[-1], h=1.3, weeds=.7); P.fence([fz(s + 3.9), fz(m + 9), fz(m + 24)], "d" + zone[-1], h=1.3, gone=[rnd.randint(2, 6)], weeds=.7)
    w = 8.0 if m > 20 else 6.0; sx, sz, sy = hx + out[0] * 9.6, hz + out[1] * 9.6, face(-out[0], -out[1])
    if key == "nw": sx, sz, sy = hx + 6.5, hz - 9.4, face(0, 1)   # the trail runs behind this backstop
    P.put("stand", sx, sz, sy, zone, w=w, rows=4, lost=.12)
    if m > 20:  # the outfield fence and the score board beyond it
        arc = [(hx + (a[0] * math.cos(t) + b[0] * math.sin(t)) * R, hz + (a[1] * math.cos(t) + b[1] * math.sin(t)) * R) for t in (math.pi / 2 * i / 13 for i in range(14))]
        P.fence(arc, zone, h=1.9, gone=[7, 8, 23, 41], weeds=.35)
        t = .72; x, z = hx + (a[0] * math.cos(t) + b[0] * math.sin(t)) * (R + 5), hz + (a[1] * math.cos(t) + b[1] * math.sin(t)) * (R + 5); P.put("ball_board", x, z, face(hx - x, hz - z), zone, low=True, text="LINCOLNWAY FIELD %s" % ("1" if lit else "2"))
    if lit:
        for u, v in ((8, -13), (-13, 8), (56, -9), (-9, 56), (92, 34), (34, 92)): x, z = at(u, v); P.put("lamp_tower", x, z, face(hx + (a[0] + b[0]) * 25 - x, hz + (a[1] + b[1]) * 25 - z), zone, low=True, h=18.0, lean=0.0 if u != 56 else 4.0)
for k, z in (("nw", "outw"), ("sw", "outs"), ("mid", "oute"), ("se", "outf")): diamond(k, z)
P.loot("dugout_bag", "Bat Bag", "locker_room", -1614.0, -1693.0, [.9, .35, .4], 0, dy=.05, kind="bag"); P.loot("press_box", "Umpire's Locker", "press_box", -1361.8, -1493.0, [.6, 1.0, .5], 180, dy=.05)

# --- the drive, the car park, the sign, the trail ---------------------------------------------------------------------------
lx, lz = PARK; q = lambda a: [round(a[0] - lx, 2), round(a[1] - lz, 2), round(a[2] - lx, 2), round(a[3] - lz, 2)]
rects = [q(LOT_RECT), q((-1557.0, -1707.4, -1549.6, -1704.5)), q((-1484.4, -1706.6, -1477.0, -1704.5))]
P.d["out"].append(["lot", 0, 0, 0, {"zone": "outn", "up": round(LOT_Y - P.y0 - .035, 3), "rects": rects, "stalls": [[-1548.0 - lx, -1704.4 - lz, 0, 23], [-1476.0 - lx, -1689.2 - lz, 180, 30]]}])
P.d["out"].append(["kerb", 0, 0, 0, {"zone": "outn", "up": round(LOT_Y - P.y0, 3), "rects": [q((-1549.4, -1704.75, -1484.6, -1704.45)), q((-1561.2, -1689.15, -1520.2, -1688.85)), q((-1505.6, -1689.15, -1491.6, -1688.85)), q((-1487.4, -1689.15, -1472.8, -1688.85)), q((-1561.3, -1704.4, -1561.0, -1689.1)), q((-1473.0, -1704.4, -1472.7, -1689.1))]}])
for x, lit in ((-1545.0, True), (-1517.0, False), (-1489.6, True)):
    P.put("lamp_pole", x, -1696.9, 90, "outn", low=True, h=8.0, lit=lit, lean=2.0 if not lit else 0.0)
    if lit: P.d["lights"].append([round(x - lx, 2), round(LOT_Y - P.y0 + 7.3, 2), round(-1696.9 - lz, 2), [1.0, .82, .56], 1.6, 17.0, {"out": True}])
CARS = [["pickup_18.flat", -1546.4, -1701.9, 2], ["sedan_03.closed", -1530.5, -1702.1, 184], ["minivan_96.doors", -1512.0, -1701.8, -3], ["suv_95.closed", -1498.2, -1702.0, 180], ["sedan_03.flat", -1554.9, -1691.8, 178], ["crossover_15.closed", -1538.8, -1691.7, 3],
        ["van_97.closed", -1481.0, -1691.9, 181], ["pickup_18.closed", -1524.3, -1697.6, 74]]
for i, (b, x, z, yaw) in enumerate(CARS): P.d["cars"].append([b, round(x - lx, 2), round(z - lz, 2), yaw, [3, 7, 11, 2, 22, 5, 0, 14][i], 4, 0, [.7, .8, .75, .7, .85, .7, .75, .8][i], round(.11 + .117 * i, 3), {"up": round(LOT_Y - P.y0 - .035, 3)}])
P.put("wl_park_sign", -1631.6, -1698.6, face(-1, -.35), "outw", low=True)
P.put("print_board", -1565.4, -1700.2, face(1, -.4), "d", name="rules", w=1.0, y=.6); P.put("dumpster", -1566.8, -1692.4, -90, "outn", low=True); P.put("bin", -1521.6, -1687.9, 0)
P.put("trail_post", -1634.4, -1693.8, 78, "d", text="EAGLE LOOP TRAIL", two="WEST LINCOLNWAY"); P.put("trail_post", -1640.0, -1500.6, 100, "d", text="EAGLE LOOP TRAIL", two="KEARNEY CANAL  >", lean=-7)
for z in (-1668.0, -1604.0, -1530.0): P.put("bench", -1634.6 - (z + 1668) * .02, z, 90, "d"); P.put("barrel", -1634.8 - (z + 1668) * .02, z + 1.8, 0, "d", tipped=z == -1604.0)
P.loot("trail_box", "Trailhead Box", "trash", -1634.0, -1690.6, [.5, .6, .4], 80)

# --- walks: concrete from the car park down to the shelter, the stand and the playground; what feet made of the rest ------------------
walk = lambda pts, w=2.0: path("walk", w, pts)
walk([(-1489.5, -1689.0), (-1489.0, -1668.0), (-1490.0, -1640.0), (-1495.5, -1622.0), (-1496.2, -1600.0), (-1496.2, -1576.0), (-1491.5, -1562.0), (-1491.2, -1520.0), (-1498.0, -1507.6), (-1501.0, -1486.0)]); walk([(-1496.2, -1602.0), (-1492.0, -1602.0)], 2.6); walk([(-1496.2, -1584.5), (-1492.5, -1584.5)], 2.6)
walk([(-1482.0, -1584.5), (-1476.4, -1584.5)], 2.0); walk([(-1513.0, -1689.0), (-1513.0, -1681.0)], 2.4)
for pts, w in (([(-1545.5, -1688.6), (-1547.0, -1668.0), (-1549.0, -1650.0), (-1556.0, -1637.0)], 1.5), ([(-1496.0, -1604.0), (-1514.0, -1606.0), (-1530.0, -1604.0)], 1.4), ([(-1525.0, -1649.0), (-1510.0, -1636.0), (-1497.0, -1612.0)], 1.5), ([(-1580.0, -1572.0), (-1579.0, -1566.0), (-1583.0, -1561.0)], 1.3),
               ([(-1625.0, -1701.0), (-1600.0, -1700.0), (-1565.0, -1698.0)], 1.3), ([(-1536.0, -1563.0), (-1524.0, -1571.0), (-1498.0, -1588.0)], 1.3)): path("dirt", w, pts)
blob("dirt", -1519.0, -1650.6, 21.0, 2.6, 22, 7); blob("dirt", -1513.0, -1685.0, 4.5, 2.4, 12, 8); blob("dirt", -1546.8, -1668.5, 2.2, 9.0, 16, 9); blob("dirt", -1511.0, -1538.0, 7.5, 5.5, 14, 10)

# --- playground ---------------------------------------------------------------------------------------------------------------
PG = (-1513.0, -1504.0, -1485.0, -1491.0); poly("chips", [(PG[0], PG[1]), (PG[2], PG[1]), (PG[2], PG[3]), (PG[0], PG[3])]); cx, cz = -1499.0, -1497.5
P.put("play_edge", cx, cz, 0, "d", rect=[-14, -6.5, 14, 6.5]); P.put("play_tower", -1503.6, -1496.6, 0, "outw"); P.put("wl_swings", -1490.8, -1500.8, 0, "outw", n=4); P.put("wl_play_dome", -1510.2, -1501.2, 0, "d"); P.put("roundabout", -1492.0, -1494.4, 0, "d")
P.put("spring_horse", -1497.6, -1501.6, 30, color=[.46, .16, .12]); P.put("spring_horse", -1496.0, -1502.2, -10, color=[.17, .30, .24], tilt=38)
for x, z, yaw in ((-1508.0, -1489.0, 180), (-1494.0, -1489.0, 180)): P.put("bench", x, z, yaw)
P.put("barrel", -1511.6, -1489.2); P.loot("play_box", "Lost Property Box", "place_lost", -1501.2, -1488.8, [.8, .5, .5], 0)

# --- who walks here: a few by day, more after dark (night = LairDirector wakes them only then) ---------------------------------------------
for i, (e, x, z, yaw, n) in enumerate([("zombie_shambler", -1590, -1598, 60, False), ("zombie_shambler", -1556, -1521, 200, False), ("zombie_runner", -1583.5, -1528.5, 120, False), ("zombie_shambler", -1441, -1641, 0, False), ("zombie_shambler", -1361, -1524, 90, False), ("zombie_shambler", -1601, -1460, 30, False),
        ("zombie_shambler", -1604, -1616, 0, True), ("zombie_runner", -1571, -1607, 140, True), ("zombie_shambler", -1548, -1512, 20, True), ("zombie_shambler", -1470, -1551, 90, True), ("zombie_runner", -1456, -1530, 200, True), ("zombie_shambler", -1420, -1622, 10, True), ("zombie_bloater", -1404, -1540, 80, True),
        ("zombie_shambler", -1497, -1499, 0, True), ("zombie_shambler", -1580, -1470, 240, True), ("zombie_runner", -1372, -1540, 0, True), ("zombie_shambler", -1604, -1668, 0, True)]): P.spawn("z%d" % i, e, x, z, yaw, n)

# --- trees and rough grass ------------------------------------------------------------------------------------------------------
taken = []
def tree(kind, x, z, apart=4.5):
    if any(math.hypot(x - a, z - b) < apart for a, b in taken): return
    taken.append((x, z)); plants.append([kind, round(x, 1), round(z, 1)])
BIG = ["tree_cottonwood", "tree_elm", "tree_bur_oak", "tree_hackberry", "tree_ash", "tree_maple", "tree_honey_locust", "tree_bare"]
def row(x0, z0, x1, z1, step, wob=2.0, mix=BIG):
    L = math.hypot(x1 - x0, z1 - z0); t = rnd.uniform(1, step)
    while t < L:
        if rnd.random() > .14: tree(rnd.choice(mix), x0 + (x1 - x0) * t / L + rnd.uniform(-wob, wob), z0 + (z1 - z0) * t / L + rnd.uniform(-wob, wob))
        t += step * rnd.uniform(.75, 1.3)
row(-1626, -1721, -1470, -1720, 11.0, 2.4); row(-1636.5, -1424, -1540, -1420, 10.0); row(-1331, -1668, -1333, -1604, 11.0, 1.6); row(-1440, -1677, -1345, -1674, 12.0, 1.4); row(-1535, -1489, -1536, -1430, 9.0, 1.6)
row(-1449, -1488, -1405, -1488, 9.0, 1.5); row(-1527, -1484, -1512, -1483, 7.0, 1.0); row(-1483, -1484, -1452, -1486, 9.0, 1.6); row(-1576, -1643.5, -1552, -1642.5, 9.0, 1.0)
for x, z in ((-1503, -1614), (-1504, -1594), (-1477.5, -1616), (-1503, -1572), (-1517.5, -1500), (-1481, -1498), (-1480.5, -1508), (-1519, -1510), (-1564.5, -1684), (-1569, -1672), (-1573, -1656), (-1480, -1682), (-1484, -1640), (-1435, -1500), (-1443, -1512), (-1552, -1493), (-1533, -1497)): tree(rnd.choice(BIG[:-1]), x, z, 3.0)
for i in range(420):  # tall grass where nobody walks
    x, z = rnd.uniform(-1636, -1330), rnd.uniform(-1716, -1424)
    ok = not any(abs(x - cx2) < W / 2 - 4 and abs(z - cz2) < H / 2 - 4 for cx2, cz2, W, H in FIELDS.values()) and not (LOT_RECT[0] - 3 < x < LOT_RECT[2] + 3 and LOT_RECT[1] - 6 < z < LOT_RECT[3] + 2) and not (abs(x - ARENA[0]) < 27 and abs(z - ARENA[1]) < 21) and not (-1515 < x < -1477 and -1616 < z < -1488) and not (x < -1530 and z > -1424)
    if ok: plants.append([rnd.choice(["tall_grass", "tall_grass", "dead_grass", "wildflowers"]), round(x, 1), round(z, 1)])
for cx2, cz2, W, H, n in ((-1580, -1530, 100, 64, 60), (-1464, -1543, 32, 50, 26)):  # field two and three grow over from the edges
    for i in range(n):
        e = rnd.random(); x = cx2 + W / 2 * (1 - abs(rnd.gauss(0, .16))) * rnd.choice((-1, 1)); z = cz2 + rnd.uniform(-H / 2, H / 2)
        if e < .5: x = cx2 + rnd.uniform(-W / 2, W / 2); z = cz2 + H / 2 * (1 - abs(rnd.gauss(0, .16))) * rnd.choice((-1, 1))
        if math.hypot(x - DUST[0], z - DUST[1]) > 9: plants.append([rnd.choice(["tall_grass", "dead_grass"]), round(x, 1), round(z, 1)])

# --- the shelter and the concession stand -------------------------------------------------------------------------------------------
S = Site("lincolnway_stand", STAND, "Lincolnway Park Concessions")
S.d.update({"w": 9.6, "d": 11.6, "ways": [492769003, 492769017], "top": 3.5, "ceil": 2.75, "roof_y": 3.1, "skin": {"all": [[-0.6, 1.1, "block", [.40, .30, .24]], [1.1, 3.5, "block", [.60, .56, .47]]]}, "frame": [.24, .30, .26], "steel_door": [.20, .30, .25], "roof": ["corrugated", [.32, .38, .33]],
    "walls": {"w": [[-4.9, -1.5, 1.1, 2.4, "hatch"], [1.7, 3.2, .12, 2.3, "steel"]], "e": [[-4.2, -2.0, 1.1, 2.4, "hatch"], [1.2, 2.2, .12, 2.3, "open"], [4.0, 5.0, .12, 2.3, "open"]], "n": [], "s": []}})
S.d["parts"] = [["x", 0.4, -4.8, 4.8, [[-3.4, 1.5, "none"]]], ["x", 2.9, 0.0, 4.8, []], ["z", 0.0, 0.4, 5.8, []]]
S.d["rooms"] = [[-4.8, -5.8, 4.8, 0.4, "kitchen"], [-4.8, 0.4, 0.0, 5.8, "stock"], [0.0, 0.4, 4.8, 2.9, "toilet"], [0.0, 2.9, 4.8, 5.8, "toilet"]]
S.d["out"] += [["wl_shelter", 0.0, -17.5, 0, {"w": 10.0, "d": 18.6, "zone": "out"}], ["picnic", -2.2, -23.0, 4, {"up": .1, "zone": "d"}], ["picnic", 2.0, -21.8, -3, {"up": .1, "zone": "d"}], ["picnic", -2.0, -17.6, 92, {"up": .1, "zone": "d", "tipped": True}], ["picnic", 2.2, -14.4, 6, {"up": .1, "zone": "d"}], ["picnic", -2.3, -11.6, -5, {"up": .1, "zone": "d"}],
    ["grill", -6.6, -20.0, 90, {"zone": "d"}], ["grill", 6.4, -14.0, -90, {"zone": "d"}], ["barrel", -5.6, -9.4, 0, {"zone": "d"}], ["barrel", 5.7, -23.0, 40, {"zone": "d", "tipped": True}], ["mess", 0.6, -17.0, 0, {"zone": "d", "rad": 2.4, "n": 26}],
    ["wall_word", 0.0, -5.82, 0, {"y": 2.95, "text": "CONCESSIONS", "size": .42, "ink": [.15, .24, .19], "zone": "out"}], ["wall_word", -4.82, -3.2, 90, {"y": 2.95, "text": "CONCESSIONS", "size": .42, "ink": [.15, .24, .19], "zone": "out"}], ["wall_word", 4.82, 1.7, -90, {"y": 2.62, "text": "MEN", "size": .22, "ink": [.15, .24, .19], "zone": "out"}], ["wall_word", 4.82, 4.5, -90, {"y": 2.62, "text": "WOMEN", "size": .22, "ink": [.15, .24, .19], "zone": "out"}],
    ["print_board", -6.7, 2.6, 90, {"name": "menu", "w": 1.05, "y": .75, "zone": "d"}], ["walk", 0, 0, 0, {"rects": [[-6.3, -7.2, -4.8, 6.6], [-4.8, -7.2, 6.3, -5.8], [4.8, -5.8, 6.3, 6.6]], "y": .10, "zone": "out"}], ["propane", 0.8, 6.9, 180, {"zone": "d"}], ["pallets", -3.2, 6.7, 8, {"zone": "d", "n": 5}], ["planter", 5.6, -8.4, 0, {"zone": "d"}], ["bench", -6.6, -1.6, 90, {"zone": "d"}]]
S.d["in"] = [["counter", -4.1, -3.2, 90, {"w": 3.4, "regs": [-0.6], "front": ["plank", [.46, .36, .26]]}], ["popcorn", 3.6, -5.0, 0, {}], ["steel_table", 1.0, -5.2, 180, {"w": 2.2}], ["griddle", -1.2, -5.1, 180, {"w": 1.6}], ["sink3", 1.9, 0.0, 0, {}], ["ice", 4.1, -0.7, -90, {}], ["rack", -4.3, 4.6, -90, {"w": 1.7, "fill": "boxes", "full": .5}], ["rack", -1.6, 5.3, 0, {"w": 2.6, "fill": "bags", "full": .6}], ["bedroll", -0.8, 2.9, 80, {}],
    ["stalls", 1.0, 2.5, 0, {"n": 1}], ["sinks", 3.6, 0.65, 180, {"n": 1}], ["stalls", 1.0, 5.25, 0, {"n": 1, "out": 0}], ["sinks", 3.4, 3.15, 180, {"n": 1}], ["mess", 0.4, -2.6, 0, {"rad": 1.8, "n": 18}], ["cartons", -0.8, 4.4, 0, {}]]
S.d["lights"] = [[0.4, 2.5, -2.8, [1.0, .80, .52], 1.3, 7.0], [0.0, 2.6, -17.5, [1.0, .78, .48], 1.2, 9.0, {"out": True}]]
S.d["loot"] = [["till", "Concession Till", "bar_register", -4.1, -3.8, [.42, .3, .42], 90, {"y": 1.06}], ["freezer", "Chest Freezer", "concessions", 3.7, -2.4, [1.2, .85, .65], -90, {}], ["stock", "Snack Boxes", "concessions", -2.6, 3.9, [.8, .6, .6], 12, {}], ["safe", "Parks Department Safe", "place_safe", -0.5, 1.0, [.5, .6, .5], 180, {}], ["cooler", "Forgotten Cooler", "place_lost", -1.0, -14.2, [.6, .42, .4], 20, {"out": True, "y": .1}]]
S.d["spawns"] = [["cook", "zombie_shambler", 1.4, -2.4, 180, 0], ["guest", "zombie_shambler", 1.0, -19.6, 40, 0, {"up": .12}]]

# --- the old lot downtown: asphalt again ------------------------------------------------------------------------------------------------
O = Site("old_futsal_lot", LOT, "The Old Futsal Lot"); O.y0 = raw(*LOT) - DATUM
O.d["out"] += [["old_lot", 0, 0, 0, {"zone": "out", "rect": [-24.0, -16.6, 25.4, 15.8], "stalls": [[-20.5, -16.1, 0, 15], [20.8, 15.4, 180, 15]]}], ["lamp_pole", 1.6, -0.4, 0, {"zone": "out", "h": 7.5, "lean": 5.0}], ["dumpster", 21.8, -12.6, 90, {"zone": "out"}], ["mess", 18.4, -11.8, 0, {"zone": "d", "rad": 1.8, "n": 22}], ["pallets", 21.6, -7.6, 12, {"zone": "d", "n": 4}],
    ["sheet", 0.0, 0.0, 0, {"zone": "d", "name": "moved", "w": 5.6, "floor": True, "y": .045, "roll": -90}], ["lot_sign", -22.6, 9.4, 90, {"zone": "out"}], ["mess", -9.0, 4.0, 0, {"zone": "d", "rad": 2.0, "n": 16}], ["bin", -23.2, -1.8, 90, {"zone": "d"}], ["cart", 9.4, 5.6, 30, {"zone": "d", "tilt": 84.0}], ["drum", 13.6, -2.2, 0, {"zone": "d", "lit": False}]]
O.d["cars"] = [["sedan_03.flat", -15.3, -13.2, 183, 12, 4, 0, .9, .43], ["pickup_18.closed", 1.2, -13.4, 2, 7, 4, 0, .85, .27], ["van_97.flat", 9.4, -13.1, 178, 0, 4, 0, .85, .62], ["suv_95.closed", -6.6, 12.6, 4, 5, 4, 0, .8, .81], ["sedan_03.closed", 13.2, 12.4, 181, 22, 4, 0, .9, .14]]
O.d["loot"] = [["trash", "Dumpster", "trash", 20.0, -12.6, [1.0, 1.0, .8], 90, {"out": True, "y": .05}], ["crate", "Left-over Kit Crate", "locker_room", 11.6, 4.2, [.8, .5, .5], 24, {"out": True, "y": .05}], ["till", "Parking Meter Box", "place_lost", -21.8, 11.4, [.4, .9, .4], 90, {"out": True, "y": .05}]]
O.d["spawns"] = [["a", "zombie_shambler", 5.0, 3.0, 90, 0], ["b", "zombie_shambler", -12.0, -6.0, 0, 0, {"night": True}], ["c", "zombie_runner", 16.0, 7.0, 180, 0, {"night": True}]]

# --- write ----------------------------------------------------------------------------------------------------------------------------------
os.makedirs(OUT, exist_ok=True)
def rows(d):
    return "{\n" + ",\n".join('\t\t\t%s: %s' % (json.dumps(k), ("[\n" + ",\n".join("\t\t\t\t" + json.dumps(e, ensure_ascii=False) for e in v) + "\n\t\t\t]") if isinstance(v, list) and v and isinstance(v[0], list) and k != "at" else json.dumps(v, ensure_ascii=False)) for k, v in d.items() if v != []) + "\n\t\t}"
with open(OUT + "sites.json", "w") as f: f.write('{\n\t"note": "Written by tools/places/lincolnway_plan.py (D-227): change that file, not this one. Read by tools/landmarks/lincolnway/build_lincolnway.gd; the shape is that of data/landmarks/places/*.json.",\n\t"sites": {\n' + ",\n".join('\t\t"%s": %s' % (s.key, rows(s.d)) for s in (P, S, O)) + "\n\t}\n}\n")
soft = lambda c, t, tile, e, br, nm, lift: {"color": c, "texture": t, "tile_m": tile, "edge_m": e, "breakup": br, "noise_m": nm, "lift_m": lift}
paint["materials"] = {"rough_mown": {**soft([.55, .63, .43], "grass_dry", 3.1, 2.2, .9, 9.0, .016), "vary": .9}, "pitch_mown": {**soft([.59, .69, .47], "grass_dry", 3.1, 2.6, .9, 7.0, .021), "vary": .9}, "infield": soft([.68, .67, .70], "dirt", 2.4, .9, .8, 3.0, .026), "diamond_pitch_mown": soft([.59, .69, .49], "grass_dry", 2.4, .8, .8, 3.0, .030), "worn": soft([.64, .69, .76], "dirt", 2.0, 1.5, 1.0, 2.2, .032),
    "dirt": soft([.60, .66, .74], "dirt", 2.2, .7, 1.0, 2.0, .034), "chips": soft([1.09, 1.0, .98], "bark_broad", 1.4, .35, .7, 1.5, .030), "walk": soft([1.08, 1.18, 1.30], "concrete_cracked", 2.4, .16, 1.0, 1.4, .036), "line_mown": soft([2.5, 2.9, 3.4], "concrete_slab", 1.6, .05, 1.0, 1.9, .040)}
# tints are sRGB and multiply the picture (dirt is orange, so blue is lifted): what comes out is the brown of the map's own ground
paint["layers"] = ["rough_mown", "pitch_mown", "infield", "diamond_pitch_mown", "worn", "dirt", "chips", "walk", "line_mown"]
json.dump({"note": "Written by tools/places/lincolnway_plan.py (D-227), painted by build_cells (tools/map_import/ground_paint.gd). Metres from the landmark lincolnway_park.", "materials": paint["materials"], "layers": paint["layers"], "polys": paint["polys"], "paths": paint["paths"]}, open(OUT + "paint.json", "w"))
json.dump({"note": "Written by tools/places/lincolnway_plan.py (D-227).", "plants": plants}, open(OUT + "plants.json", "w"))

# notes: [landmark, x, y (metres above the ground there), z, yaw]; the words are in the file already
aty = lambda x, z: round(ground(x, z), 3)
NOTES = {"lw_moved": [11.6, .56, 4.2, 20], "lw_rules": [14.7, .94, -10.6, 100], "lw_crowd": [14.67, .47, -3.2, 80], "lw_bracket": None, "lw_stand": [1.7, 1.06, -5.2, 160]}
def note(i, x, y, z, yaw): a, b = P.loc(x, z); NOTES[i] = [a, round(aty(x, z) - P.y0 + y, 3), b, yaw]
note("lw_order", *(lambda p: (p[0], .46, p[1]))(back(3.6, 2.3)), 40); note("lw_pilot", *(lambda p: (p[0], .02, p[1]))(back(1.2, 1.5)), 10); note("lw_referee", -1571.6, .02, -1539.4, 25); note("lw_team", -1512.72, .38, -1539.68, 30); note("lw_bracket", -1534.0 + .06, 1.5, -1566.8 - .10, 200)
W = json.load(open("data/lore/lincolnway.json"))
for i, v in NOTES.items(): W["notes"][i] = {"place": W["notes"][i]["place"], "at": v[:3], "yaw": v[3], **{k: w for k, w in W["notes"][i].items() if k not in ("place", "at", "yaw")}}
json.dump(W, open("data/lore/lincolnway.json", "w"), indent="\t", ensure_ascii=False)

ll = lambda at: {"lat": round(LAT - at[1] / MLA, 7), "lon": round(LON + at[0] / MLO, 7)}
r1 = lambda v: [round(a, 1) for a in v]
def pads(key, at): return [r1((a - at[0], b - at[1], c - at[0], d - at[1])) for k, (a, b, c, d), y, bl in PADS if k == key]
E = {
 "lincolnway_park": {"note": MARK + ": West Lincolnway Park with its soccer fields, ball diamonds, playground and car park. Written by tools/places/lincolnway_plan.py, built by tools/landmarks/lincolnway/build_lincolnway.tscn; do not edit here.", "name": "West Lincolnway Park", **ll(PARK), "rotation_deg": 0.0, "scene": "res://world/landmarks/lincolnway_park.scn",
   "exclusions": [[-50, -40, 48], [-50, 50, 48], [-50, 130, 48], [55, -45, 40], [40, 40, 40], [110, -40, 45], [140, 40, 45], [150, 85, 42]], "terrain_pad_blend_m": 3.4, "no_plant_rects": [[-103, -130, 217, -12], [-103, -12, 213, 108], [-103, 108, 8, 184]], "ground_paint": "res://" + OUT + "paint.json", "plants_file": "res://" + OUT + "plants.json", "plants_free": True},
 "lincolnway_stand": {"note": MARK + ": picnic shelter and concession stand of the park; see lincolnway_park.", "name": "Lincolnway Park Concessions", **ll(STAND), "rotation_deg": 0.0, "scene": "res://world/landmarks/lincolnway_stand.scn", "replaces_osm_ways": [492769003, 492769017], "exclusions": [[0, 0, 12], [0, -18, 14]], "terrain_y": 7.80, "terrain_pads": pads("lincolnway_stand", STAND), "terrain_pad_blend_m": 5.0},
 "old_futsal_lot": {"note": MARK + ": the lot downtown where the futsal cage stood until D-227, between Avenue A, the alley and East 21st Street: a cracked car park.", "name": "The Old Futsal Lot", **ll(LOT), "rotation_deg": -0.87, "scene": "res://world/landmarks/old_futsal_lot.scn", "exclusions": [[-12, 0, 17], [12, 0, 17]], "terrain_pad": [-24.6, -17.2, 26.0, 16.4], "terrain_pad_blend_m": 3.0, "no_plant_rects": [[-24.6, -17.2, 26.0, 16.4]]}}
e = E["lincolnway_park"]
e["terrain_pads"] = [[*r, y] for r, y in zip(pads("lincolnway_park", PARK), [y for k, _, y, _ in PADS if k == "lincolnway_park"])]
s = open("data/map/landmarks.json").read()
s = re.sub(r',\n\t"[a-z0-9_]+": \{ "note": "%s[^\n]*\}(?=,?\n)' % MARK, "", s)
i = s.rstrip().rfind("\n}"); s = s[:i] + ",\n" + ",\n".join('\t"%s": { %s' % (k, json.dumps(v, ensure_ascii=False)[1:]) for k, v in E.items()) + "\n}\n"
fc = {"note": "D-198 futsal arena (3v3; D-226 40 x 24 m), D-227 moved from downtown (Avenue A and East 21st Street, now old_futsal_lot) to West Lincolnway Park, beside its car park off 30th Avenue. Place and pads: tools/places/lincolnway_plan.py. Built by tools/landmarks/build_futsal_court.tscn from data/landmarks/futsal_court.json.", **ll(ARENA), "rotation_deg": 90.0,
      "scene": "res://world/landmarks/futsal_court.scn", "terrain_y": 8.46, "terrain_pad": [-18.5, -25.5, 16.4, 25.5], "terrain_pad_blend_m": 5.0, "exclusion_radius_m": 24.0, "no_plant_rects": [[-20.0, -26.0, 17.0, 26.0]]}
s = re.sub(r'\t"futsal_court": \{ [^\n]*\}(?=,?\n)|\t"futsal_court": \{\n.*?\n\t\}(?=,?\n)', lambda _: '\t"futsal_court": { ' + json.dumps(fc)[1:], s, count=1, flags=re.S)
json.loads(s); open("data/map/landmarks.json", "w").write(s)
m = open("data/map/places.json").read(); m = m.replace('"name": "Street Soccer (Downtown Futsal)"', '"name": "Street Soccer (Lincolnway Park)"')
if '"lincolnway_park"' not in m: m = m.replace('\t\t"futsal_court": {', '\t\t"lincolnway_park": {\n\t\t\t"name": "West Lincolnway Park",\n\t\t\t"size": "poi",\n\t\t\t"landmark": "lincolnway_park",\n\t\t\t"radius_m": 150.0\n\t\t},\n\t\t"futsal_court": {', 1)
json.loads(m); open("data/map/places.json", "w").write(m)
print("park: %d pieces, %d loot, %d enemies, %d cars; paint %d shapes %d paths; %d plants; heights park %.2f arena %.2f stand %.2f" % (len(P.d["out"]), len(P.d["loot"]), len(P.d["spawns"]), len(P.d["cars"]), len(paint["polys"]), len(paint["paths"]), len(plants), P.y0, field_h(*ARENA), S.y0))
