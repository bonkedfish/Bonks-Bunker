"""regional_outside.py - D-226 the outside of Kearney Regional: materials of the fronts, closed wings, canopies, lots, helipad, cars, signs (used by regional_plan.py, same frame)."""
STONE, BRICK, PANEL = [.66, .61, .52], [.43, .30, .235], [.82, .82, .79]
FRAME = [.20, .19, .18]
WALK = [[-20, -30.5, 21, 25, 2], [21, 17, 43, 52, 2], [43, 29, 72, 52, 1]]
STYLE = {"plinth": [.58, .54, .46], "course": [.50, .51, .50], "joints": [3.7, 8.4, 1.5, 1.05], "pier": ["brick", BRICK, 6.0, .9, .16, 6.7], "box": [.80, .80, .77], "shade": ["e", "s"]}


POLES = [(65.5, -43, 0, True), (65.5, -63, 2, False), (65.5, -124, 0, True), (-86, -100, 0, True), (-86, -52, -3, False), (-86, -146, 0, False), (36.5, -21, 0, True), (46.6, 64.4, 0, True), (44.6, 9.0, 0, True)]   # x, z, lean, still lit (the plant room feeds more than Walt admits)


def lamps():
    """The lights outside: under the lit poles, the three canopies and the big roof."""
    out = [[x + 1.1, 7.7, z, [1.0, .86, .62], 8.0, 24.0, {"out": True}] for x, z, _, lit in POLES if lit]
    return out + [[27.6, 3.5, -7.8, [1.0, .90, .72], 1.8, 12.0, {"out": True}], [55.0, 3.7, 60.0, [1.0, .55, .42], 1.9, 13.0, {"out": True}], [50.0, 3.1, 26.4, [1.0, .55, .42], 1.5, 10.0, {"out": True}], [23.2, 6.6, -4.0, [.96, .98, 1.0], 1.6, 11.0, {"out": True}], [32.0, 9.6, 38.0, [1.0, .5, .36], .9, 12.0, {"out": True}]]


def skin():
    two = [[-.6, 1.0, "stone", STONE], [1.0, 3.6, "brick", BRICK], [3.6, 8.5, "paint", PANEL]]
    return {"skin": {"all": two}, "facade": {"style": STYLE, "frame": FRAME, "touch": [[-1, -65, 21, -30.5, 1], [-32, -30.5, -20, 25, 2], [-51, 25, 21, 52, 2]]}}


def lots():
    """The real aisles of the car parks (service roads of the map) get their stalls on both sides; nothing lies on the roads themselves."""
    rects, stalls = [], []
    for x0, x1, aisles in ((47.0, 84.0, (-32.5, -53, -73, -114)), (47.0, 79.6, (-133.5,)), (-105.8, -66.8, (-156, -135.5, -110.5, -89.5, -63, -42.5))):   # east and west of the house
        for z in aisles:
            rects += [[x0, z - 8.2, x1, z - 3.1], [x0, z + 3.1, x1, z + 8.2]]
            stalls += [[x1 - .2, z - 3.1, 180, 13], [x0 + .4, z + 3.1, 0, 13]]
    return ["lot", 0, 0, 0, {"rects": rects, "stalls": stalls, "color": [.24, .235, .23]}]


def outside():
    wing = lambda rects, **k: ["wing", 0, 0, 0, {"rects": rects, "touch": WALK + k.pop("touch", []), "frame": FRAME, "bay": 4.1, **k}]
    brick2 = {"all": [[-.6, 1.0, "stone", STONE], [1.0, 6.7, "brick", BRICK], [6.7, 8.5, "paint", PANEL]]}
    mix2 = {"all": [[-.6, 1.0, "stone", STONE], [1.0, 3.6, "brick", BRICK], [3.6, 8.5, "paint", PANEL]]}
    low = {"all": [[-.6, 1.0, "stone", STONE], [1.0, 3.5, "brick", BRICK], [3.5, 5.0, "paint", PANEL]]}
    pale = {"all": [[-.6, 2.9, "stone", STONE], [2.9, 5.0, "paint", PANEL]]}
    st = lambda **k: {**STYLE, **k}
    out = [
        wing([[-32, -30.5, -20, 25, 2], [-54, -8.5, -32, 25, 2], [-80.5, 8, -54, 25, 2], [-51, 25, 21, 52, 2], [-76, 52, -51, 70, 2], [-51, 52, 11, 70, 2]], top=8.5, skin=brick2, style=st(pier=["stone", STONE, 8.2, .7, .12, 6.6]), touch=[[-52, 70, -33, 81.5, 1], [-28.6, 70, 10.5, 81.5, 1]]),
        wing([[-1, -65, 21, -30.5, 1], [-7, -81, 17, -65, 1]], low_top=4.3, skin={"all": [[-.6, 1.0, "stone", STONE], [1.0, 3.3, "brick", BRICK], [3.3, 4.3, "paint", PANEL]]}, style=st(joints=[3.3, 4.3, 1.5, 9]), bay=3.7, touch=[[-28, -121.5, -7, -68, 1]]),
        wing([[-48, -112, -40, -80, 1], [-40, -112, -28, -68, 1], [-28, -121.5, -7, -68, 1]], low_top=5.0, skin=pale, style=st(pier=["brick", BRICK, 7.4, 1.1, .18, 5.0], joints=[2.9, 5.0, 1.5, 9]), bay=3.7, touch=[[-7, -81, 17, -65, 1]]),
        wing([[-52, 70, -33, 81.5, 1], [-28.6, 70, 10.5, 81.5, 1]], low_top=4.6, skin={"all": [[-.6, 1.0, "stone", STONE], [1.0, 4.6, "brick", BRICK]]}, style=st(joints=[9, 9, 1, 1]), touch=[[-51, 52, 11, 70, 2]]),
        wing([[-31, 101, 12, 130, 1], [-18.6, 88, 12, 101, 1], [12, 93, 20, 130, 1], [20, 107, 28.6, 118, 1], [-12, 130, 8, 139.5, 1]], low_top=5.0, skin=pale, style=st(pier=["brick", BRICK, 6.6, .9, .16, 5.0], joints=[2.9, 5.0, 1.5, 9]), bay=3.3),
        # main entrance: canopy over the drive, stone slab with the name
        ["porte", 27.6, -7.8, -90, {"w": 10.6, "d": 13.0, "y": 3.75, "h": .8, "posts": [[-4.6, -5.4], [4.6, -5.4], [-4.6, 3.4], [4.6, 3.4]], "text": "MAIN ENTRANCE", "size": .44, "ink": [.18, .17, .16], "sides": [[0, -1], [0, 1]]}],
        ["glass_front", 21.16, -4.6, -90, {"w": 17.0, "h": 9.2, "d": 1.1, "door": [-3.2, 4.6, 3.0], "solid": [[3.0, 4.2], [6.2, 9.2]]}],
        ["big_roof", 21.4, -4.6, 0, {"w": 10.0, "d": 21.0, "y": 9.2, "rise": 1.1}],
        ["blade_wall", 23.0, -14.4, -90, {"w": 4.6, "h": 11.2, "t": .8, "color": STONE, "ink": [.16, .15, .14], "words": []}],
        ["wall_word", 21.2, 10.5, -90, {"y": 7.45, "text": "KEARNEY REGIONAL MEDICAL CENTER", "size": .68, "ink": [.88, .94, 1.0], "lit": 0, "depth": .16}],
        ["wall_box", 21.2, 5.5, -90, {"y": 3.05, "w": 3.4, "h": .5, "face": [.16, .40, .42], "text": "MATERNITY", "size": .34, "ink": [.92, .92, .88], "lit": 2}],
        # emergency
        ["porte", 55.0, 60.9, 0, {"w": 13.4, "d": 17.4, "y": 4.0, "h": .85, "posts": [[-5.9, -7.4], [5.9, -7.4], [-5.9, 3.0], [5.9, 3.0]], "text": "EMERGENCY", "size": .6, "ink": [.98, .95, .90], "sides": [[0, 1], [1, 0], [-1, 0]], "color": [.56, .09, .07], "word_lit": 0, "lit": .5}],
        ["porte", 50.0, 26.6, 0, {"w": 8.4, "d": 5.0, "y": 3.4, "h": .7, "posts": [[-3.4, -1.6], [3.4, -1.6]], "text": "EMERGENCY", "size": .46, "ink": [.98, .95, .90], "sides": [[0, -1]], "color": [.56, .09, .07], "word_lit": 0}],
        ["helipad", 32.0, 38.0, 0, {"up": 7.08, "size": 15.0, "h": .9, "yaw": 0}], ["stair_house", 0, 0, 0, {"up": 7.08, "rect": [-3, 15, 4, 25], "door": "e", "at": [16.3, 1.5], "h": 2.7}],
        ["screen", 8.0, -20.0, 0, {"up": 7.08, "w": 17, "d": 9, "h": 2.6}], ["screen", -14, 12, 0, {"up": 7.08, "w": 8, "d": 14, "h": 2.4}], ["hvac", -13, -18, 0, {"up": 7.08, "size": [4.2, 1.8, 2.2]}], ["hvac", 12, 13, 0, {"up": 7.08, "size": [3.0, 1.4, 1.8]}], ["hvac", 50, 46, 0, {"up": 4.1, "size": [3.4, 1.6, 2.0]}], ["hvac", 66, 36, 0, {"up": 4.1}],
        ["hvac", 9, -46, 0, {"up": 3.75, "size": [4.0, 1.7, 2.0]}], ["hvac", -20, -95, 0, {"up": 4.45, "size": [4.4, 1.8, 2.4]}], ["hvac", -36, 42, 0, {"up": 7.95, "size": [4.6, 1.8, 2.4]}], ["hvac", -4, 40, 0, {"up": 7.95, "size": [4.6, 1.8, 2.4]}], ["hvac", -60, 60, 0, {"up": 7.95, "size": [3.6, 1.5, 2.0]}], ["hvac", -6, 116, 0, {"up": 4.45, "size": [4.6, 1.8, 2.4]}],
        ["roof_kit", 0, -14, 0, {"up": 7.08, "w": 36, "d": 28, "n": 22, "not": [[-8, 4, 4, 18]]}], ["roof_kit", 60, 42, 0, {"up": 4.1, "w": 22, "d": 18, "n": 10}],
        lots(),
        ["walk", 0, 0, 0, {"rects": [[21.2, -14.6, 25.9, 16.8], [25.9, 9.8, 43, 16.8], [43.2, 21.0, 72.4, 28.8], [47.6, 52.2, 62.4, 65.4], [21, 52.2, 47.6, 55.4]]}],
        ["walk", 0, 0, 0, {"y": .10, "rects": [[-7.8, -9.8, -5.6, 3.8], [1.8, -9.8, 3.8, 3.8], [-5.6, -9.8, 1.8, -7.8], [-5.6, 1.8, 1.8, 3.8]]}], ["planter_bed", -1.9, -3.0, 0, {"w": 7.3, "d": 9.5, "h": .46}], ["tree", -3.9, -5.6, 0, {"up": .4, "h": 6.6}], ["tree", .4, -.6, 0, {"up": .4, "h": 5.2, "dead": True}], ["crane", -1.8, -3.2, 145, {"up": .4}],
        ["bench", 2.4, -7.2, -90, {"up": .1}], ["bench", -6.9, 1.4, 90, {"up": .1}],
        ["bollards", 24.0, -13.2, -90, {"n": 1}], ["bollards", 48.0, 64.6, 90, {"n": 6, "step": 1.7}], ["bollards", 62.0, 56.0, -90, {"n": 5, "step": 1.7}],
        ["flag_pole", 39.0, -5.0, 0, {"h": 14, "len": 3.6}], ["monument", 39.0, .2, 90, {"w": 5.6, "h": 2.0, "text": "KEARNEY REGIONAL", "size": .5, "face": [.80, .79, .74], "ink": [.12, .30, .32], "base": BRICK}],
        ["planter", 23.6, -1.6, 90, {"w": 4.0, "color": STONE}], ["planter", 23.6, 12.4, 90, {"w": 5.0, "color": STONE}], ["bench", 23.0, 2.6, 90, {"up": .1}], ["bin", 23.2, -12.0, 0, {}], ["bin", 47.0, 28.0, 0, {}],
        # what the first weeks left: triage tents on the lawn, a fence, sandbags at both doors
        ["tent", 52.0, 14.0, 0, {}], ["tent", 58.0, 14.6, 12, {}], ["tent", 64.4, 13.6, -8, {}], ["fence", 36.0, 11.0, 0, {"w": 9.6}], ["fence", 45.8, 23.4, 90, {"w": 7.2}], ["sandbags", 34.4, -13.0, 0, {"w": 3.4}], ["sandbags", 33.8, -1.4, 0, {"w": 3.0}], ["sandbags", 46.4, 27.6, 90, {"w": 2.4}], ["sandbags", 53.6, 27.8, 90, {"w": 2.6}], ["drum", 35.6, -14.4, 0, {}], ["drum", 56.6, 25.0, 0, {"lit": False}],
        ["gurney", 49.4, 57.4, 30, {"load": "sheet"}], ["gurney", 58.6, 55.4, 100, {"tilt": 86}], ["wheelchair", 24.4, -11.0, 60, {}], ["wheelchair", 52.4, 26.0, 200, {"tilt": 84}], ["cartons", 57.6, 18.4, 0, {"n": 6}], ["haz_drum", 65.4, 25.6, 0, {"n": 5}], ["body_bag", 67.8, 24.4, 88, {"up": .1}], ["body_bag", 68.0, 25.6, 92, {"up": .1}], ["body_bag", 68.1, 26.8, 86, {"up": .1}], ["body_bag", 70.2, 24.6, 95, {"up": .1}], ["body_bag", 70.3, 25.9, 90, {"up": .1}],
        ["mess", 28.0, 12.0, 0, {"rad": 4.0, "n": 34}], ["mess", 56.0, 22.4, 0, {"rad": 4.0, "n": 40}], ["bus_stop", 41.6, 11.2, 0, {}], ["dumpster", 65.6, 56.4, 180, {}],
        *[["lamp_pole", x, z, 0, {"h": 8.2, "lean": l, "lit": lit}] for x, z, l, lit in POLES],
        ["vines", 34.0, 16.84, 0, {"w": 5.0, "h": 6.4}], ["vines", 43.17, 23.0, -90, {"w": 4.0, "h": 5.0}], ["vines", 21.17, -20.0, -90, {"w": 3.0, "h": 6.8}], ["vines", -20.5, -121.67, 0, {"w": 6.0, "h": 4.4}],
    ]
    car = lambda key, x, z, yaw, p, s=4, m=0, w=.7, seed=.3: [key, x, z, yaw, p, s, m, w, seed]
    cars = [car("schoolbus_92.closed", 37.6, 13.6, 88, 20, 4, 0, .75, .31), car("schoolbus_92.flat", 49.4, -26.6, 0, 20, 4, 0, .8, .62), car("schoolbus_92.crash", 76.0, 16.2, 62, 20, 4, 0, .85, .17),
            car("ambulance_02.doors", 57.6, 63.6, 180, 0, 15, 2, .6, .21), car("ambulance_02.closed", 65.6, 66.0, 172, 0, 5, 2, .7, .52), car("ambulance_02.crash", 40.0, 56.8, 65, 0, 15, 2, .8, .77),
            car("van_97.closed", 34.0, -16.6, 96, 0), car("suv_95.closed", 53.7, -44.0, 0, 3, seed=.44), car("sedan_03.flat", 59.1, -48.2, 180, 22, seed=.12), car("crossover_15.closed", 70.0, -27.2, 0, 2, seed=.5), car("minivan_96.doors", 78.0, -37.2, 180, 5, seed=.71), car("pickup_18.flat", 56.4, -67.8, 0, 7, seed=.83),
            car("hatch_94.closed", 72.6, -58.0, 180, 17, seed=.33), car("sedan_80.closed", 81.0, -67.6, 0, 6, seed=.93), car("police_06.doors", 62.6, 5.6, 30, 0, 4, 0, .7, .4), car("sedan_03.closed", -80.0, -57.8, 0, 3, seed=.61), car("wagon_78.flat", -91.0, -48.0, 180, 12, seed=.27), car("pickup_66.flat", -99.6, -84.0, 0, 9, seed=.72)]
    signs = [["spray", "NO MORE BUSES", 32.0, 3.05, 16.82, 180, 90, {"vis": 90, "color": [.50, .06, .05]}], ["spray", "WE ARE FULL.\nWE ARE SORRY.", 23.45, 5.6, -14.4, 90, 74, {"vis": 110, "color": [.10, .10, .10]}], ["spray", "SITE 3 HAS BEDS\nSITE 3 LIES", 45.6, 2.0, 28.83, 180, 30, {"vis": 40, "color": [.10, .10, .10]}]]
    ink, red, chalk = [.09, .09, .10], [.46, .06, .05], [.80, .78, .70]
    inside = [("spray", "NOBODY TOUCHES\nTHE PLUGS", 24.33, 1.55, 17.62, -90, 13, red, 1), ("spray", "3:12", 30.43, 1.7, 40.0, -90, 40, ink, 0), ("spray", "THE BAND COMES OFF", 0.41, 1.75, -28.0, -90, 20, ink, 1), ("stencil", "BED 9\nDO NOT TURN OFF", -17.35, 1.62, 18.24, 180, 9, ink, 0),
              ("spray", "THEY KNOCKED", -10.9, 1.9, 9.0, 90, 24, red, 0), ("spray", "SOUTH-EAST", -19.9, 2.1, -17.4, 90, 22, ink, 0), ("spray", "ELEVEN STARS", 13.9, 2.5, 24.3, -90, 10, chalk, 0), ("spray", "COFFEE: YES\nHOPE: ASK PRUITT", 38.2, 2.2, 43.1, 0, 14, ink, 0), ("spray", "SORRY WE DID NOT\nTELL YOU WHY", 14.6, 2.0, 16.9, 180, 20, ink, 0)]
    signs += [[st, t, x, y, z, yaw, size, {"lv": lv, "vis": 18, "color": c}] for st, t, x, y, z, yaw, size, c, lv in inside]
    return {"out": out, "cars": cars, "signs": signs}
