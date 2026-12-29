#!/usr/bin/env python3
"""regional_plan.py - D-226 writes data/landmarks/places/regional.json: Kearney Regional Medical Center (run from the project root, then build_places -- --only=regional).
Local frame: x east, z south, metres, origin = map (-760, 40); outline after OSM ways 261415372 and 1056769912, squared to half metres. The part in RECTS can be walked (two storeys and
the roof), the rest of the real outline are closed wings of facade.gd. Rooms are rectangles; the partitions between them follow from the rooms and DOORS, so moving a line moves the wall.
What stands in the rooms: regional_rooms.py; signs, cars, outside: regional_outside.py. Format of the result: head of tools/landmarks/places/place_shell.gd and place_building.gd."""
import json, sys
sys.path.insert(0, "tools/places")
OUT = "data/landmarks/places/regional.json"
T, PT = .3, .16
RECTS = [[-20, -30.5, 21, -10, 2], [-20, -10, -8, 4, 2], [4, -10, 21, 4, 2], [-20, 4, 21, 25, 2], [21, 17, 43, 52, 2], [43, 29, 72, 52, 1]]
W, S = "white", "s"
# name: [storey, x0, z0, x1, z1, look, {options}]
ROOMS = {
    "desk_strip": [0, 4, -13, 21, -10, "kr_hall", {}], "lobby": [0, 4, -10, 21, 4, "kr_hall", {"top": 6.4}], "cor_n": [0, -20, -13, 4, -10, "kr_corridor", {}], "cor_w": [0, -11, -10, -8, 4, "kr_corridor", {}],
    "cor_s": [0, -20, 4, 4, 7, "kr_corridor", {}], "cor_s2": [0, 4, 4, 21, 7, "kr_corridor", {}], "link": [0, 4, 7, 6.6, 20, "kr_corridor", {}], "cor_e": [0, 6.6, 17, 43, 20, "kr_corridor", {}], "cor_img": [0, -20, -22.5, 21, -20, "kr_corridor", {}], "link_n": [0, 4, -20, 6.6, -13, "kr_corridor", {}],
    "reading": [0, -20, -20, -13, -13, "kr_office", {}], "xray": [0, -13, -20, -5, -13, "kr_imaging", {}], "registration": [0, -5, -20, 4, -13, "kr_office", {}], "gift": [0, 6.6, -20, 14.5, -13, "kr_shop", {}], "wc_m": [0, 14.5, -20, 21, -16.5, "kr_wc", {}], "wc_w": [0, 14.5, -16.5, 21, -13, "kr_wc", {}],
    "mri": [0, -20, -30.5, -11, -22.5, "kr_imaging", {}], "control": [0, -11, -30.5, -6.5, -22.5, "kr_dark", {}], "ct": [0, -6.5, -30.5, 3, -22.5, "kr_imaging", {}], "pt": [0, 3, -30.5, 12.5, -22.5, "kr_gym", {}], "infusion": [0, 12.5, -30.5, 21, -22.5, "kr_room", {}],
    "lab": [0, -20, -10, -11, -2, "kr_lab", {}], "vault": [0, -20, -2, -15.5, 4, "kr_lab", {}], "pharmacy": [0, -15.5, -2, -11, 4, "kr_lab", {}],
    "laundry": [0, -20, 7, -11, 15, "kr_service", {}], "plant": [0, -20, 15, -11, 25, "kr_plant", {}], "morgue": [0, -11, 7, -3, 15, "kr_tile", {}], "storage": [0, -11, 15, -3, 25, "kr_service", {}], "kitchen": [0, -3, 7, 4, 16, "kitchen", {}], "stair_a": [0, -3, 16, 4, 25, "kr_stair", {}],
    "cafeteria": [0, 6.6, 7, 21, 17, "kr_cafe", {}], "chapel": [0, 6.6, 20, 14, 25, "kr_chapel", {}], "security": [0, 14, 20, 21, 25, "kr_office", {}],
    "cor_ed": [0, 30.5, 20, 33.5, 52, "kr_corridor", {}], "trauma": [0, 21, 20, 30.5, 31, "kr_or", {}], "resus": [0, 21, 31, 30.5, 38.5, "kr_or", {}], "medroom": [0, 21, 38.5, 30.5, 44, "kr_lab", {}], "stair_b": [0, 21, 44, 30.5, 52, "kr_stair", {}],
    "exams": [0, 33.5, 20, 43, 43, "kr_ed", {}], "lounge": [0, 33.5, 43, 43, 52, "kr_staff", {}],
    "waiting": [0, 43, 29, 60, 40, "kr_ed", {}], "triage": [0, 60, 29, 66, 34.5, "kr_ed", {}], "family": [0, 66, 29, 72, 34.5, "kr_quiet", {}], "ems": [0, 60, 34.5, 72, 40, "kr_office", {}], "cor_e2": [0, 43, 40, 72, 43, "kr_corridor", {}],
    "isolation": [0, 43, 43, 50, 52, "kr_tile", {}], "vestibule": [0, 50, 43, 60, 52, "kr_tile", {}], "supply": [0, 60, 43, 66, 52, "kr_service", {}], "wc_ed": [0, 66, 43, 72, 52, "kr_wc", {}],
    # upstairs
    "gal_n": [1, -20, -13, 4, -10, "kr_corridor", {}], "gal_n2": [1, 4, -13, 21, -10, "kr_corridor", {}], "sur_w": [1, -11, -10, -8, 4, "kr_corridor", {}], "gal_s": [1, -20, 4, 4, 7, "kr_corridor", {}], "gal_s2": [1, 4, 4, 21, 7, "kr_corridor", {}], "link_u": [1, 4, 7, 6.6, 20, "kr_corridor", {}], "cor_u": [1, 6.6, 17, 21, 20, "kr_corridor", {}],
    "ward_c": [1, -20, -22.5, 21, -20, "kr_corridor", {}], "station": [1, -2, -20, 8, -13, "kr_station", {}], "meds": [1, -9, -20, -2, -13, "kr_lab", {}], "doctors": [1, -20, -20, -9, -13, "kr_staff", {}], "families": [1, 8, -20, 15, -13, "kr_quiet", {}], "dictation": [1, 15, -20, 21, -13, "kr_office", {}],
    "or1": [1, -20, -10, -11, -3, "kr_or", {}], "or2": [1, -20, -3, -11, 4, "kr_or", {}], "or3": [1, -20, 7, -11, 15.5, "kr_or", {}], "or4": [1, -20, 15.5, -11, 25, "kr_or", {}], "sterile": [1, -11, 7, -3, 12, "kr_tile", {}], "recovery": [1, -11, 12, -3, 25, "kr_ed", {}], "cath": [1, -3, 7, 4, 16, "kr_or", {}], "stair_a1": [1, -3, 16, 4, 25, "kr_stair", {}],
    "nursery": [1, 6.6, 7, 13, 12, "kr_kids", {}], "birth1": [1, 13, 7, 21, 12, "kr_birth", {}], "birth2": [1, 13, 12, 21, 17, "kr_birth", {}], "mat_desk": [1, 6.6, 12, 13, 17, "kr_birth", {}], "parents": [1, 6.6, 20, 14, 25, "kr_quiet", {}], "nicu": [1, 14, 20, 21, 25, "kr_kids", {}],
    "airlock": [1, 21, 17, 43, 20, "kr_sealed", {}], "ward9": [1, 21, 20, 43, 44, "kr_sealed", {}], "stair_b1": [1, 21, 44, 30.5, 52, "kr_stair", {}], "marsh": [1, 30.5, 44, 37, 52, "kr_office", {}], "store9": [1, 37, 44, 43, 52, "kr_service", {}],
}
BED = 41 / 6
for i in range(6):   # the ward: six rooms along the north side, each with its bathroom in the corner by the corridor
    x0, x1 = -20 + i * BED, -20 + (i + 1) * BED
    look = ["kr_room", "kr_room_b", "kr_room", "kr_room_c", "kr_room_b", "kr_room_c"][i]
    ROOMS["bed%d" % (i + 1)] = [1, x0, -30.5, x1, -25.1, look, {}]
    ROOMS["in%d" % (i + 1)] = [1, x0 + 2.6, -25.1, x1, -22.5, look, {}]        # the way in beside the bathroom
    ROOMS["bath%d" % (i + 1)] = [1, x0, -25.1, x0 + 2.6, -22.5, "kr_wc", {}]
# two rooms of one space: no wall between them
OPEN = [("desk_strip", "lobby"), ("desk_strip", "cor_n"), ("cor_n", "cor_w"), ("cor_w", "cor_s"), ("cor_s", "cor_s2"), ("cor_s2", "lobby"), ("cor_s2", "link"), ("link", "cor_e"), ("link_n", "cor_img"), ("cor_e", "cor_ed"),
        ("gal_n", "sur_w"), ("sur_w", "gal_s"), ("gal_n", "gal_n2"), ("gal_s", "gal_s2"), ("gal_s2", "link_u"), ("link_u", "cor_u"), ("station", "ward_c"), ("station", "gal_n"), ("station", "gal_n2"), ("mat_desk", "cor_u"), ("cor_ed", "cor_e2")]
OPEN += [("bed%d" % i, "in%d" % i) for i in range(1, 7)]
D = [.60, .43, .26]          # maple doors
ST = [.42, .47, .47]         # steel, painted
# storey, axis, at, middle, width, kind, options
DOORS = [
    (0, "x", -13, 5.3, 2.6, "arch", {"y1": 2.6}), (0, "x", -13, -16.5, 1.5, "swing", {"way": -1, "color": D}), (0, "x", -13, -9, 1.5, "swing", {"way": -1, "color": ST}), (0, "x", -13, -.5, 5.6, "hatch", {"y0": 1.0, "y1": 2.3}), (0, "x", -13, -4.0, 1.0, "swing", {"way": -1, "color": D, "left": False}),
    (0, "x", -13, 10.5, 4.6, "arch", {"y1": 2.6}), (0, "x", -13, 18.0, 1.1, "swing", {"way": -1, "color": D}), (0, "x", -20, 17.2, 1.1, "swing", {"way": 1, "color": D}), (0, "z", 4, -16.5, 1.5, "swing", {"way": -1, "color": D}),
    (0, "x", -22.5, -13.0, 1.6, "swing", {"way": -1, "color": ST}), (0, "x", -22.5, -8.8, 1.5, "swing", {"way": -1, "color": ST}), (0, "x", -22.5, -.6, 1.6, "swing", {"way": -1, "color": ST}), (0, "x", -22.5, 7.6, 2.6, "open", {"y1": 2.5}), (0, "x", -22.5, 16.4, 1.6, "swing", {"way": -1, "color": D}),
    (0, "z", -11, -26.6, 2.6, "glass", {"y0": 1.0, "y1": 2.2}), (0, "z", -6.5, -26.6, 2.6, "glass", {"y0": 1.0, "y1": 2.2}), (0, "x", -20, -9.6, 1.5, "swing", {"way": 1, "color": ST}),
    (0, "z", -11, -6, 1.6, "swing", {"way": -1, "color": ST}), (0, "z", -11, 1.0, 1.5, "swing", {"way": -1, "color": ST}), (0, "z", -15.5, -.4, 1.0, "none", {"y1": 2.18}), (0, "z", -15.5, 2.2, 2.6, "cage", {"y0": .1, "y1": 2.7}), (0, "z", -11, -.9, 1.3, "hatch", {"y0": 1.05, "y1": 2.1}),
    (0, "x", 7, -17.2, 1.6, "swing", {"way": 1, "color": ST}), (0, "x", 7, -6.6, 1.6, "swing", {"way": 1, "color": ST, "window": False}), (0, "x", 7, 1.8, 1.5, "swing", {"way": 1, "color": ST}), (0, "x", 7, 13.6, 7.6, "arch", {"y1": 2.6}),
    (0, "x", 15, -15.5, 1.6, "swing", {"way": 1, "color": ST}), (0, "x", 15, -5.0, 1.6, "swing", {"way": 1, "color": ST}), (0, "z", -11, 20.4, 1.6, "swing", {"way": 1, "color": ST}), (0, "z", 4, 12.2, 1.5, "swing", {"way": -1, "color": ST}), (0, "z", 4, 18.4, 1.5, "swing", {"way": 1, "color": ST}),
    (0, "z", 6.6, 11.6, 3.6, "hatch", {"y0": 1.0, "y1": 2.3}), (0, "z", 6.6, 15.4, 1.6, "open", {}), (0, "x", 20, 10.2, 1.8, "swing", {"way": 1, "color": D}), (0, "x", 20, 16.0, 1.5, "swing", {"way": 1, "color": ST}),
    (0, "z", 30.5, 25.6, 2.6, "arch", {"y1": 2.5}), (0, "z", 30.5, 34.6, 2.4, "arch", {"y1": 2.5}), (0, "x", 31, 25.8, 3.0, "glass", {"y0": 1.0, "y1": 2.2}), (0, "z", 30.5, 42.4, 1.5, "swing", {"way": -1, "color": ST}), (0, "z", 30.5, 46.2, 1.5, "swing", {"way": -1, "color": ST}),
    (0, "z", 33.5, 23.0, 3.4, "arch", {"y1": 2.6}), (0, "z", 33.5, 38.6, 3.4, "arch", {"y1": 2.6}), (0, "z", 33.5, 49.0, 1.5, "swing", {"way": 1, "color": D}), (0, "z", 43, 41.5, 2.2, "open", {"y1": 2.5}),
    (0, "x", 40, 46.0, 2.2, "swing", {"way": 1, "color": ST}), (0, "x", 40, 54.2, 6.0, "hatch", {"y0": 1.0, "y1": 2.3}), (0, "z", 60, 31.0, 1.5, "swing", {"way": 1, "color": D}), (0, "z", 66, 31.4, 1.5, "swing", {"way": 1, "color": D}), (0, "x", 40, 63.2, 1.5, "swing", {"way": -1, "color": D}), (0, "x", 34.5, 64.4, 1.5, "swing", {"way": 1, "color": D}),
    (0, "x", 43, 46.4, 1.6, "swing", {"way": 1, "color": ST}), (0, "x", 43, 55.0, 3.4, "arch", {"y1": 2.6}), (0, "x", 43, 62.6, 1.5, "swing", {"way": 1, "color": ST}), (0, "x", 43, 69.2, 1.5, "swing", {"way": 1, "color": D}),
    # upstairs
    (1, "x", -20, -5.6, 1.5, "swing", {"way": 1, "color": ST}), (1, "x", -20, -14.6, 1.5, "swing", {"way": 1, "color": D}), (1, "x", -13, -12, 1.5, "swing", {"way": -1, "color": D}), (1, "x", -13, 11.2, 2.4, "arch", {"y1": 2.5}), (1, "x", -20, 11.4, 1.5, "swing", {"way": 1, "color": D}), (1, "x", -13, 17.6, 1.5, "swing", {"way": -1, "color": D}),
    (1, "z", -11, -6.6, 1.8, "swing", {"way": -1, "color": ST}), (1, "z", -11, .6, 1.8, "swing", {"way": -1, "color": ST}), (1, "x", 7, -7.0, 1.8, "swing", {"way": 1, "color": ST}), (1, "z", -11, 10.0, 1.8, "swing", {"way": -1, "color": ST}), (1, "x", 12, -5.0, 1.6, "swing", {"way": 1, "color": ST}),
    (1, "z", -11, 20.0, 1.8, "swing", {"way": -1, "color": ST}), (1, "z", 4, 11.6, 1.8, "swing", {"way": -1, "color": ST}), (1, "z", 4, 18.4, 1.5, "swing", {"way": 1, "color": ST}), (1, "z", -3, 9.4, 1.5, "swing", {"way": 1, "color": ST}),
    (1, "x", 7, 9.8, 4.6, "glass", {"y0": .9, "y1": 2.4}), (1, "x", 12, 8.2, 1.5, "swing", {"way": -1, "color": D}), (1, "z", 13, 13.2, 1.5, "swing", {"way": 1, "color": D}), (1, "x", 7, 19.4, 1.5, "swing", {"way": 1, "color": D}),
    (1, "x", 20, 9.6, 1.5, "swing", {"way": 1, "color": D}), (1, "x", 20, 17.4, 1.5, "swing", {"way": 1, "color": D}), (1, "z", 6.6, 14.4, 3.6, "open", {"y1": 2.6}),
    (1, "z", 21, 18.5, 1.9, "none", {"y1": 2.3}), (1, "x", 20, 32.0, 3.4, "arch", {"y1": 2.6}), (1, "x", 44, 26.6, 1.6, "swing", {"way": 1, "color": ST}), (1, "x", 44, 33.8, 1.5, "swing", {"way": 1, "color": D}), (1, "x", 44, 40.0, 1.5, "swing", {"way": 1, "color": ST}),
]
DOORS.append((1, "z", -20 + 2 * BED, -29.0, 1.2, "none", {"y1": 1.9}))   # room 3 is barred: somebody came through the wall of room 2
for i in range(6):
    x0 = -20 + i * BED
    DOORS.append((1, "z", x0 + 2.6, -23.8, .95, "swing", {"way": -1, "color": D}))
    DOORS.append((1, "x", -22.5, x0 + 4.9, 1.5, "swing", {"way": -1, "color": D, "left": False}))
# walls that belong to no pair of rooms: the tall hall's inner sides, the ward's bathrooms, the drapes of the vault
EXTRA = [["x", -10, 4, 21, [[12.5, 15.2, "arch", {"y1": 2.9}], [12.5, 16.2, "arch", {"y0": 3.48, "y1": 6.1}]], {"top": 6.4, "quiet": True}], ["x", 4, 4, 21, [[12.5, 15.2, "arch", {"y1": 2.9}], [12.5, 16.2, "arch", {"y0": 3.48, "y1": 6.1}]], {"top": 6.4, "quiet": True}],
         ["x", -10, 4, 21, [[12.5, 16.2, "arch", {"y0": 0, "y1": 2.5}]], {"lv": 1}], ["x", 4, 4, 21, [[12.5, 16.2, "arch", {"y0": 0, "y1": 2.5}]], {"lv": 1}]]
G = lambda a, b, y0=.95, y1=2.75, **k: [a, b, y0, y1, "glass", {"transom": 0, "bay": 1.3, **k}]
U = lambda a, b, y0=4.4, y1=6.15, **k: G(a, b, y0, y1, **k)
OPENINGS = [
    ["z", 21, [G(-29.6, -23.6, .7, 2.8), [-22.2, -20.4, .12, 2.35, "steel"], [-19.2, -17.4, 2.0, 2.75, "dark"], [-15.8, -14.0, 2.0, 2.75, "dark"], G(-12.6, -10.3, .4, 2.95, bay=1.5), [-9.4, -6.2, .12, 2.95, "door"], G(-5.6, 3.5, .3, 3.0, bay=1.5, broken=[2]), [4.6, 6.4, .12, 2.6, "door"], G(7.7, 16.3, .5, 2.8, bay=1.45, boards=[1, 2], broken=[4]),
                 U(-29.4, -25.0), U(-19.0, -14.2), U(-12.6, -10.4, 3.9, 6.2), U(-9.4, 3.5, 3.85, 6.25, bay=1.5, broken=[5]), U(4.5, 6.5), U(7.9, 11.1), U(12.9, 16.1, broken=[1])]],
    ["x", -30.5, [[-18.6, -14.2, 1.0, 2.7, "dark"], [-5.4, -2.0, 1.0, 2.7, "dark"]] + [U(-20 + i * BED + 1.3, -20 + i * BED + 5.5, 4.55, 6.2, **({"broken": [1]} if i == 3 else {})) for i in range(6)]],
    ["x", 17, [G(22.0, 26.0, .5, 2.85), G(27.0, 31.0, .5, 2.85, broken=[1]), G(33.0, 37.0, .5, 2.85), G(38.0, 42.0, .5, 2.85), U(22.0, 26.0, boards=[0, 1, 2]), U(27.0, 31.0, boards=[0, 1, 2]), U(33.0, 37.0, boards=[0, 1, 2]), U(38.0, 42.0, boards=[0, 1, 2])]],
    ["z", 43, [G(20.8, 24.2), G(25.0, 28.4), U(21.0, 26.0, boards=[0, 1, 3]), U(27.6, 32.6, boards=[0, 1, 2, 3]), U(34.2, 39.2, boards=[1, 2]), U(45.4, 50.6)]],
    ["x", 29, [G(44.0, 47.6, .4, 2.85), [48.4, 51.6, .12, 2.85, "door"], G(52.4, 59.4, .4, 2.85, bay=1.4, broken=[1, 3]), G(61.0, 65.0), G(67.2, 71.0)]],
    ["z", 72, [G(30.2, 33.6), G(35.4, 39.2), [40.6, 42.4, .12, 2.35, "steel"], [45.4, 47.4, 2.0, 2.75, "dark"]]],
    ["x", 52, [[22.0, 23.6, .12, 2.35, "steel"], G(31.0, 33.0), G(35.0, 41.4), G(44.4, 48.6, boards=[0, 1, 2]), [53.2, 56.8, .12, 2.95, "door"], U(24.4, 28.4), U(31.6, 36.0), U(38.0, 42.0)]],
    ["z", -8, [G(-9.2, 3.2, .35, 3.0, bay=1.55), U(-9.2, 3.2, 4.1, 6.2, bay=1.55, broken=[4])]],
    ["z", 4, [G(-9.4, -5.0, .35, 3.0, bay=1.5), [-4.3, -1.7, .12, 2.75, "door"], G(-1.0, 3.4, .35, 3.0, bay=1.5), U(-9.4, 3.4, 3.9, 6.25, bay=1.5)]],
    ["x", -10, [G(-7.4, 3.4, .35, 3.0, bay=1.55, broken=[3]), U(-7.4, 3.4, 4.1, 6.2, bay=1.55)]],
    ["x", 4, [G(-7.4, 3.4, .35, 3.0, bay=1.55), U(-7.4, 3.4, 4.1, 6.2, bay=1.55, broken=[2])]],
]


def on_outline(lv, axis, at, s):
    """Is there an outer wall of this storey at this spot?"""
    i = 1 if axis == "x" else 0; j = 1 - i
    f = lambda a: any(q[i] < a < q[i + 2] and q[j] < s < q[j + 2] and q[4] > lv for q in RECTS)
    return f(at - .05) != f(at + .05)


def parts():
    lines = {}
    def cover(lv, axis, at, a, b): lines.setdefault((lv, axis, round(at, 3)), []).append((a, b))
    for r in ROOMS.values():
        lv, x0, z0, x1, z1 = r[:5]
        cover(lv, "x", z0, x0, x1); cover(lv, "x", z1, x0, x1); cover(lv, "z", x0, z0, z1); cover(lv, "z", x1, z0, z1)
    gaps = {}
    for a, b in OPEN:
        p, q = ROOMS[a], ROOMS[b]
        for axis, i in (("x", 2), ("z", 1)):
            j = 3 - i
            for at in (set((p[i], p[i + 2])) & set((q[i], q[i + 2]))):
                lo, hi = max(p[j], q[j]), min(p[j + 2], q[j + 2])
                if hi - lo > .1 and (p[i] == at) != (q[i] == at): gaps.setdefault((p[0], axis, round(at, 3)), []).append((lo, hi))
    for e in EXTRA:
        gaps.setdefault((e[5].get("lv", 0), e[0], e[1]), []).append((e[2], e[3]))
    out = []; left = list(DOORS)
    for (lv, axis, at), runs in sorted(lines.items()):
        cuts = sorted({v for r in runs + gaps.get((lv, axis, at), []) for v in r} | {v for q in RECTS for v in ((q[0], q[2]) if axis == "x" else (q[1], q[3]))})
        run = None; mine = []
        for a, b in zip(cuts, cuts[1:]):
            if b - a < .01: continue
            m = (a + b) / 2
            solid = any(x < m < y for x, y in runs) and not any(x < m < y for x, y in gaps.get((lv, axis, at), [])) and not on_outline(lv, axis, at, m)
            if solid and run and abs(run[1] - a) < .01: run[1] = b
            elif solid: run = [a, b]; mine.append(run)
            else: run = None
        for a, b in mine:
            holes = [d for d in left if d[0] == lv and d[1] == axis and abs(d[2] - at) < .01 and a < d[3] < b]
            for h in holes: left.remove(h)
            out.append([axis, at, a, b, [[h[3], h[4], h[5], h[6]] for h in sorted(holes, key=lambda h: h[3])], {"lv": lv} if lv else {}])
    for d in left: print("DOOR IN NO WALL", d)
    return out + EXTRA


# what the plate beside a room's door says
TITLES = {"reading": "RADIOLOGY READING", "xray": "X-RAY", "registration": "REGISTRATION", "gift": "GIFT SHOP", "wc_m": "MEN", "wc_w": "WOMEN", "mri": "MRI\nNO METAL. NONE.", "control": "IMAGING CONTROL", "ct": "CT SCAN", "pt": "PHYSICAL THERAPY", "infusion": "INFUSION", "lab": "LABORATORY",
          "pharmacy": "PHARMACY", "laundry": "LAUNDRY", "morgue": "COLD STORAGE", "kitchen": "KITCHEN\nSTAFF ONLY", "stair_a": "STAIR A", "cafeteria": "CAFETERIA", "chapel": "CHAPEL\nALL WELCOME", "security": "SECURITY", "trauma": "TRAUMA 1", "resus": "TRAUMA 2", "medroom": "MEDICATIONS", "stair_b": "STAIR B", "exams": "EXAM 1 - 5", "lounge": "STAFF LOUNGE",
          "waiting": "WAITING", "ems": "AMBULANCE CREWS", "isolation": "ISOLATION", "vestibule": "AMBULANCE HALL", "supply": "SUPPLIES", "wc_ed": "TOILETS", "meds": "MEDICATIONS", "doctors": "PHYSICIANS", "families": "FAMILY LOUNGE", "dictation": "DICTATION", "or1": "THEATRE 1", "or2": "THEATRE 2", "or3": "THEATRE 3", "or4": "THEATRE 4", "sterile": "STERILE PROCESSING",
          "recovery": "RECOVERY", "cath": "HEART CATHETER LAB", "stair_a1": "STAIR A\nROOF", "nursery": "NURSERY", "birth1": "BIRTH ROOM 1", "birth2": "BIRTH ROOM 2", "parents": "PARENTS", "nicu": "INTENSIVE CARE\nNEWBORN", "marsh": "DR. O. MARSH", "store9": "WARD 9 STORE", **{"in%d" % i: "ROOM %d" % i for i in range(1, 7)}}
HALLS = ("lobby", "desk_strip", "ward9", "waiting", "stair", "mat_desk")


def plates():
    out = []
    for name, text in TITLES.items():
        lv, x0, z0, x1, z1 = ROOMS[name][:5]
        for d in DOORS:
            if d[0] != lv or d[5] not in ("swing", "arch", "open"): continue
            i, j = (1, 0) if d[1] == "x" else (0, 1)
            q = (x0, z0, x1, z1)
            if not (abs(d[2] - q[i]) < .01 or abs(d[2] - q[i + 2]) < .01) or not q[j] < d[3] < q[j + 2]: continue
            out_dir = -1 if abs(d[2] - q[i]) < .01 else 1
            at = d[2] + out_dir * .5; hall = [k for k, r in ROOMS.items() if r[0] == lv and r[1 + i] < at < r[3 + i] and r[1 + j] < d[3] < r[3 + j]]
            if not hall or not hall[0].startswith(("cor", "gal", "link", "ward_c", "sur", "sterile", "recovery") + HALLS): continue
            w = max(d[4], 1.5 if d[4] >= 1.0 and d[5] != "arch" else 0) / 2 + .42
            s = d[3] + w if d[3] + w < q[j + 2] - .3 else d[3] - w
            p = [s, d[2] + out_dir * (PT / 2 + .002)] if d[1] == "x" else [d[2] + out_dir * (PT / 2 + .002), s]
            yaw = (180 if out_dir > 0 else 0) if d[1] == "x" else (-90 if out_dir > 0 else 90)   # a piece's back is +z: it hangs on the wall it looks away from
            out.append(["plate", round(p[0], 2), round(p[1], 2), yaw, {**({"lv": lv} if lv else {}), "text": text}]); break
        else: print("no plate for", name)
    way = lambda t, x, z, yaw, lv=0: out.append(["plate", x, z, yaw, {**({"lv": lv} if lv else {}), "text": t, "size": .11, "y": 2.72}])
    way("< EMERGENCY     CAFETERIA >", 5.3, 19.91, 0); way("ISOLATION\nNO VISITORS", 20.91, 18.5, 90, 1); way("SURGERY", -10.91, -3.0, -90, 1); way("LABORATORY     PHARMACY", -10.91, -3.4, -90)
    return out


def main():
    import regional_rooms, regional_outside
    p = {"name": "Kearney Regional Medical Center", "at": [-760.0, 40.0], "rot": 0.0, "w": 154.0, "d": 204.0, "ways": [261415372, 1056769912], "rects": RECTS, "top": 8.5, "ceil": 3.2, "storeys": 2, "roof_y": 7.08, "low_top": 5.0, "low_roof": 4.1, "radius": 130, "map_size": "major",
         "start": [28.0, -7.6], "reach": [[32, 7.98, 38], [-14, 7.08, 2], [32, 3.6, 34], [3.2, .12, -3]], "tall": ["a"], "chunks": [[4, -13, 21, 7, "a"], [-20, -30.5, 21, -13, "n"], [-20, -13, 21, 25, "w"], [21, 17, 43, 52, "b"], [43, 29, 72, 52, "c"]],
         "wells": [[4, -10, 21, 4], [-2.95, 18.8, -.92, 23.0], [23.0, 45.8, 24.98, 50.0]], "roof_wells": [[-.4, 17.4, 1.6, 21.6]],
         "frame": [.20, .19, .18], "curtain": [.62, .66, .62], "steel_door": [.36, .40, .40], "coping": [.30, .29, .28], "roof": ["asphalt", [.46, .45, .43]]}
    p.update(regional_outside.skin())
    p["openings"] = OPENINGS; p["parts"] = parts()
    p["rooms"] = [[*r[1:5], r[5], {**({"lv": 1} if r[0] else {}), **r[6]}] for r in ROOMS.values()]
    p.update(regional_outside.outside()); p.update(regional_rooms.furnish(ROOMS, on_outline)); p["lights"] += regional_outside.lamps()
    p["in"] = p["in"] + plates()
    p["foot"] = [q[:4] for q in RECTS] + [q[:4] for t in p["out"] if t[0] == "wing" for q in t[4]["rects"]] + [[-8, -10, 4, 4]]
    f = lambda v: json.dumps(v, ensure_ascii=False)
    rows = []
    for k, v in p.items():
        if isinstance(v, list) and v and isinstance(v[0], (list, dict)): rows.append("\t\t\t%s: [\n%s\n\t\t\t]" % (f(k), ",\n".join("\t\t\t\t" + f(e) for e in v)))
        else: rows.append("\t\t\t%s: %s" % (f(k), f(v)))
    open(OUT, "w").write('{\n\t"note": "Written by tools/places/regional_plan.py (D-226): change it there.",\n\t"places": {\n\t\t"regional": {\n%s\n\t\t}\n\t}\n}\n' % ",\n".join(rows))
    json.load(open(OUT)); print("regional: %d rooms, %d walls, %d pieces inside, %d outside, %d loot, %d enemies" % (len(p["rooms"]), len(p["parts"]), len(p["in"]), len(p["out"]), len(p["loot"]), len(p["spawns"])))


if __name__ == "__main__": main()
