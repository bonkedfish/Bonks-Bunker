#!/usr/bin/env python3
"""collins_park.py - D-227 Collins Park, 421 E 16th Street, on its real block (OSM way 77095975, diamond 134871595): writes data/landmarks/places/parks.json (built by build_places.tscn), the
painted ground (dirt of the diamond, worn paths), the trees, the triangles without grass, and its ONE line each in data/map/landmarks.json and places.json (added if missing, renewed in place).
Run from the project root after a change here, then build_places -- --only=collins_park, then the cells under it (rebuild_landmarks, block "new: collins park").
Everything below is in map metres (x east, z south); local() turns it into the frame of the little house in the middle (it stands where the real one does), which is the place's own."""
import json, math, random, re
CFG = json.load(open("data/map/import_config.json")); LAT, LON = CFG["center_lat"], CFG["center_lon"]; S = 111320.0 * math.cos(math.radians(LAT))
AT = (2365.0, -785.0); Y = -1.25; R = random.Random(16421); rd = lambda v: round(v, 2)
local = lambda x, z: (rd(x - AT[0]), rd(z - AT[1]))
out, inn, clear = [], [], []


def put(piece, x, z, yaw=0, **o): out.append([piece, *local(x, z), yaw, o])


def keep(poly): clear.append(poly)   # no grass in here (map metres)
def disc(x, z, rx, rz=None, n=20): keep([(x + rx * math.cos(2 * math.pi * i / n), z + (rz or rx) * math.sin(2 * math.pi * i / n)) for i in range(n)])


def path(line, w=1.8):
    out.append(["path", 0, 0, 0, {"w": w, "line": [list(local(*p)) for p in line]}])
    for a, b in zip(line, line[1:]):
        L = math.dist(a, b); d = ((b[0] - a[0]) / L, (b[1] - a[1]) / L); n = (-d[1] * w / 2, d[0] * w / 2); e = (d[0] * .4, d[1] * .4)
        keep([(a[0] - e[0] + n[0], a[1] - e[1] + n[1]), (b[0] + e[0] + n[0], b[1] + e[1] + n[1]), (b[0] + e[0] - n[0], b[1] + e[1] - n[1]), (a[0] - e[0] - n[0], a[1] - e[1] - n[1])])


# ---- the diamond: a frame on home plate, second base along -z
HOME = (2391.0, -777.0); YAW = math.degrees(math.atan2(-.909, .418)); FR = (.418, .909); FB = (-.909, .418)
fm = lambda x, z: (HOME[0] + FR[0] * x + FB[0] * z, HOME[1] + FR[1] * x + FB[1] * z)
E45, W45 = (math.sin(math.pi / 4), -math.cos(math.pi / 4)), (-math.sin(math.pi / 4), -math.cos(math.pi / 4))
def on(piece, x, z, yaw=0, **o): put(piece, *fm(x, z), round(YAW + yaw, 1), **o)
FOUL, BASE = 61.0, 18.3
on("ball_field", 0, 0, foul_m=FOUL, base_m=BASE, left_m=34.0)
on("backstop", 0, 0)
for e, n, a, t, caps in ((E45, (.707, .707), 45, "HOME", [1, 4]), (W45, (-.707, .707), -45, "VISITORS", [2])):
    c = (e[0] * 12.5 + n[0] * 7.0, e[1] * 12.5 + n[1] * 7.0); on("dugout", *c, a, w=8.0, text=t, caps=caps)
    side = [(e[0] * 17.6 + n[0] * 6.2, e[1] * 17.6 + n[1] * 6.2), (e[0] * FOUL + n[0] * 1.6, e[1] * FOUL + n[1] * 1.6)]
    on("wire_fence", 0, 0, line=[[rd(v) for v in p] for p in side], h=1.25, gaps=[5] if a > 0 else [], bent=[9] if a < 0 else [])
    on("foul_pole", e[0] * FOUL, e[1] * FOUL)
arc = [(math.sin(math.radians(q)) * FOUL * 1.02, -math.cos(math.radians(q)) * FOUL * 1.02) for q in range(-45, 46, 6)]
on("wire_fence", 0, 0, line=[[rd(v) for v in p] for p in arc], h=1.8, gaps=[11, 24], bent=[12, 23])
on("bleachers", -9.4, 5.6, -61, w=6.0); on("bleachers", 9.4, 5.6, 61, w=6.0, broken=True)
for x, z, a, l in ((21, -6, 60, 0), (-21, -6, -60, 0), (43, -34, 110, 2.5), (-41, -36, -110, 0)): on("light_mast", x, z, a, h=13.0, lean=l)
on("scoreboard", -13.0, -65.5, 191.5, rows=[["KIDS", "31"], ["EVERYBODY ELSE", "4"]])
CART = fm(W45[0] * 34.6, W45[1] * 34.6); put("chalk_cart", *CART, round(YAW - 45, 1))
# ---- play
put("play_ground", 2333, -806, 0, patches=[[0, 0, 13.0, 9.6, 0, 3.4], [-2, .6, 7.4, 5.8, 1, 2.4], [8.8, 4.6, 4.2, 4.0, 2, 2.2], [-8.6, 5.4, 3.2, 3.0, 2, 2.0], [-8.8, -5.2, 3.0, 2.7, 3, 2.0]], rim=[[0, 0, 13.0, 9.6, 3.4]], scars=16); disc(2333, -806, 13.4, 10.0, 28)
put("play_house", 2331.4, -805.6, 0); put("play_small", 2341.8, -801.4, 180)
put("play_dome", 2324.2, -811.2, 14); put("play_spinner", 2324.4, -800.6, 0)
put("play_ground", 2332, -824, 0, patches=[[0, 0, 8.4, 4.3, 0, 4.0], [0, 0, 7.6, 1.5, 3, 4.0]], rim=[[0, 0, 8.4, 4.3, 4.0]], scars=9); disc(2332, -824, 8.8, 4.7, 24)
put("swings", 2332, -824, 0, seats=["belt", "torn", "bucket", "belt", "chair", "belt"])
for i, (k, x, z, a, t) in enumerate((("horse", 2344.4, -811.6, 40, 5), ("duck", 2341.2, -812.4, -20, 24), ("truck", 2343.8, -808.6, 100, 4))): put("play_rider", x, z, a, kind=k, tilt=t)
put("play_seesaw", 2315.6, -806.0, 72)
for i, (x, z) in enumerate(((2315.6, -806.0),)): disc(x, z, 2.2)
# ---- water
put("splash_pad", 2329.5, -776, 0, r=8.5); disc(2329.5, -776, 9.2, None, 28)
# ---- shelter and what the day left in it
put("shelter", 2354.5, -799.5, 0, w=12.0, d=7.5); keep([(2347.9, -803.8), (2361.1, -803.8), (2361.1, -795.2), (2347.9, -795.2)])
for i, (x, z, a, o) in enumerate(((2350.6, -801.3, 4, {}), (2354.4, -801.1, -3, {"gone": 3}), (2358.4, -801.4, 2, {}), (2350.8, -797.6, -6, {}), (2354.7, -797.5, 12, {}), (2358.9, -797.2, 74, {"tilt": 96}))): put("picnic_table", x, z, a, **({"up": .09} | o))
put("park_grill", 2362.8, -802.6, 20); put("park_grill", 2346.2, -796.2, -70)
put("sheet_banner", 2354.5, -803.3, 0, w=5.0, y=2.45, text="BUS 9 SUMMER GAMES\nKIDS vs EVERYBODY ELSE", size=.25)
put("cooler", 2352.6, -796.0, 15, up=.09); put("cooler", 2352.0, -795.8, -60, up=.09, color=[.12, .24, .36])
for x, z, a, c in ((2371.5, -795.5, 20, [.42, .12, .10]), (2375.6, -798.0, -35, [.12, .22, .36]), (2368.2, -800.4, 60, [.16, .30, .16])): put("blanket", x, z, a, color=c)
# ---- court, sign, small things
put("half_court", 2312.5, -757, 0); keep([(2305.3, -763.2), (2319.7, -763.2), (2319.7, -750.8), (2305.3, -750.8)])
put("park_sign", 2309.5, -834.4, 12, text="COLLINS PARK", two="CITY OF KEARNEY  -  OPEN DAWN TO DUSK", tilt=-2.5)
put("drink_fountain", 2369.6, -792.6, 180); put("bike_rack", 2352.4, -829.6, 90, n=5); put("bike_rack", 2374.6, -768.4, 0, n=4)
for x, z, a, o in ((2346.6, -813.4, 90, {}), (2318.4, -793.2, 180, {"gone": 4}), (2341.6, -781.0, -90, {}), (2321.6, -765.6, 30, {}), (2352.6, -756.6, 90, {"gone": 1}), (2346.4, -826.0, 90, {})): put("park_bench", x, z, a, **o)
for x, z, o in ((2347.6, -806.6, {}), (2362.6, -795.6, {"color": [.36, .15, .09]}), (2343.0, -769.0, {"down": 1}), (2379.6, -783.4, {}), (2321.6, -751.2, {})): put("trash_barrel", x, z, R.randrange(360), **o)
for x, z, r, n in ((2356, -797, 2.4, 14), (2376, -780, 1.8, 10), (2340, -790, 2.0, 10), (2329, -769, 1.6, 8)): put("mess", x, z, 0, rad=r, n=n)
# ---- parking on 16th Street, paths
x0, z0, x1, z1 = *local(2350.0, -840.2), *local(2383.0, -834.2); out.append(["lot", 0, 0, 0, {"rects": [[x0, z0, x1, z1]], "stalls": [[rd(x1 - .4), rd(z1 - .1), 180, 11]], "color": [.25, .245, .24]}]); keep([(2349.8, -840.4), (2383.2, -840.4), (2383.2, -834.0), (2349.8, -834.0)])
path([(2349.5, -833.0), (2384.0, -833.0)], 1.6)
path([(2348.6, -841.4), (2348.6, -833.0), (2349.0, -822.0), (2349.0, -806.0), (2349.0, -804.6)], 2.0); path([(2349.0, -815.0), (2341.0, -817.8), (2338.6, -819.2)], 1.6)
path([(2302.2, -789.6), (2322.0, -789.2), (2345.0, -789.0), (2349.5, -794.6)], 1.8); path([(2333.0, -789.0), (2333.0, -795.8)], 1.8); path([(2331.0, -789.0), (2330.2, -784.9)], 1.8)
path([(2345.0, -789.0), (2353.0, -790.8), (2374.2, -790.8), (2378.6, -786.8)], 1.8)
path([(2374.2, -790.8), (2374.4, -780.0), (2374.0, -771.4), (2364.0, -766.0), (2352.0, -762.0), (2351.4, -742.4)], 1.8); path([(2352.0, -762.0), (2336.0, -760.0), (2320.2, -757.6)], 1.6); path([(2338.6, -775.0), (2347.0, -773.4), (2352.0, -762.0)], 1.6)

# ---- the little house: women, men, stand; block and brick, a tin hip roof
W, D = 11.0, 7.0; hw, hd = W / 2, D / 2; T = .15
keep([(AT[0] - 6.6, AT[1] - 4.6), (AT[0] + 7.6, AT[1] - 4.6), (AT[0] + 7.6, AT[1] + 4.6), (AT[0] - 6.6, AT[1] + 4.6)])
out += [["walk", 0, 0, 0, {"rects": [[-6.4, -4.9, 6.4, -3.35], [5.35, -3.35, 7.4, 3.5], [-4.4, 3.35, 5.4, 4.6]]}],
        ["hip", 0, 0, 0, {"rect": [-hw - .1, -hd - .1, hw + .1, hd + .1], "y0": 2.75, "y1": 4.5, "out": .8, "color": [.13, .25, .17], "mat": "seam", "fascia": [.5, .47, .4]}],
        ["wall_box", 5.66, 0.2, 90, {"y": 2.42, "w": 3.0, "h": .4, "face": [.52, .49, .41], "text": "CONCESSIONS", "font": "oswald", "size": .26, "ink": [.4, .1, .07], "lit": -1}],
        ["gas_meter", -2.6, hd + .15, 180, {}], ["planter", -5.4, -4.4, 0, {"w": 1.6}]]
inn += [["stalls", -4.65, 1.9, 0, {"n": 2}], ["sinks", -2.5, -.6, 90, {"n": 2}], ["stalls", .6, 1.9, 0, {"n": 1}], ["sinks", -1.95, -.9, -90, {"n": 2}],
        ["counter", 4.72, .3, -90, {"w": 4.2, "regs": [.8], "front": ["block", [.5, .48, .42]], "stripe": [.40, .12, .09]}], ["steel_table", 2.05, .2, 90, {"w": 1.8, "d": .6}], ["rack", 3.0, -3.1, 180, {"w": 2.2, "fill": "boxes", "full": .4}],
        ["menu", 2.0, -1.2, 90, {"boards": ["menu_snack"], "w": 1.1, "y": 1.75, "ceil": 2.65, "lit": -1}], ["mess", 3.4, .2, 0, {"rad": 1.2, "n": 12}], ["mess", -3.4, -1.6, 0, {"rad": .8, "n": 6}],
        ["notice", -5.33, -2.6, -90, {"print": "sign_wash", "w": .3}], ["stain", -.4, .8, 0, {"w": 1.2, "cell": 2}]]
place = {"name": "Collins Park", "at": [AT[0], AT[1]], "rot": 0, "w": W, "d": D, "ways": [], "terrain_y": Y, "map_size": "minor", "radius": 92, "area": [*local(2303.5, -840.0), *local(2466.0, -743.5)], "top": 2.75, "ceil": 2.65, "roof_y": 2.7,
         "skin": {"all": [[-.6, 1.05, "brick", [.44, .29, .23]], [1.05, 2.75, "block", [.56, .53, .45]]]}, "frame": [.42, .42, .38], "steel_door": [.13, .25, .17],
         "walls": {"n": [[-3.9, -2.7, .12, 2.2, "steel"], [-1.3, -.1, .12, 2.2, "steel"], [-5.0, -4.3, 1.95, 2.45, "dark"], [.5, 1.2, 1.95, 2.45, "dark"]], "e": [[-1.6, 2.2, 1.15, 2.15, "drive"]],
                   "s": [[2.6, 3.8, .12, 2.2, "steel"], [-4.4, -3.6, 1.95, 2.45, "dark"], [-.6, .2, 1.95, 2.45, "dark"]], "w": [[-1.2, -.4, 1.95, 2.45, "dark"], [1.0, 1.8, 1.95, 2.45, "dark"]]},
         "parts": [["z", -2.2, -hd, hd, []], ["z", 1.6, -hd, hd, []]], "rooms": [[-hw, -hd, -2.2, hd, "toilet"], [-2.2, -hd, 1.6, hd, "toilet"], [1.6, -hd, hw, hd, "stock"]],
         "out": out, "in": inn, "lights": [[3.4, 2.4, 0, [1.0, .84, .6], 1.0, 6.0], [-3.8, 2.4, -1.2, [.9, 1.0, .94], .7, 5.0], [-.3, 2.4, -1.2, [.9, 1.0, .94], .6, 5.0]],
         "loot": [["stand", "Concession Shelf", "concessions", 3.0, -3.1, [2.2, 1.6, .5]], ["lost", "Lost and Found", "place_lost", -2.62, 2.3, [.5, .5, .5]], ["tools", "Orv's Toolbox", "toolbox", 2.0, 1.9, [.5, .4, .4], 90],
                  ["cooler", "Cooler", "fridge", *local(2352.6, -796.0), [.65, .42, .4], 15, {"out": True, "y": .1}], ["bats", "Bat Bag", "locker_room", *local(*fm(-12.6, -4.6)), [1.0, .4, .5], round(YAW - 45, 1), {"out": True, "y": .08}]],
         "spawns": [["orv", "zombie_shambler", *local(CART[0] - 1.2, CART[1] + .4), round(YAW + 135, 1)], ["stand", "zombie_shambler", *local(2378.4, -777.8), 90], ["shelter", "zombie_shambler", *local(2356.6, -794.0), 200],
                    ["court", "zombie_shambler", *local(2313.0, -755.0), 30], ["swings", "zombie_runner", *local(2337.0, -816.0), 180]],
         "entry": {"plants_file": "res://data/landmarks/collins_park_plants.json", "ground_paint": "res://data/landmarks/collins_park_paint.json", "grass_clear_file": "res://data/landmarks/collins_park_clear.json"}}
# ground that must be level: the whole block, and nothing of the map's own plants or props on the things
LOTS = {"lot_pads": [], "terrain_pads": [[*local(2303.5, -839.5), *local(2466.5, -743.5)]], "terrain_pad_blend_m": 4.0,
        "no_plant_rects": [[*local(2302.2, -840.6), *local(2467.6, -742.0)]]}

# ---- dirt: the skinned infield, the plate, the mound, the coaches' and players' worn ways; bark round the trees by the playground
P, L = [], []
sect = lambda rad, a0, a1, n=22, c=(0, 0): [(c[0] + math.sin(math.radians(a0 + (a1 - a0) * i / n)) * rad, c[1] - math.cos(math.radians(a0 + (a1 - a0) * i / n)) * rad) for i in range(n + 1)]
def paint(mat, pts): P.append({"mat": mat, "poly": [[rd(v) for v in local(*fm(*p))] for p in pts]})
skin = [(1.5, 1.5)] + [(p[0], p[1]) for p in sect(28.5, 47.5, -47.5, 30)] + [(-1.5, 1.5)]
paint("dirt", skin); paint("dirt", sect(4.2, 0, 360, 24)); 
for e in (E45, W45): L.append({"mat": "dirt", "width": 1.7, "line": [list(local(*fm(e[0] * 26, e[1] * 26))), list(local(*fm(e[0] * 58, e[1] * 58)))]})
for a, b, w in (((2378, -787), (2384.6, -786), 2.2), ((2374, -771), (2387, -766), 2.2), ((2362, -797), (2380, -795), 1.4), ((2341, -768), (2320, -762), 1.2), ((2302.5, -838), (2322, -816), 1.3), ((2322, -816), (2324, -814), 1.3)): L.append({"mat": "worn", "width": w, "line": [list(local(*a)), list(local(*b))]})
json.dump({"note": "D-227 made by tools/places/parks/collins_park.py", "materials": {"worn": {"lift_m": .007, "color": [.50, .48, .42], "texture": "dirt", "tile_m": 2.2, "edge_m": .8, "noise_m": 4.0, "breakup": 1.0}, "dirt": {"lift_m": .011, "color": [.58, .53, .46], "texture": "dirt", "tile_m": 3.0, "edge_m": .9, "noise_m": 3.2, "breakup": 1.0}},
           "layers": ["worn", "dirt"], "polys": P, "paths": L}, open("data/landmarks/collins_park_paint.json", "w"))
keep([fm(*p) for p in [(0, 0)] + sect(27.6, 45, -45, 24)]); disc(*HOME, 4.0)
# ---- trees: big ones along the streets and round the play places, none on the field
from shapely.geometry import Point, Polygon
no = [Polygon(p).buffer(1.6) for p in clear] + [Polygon([fm(*p) for p in [(0, 14), (24, 0)] + [(q[0] * 1.05, q[1] * 1.05) for q in arc[::-1]] + [(-24, 0)]])]; trees = []
want = [("tree_cottonwood", 2306.5, -823), ("tree_elm", 2307, -803), ("tree_hackberry", 2306.4, -781), ("tree_ash", 2307, -769), ("tree_honey_locust", 2318, -828), ("tree_maple", 2346, -840 + 4), ("tree_elm", 2389, -834.5), ("tree_maple", 2398, -836.5), ("tree_hackberry", 2324, -745.8), ("tree_elm", 2338, -746.2), ("tree_cottonwood", 2360, -748),
        ("tree_ash", 2374, -749), ("tree_maple", 2389, -747.6), ("tree_bur_oak", 2342.5, -753), ("tree_honey_locust", 2353, -784), ("tree_honey_locust", 2318, -783), ("tree_bare", 2347.4, -778), ("tree_elm", 2314, -816), ("tree_maple", 2344, -794.4), ("tree_spruce", 2461, -831), ("tree_spruce", 2455, -834.6), ("tree_pine", 2463.6, -824), ("tree_elm", 2462, -751), ("tree_ash", 2463.4, -767),
        ("tree_hackberry", 2380, -811), ("tree_cottonwood", 2374, -823), ("tree_bare", 2366, -814), ("tree_lilac", 2311.4, -832.4), ("tree_lilac", 2306.6, -835.4), ("tree_juniper", 2357.4, -774.6), ("tree_bush_round", 2368.4, -773.0)]
for k, x, z in want:
    if not any(q.contains(Point(x, z)) for q in no): trees.append([k, x, z])
    else: print("tree in the way", k, x, z)
for k, n in (("tall_grass", 150), ("wildflowers", 40), ("leaf_litter", 34), ("dead_grass", 26), ("twigs", 16)):
    while n:
        x, z = R.uniform(2304, 2465), R.uniform(-838, -745); near = k != "tall_grass" or min((q.distance(Point(x, z)) for q in no), default=9) < 2.6 or R.random() < .1
        if near and not any(q.buffer(-.9).contains(Point(x, z)) for q in no): trees.append([k, rd(x), rd(z)]); n -= 1
json.dump({"note": "D-227 made by tools/places/parks/collins_park.py: [kind, map x, map z]", "plants": trees}, open("data/landmarks/collins_park_plants.json", "w"))
from shapely import constrained_delaunay_triangles
tris = [[rd(v) for p in t.exterior.coords[:3] for v in p] for q in clear for t in constrained_delaunay_triangles(Polygon(q).buffer(0)).geoms]
json.dump({"note": "D-227 made by tools/places/parks/collins_park.py: no grass here, map metres", "tris": tris}, open("data/landmarks/collins_park_clear.json", "w"))

f = "data/landmarks/places/parks.json"
try: d = json.load(open(f))
except FileNotFoundError: d = {"note": "D-227 town parks, made by tools/places/parks/*.py", "places": {}}
place["entry"].update(LOTS); d["places"]["collins_park"] = place; json.dump(d, open(f, "w"), ensure_ascii=False, indent=None, separators=(", ", ": "))
# ---- one line each on the map
e = {"note": "D-224 place: Collins Park. Built by tools/landmarks/places/build_places.tscn, entered by tools/places/parks/collins_park.py; do not edit here.", "name": "Collins Park", "lat": round(LAT - AT[1] / 110540.0, 7), "lon": round(LON + AT[0] / S, 7), "rotation_deg": 0,
     "scene": "res://world/landmarks/places/collins_park.scn", "replaces_osm_ways": [], "exclusions": [[-3, 0, 5], [3, 0, 5]], "terrain_y": Y, **place["entry"], "plants_free": True}
def enter(path, key, row, indent, end):
    s = open(path).read(); line = '%s"%s": %s' % (indent, key, json.dumps(row, ensure_ascii=False))
    if re.search(r'^%s"%s": \{' % (indent, key), s, re.M): s = re.sub(r'^%s"%s": \{.*?\}(?=,?$)' % (indent, key), lambda m: line, s, count=1, flags=re.M)
    else: i = s.rstrip().rfind(end); s = s[:i] + ",\n" + line + s[i:]
    json.loads(s); open(path, "w").write(s)
enter("data/map/landmarks.json", "collins_park", e, "\t", "\n}")
enter("data/map/places.json", "collins_park", {"name": "Collins Park", "size": "minor", "landmark": "collins_park", "radius_m": 92, "d224": True}, "\t\t", "\n\t}")
print("collins park: %d pieces outside, %d plants, %d bare triangles" % (len(out), len(trees), len(tris)))
