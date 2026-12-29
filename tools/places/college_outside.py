"""college_outside.py - D-227 the outside of Central Community College: thin brick, charcoal slate-faced concrete, pale precast for the shops (as the real house of 2017), the entrance, letters,
parking between the real lanes, sidewalks, service yard, courtyard garden, prairie grass (used by college_plan.py; held() in the turned frame, lost() square to the map)."""
import json, math, random
GROUND = 2.95                      # both places stand on one level (natural ground 2.5 to 3.4 here)
BRICK, SLATE, PALE, PALE2 = [.42, .27, .205], [.205, .21, .225], [.60, .575, .52], [.50, .48, .44]
INK, NIGHT = [.86, .85, .80], [.17, .17, .18]
WOOD = [.50, .34, .21]
STYLE = {"plinth": [.36, .35, .33], "joints": [1.0, 4.52, 3.7, 9], "shade": ["s"]}
HELD_LAMPS = [[-28.0, 4.2, -14.0, [1.0, .80, .54], 2.0, 14.0, {"out": True}], [26.0, 3.0, 20.0, [1.0, .72, .42], 1.5, 11.0, {"out": True}], [46.0, 3.0, 21.0, [1.0, .72, .42], 1.2, 10.0, {"out": True}], [-7.0, 3.2, 43.5, [1.0, .80, .54], 1.3, 10.0, {"out": True}]]
LOST_LAMPS = [[9.0, 4.4, 0.6, [1.0, .62, .34], 1.5, 12.0, {"out": True}], [12.0, 4.4, 19.4, [.86, .95, 1.0], 1.2, 12.0, {"out": True}], [-54.9, 7.6, 8.0, [1.0, .86, .62], 6.0, 22.0, {"out": True}], [-54.9, 7.6, 40.0, [1.0, .86, .62], 6.0, 22.0, {"out": True}]]


def bands(*q): return [[a, b, m, c] for a, b, m, c in q]


def held():
    brick = bands((-.6, .9, "stone", SLATE), (.9, 4.55, "brick", BRICK), (4.55, 5.0, "stone", SLATE)); hall = bands((-.6, .9, "stone", SLATE), (.9, 3.55, "brick", BRICK), (3.55, 7.9, "stone", SLATE))
    skin = {"all": brick, "z-23.5": hall, "x-3.5": hall, "x-24.5": hall, "z-1.0": bands((-.6, 7.9, "stone", SLATE))}
    out = [
        # the entrance: a thin timber-lined roof on steel posts, the name over it on the slate
        ["big_roof", -26.9, -14.0, 180, {"w": 7.4, "d": 15.0, "y": 3.55, "rise": .55, "soffit": WOOD, "color": NIGHT, "posts": [[2.6, -6.2], [2.6, 6.2]]}],
        ["wall_word", -23.70, -14.1, 90, {"y": 6.72, "text": "CENTRAL COMMUNITY COLLEGE", "size": .92, "ink": [.95, .93, .86], "depth": .16}],
        ["wall_word", -13.6, -3.30, 180, {"y": 6.72, "text": "CENTRAL COMMUNITY COLLEGE", "size": .80, "ink": INK, "depth": .16}],
        ["wall_word", 32.6, 56.70, 180, {"y": 3.55, "text": "KEARNEY CENTER", "size": .86, "ink": INK, "depth": .16}],
        # slate where the wings turn a corner, brick boxes round the class windows of the street front
        ["slate", -3.68, 12.9, 90, {"w": 2.8, "y1": 5.0}], ["slate", -3.68, 21.5, 90, {"w": 2.4, "y1": 5.0}], ["slate", 47.0, 56.68, 180, {"w": 13.6, "y1": 5.02}], ["slate", 61.18, 43.5, -90, {"w": 4.6, "y1": 5.02}], ["slate", 44.18, 0, -90, {"w": 5.0, "y1": 5.02}], ["slate", -3.68, 43.5, 90, {"w": 4.4, "y0": 2.75, "y1": 5.02}],
        ["slate", 40.0, -13.68, 0, {"w": 7.4, "y1": 5.02}], ["slate", 9.18, -19.5, -90, {"w": 9.6, "y1": 5.02}],
        ["attic", 0, 0, 0, {"rect": [-3.2, 45.4, 15.8, 56.2], "y0": 4.1, "y1": 6.5, "color": SLATE, "glass": ["s", "w", "e"]}], ["attic", 0, 0, 0, {"rect": [19.4, 1.8, 30.6, 12.6], "y0": 4.1, "y1": 6.1, "color": BRICK, "mat": "brick", "glass": ["s", "n"]}],
        *[["blade_wall", x, 57.2, 90, {"w": 1.5, "h": h, "t": .42, "color": SLATE, "ink": INK, "words": []}] for x, h in ((16.0, 6.9), (28.0, 5.7), (39.6, 5.7), (61.0, 5.7))],
        ["porte", -6.6, 43.5, 90, {"w": 5.0, "d": 5.6, "y": 2.95, "h": .42, "posts": [[-2.1, -2.3], [2.1, -2.3]], "base": SLATE, "post": BRICK, "color": NIGHT, "soffit": WOOD, "text": "COMMUNITY ROOM", "size": .28, "ink": INK, "sides": [[0, -1]]}],
        # roof
        ["roof_kit", -12.0, -14.0, 0, {"up": 7.08, "w": 18, "d": 16, "n": 7}], ["hvac", -8.0, -10.0, 0, {"up": 7.08, "size": [3.4, 1.5, 1.9]}], ["roof_kit", 26.0, 0, 0, {"up": 4.1, "w": 30, "d": 20, "n": 12}], ["hvac", 22.0, -5.0, 0, {"up": 4.1, "size": [3.8, 1.6, 2.2]}], ["hvac", 37.0, 5.0, 0, {"up": 4.1, "size": [2.8, 1.4, 1.8]}],
        ["roof_kit", 28.0, 43.5, 0, {"up": 4.1, "w": 58, "d": 20, "n": 18}], ["screen", 12.0, 41.0, 0, {"up": 4.1, "w": 9, "d": 5, "h": 1.9}], ["hvac", 42.0, 40.0, 0, {"up": 4.1, "size": [3.6, 1.5, 2.0]}], ["hvac", 1.5, 8.0, 90, {"up": 4.1, "size": [3.6, 1.5, 2.0]}],
        # ground: forecourt, the walk along the street front, the courtyard
        ["walk", 0, 0, 0, {"rects": [[-31.0, -21.6, -23.66, -6.4], [-27.0, -6.4, -23.66, -0.2], [-23.66, -3.2, -6.6, -0.2], [-9.6, -0.2, -6.6, 41.2], [-9.6, 41.2, -3.7, 45.8], [-9.6, 45.8, -6.6, 61.4], [-6.6, 58.0, 64.6, 61.4]]}],
        ["walk", 0, 0, 0, {"rects": [[9.2, 20.4, 58.0, 23.4], [24.0, 13.2, 27.0, 20.4], [40.0, 23.4, 43.0, 30.3]]}],
        ["bike_rack", -21.4, .9, 0, {"n": 6}], ["bench", -25.0, -6.9, 0, {"up": .1}], ["bench", -25.0, -21.0, 180, {"up": .1}], ["bin", -24.6, -17.6, 0, {"up": .1}], ["planter", -30.0, -8.6, 90, {"w": 3.6, "color": SLATE}], ["planter", -30.0, -19.4, 90, {"w": 3.6, "color": SLATE}],
        ["sandbags", -30.6, -12.2, 0, {"up": .1, "w": 3.0, "rows": 4}], ["sandbags", -30.6, -17.6, 0, {"up": .1, "w": 1.6, "rows": 3}], ["drum", -28.2, -8.0, 0, {"up": .1}],
        ["monument", 59.0, 78.6, 0, {"w": 6.4, "h": 2.3, "text": "CENTRAL COMMUNITY COLLEGE", "size": .5, "face": SLATE, "ink": INK, "base": BRICK}],
        # the street front of the south wing: shades over the windows, the evening class's mural on the blank wall, vines, a bed sheet with the news; a watch post on the roof
        ["mural", 44.9, 56.80, 180, {"w": 12.2, "h": 3.7, "y0": 1.0}], ["sun_shade", 22.0, 56.62, 180, {"w": 9.6, "y": 2.98}], ["sun_shade", 34.0, 56.62, 180, {"w": 9.6, "y": 2.98}], ["sun_shade", 55.5, 56.62, 180, {"w": 8.8, "y": 2.98}],
        ["vines", 27.9, 56.72, 180, {"w": 1.9, "h": 4.6}], ["vines", 15.6, 56.72, 180, {"w": 1.7, "h": 4.2}], ["vines", 38.9, 56.72, 180, {"w": 1.0, "h": 4.4}], ["sheet_sign", 22.0, 56.72, 180, {"w": 5.2, "h": .95, "y": 4.85, "text": "SOUP AT SIX. WIPE YOUR FEET."}],
        ["watch_post", 55.0, 51.4, 180, {"up": 4.12}], ["ladder_up", 57.6, 56.62, 180, {"h": 5.3}], ["roof_flue", -6.5, -17.2, 0, {"up": 7.08, "h": 1.7}], ["roof_flue", 9.0, 37.0, 0, {"up": 4.1, "h": 1.5}],
        # the south lawn feeds them too: beds, corn, a fence of doors and bed frames, a graduate against the crows; washing, tables and a fire beside it
        ["garden_row", 17.0, 66.4, 0, {"w": 9.6, "d": 1.3, "kind": 1}], ["garden_row", 17.0, 68.8, 0, {"w": 9.6, "d": 1.3, "kind": 0}], ["garden_row", 17.0, 71.2, 0, {"w": 9.6, "d": 1.3, "kind": 1}], ["garden_row", 17.0, 73.6, 0, {"w": 9.6, "d": 1.3, "kind": 1}], ["garden_row", 29.0, 66.4, 0, {"w": 9.6, "d": 1.3, "kind": 0}], ["garden_row", 29.0, 68.8, 0, {"w": 9.6, "d": 1.3, "kind": 1}], ["garden_row", 29.0, 71.2, 0, {"w": 9.6, "d": 1.3, "kind": 1}], ["garden_row", 29.0, 73.6, 0, {"w": 9.6, "d": 1.3, "kind": 0}], ["garden_row", 42.0, 65.4, 0, {"w": 9.6, "d": 1.3, "kind": 2}], ["garden_row", 42.0, 67.2, 0, {"w": 9.6, "d": 1.3, "kind": 2}], ["garden_row", 42.0, 69.0, 0, {"w": 9.6, "d": 1.3, "kind": 2}], ["garden_row", 42.0, 70.8, 0, {"w": 9.6, "d": 1.3, "kind": 2}], ["garden_row", 42.0, 72.6, 0, {"w": 9.6, "d": 1.3, "kind": 2}], ["scarecrow", 23.2, 70.0, 180, {}], ["patch_fence", 11.0, 75.6, 0, {"w": 38.0, "gate": 8}], ["patch_fence", 11.0, 75.6, 90, {"w": 12.0}], ["patch_fence", 49.0, 75.6, 90, {"w": 12.0, "gate": 4}],
        ["water_barrels", 12.8, 57.5, 180, {"n": 3}], ["pallets", 14.0, 63.6, 8, {"n": 3}], *[["wash_line", 1.6, z, 4, {"w": 8.0}] for z in (65.0, 66.6, 68.2)], *[["clothes_post", x, 66.6, 4, {}] for x in (-2.4, 5.6)],
        ["picnic_table", 54.6, 65.0, 12, {}], ["picnic_table", 58.8, 67.4, -24, {}], ["fire_ring", 55.8, 69.6, 0, {}], ["bench", 53.4, 71.4, 150, {}], ["park_grill", 61.6, 64.0, 90, {}],
        ["patch_fence", 63.6, 58.0, 90, {"w": 36.0, "gate": 9}],
        # the courtyard feeds them
        ["greenhouse", 18.0, 26.8, 0, {"l": 9.0, "w": 4.4}], ["garden_row", 15.6, 16.8, 0, {"w": 9.6, "d": 1.3, "kind": 2}], ["garden_row", 33.6, 16.0, 0, {"w": 9.0, "d": 1.3, "kind": 1}], ["garden_row", 33.6, 18.4, 0, {"w": 9.0, "d": 1.3, "kind": 0}], ["garden_row", 30.6, 26.6, 0, {"w": 9.6, "d": 1.3, "kind": 1}], ["garden_row", 30.6, 28.9, 0, {"w": 9.6, "d": 1.3, "kind": 2}],
        ["coop", 48.6, 29.6, 0, {}], ["bench", 38.4, 24.2, 0, {}], 
        ["lock_wall", 57.6, 14.2, -90, {"w": 16.0, "h": 2.7}], ["container", 53.9, 27.2, 90, {"color": [.36, .17, .12]}],
        ["vines", 60.0, 56.76, 180, {"w": 2.0, "h": 3.6}], ["vines", -3.76, 31.4, 90, {"w": 1.8, "h": 3.4}], ["vines", 26.8, -13.76, 0, {"w": 2.2, "h": 3.4}],
    ]
    cars = []
    smoke = "res://scripts/world/chimney_smoke.gd"
    return {"skin": skin, "facade": {"style": STYLE, "frame": NIGHT, "touch": [q[:5] for q in ([-23.5, -24.5, -1, -3.5, 1], [-1, -24.5, 9, -3.5, 1], [-3.5, -3.5, 9, 30.5, 1], [9, -13.5, 44, 13, 1], [-3.5, 30.5, 61, 56.5, 1])]}, "out": out, "cars": cars, "signs": [], "nodes": [[smoke, "Smoke1", {}, [-6.5, 8.95, -17.2, 0]], [smoke, "Smoke2", {"tall_m": 7.0, "amount": 14}, [9.0, 5.75, 37.0, 0]]]}


def strips():
    """Stalls on both sides of the real lanes: [x0, z0, x1, z1, yaws]; yaw 90 = nose to the west edge, 270 = to the east edge, 0 = north, 180 = south."""
    return [([-73.0, -30, -67.8, 4.0], [90]), ([-74.2, 16.6, -69.0, 52], [90]), ([-62.4, -12, -57.3, 7.6], [270]), ([-63.0, 13.2, -57.9, 52], [270]), ([-53.0, -12, -47.9, 7.6], [90]), ([-53.9, 13.2, -48.8, 52], [90]), ([-42.7, -14, -37.6, 47.6], [270]),
            ([-11, -69.1, 34, -64.0], [0]), ([-11, -60.4, 34, -55.4], [180]), ([-8, -49.6, 34, -44.5], [0]), ([-11, -80.0, 34, -74.9], [180])]


YARD_CARS = [["tractor_72.closed", 33.0, 12.6, 200, 1, 4, 0, .8, .4], ["pickup_66.blocks", 23.0, 12.0, 82, 2, 4, 0, .85, .2], ["schoolbus_92.flat", -24.4, -36.0, 84, 20, 4, 0, .8, .62],
             ["pickup_66.hood", 5.6, 28.4, 2, 3, 4, 0, .7, .55, .13], ["sedan_80.hood", 12.8, 28.4, 180, 2, 4, 0, .65, .3, .13]]   # the last two stand in the diesel lab


NODES = [["res://scripts/ai/bosses/mask_fight.gd", "MaskFight", {}], ["res://scripts/world/wing_hazards.gd", "WingHazards", {}],
         ["res://scripts/world/flag_gate.gd", "Gate", {"width": 3.2, "height": 2.78, "words": "NO CLASS\nON THE OTHER SIDE"}, [-3.1, .12, 44.22, -44]],
         ["res://scripts/world/flag_scene.gd", "FreeBench", {"requires": ["sq_college_passed"]}, [8.8, .12, -7.4, 180]]]


def parked(R, rows, n):
    """n cars of the fleet of D-225 on the painted stalls."""
    have = json.load(open("data/vehicles/car_shapes.json")); F = json.load(open("data/vehicles/car_fleet.json")); pl = F["places"]["parking"]
    use = {k: v["use"].get("parking", 0) for k, v in F["bodies"].items() if v["use"].get("parking", 0) > 0 and have.get(k + ".closed", {}).get("length_m", 9) < 5.7}
    pick = lambda w: R.choices([q for q in w if w[q] > 0], [w[q] for q in w if w[q] > 0])[0]
    free = [(r, i) for r in rows for i in range(r[3])]; R.shuffle(free); out = []
    for (x, z, yaw, _), i in free[:n]:
        a = math.radians(yaw); u, v = (i + .5) * 2.7, 2.7; b = pick(use); q = F["bodies"][b]; state = pick({t: v for t, v in pl["states"].items() if "%s.%s" % (b, t) in have})
        out.append(["%s.%s" % (b, state), round(x + u * math.cos(a) + v * math.sin(a), 2), round(z - u * math.sin(a) + v * math.cos(a), 2), round((yaw + R.choice([0, 180]) + R.uniform(-5, 5)) % 360, 1), int(R.choice(q["paints"])), int(R.choice(q["second"])), int(R.choices([m[0] for m in q["modes"]], [m[1] for m in q["modes"]])[0]), round(R.uniform(*pl["wear"]), 2), round(R.random(), 3)])
    return out


def lost():
    R = random.Random(227); rects, stalls, cars = [], [], []
    for q, yaws in strips():
        rects.append(q); long_x = q[2] - q[0] > q[3] - q[1]; L = (q[2] - q[0]) if long_x else (q[3] - q[1]); n = int((L - .6) / 2.7)
        for y in yaws: stalls.append({0: [q[0] + .3, q[1] + .1, 0, n], 180: [q[2] - .3, q[3] - .1, 180, n], 90: [q[0] + .1, q[3] - .3, 90, n], 270: [q[2] - .1, q[1] + .3, 270, n]}[y])
    cars = parked(R, stalls, 26) + YARD_CARS
    pale = bands((-.6, 1.15, "stone", PALE2), (1.15, 6.1, "stone", PALE)); dark = bands((-.6, .9, "stone", SLATE), (.9, 3.4, "brick", BRICK), (3.4, 6.1, "stone", PALE))
    skin = {"all": pale, "z-20.0": dark}
    st = {"joints": [-.5, 6.0, 3.0, 2.45], "course": [.40, .39, .36]}
    out = [
        ["lot", 0, 0, 0, {"rects": rects + [[1.2, -2.3, 42.6, 21.8]], "stalls": stalls, "color": [.24, .235, .23]}],
        ["elbow", 0, 0, 0, {"x0": -20.0, "x1": 1.0, "z0": 36.0, "z1": 56.2, "y": 4.62, "base": SLATE}],
        ["slate", -20.18, -8.4, 90, {"w": 2.2, "y1": 6.12}], ["slate", -20.18, 13.9, 90, {"w": 2.4, "y1": 6.12}], ["slate", -20.18, 25.0, 90, {"w": 2.4, "y1": 6.12}],
        ["wall_word", 25.6, -2.30, 180, {"y": 4.35, "text": "WELDING", "size": .72, "ink": NIGHT, "depth": .12}], ["wall_word", 14.0, 21.80, 0, {"y": 4.75, "text": "DIESEL + AUTO", "size": .66, "ink": NIGHT, "depth": .12}],
        ["wall_box", -20.36, 30.4, 90, {"y": 4.1, "w": 4.2, "h": .62, "face": SLATE, "text": "SCIENCE + NURSING", "size": .34, "ink": INK}],
        ["roof_kit", -9.5, 4, 0, {"up": 5.4, "w": 19, "d": 52, "n": 16}], ["screen", -10.0, 18.0, 0, {"up": 5.4, "w": 8, "d": 10, "h": 2.0}], ["hvac", -10.0, -6.0, 90, {"up": 5.4, "size": [4.0, 1.7, 2.2]}], ["hvac", 14.0, -14.0, 0, {"up": 5.4, "size": [4.2, 1.8, 2.4]}], ["hvac", 26.0, -14.0, 0, {"up": 5.4, "size": [4.2, 1.8, 2.4]}], ["hvac", 14.0, 28.0, 0, {"up": 5.4, "size": [3.6, 1.6, 2.0]}],
        *[["vent_stack", x, -22.0, 0, {"up": 5.4, "h": 2.6}] for x in (5.0, 10.0, 15.0, 20.0, 25.0)],
        # walks: from the lot to the entrance, along the west side
        ["walk", 0, 0, 0, {"rects": [[-37.4, -14.0, -34.8, 47.6], [-34.8, 30.0, -29.6, 33.0]]}],
        # the service yard: gas, scrap, a container, what the shops were working on
        ["gas_cage", 29.0, 20.6, 0, {"w": 6.4, "d": 2.6}], ["scrap_heap", 38.4, 4.2, 0, {"rad": 3.2, "n": 80}], ["scrap_heap", 34.6, 8.2, 0, {"rad": 1.7, "n": 34}], ["container", 39.6, 17.2, 0, {}], ["container", 40.2, 19.9, 4, {"color": [.42, .36, .16]}], ["dumpster", 25.0, 2.2, 180, {}], ["pallets", 22.0, 19.8, 0, {"n": 7}], ["pallets", 20.0, .4, 12, {"n": 4}],
        ["bollards", 8.4, -1.4, 0, {"n": 2, "step": 1.6}], ["bollards", 8.2, 20.8, 0, {"n": 2, "step": 1.6}], ["fence", 42.2, -2.0, -90, {"w": 8.0, "down": .2}], ["fence", 42.2, 14.0, -90, {"w": 7.6, "down": .3}], ["drum", 16.6, 9.0, 0, {"lit": True}],
        ["monument", -104.4, 12.4, 0, {"w": 5.4, "h": 1.9, "text": "CENTRAL COMMUNITY COLLEGE", "size": .42, "face": SLATE, "ink": INK, "base": BRICK}],
        ["flag_pole", -31.0, 49.6, 0, {"h": 11, "len": 2.8}], ["flag_pole", -33.4, 52.0, 0, {"h": 10, "len": 0.0}], ["flag_pole", -35.8, 54.4, 0, {"h": 10, "len": 2.2}],
        *[["lamp_pole", x, z, y, {"h": 8.5, "lit": lit, "lean": l}] for x, z, y, lit, l in ((-55.4, 9.6 + 22, 0, True, 0), (-55.4, -2.0, 0, True, 0), (-55.4, 48.0, 0, False, 5), (-36.4, -10.0, 0, False, 0), (11.0, -63.0, 0, False, -3), (30.0, -63.0, 0, False, 0))],
        ["vines", -20.36, -13.0, 90, {"w": 3.0, "h": 4.4}], ["vines", 33.26, -14.0, -90, {"w": 3.0, "h": 4.2}],
    ]
    return {"skin": skin, "facade": {"style": st, "frame": NIGHT, "touch": [[-20, -24.5, 1, 36, 1], [1, -24.5, 33, -2.5, 1], [1, 22, 25.5, 34, 1]]}, "out": out, "cars": cars, "signs": [], "nodes": NODES}


# --- what grows there: the game's own trees and grass, planted by the map cells (data/landmarks/college_plants.json, [kind, map x, map z]) ---------------------------------------------------
HELD_TREES = [["honey_locust", 47.0, 17.4], ["maple", 11.8, 25.6], ["ash", -23.4, 24.0], ["bare", -20.4, 11.6], ["bur_oak", -8.0, 74.0], ["honey_locust", 69.0, 71.0], ["hackberry", 70.0, 52.0], ["bush_round", -12.0, 8.0], ["bush_round", -12.4, 30.0], ["juniper", 54.4, 79.4], ["juniper", 63.8, 79.2]]
LOST_TREES = [["ash", -29.0, 28.0], ["bare", -27.0, 14.0], ["honey_locust", -30.0, 0.0], ["maple", -27.4, -16.0], ["hackberry", 4.0, -34.0], ["bare", 24.0, -35.0]]
# lawns between the lots: native grass, and two ditches for the rain with reeds in them, as the real one has [x, z, w, d, reeds]
HELD_LAWNS = [[-19.0, 16.0, 9, 18, 0], [28.0, -18.4, 28, 6, 0], [66.0, 44.0, 5, 22, 0]]
LOST_LAWNS = [[-55.4, 32.0, 3.4, 36, 0], [-55.4, -3.0, 3.4, 16, 0], [-28.0, 6.0, 9, 44, 1], [10.0, -33.0, 44, 9, 1]]


# even ground of the held side besides its house [x0, z0, x1, z1]; what feet did to the lawns: [width, [[x, z], ...]]; bare earth [x0, z0, x1, z1]
LEVEL = [[-4.0, 61.4, 63.0, 81.0]]
WORN = [[1.5, [[-7.4, 24.0], [-16.0, 14.0], [-24.6, 6.0], [-30.0, -4.0]]], [1.4, [[-8.0, 44.0], [-19.0, 36.0], [-32.0, 31.0], [-46.0, 18.0]]], [1.7, [[8.0, 60.6], [9.4, 66.0], [9.0, 76.6], [20.0, 79.0], [28.0, 77.4], [28.0, 62.0]]], [1.5, [[28.0, 77.4], [22.0, 88.0], [8.0, 98.0], [-4.0, 112.0], [-9.0, 122.0]]],
        [1.5, [[52.0, 62.0], [55.0, 66.0], [57.0, 72.0], [50.6, 76.6], [38.0, 78.0], [28.0, 77.4]]], [1.3, [[-6.0, 61.0], [-1.0, 64.0], [3.0, 70.0], [9.0, 72.0]]], [1.6, [[58.0, 22.0], [67.0, 26.0], [70.0, 38.0], [67.4, 54.0], [66.0, 62.0], [57.0, 72.0]]], [1.4, [[9.6, -17.0], [16.0, -20.0], [30.0, -17.6], [45.6, -16.0], [49.0, -4.0], [47.0, 10.0]]]]
EARTH = [[11.4, 64.6, 48.6, 75.2], [-3.0, 63.6, 6.4, 69.4], [52.6, 63.4, 61.4, 72.0]]


def ground(path):  # what the map cells paint and keep clear of grass for the held side
    dirt = {"color": [.52, .46, .38], "texture": "dirt", "tile_m": 2.6, "noise_m": 3.4, "breakup": 1.0}
    bumpy = lambda a, b, c, d: [[round(x + .5 * math.sin(z * 1.7), 2), round(z + .5 * math.sin(x * 1.3), 2)] for x, z in [(a + (c - a) * i / 8, b) for i in range(8)] + [(c, b + (d - b) * i / 4) for i in range(4)] + [(c - (c - a) * i / 8, d) for i in range(8)] + [(a, d - (d - b) * i / 4) for i in range(4)]]
    json.dump({"note": "D-227 made by tools/places/college_outside.py", "materials": {"worn": {**dirt, "lift_m": .007, "edge_m": .55}, "dirt": {**dirt, "lift_m": .011, "color": [.40, .32, .24], "edge_m": .9}}, "layers": ["worn", "dirt"],
               "polys": [{"mat": "dirt", "poly": bumpy(*q)} for q in EARTH], "paths": [{"mat": "worn", "width": w, "line": l} for w, l in WORN]}, open(path % "paint", "w"))
    c, s = math.cos(math.radians(-44.0)), math.sin(math.radians(-44.0)); at = lambda x, z: [round(-1590.0 + c * x + s * z, 2), round(-428.4 - s * x + c * z, 2)]
    tris = [t for a, b, x, z in EARTH for t in (at(a, b) + at(x, b) + at(x, z), at(a, b) + at(x, z) + at(a, z))]
    for w, l in WORN:
        for (a, b), (x, z) in zip(l, l[1:]):
            n = math.hypot(x - a, z - b); u, v = -(z - b) / n * w * .36, (x - a) / n * w * .36
            tris += [at(a + u, b + v) + at(x + u, z + v) + at(x - u, z - v), at(a + u, b + v) + at(x - u, z - v) + at(a - u, b - v)]
    json.dump({"note": "D-227 made by tools/places/college_outside.py: no grass here, map metres", "tris": tris}, open(path % "clear", "w"))
    return {"ground_paint": "res://" + path % "paint", "grass_clear_file": "res://" + path % "clear"}


def plants(path):
    rnd, out = random.Random(1215), []
    for at, rot, trees, lawns in (((-1590.0, -428.4), -44.0, HELD_TREES, HELD_LAWNS), ((-1570.0, -498.4), 0.0, LOST_TREES, LOST_LAWNS)):
        c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
        put = lambda k, x, z: out.append([k, round(at[0] + c * x + s * z, 1), round(at[1] - s * x + c * z, 1)])
        for k, x, z in trees: put("tree_" + k, x, z)
        for x, z, w, d, wet in lawns:
            for _ in range(int(w * d * 1.1)):
                u, v = rnd.uniform(-1, 1), rnd.uniform(-1, 1); mid = min(w, d) * .5 * abs(u if w < d else v)
                put("reeds" if wet and mid < 1.1 and rnd.random() < .5 else rnd.choice(["tall_grass"] * 7 + ["wildflowers", "dead_grass", "dead_grass"]), x + u * w * .5, z + v * d * .5)
    json.dump({"note": "D-227 made by tools/places/college_outside.py: [kind, map x, map z]", "plants": out}, open(path, "w"))
    return len(out)
