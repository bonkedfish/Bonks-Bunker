"""regional_rooms.py - D-226 what stands in the rooms of Kearney Regional: furniture, lamps, loot, enemies, doors (used by regional_plan.py, same frame). Every room has its own story;
the words to it are in data/lore/notes.json. on() puts a piece on a wall of a room (t = metres along that wall from its west / north end, negative = from the other end, d = gap to the wall),
at() on its floor (x, z from the room's north-west corner, negative = from the other side)."""
import math
WHITE = [.78, .78, .74]; TEAL = [.16, .40, .42]; MAPLE = [.66, .54, .38]
YAW = {"n": 180, "s": 0, "w": -90, "e": 90}


class Set:
    def __init__(self, R, outer):
        self.R, self.outer = R, outer
        self.pieces, self.lights, self.loot, self.spawns, self.doors = [], [], [], [], []

    def spot(self, room, side, t, d=0.0):
        lv, x0, z0, x1, z1 = self.R[room][:5]
        ax = "x" if side in "ns" else "z"
        lo, hi = (x0, x1) if ax == "x" else (z0, z1)
        s = lo + t if t >= 0 else hi + t
        at = {"n": z0, "s": z1, "w": x0, "e": x1}[side]
        g = (.16 if self.outer(lv, ax, at, s) else .09) + d
        if side == "n": return s, z0 + g
        if side == "s": return s, z1 - g
        if side == "w": return x0 + g, s
        return x1 - g, s

    def on(self, room, side, t, piece, d=0.0, yaw=0, /, **o):
        x, z = self.spot(room, side, t, d); self._put(room, piece, x, z, YAW[side] + yaw, o)

    def at(self, room, x, z, piece, yaw=0, /, **o):
        lv, x0, z0, x1, z1 = self.R[room][:5]
        self._put(room, piece, x0 + x if x >= 0 else x1 + x, z0 + z if z >= 0 else z1 + z, yaw, o)

    def _put(self, room, piece, x, z, yaw, o):
        lv = self.R[room][0]
        if lv: o = {"lv": lv, **o}
        self.pieces.append([piece, round(x, 3), round(z, 3), yaw, o])

    def lamp(self, room, x, z, col=(.92, 1.0, .97), e=1.5, r=9.0, y=2.75):
        lv, x0, z0, x1, z1 = self.R[room][:5]
        self.lights.append([round(x0 + x if x >= 0 else x1 + x, 2), y, round(z0 + z if z >= 0 else z1 + z, 2), list(col), e, r, {"lv": lv}])

    def box(self, room, id, name, table, x, z, size, yaw=0, **o):
        lv, x0, z0, x1, z1 = self.R[room][:5]
        self.loot.append([id if id.startswith(room) else "%s_%s" % (room, id), name, table, round(x0 + x if x >= 0 else x1 + x, 3), round(z0 + z if z >= 0 else z1 + z, 3), size, yaw, {**({"lv": lv} if lv else {}), **o}])

    def foe(self, room, id, enemy, x, z, yaw=0):
        lv, x0, z0, x1, z1 = self.R[room][:5]
        self.spawns.append([id, enemy, round(x0 + x if x >= 0 else x1 + x, 2), round(z0 + z if z >= 0 else z1 + z, 2), yaw, lv])

    def door(self, id, x, z, yaw, width, lv=0, **o): self.doors.append([id, x, z, yaw, width, {**({"lv": lv} if lv else {}), **o}])


COOL, WARM, DIM, RED = (.92, 1.0, .97), (1.0, .88, .68), (.72, .86, 1.0), (1.0, .42, .30)


def ground(s):
    on, at, lamp, box, foe = s.on, s.at, s.lamp, s.box, s.foe
    # lobby: light, glass, a round desk, and the queue that never moved
    at("lobby", 3.6, 8.4, "reception", -90, r=3.1, arc=110)
    for x, z, y, n in ((9.6, 10.4, 180, 4), (9.6, 12.2, 0, 4), (13.6, 9.4, 90, 3), (6.8, 12.4, 0, 3)): at("lobby", x, z, "wait_chairs", y, n=n, color=TEAL)
    at("lobby", 14.8, 12.4, "plant"); at("lobby", 15.9, 6.9, "plant"); at("lobby", 1.0, 1.2, "plant")
    at("lobby", 9.6, 2.2, "gurney", 80, load="sheet"); at("lobby", 9.4, 3.4, "gurney", 86); at("lobby", 6.4, 3.4, "wheelchair", 130); at("lobby", 15.0, 9.8, "wheelchair", 20, tilt=84)
    at("lobby", 12.0, 5.0, "mess", rad=3.4, n=46); at("lobby", 10.6, 4.4, "tape_floor", 90, w=7.0, color=[.62, .12, .10]); at("lobby", 12.6, 4.4, "tape_floor", 90, w=7.0, color=[.12, .36, .56]); at("lobby", 14.4, 4.4, "tape_floor", 90, w=7.0, color=[.70, .58, .12])
    at("desk_strip", 11.8, .35, "notice", 180, print="sign_directory", w=1.0); at("desk_strip", 10.4, .7, "suitcase", 30); at("desk_strip", 11.0, .6, "suitcase", 100); at("desk_strip", 10.7, 1.2, "suitcase", 10)
    at("lobby", 8.6, 6.4, "flock", 0, w=12.0, d=8.0, n=20, top=6.3, low=3.7, yaw=70)
    at("lobby", 13.2, 1.9, "tent", 90); at("lobby", 12.4, 3.6, "med_cart", 170); at("lobby", 14.6, 3.6, "drip")
    for x, z, y in ((7.4, 5.4, 88), (9.6, 5.5, 94), (7.5, 6.9, 86), (12.2, 7.6, 12), (13.6, 7.7, -8), (2.0, 3.0, 4), (3.4, 2.8, -7), (5.0, 12.9, 90)): at("lobby", x, z, "blanket_heap", y)
    at("lobby", 6.4, 7.2, "papers", rad=2.6, n=90); at("lobby", 12.0, 5.0, "papers", rad=2.2, n=50); at("lobby", 10.8, 12.9, "suitcase", 20); at("lobby", 11.6, 13.0, "suitcase", 80); at("lobby", 9.0, 7.6, "ropes", 0, w=3.0)
    at("lobby", 16.2, 11.0, "cartons", 90, n=5); at("lobby", 8.6, 9.0, "stain", w=1.8, cell=0)
    s.pieces.append(["wall_letters", 12.5, 3.92, 0, {"zone": "h", "y": 3.24, "size": .34, "text": "CARE CLOSE TO HOME", "ink": [.16, .30, .32]}])
    s.pieces.append(["wall_letters", 12.5, -9.92, 180, {"zone": "h", "y": 3.24, "size": .34, "text": "REGISTRATION     GIFT SHOP     IMAGING", "ink": [.16, .30, .32]}])
    lamp("lobby", 4.6, 4.0, e=2.4, r=13, y=5.6); lamp("lobby", 12.4, 9.4, WARM, 2.2, 13, y=5.6); lamp("desk_strip", 9.0, 1.5, e=1.2, r=8)
    box("lobby", "desk", "Reception Desk", "place_lost", 1.4, 8.6, [.6, .7, .5], 90); box("desk_strip", "bags", "Pile of Luggage", "place_lost", 9.6, .6, [.9, .5, .6], 0, kind="bag")
    foe("lobby", "lobby1", "zombie_shambler", 8.0, 6.0, 90); foe("lobby", "lobby2", "zombie_shambler", 14.6, 3.6, 0); foe("lobby", "lobby3", "zombie_runner", 6.2, 11.0, 180)
    # corridors
    on("cor_n", "n", 1.4, "wait_chairs", .3, n=3, color=TEAL); at("cor_n", 9.2, 2.3, "gurney", 88, load="sheet"); on("cor_n", "n", 9.0, "notice", print="sign_directory", w=.9); at("cor_n", 14.0, 1.5, "mess", rad=1.2, n=16); at("cor_n", 20.4, 2.2, "wheelchair", 200); lamp("cor_n", 4.0, 1.5, e=1.1, r=9); lamp("cor_n", 15.0, 1.5, e=1.1, r=9)
    foe("cor_n", "corn", "zombie_shambler", 5.0, 1.4, 90)
    on("cor_w", "e", 7.0, "bench", .4); at("cor_w", .7, 11.4, "med_cart", -90, color=WHITE); at("cor_w", 1.5, 6.0, "stain", w=2.2, cell=13); lamp("cor_w", 1.5, 6.6, e=1.1, r=9)
    at("cor_s", 16.0, .6, "gurney", 90); at("cor_s", 9.6, 2.4, "linen_cart", 6); at("cor_s2", 9.0, 2.4, "wheelchair", 40); on("cor_s", "s", 5.6, "notice", print="sign_exit", w=.5, y=2.2); at("cor_s2", 1.0, 1.5, "stain", w=2.4, cell=13); at("cor_s", 3.0, 1.4, "mess", rad=1.2, n=12)
    lamp("cor_s", 6.0, 1.5, e=1.1, r=9); lamp("cor_s", 20.0, 1.5, e=1.0, r=8); lamp("cor_s2", 10.0, 1.5, WARM, 1.2, 9)
    foe("cor_s", "cors", "zombie_shambler", 18.0, 1.5, 90)
    on("link", "e", 1.4, "notice", print="poster_wash", w=.7); lamp("link", 1.3, 6.5, e=1.0, r=9); on("cor_e", "s", 16.6, "wait_chairs", .3, n=4, color=TEAL); at("cor_e", 24.0, .8, "gurney", 90, load="sheet"); at("cor_e", 27.4, .8, "gurney", 88, load="bag"); at("cor_e", 30.8, .8, "gurney", 92, load="sheet"); at("cor_e", 20.0, 1.6, "mess", rad=1.8, n=22)
    lamp("cor_e", 8.0, 1.5, e=1.0, r=9); lamp("cor_e", 20.0, 1.5, e=1.1, r=9); lamp("cor_e", 31.6, 1.5, RED, 1.0, 8)
    at("cor_img", 2.6, .7, "gurney", 90); at("cor_img", 33.3, .6, "wheelchair", 70, tilt=84); at("cor_img", 20.0, 1.2, "mess", rad=1.4, n=14); lamp("cor_img", 8.0, 1.2, DIM, 1.0, 9); lamp("cor_img", 30.0, 1.2, e=1.0, r=9); on("cor_img", "s", 15.0, "xray_view", lit=0)
    # radiology reading room: the films of bus nine
    for t in (1.2, 2.3, 3.4, 4.5): on("reading", "w", t, "xray_view", lit=int(t) % 2)
    at("reading", 1.6, 3.2, "console", -90, w=3.4, lit=1); on("reading", "e", 2.0, "file_row", n=4); at("reading", 4.6, 4.8, "round_table", n=2); on("reading", "s", 5.8, "plant", .5); lamp("reading", 3.4, 3.4, DIM, .9, 7); box("reading", "films", "Film Cabinet", "place_ward", -.5, -1.2, [.6, 1.2, .5], 90)
    # x-ray
    at("xray", 4.0, 3.4, "xray_stand", 90)
    at("xray", 1.0, 1.4, "screen_fold", 90); on("xray", "s", 6.6, "wall_unit", w=1.8); on("xray", "e", 3.2, "xray_view", lit=1); on("xray", "n", 6.2, "wheelchair", .7, 20); lamp("xray", 4.0, 3.5, e=1.3, r=8)
    # registration: the hatch, the cards of everybody who came by bus
    at("registration", 4.5, 6.2, "console", 180, w=5.0, lit=2); on("registration", "n", 2.0, "file_row", n=4); on("registration", "n", 6.4, "file_row", n=4); on("registration", "w", 2.2, "whiteboard", w=2.0, lines=8); at("registration", 5.0, 2.6, "desk_pair"); at("registration", 5.6, 4.2, "mess", rad=1.8, n=40); lamp("registration", 4.5, 3.6, WARM, 1.4, 8)
    box("registration", "safe", "Cash Box Safe", "place_safe", .6, .6, [.6, .8, .6]); foe("registration", "reg", "zombie_shambler", 7.4, 3.0, 180)
    # gift shop: everything gone but the cards
    on("gift", "n", 2.0, "wall_shelf", w=3.4, h=2.0, fill="boxes", full=.15); on("gift", "w", 3.4, "wall_shelf", w=3.6, h=2.0, fill="boxes", full=.1)
    at("gift", 5.6, 2.0, "counter", 90, w=2.2, regs=[.4], front=["wood", MAPLE]); at("gift", 3.0, 4.4, "magazines", 180)
    at("gift", 2.2, 2.6, "spill", rad=1.4, n=16); at("gift", 6.6, 5.4, "plant"); on("gift", "e", 5.4, "art", cell=3, w=.5); lamp("gift", 4.0, 3.4, WARM, 1.5, 8); box("gift", "till", "Gift Shop Till", "bar_register", 5.6, 1.6, [.42, .3, .42], 90, y=1.06); box("gift", "back", "Unsold Stuffed Animals", "place_store", 7.2, .7, [.9, .6, .6])
    for r, o in (("wc_m", "sign_men"), ("wc_w", "sign_women")):
        on(r, "e", 1.75, "stalls", .75, n=3, out=1 if r == "wc_m" else -1); on(r, "w" if r == "wc_m" else "s", 2.4 if r == "wc_m" else 1.3, "sinks", .03, n=2); lamp(r, 3.2, 1.7, e=.8, r=5.5)
    at("wc_w", 4.0, 1.6, "stain", w=1.6, cell=2)
    # the magnet
    at("mri", 5.0, 2.6, "mri", 180); at("mri", 1.4, 3.2, "gurney", 10); on("mri", "w", 6.0, "wall_unit", w=2.0, sink=False); at("mri", 7.0, 6.6, "stain", w=2.0, cell=2); lamp("mri", 4.6, 4.4, DIM, 1.4, 8); foe("mri", "mri", "zombie_shambler", 2.0, 5.0, 180)
    at("control", 1.1, 3.9, "console", 90, w=2.4, lit=0); at("control", -1.1, 3.9, "console", -90, w=2.4); on("control", "n", 2.2, "file_row", n=3); lamp("control", 2.2, 4.6, DIM, .8, 6); box("control", "racks", "Server Cupboard", "place_electronics", 3.9, .6, [.7, 1.8, .6])
    at("ct", 4.8, 3.2, "scanner", 180); on("ct", "e", 6.0, "wall_unit", w=2.0); at("ct", 1.6, 1.2, "oxygen", n=3); at("ct", 7.6, 1.4, "med_machine", 200, on=True); lamp("ct", 4.8, 4.2, e=1.3, r=8)
    # therapy: forty people slept here
    at("pt", 1.4, 1.8, "treadmill", 180); at("pt", 2.9, 1.8, "treadmill", 180); at("pt", 7.6, 3.4, "walk_bars"); at("pt", 4.4, 1.0, "gym_ball", color=[.16, .34, .60]); at("pt", 5.3, .8, "gym_ball", color=[.60, .16, .14], flat=.3); at("pt", 5.0, 1.7, "gym_ball", color=[.70, .56, .12], r=.24)
    for i, (x, z, y) in enumerate(((1.0, 4.4, 90), (1.0, 5.6, 88), (3.0, 4.6, 95), (3.1, 5.8, 86), (5.0, 5.0, 10))): at("pt", x, z, "bedroll", y, color=[[.36, .40, .26], [.24, .30, .42], [.44, .26, .20]][i % 3])
    on("pt", "w", 3.0, "notice", print="poster_team", w=.8); at("pt", 5.0, 6.6, "mess", rad=1.6, n=24); lamp("pt", 3.0, 3.6, WARM, 1.2, 8); lamp("pt", 7.6, 4.6, e=1.0, r=7); box("pt", "bags", "Somebody's Backpack", "place_lost", 5.6, 6.0, [.5, .4, .4], 20, kind="bag"); foe("pt", "pt2", "zombie_shambler", 6.0, 6.0, 180)
    # infusion: eight recliners by the big window
    for i in range(4): at("infusion", 1.6 + i * 1.75, 1.3, "recliner", 180, color=[TEAL, [.42, .24, .18]][i % 2]); at("infusion", 2.4 + i * 1.75, .8, "drip")
    for i in range(2): at("infusion", -1.0, 4.0 + i * 1.7, "recliner", 90); at("infusion", -.7, 4.9 + i * 1.7, "drip")
    at("infusion", 1.7, 4.0, "nurse_station", 90, w=2.8, color=MAPLE); on("infusion", "w", 2.4, "tv", y=1.9); lamp("infusion", 4.4, 3.8, WARM, 1.5, 9); box("infusion", "cart", "Chemo Cart", "place_drugs", 7.6, 7.2, [.7, 1.0, .5], 90); foe("infusion", "inf", "zombie_shambler", 6.0, 3.0, 0)
    # laboratory: lot seven under the lens
    on("lab", "n", 3.0, "lab_bench", w=5.0); on("lab", "w", 5.2, "lab_bench", w=3.6); at("lab", 5.4, 4.6, "lab_bench", 0, w=3.2); at("lab", 5.4, 4.68, "lab_bench", 180, w=3.2); on("lab", "n", 7.4, "fume_hood"); on("lab", "s", 3.4, "analyser", w=1.7, on=True); on("lab", "s", 5.6, "analyser", w=1.4)
    at("lab", 3.0, 3.6, "stain", w=1.8, cell=14); lamp("lab", 3.0, 3.0, e=1.4, r=8); lamp("lab", 6.8, 5.6, (.6, 1.0, .7), .9, 6); box("lab", "fridge", "Sample Fridge", "regional_lab", .75, 1.2, [.8, 1.9, .7], 90); foe("lab", "lab2", "zombie_spitter", 2.2, 2.6, 90)
    # pharmacy: shut from the inside, then opened with a fork-lift's patience
    on("pharmacy", "n", 2.2, "rack", .3, w=3.6, fill="drugs", full=.3); on("pharmacy", "s", 2.2, "rack", .3, w=3.6, fill="drugs", full=.25); at("pharmacy", 1.8, 2.9, "spill", rad=1.2, n=18); lamp("pharmacy", 2.2, 3.0, e=1.2, r=7); box("pharmacy", "drawer", "Pill Drawers", "place_drugs", 4.0, 5.2, [.5, 1.0, .6], 90)
    on("vault", "w", 1.6, "rack", .3, w=2.6, fill="drugs", full=.8); on("vault", "s", 2.2, "rack", .3, w=3.4, fill="drugs", full=.7); lamp("vault", 2.2, 3.0, RED, .9, 6); box("vault", "narcotics", "Narcotics Safe", "regional_vault", 1.0, .6, [.8, 1.2, .7]); box("vault", "vaccines", "Cold Store", "place_drugs", 3.3, .6, [.8, 1.7, .7])
    s.door("vault", -15.5, -.9, -90, 1.0, name="Drug Vault", key="key_pharmacy", kind="cage")
    # laundry
    for i in range(4): on("laundry", "w", 1.5 + i * 1.15, "washer", n=1)
    at("laundry", 4.0, 2.4, "linen_cart", 80); at("laundry", 5.4, 3.2, "linen_cart", 20); at("laundry", 5.4, 5.6, "steel_table", w=2.6, d=1.0); on("laundry", "e", 6.0, "rack", .3, w=2.6, fill="linen", full=.8); at("laundry", 3.0, 6.6, "mess", rad=1.0, n=10); lamp("laundry", 4.5, 4.0, e=1.3, r=9); box("laundry", "basket", "Lost and Folded", "place_clothes", 7.6, 1.2, [.8, .7, .6]); foe("laundry", "wash", "zombie_brute", 6.8, 4.2, 180)
    # plant room: the generator still runs
    at("plant", 3.0, 3.6, "generator", 0, on=True); at("plant", 6.9, 3.0, "boiler"); on("plant", "s", 3.0, "switchboard", n=4); on("plant", "w", 5.6, "pipe_run", w=8.0, n=4, top=3.1); on("plant", "s", 6.6, "steel_table", .35, w=1.8, d=.7); at("plant", 6.4, 7.8, "chair", 150)
    at("plant", .9, 7.6, "bunk", 90); on("plant", "e", 7.6, "lockers", .3, n=3, color=[.30, .38, .40]); at("plant", 3.0, 5.4, "haz_drum", n=3); at("plant", 2.0, 1.0, "stain", w=2.4, cell=14); lamp("plant", 3.0, 3.0, WARM, 1.5, 8, y=2.6); lamp("plant", 6.6, 7.6, (1.0, .74, .44), 1.3, 7, y=2.4); box("plant", "tools", "Walt's Toolbox", "place_hardware", 7.7, 9.3, [.6, .4, .35], 0, kind="toolbox"); box("plant", "locker", "Walt's Locker", "regional_walt", 8.5, 5.6, [.5, 1.8, .5], 90, kind="locker")
    # morgue
    on("morgue", "e", 4.0, "cold_drawers", cols=6, rows=3, open=4); at("morgue", 2.4, 3.6, "op_table", 0, top=3.2); on("morgue", "w", 5.6, "steel_table", .33, w=2.4); on("morgue", "w", 3.0, "wash_basin"); at("morgue", 1.4, 6.9, "gurney", 90, load="bag")
    for i in range(3): at("morgue", 4.6 + (i % 2) * .8, 6.4 + i * .1, "body_bag", 4 * i)
    lamp("morgue", 2.6, 3.6, DIM, 1.4, 8); box("morgue", "effects", "Personal Effects", "place_morgue", 7.4, .75, [.7, 1.2, .8], 90); foe("morgue", "mor1", "zombie_shambler", 4.2, 5.0, 0); foe("morgue", "mor2", "zombie_shambler", 1.0, 1.8, 90)
    # storage
    on("storage", "s", 4.0, "rack", .3, w=6.0, fill="linen", full=.5); on("storage", "e", 5.6, "rack", .3, w=5.0, fill="boxes", full=.4); at("storage", 1.3, 3.3, "pallets", 10, n=5); at("storage", 1.4, 1.5, "cartons", n=5); at("storage", 3.2, 7.6, "oxygen", n=5); at("storage", 1.2, 8.2, "wheelchair", 40); lamp("storage", 4.0, 5.0, WARM, 1.3, 9); box("storage", "crate", "Relief Crate, Site 3", "regional_relief", 5.0, 6.2, [1.2, .9, .8], 84); foe("storage", "sto", "zombie_runner", 2.8, 4.6, 0)
    # kitchen and cafeteria
    on("kitchen", "w", 2.0, "griddle", .45); on("kitchen", "w", 4.4, "oven", .45, n=2); on("kitchen", "w", 3.2, "hood", .45, w=4.6, ceil=3.2); at("kitchen", 3.8, 5.0, "prep", 90, w=2.8); on("kitchen", "s", 5.4, "sink3", .4); on("kitchen", "s", 1.6, "rack", .3, w=2.0, fill="cans", full=.35); at("kitchen", 6.0, 1.4, "dish_cart", 90); lamp("kitchen", 3.4, 4.0, e=1.4, r=8)
    box("kitchen", "fridge", "Walk-in Fridge", "place_kitchen", 6.3, 7.4, [1.0, 2.0, .8], 90); foe("kitchen", "cook", "zombie_bloater", 2.6, 6.8, 0)
    at("cafeteria", 1.6, 4.6, "buffet", 90, w=4.0, pizza=False, mat="plastic", color=TEAL)
    for i, (x, z) in enumerate(((4.7, 2.5), (8.0, 2.3), (12.5, 2.6), (4.7, 7.4), (8.2, 7.6), (12.4, 7.4))): at("cafeteria", x, z, "round_table", i * 37, n=[3, 4, 2, 4, 3, 4][i])
    on("cafeteria", "s", 4.2, "vending"); on("cafeteria", "s", 5.6, "vending"); at("cafeteria", 13.6, 9.2, "plant"); on("cafeteria", "s", 9.2, "whiteboard", w=2.6, h=1.2, lines=5); at("cafeteria", 8.0, 5.0, "mess", rad=3.2, n=40); lamp("cafeteria", 4.0, 5.0, WARM, 1.6, 9); lamp("cafeteria", 10.6, 5.2, WARM, 1.5, 9)
    box("cafeteria", "rations", "Ration Tin, Table Six", "regional_relief", 12.5, 2.6, [.4, .3, .3], 0, y=.74, kind="crate"); foe("cafeteria", "caf1", "zombie_shambler", 6.4, 4.8, 90); foe("cafeteria", "caf3", "zombie_runner", 13.2, 4.9, 180)
    # chapel
    on("chapel", "e", 2.5, "altar", .9)
    for i in range(3):
        for z in (1.35, 3.65): at("chapel", 1.2 + i * 1.25, z, "pew", -90, w=1.9)
    at("chapel", 6.0, .7, "plant"); lamp("chapel", 5.4, 2.5, (1.0, .80, .50), 1.3, 7, y=2.0); box("chapel", "book", "Offering Box", "regional_key", 3.9, .5, [.4, .9, .3])
    # security: keys on hooks, dead monitors, one alive
    on("security", "e", 2.9, "console", .8, 180, w=3.0, lit=2); on("security", "s", 2.0, "lockers", .3, n=5, color=[.24, .30, .36]); on("security", "n", 1.6, "notice", print="map_town", w=1.2); at("security", 4.0, 1.1, "round_table", n=1); lamp("security", 3.6, 2.4, DIM, 1.0, 6); box("security", "keys", "Key Cabinet", "place_key_pharmacy", 4.95, 4.65, [.5, 1.2, .3], 0); box("security", "lockbox", "Guard's Locker", "raider_ammo", .6, 3.4, [.5, 1.8, .5], 0, kind="locker"); foe("security", "sec", "zombie_riot", 3.6, 2.7, 270)
    for r, st, t in (("stair_a", "jar", 1.0), ("stair_b", "shut", 2.0)): on(r, "w" if r == "stair_b" else "n", 6.8 if r == "stair_b" else 5.6, "notice", print="sign_exit", w=.5, y=2.2)
    F = {"run": 5.6, "y": 3.48, "w": 1.95, "sides": [1.0], "carpet": [.34, .36, .36], "wood": [.46, .47, .45]}
    s.pieces.append(["stair_flight", -1.92, 17.4, -90, {**F, "sides": [-1.0]}]); s.pieces.append(["stair_flight", 23.99, 44.4, -90, {**F, "sides": [-1.0]}])
    lamp("stair_a", 5.0, 4.0, e=1.1, r=9); lamp("stair_b", 5.6, 4.0, RED, .9, 8); at("stair_a", 5.2, 7.6, "mess", rad=1.0, n=10); at("stair_b", 6.0, 6.2, "haz_drum", n=2); foe("stair_b", "stb", "zombie_shambler", 6.4, 3.0, 0)


def emergency(s):
    on, at, lamp, box, foe = s.on, s.at, s.lamp, s.box, s.foe
    at("cor_ed", .5, 13.6, "gurney", 0, load="sheet"); at("cor_ed", 2.5, 20.0, "med_cart", 90); at("cor_ed", 1.5, 8.0, "stain", w=2.6, cell=2); at("cor_ed", 1.4, 28.0, "mess", rad=1.4, n=20); lamp("cor_ed", 1.5, 6.0, e=1.1, r=9); lamp("cor_ed", 1.5, 17.0, RED, 1.0, 8); lamp("cor_ed", 1.5, 28.0, e=1.0, r=9); foe("cor_ed", "ed1", "zombie_runner", 1.5, 15.0, 0)
    # the big trauma room
    at("trauma", 3.0, 5.2, "op_table", 90, top=3.2); at("trauma", 6.9, 5.2, "op_table", 90, top=3.2); at("trauma", 4.9, 2.4, "boom", 0, top=3.2, lit=1); on("trauma", "w", 3.0, "headwall", w=2.2, on=True); on("trauma", "w", 7.0, "headwall", w=2.2); on("trauma", "n", 2.4, "wall_unit", w=3.2, color=WHITE); on("trauma", "n", 7.6, "scrub_sinks", n=2)
    at("trauma", 1.2, 9.0, "med_machine", -90, kind="breath"); at("trauma", 5.0, 7.6, "tool_table", 14); at("trauma", 8.2, 8.6, "med_cart", 100); at("trauma", 4.4, 6.0, "stain", w=3.2, cell=2); at("trauma", 6.0, 9.4, "gurney", 80); lamp("trauma", 3.2, 5.0, e=1.7, r=8); lamp("trauma", 7.0, 7.4, e=1.2, r=8)
    box("trauma", "cart", "Crash Cart", "place_ward", 8.8, 7.0, [.7, 1.0, .4], 90); foe("trauma", "tr1", "zombie_shambler", 5.0, 9.0, 90)
    at("resus", 4.6, 3.6, "op_table", 0, top=3.2); at("resus", 2.8, 2.2, "med_machine", 150, on=True); at("resus", 6.6, 2.0, "med_machine", 210, kind="breath"); at("resus", 4.4, 6.0, "tool_table", 90); on("resus", "w", 4.0, "wall_unit", w=2.8, color=WHITE); at("resus", 7.6, 5.8, "drip"); at("resus", 4.6, 3.8, "stain", w=2.4, cell=2); lamp("resus", 4.6, 3.8, e=1.5, r=8); box("resus", "cab", "Trauma Cabinet", "place_drugs", 1.0, 6.7, [.9, 1.8, .5], 0)
    on("medroom", "w", 2.6, "rack", .3, w=3.6, fill="drugs", full=.4); on("medroom", "n", 5.0, "wall_unit", w=3.6, color=WHITE); on("medroom", "s", 4.0, "rack", .3, w=3.6, fill="drugs", full=.35); at("medroom", 7.6, 4.8, "med_cart", 30, color=WHITE); at("medroom", 4.6, 3.0, "spill", rad=1.4, n=20); lamp("medroom", 4.8, 2.8, e=1.2, r=7); box("medroom", "disp", "Medicine Dispenser", "place_drugs", 8.0, .6, [1.0, 1.9, .6]); foe("medroom", "med", "zombie_shambler", 3.2, 2.8, 90)
    # exam bays: eight curtains round the desk
    for i, t in enumerate((1.9, 5.2, 9.0, 12.3, 15.6)):
        on("exams", "e", t, "cubicle", w=3.0, d=3.0); on("exams", "e", t + .1, "ward_bed", 1.1, 0, state=["slept", "bare", "made", "slept", "bare"][i]); on("exams", "e", t - .1, "headwall", w=1.7, on=i == 2); on("exams", "e", t + 1.1, "drip", .7)
    at("exams", 3.0, 9.4, "nurse_station", 90, w=5.4, color=WHITE); at("exams", 2.4, 14.6, "gurney", 80); at("exams", 4.4, 4.0, "wheelchair", 200); at("exams", 4.0, 20.0, "mess", rad=2.0, n=26); on("exams", "s", 2.4, "wall_unit", w=3.0, color=WHITE); on("exams", "n", 2.6, "notice", print="chart_body", w=.8)
    at("exams", 3.6, 14.0, "papers", rad=2.4, n=46); at("exams", 1.6, 12.0, "med_cart", -90); at("exams", 1.0, 16.6, "oxygen", n=3); at("exams", 6.0, 21.4, "blanket_heap", 90); at("exams", 7.6, 21.6, "blanket_heap", 84); at("exams", 1.2, 6.0, "gurney", 0, load="sheet"); at("exams", 3.0, 6.0, "stain", w=2.2, cell=2); on("exams", "e", 18.8, "med_machine", .5, on=True)
    lamp("exams", 4.6, 4.0, e=1.4, r=9); lamp("exams", 5.0, 11.4, e=1.5, r=9); lamp("exams", 4.6, 18.8, e=1.2, r=9); box("exams", "station", "Triage Drawer", "place_ward", 2.2, 7.6, [.5, .7, .5], 90); box("exams", "bay3", "Bedside Cabinet", "place_ward", -.5, 10.7, [.5, .8, .5], 90); foe("exams", "ex1", "zombie_shambler", 5.0, 6.8, 0); foe("exams", "ex3", "zombie_runner", 3.0, 17.0, 90); foe("exams", "ex4", "zombie_shambler", 5.6, 9.6, 90)
    # staff lounge: the last card game
    on("lounge", "w", 1.6, "lockers", .3, n=5, color=TEAL); at("lounge", 4.8, 4.0, "table", 0, w=1.6, d=.9, n=5, down=.2); on("lounge", "n", 6.4, "sofa", .5, w=2.0, color=[.30, .36, .38]); on("lounge", "e", 3.0, "sofa", .5, w=2.0, color=[.30, .36, .38]); on("lounge", "s", 1.6, "wall_unit", w=2.0); on("lounge", "e", 7.0, "vending"); on("lounge", "n", 3.2, "whiteboard", w=2.2, lines=7); at("lounge", 7.4, 7.6, "bunk", 90); lamp("lounge", 4.8, 4.4, WARM, 1.5, 9); box("lounge", "locker", "Nurse's Locker", "regional_staff", .5, 4.2, [.5, 1.8, .5], 90, kind="locker")
    # waiting room
    for x, z, y, n in ((3.6, 4.6, 180, 5), (3.6, 6.2, 0, 5), (10.6, 4.4, 180, 5), (10.6, 6.0, 0, 5), (15.6, 5.0, 90, 4)): at("waiting", x, z, "wait_chairs", y, n=n, color=[.44, .24, .18])
    on("waiting", "w", 4.0, "vending"); on("waiting", "w", 5.4, "vending"); at("waiting", 14.0, 1.2, "plant")
    at("waiting", 7.0, 5.0, "mess", rad=3.0, n=50); at("waiting", 7.0, 2.6, "wheelchair", 170); at("waiting", 13.4, 8.6, "gurney", 86, load="sheet"); at("waiting", 7.4, 6.0, "tape_floor", 90, w=8.0, color=[.62, .12, .10]); lamp("waiting", 4.4, 5.4, e=1.5, r=9); lamp("waiting", 12.6, 5.0, e=1.2, r=9)
    for x, z, y in ((2.0, 9.4, 88), (4.4, 9.6, 92), (12.0, 9.9, 90), (15.4, 1.6, 10)): at("waiting", x, z, "blanket_heap", y)
    at("waiting", 8.0, 7.6, "papers", rad=2.4, n=60)
    box("waiting", "toys", "Waiting Room Toy Box", "place_store", 1.0, 1.4, [.9, .6, .6], 90); foe("waiting", "wa1", "zombie_shambler", 6.6, 7.4, 0); foe("waiting", "wa3", "zombie_bloater", 9.0, 2.4, 180)
    on("triage", "e", 4.3, "wall_unit", w=1.7, color=WHITE); at("triage", 3.6, 3.4, "exam_table", 90); on("triage", "s", 1.8, "notice", print="chart_eye", w=.5); at("triage", 1.4, 4.2, "chair", 40); lamp("triage", 3.0, 2.8, e=1.2, r=6); box("triage", "bin", "Bin of Wristbands", "place_ward", .6, 5.0, [.5, .6, .5], 90, kind="bin")
    on("family", "e", 1.6, "sofa", .5, w=1.9, color=[.40, .30, .22]); on("family", "s", 3.4, "sofa", .5, w=1.9, color=[.40, .30, .22]); at("family", 3.0, 2.6, "round_table", n=1); on("family", "s", 5.4, "plant", .4); on("family", "w", 4.4, "picture", print="painting_field", w=1.0); lamp("family", 3.0, 2.6, WARM, 1.0, 6); box("family", "box", "Tissue Box, and Under It", "place_lost", 3.0, 2.6, [.3, .2, .3], 0, y=.74, kind="crate")
    at("ems", 8.6, 1.8, "desk_pair", 90); on("ems", "s", 9.0, "radio_desk", .5); on("ems", "e", 3.2, "lockers", .3, n=4, color=[.40, .16, .12]); at("ems", 1.0, 1.4, "cartons", n=4); on("ems", "s", 5.4, "notice", print="map_town", w=1.3); lamp("ems", 8.0, 2.8, WARM, 1.2, 8); box("ems", "kit", "Paramedic Bag", "regional_relief", 6.4, 1.0, [.7, .4, .4], 15, kind="bag")
    at("cor_e2", 14.0, .7, "gurney", 90); at("cor_e2", 8.0, 1.6, "stain", w=2.4, cell=13); lamp("cor_e2", 7.0, 1.5, e=1.0, r=9); lamp("cor_e2", 22.0, 1.5, e=.9, r=8); foe("cor_e2", "ce2", "zombie_shambler", 24.0, 1.5, 270)
    # isolation room and ambulance hall
    at("isolation", 3.4, 2.6, "plastic_wall", 0, w=6.8, h=3.15, slit=-.4, gap=1.6); at("isolation", 2.2, 7.6, "ward_bed", 0, state="bare"); on("isolation", "s", 2.2, "headwall"); at("isolation", 5.4, 6.8, "ward_bed", 90, state="slept"); at("isolation", 1.0, 5.6, "med_machine", -90, kind="breath"); on("isolation", "w", 1.4, "haz_suit"); lamp("isolation", 3.6, 5.4, (.72, 1.0, .74), 1.2, 7); box("isolation", "cab", "Isolation Cabinet", "place_drugs", 6.4, 4.0, [.6, 1.6, .8], 90); foe("isolation", "iso", "zombie_spitter", 3.6, 5.2, 0)
    at("vestibule", 5.0, 3.2, "decon_shower", 0); at("vestibule", 1.2, 2.0, "gurney", 0); at("vestibule", 2.2, 5.6, "gurney", 20, tilt=86); on("vestibule", "w", 6.2, "haz_suit"); on("vestibule", "w", 7.0, "haz_suit"); at("vestibule", 8.8, 6.6, "haz_drum", n=3); at("vestibule", 5.0, 6.4, "stain", w=3.0, cell=2); lamp("vestibule", 5.0, 5.4, e=1.5, r=9); foe("vestibule", "ves", "zombie_riot", 7.6, 2.4, 0)
    on("supply", "w", 5.0, "rack", .3, w=5.0, fill="linen", full=.6); on("supply", "e", 5.6, "rack", .3, w=4.4, fill="boxes", full=.6); on("supply", "s", 3.0, "rack", .3, w=2.6, fill="drugs", full=.4); at("supply", 3.0, 3.4, "cartons", n=5); lamp("supply", 3.0, 4.4, WARM, 1.0, 7); box("supply", "bin", "Dressing Bin", "place_ward", 5.2, .7, [.9, 1.1, .6])
    on("wc_ed", "e", 4.6, "stalls", .75, n=4, out=2); at("wc_ed", 1.8, -.12, "sinks", 0, n=2); lamp("wc_ed", 2.6, 4.6, e=.9, r=7); at("wc_ed", 2.4, 5.4, "bedroll", 80, color=[.24, .30, .42])


def upstairs(s):
    on, at, lamp, box, foe = s.on, s.at, s.lamp, s.box, s.foe
    at("gal_n2", 8.5, 3.0, "glass_rail", 0, w=16.6, broken=[5]); at("gal_s2", 8.5, 0.0, "glass_rail", 0, w=16.6, broken=[2, 3])
    at("gal_n", 8.0, .6, "gurney", 90); at("gal_n2", 6.6, 1.0, "wheelchair", 120); at("gal_n", 14.0, 1.6, "stain", w=2.2, cell=13); at("gal_n2", 12.4, 1.4, "mess", rad=1.2, n=14); lamp("gal_n", 5.0, 1.5, e=1.1, r=9); lamp("gal_n", 22.0, 1.5, e=1.0, r=9); lamp("gal_n2", 11.0, 1.5, WARM, 1.0, 9); foe("gal_n2", "gn2", "zombie_runner", 10.0, 1.4, 270)
    at("sur_w", .6, 7.0, "gurney", 0, load="sheet"); at("sur_w", 1.5, 10.0, "stain", w=2.4, cell=13); lamp("sur_w", 1.5, 6.6, DIM, 1.0, 9); at("gal_s", 20.0, 2.3, "gurney", 88); at("gal_s", 6.0, 2.2, "med_cart", 0, color=WHITE); lamp("gal_s", 6.0, 1.5, DIM, 1.0, 9); lamp("gal_s", 22.0, 1.5, e=1.0, r=9); lamp("gal_s2", 12.0, 1.5, WARM, 1.0, 9); foe("gal_s", "gs1", "zombie_shambler", 10.0, 1.5, 90)
    on("link_u", "e", 1.0, "notice", print="sign_quiet", w=.5); lamp("link_u", 1.3, 6.4, e=1.0, r=9); at("cor_u", 8.0, 2.4, "gurney", 88, load="bag"); lamp("cor_u", 8.0, 1.5, e=1.0, r=9); foe("cor_u", "cu", "zombie_shambler", 5.0, 1.5, 90)
    # ward: corridor and six rooms
    at("ward_c", 4.0, .5, "med_cart", 180, color=WHITE); at("ward_c", 12.4, 2.0, "dish_cart", 0); at("ward_c", 27.6, .5, "wheelchair", 80); at("ward_c", 34.4, 2.0, "linen_cart", 0); at("ward_c", 17.0, 1.2, "mess", rad=1.4, n=16); at("ward_c", 31.0, 1.3, "stain", w=2.4, cell=2); lamp("ward_c", 6.0, 1.2, e=1.0, r=9); lamp("ward_c", 20.6, 1.2, e=1.1, r=9); lamp("ward_c", 35.0, 1.2, RED, .9, 8); foe("ward_c", "wc1", "zombie_shambler", 9.0, 1.2, 90); foe("ward_c", "wc3", "zombie_runner", 38.0, 1.2, 270)
    at("station", 5.0, 3.6, "nurse_station", 0, w=6.0, color=MAPLE); at("station", 5.0, 5.6, "nurse_station", 180, w=6.0, color=MAPLE); on("station", "w", 3.4, "whiteboard", w=2.6, h=1.4, lines=9); on("station", "e", 3.4, "file_row", n=4); lamp("station", 5.0, 3.6, WARM, 1.7, 9); box("station", "drawer", "Charge Nurse's Drawer", "regional_staff", 9.3, 6.2, [.5, .9, .5], 90); foe("station", "st1", "zombie_shambler", 1.6, 5.0, 0)
    on("meds", "w", 3.4, "rack", .3, w=4.4, fill="drugs", full=.4); on("meds", "e", 4.4, "wall_unit", w=3.4, color=WHITE); at("meds", 3.4, 5.6, "med_cart", 20); lamp("meds", 3.4, 3.4, e=1.1, r=7); box("meds", "disp", "Medicine Dispenser", "place_drugs", 1.2, 6.5, [1.0, 1.9, .6], 0)
    on("doctors", "n", 2.0, "sofa", .5, w=2.0, color=[.28, .30, .32]); on("doctors", "w", 3.4, "sofa", .5, w=2.0, color=[.28, .30, .32]); at("doctors", 3.0, 3.0, "round_table", n=0); at("doctors", 7.6, 3.6, "table", 0, w=1.6, d=.9, n=4, down=.5); on("doctors", "e", 3.0, "lockers", .3, n=6, color=TEAL); on("doctors", "s", 3.0, "wall_unit", w=2.6); at("doctors", 9.6, 6.1, "bunk", 90); on("doctors", "w", 5.8, "tv"); lamp("doctors", 5.4, 3.6, WARM, 1.4, 9); box("doctors", "locker", "Doctor's Locker", "regional_staff", 10.5, 4.6, [.5, 1.8, .5], 90, kind="locker"); foe("doctors", "do1", "zombie_shambler", 5.6, 5.2, 0)
    on("families", "n", 1.4, "sofa", .5, w=1.9, color=[.44, .34, .24]); on("families", "e", 2.4, "sofa", .5, w=1.9, color=[.44, .34, .24]); at("families", 2.4, 3.4, "round_table", 20, n=3); on("families", "w", 3.0, "picture", print="painting_field", w=1.3); on("families", "e", 5.2, "vending"); at("families", 1.0, 5.8, "plant"); at("families", 4.4, 5.0, "suitcase", 30); lamp("families", 3.4, 3.4, WARM, 1.3, 7); box("families", "case", "Family Suitcase", "place_clothes", 5.0, 5.4, [.7, .4, .5], 25, kind="bag")
    at("dictation", 3.0, 2.0, "desk_pair"); on("dictation", "w", 3.4, "file_row", n=4); lamp("dictation", 3.0, 3.4, WARM, 1.0, 7); box("dictation", "safe", "Records Safe", "place_safe", .7, 1.0, [.6, .8, .6], 90)
    beds(s)
    surgery(s)
    # maternity: somebody kept the nursery going
    for i in range(3):
        for j in range(2): at("nursery", 1.1 + i * 1.05, 1.3 + j * 1.3, "bassinet", 180)
    at("nursery", 4.6, 1.4, "bassinet", 180); at("nursery", 5.6, 3.6, "arm_chair", 140); on("nursery", "s", 4.6, "wall_unit", w=2.0, color=WHITE); lamp("nursery", 3.2, 2.4, (1.0, .82, .60), 1.4, 7); box("nursery", "toys", "Toy Chest", "place_store", 5.9, .8, [.8, .6, .6], 0)
    for r, st, c in (("birth1", "made", [.66, .50, .46]), ("birth2", "slept", [.44, .52, .56])):
        on(r, "s" if r == "birth1" else "n", 4.6, "headwall", w=2.2, on=r == "birth2"); on(r, "s" if r == "birth1" else "n", 4.6, "ward_bed", 1.15, state=st, crank=34); on(r, "s" if r == "birth1" else "n", 6.6, "bassinet", .7); on(r, "e", 2.6 if r == "birth1" else 2.8, "sofa", .5, w=1.8, color=c); on(r, "w", 3.6 if r == "birth1" else 3.8, "wall_unit", w=1.6, color=MAPLE); on(r, "n" if r == "birth1" else "s", 2.4, "tv" if r == "birth1" else "picture", **({} if r == "birth1" else {"w": 1.1}))
        lamp(r, 4.2, 2.5, WARM, 1.3, 7)
    at("birth1", 1.6, 3.6, "gym_ball", color=[.62, .30, .40], r=.36); at("birth1", 6.6, 1.4, "incubator", 90); at("birth1", 3.0, 2.0, "arm_chair", 120); at("birth2", 3.0, .7, "med_machine", 180, on=True); at("birth2", 6.8, 2.0, "drip"); at("birth2", 3.2, 3.4, "papers", rad=1.0, n=12); at("birth2", 6.4, 3.6, "suitcase", 30)
    on("nursery", "e", 3.4, "picture", w=1.0); at("nursery", 2.0, 3.9, "med_cart", 180, color=WHITE)
    box("birth2", "bag", "Hospital Bag, Packed in March", "place_clothes", 7.0, 4.3, [.6, .4, .4], 0, kind="bag"); foe("birth2", "bi2", "zombie_shambler", 2.0, 2.4, 90)
    at("mat_desk", 3.4, 2.2, "nurse_station", 0, w=3.6, color=MAPLE); on("mat_desk", "e", 3.6, "whiteboard", w=1.6, lines=6); lamp("mat_desk", 3.2, 2.6, WARM, 1.2, 7); foe("mat_desk", "md", "zombie_shambler", 5.0, 3.6, 0)
    on("parents", "w", 2.6, "sofa", .5, w=2.0, color=[.36, .42, .40]); on("parents", "e", 2.6, "sofa", .5, w=2.0, color=[.36, .42, .40]); at("parents", 3.7, 3.4, "round_table", n=2); on("parents", "s", 3.7, "picture", w=1.2); lamp("parents", 3.7, 2.4, WARM, 1.0, 6); box("parents", "vend", "Snack Drawer", "place_kitchen", 6.7, 4.5, [.6, .9, .5])
    for i in range(4): at("nicu", 1.2 + i * 1.5, 3.6, "incubator", 0)
    on("nicu", "e", 1.4, "wall_unit", w=1.8, color=WHITE); at("nicu", 1.0, 1.6, "oxygen", n=2); lamp("nicu", 3.4, 3.0, (1.0, .62, .84), 1.5, 7); box("nicu", "seeds", "Drawer Marked SEEDS", "regional_garden", 6.4, 3.0, [.5, .8, .5], 90)


def beds(s):
    on, at, lamp, box, foe = s.on, s.at, s.lamp, s.box, s.foe
    # tidy, lived in, barricaded, a birthday, flooded, burned
    for i in range(1, 7):
        b = "bed%d" % i
        on(b, "w", 3.0 if i == 1 else 2.6, "headwall", w=2.0, on=i == 1, side=-1); on(b, "e", 5.6, "wall_unit", w=1.8)
        on("bath%d" % i, "w", 1.3, "sinks", .03, n=1); at("bath%d" % i, .5, .5, "toilet", 180); at("bath%d" % i, 1.3, 1.6, "stain", w=1.4, cell=[14, 0, 2, 14, 0, 5][i - 1]); lamp("bath%d" % i, 1.4, 1.3, e=.6, r=4)
        if i not in (3, 6): on(b, "n", 1.0, "sofa", .55, w=1.7, color=[[.30, .42, .42], [.44, .34, .24]][i % 2]); on(b, "s", 1.0, "wardrobe", .3) if i in (1, 4, 5) else None
        if i != 2: at(b, 1.6, 4.4, "screen_fold", 90) if i in (4, 6) else on(b, "e", 4.3, "wait_chairs", .3, n=2, color=TEAL)
        lamp(b, 3.6, 3.0, [COOL, WARM, WARM, WARM, DIM, RED][i - 1], [1.2, 1.3, .9, 1.4, 1.0, .8][i - 1], 7)
    on("bed1", "w", 3.0, "ward_bed", 1.15, state="made", crank=24); at("bed1", 5.7, 1.2, "arm_chair", 150); on("bed1", "e", 2.6, "tv"); at("bed1", 1.9, 4.3, "drip"); at("bed1", 5.8, 3.2, "plant"); box("bed1", "cab", "Bedside Cabinet", "place_ward", .5, 4.5, [.5, .8, .5], 90)
    at("bed2", 1.4, 2.0, "ward_bed", -90, state="slept"); at("bed2", 5.0, 1.0, "crate", 10); at("bed2", 5.6, 2.2, "crate", 80); at("bed2", 4.6, 3.2, "round_table", n=1); at("bed2", 2.6, 4.4, "suitcase", 20); at("bed2", 2.0, 3.6, "blanket_heap", 80); at("bed2", 3.6, 4.4, "mess", rad=1.0, n=18); on("bed2", "e", 2.6, "wall_mark", cell=7, w=1.8, y=1.5); box("bed2", "stash", "Crate of Hoarded Pudding", "place_kitchen", 6.2, 1.0, [.8, .6, .6], 90)
    on("bed3", "w", 2.4, "ward_bed", 1.15, state="bare", crank=0); at("bed3", 4.8, 6.6, "barricade_beds", 0, w=1.7); at("bed3", 5.0, 1.6, "gurney", 20, load="sheet"); at("bed3", .8, 1.4, "rubble", rad=.7, n=16, big=.22, color=[.70, .68, .60]); at("bed3", 3.0, 5.0, "stain", w=2.0, cell=2); on("bed3", "e", 2.6, "wall_mark", cell=7, w=2.0, y=1.6); box("bed3", "stash", "Pillowcase Full of Pills", "place_drugs", 6.0, 3.0, [.5, .35, .4], 10, kind="bag")
    on("bed4", "w", 2.6, "ward_bed", 1.15, state="slept", crank=30); at("bed4", 4.4, 2.6, "table", 0, w=1.5, d=.8, n=4, down=.2)
    for j, (x, y, z, c) in enumerate(((3.6, 1.9, 1.0, [.66, .14, .12]), (4.1, 2.1, 1.3, [.14, .36, .60]), (3.9, 1.7, .8, [.72, .60, .14]))): at("bed4", x, z, "gym_ball", up=y - 1.0, r=.14, flat=1.1, color=c)
    at("bed4", 6.0, 4.4, "mess", rad=1.0, n=26); foe("bed4", "walter", "zombie_shambler", 5.2, 4.4, 0); box("bed4", "gift", "Unopened Birthday Present", "regional_gift", 4.9, 2.6, [.4, .3, .3], 14, y=.76, kind="crate")
    on("bed5", "w", 2.6, "ward_bed", 1.15, state="bare", crank=12); at("bed5", 3.4, 3.4, "stain", w=3.8, cell=0); at("bed5", 3.4, 6.6, "stain", w=2.6, cell=0); at("bed5", 5.4, 1.6, "stain", w=2.8, cell=14); at("bed5", 5.6, 2.0, "rubble", rad=.9, n=12, big=.2, color=[.62, .60, .54]); on("bed5", "w", 4.4, "wall_mark", cell=1, w=2.4, y=2.0); on("bed5", "e", 2.2, "wall_mark", cell=1, w=2.4, y=2.0); foe("bed5", "wet", "zombie_bloater", 4.4, 3.4, 180)
    on("bed6", "w", 2.6, "ward_bed", 1.15, state="bare", crank=45); at("bed6", 3.0, 2.6, "stain", w=3.6, cell=5); on("bed6", "w", 2.6, "wall_mark", cell=5, w=3.4, h=3.0, y=1.6); on("bed6", "n", 3.4, "wall_mark", cell=5, w=2.6, y=2.4); at("bed6", 5.2, 2.2, "oxygen", 40, n=2); at("bed6", 4.6, 4.6, "rubble", rad=.9, n=14, big=.18, color=[.14, .13, .12]); box("bed6", "ash", "Scorched Cabinet", "place_ward", .5, 1.1, [.5, .8, .5], 90)


def surgery(s):
    on, at, lamp, box, foe = s.on, s.at, s.lamp, s.box, s.foe
    for r in ("or1", "or2", "or3", "or4", "cath"):
        w = 9 if r != "cath" else 7
        at(r, w * .5, 3.4 if r in ("or1", "or2") else 4.2, "op_table", 0 if r != "or3" else 20, top=3.0); at(r, w * .5 + 1.6, 1.4, "boom", 200, top=3.0, lit=1 if r == "or2" else -1); on(r, "w", 2.0, "med_machine", .5, kind="breath", on=r == "or2")
        lamp(r, w * .5, 3.4, COOL if r != "or4" else (1.0, .86, .62), 1.8, 8, y=2.4)
    for q in ("or1", "or2", "or3", "or4"):   # what every theatre has along its walls
        on(q, "s" if q in ("or1", "or3") else "n", 6.8, "scrub_sinks", n=1); on(q, "w", 5.0, "med_cart", .35, color=WHITE); on(q, "n" if q in ("or1", "or3") else "s", 1.6, "drip", .5); at(q, 3.0, .7, "med_machine", 180, on=q == "or2"); on(q, "w", 3.5, "xray_view", lit=1)
    at("or1", 3.4, 1.6, "tool_table", 80); at("or1", 5.2, 5.4, "gurney", 86, load="sheet"); at("or1", 4.4, 2.2, "papers", rad=1.4, n=18)
    # 1: left in the middle of something
    at("or1", 6.4, 4.8, "tool_table", 20); at("or1", 4.6, 3.6, "stain", w=2.8, cell=2); at("or1", 2.0, 5.6, "med_cart", 40, color=WHITE); on("or1", "n", 7.4, "xray_view", lit=1); box("or1", "tools", "Instrument Cabinet", "regional_surgery", .8, .6, [1.0, 1.8, .5]); foe("or1", "o1", "zombie_shambler", 6.2, 2.4, 0)
    # 2: spotless, set for the next one, for five years
    at("or2", 6.4, 4.6, "tool_table", 0); on("or2", "s", 4.4, "wall_unit", w=3.0, color=WHITE); box("or2", "cab", "Sterile Store", "regional_surgery", 8.2, 6.4, [.9, 1.8, .5]); foe("or2", "o2", "zombie_shambler", 2.2, 5.0, 180)
    # 3: the teddy bear's appendix
    at("or3", 6.6, 5.4, "tool_table", 70); on("or3", "w", 6.4, "whiteboard", w=1.8, lines=5); at("or3", 2.4, 6.4, "chair", 30); at("or3", 3.6, 6.8, "chair", 330); at("or3", 5.0, 7.0, "chair", 10); box("or3", "cart", "Anaesthetic Cart", "regional_surgery", 7.8, 1.0, [.7, 1.0, .5]); foe("or3", "o3", "zombie_shambler", 2.2, 3.2, 90)
    # 4: dinner is served
    at("or4", 6.0, 6.6, "table", 0, w=2.0, d=.9, n=6, down=.1); at("or4", 2.6, 7.4, "bunk", 90); on("or4", "s", 5.6, "wall_unit", w=2.4); at("or4", 6.6, 2.2, "crate", 20); box("or4", "bar", "Drinks Cooler (Organs)", "bar_shelf", 1.2, 2.6, [.8, .6, .5], 90); foe("or4", "o4", "zombie_runner", 4.4, 6.4, 0)
    on("sterile", "n", 6.6, "autoclave", open=True); on("sterile", "n", 1.6, "autoclave"); on("sterile", "s", 1.8, "scrub_sinks", n=3); at("sterile", 3.6, 2.6, "steel_table", w=2.4, d=.9); on("sterile", "e", 4.0, "rack", .3, w=1.8, fill="linen", full=.7); lamp("sterile", 4.0, 2.5, e=1.4, r=7)
    for i, z in enumerate((2.4, 5.2, 8.0, 10.8)):
        on("recovery", "e", z, "cubicle", w=2.5, d=2.8) if z != 5.2 else None; on("recovery", "e", z, "ward_bed", 1.1, state=["slept", "bare", "made", "bare"][i]); on("recovery", "e", z, "headwall", w=1.6)
    at("recovery", 1.6, 4.4, "gurney", 10, load="sheet"); at("recovery", 1.8, 11.4, "nurse_station", -90, w=2.6, color=WHITE); at("recovery", 3.0, 6.0, "stain", w=2.6, cell=2); lamp("recovery", 3.4, 3.4, RED, 1.1, 8); lamp("recovery", 3.4, 9.6, e=1.1, r=8); box("recovery", "cart", "Recovery Cart", "place_ward", .8, 7.0, [.7, 1.0, .5], 90); foe("recovery", "re1", "zombie_shambler", 3.0, 4.0, 90); foe("recovery", "re2", "zombie_bloater", 3.2, 8.6, 0)
    at("cath", 1.4, 7.4, "console", 0, w=2.4, lit=1); on("cath", "s", 5.4, "wall_unit", w=2.4, color=WHITE); at("cath", 5.6, 2.4, "med_cart", 60, color=WHITE); foe("cath", "ca", "zombie_shambler", 5.4, 5.6, 0); box("cath", "drawer", "Catheter Drawers", "regional_surgery", .7, 5.6, [.5, 1.2, .8], 90)
    F = {"run": 5.6, "y": 3.48, "w": 1.95, "sides": [1.0], "carpet": [.34, .36, .36], "wood": [.46, .47, .45], "lv": 1}
    s.pieces.append(["stair_flight", .60, 23.0, 90, F]); lamp("stair_a1", 5.0, 3.0, e=1.1, r=9); lamp("stair_b1", 6.0, 4.0, RED, .9, 8)
    s.pieces.append(["rail_line", -.86, 20.9, 90, {"lv": 1, "w": 4.2}]); s.pieces.append(["rail_line", -1.92, 18.76, 0, {"lv": 1, "w": 2.0}]); s.pieces.append(["rail_line", 25.04, 47.9, 90, {"lv": 1, "w": 4.2}]); s.pieces.append(["rail_line", 24.0, 45.86, 0, {"lv": 1, "w": 2.0}])


def quarantine(s):
    on, at, lamp, box, foe = s.on, s.at, s.lamp, s.box, s.foe
    # the way in: two curtains of plastic, a shower, suits on hooks
    s.door("iso", 21.0, 17.55, -90, 1.9, lv=1, name="Isolation Ward 9", key="key_isolation", kind="steel", h=2.28)
    at("airlock", 3.4, 1.5, "plastic_wall", 90, w=2.8, h=2.95, gap=1.5); at("airlock", 6.0, 1.5, "decon_shower", 90); at("airlock", 8.4, 1.5, "plastic_wall", 90, w=2.8, h=2.95, gap=1.5); on("airlock", "s", 4.2, "haz_suit"); on("airlock", "s", 4.9, "haz_suit")
    at("airlock", 18.0, 1.5, "haz_drum", n=5); at("airlock", 20.4, 1.2, "body_bag", 84); at("airlock", 20.5, 2.1, "body_bag", 92); at("airlock", 14.6, 1.0, "gurney", 90, load="bag"); lamp("airlock", 5.0, 1.5, (.70, 1.0, .72), 1.2, 7); lamp("airlock", 16.0, 1.5, (.70, 1.0, .72), 1.0, 8)
    # the ward: a round desk in the middle, beds along three sides, the three machines are nodes of the fight
    at("ward9", 11.0, 8.6, "reception", 0, r=3.0, arc=130); at("ward9", 11.0, 14.6, "reception", 180, r=3.0, arc=130)
    # glass bays along both walls; between them the aisle round the desk. West 1-4, east 5-8; nine is the big one, with paper fish under its ceiling
    for no, t, st, br, sides in ((1, 1.95, "bare", .1, "lr"), (2, 5.85, "slept", .3, "r"), (3, 16.4, "bare", .5, "lr"), (4, 20.3, "slept", .1, "r")):
        on("ward9", "w", t, "glass_bay", w=3.9, d=4.2, top=3.0, broken=br, sides=sides, no="BED %d" % no, door=.6 if no % 2 else -.6)
        on("ward9", "w", t + (.5 if no % 2 else -.5), "ward_bed", 1.15, state=st); on("ward9", "w", t + (.5 if no % 2 else -.5), "headwall", w=1.8, on=no == 2); on("ward9", "w", t - (1.2 if no % 2 else -1.2), "med_machine" if no in (1, 4) else "drip", .5)
    for no, t, st, br, sides in ((5, 1.95, "bare", .2, "lr"), (6, 5.85, "slept", .1, "l"), (7, 17.75, "bare", .4, "lr"), (8, 21.65, "bare", .2, "")):
        on("ward9", "e", t, "glass_bay", w=3.9, d=4.2, top=3.0, broken=br, sides=sides, no="BED %d" % no, door=-.6 if no % 2 else .6)
        on("ward9", "e", t + (.5 if no % 2 else -.5), "ward_bed", 1.15, state=st); on("ward9", "e", t + (.5 if no % 2 else -.5), "headwall", w=1.8); on("ward9", "e", t - (1.2 if no % 2 else -1.2), "drip" if no % 2 else "med_machine", .5)
    on("ward9", "e", 11.8, "glass_bay", w=8.0, d=5.0, top=3.0, broken=.35, no="BED 9", gap=3.0, sides="lr", sign=[.44, .06, .05], color=[.62, .56, .40])
    on("ward9", "e", 11.8, "ward_bed", 1.35, state="slept", crank=36); on("ward9", "e", 11.8, "headwall", w=2.4, on=True); at("ward9", 19.0, 11.8, "paper_fish", w=4.4, d=6.6, n=26)
    for t in (9.0, 14.6): on("ward9", "e", t, "drip", .8); on("ward9", "e", t - .8, "drip", .6)
    on("ward9", "e", 15.2, "arm_chair", .7, -30); at("ward9", 19.6, 9.0, "papers", rad=1.1, n=26)
    # the staff's last line: beds and cabinets pushed together in front of the desk, sheeting, drums, what they carried in
    at("ward9", 6.6, 10.4, "barricade_beds", 78, w=2.4); at("ward9", 6.9, 13.9, "sandbags", 20, w=2.2, rows=3); at("ward9", 14.8, 19.8, "body_bag", 10); at("ward9", 15.7, 19.9, "body_bag", -6); at("ward9", 16.6, 19.7, "body_bag", 4)
    at("ward9", 9.0, 2.2, "gurney", 84, load="sheet"); at("ward9", 6.4, 19.6, "haz_drum", 20, n=4); at("ward9", 14.6, 3.0, "med_cart", 150, color=WHITE); at("ward9", 8.0, 20.4, "gurney", 95, tilt=86); at("ward9", 12.8, 21.2, "wheelchair", 200); at("ward9", 7.0, 5.4, "tool_table", 30)
    at("ward9", 11.0, 16.2, "papers", rad=3.6, n=90); at("ward9", 14.6, 6.0, "stain", w=3.0, cell=2); at("ward9", 6.2, 15.6, "stain", w=2.8, cell=14); at("ward9", 11.0, 19.6, "mess", rad=2.0, n=24)
    lamp("ward9", 5.0, 5.0, (.74, 1.0, .72), 1.4, 9); lamp("ward9", 17.0, 5.6, (.74, 1.0, .72), 1.3, 9); lamp("ward9", 11.0, 11.8, RED, 1.2, 9); lamp("ward9", 5.0, 18.6, (.74, 1.0, .72), 1.3, 9); lamp("ward9", 17.6, 18.0, (.74, 1.0, .72), 1.4, 9)
    foe("ward9", "bed_nine", "bed_nine", 18.2, 11.8, 90)
    box("ward9", "desk", "Isolation Desk", "regional_quarantine", 11.0, 11.6, [.6, .8, .5], 0); box("ward9", "cab", "Site 3 Medical Case", "regional_quarantine", 10.4, 22.9, [1.1, .7, .6], 0, kind="crate")
    on("marsh", "e", 3.0, "file_row", n=4); at("marsh", 3.0, 4.6, "manager", 180); on("marsh", "w", 5.4, "sofa", .5, w=2.0, color=[.30, .36, .38]); on("marsh", "e", 6.4, "whiteboard", w=2.0, lines=8); at("marsh", 5.6, .9, "plant"); lamp("marsh", 3.2, 4.4, WARM, 1.3, 8); box("marsh", "safe", "Dr. Marsh's Safe", "regional_quarantine", .7, 7.4, [.6, .8, .6], 90)
    on("store9", "e", 3.4, "rack", .3, w=5.0, fill="drugs", full=.6); on("store9", "s", 2.0, "rack", .3, w=2.6, fill="linen", full=.6); at("store9", 1.6, 2.6, "haz_drum", n=4); at("store9", 2.2, 5.6, "cartons", n=6); lamp("store9", 3.0, 4.0, (.74, 1.0, .72), 1.0, 7); box("store9", "lot7", "Case of Lot 7", "regional_quarantine", 1.2, 6.8, [1.0, .7, .6], 90, kind="crate")


def furnish(R, outer):
    s = Set(R, outer)
    ground(s); emergency(s); upstairs(s); quarantine(s)
    return {"in": s.pieces, "lights": s.lights, "loot": s.loot, "spawns": s.spawns, "doors": s.doors, "nodes": [["res://scripts/ai/bosses/ward_nine_fight.gd", "WardNineFight", {}]]}
