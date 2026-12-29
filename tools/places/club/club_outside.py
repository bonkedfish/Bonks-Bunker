"""club_outside.py - D-227 what the Kearney Country Club looks like from outside, and its grounds: roofs, dormers, veranda, carriage porch, terrace, turning circle, gate, hedges, lamps,
parking, pool deck, tennis, walls (used by club_plan.py; same frame as club_house_plan.py). Things far from the house say on_ground: their height comes from the map's own ground."""
import math
BRICK, CLAP, STONE = [.42, .265, .20], [.71, .68, .59], [.62, .57, .47]
ROOF = [.335, .32, .30]
WHITE = [.78, .76, .69]
RING = (-15.0, 18.5, 11.0)     # the turning circle: middle, radius
G = {"on_ground": True}


def skin():
    base = lambda up: [[-.6, .55, "ledgestone", STONE], [.55, 3.5, "brick", BRICK], [3.5, 7.0, "siding", up]]
    return {"all": base(CLAP)}


def roofs():
    c = {"color": ROOF, "mat": "shingle", "soffit": [.62, .59, .51], "fascia": WHITE}
    out = [["gable", 0, 0, 0, {**c, "rect": [-24, -24, 24, -6], "axis": "x", "y0": 7.0, "y1": 13.3, "out": .7, "wall": ["siding", CLAP]}],
           ["gable", 0, 0, 0, {**c, "rect": [-24, -15.0, -6, 4], "axis": "z", "y0": 7.0, "y1": 13.3, "out": .7, "wall": ["siding", CLAP], "open": [0]}],
           ["gable", 0, 0, 0, {**c, "rect": [10, -15.0, 24, -5.7], "axis": "z", "y0": 7.0, "y1": 11.9, "out": .6, "wall": ["siding", CLAP], "open": [0]}],
           ["club_roof_solid", 0, 0, 0, {"rect": [-24.7, -24.7, 24.7, -5.3], "axis": "x", "y0": 6.6, "y1": 13.3}], ["club_roof_solid", 0, 0, 0, {"rect": [-24.7, -15, -5.3, 4.7], "axis": "z", "y0": 6.6, "y1": 13.3}]]
    out += [["club_gable", -15, 4.16, 180, {"half": 8.8, "y0": 7.0, "y1": 13.1, "round": .75}], ["club_gable", 17, -5.54, 180, {"half": 6.8, "y0": 7.0, "y1": 11.7, "round": .6}],
            ["club_gable", 24.16, -15, -90, {"half": 8.8, "y0": 7.0, "y1": 13.1, "round": .7}], ["club_gable", -24.16, -15, 90, {"half": 8.8, "y0": 7.0, "y1": 13.1, "round": .7}]]
    for x in (-2.6, 2.0, 6.6): out.append(["club_dormer", x, -7.2, 180, {"up": 7.0 + 1.2 * .7 - .12, "color": ROOF, "wall": CLAP}])
    for x in (-18.0, -11.0, -3.0, 5.0, 13.0): out.append(["club_dormer", x, -22.8, 0, {"up": 7.0 + 1.2 * .7 - .12, "color": ROOF, "wall": CLAP}])
    out += [["club_chimney", -11.0, -12.0, 0, {"y0": 8.5, "y1": 15.3, "w": 1.7, "d": 1.1, "roof": 11.2, "color": BRICK}], ["club_chimney", 24.62, -15.0, -90, {"y0": -.5, "y1": 15.6, "w": 1.5, "d": .95, "foot": 3.0, "shoulder": 5.2, "color": BRICK, "solid": True}],
            ["club_chimney", 4.5, -20.6, 0, {"y0": 8.0, "y1": 14.2, "w": 1.0, "d": 1.0, "roof": 9.6, "color": BRICK}], ["club_cupola", 2.0, -15.0, 0, {"y": 13.5, "wind": 215}]]
    return out


def windows(openings):
    """The white casing, bars and shutters over every glass opening; a wall's outside is where the frame looks."""
    out = []
    for axis, at, holes in openings:
        for h in holes:
            if h[4] not in ("glass", "dark"): continue
            m, w = (h[0] + h[1]) / 2, h[1] - h[0]
            out_dir = {("x", 4): 1, ("x", -6): 1, ("x", -24): -1, ("z", -24): -1, ("z", 24): 1, ("z", -6): 1}[(axis, at)]
            f = at + out_dir * .152
            x, z, yaw = (m, f, 180 if out_dir > 0 else 0) if axis == "x" else (f, m, -90 if out_dir > 0 else 90)
            low = h[2] < 3.5
            out.append(["club_window", x, z, yaw, {"w": w, "y0": h[2], "y1": h[3], "shutters": h[4] == "glass" and w < 3.4 and h[2] > .6 and not (axis == "z" and at == -6), "box": low and h[4] == "glass" and h[2] > .6 and h[0] % 3 < 1.6, **({"rows": 2} if h[3] - h[2] < 1.2 else {})}])
    return out


def house():
    out = roofs()
    out += [["club_cornice", -15, 4.152, 180, {"w": 18.3, "y": 7.0}], ["club_cornice", 9, -5.848, 180, {"w": 30, "y": 7.0}], ["club_cornice", 0, -24.152, 0, {"w": 48.3, "y": 7.0}], ["club_cornice", -24.152, -10, 90, {"w": 28.3, "y": 7.0}], ["club_cornice", 24.152, -15, -90, {"w": 18.3, "y": 7.0}], ["club_cornice", -5.848, -1, -90, {"w": 10.3, "y": 7.0}]]
    for x, z, yaw, w in ((-15, 4.15, 180, 18.4), (0, -24.15, 0, 48.4), (-24.15, -10, 90, 28.4), (24.15, -15, -90, 18.4), (-5.85, -1, -90, 10.2), (17, -5.85, 180, 14)): out.append(["club_belt", x, z, yaw, {"w": w, "y": 3.5}])
    # the long veranda, balcony on top
    out.append(["club_veranda", 9.15, -5.85, 180, {"w": 29.7, "d": 4.6, "high": 3.6, "bays": 9, "ways": [[11.4, 2.4], [3.2, 2.4], [-7.9, 2.4], [-13.2, 2.0]]}])
    out.append(["club_porte", -15, 4.15, 180, {"w": 8.6, "d": 7.7, "y": 3.5, "peak": 6.3, "color": ROOF}])
    for x in (-11.6, -18.4): out.append(["club_urn", x, 5.0, 0, {"size": 1.0}])
    for x, h in ((-23.3, 5.6), (-7.0, 4.2)): out.append(["vines", x, 4.02 + .14, 180, {"w": 1.8, "h": h}])
    for z, h in ((-22.5, 6.0), (-14.8, 5.0), (-6.8, 5.5)): out.append(["vines", -24.16, z, 90, {"w": 2.4, "h": h}])
    out += [["vines", 24.16, -7.4, -90, {"w": 2.2, "h": 6.0}], ["vines", 24.16, -18.2, -90, {"w": 2.6, "h": 6.4}]]
    return out


def terrace():
    out = [["club_paving", 0, 0, 0, {"rects": [[-5.7, -1.1, 26.0, 7.6]], "y": .04, "weeds": 60}], ["club_paving", 0, 0, 0, {"rects": [[24.4, -13.0, 26.0, -1.1], [26.0, -9.4, 30.0, -6.6]], "y": .04, "weeds": 14}],
           ["club_paving", 0, 0, 0, {"rects": [[-20.4, 4.3, -9.6, 5.1]], "y": .05, "mat": "stone_floor"}],
           ["club_rail", 2.4, 7.5, 0, {"w": 15.6, "balls": True}], ["club_rail", 20.0, 7.5, 0, {"w": 11.6, "balls": True}], ["club_rail", -5.6, 3.4, 90, {"w": 8.0}], ["club_rail", 25.9, 3.6, 90, {"w": 7.6, "balls": True}]]
    for x, z, st, n in ((-2.6, 2.2, "open", 4), (2.6, 4.6, "torn", 3), (7.4, 1.8, "open", 4), (17.0, 4.4, "open", 4), (21.6, 1.6, "none", 2), (22.6, 5.4, "torn", 3)): out.append(["club_parasol", x, z, x * 31 % 360, {"state": st, "n": n, "color": [[.13, .27, .18], [.40, .11, .09]][int(x) % 2]}])
    for x in (10.6, 12.8): out.append(["club_urn", x, 7.5, 0, {"size": 1.15}])
    out += [["club_ball_machine", 14.6, 3.2, 200, {"gun": True}], ["club_balls", 14.0, 1.0, 0, {"rad": 2.6, "n": 60}], ["mess", 4.6, 2.6, 0, {"rad": 2.2, "n": 22}], ["mess", 19.2, 2.6, 0, {"rad": 2.0, "n": 18}]]
    # beds under the windows, hedge along the entrance wing
    out += [["club_hedge", -21.4, 5.2, 0, {"w": 4.6, "h": .9}], ["club_hedge", -8.4, 5.2, 0, {"w": 3.8, "h": .9}], ["club_hedge", -25.4, -4.0, 90, {"w": 14.0, "h": 1.0}], ["club_hedge", -25.4, -23.2, 90, {"w": 2.6, "h": 1.0}], ["green_bed", 24.9, -21.4, 90, {"w": 4.0, "d": 1.0}]]
    return out


def ring():
    cx, cz, R = RING
    out = [["club_golfer", cx, cz, 0, {**G}]]
    n = 14
    for i in range(n):   # a low hedge round the founder, open towards the door and the drive
        a = 2 * math.pi * (i + .5) / n
        if abs(math.sin(a)) < .3: continue
        r = 5.4; x, z = cx + r * math.sin(a), cz + r * math.cos(a)
        out.append(["club_hedge", round(x, 2), round(z, 2), round(math.degrees(a), 1), {**G, "w": 2 * math.pi * r / n + .1, "h": .62, "t": .55, "dense": 34}])
    for a in (20, 100, 170, 245, 320):
        x, z = cx + (R + 3.4) * math.sin(math.radians(a)), cz + (R + 3.4) * math.cos(math.radians(a))
        if z > 6.5: out.append(["club_lamp", round(x, 2), round(z, 2), 0, {**G, "lit": a in (100, 245, 20), "lean": 4 if a == 320 else 0}])
    out += [["flag_pole", cx - 5.8, cz + 3.6, 0, {**G, "h": 9, "len": 2.2}], ["club_board", cx + 3.3, cz + 7.2, 160, {**G, "lines": "DRESS CODE|COLLARS|LONG SOCKS|NO DENIM", "w": 1.5, "h": 1.15, "foot": .7, "size": .2}],
            ["club_board", cx - 7.6, cz + 12.0 + 1.6, 200, {**G, "lines": "NO OUTSIDE FOOD|YOU ARE OUTSIDE FOOD", "w": 1.9, "h": .7, "foot": .8, "paint": "raider"}]]
    return out


def drive():
    """From the bridge over the canal up to the circle: the gate, the hut with the list, hedges, lamps, boards."""
    X = 2.3
    out = []
    for s, t in ((-1, "KEARNEY|COUNTRY CLUB|SINCE 1915"), (1, "PRIVATE|MEMBERS ONLY|WE MEAN IT")):
        out.append(["club_pier", X + s * 4.7, 99.0, 180, {**G, "h": 2.7, "text": t}])
        out.append(["club_irongate", X + s * 4.25, 98.7, {-1: 78, 1: -70}[s], {**G, "w": 3.7, "dir": -s, "tilt": 0 if s < 0 else 3}])
        for i in range(2): out.append(["club_wall", X + s * (6.9 + i * 3.4), 99.0 + i * .2, s * (-4 - 4 * i), {**G, "w": 3.5, "h": 1.35 - .25 * i}])
        for z in (90.5, 76.5, 62.5): out.append(["club_lamp", X + s * 4.9, z, 0, {**G, "lit": (z + s) % 28 < 14, "lean": 6 if z == 76.5 and s > 0 else 0}])
        for i, z in enumerate((94.4, 87.0, 82.6, 80.0, 73.0, 69.0)):
            if s > 0 and z == 69.0: continue     # the path to the courts
            out.append(["club_hedge", X + s * 6.0, z, 90, {**G, "w": 4.2 if i in (1, 2, 4) else 3.0, "h": 1.15, "dead": .12 + .06 * i, "follow": True}])
    out += [["club_booth", X + 6.4, 93.6, 90, {**G}], ["club_boom", X + 4.1, 96.0, 180, {**G, "w": 6.6, "angle": -58}], ["club_board", X + 5.0, 91.4, 160, {**G, "lines": "STATE YOUR|HANDICAP", "w": 1.3, "h": .75, "foot": .9, "paint": "raider"}],
            ["club_board", X - 6.0, 103.6, 200, {**G, "lines": "WAITING LIST|EST. WAIT: 11 YEARS|DO NOT FEED|THE APPLICANTS", "w": 2.0, "h": 1.3, "foot": .8, "size": .22}],
            ["sandbags", X - 5.4, 95.6, 90, {**G, "w": 2.6, "rows": 4}], ["drum", X + 8.6, 96.2, 0, {**G, "lit": True}], ["bench", X + 8.0, 90.4, -90, {**G}]]
    return out


def lot():
    """Members' parking on its own level step beside the drive: asphalt, stalls, islands, valet stand."""
    up = 25.2 - 28.6
    x0, x1, z = -35.0, -7.5, 54.0
    rects = [[x0, z - 7.7, x1, z - 2.3], [x0, z + 2.3, x1, z + 7.7]]
    out = [["lot", 0, 0, 0, {"up": up, "rects": rects, "stalls": [[x1 - .2, z - 2.3, 180, 10], [x0 + .3, z + 2.3, 0, 10]], "color": [.235, .23, .225]}]]
    for x, y in ((-34.2, 46.8), (-34.2, 61.2), (-21.2, 46.6), (-8.3, 61.2)): out.append(["club_lamp", x, y, 0, {"up": up, "h": 3.8, "lit": x == -21.2}])
    out += [["club_board", -6.6, 50.6, -90, {**G, "lines": "MEMBERS PARKING|ALL OTHERS|WILL BE TOWED|AND EATEN", "w": 1.7, "h": 1.2, "foot": .8, "size": .2}], ["club_hedge", -21.2, 64.0, 0, {"up": up, "w": 27.0, "h": 1.0, "dense": 30}], ["club_hedge", -36.4, 54.0, 90, {"up": up, "w": 17.0, "h": 1.0, "dense": 30}],
            ["mess", -24, 51, 0, {"up": up + .04, "rad": 2.0, "n": 18}], ["cart", -12, 58.6, 40, {"up": up + .04, "tilt": 86}]]
    return out


def pool():
    kid = [[36, -33.5], [41.5, -32.5], [44.8, -29], [44.5, -24], [42, -20], [41, -15.5], [37, -13.5], [33, -15], [31.2, -19.5], [33, -24], [34, -29]]
    deck = [.56, .53, .46]
    out = [["club_paving", 0, 0, 0, {"rects": [[30.0, -40.6, 51.0, -34.0], [30.0, -13.0, 51.0, -7.0], [46.0, -34.0, 51.0, -13.0], [17.0, -40.6, 30.0, -24.4], [24.4, -24.4, 30.0, -7.0]], "y": .05, "color": deck, "not": [[17.9, -39.7, 28.9, -34.7]], "weeds": 60}],
           ["club_pool", 0, 0, 0, {"poly": kid, "depth": 1.65, "opening": [30.0, -34.0, 46.0, -13.0], "ramp": {"bottom": [40.2, -26.5], "top": [44.6, -26.5], "width": 1.8}, "puddle": [38, -28.6, 1.7], "color": deck}],
           ["club_wading", 22.6, -28.0, 0, {"rad": 3.4}], ["club_wall", 34.0, -41.4, 180, {"w": 34.4, "h": 2.5}], ["club_wall", 16.7, -37.6, 90, {"w": 7.0, "h": 1.6}]]
    for i, (x, z, y) in enumerate(((25.4, -12.0, 10), (27.2, -11.6, -4), (29.0, -12.2, 6), (47.8, -30.0, 82), (48.0, -27.4, 96), (47.6, -24.2, 88), (48.4, -20.2, 140), (32.2, -37.6, 186), (35.0, -37.2, 172))): out.append(["lounger", x, z, y, {"up": .05}])
    for x, z, st in ((25.2, -13.8, "open"), (48.6, -28.6, "torn"), (33.6, -38.2, "open"), (43.0, -9.6, "open")): out.append(["club_parasol", x, z, 20, {"up": .05, "state": st, "n": 2 if x > 40 else 0, "color": [.40, .11, .09]}])
    out += [["cabana", 47.6, -37.6, 180, {"up": .05}], ["cabana", 43.0, -37.8, 180, {"up": .05}], ["guard_chair", 46.8, -17.0, 90, {"up": .05}], ["club_board", 30.6, -6.2, 180, {"lines": "POOL RULES|1 NO RUNNING|2 NO APPLICANTS|3 NO WATER", "w": 1.4, "h": 1.1, "foot": .7, "size": .18}],
            ["club_cart", 39.2, -16.6, 24, {"up": -1.6, "tilt": 11, "number": "7", "bags": 1}], ["club_balls", 37.4, -20.6, 0, {"up": -1.6, "rad": 2.6, "n": 70}], ["float", 36.0, -23.0, 40, {"up": -1.58}]]
    # the fence: white rail towards the house, two gates; iron mesh is for the courts
    out += [["club_rail", 17.0, -30.6, 90, {"w": 7.4}], ["club_rail", 20.6, -26.8, 0, {"w": 7.2}], ["club_rail", 51.0, -30.0, 90, {"w": 20.0}], ["club_rail", 51.0, -11.0, 90, {"w": 7.6}], ["club_rail", 41.0, -7.0, 0, {"w": 20.0}], ["club_hedge", 40.0, -5.6, 0, {"w": 19.0, "h": .9, "dense": 32}]]
    return out


def courts():
    up = 21.05 - 28.6
    a, b, z = 67.6, 85.0, 63.5
    out = [["club_paving", 0, 0, 0, {"up": up, "rects": [[58.6, 47.8, 94.0, 79.2]], "y": .03, "mat": "concrete", "color": [.24, .33, .27]}], ["club_court", a, z, 0, {"up": up}], ["club_court", b, z, 0, {"up": up, "in": [.33, .22, .18]}]]
    for x, zz, yaw, w in ((58.6, 54.6, 90, 13.6), (58.6, 72.4, 90, 13.6), (94.0, 63.5, 90, 31.4), (76.3, 47.8, 0, 35.4), (76.3, 79.2, 0, 35.4)): out.append(["club_fence", x, zz, yaw, {"up": up, "w": w}])
    out += [["club_board", 57.4, 60.2, -90, {"up": up, "lines": "COURTS|TENNIS SHOES|OR NO SHOES", "w": 1.3, "h": .9, "foot": .9, "size": .2}],
            ["bench", 76.3, 60.0, 90, {"up": up + .03}], ["bench", 76.3, 67.0, 90, {"up": up + .03}], ["guard_chair", 76.3, 63.5, 90, {"up": up + .03}], ["club_ball_machine", 85.0, 72.6, 0, {"up": up + .03}], ["mess", 88, 70, 0, {"up": up + .04, "rad": 2.4, "n": 24}],
            ["club_net", 72.0, 44.6, 180, {"up": up, "n": 5}]]
    return out


def back():
    """The delivery yard and the bank up to the tenth green."""
    out = [["club_paving", 0, 0, 0, {"rects": [[-14, -30.2, 14.6, -24.3]], "y": .04, "mat": "concrete", "color": [.44, .43, .40], "not": [[1.8, -29.4, 3.8, -24.0]], "weeds": 40}], ["club_wall", -16.4, -31.6, 180, {"w": 19.0, "h": 1.55}], ["club_wall", 5.4, -31.6, 180, {"w": 20.0, "h": 1.7}],
           ["club_steps", -5.6, -30.6, 180, {"w": 2.4, "h": 1.75, "d": 3.4}], ["dumpster", 11.6, -28.6, 0, {}], ["cartons", 8.6, -25.4, 10, {"n": 5}], ["pallets", 13.4, -25.6, 20, {"n": 6}], ["propane", -10.6, -26.0, 0, {}], ["club_cart", -2.2, -27.4, 70, {"number": "12", "bags": 0}], ["club_board", 7.6, -24.2, 0, {"lines": "DELIVERIES|KNOCK TWICE|THEN RUN", "w": .9, "h": .7, "foot": 0, "y": 1.75, "paint": "raider"}]]
    return out


def lamps():
    out = [[-15, 3.0, 8.0, [1.0, .82, .55], 2.2, 13.0, {"out": True}]]
    for x in (-2.0, 5.4, 12.8, 20.2): out.append([x, 3.0, -3.6, [1.0, .80, .52], 1.2, 9.0, {"out": True}])
    return out


def everything(openings):
    return house() + windows(openings) + terrace() + ring() + drive() + lot() + pool() + courts() + back()


def roads():
    """Drives of our own: they are laid by the map builder like any street."""
    cx, cz, R = RING; n = 24
    circle = [[round(cx + R * math.sin(2 * math.pi * i / n), 2), round(cz + R * math.cos(2 * math.pi * i / n), 2)] for i in range(n + 1)]
    join = circle[3]
    main = {"highway": "unclassified", "surface": "asphalt", "name": "19th Avenue"}; serv = {"highway": "service", "surface": "asphalt"}; walk = {"highway": "footway", "surface": "concrete"}
    return [{"line": [[2.3, 115.74], [2.3, 104], [2.2, 60], [1.2, 51], [-1.0, 42.5], [-3.8, 34.5], join], "tags": main}, {"line": circle, "tags": serv}, {"line": [[1.6, 54.0], [-34.6, 54.0]], "tags": serv},
            {"line": [[4.9, 66.4], [20, 67.2], [40, 68.0], [58.6, 63.6]], "tags": walk}, {"line": [[11.7, 7.6], [11.7, 11.6], [27.0, 13.6], [31.6, 17.5]], "tags": walk}]
