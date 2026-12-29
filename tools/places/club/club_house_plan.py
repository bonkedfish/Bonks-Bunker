"""club_house_plan.py - D-227 the Kearney Country Club's house: outline, rooms, doors, windows (used by club_plan.py; frame: x east, z south, origin = map (-153, -2394), y 0 = its level ground).
Brick below, clapboard above; an entrance wing to the west, the ballroom to the east, a veranda with a balcony on its roof along the south. Two storeys, a cellar under the middle."""
RECTS = [[-24, -24, 24, -6, 2], [-24, -6, -6, 4, 2]]
# name: [storey, x0, z0, x1, z1, look, {options}]
ROOMS = {
    # entrance wing
    "cloak": [0, -24, -6, -19, 4, "kc_room", {}], "foyer": [0, -19, -6, -11, 4, "kc_foyer", {}], "waiting": [0, -11, -6, -6, 4, "kc_waiting", {}],
    # south of the corridor
    "office": [0, -24, -13.5, -19, -6, "kc_office", {}], "stairhall": [0, -19, -13.5, -11, -6, "kc_foyer", {}], "bar": [0, -11, -13.5, 1, -6, "kc_bar", {}], "dining": [0, 1, -13.5, 10, -6, "kc_dining", {}],
    "cor": [0, -24, -16.5, 7.9, -13.5, "kc_hall", {}], "cor_e": [0, 7.9, -16.5, 10, -13.5, "kc_hall", {}],
    # north of it
    "proshop": [0, -24, -24, -15, -16.5, "kc_shop", {}], "men": [0, -15, -24, -8, -16.5, "kc_locker", {}], "showers": [0, -8, -20, -5, -16.5, "kc_tile", {}], "sauna": [0, -8, -24, -5, -20, "kc_sauna", {}],
    "women": [0, -5, -24, 1, -16.5, "kc_locker_b", {}], "kitchen": [0, 1, -24, 7.9, -16.5, "kitchen", {}], "stair_b": [0, 7.9, -24, 10, -16.5, "kc_service", {}],
    "ballroom": [0, 10, -24, 24, -6, "kc_ball", {"top": 6.4}],
    # upstairs
    "archive": [1, -24, -6, -19, 4, "kc_office", {}], "committee": [1, -19, -6, -6, 4, "kc_committee", {}], "cards": [1, -24, -13.5, -19, -6, "kc_cards", {}], "landing": [1, -19, -13.5, -11, -6, "kc_foyer", {}],
    "cor_u": [1, -24, -16.5, 7.9, -13.5, "kc_hall", {}], "cor_ue": [1, 7.9, -16.5, 10, -13.5, "kc_hall", {}],
    "bedroom": [1, -11, -13.5, -4, -6, "kc_chair", {}], "bath_c": [1, -4, -13.5, -1, -6, "kc_tile", {}], "sitting": [1, -1, -13.5, 10, -6, "kc_chair", {}],
    "suite1": [1, -24, -24, -17.6, -16.5, "kc_suite", {}], "nook1": [1, -17.6, -20.4, -15, -16.5, "kc_suite", {}], "bath1": [1, -17.6, -24, -15, -20.4, "kc_tile", {}],
    "suite2": [1, -15, -24, -8.6, -16.5, "kc_suite_b", {}], "nook2": [1, -8.6, -20.4, -6, -16.5, "kc_suite_b", {}], "bath2": [1, -8.6, -24, -6, -20.4, "kc_tile", {}],
    "suite3": [1, -6, -24, .4, -16.5, "kc_suite_c", {}], "nook3": [1, .4, -20.4, 3, -16.5, "kc_suite_c", {}], "bath3": [1, .4, -24, 3, -20.4, "kc_tile", {}],
    "linen": [1, 3, -24, 7.9, -16.5, "kc_service", {}], "stair_bu": [1, 7.9, -24, 10, -16.5, "kc_service", {}],
}
OPEN = [("cor", "cor_e"), ("foyer", "stairhall"), ("landing", "cor_u"), ("cor_u", "cor_ue"), ("suite1", "nook1"), ("suite2", "nook2"), ("suite3", "nook3")]
W = [.74, .72, .65]            # white paint
D = [.34, .21, .13]            # mahogany
ST = [.40, .42, .40]           # kitchen steel
# storey, axis, at, middle, width, kind, options
DOORS = [
    (0, "z", -19, -1.6, 1.5, "swing", {"way": -1, "color": W}), (0, "z", -11, -1.2, 1.7, "swing", {"way": 1, "color": W}), (0, "x", -6, -22.2, 1.5, "swing", {"way": -1, "color": W}),
    (0, "z", -19, -12.0, 1.5, "swing", {"way": -1, "color": D}), (0, "x", -13.5, -15.0, 5.0, "arch", {"y1": 2.7}), (0, "z", -11, -9.6, 2.4, "arch", {"y1": 2.6}), (0, "x", -13.5, -2.8, 2.2, "arch", {"y1": 2.6}),
    (0, "x", -13.5, 5.5, 2.6, "arch", {"y1": 2.6}), (0, "z", 1, -8.2, 2.2, "arch", {"y1": 2.6}),
    (0, "x", -16.5, -19.5, 2.0, "arch", {"y1": 2.5}), (0, "x", -16.5, -11.5, 1.6, "swing", {"way": -1, "color": W}), (0, "z", -8, -18.4, 1.5, "swing", {"way": 1, "color": W, "window": False}), (0, "z", -8, -22.0, 1.0, "swing", {"way": 1, "color": D, "window": True}),
    (0, "x", -16.5, -2.4, 1.6, "swing", {"way": -1, "color": W}), (0, "x", -16.5, 3.4, 1.7, "swing", {"way": -1, "color": ST}), (0, "x", -16.5, 6.4, 1.8, "hatch", {"y0": 1.0, "y1": 2.1}),
    (0, "z", 7.9, -23.1, 1.5, "swing", {"way": -1, "color": ST, "window": False}), (0, "x", -16.5, 8.95, 1.7, "open", {"y1": 2.3}),
    # upstairs
    (1, "x", -6, -12.5, 1.9, "swing", {"way": 1, "color": D, "window": False}), (1, "z", -19, 1.0, 1.5, "swing", {"way": -1, "color": D, "window": False}), (1, "x", -13.5, -21.5, 1.8, "arch", {"y1": 2.5}),
    (1, "x", -13.5, 4.6, 1.7, "swing", {"way": 1, "color": D, "window": False}), (1, "z", -1, -11.6, 1.1, "swing", {"way": -1, "color": W}), (1, "z", -4, -8.2, 1.1, "swing", {"way": -1, "color": W}), (1, "x", -13.5, -8.0, 1.5, "swing", {"way": 1, "color": D, "window": False}),
    (1, "x", -16.5, -20.6, 1.5, "swing", {"way": -1, "color": W}), (1, "z", -17.6, -22.4, .95, "swing", {"way": 1, "color": W}), (1, "x", -16.5, -11.8, 1.5, "swing", {"way": -1, "color": W}), (1, "z", -8.6, -22.4, .95, "swing", {"way": 1, "color": W}),
    (1, "x", -16.5, -2.6, 1.5, "swing", {"way": -1, "color": W}), (1, "z", .4, -22.4, .95, "swing", {"way": 1, "color": W}), (1, "x", -16.5, 5.4, 1.5, "swing", {"way": -1, "color": ST}), (1, "x", -16.5, 8.95, 1.7, "open", {"y1": 2.4}),
]
# the ballroom is two storeys high: its inner wall is one piece on its own side, with the way to the musicians' balcony
EXTRA = [["z", 10, -24, -6, [[-15, 2.6, "arch", {"y1": 2.7}], [-9.6, 2.4, "arch", {"y1": 2.6}], [-15, 2.6, "arch", {"y0": 3.48, "y1": 5.9}]], {"top": 6.4, "quiet": True}], ["z", 10, -24, -6, [[-15, 2.6, "arch", {"y1": 2.42}]], {"lv": 1}]]
FR = [.74, .72, .65]
G = lambda a, b, y0=.75, y1=2.75, **k: [a, b, y0, y1, "glass", {"transom": 0, "bay": 9, "frame": FR, **k}]
U = lambda a, b, y0=4.45, y1=6.2, **k: G(a, b, y0, y1, **k)
FD = lambda a, b: [a, b, .12, 2.85, "door", {"frame": FR}]
DARK = lambda a, b, y0, y1, **k: [a, b, y0, y1, "dark", {"frame": FR, **k}]
OPENINGS = [
    ["x", 4, [G(-22.6, -20.4), G(-18.2, -17.0, .5), [-16.3, -13.7, .12, 3.0, "door", {"frame": FR}], G(-13.0, -11.8, .5), G(-9.6, -7.4), U(-22.6, -20.4), U(-17.6, -12.4, 4.2, 6.3, bay=1.75), U(-9.8, -7.6, broken=[0])]],
    ["z", -24, [G(-1.0, 1.2), G(-11.4, -8.6), [-21.2, -19.4, .12, 2.6, "door", {"frame": FR}], G(-18.8, -17.4), U(-2.6, -.6), U(1.0, 3.0), U(-11.6, -8.4), U(-21.8, -18.8)]],
    ["z", -6, [G(-4.0, -2.0), G(.2, 2.2, broken=[0]), U(-4.0, -2.0), U(.2, 2.2)]],
    ["x", -6, [G(-5.2, -3.6), FD(-3.0, -1.0), G(1.6, 3.0), FD(4.4, 6.4), G(7.6, 9.2), FD(11.6, 13.6), FD(16.0, 18.0), FD(20.4, 22.4),
                U(-5.4, -4.4), U(-3.2, -1.8, 5.2, 6.2), U(.4, 2.2), [3.6, 5.4, 3.6, 6.0, "door", {"frame": FR}], U(6.8, 8.8), U(11.6, 13.6, 3.9, 6.1), U(16.0, 18.0, 3.9, 6.1, broken=[0]), U(20.4, 22.4, 3.9, 6.1)]],
    ["z", 24, [G(-22.0, -20.2, .75, 2.85), G(-10.8, -9.0, .75, 2.85), U(-22.0, -20.2, 3.9, 6.1), U(-10.8, -9.0, 3.9, 6.1, broken=[0])]],
    ["x", -24, [G(-21.6, -18.4), DARK(-13.4, -11.8, 1.9, 2.75), DARK(-10.6, -9.0, 1.9, 2.75), DARK(-3.4, -1.0, 1.9, 2.75), G(1.8, 4.0, 1.1, 2.6), [5.2, 6.4, .12, 2.3, "steel", {"color": [.14, .24, .18]}],
                 U(-22.2, -19.4), DARK(-16.8, -15.8, 5.0, 6.1), U(-13.4, -10.4), DARK(-7.8, -6.8, 5.0, 6.1), U(-4.4, -1.4), DARK(1.2, 2.2, 5.0, 6.1), U(4.2, 6.2), U(8.3, 9.5, 5.0, 6.2)]],
]
TITLES = {"cloak": "CLOAK ROOM", "waiting": "APPLICANTS", "office": "CLUB SECRETARY", "bar": "THE NINETEENTH HOLE", "dining": "PRAIRIE DINING ROOM", "proshop": "PRO SHOP", "men": "GENTLEMEN", "showers": "SHOWERS", "sauna": "SAUNA", "women": "LADIES", "kitchen": "KITCHEN\nSTAFF ONLY",
          "archive": "RECORDS", "committee": "MEMBERSHIP COMMITTEE", "cards": "CARD ROOM", "sitting": "THE CHAIRMAN\nPRIVATE", "bedroom": "PRIVATE", "suite1": "MULLIGAN SUITE", "suite2": "BIRDIE SUITE", "suite3": "BOGEY SUITE", "linen": "LINEN", "stair_b": "CELLAR   STAFF", "stair_bu": "STAFF STAIR"}
