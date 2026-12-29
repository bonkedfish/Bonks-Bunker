#!/usr/bin/env python3
"""motel_plans.py - D-224 writes data/landmarks/places/motels.json: three motels out of repeated rooms (run from the project root, then build_places and place_on_map.py).
A room is drawn once in its own frame (u along the front, v from its door inwards, 4.2 x 9.2 m: bedroom, bathroom behind) and put down turned by 0 / 90 / 180 / 270 degrees.
Only the rooms in `open` get walls, furniture, a door that opens (PlaceDoor) and loot; the others are a shut door and drawn curtains. Change a motel here, not in the json."""
import json, math, random
W, D, B = 4.2, 9.2, 2.6      # room width, depth, depth of its bathroom


class Motel:
    def __init__(s, seed, **kw):
        s.d = kw; s.R = random.Random(seed); s.d.update(walls={"n": [], "s": [], "w": [], "e": []}, parts=[], rooms=[], out=[], **{"in": []}); s.d.update(lights=[], loot=[], spawns=[], doors=[])

    def at(s, o, u, v):
        x, z, yaw = o; a = math.radians(yaw); return round(x + u * math.cos(a) + v * math.sin(a), 3), round(z - u * math.sin(a) + v * math.cos(a), 3)

    def put(s, o, name, u, v, yaw=0, lv=0, **opt):
        x, z = s.at(o, u, v); 
        if lv: opt["lv"] = lv
        s.d["in"].append([name, x, z, (yaw + o[2]) % 360, opt])

    def wall(s, o, u0, v0, u1, v1, holes=(), lv=0, **opt):
        """A partition from (u0, v0) to (u1, v1) with holes [middle along u or v, width, kind, options]."""
        a, b = s.at(o, u0, v0), s.at(o, u1, v1); axis = "x" if abs(a[1] - b[1]) < .01 else "z"; k = 0 if axis == "x" else 1; hs = []
        for m, w, *rest in holes:
            p = s.at(o, m, v0) if abs(v0 - v1) < .01 else s.at(o, u0, m); hs.append([p[k], w, *rest])
        if lv: opt["lv"] = lv
        row = [axis, a[1 - k], min(a[k], b[k]), max(a[k], b[k]), hs, opt]
        if row not in s.d["parts"]: s.d["parts"].append(row)

    def room(s, o, no, lv, outer, wood, cloth, story="", locked=""):
        """o = [x, z, yaw] of the corner by the door (u 0..W, v 0 = the wall with the door). outer: the door wall is an outside wall."""
        R = s.R; c0, c1 = s.at(o, 0, 0), s.at(o, W, D - B); c2, c3 = s.at(o, 0, D - B), s.at(o, W, D); L = {"lv": lv} if lv else {}
        rect = lambda p, q: [min(p[0], q[0]), min(p[1], q[1]), max(p[0], q[0]), max(p[1], q[1])]
        s.d["rooms"] += [rect(c0, c1) + ["motel", L], rect(c2, c3) + ["bath", L]]
        s.wall(o, 0, 0, 0, D, lv=lv); s.wall(o, W, 0, W, D, lv=lv); s.wall(o, 0, D - B, W, D - B, [[3.2, .85, "swing", {"way": 1, "turn": R.randint(60, 120)}]], lv=lv); s.wall(o, 0, D, W, D, lv=lv)
        st = lambda: R.choice(["made", "slept", "slept", "bare"])
        two = R.random() < .6
        s.put(o, "ac", 2.6, .17, 180, lv)
        if two: s.put(o, "bed", W - 1.12, 2.45, 90, lv, color=cloth, wood=wood, state=st()); s.put(o, "nightstand", W - .32, 3.62, 90, lv, wood=wood, lit=R.random() < .5); s.put(o, "bed", W - 1.12, 4.85, 90, lv, color=cloth, wood=wood, state=st())
        else: s.put(o, "nightstand", W - .32, 2.2, 90, lv, wood=wood, lit=R.random() < .5); s.put(o, "bed", W - 1.12, 3.65, 90, lv, w=1.9, color=cloth, wood=wood, state=st()); s.put(o, "arm_chair", W - .75, 1.25, 130, lv, color=cloth)
        s.put(o, "dresser", .32, 4.1, 270, lv, wood=wood); s.put(o, "table", .75, 5.7, 0, lv, w=.7, d=.7, n=1, color=cloth); s.put(o, "picture", .1, 2.4, 270, lv, w=.7); s.put(o, "picture", W - .1, 3.6, 90, lv, w=.9, y=1.7)
        s.put(o, "bathroom", W * .5 - .55, D - .1, 0, lv, w=2.9); s.put(o, "wardrobe", .7, D - B - .1, 0, lv, wood=wood); s.put(o, "mess", 1.7, 3.0, 0, lv, rad=1.2, n=8)
        if story == "nap": s.put(o, "bedroll", 1.5, 2.2, 20, lv); s.put(o, "ammo", 1.0, 1.4, 0, lv); s.put(o, "stain", 1.6, 4.4, 0, lv, w=1.0, cell=13)
        elif story == "blood": s.put(o, "stain", 1.6, 3.4, 0, lv, w=1.9, cell=2); s.put(o, "stain", 2.0, 5.4, 0, lv, w=1.5, cell=13); s.put(o, "wall_mark", W - .09, 3.7, 90, lv, y=1.7, w=1.4, cell=15)
        elif story == "leaving": s.put(o, "suitcase", 1.5, 1.6, 30, lv, open=False)
        elif story == "siege": s.put(o, "wardrobe", 1.6, 1.4, 0, lv); s.put(o, "crate", 2.4, 1.2, 10, lv); s.put(o, "crate", 1.6, 1.3, -8, lv); s.put(o, "wall_mark", .1, 4.6, 270, lv, y=1.5, w=1.2, cell=7)
        elif story == "party": s.put(o, "mess", 2.0, 4.0, 0, lv, rad=1.5, n=30); s.put(o, "stain", 1.9, 3.0, 0, lv, w=1.0, cell=0)
        x, z = s.at(o, 1.9, 3.2); s.d["lights"].append([x, 2.3, z, [1.0, .80, .54], 1.3, 6.0, L])
        x, z = s.at(o, 2.6, D - 1.2); s.d["lights"].append([x, 2.3, z, [.92, 1.0, .92], .7, 3.6, L])
        x, z = s.at(o, .32, 6.05); s.d["loot"].append(["r%s_drawer" % no, "Nightstand Drawer", "place_motel", x, z, [.45, .55, .45], 0, L])
        if story in ("nap", "siege"): x, z = s.at(o, 3.7, 1.3); s.d["loot"].append(["r%s_stash" % no, "Footlocker", "raider_stash" if story == "siege" else "raider_ammo", x, z, [.7, .45, .45], 0, L])
        if story == "leaving": x, z = s.at(o, 3.0, 3.2); s.d["loot"].append(["r%s_case" % no, "Suitcase", "place_clothes", x, z, [.7, .3, .45], 0, dict(L, y=.64)])
        x, z = s.at(o, .30, 0); s.d["doors"].append(["r%s" % no, x, z, o[2] % 360, .95, dict(L, name="Room %s" % no, number=str(no), kind="motel", color=s.d.get("room_door"), h=2.1, **({"key": locked} if locked else {}))])

    def outer_row(s, side, first, n, lv, base, open_, skip, wood, cloth):
        """n rooms side by side along an outside wall; side n: from x = first to the right; side s: turned round."""
        hd = s.d["d"] / 2; y = 3.6 if lv else .12
        for i in range(n):
            if i in skip: continue
            no = base + i; o = [first + i * W, -hd, 0] if side == "n" else [-(first + i * W), hd, 180]
            du = lambda u: s.at(o, u, 0)[0]
            dr = sorted((du(.30), du(1.25))); wi = sorted((du(1.55), du(3.75)))
            if i in open_: s.d["walls"][side] += [[*dr, y, y + 2.1, "none"], [*wi, y + .85, y + 2.15, "window", {"broken": s.R.random() < .3}]]; s.room(o, no, lv, True, wood, cloth, open_[i])
            else: s.d["walls"][side] += [[*dr, y, y + 2.1, "shut", {"n": str(no)}], [*wi, y + .85, y + 2.15, "curtain"]]

    def done(s): return s.d


def motel6():
    m = Motel(6, name="Motel 6", at=[1756.1, 949.3], rot=-90.8, w=63.0, d=18.8, ways=[251849611], top=7.3, ceil=3.2, roof_y=6.95, storeys=2, radius=48,
              skin={"all": [[-.6, 7.3, "stucco", [.70, .64, .52]]]}, frame=[.36, .37, .40], curtain=[.22, .30, .44], room_door=[.18, .26, .42], steel_door=[.3, .32, .4], coping=[.24, .30, .46])
    wood, cloth = [.46, .32, .20], [.20, .30, .46]
    m.outer_row("n", -31.5, 15, 0, 101, {0: "nap", 3: "blood", 10: "leaving", 13: ""}, {6, 7, 8}, wood, cloth)
    m.outer_row("n", -31.5, 15, 1, 201, {4: "siege", 11: "party"}, set(), wood, cloth)
    m.outer_row("s", -31.5, 15, 0, 116, {2: "party", 8: ""}, set(), wood, cloth); m.outer_row("s", -31.5, 15, 1, 216, {}, set(), wood, cloth)
    # lobby, 12.6 m wide in the middle of the front
    m.d["walls"]["n"] += [[-5.9, -1.4, .7, 2.7, "glass", {"transom": 0, "bay": 1.5, "note": "motel_rules"}], [-.9, .9, .12, 2.7, "door"], [1.5, 5.9, .7, 2.7, "glass", {"transom": 0, "bay": 1.45, "broken": [2]}]]
    m.d["parts"] += [["z", -6.3, -9.4, 0, [], {}], ["z", 6.3, -9.4, 0, [], {}], ["x", 0.0, -6.3, 6.3, [], {}], ["x", -3.0, -6.3, 6.3, [[-4.6, 1.0, "swing", {"way": 1}], [4.0, 1.1, "open"]], {}], ["z", 1.6, -3.0, 0, [], {}]]
    m.d["rooms"] += [[-6.3, -9.4, 6.3, -3.0, "shop"], [-6.3, -3.0, 1.6, 0, "office"], [1.6, -3.0, 6.3, 0, "stock"]]
    m.d["in"] += [["front_desk", -3.0, -5.0, 0, {"w": 4.2, "back": 1.85}], ["sofa", 5.8, -7.4, 90, {"w": 1.9, "color": [.22, .30, .42]}], ["table", 4.3, -7.4, 0, {"rad": .4, "n": 0}], ["brochures", 2.6, -3.35, 0, {}], ["vending", 0.6, -3.5, 0, {}], ["plant", 1.6, -8.9, 0, {}], ["notice", -.9, -3.09, 0, {"print": "motel_rules", "w": .4}], ["notice", 5.6, -3.09, 0, {"print": "map_town", "w": .8}],
                  ["manager", -2.2, -.5, 0, {}], ["bunk", -5.6, -1.6, 0, {}], ["tv", .6, -2.92, 180, {}], ["ice", 5.6, -1.0, 90, {}], ["vending", 2.4, -.5, 0, {"color": [.5, .1, .08]}], ["cartons", 4.0, -.7, 0, {}], ["mess", 1.0, -7.0, 0, {"rad": 2.0, "n": 22}], ["stain", 2.6, -5.2, 0, {"w": 1.6, "cell": 13}]]
    m.d["out"] += [["walkway", 0, -9.55, 0, {"w": 63.0, "d": 2.2, "gaps": [[-31.2, -29.4], [29.4, 31.2]]}], ["stairs_out", -24.0, -12.65, 180, {"w": 1.6}], ["stairs_out", 24.0, -12.65, 0, {"w": 1.6}], ["walkway", -30.3, -11.75, 0, {"w": 1.8, "d": 1.8, "ends": [-1.0], "top": 3.5}], ["walkway", 30.3, -11.75, 0, {"w": 1.8, "d": 1.8, "ends": [1.0], "top": 3.5}], ["walkway", 0, 9.55, 180, {"w": 63.0, "d": 1.6, "open_ends": False}],
                   ["band", 0, 0, 0, {"rect": [-31.6, -9.5, 31.6, 9.5], "y0": 6.55, "y1": 7.2, "out": 2.35, "color": [.22, .28, .44], "stripe": [.62, .14, .10], "sides": "ns"}],
                   ["tower", 0, 0, 0, {"rect": [-4.6, -12.2, 4.6, -11.9], "y0": 3.1, "y1": 8.6, "skin": ["stucco", [.22, .28, .44]], "solid": False}], ["wall_word", 0, -12.24, 0, {"y": 6.9, "text": "MOTEL 6", "font": "oswald", "size": 1.5, "ink": [1.0, .30, .16], "lit": 1, "depth": .12}], ["wall_word", 0, -12.24, 0, {"y": 5.2, "text": "WE'LL LEAVE", "font": "oswald", "size": .55, "ink": [.92, .88, .76], "lit": -1, "depth": .06}], ["wall_word", 0, -12.24, 0, {"y": 4.4, "text": "THE LIGHT ON", "font": "oswald", "size": .55, "ink": [1.0, .96, .84], "lit": -1, "depth": .06}],
                   ["walk", 0, 0, 0, {"rects": [[-31.5, -11.2, 31.5, -9.35], [-31.5, 9.35, 31.5, 11.2]]}], ["lot", 0, 0, 0, {"rects": [[-33.0, -17.2, 20.6, -11.2]], "stalls": [[20.0, -12.2, 180, 19]]}],
                   ["pole_sign", -30.6, -15.4, 90, {"h": 14.0, "boards": [{"y": 12.2, "w": 5.0, "h": 3.0, "text": "MOTEL 6", "font": "oswald", "size": 1.3, "face": [.16, .22, .42], "ink": [1.0, .34, .2], "lit": 1}, {"y": 9.6, "w": 4.2, "h": 1.5, "text": "VACANCY", "font": "oswald", "size": .6, "face": [.86, .84, .75], "ink": [.1, .1, .1], "lit": 0, "two": "LOTS OF IT", "font2": "oswald", "size2": .34}]}],
                   ["bin", 7.0, -10.6, 0, {}], ["bin", -14.0, -10.6, 0, {}], ["cart", -20.0, -13.0, 50, {"tilt": 80}], ["dumpster", 22.4, -14.4, 90, {}], ["scrap_wall", 14.0, -14.0, 90, {"w": 4.0}], ["drum", 11.0, -14.6, 0, {}]]
    m.d["lights"] += [[-3.0, 2.7, -6.2, [1.0, .88, .66], 1.6, 7.5, {}], [3.4, 2.7, -6.4, [1.0, .88, .66], 1.4, 7.0, {}], [-2.6, 2.7, -1.5, [1.0, .86, .62], 1.1, 6.0, {}], [0, 5.4, -13.6, [1.0, .5, .36], 1.4, 10, {"out": True}]]
    m.d["loot"] += [["till", "Front Desk Drawer", "bar_register", -4.5, -4.95, [.45, .3, .4], 0, {"y": 1.13}], ["safe", "Office Safe", "place_safe", 1.0, -.6, [.6, .8, .6], 0, {}], ["linen", "Linen Cart", "place_ward", 3.0, -2.5, [1.1, 1.1, .5], 0, {}], ["lost", "Lost and Found Box", "place_lost", -5.8, -2.6, [.5, .5, .5], 0, {}]]
    m.d["spawns"] += [["a", "zombie_shambler", 2.6, -5.6, 180, 0], ["b", "zombie_shambler", -22.0, -13.6, 0, 0], ["c", "raider_gunner", -13.6, -10.6, 0, 1], ["d", "raider_gunner", 13.6, -10.6, 0, 1], ["e", "zombie_runner", -17.0, -12.6, 0, 0], ["f", "zombie_shambler", 9.0, -13.2, 0, 0]]
    return m.done()


def super8():
    m = Motel(8, name="Super 8", at=[1753.9, 25.1], rot=88.5, w=65.4, d=20.4, ways=[492818676], top=6.5, ceil=3.1, roof_y=6.4, radius=48,
              skin={"all": [[-.6, 1.0, "brick", [.44, .28, .22]], [1.0, 6.5, "stucco", [.74, .69, .56]]]}, frame=[.30, .20, .14], curtain=[.44, .16, .12], room_door=[.34, .18, .12], steel_door=[.3, .2, .15])
    wood, cloth = [.38, .24, .15], [.44, .14, .10]; hd = 10.2
    fr = {1: "leaving", 4: "", 11: "blood"}; bk = {2: "nap", 6: "party", 12: "siege"}
    for row, op, base in (("n", fr, 101), ("s", bk, 120)):
        for i in range(15):
            x0 = -31.5 + i * W
            if row == "n" and i in (6, 7, 8): continue
            o = [x0 + W, -1.0, 180] if row == "n" else [x0, 1.0, 0]; no = base + i
            wi = [x0 + 1.0, x0 + 3.2]; m.d["walls"][row] += [[*wi, .97, 2.45, "curtain"], [*wi, 3.95, 5.4, "curtain"]]
            # the bathroom is at the far end: these rooms have their window over the tub, so it stays curtained
            if i in op: m.wall(o, 0, 0, W, 0, [[.775, .95, "none", {"y1": 2.1}]]); m.room(o, no, 0, False, wood, cloth, op[i])
            else:
                m.wall(o, 0, 0, W, 0); x, z = m.at(o, .775, -.09); m.d["in"].append(["shut_door", x, z, o[2] % 360, {"n": str(no), "color": [.34, .18, .12]}])
    for i in (6, 7, 8): m.d["walls"]["n"] += [[-31.5 + i * W + 1.0, -31.5 + i * W + 3.2, 3.95, 5.4, "curtain"]]
    m.d["walls"]["n"] += [[-5.8, -1.6, .7, 2.6, "glass", {"transom": 0, "bay": 1.4}], [-1.0, 1.0, .12, 2.6, "door"], [1.6, 5.8, .7, 2.6, "glass", {"transom": 0, "bay": 1.4, "boards": [1]}]]
    m.d["walls"]["e"] += [[-.7, .7, .12, 2.35, "steel"]]; m.d["walls"]["w"] += [[-.7, .7, .12, 2.35, "steel"]]
    m.d["parts"] += [["z", -6.3, -10.2, -1.0, [], {}], ["z", 6.3, -10.2, -1.0, [], {}], ["x", -1.0, -6.3, 6.3, [[0, 3.0, "arch", {"y1": 2.5}]], {}], ["z", -31.5, -1.0, 1.0, [], {}], ["z", 31.5, -1.0, 1.0, [], {}]]
    m.d["parts"][-1][4] = [[0, 1.3, "open"]]; m.d["parts"][-2][4] = [[0, 1.3, "open"]]
    m.d["rooms"] += [[-32.7, -1.0, -10.5, 1.0, "hall"], [-10.5, -1.0, 10.5, 1.0, "hall"], [10.5, -1.0, 32.7, 1.0, "hall"], [-6.3, -10.2, 6.3, -1.0, "lobby"]]; m.d["tints"] = {"hall.floor": [.36, .14, .12], "hall": [[.40, .27, .18], [.72, .64, .48]], "lobby.floor": [.34, .13, .11]}
    m.d["in"] += [["front_desk", 3.6, -3.4, 0, {"w": 4.0, "back": 2.2}], ["fireplace", -6.2, -5.8, 270, {}], ["sofa", -3.8, -7.6, 180, {"w": 1.9, "color": [.40, .16, .12]}], ["arm_chair", -3.6, -4.4, 20, {"color": [.36, .28, .18]}], ["arm_chair", -4.6, -4.0, -10, {"color": [.36, .28, .18]}], ["table", -4.2, -5.9, 0, {"rad": .4, "n": 0}], ["buffet", 4.4, -8.4, 0, {"w": 2.8, "pizza": False, "color": [.38, .24, .15], "mat": "wood"}], ["coffee", 1.9, -9.6, 180, {"up": .8}], ["steel_table", 1.9, -9.7, 180, {"w": 1.2, "d": .5}], ["brochures", 1.9, -1.35, 0, {}], ["vending", -2.0, -1.5, 0, {}], ["plant", -5.8, -9.6, 0, {}], ["notice", -2.6, -1.09, 0, {"print": "motel_rules", "w": .45}], ["mess", 0, -6.0, 0, {"rad": 2.2, "n": 22}], ["mess", 16.0, 0, 0, {"rad": .8, "n": 12}], ["stain", -14.0, 0, 0, {"w": 1.7, "cell": 13}], ["stain", 22.0, 0, 0, {"w": 1.5, "cell": 2}], ["wall_mark", -24.0, .91, 0, {"cell": 15, "w": 1.6, "y": 1.6}]]
    beams = []
    for s_, ax, L in ((-1, "n", 32.7), (1, "s", 32.7)):
        for i in range(32): beams.append(["column", 0, 0, 0, {"at": [round(-L + .2 + i * 2.1, 2), s_ * 10.36], "y0": 3.3, "h": 3.1, "w": .16, "color": [.26, .16, .11], "mat": "wood"}])
    m.d["out"] += [["gable", 0, 0, 0, {"rect": [-32.85, -10.35, 32.85, 10.35], "axis": "x", "y0": 6.4, "y1": 10.2, "out": .8, "color": [.30, .24, .21], "wall": ["stucco", [.74, .69, .56]], "fascia": [.28, .18, .12]}], ["gable", 0, 0, 0, {"rect": [-5.0, -14.4, 5.0, -1.0], "axis": "z", "y0": 6.3, "y1": 9.7, "out": .6, "color": [.30, .24, .21], "wall": ["stucco", [.76, .71, .58]], "fascia": [.28, .18, .12], "open": [1]}],
                   ["column", 0, 0, 0, {"at": [-4.6, -14.0], "h": 6.3, "w": .4, "color": [.28, .18, .12], "mat": "wood", "base": ["brick", [.44, .28, .22], 1.2]}], ["column", 0, 0, 0, {"at": [4.6, -14.0], "h": 6.3, "w": .4, "color": [.28, .18, .12], "mat": "wood", "base": ["brick", [.44, .28, .22], 1.2]}],
                   ["wall_box", 0, -14.86, 0, {"y": 6.75, "w": 5.4, "h": 1.3, "face": [.80, .62, .12], "text": "SUPER 8", "font": "oswald", "size": 1.0, "ink": [.70, .08, .05], "lit": 0}], ["band", 0, 0, 0, {"rect": [-32.75, -10.25, 32.75, 10.25], "y0": 3.15, "y1": 3.4, "out": .16, "color": [.26, .16, .11], "mat": "wood"}],
                   ["walk", 0, 0, 0, {"rects": [[-32.7, -12.2, 32.7, -10.2]]}], ["lot", 0, 0, 0, {"rects": [[-32.0, -17.0, 27.0, -12.2]], "stalls": [[-7.0, -12.4, 180, 9], [26.6, -12.4, 180, 7]]}],
                   ["pole_sign", 28.4, -16.4, 90, {"h": 12.0, "boards": [{"y": 10.2, "w": 4.4, "h": 3.0, "text": "SUPER 8", "font": "oswald", "size": 1.2, "face": [.80, .62, .12], "ink": [.70, .08, .05], "lit": 1, "two": "ROOMS 8.88", "size2": .5}]}], ["bench", 3.4, -11.4, 180, {}], ["bin", -2.0, -11.6, 0, {}], ["planter", -10.0, -11.4, 0, {"w": 3.0}], ["planter", 10.0, -11.4, 0, {"w": 3.0}], ["newspapers", 7.4, -11.4, 0, {}], ["cart", 14.0, -14.0, 30, {"tilt": -82}], ["mark", 20.0, -10.36, 0, {"y": 1.7, "w": 2.6, "h": 1.8, "cell": 15}]] + beams
    m.d["lights"] += [[-2.6, 2.6, -6.0, [1.0, .74, .44], 1.7, 8.0, {}], [3.4, 2.6, -5.0, [1.0, .82, .56], 1.5, 7.5, {}], [-21, 2.7, 0, [1.0, .82, .56], 1.0, 9.0, {}], [0, 2.7, 0, [1.0, .82, .56], .9, 7.0, {}], [20, 2.7, 0, [1.0, .82, .56], 1.0, 9.0, {}], [0, 5.2, -15.4, [1.0, .8, .36], 1.3, 9.0, {"out": True}]]
    m.d["loot"] += [["till", "Front Desk Drawer", "bar_register", 2.2, -3.35, [.45, .3, .4], 0, {"y": 1.13}], ["waffle", "Breakfast Fridge", "place_kitchen", 5.9, -6.6, [.7, 1.8, .9], 0, {}], ["linen", "Linen Cart", "place_ward", -5.6, -1.6, [1.1, 1.1, .5], 0, {}], ["safe", "Office Safe", "place_safe", 5.7, -1.7, [.6, .8, .6], 0, {}]]
    m.d["spawns"] += [["a", "zombie_shambler", 1.6, -6.8, 180, 0], ["b", "zombie_shambler", -16.0, 0, 90, 0], ["c", "zombie_runner", 24.0, 0, -90, 0], ["d", "zombie_shambler", 12.0, 0, 90, 0], ["e", "zombie_bloater", -28.0, 0, 90, 0], ["f", "zombie_shambler", -2.0, -3.0, 0, 0]]
    return m.done()


def victorian():
    m = Motel(9, name="New Victorian Inn", at=[1664.4, -107.6], rot=88.6, w=20.4, d=66.0, ways=[728194016], clear=[[-5, -27, 9], [9, 24, 9]], top=6.5, ceil=3.1, roof_y=6.4, radius=48,
              skin={"all": [[-.6, .8, "stone", [.52, .50, .46]], [.8, 3.4, "siding", [.52, .60, .56]], [3.4, 6.5, "siding", [.66, .58, .46]]]}, frame=[.76, .74, .66], curtain=[.46, .36, .28], room_door=[.40, .16, .18], steel_door=[.5, .2, .2])
    wood, cloth = [.36, .19, .12], [.42, .20, .22]
    lob = 11.0   # the lobby reaches this far back from the front (z -33)
    for row, op, base in (("e", {1: "", 5: "party", 8: "leaving"}, 101), ("w", {2: "blood", 6: "nap", 9: ""}, 120)):
        for i in range(12):
            z0 = -33 + lob + i * W
            o = [1.0, z0 + W, 90] if row == "e" else [-1.0, z0, 270]; no = base + i; wi = [z0 + 1.0, z0 + 3.2]
            m.d["walls"][row] += [[*wi, .97, 2.55, "curtain"], [*wi, 3.95, 5.5, "curtain"]]
            if i in op: m.wall(o, 0, 0, W, 0, [[.775, .95, "none", {"y1": 2.1}]]); m.room(o, no, 0, False, wood, cloth, op[i])
            else: m.wall(o, 0, 0, W, 0); x, z = m.at(o, .775, -.09); m.d["in"].append(["shut_door", x, z, o[2] % 360, {"n": str(no), "color": [.40, .16, .18]}])
    zc = -33 + lob; end = zc + 12 * W   # 28.4
    m.d["walls"]["n"] += [[-8.6, -5.6, .8, 2.7, "window", {"broken": True}], [-4.6, -2.0, .8, 2.7, "window"], [-1.0, 1.0, .12, 2.7, "door"], [2.0, 4.6, .8, 2.7, "window"], [5.6, 8.6, .8, 2.7, "window"]] + [[x, x + 2.0, 3.95, 5.5, "curtain"] for x in (-8.6, -5.0, -1.0, 3.0, 6.6)]
    m.d["walls"]["w"] += [[-31.5, -28.9, .8, 2.7, "window"], [-26.6, -24.0, .8, 2.7, "window"]]; m.d["walls"]["e"] += [[-31.5, -28.9, .8, 2.7, "window"]]; m.d["walls"]["s"] += [[-.7, .7, .12, 2.35, "steel"]]
    m.d["parts"] += [["x", zc, -10.2, -1.0, [], {}], ["x", zc, 1.0, 10.2, [], {}], ["z", 3.0, -33, zc, [[-29.6, 2.6, "arch", {"y1": 2.5}], [-24.0, 1.0, "swing", {"way": -1}]], {}], ["x", -26.6, 3.0, 10.2, [], {}], ["x", end, -10.2, -1.0, [], {}], ["x", end, 1.0, 10.2, [], {}], ["x", end, -1.0, 1.0, [[0, 1.3, "open"]], {}]]
    m.d["rooms"] += [[-10.2, -33, 3.0, zc, "palace"], [3.0, -33, 10.2, -26.6, "palace"], [3.0, -26.6, 10.2, zc, "office"], [-1.0, zc, 1.0, 3.2, "palace"], [-1.0, 3.2, 1.0, end, "palace"], [-10.2, end, 10.2, 33, "stock"]]
    m.d["tints"] = {"palace.floor": [.30, .10, .12], "palace": [[.34, .18, .11], [.42, .44, .34]]}
    m.d["in"] += [["front_desk", -4.6, zc - 2.4, 0, {"w": 4.2, "back": 2.25, "color": [.34, .18, .11]}], ["fireplace", -10.05, -27.6, 270, {"color": [.34, .18, .11]}], ["sofa", -7.0, -30.4, 180, {"w": 2.0, "color": [.42, .16, .18], "mat": "cloth"}], ["arm_chair", -7.8, -25.4, 0, {"color": [.42, .20, .20]}], ["arm_chair", -6.2, -25.2, 15, {"color": [.42, .20, .20]}], ["table", -7.0, -28.2, 0, {"rad": .5, "n": 0}], ["plant", -9.6, -32.4, 0, {}], ["plant", 2.4, -32.4, 0, {}], ["lamp", -5.0, -28.4, 0, {"y": 2.2, "ceil": 3.1, "kind": "lantern"}], ["brochures", 1.9, zc - .35, 0, {}],
                  ["table", 6.4, -30.6, 0, {"rad": .5, "n": 4, "chair": "bent"}], ["table", 8.6, -28.4, 0, {"rad": .5, "n": 4, "chair": "bent", "down": .5}], ["buffet", 6.4, -27.4, 0, {"w": 2.8, "pizza": False, "color": [.34, .18, .11], "mat": "wood"}], ["picture", 10.05, -29.6, 90, {"w": 1.1}], ["manager", 7.4, zc - .5, 0, {}], ["bunk", 9.4, -24.6, 0, {}], ["tv", 5.4, -26.5, 180, {}],
                  ["rack", -6.0, 32.6, 0, {"w": 4.4, "fill": "linen", "full": .8}], ["rack", 5.0, 32.6, 0, {"w": 4.4, "fill": "linen", "full": .7}], ["ice", 9.4, 30.4, 90, {}], ["vending", -9.6, 30.2, 270, {}], ["cartons", 3.0, 30.0, 0, {}], ["mop", -3.0, 32.2, 0, {}], ["mess", -3.0, -27.0, 0, {"rad": 2.2, "n": 18}], ["stain", 0, 8.0, 0, {"w": 1.6, "cell": 13}], ["stain", 0, -14.0, 0, {"w": 1.4, "cell": 2}], ["suitcase", .5, 16.0, 40, {"open": True}], ["wall_mark", -.91, 20.6, 270, {"cell": 15, "w": 1.5, "y": 1.6}]]
    m.d["out"] += [["gable", 0, 0, 0, {"rect": [-10.35, -33.15, 10.35, 33.15], "axis": "z", "y0": 6.4, "y1": 10.6, "out": .7, "color": [.30, .29, .31], "wall": ["siding", [.62, .36, .32]], "fascia": [.80, .78, .70]}]] + \
                  [["gable", 0, 0, 0, {"rect": [x0, z - 3.2, x1, z + 3.2], "axis": "x", "y0": 6.4, "y1": 9.0, "out": .45, "color": [.30, .29, .31], "wall": ["siding", [.62, .36, .32]], "fascia": [.80, .78, .70], "open": [op]}] for z in (-14, 6, 24) for x0, x1, op in ((3.0, 10.8, 0), (-10.8, -3.0, 1))] + \
                  [["tower", 0, 0, 0, {"rect": [-14.8, -35.2, -10.36, -30.4], "y0": 0, "y1": 9.4, "cap": "pyramid", "y2": 14.6, "skin": ["siding", [.62, .36, .32]], "color": [.30, .29, .31], "mat": "shingle", "fascia": [.80, .78, .70]}], ["porch", 0, 0, 0, {"x0": -7.2, "x1": 10.4, "z": -33.2, "depth": 2.8, "y": 3.0, "color": [.74, .72, .64], "roof": [.36, .35, .37], "mat": "shingle"}],
                   ["wall_box", 2.0, -36.3, 0, {"y": 3.75, "w": 7.4, "h": .95, "face": [.36, .12, .14], "text": "NEW VICTORIAN INN", "font": "oswald", "size": .62, "ink": [1.0, .9, .66], "lit": 0}],
                   ["lot", 0, 0, 0, {"rects": [[10.4, -33.0, 14.8, 33.0]]}], ["walk", 0, 0, 0, {"rects": [[-1.6, -39.0, 1.6, -36.0]]}], ["pole_sign", 6.8, -38.2, 90, {"h": 9.0, "gap": 2.6, "pole": [.74, .72, .64], "boards": [{"y": 7.4, "w": 5.0, "h": 2.2, "text": "NEW VICTORIAN INN", "font": "oswald", "size": .58, "face": [.36, .12, .14], "ink": [1.0, .9, .66], "lit": 0, "two": "BREAKFAST: LEGENDARY", "size2": .28}, {"y": 5.6, "w": 3.6, "h": .9, "text": "NO VACANCY", "font": "oswald", "size": .44, "face": [.86, .84, .75], "ink": [.62, .08, .06], "lit": 1}]}],
                   ["bench", 5.0, -33.7, 180, {}], ["planter", -4.4, -37.0, 0, {"w": 2.6}], ["bin", 1.9, -33.8, 0, {}], ["mark", 10.36, 12.0, 270, {"y": 1.8, "w": 2.6, "h": 1.8, "cell": 15}], ["dumpster", 5.0, 35.6, 180, {}]]
    m.d["lights"] += [[-6.0, 2.5, -28.6, [1.0, .72, .42], 1.7, 8.5, {}], [-3.6, 2.6, -24.0, [1.0, .78, .5], 1.4, 7.0, {}], [6.6, 2.6, -29.6, [1.0, .78, .5], 1.4, 7.0, {}], [6.4, 2.6, -24.2, [1.0, .84, .6], 1.0, 6.0, {}], [0, 2.7, -13, [1.0, .78, .5], 1.0, 9.0, {}], [0, 2.7, 4, [1.0, .78, .5], 1.0, 9.0, {}], [0, 2.7, 20, [1.0, .78, .5], 1.0, 9.0, {}], [0, 2.7, 30.6, [1.0, .9, .7], 1.0, 8.0, {}], [1.0, 3.2, -38.0, [1.0, .8, .5], 1.2, 9.0, {"out": True}]]
    m.d["loot"] += [["till", "Front Desk Drawer", "bar_register", -6.0, zc - 2.35, [.45, .3, .4], 0, {"y": 1.13}], ["safe", "Office Safe", "place_safe", 3.6, zc - .7, [.6, .8, .6], 0, {}], ["china", "China Cabinet", "place_lost", 9.4, -32.4, [1.2, 1.9, .5], 0, {}], ["linen", "Linen Closet Shelf", "place_ward", 0, 32.6, [2.0, 1.9, .5], 0, {}]]
    m.d["spawns"] += [["a", "zombie_shambler", -3.0, -30.0, 180, 0], ["b", "zombie_shambler", 5.4, -29.4, 0, 0], ["c", "zombie_shambler", 0, -10.0, 180, 0], ["d", "zombie_runner", 0, 12.0, 180, 0], ["e", "zombie_spitter", 0, 26.0, 180, 0], ["f", "zombie_shambler", -5.0, 30.8, 0, 0]]
    return m.done()


P = {"motel6": motel6(), "super8": super8(), "victorian_inn": victorian()}
def compact(v): return json.dumps(v, ensure_ascii=False)
rows = []
for k, d in P.items():
    body = []
    for a, v in d.items():
        if a in ("in", "out", "parts", "rooms", "lights", "loot", "spawns", "doors"): body.append('\t\t\t"%s": [\n%s\n\t\t\t]' % (a, ",\n".join("\t\t\t\t" + compact(e) for e in v)) if v else '\t\t\t"%s": []' % a)
        else: body.append('\t\t\t"%s": %s' % (a, compact(v)))
    rows.append('\t\t"%s": {\n%s\n\t\t}' % (k, ",\n".join(body)))
s = '{\n\t"note": "D-224 the motels. WRITTEN BY tools/places/motel_plans.py - change them there (format: see fast_food.json).",\n\t"places": {\n%s\n\t}\n}\n' % ",\n".join(rows)
json.loads(s); open("data/landmarks/places/motels.json", "w").write(s); print("motels.json", len(s) // 1024, "KB")
