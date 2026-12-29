"""street.py - D-227 what stands on the brick streets: one silent place per block of Central Avenue and one for 1st Avenue (pieces of tools/landmarks/places/brick_street.gd and street.gd).
Frame of a block: origin = middle of the street, middle of the block; x runs north, +z = east. Heights: bed.json beside this file (the levelled ground on a 4 m grid, written by
tests/bricks_ground.tscn -- --heights from the points of tests/_look/want.json; run bricks_plan.py --bed to take it over) plus the crown of the street or the kerb.
Who is there: scavengers by day round the 2200 block, the bars' people by night (marker sets, scripts/world/downtown_watch.gd)."""
from __main__ import *
import random
HERE_DIR = os.path.dirname(os.path.abspath(__file__)); BED = os.path.join(HERE_DIR, "bed.json")
X0, Z0, NX, NZ, ST = 1632, -1964, 91, 144, 4
MS = json.load(open("data/map/main_street.json"))
CENTRAL = [(1843.7, -1407.6), (1847.4, -1554.4), (1849.3, -1671.4), (1852.5, -1785.6), (1853.5, -1857.5), (1854.4, -1914.7), (1854.7, -1928.7), (1855.7, -1963.0)]   # the OSM line, cut at the bounds
FIRST = [(1727.8, -1396.0), (1729.3, -1475.8), (1730.5, -1557.0), (1732.1, -1672.4), (1733.7, -1787.5), (1734.9, -1859.2)]
CARS = ["sedan_80.closed", "wagon_78.flat", "pickup_66.closed", "sedan_50.flat", "suv_95.closed", "hatch_94.doors", "muscle_70.hood", "minivan_96.flat", "sedan_03.closed", "coupe_68.flat", "sedan_80.burned", "crossover_15.closed", "pickup_18.flat", "sedan_50.closed"]


def take():  # heights.json (in the order of want.json) -> bed.json
    h = json.load(open("tests/_look/heights.json")); assert len(h) == NX * NZ, len(h)
    json.dump(h, open(BED, "w"), separators=(",", ":"))


def bed(x, z, H=[]):
    if not H: H.append(json.load(open(BED)) if os.path.exists(BED) else [0.0] * NX * NZ)
    u, v = (x - X0) / ST, (z - Z0) / ST; i, j = max(0, min(NX - 2, int(u))), max(0, min(NZ - 2, int(v))); u -= i; v -= j; h = H[0]
    return (h[j * NX + i] * (1 - u) + h[j * NX + i + 1] * u) * (1 - v) + (h[(j + 1) * NX + i] * (1 - u) + h[(j + 1) * NX + i + 1] * u) * v


class Block:
    def __init__(s, id, a, b, half, note, rnd):
        s.id, s.half, s.R = id, half, random.Random(rnd); s.L = math.hypot(b[0] - a[0], b[1] - a[1]); s.P = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        s.rot = math.degrees(math.atan2(-(b[1] - a[1]), b[0] - a[0])); s.out, s.cars, s.lights, s.nodes, s.spawns, s.loot = [], [], [], [], [], []; s.npcs = []; s.note = note
        q = math.radians(s.rot); s.X = (math.cos(q), -math.sin(q)); s.Z = (math.sin(q), math.cos(q)); s.y0 = round(bed(*s.P), 2)
    def W(s, x, z): return s.P[0] + s.X[0] * x + s.Z[0] * z, s.P[1] + s.X[1] * x + s.Z[1] * z
    def up(s, x, z, walk):  # over the place's own origin
        b = bed(*s.W(x, z)); t = z / s.half
        return round(b + (MS["kerb_top_m"] if walk else MS["lift_m"] + .012 + MS["crown_m"] * max(0, 1 - t * t)) - s.y0, 3)
    def put(s, name, x, z, yaw=0.0, walk=True, by=0.0, **o): s.out.append([name, round(x, 2), round(z, 2), round(yaw, 1), dict(o, up=round(s.up(x, z, walk) + by, 3))])
    def side(s, name, x, sg, out=.72, turn=0.0, **o): s.put(name, x, sg * (s.half + out), (0 if sg > 0 else 180) + turn, **o)   # behind the kerb, front to the street
    def car(s, look, x, z, yaw): s.cars.append([look, round(x, 2), round(z, 2), round(yaw % 360, 1), s.R.randrange(0, 20), s.R.choice([1, 2, 3, 4]), 0, round(s.R.uniform(.55, .95), 2), round(s.R.random(), 3), s.up(x, z, False)])
    def who(s, id, enemy, x, z, yaw, when, walk=False): s.spawns.append([id, enemy, x, z, yaw, 0, {"up": s.up(x, z, walk), "when": when, "wake": 80.0}])   # wakes from 80 m: seen down the street
    def fire(s, x, z, walk=False): s.put("drum", x, z, walk=walk, lit=True); s.lights.append([x, round(1.3 + s.up(x, z, walk), 2), z, [1.0, .52, .20], 2.0, 9])
    def person(s, name, npc, x, z, yaw, walk=False): s.npcs.append([name, npc, x, s.up(x, z, walk), z, yaw])
    def done(s, P):
        P.BLOCKS[s.id] = {"name": "The Bricks", "closed": True, "far_mesh": True, "out_m": 260, "at": s.P, "rot": s.rot, "silent": True, "foot": [], "street": True, "terrain_y": s.y0, "radius": 60, "note": s.note, "out": s.out, "cars": s.cars, "lights": s.lights, "loot": s.loot, "spawns": s.spawns, "nodes": s.nodes, "npcs": s.npcs, "signs": [], "ways": []}


BANNERS = [("THE|BRICKS", [.36, .11, .10]), ("SHOP|DOWN|TOWN", [.14, .24, .34]), ("CRANE|WEEK", [.34, .36, .38]), ("EST.|1873", [.18, .28, .20])]


def dress(b, wide_a, wide_b, cars, gap=(), trees=True, lit=()):
    """The regular things of a block of Central: wide_a / wide_b = half width of the crossing streets at its south / north end (0 = no crossing); gap = [(x, side)] kept free."""
    L = b.L / 2; R = b.R; h = b.half
    free = lambda x, sg, r=2.2: all(not (g[1] == sg and abs(g[0] - x) < g[2] + r) for g in gap)
    lo, hi = -L + (wide_a + 14 if wide_a else 6), L - (wide_b + 14 if wide_b else 6)
    n = max(2, round((hi - lo) / 21)); k = 0
    for sg in (1, -1):
        for i in range(n):
            x = lo + (hi - lo) * (i + (.5 if sg > 0 else .12)) / n
            if not free(x, sg, .6): continue
            t, c = BANNERS[(i + (sg > 0)) % 4]; fallen = R.random() < .08
            b.side("old_lamp", x, sg, turn=90, globes="both" if (i, sg) in lit else R.choice(["both", "both", "one", "none"]), lean=R.choice([0, 0, 0, R.uniform(3, 9)]), banner=t if R.random() < .75 else "", torn=round(R.choice([0, .2, .5, .9]), 2), color=c, lit=(i, sg) in lit)
            if (i, sg) in lit: b.lights.append([round(x, 2), 4.1, round(sg * (h + .72), 2), [1.0, .78, .50], 1.7, 12])
        if trees:
            for i in range(n):
                x = lo + (hi - lo) * (i + (.99 if sg > 0 else .62)) / n
                if free(x, sg, 1.0) and R.random() < .8: b.side("grate_tree", x, sg, .95, h=round(R.uniform(4.4, 6.2), 1), leaves=R.choice([0, .35, .6, .8]), cage=R.random() < .35)
        for i in range(n):
            x = lo + (hi - lo) * (i + (.27 if sg > 0 else .87)) / n
            if not free(x, sg, 1.2): continue
            what = (i + (sg > 0)) % 4
            if what == 0: b.side("iron_bench", x, sg, 1.0, 180 if R.random() < .6 else 0, gone=R.choice([-1, 1, 4])); b.side("street_bin", x + 1.5, sg, .8)
            elif what == 1: b.side("bicycle_stand", x, sg, .95, n=3, bikes=R.choice([0, 1, 2]))
            elif what == 2: b.side("newspapers", x, sg, .75); b.side("leaves", x + .5, sg, .7)
            else: b.side("leaves", x, sg, .6, rad=1.8); b.side("street_bin", x - .8, sg, .8)
        for wide, e in ((wide_a, -1), (wide_b, 1)):  # the corners that reach out over the parking
            if not wide: continue
            x = e * (L - wide - 3.4)
            b.put("corner_bed", x, sg * (h - 1.9), 0 if sg > 0 else 180, w=2.6, d=1.5)
            b.put("iron_bench", x, sg * (h + .1), 180 if sg > 0 else 0)
            b.put("leaves", x + 1, sg * (h - .7), n=26)
            if R.random() < .6: b.put("street_bin", x - e * 2.2, sg * (h - .5))
    for x, z in ((lo + (hi - lo) * .22, -1.7), (lo + (hi - lo) * .71, 2.1)): b.put("manhole", x, z, walk=False)
    for sg in (1, -1):
        for i in range(3): b.put("leaves", R.uniform(lo, hi), sg * (h - .35), walk=False, rad=2.2, n=34)
    # cars in the slanted stalls: a line leans .577 m along the street for each metre out, 3.2 m from line to line
    for x, sg, look, off in cars:
        z = sg * (h - 2.75); s0 = b.start; A = s0 + (x + L); r = -z   # orthogonal() of the way's direction points west: across = -z
        A = round((A + r * .577) / 3.2) * 3.2 - r * .577; x = A - s0 - L
        b.car(look, x, z, (30 if sg > 0 else 210) * 1.0 + off)


def run(P):
    along = 0.0; blocks = []
    pts = [CENTRAL[0], CENTRAL[1], CENTRAL[2], CENTRAL[3], CENTRAL[4], CENTRAL[7]]
    wide = [0, 6.2, 6.2, 6.2, 6.2, 0]
    names = ["2000", "2100", "2200", "2300", "2400"]
    for i in range(5):
        b = Block("bricks_s%d" % i, pts[i], pts[i + 1], 8.6, "Central Avenue, the street of the %s block" % names[i], 227 + i); b.start = along; along += b.L; blocks.append(b)
    s0, s1, s2, s3, s4 = blocks
    dress(s0, 0, 6.2, [(-44, 1, "wagon_78.flat", 3), (-28, -1, "sedan_80.closed", -4), (-24, -1, "sedan_50.flat", 2), (6, 1, "pickup_66.closed", 0), (16, 1, "hatch_94.doors", 5), (30, -1, "minivan_96.flat", 0), (44, 1, "sedan_80.burned", -14)])
    dress(s1, 6.2, 6.2, [(-34, -1, "muscle_70.hood", 2), (-14, 1, "suv_95.closed", 0), (-4, -1, "sedan_03.closed", -3), (24, -1, "pickup_18.flat", 4), (31, 1, "sedan_50.closed", 0)], gap=[(37, 1, 5)], lit=[(0, 1), (2, -1), (3, 1)])
    dress(s2, 6.2, 6.2, [(-30, 1, "sedan_80.trunk", 0), (-24, 1, "coupe_68.flat", 2), (33, -1, "wagon_78.flat", -4)], gap=[(4, -1, 13), (26, 1, 4)], lit=[(1, 1), (3, -1)])
    dress(s3, 6.2, 6.2, [(-14, -1, "crossover_15.closed", 0), (8, 1, "sedan_80.closed", 6)], gap=[(-14, 1, 4)], lit=[(1, -1)])
    dress(s4, 6.2, 0, [(-26, 1, "pickup_66.closed", 0), (2, -1, "minivan_96.flat", 3), (24, 1, "sedan_03.closed", -5)])
    camp(s1, s2); folk(s0, s1, s2, s3, s4)
    b = Block("bricks_s1st", FIRST[1], FIRST[2], 7.4, "1st Avenue by the library", 235)
    for i, x in enumerate((-30, -10, 10, 28)):
        for sg in (1, -1): b.side("old_lamp", x + 5 * sg, sg, turn=90, globes=["both", "one", "none"][(i + (sg > 0)) % 3], lean=[0, 0, 5, 0][i])
        b.side("grate_tree", x, -1, .95, h=5.6, leaves=.6)
    b.side("bicycle_stand", -4, -1, 1.0, n=4, bikes=2); b.side("iron_bench", 4, -1, 1.1, 180); b.side("street_bin", 6, -1)
    for x, sg, look in ((-24, 1, "sedan_03.flat"), (-16, 1, "suv_95.closed"), (18, 1, "sedan_80.closed"), (22, -1, "van_97.closed")): b.car(look, x, sg * 6.2, 90 + 180 * (sg > 0) + b.R.uniform(-3, 3))
    b.done(P)
    for b in blocks: b.done(P)
    alleys(P)


def camp(s1, s2):
    """2100 block: the bars' people have shut the street with two barricades a motorcycle can still get round; 2200 block: the scavengers' market along the west walk."""
    L = s1.L / 2
    for x, face, word in ((-L + 17.5, -90, "TOLL: ONE CAP"), (L - 17.5, 90, "NO CREDIT")):
        e = 1 if face < 0 else -1   # a car on its side over one lane, what the shops had over the other; 3 m free between them
        s1.car("sedan_80.side" if e > 0 else "sedan_80.crash", x, -5.0, 4 if e > 0 else 172); s1.put("pallets", x + e * 1.9, -6.6, 20, walk=False, n=6); s1.put("sandbags", x - e * 1.6, -5.6, 0, walk=False, w=3.0, rows=4)
        s1.put("street_barricade", x + e * 1.2, 5.2, face, walk=False, w=5.4, text=word, first=0 if e > 0 else 2)
        s1.put("drum", x + (3 if face < 0 else -3), -1.2, walk=False, lit=True); s1.lights.append([round(x + (3 if face < 0 else -3), 2), round(1.3 + s1.up(x, -1.2, False), 2), -1.2, [1.0, .52, .20], 2.2, 9])
    for i, x in enumerate((-22, -4, 14, 30)):  # bulbs from front to front
        s1.put("string_lights", x, 0, 0, walk=False, lines=[[[0, 5.4, -14.2], [2.0, 5.2, 0]], [[2.0, 5.2, 0], [1.0, 5.5, 13.6]]], on=.75 if i % 2 else .55)
        if i % 2: s1.lights.append([x + 2.0, 4.6, 0, [1.0, .70, .38], 1.5, 11])
    s1.put("drum", 4, 2.6, walk=False, lit=True); s1.lights.append([4, 1.35, 2.6, [1.0, .52, .20], 2.2, 9])
    for x, z, y in ((2.2, 3.6, 40), (5.8, 3.8, -30)): s1.put("iron_bench", x, z, y, walk=False)
    s1.put("sandbags", -L + 24, 3.4, 0, walk=False, w=3.0, rows=4); s1.put("mess", 4.5, 1.0, walk=False, rad=2.2, n=22)
    tar = [[.18, .28, .36], [.40, .34, .20], [.34, .13, .11], [.24, .32, .22]]
    for i, (x, t, u) in enumerate(((-5, "TINS & TOOLS", "caps or cans"), (-.6, "HOT FOOD", "do not ask"), (4.2, "BOOKS 2 CAPS", "library got them first"), (9.4, "BOOTS", "pairs extra"))):
        s2.put("stall", x, -(s2.half - 1.9), 180, walk=False, w=2.9, color=tar[i], text=t, two=u)
    s2.put("hand_cart", 13.4, -(s2.half - 2.2), 200, walk=False, tip=14); s2.put("hand_cart", -9.2, -(s2.half - 2.6), 150, walk=False, tip=9)
    s2.put("drum", 1.8, -3.4, walk=False, lit=True); s2.lights.append([1.8, 1.35, -3.4, [1.0, .52, .20], 1.8, 8])
    s2.put("string_lights", 2, 0, 0, walk=False, lines=[[[-8, 4.6, -14.0], [-1, 3.0, -8.2]], [[-1, 3.0, -8.2], [9, 4.6, -14.0]]], on=.8); s2.lights.append([0, 3.1, -9.2, [1.0, .72, .42], 1.5, 9])
    s2.loot.append(["stall_box", "Trader's Strongbox", "bar_register", 6.6, -(s2.half - .7), [.6, .4, .4], 180, {"y": s2.up(6.6, -8.0, False)}])
    s2.person("Petra", "bk_petra", 9.4, -(s2.half - 1.0), 180); s2.person("Otis", "bk_otis", 1.2, -(s2.half + .55), 180, True); s2.person("Marn", "bk_marn", 14.6, -(s2.half - 1.2), 60)
    for i, (x, z, y) in enumerate(((-L + 21, 1.6, -90), (-14, -2.4, 0), (8, 5.0, 180), (L - 21, -1.0, 90))): s1.who("night_%d" % i, "raider_patrol", x, z, y, "night")
    for i, (x, z, y) in enumerate(((3.2, 1.2, 0), (6.4, 2.6, 90), (-20, 9.6, 180))): s1.who("drunk_%d" % i, "raider_drunk", x, z, y, "night", z > 8.6)
    for i, (x, z) in enumerate(((-20, 2.0), (22, -3.0))): s2.who("night_%d" % i, "raider_patrol", x, z, 0, "night")
    for x, z in ((-22, 13.0), (10, 13.4)): s1.nodes.append(["res://scripts/world/bar_music.gd", "BarMusic%d" % len(s1.nodes), {"position": [x, 2.0, z]}])


def folk(s0, s1, s2, s3, s4):
    """More of both: by day scavengers with carts all the way up the street, by night barrels and raiders at both ends of theirs."""
    h = 8.6
    s2.person("ScavA", "bk_scav_1", -1.4, -4.9, 0); s2.person("ScavB", "bk_scav_2", 4.6, -4.7, 10)
    s0.person("ScavC", "bk_scav_3", 22.0, -4.6, -90); s0.put("hand_cart", 23.6, -4.6, -90, walk=False, tip=6)
    s3.put("stall", -14.0, h - 1.9, 0, walk=False, w=2.6, color=[.42, .30, .14], text="TINS", two="no dents, some dents"); s3.person("ScavD", "bk_scav_4", -14.0, h - .8, 0); s3.put("hand_cart", -10.8, h - 2.2, 30, walk=False, tip=11)
    s4.person("ScavE", "bk_scav_5", -23.0, 4.6, 90); s4.put("hand_cart", -20.2, 3.6, 70, walk=False, tip=8)
    s0.fire(30.0, 1.6); s0.fire(-20.0, -7.4); s2.fire(-28.0, 2.2); s2.fire(30.0, -1.8); s3.fire(-6.0, -2.0); s3.fire(22.0, 6.6)
    s0.who("night_0", "raider_patrol", 34.0, -1.0, 90, "night"); s0.who("night_1", "raider_drunk", 28.0, 3.0, 0, "night"); s3.who("night_0", "raider_patrol", -8.0, -4.0, 90, "night"); s3.who("night_1", "raider_drunk", 20.0, 4.4, 0, "night")


GHOST = [["MOTHER BEHLEN'S", "CORN FLOUR", "it is mostly corn"], ["CHEW", "PLOWBOY", "spit elsewhere"], ["PLATTE VALLEY", "OVERALLS", "guaranteed until worn"], ["DR. PRITCHETT'S", "NERVE TONIC", "for nerves, hoofs, paint"],
         ["BUTTERNUT", "COFFEE", "now with butternut"], ["HOTEL ROOMS", "50 CENTS", "bath by appointment"], ["GOLD BOND", "FLOUR", "rises when told"], ["SMOKE", "SANDHILL 5c", "a mild regret"], ["HARNESS", "& AUTO PARTS", "we saw it coming"]]
FIELD = [None, [.20, .28, .34], [.46, .40, .28], None, [.36, .15, .12], [.16, .24, .19]]


def alleys(P):
    """The backs of the closed houses: doors, bins, meters, pipes, iron stairs; old painted advertisements where a house stands over its neighbour; the way over the roofs of the 2100 block."""
    R = random.Random(1915); g = 0
    for id, b in P.BLOCKS.items():
        if b.get("street") or not b["foot"]: continue
        H = sorted([[o[1], o[4]] for o in b["out"] if o[0] == "house"], key=lambda q: q[0]); add = b["out"]
        for i, (x, o) in enumerate(H):
            w, d, h = o["w"], o["d"], o["h"]
            dx = x + R.uniform(-w / 4, w / 4)
            if R.random() < .8: add.append(["alley_door", dx, d, 180, {"color": R.choice([[.30, .34, .32], [.34, .20, .16], [.24, .28, .34], [.42, .40, .34]])}])
            if R.random() < .55 and w > 7: add.append(["alley_bin", x + (w / 2 - 1.5) * (1 if dx < x else -1), d + 1.05, 180 + R.uniform(-8, 8), {"color": R.choice([[.16, .30, .22], [.18, .22, .30], [.32, .24, .18]]), "open": R.random() < .5}])
            if R.random() < .5: add.append(["gas_meter", x - (w / 2 - 1.2) * (1 if dx < x else -1), d, 180, {}])
            add.append(["downpipe", x + w / 2 - .25, d, 180, {"h": h - .1, "color": [.40, .37, .33]}])
            if h > 7 and w > 8 and R.random() < .6: add.append(["fire_escape", x, d, 180, {"w": 3.4, "levels": [4.35] + ([7.9] if h > 10 else [])}])
            if h > 5 and R.random() < .5: add.append(["hvac", x + R.uniform(-1.5, 1.5), d * .6, R.choice([0, 90]), {"up": h - .15}])
            if o.get("corner"):  # the long side of a corner house: vents, iron stairs at its back end, an advertisement where no shop window is
                s = -1 if o["corner"] == "l" else 1; ar = o.get("around", {}); X0 = x + s * (w / 2 + .02); yw = -90 * s
                used = [(q["x0"], q["x1"]) for q in (ar.get("shops") or ([ar["shop"]] if "shop" in ar else []))] + [(min(r[2]) - r[3], max(r[2]) + r[3]) for r in ar.get("win", []) if r[0] < 3.6]
                spots = [u for u in [v / 2 for v in range(int(-d + 11), int(d - 11))] if all(u + 5.2 < q[0] or u - 5.2 > q[1] for q in used)]
                add.append(["wall_vents", X0, d / 2, yw, {"w": d - 6}])
                if h > 7: add.append(["fire_escape", X0, d - 4.4, yw, {"w": 3.4, "levels": [4.35] + ([7.9] if h > 10 else [])}])
                if spots:
                    u = min(spots, key=lambda v: abs(v * s - 4)); t = GHOST[(g + 4) % len(GHOST)]; g += 1
                    add.append(["ghost", X0 + s * .012, d / 2 + s * u, yw, {"w": 10.0, "y": 3.75, "fh": 2.9, "field": [[.20, .28, .34], [.46, .40, .28], [.36, .15, .12]][g % 3], "lines": [[t[0], .5], [t[1], 1.05], [t[2], .3]]}])
            for s in (-1, 1):  # what the neighbour leaves free of the side wall
                n = [q for q in H if q is not H[i] and abs((q[0] + q[1]["w"] / 2 * -s) - (x + w / 2 * s)) < .4]
                gap = any(o2[0] == "ruin" and abs(o2[1] - (x + s * (w / 2 + o2[4]["w"] / 2))) < .6 for o2 in b["out"])
                low = n[0][1]["h"] + .9 if n else (.9 if gap else None)
                if low is None or h - low < 2.3 or o.get("corner") == ("l" if s < 0 else "r"): continue
                t = GHOST[g % len(GHOST)]; f = FIELD[g % len(FIELD)]; g += 1; fh = min(h - low - .3, 3.6); k = fh / 3.3; q = {"w": min(11.0, d * .4), "y": low + fh, "fh": fh, "lines": [[t[0], round(.62 * k, 2)], [t[1], round(1.15 * k, 2)], [t[2], round(.34 * k, 2)]]}
                if f: q["field"] = f
                add.append(["ghost", x + s * (w / 2 + .015), 2.2 + q["w"] / 2, -90 * s, q])
    for id, n in (("bricks_w1", 4), ("bricks_w2", 4), ("bricks_w3", 3), ("bricks_e1", 2), ("bricks_e3", 2)):  # who waits behind the houses
        f = P.BLOCKS[id]["foot"]
        for i in range(n):
            q = f[(i * 2 + 1) % len(f)]; P.BLOCKS[id]["spawns"].append(["alley_%d" % i, ["zombie_shambler", "zombie_shambler", "zombie_runner"][i % 3], (q[0] + q[2]) / 2, max(k[3] for k in f) + 3.4, 90 * (i % 4), 0])
    roofs(P.BLOCKS["bricks_w2"])


def roofs(b):
    """2100-2122 from north to south over the roofs (x = metres north of the block's middle, turned round: the block's x runs south)."""
    add = b["out"]; X = lambda u: -u
    ladder = lambda n, u, y, z, yaw, h: (b["nodes"].append(["res://scripts/world/ladder.gd", n, {"position": [X(u), y, z], "rotation_degrees": [0, yaw, 0], "height": h, "top_exit": [0, 0, -.95]}]), add.append(["roof_ladder", X(u), z, yaw, {"up": y, "h": h}]))
    ladder("LadderA", -27.5, 0.0, 38.12, 0, 7.57)                                              # the alley up to 2104
    add.append(["pallets", X(-12.0), 24.0, 0, {"n": 3, "up": 7.25}])
    add.append(["roof_plank", X(-6.9), 24.0, 0, {"w": 9.0, "rise": 1.80, "up": 5.92, "wide": 1.0}])   # 2106 over the low roof of 2110 down to 2112
    add.append(["roof_plank", X(1.6), 20.0, 0, {"w": 6.0, "rise": -2.30, "up": 7.82, "wide": 1.0}])   # 2112 up to 2114
    ladder("LadderB", 29.62, 4.55, 10.0, -90, 3.17)                                            # 2118 down to the donut shop
    ladder("LadderC", 33.5, 0.0, 24.45, 0, 4.85)                                               # and down behind it
    for n, u, z, yaw, o in (("tent", 17.0, 26.0, 0, {"up": 7.45}), ("bedrolls", 15.0, 20.0, 0, {"up": 7.45}), ("drum", 19.0, 16.0, 0, {"up": 7.45, "lit": True}), ("iron_bench", 17.4, 14.6, 200, {"up": 7.45}), ("hand_cart", 25.0, 27.0, 40, {"up": 7.30, "tip": 4}), ("sandbags", 13.4, 1.6, 90, {"up": 7.45, "w": 5.0, "rows": 3}), ("mess", 18.0, 18.0, 0, {"up": 7.42, "rad": 2.0, "n": 14})):
        add.append([n, X(u), z, yaw, o])
    b["lights"].append([X(19.0), 8.8, 16.0, [1.0, .52, .20], 1.8, 8]); b["loot"].append(["roof_stash", "Roof Stash", "place_lost", X(20.4), 25.0, [.8, .5, .5], 0, {"y": 7.45}])
