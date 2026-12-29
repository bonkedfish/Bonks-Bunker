#!/usr/bin/env python3
"""bricks_plan.py - D-227 The Bricks: every lot of downtown Kearney between the tracks and 25th Street, front by front, after the building list of the National Register nomination "Kearney Downtown Historic
District" (storeys, brick, cornices, windows; the shops in them are partly the real names in plain letters, partly made up). Writes
  data/landmarks/places/bricks.json         the closed houses, one place per side of a block (pieces "house" of tools/landmarks/places/brick_front.gd), each at its own ground height
  data/landmarks/places/bricks_open.json    the houses one can enter (tools/places/bricks/*.py)
  data/map/main_street_fronts.json          outlines and floor heights for the sidewalks (tools/map_import/main_street.gd)
  data/lore/bricks.json                     notes in them
Frames: a block's origin is the middle of its front line; x runs along the front, the houses go back to +z. East side: x north, west side: x south.
Usage: python3 tools/places/bricks_plan.py [--bed] (project root), then build_places -- --only=..., place_on_map.py."""
import json, math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "bricks"))
SLOPE = math.atan(12.0 / 575.4)                       # Central Avenue leans this much to the east on its way north
U = (math.sin(SLOPE), -math.cos(SLOPE)); E = (math.cos(SLOPE), math.sin(SLOPE))   # north along the street, east across it
ROT_E, ROT_W = 90 - math.degrees(SLOPE), -90 - math.degrees(SLOPE)
central = lambda z: 1843.7 + (-1407.6 - z) * math.tan(SLOPE)
RED, DARKRED, TAN, BLOND, BROWN, DARK, CREAM, PINK = [.60, .33, .25], [.44, .24, .19], [.76, .60, .43], [.86, .73, .52], [.44, .31, .23], [.31, .23, .19], [.80, .74, .60], [.66, .42, .34]
STONE, WHITE, GREEN, WINE, NAVY, BLACK, OCHRE, TEAL = [.66, .60, .49], [.74, .71, .63], [.18, .28, .20], [.32, .10, .10], [.14, .18, .27], [.10, .095, .09], [.56, .42, .18], [.16, .32, .33]
b = lambda c, m="brick": [m, c]


def mids(n, w, edge=1.1):  # n window middles over a front w wide
    return [round(-w / 2 + edge + (w - 2 * edge) * (i + .5) / n, 2) for i in range(n)]


def row(y, h, ms, w, kind="rect", **o): return [y, h, ms, w, kind, o]
def corn(kind, h=.9, **o): return dict(kind=kind, h=h, **o)
def shop(door=0.0, **o): return dict(door=door, **o)
def words(t, y, h=.42, **o): return dict(t=t, y=y, h=h, **o)
def awn(kind="canvas", **o): return dict(kind=kind, **o)


def r2(v):
    if isinstance(v, float): return round(v, 3)
    if isinstance(v, dict): return {k: r2(q) for k, q in v.items()}
    if isinstance(v, (list, tuple)): return [r2(q) for q in v]
    return v


BLOCKS, FRONTS, OPEN = {}, [], {}


def block(id, side, z_south, off, y, lots, extra=(), lights=(), loot=(), spawns=(), nodes=(), signs=(), note="", depth=38.0, line=None):
    """lots from south to north: [width, piece options or None (gap) or an open house's id, depth]; side e | w; off = front line from the street's middle; y = floor level (map height)."""
    total = sum(l[0] for l in lots); zm = z_south + U[1] * total / 2
    if line: P, rot = line
    else:
        c = (central(z_south) + U[0] * total / 2, zm); s = 1 if side == "e" else -1
        P = (c[0] + E[0] * off * s, c[1] + E[1] * off * s); rot = ROT_E if side == "e" else ROT_W
    a = math.radians(rot); X = (math.cos(a), -math.sin(a)); Z = (math.sin(a), math.cos(a))
    W = lambda x, z: (P[0] + X[0] * x + Z[0] * z, P[1] + X[1] * x + Z[1] * z)
    out, foot = [], []; at = -total / 2; flip = 1 if (X[0] * U[0] + X[1] * U[1]) > 0 else -1
    if line: flip = 1
    for l in lots:
        w, o = l[0], l[1]; d = l[2] if len(l) > 2 else depth; x = (at + w / 2) * flip; at += w
        if o is None: continue
        foot.append([x - w / 2, 0.0, x + w / 2, d])
        if isinstance(o, str):  # a house to walk into: its own place
            OPEN[o] = dict(front=W(x, 0.0), rot=rot, w=w, d=d, y=y, inward=Z); continue
        q = dict(o); q["w"] = w; q["d"] = d; out.append(["house", x, 0.0, 0, q])
    BLOCKS[id] = {"name": "The Bricks", "closed": True, "far_mesh": True, "at": P, "rot": rot, "w": total, "silent": True, "foot": foot, "terrain_y": y, "radius": 60, "note": note, "out": out + list(extra),
                  "lights": list(lights), "loot": list(loot), "spawns": list(spawns), "nodes": list(nodes), "signs": list(signs), "ways": []}
    for f in foot: FRONTS.append({"poly": [W(f[0], f[1]), W(f[2], f[1]), W(f[2], f[3]), W(f[0], f[3])], "y": y})
    return W


import lots as L  # tools/places/bricks/lots.py: the houses themselves
L.run(sys.modules[__name__])
import rooms as R  # the open houses
HERE = R.run(sys.modules[__name__]) if OPEN else {}
import street as S  # what stands on the streets
if "--bed" in sys.argv: S.take()
S.run(sys.modules[__name__])
BLOCKS["bricks_w1"]["ways"] = [1339896629, 1339896630, 1339896631, 1339896632, 1339896633, 1339896634, 1339896637, 1339896638, 1339896640, 1339896641, 1339896644, 1339896647, 1339905458,
                               761331108, 546671445, 958173038, 249093863, 572422664]   # the merged outlines of the map (OpenStreetMap) these houses stand in for
BLOCKS = {k: q for k, q in BLOCKS.items() if q["out"]}
json.dump({"note": "D-227 written by tools/places/bricks_plan.py - change it there", "places": r2(BLOCKS)}, open("data/landmarks/places/bricks.json", "w"), indent=None, separators=(", ", ": "))
json.dump({"note": "D-227 written by tools/places/bricks_plan.py - change it there", "places": r2(HERE)}, open("data/landmarks/places/bricks_open.json", "w"), indent=None, separators=(", ", ": "))
for q in L.STANDING: FRONTS.append(q)
json.dump({"note": "D-227 written by tools/places/bricks_plan.py", "fronts": r2(FRONTS)}, open("data/map/main_street_fronts.json", "w"), separators=(", ", ": "))
print(len(BLOCKS), "blocks,", sum(len([o for o in q["out"] if o[0] == "house"]) for q in BLOCKS.values()), "lots,", len(HERE), "open houses")
