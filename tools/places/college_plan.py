#!/usr/bin/env python3
"""college_plan.py - D-227 writes data/landmarks/places/college.json: Central Community College, Kearney Center (run from the project root, then build_places -- --only=college,college_shops).
Two places that touch, after OSM way 1023709520. "college" = the front wings, turned 44 degrees to the streets (x south-east, z south-west, origin map (-1590, -428.4)): the held wing.
"college_shops" = the long wing to the north with its two shop arms, square to the map (origin map (-1570, -498.4)): the lost wing. Between them the elbow, a three-cornered yard under glass.
Rooms: rectangles, walls follow (room_kit.py). What stands in them: college_held.py, college_lost.py; fronts, lots, yard, trees and lawns: college_outside.py. Words: data/lore/college.json."""
import json, sys
sys.path.insert(0, "tools/places")
from room_kit import House, write
import college_outside as outside
OUT = "data/landmarks/places/college.json"
NOTE = "Written by tools/places/college_plan.py (D-227): change it there."
OAK, BLUE, STEEL = [.56, .42, .27], [.17, .27, .38], [.36, .38, .39]
S = lambda way, c=OAK, **k: {"way": way, "color": c, "window": True, **k}
G = lambda a, b, y0=.95, y1=2.75, **k: [a, b, y0, y1, "glass", {"transom": 0, "bay": 1.4, **k}]
U = lambda a, b, y0=3.95, y1=6.2, **k: G(a, b, y0, y1, **k)
DOOR = lambda a, b, y1=2.6: [a, b, .12, y1, "door"]
LEAF = lambda a, b: [a, b, .12, 2.4, "steel"]
DARK = lambda a, b, y0=1.7, y1=2.7, **k: [a, b, y0, y1, "dark", k]

# --- the held wing ---------------------------------------------------------------------------------------------------
HELD = [[-23.5, -24.5, -1, -3.5, 2], [-1, -24.5, 9, -3.5, 1], [-3.5, -3.5, 9, 30.5, 1], [9, -13.5, 44, 13, 1], [-3.5, 30.5, 61, 56.5, 1]]
ROOMS = {
    "commons": [0, -23.5, -24.5, -1, -3.5, "cc_commons", {"top": 6.4}], "kitchen": [0, -1, -24.5, 9, -15, "kitchen", {}], "showers": [0, 4, -15, 9, -6.5, "cc_wc", {}], "wc": [0, -1, -15, 4, -6.5, "cc_wc", {}], "hall_e": [0, -1, -6.5, 9, -3.5, "cc_hall", {}],
    "library": [0, -3.5, -3.5, 6, 13, "cc_library", {}], "radio": [0, -3.5, 13, 6, 21.5, "cc_studio", {}], "clinic": [0, -3.5, 21.5, 6, 30.5, "cc_lab", {}], "cor_b": [0, 6, -3.5, 9, 30.5, "cc_hall", {}],
    "cor_c": [0, 9, -1.5, 44, 1.5, "cc_hall", {}], "bunks_a": [0, 9, -13.5, 18, -1.5, "cc_class_b", {}], "bunks_b": [0, 18, -13.5, 27, -1.5, "cc_class", {}], "maker": [0, 27, -13.5, 36, -1.5, "cc_shop", {}], "store": [0, 36, -13.5, 44, -1.5, "cc_shop", {}],
    "class_bio": [0, 9, 1.5, 19, 13, "cc_lab", {}], "class_103": [0, 19, 1.5, 31, 13, "cc_class", {}], "kids": [0, 31, 1.5, 44, 13, "cc_class_b", {}],
    "link": [0, 6, 30.5, 9, 42, "cc_hall", {}], "cor_a": [0, -3.5, 42, 61, 45, "cc_hall", {}], "dean": [0, -3.5, 30.5, 6, 42, "cc_office", {}], "records": [0, 9, 30.5, 19, 42, "cc_office", {}], "math": [0, 19, 30.5, 31, 42, "cc_class", {}],
    "wc_a": [0, 31, 30.5, 37, 42, "cc_wc", {}], "art": [0, 37, 30.5, 49, 42, "cc_class_b", {}], "storm": [0, 49, 30.5, 61, 42, "cc_class", {}],
    "community": [0, -3.5, 45, 16, 56.5, "cc_community", {}], "class_a": [0, 16, 45, 28, 56.5, "cc_class_b", {}], "class_b": [0, 28, 45, 40, 56.5, "cc_class", {}], "testing": [0, 40, 45, 50, 56.5, "cc_office", {}], "faculty": [0, 50, 45, 61, 56.5, "cc_office", {}],
}
OPEN = [("hall_e", "cor_b"), ("cor_b", "cor_c"), ("cor_b", "link"), ("link", "cor_a")]
DOORS = [
    (0, "z", -1, -20.5, 4.4, "hatch", {"y0": 1.0, "y1": 2.4}), (0, "z", -1, -16.4, 1.5, "swing", S(1, STEEL)), (0, "z", -1, -5.0, 2.4, "arch", {"y1": 2.6}), (0, "x", -6.5, 1.4, 1.5, "swing", S(-1, BLUE)), (0, "x", -6.5, 6.4, 1.5, "swing", S(-1, BLUE)),
    (0, "z", 6, 4.6, 3.6, "glass", {"y0": .5, "y1": 2.3}), (0, "z", 6, 9.4, 1.6, "swing", S(-1)), (0, "z", 6, 15.4, 1.5, "swing", S(-1)), (0, "z", 6, 18.8, 2.4, "glass", {"y0": 1.0, "y1": 2.2}), (0, "z", 6, 25.8, 1.6, "swing", S(-1)),
    (0, "x", -1.5, 15.6, 1.6, "swing", S(-1)), (0, "x", -1.5, 20.4, 1.6, "swing", S(-1)), (0, "x", -1.5, 29.0, 2.0, "arch", {"y1": 2.5}), (0, "x", -1.5, 33.4, 2.6, "hatch", {"y0": 1.0, "y1": 2.3}), (0, "x", -1.5, 40.8, 1.6, "swing", S(-1, STEEL)), (0, "z", 36, -8.4, 1.5, "none", {"y1": 2.3}),
    (0, "x", 1.5, 16.8, 1.6, "swing", S(1)), (0, "x", 1.5, 28.6, 1.6, "swing", S(1)), (0, "x", 1.5, 33.6, 1.6, "swing", S(1)), (0, "x", 1.5, 23.6, 4.2, "glass", {"y0": 1.0, "y1": 2.3}),
    (0, "x", 42, 3.6, 1.5, "swing", S(-1)), (0, "x", 42, 11.2, 1.5, "swing", S(-1)), (0, "x", 42, 21.4, 1.6, "swing", S(-1)), (0, "x", 42, 34.0, 1.5, "swing", S(-1, BLUE)), (0, "x", 42, 39.4, 1.6, "swing", S(-1)), (0, "x", 42, 51.4, 1.6, "swing", S(-1)),
    (0, "x", 45, 6.2, 4.0, "arch", {"y1": 2.6}), (0, "x", 45, 18.4, 1.6, "swing", S(1)), (0, "x", 45, 30.4, 1.6, "swing", S(1)), (0, "x", 45, 42.4, 1.5, "swing", S(1)), (0, "x", 45, 52.4, 1.5, "swing", S(1)),
]
EXTRA = []
OPENINGS = [
    ["z", -23.5, [G(-23.6, -17.4, .35, 3.1, bay=1.55), DOOR(-15.8, -12.2, 3.0), G(-10.8, -4.6, .35, 3.1, bay=1.55, broken=[2]), U(-23.6, -4.6, bay=1.55, broken=[8])]],
    ["x", -3.5, [G(-22.4, -5.2, .35, 3.1, bay=1.55, broken=[4], boards=[4]), U(-22.4, -5.2, bay=1.55)]],
    ["x", -24.5, [G(-21.0, -10.6, .95, 2.9, bay=1.5), [-7.6, -4.4, .12, 2.75, "arch"], U(-22.4, -3.0, 4.95, 6.2, bay=1.55, broken=[3, 9]), DARK(6.4, 8.4)]],
    ["z", 9, [DARK(-22.4, -16.6, 1.3, 2.6), G(14.4, 20.4, .4, 2.95), DOOR(21.4, 23.4), G(24.4, 29.6, .4, 2.95, broken=[1], boards=[1])]],
    ["x", -13.5, [G(10.4, 16.6), G(19.4, 25.6), G(28.4, 34.6, broken=[2], boards=[2]), DARK(37.6, 42.4)]],
    ["z", 44, [DARK(-11, -4), G(-1.1, 1.1, .5, 2.9, boards=[0, 1]), G(4.0, 11.4)]],
    ["x", 13, [G(10.4, 17.6), G(20.4, 29.6), G(32.6, 42.6, broken=[3], boards=[3])]],
    ["z", -3.5, [G(-1.6, 11.4, .5, 2.95, bay=1.6), G(14.6, 20.0), G(23.0, 29.0), G(32.4, 40.2), DOOR(42.4, 44.6), G(46.6, 55.0, .4, 2.95, bay=1.5)]],
    ["x", 30.5, [G(10.6, 17.4), G(20.4, 29.6), DARK(32.4, 35.6), G(38.4, 47.6), G(50.4, 59.6, broken=[1, 2, 5])]],
    ["x", 56.5, [G(-2.0, 6.0, .4, 2.95, bay=1.5), G(7.4, 14.6, .4, 2.95, bay=1.5, broken=[1], boards=[1]), G(17.4, 26.6), G(29.4, 38.6, broken=[5]), G(51.4, 59.6)]],
    ["z", 61, [G(32.0, 40.4, broken=[0, 3]), G(42.5, 44.5, .5, 2.9, boards=[0, 1]), G(46.6, 55.0, boards=[2, 3])]],
]
TITLES = {"library": "LIBRARY", "radio": "104 DISTANCE LEARNING", "clinic": "102 HEALTH", "bunks_a": "110", "bunks_b": "112", "maker": "114 MAKER LAB", "store": "116 SUPPLIES", "class_bio": "109 GREENHOUSE LAB", "class_103": "111 GENERAL STUDIES", "kids": "113 CHILD CARE", "dean": "DEAN", "records": "RECORDS",
          "math": "121 MATHEMATICS", "art": "125 ART", "storm": "127", "community": "COMMUNITY ROOM", "class_a": "122", "class_b": "124", "testing": "TESTING CENTER\nSILENCE", "faculty": "FACULTY", "showers": "SHOWERS", "wc": "TOILETS", "wc_a": "TOILETS"}
HALLS = ("cor", "hall", "link", "commons")

# --- the lost wing ---------------------------------------------------------------------------------------------------
LOST = [[-20, -24.5, 1, 36, 1], [1, -24.5, 33, -2.5, 1], [1, 22, 25.5, 34, 1]]
CEIL = 4.6
low = {"top": 3.3}
SROOMS = {
    "cor": [0, -8, -7, -5, 36, "cc_lost_hall", low], "chem": [0, -20, 25, -8, 36, "cc_lost_lab", low], "bio": [0, -20, 14, -8, 25, "cc_lost_lab", low], "nursing": [0, -20, 0, -8, 14, "cc_nursing", low], "sim": [0, -20, -7, -12, 0, "cc_lost_office", low], "wc_s": [0, -12, -7, -8, 0, "cc_wc", low],
    "lecture": [0, -20, -24.5, -5, -7, "cc_lecture", {}], "office": [0, -5, 30, 1, 36, "cc_lost_office", low], "auto_hall": [0, -5, 26, 1, 30, "cc_lost_hall", low], "electrics": [0, -5, 7, 1, 26, "cc_shops", {}], "lockers": [0, -5, 0, 1, 7, "cc_shops", {}], "shop_hall": [0, -5, -7, 1, 0, "cc_lost_hall", low],
    "plant": [0, -5, -16, 1, -7, "cc_shops", {}], "crib": [0, -5, -24.5, 1, -16, "cc_shops", {}], "weld": [0, 1, -24.5, 33, -2.5, "cc_shops", {}], "auto": [0, 1, 22, 25.5, 34, "cc_shops", {}],
}
SOPEN = [("cor", "auto_hall"), ("cor", "shop_hall")]
SDOORS = [
    (0, "z", -8, 33.4, 1.6, "swing", S(-1, STEEL)), (0, "z", -8, 28.6, 2.6, "glass", {"y0": 1.0, "y1": 2.3}), (0, "z", -8, 22.4, 1.6, "swing", S(-1, STEEL)), (0, "z", -8, 11.4, 2.0, "arch", {"y1": 2.5}), (0, "z", -8, 5.0, 4.4, "glass", {"y0": 1.0, "y1": 2.3}), (0, "x", 14, -14.0, 1.5, "none", {"y1": 2.3}),
    (0, "x", 0, -16.4, 1.5, "swing", S(-1, STEEL)), (0, "x", 0, -13.6, 1.6, "glass", {"y0": 1.0, "y1": 2.2}), (0, "z", -8, -2.2, 1.5, "swing", S(-1, BLUE)), (0, "x", -7, -6.5, 1.8, "swing", S(-1, OAK)),
    (0, "z", -5, 33.0, 1.5, "swing", S(1, OAK)), (0, "z", -5, 9.6, 1.8, "swing", S(1, STEEL)), (0, "z", -5, 22.6, 1.8, "swing", S(1, STEEL)), (0, "z", -5, 4.4, 1.6, "swing", S(1, STEEL)), (0, "x", 0, -2.6, 1.6, "swing", S(1, STEEL)),
    (0, "x", -7, -2.2, 1.6, "swing", S(-1, STEEL)), (0, "z", 1, -4.8, 2.4, "arch", {"y1": 2.8}), (0, "z", 1, -20.2, 3.6, "cage", {"y0": 1.0, "y1": 2.6}), (0, "z", 1, -17.2, 1.5, "none", {"y1": 2.3}), (0, "x", -16, -3.4, 1.5, "swing", S(-1, STEEL)),
    (0, "z", 1, 28.0, 2.6, "arch", {"y1": 2.8}),
]
SOPENINGS = [
    ["z", -20, [G(-22.4, -9.4, 3.1, 4.3, bay=1.5), DARK(-5.4, -2.0, 1.2, 2.8), G(1.6, 12.4, 1.0, 3.0, bay=1.5, broken=[2, 6], boards=[2]), G(15.4, 23.6, 1.0, 3.0, bay=1.5, broken=[4]), G(26.4, 34.6, 1.0, 3.0, bay=1.5, broken=[0], boards=[1])]],
    ["x", -24.5, [G(3.0, 31.0, 3.1, 4.3, bay=1.6, broken=[2, 9]), DARK(-3.6, -.6, 1.6, 2.8)]],
    ["x", 36, [[-7.8, -5.2, .12, 2.9, "arch"], G(-18.6, -10.0, 1.0, 2.9, bay=1.5, broken=[1])]],
    ["z", 1, [LEAF(2.4, 4.0), G(8.6, 15.4, 1.1, 3.0, bay=1.5, broken=[1]), G(17.6, 21.2, 1.1, 3.0, bay=1.5), DARK(34.5, 35.6)]],
    ["x", -2.5, [[3.6, 7.8, .12, 3.9, "dock"], [10.6, 14.8, .12, 3.9, "dock"], LEAF(17.6, 19.2), G(21.4, 31.6, 1.2, 3.2, bay=1.5, broken=[3])]],
    ["z", 33, [G(-22.6, -4.4, 3.1, 4.3, bay=1.6, broken=[5])]],
    ["x", 22, [[3.2, 7.6, .12, 3.9, "dock"], [10.2, 14.6, .12, 3.9, "dock"], LEAF(17.4, 19.0), G(20.6, 24.4, 1.2, 3.2, bay=1.5)]],
    ["z", 25.5, [G(23.8, 32.4, 1.2, 3.2, bay=1.5, broken=[2])]],
    ["x", 34, [G(3.0, 23.6, 3.1, 4.3, bay=1.6)]],
]
STITLES = {"chem": "CHEMISTRY", "bio": "BIOLOGY", "nursing": "NURSING LAB", "wc_s": "TOILETS", "lecture": "LECTURE HALL", "office": "SKILLED TRADES\nOFFICE", "electrics": "INDUSTRIAL\nELECTRICITY", "lockers": "LOCKERS", "weld": "WELDING\nEYES AND FEET COVERED", "plant": "PLANT ROOM\nNO STUDENTS", "auto": "DIESEL + AUTO"}


def place(name, at, rot, rects, rooms, h, openings, size, **more):
    p = {"name": name, "at": at, "rot": rot, "w": size[0], "d": size[1], "rects": rects, **more, "openings": openings, "parts": h.parts(), "rooms": [[*r[1:5], r[5], r[6]] for r in rooms.values()]}
    return p


def main():
    look = {"frame": [.17, .17, .18], "steel_door": STEEL, "coping": [.19, .185, .18], "roof": ["asphalt", [.44, .43, .41]], "terrain_y": outside.GROUND}
    a = House(HELD, ROOMS, OPEN, DOORS, EXTRA); b = House(LOST, SROOMS, SOPEN, SDOORS)
    held = place("Central Community College", [-1590.0, -428.4], -44.0, HELD, ROOMS, a, OPENINGS, (134.0, 126.0), ways=[1023709520], top=7.9, ceil=3.2, storeys=2, roof_y=7.08, low_top=5.0, low_roof=4.1, radius=105, map_size="major", tile=9.0, level=outside.LEVEL,
                 start=[-34.0, -14.0], tall=["h"], chunks=[[-23.5, -24.5, -1, -3.5, "h"], [-1, -24.5, 9, 30.5, "b"], [9, -13.5, 44, 13, "c"], [-3.5, 30.5, 28, 56.5, "a"], [28, 30.5, 61, 56.5, "e"]], wells=[[-23.5, -24.5, -1, -3.5]], **look)
    lost = place("Central Community College Shops", [-1570.0, -498.4], 0.0, LOST, SROOMS, b, SOPENINGS, (92.0, 126.0), ways=[], roads=[1392352789], silent=True, bare=[[-116, -94, 50, 58], [-80, 58, 46, 110], [-60, 110, 26, 152]], top=6.1, ceil=CEIL, storeys=1, roof_y=5.4, low_top=6.1, low_roof=5.4,
                 start=[12.0, 8.0], chunks=[[-20, -24.5, 1, 7, "n"], [-20, 7, 1, 57, "s"], [1, -24.5, 33, -2.5, "w"], [1, 22, 25.5, 34, "g"]], **look)
    for p, side in ((held, outside.held()), (lost, outside.lost())): p.update(side)
    out = {}
    try:
        import college_held, college_lost
        for p, m, h in ((held, college_held, a), (lost, college_lost, b)): p.update(m.furnish(h.rooms, h.on_outline))
    except ImportError as e:
        print("no furniture yet:", e)
        for p in (held, lost): p.update({"in": [], "loot": [], "spawns": [], "lights": [], "doors": []})
    held["in"] = held["in"] + a.plates(TITLES, HALLS); lost["in"] = lost["in"] + b.plates(STITLES, ("cor", "shop_hall", "auto_hall"))
    held["lights"] += outside.HELD_LAMPS; lost["lights"] += outside.LOST_LAMPS
    for p in (held, lost): p["foot"] = [q[:4] for q in p["rects"]]
    lost["foot"].append([-19.5, 36, 1.2, 56.5])
    held["entry"] = {"plants_file": "res://data/landmarks/college_plants.json", "plants_free": True, **outside.ground("data/landmarks/college_%s.json")}; print("%d trees and tufts" % outside.plants("data/landmarks/college_plants.json"))
    write(OUT, NOTE, {"college": held, "college_shops": lost})


if __name__ == "__main__": main()
