"""hotel_slab.py - D-226 the usual hotel: one or two wings with a corridor in the middle, stairs at both ends, lobby, breakfast room, pool and offices in the ground floor. What makes each
of them itself comes from its own file: outline, number of storeys, roof, a facade pattern, colours, carpets, stories, notes."""
from hotel_kit import *
from hotel_rooms import *

STONE, CAP = [.66, .64, .60], [.58, .55, .49]


def strip(h, axis, at, dir, a, b, P, bays=(), y0=-.6, lift=0.0):
    """A strip of wall a..b in the paint P = dict(col, out, top, mat, base (height, 0 = none), base_mat, base_col, belt, bay (colour of the window bays, None = none), cornice, floors (lines at every floor))."""
    out, top = P.get("out", 0), P.get("top", .9); col, mat = P["col"], P.get("mat", "stucco"); base = P.get("base", 1.0); bm, bc = P.get("base_mat", "ledgestone"), P.get("base_col", STONE); cap = P.get("cap", CAP); hi = h.top + top; roof = {"roof": h.top}
    if P.get("cornice"): roof.update(cornice=P["cornice"], cornice_color=P.get("cornice_col", cap))
    foot = lambda x=0.0: ([[y0, base, bm, bc, .06 + x], [base, base + .2, "stucco", cap, .11 + x]] if base > y0 and base > 0 else [])
    lo = max(y0, base + .2) if base > 0 else y0; bands = [[lo, hi, mat, col]]
    if "two" in P: y = h.LV[P.get("two_at", 1)] - .25; bands = [[lo, y, mat, P["two"]], [y, y + .22, "stucco", cap, .09], [y + .22, hi, P.get("two_mat", mat), col]] if lo < y else bands
    s = a; q = P.get("bay"); up = h.LV[-1] + 2.55
    for m, hw in (sorted(bays) if q else []) + [(None, 0)]:
        e = b if m is None else m - hw
        if e - s > .02: h.skin(axis, at, s, e, dir, out, foot() + bands, **roof)
        if m is None: break
        h.skin(axis, at, m - hw, m + hw, dir, max(0, out - .08), foot(min(.08, out)) + [[lo, up, "stucco", q]]); h.skin(axis, at, m - hw, m + hw, dir, out, [[up, hi, mat, col]], **roof); s = m + hw


def slab_shell(h, L, HD, n, W, first, front, back, ends, low=()):
    """Walls, floors, roof of a wing along x; front / back = patterns [(modules, paint), ...] laid from the west... from -L on; ends = (paint, paint). low = pieces of the front wall that a lobby replaces."""
    h.outer("x", -HD, -L, L, -1); h.outer("x", HD, -L, L, 1); h.outer("z", -L, -HD, HD, -1); h.outer("z", L, -HD, HD, 1); h.roof(-L, -HD, L, HD)
    for lv in range(h.n): h.slab(lv, -L, -HD, L, HD)
    for at, dr, pat in ((-HD, -1, front), (HD, 1, back)):
        i = 0; a = -L - .15
        for k, (m, P) in enumerate(pat):
            i += m; b = L + .15 if k == len(pat) - 1 else round(first + i * W, 3); strip(h, "x", at, dr, a, b, P, [(first + (j + .5) * W, P.get("bay_w", 1.15)) for j in range(i - m, i) if j < n]); a = b
    for at, dr, P in ((-L, -1, ends[0]), (L, 1, ends[1])): strip(h, "z", at, dr, -HD - .15, HD + .15, P)


def end_windows(h, L, HD, ex=(True, True), door=True):
    for k, (at, dr) in enumerate(((-L, -1), (L, 1))):
        if not ex[k]: continue
        for lv in range(h.n):
            if lv == 0 and door: h.hole("z", at, dr, -.75, .75, .12, 2.3, "steel"); h.out("flat_canopy", at + dr * .3, 0, 90 if dr < 0 else 270, w=2.4)
            else: h.hole("z", at, dr, -.8, .8, h.LV[lv] + .5, h.LV[lv] + 2.3, "hw", ac=False, st="bare")


# --- the ground floor's rooms: o = (x, z, yaw, mirrored, width), v runs from the corridor (0) to the outside wall (D) -------------------------------------------------
def frame(h, side, i0, i1, first, W, cw):
    a, w = first + i0 * W, (i1 - i0) * W; return (round(a, 3), cw / 2, 0, False, w) if side > 0 else (round(a + w, 3), -cw / 2, 180, False, w)


def box_in(h, o, D, look, holes, lv=0, sides=True, **kw):
    w = o[4]; h.wallm(o, 0, 0, w, 0, holes, lv)
    if sides: h.wallm(o, 0, 0, 0, D, lv=lv); h.wallm(o, w, 0, w, D, lv=lv)
    h.roomm(o, 0, 0, w, D, look, lv, **kw)


def glass(h, o, D, u0, u1, y0=.5, y1=3.0, kind="glass", **kw): h.windowm(o, u0, u1, D, y0, y1, kind, **dict({"bay": 1.5, "transom": 0}, **kw)) if kind == "glass" else h.windowm(o, u0, u1, D, y0, y1, kind, **kw)


# Who used the lobby after the hotel was over: [piece, u, v, yaw, options]; w = its width, m = the middle, where the way from the door to the corridor stays free.
LIFE = {
    "hampton": lambda w, m: [("tent_sheet", m + 2.6, 6.4, 20, {}), ("mattress", m + 2.6, 6.4, 20, {}), ("cots", 2.4, 2.0, 0, {"nx": 3, "nz": 1}), ("balloons", m - 2.4, 2.0, 0, {"n": 7}), ("crib", 5.0, 1.0, 0, {}), ("water_jugs", m + 2.4, .8, 0, {"n": 7}), ("pinned", 4.2, .1, 180, {"n": 34, "w": 4.6, "h": 1.2, "y": 1.5}), ("bag_heap", w - 4.6, 1.3, 0, {"rad": .8, "h": .55}), ("table", m - 2.5, 6.8, 90, {"w": 1.5, "d": .7, "n": 4})],
    "fairfield": lambda w, m: [("sort_desk", m + 2.9, 6.3, 90, {"text": "BILLETING"}), ("crates_mil", 1.3, 1.1, 180, {"words": ["SHIRTS, WHITE 44", "PILLOWS", "FORMS 7-B"]}), ("crates_mil", 3.9, 1.1, 180, {"words": ["BANDS", "FILTERS"]}), ("suit_mask", 5.4, .1, 180, {}), ("suit_mask", 6.1, .1, 180, {}), ("suit_mask", 6.8, .1, 180, {"mask": False}), ("file_row", w - 5.4, .5, 180, {"n": 4}), ("queue_rail", m - 2.2, 4.2, 90, {"n": 2}), ("wait_chairs", 3.0, 3.1, 0, {"n": 4})],
    "candlewood": lambda w, m: [("garden", m + 2.7, 7.7, 0, {"n": 3, "alive": .4, "lit": True}), ("garden", m - 2.8, 7.9, 0, {"n": 2, "alive": .3, "lit": False}), ("rack", 2.6, .4, 180, {"w": 2.4, "fill": "cans", "full": .5}), ("water_jugs", 5.0, .7, 0, {"n": 9}), ("high_table", 3.0, 2.6, 0, {"w": 3.0}), ("chess", 2.1, 5.6, 0, {"up": .42}), ("pinned", w - 5.4, .1, 180, {"n": 22, "w": 2.6, "h": 1.1, "y": 1.6}), ("candles", m + 2.6, 2.2, 0, {"n": 6, "rad": .35})],
    "tru_home2": lambda w, m: [("sandbags", .4, 2.6, 90, {"w": 4.4, "rows": 5}), ("sandbags", w - 6.4, 2.4, 90, {"w": 2.4, "rows": 5}), ("scrap_wall", m + 3.2, 5.0, 0, {"w": 3.0}), ("crates_mil", 1.2, .9, 180, {"words": ["WAFFLES", "WAFFLES", "HOSTAGE (1)"]}), ("mattress", 4.4, 1.1, 90, {}), ("rug", m, 4.6, 0, {"w": .14, "d": 8.6, "mat": "paint", "color": [.72, .12, .08]}), ("drum", m - 2.6, 7.2, 0, {"lit": True}), ("bottles_on", m + 2.4, 1.0, 0, {"n": 16, "rad": .6})],
    "la_quinta": lambda w, m: [("vending", 1.0, .55, 180, {"side": 1}), ("vending", 2.1, .55, 180, {"side": 0}), ("vending", 3.3, .62, 170, {"side": 1}), ("vending", 4.5, .55, 180, {"side": 0}), ("cartons", m + 2.4, 1.2, 0, {"n": 7}), ("cartons", m + 2.5, 7.6, 40, {"n": 5}), ("papers", 3.0, 2.0, 0, {"n": 14, "rad": 1.1}), ("suitcase", m - 2.4, 7.3, 25, {"open": True})],
    "comfort_inn": lambda w, m: [("cots", 2.7, 2.2, 0, {"nx": 4, "nz": 1}), ("curtain_ward", 2.7, 3.7, 0, {"w": 5.0}), ("wait_chairs", m + 2.6, 7.9, 0, {"n": 3}), ("wait_chairs", m - 2.6, 7.9, 0, {"n": 3}), ("bands", m + 1.7, 5.4, 0, {"n": 30, "rad": .8}), ("bag_heap", m + 2.7, 1.5, 0, {"rad": 1.0, "h": .8}), ("tally", 5.0, .1, 180, {"n": 41, "y": 1.6})],
    "americinn": lambda w, m: [("drum", m - 2.6, 1.8, 0, {"lit": True}), ("mattress", 1.2, 1.4, 90, {}), ("mattress", 3.2, 1.3, 85, {}), ("crate", m + 2.4, 1.0, 12, {}), ("bottles_on", 2.2, 2.7, 0, {"n": 14, "rad": .6}), ("trap_cans", m, 7.7, 0, {"w": 2.2}), ("water_jugs", m + 2.6, 7.6, 0, {"n": 6}), ("pallets", m - 2.6, 7.2, 30, {"n": 3})],
    "quality_inn": lambda w, m: [("sort_desk", 2.8, 1.8, 180, {"text": "INSPECTION"}), ("file_row", 5.4, .5, 180, {"n": 3}), ("papers", 2.6, 3.0, 0, {"n": 40, "rad": 1.2}), ("pinned", 2.8, .1, 180, {"n": 44, "w": 4.4, "h": 1.5, "y": 1.6}), ("luggage_cart", m + 2.6, 1.2, 70, {"full": True}), ("skeleton", m - 2.5, 7.4, 200, {"pose": "sit", "shirt": [.5, .5, .52]})],
    "holiday_inn": lambda w, m: [("sandbags", m - 4.6, 6.9, 90, {"w": 2.6, "rows": 5}), ("sandbags", m + 2.0, 6.9, 90, {"w": 2.6, "rows": 5}), ("drum", 5.0, 2.3, 0, {"lit": True}), ("mattress", 1.2, 1.3, 90, {}), ("mattress", 3.1, 1.3, 95, {}), ("scrap_wall", m + 2.2, 2.4, 90, {"w": 2.6}), ("crate", w - 4.4, .9, 8, {}), ("bottles_on", 3.4, 2.8, 0, {"n": 18, "rad": .7})],
}


def lobby(h, o, D, S, name, note=None, floor="stone_floor", word=None, desk="r", loot=True, life=None):
    w = o[4]; box_in(h, o, D, "h_lobby", [[w / 2, w - 1.0, "open", {"y1": 2.75}]], floor_mat=floor, floor=S.get("lobby_floor", [.48, .35, .25] if floor == "wood" else [.8, .78, .74])); m = w / 2; s = 1 if desk == "r" else -1; U = lambda u: u if s > 0 else w - u; Y = lambda y: y if s > 0 else 360 - y
    glass(h, o, D, .5, m - 1.6, .5, 3.1, transom=2.45, broken=[1]); glass(h, o, D, m + 1.6, w - .5, .5, 3.1, transom=2.45, boards=[0] if w > 10 else []); h.windowm(o, m - 1.0, m + 1.0, D, .12, 2.7, "door")
    h.putm(o, "h_reception", U(w - 2.3), 3.9, Y(90), 0, w=min(4.6, D - 4), wood=S["wood"], top=S.get("top", [.6, .58, .52])); h.putm(o, "wall_panel", U(w - .1), 3.9, Y(90), 0, w=5.0, h=2.9, color=S.get("panel", [.40, .27, .17])); h.putm(o, "hotel_word", U(w - .16), 3.9, Y(90), 0, y=2.35, text=word or name, size=.30, ink=S.get("ink", [.85, .74, .48]), depth=.04)
    h.putm(o, "rug", U(3.0), 5.4, 0, 0, w=4.2, d=4.6, mat=S.get("carpet", "carpet_swirl")); h.putm(o, "sofa_l", U(.75), 5.6, Y(270), 0, w=2.4, color=S["chair"]); h.putm(o, "low_table", U(2.1), 5.6, 90, 0, wood=S["wood"]); h.putm(o, "lounge", U(3.6), 4.6, Y(75), 0, color=S["cloth"]); h.putm(o, "lounge", U(3.7), 6.4, Y(105), 0, color=S["cloth"]); h.putm(o, "floor_lamp", U(.6), 7.5, 0, 0, lit=True); h.putm(o, "plant", U(.7), D - .7, 0, 0); h.putm(o, "pendant", U(w - 2.6), 3.9, 90, 0, n=3, gap=1.3, y=2.0, ceil=h.d["room_h"][0])
    h.putm(o, "luggage_cart", U(w - 3.4), 7.6, 30, 0, full=h.R.random() < .5); h.putm(o, "mess", m, 5, 0, 0, rad=2.6, n=26); h.putm(o, "papers", m, 3, 0, 0, n=10, rad=.8)
    h.lampm(o, 3.0, 2.7, 5, [1.0, .90, .72], 1.5, 8, 0); h.lampm(o, w - 2.6, 2.7, 4.5, [1.0, .90, .72], 1.5, 8, 0)
    for name_, u, v, y, k in LIFE.get(life or h.key, lambda w, m: ())(w, m): h.putm(o, name_, U(u), v, Y(y) if y else 0, 0, **k)
    if loot: h.lootm(o, "till", "Front Desk Drawer", "bar_register", U(w - .55), 6.9, [.5, .7, .5], 0); h.lootm(o, "lost", "Lost and Found Box", "place_lost", U(4.6), 1.0, [.6, .5, .5], 0)
    if note: h.notem(o, note[0], "paper", U(w - 2.35), 1.10, 3.0, Y(90), 0, title=note[1], text=note[2], **(note[3] if len(note) > 3 else {}))
    x, z = h.at(o, m, D); return x, z


def breakfast(h, o, D, S, note=None, open_=True, spawn="zombie_shambler"):
    w = o[4]; box_in(h, o, D, "h_lobby", [[w / 2, min(4.0, w - 1), "open", {"y1": 2.6}]], floor_mat=S.get("dine_floor", "wood"), floor=S.get("dine_col", [.42, .31, .21]))
    for i in range(int(w // 4.2)): glass(h, o, D, 4.2 * i + .7, 4.2 * i + 3.5, .8, 2.9, bay=1.4, **({"broken": [1]} if i == 1 else {}))
    h.putm(o, "buffet_bar", .12, D / 2, 270, 0, w=min(5.6, D - 2.6), wood=S["wood"]); h.putm(o, "high_table", w - 2.5, 2.2, 0, 0, w=2.6, wood=S["wood"]); h.putm(o, "hpic", .14, 1.0, 270, 0, print="breakfast_hours", w=.7, y=1.7); h.putm(o, "tv", w - .1, D * .4, 90, 0)
    for i in range(int((w - 3) // 2.4)):
        for j in range(2): h.putm(o, "table", 3.6 + 2.4 * i, D - 1.8 - 2.6 * j, 0, 0, w=.9, d=.8, n=h.R.choice([2, 4]), color=S["cloth"], top=S.get("table", [.42, .30, .2]), down=.25)
    h.putm(o, "mess", w / 2, D / 2, 0, 0, rad=2.6, n=34); h.lampm(o, w * .3, 2.7, D * .5, [1.0, .92, .76], 1.4, 7.5, 0); h.lampm(o, w * .75, 2.7, D * .5, [1.0, .92, .76], 1.3, 7.5, 0); h.lootm(o, "breakfast", "Breakfast Fridge", "place_kitchen", w - .5, D - 1.0, [.8, 1.8, .8], 0)
    if spawn: h.spawnm(o, "bk", spawn, w * .5, 2.0, 0)
    if note: h.notem(o, note[0], "paper", .4, .94, D / 2 - 1.2, 270, 0, title=note[1], text=note[2], **(note[3] if len(note) > 3 else {}))


def pool(h, o, D, S, note=None, tub=True, spawn="zombie_shambler"):
    w = o[4]; box_in(h, o, D, "h_pool", [[1.6, 1.6, "swing", {"way": 1 if o[2] == 0 else -1, "window": True}]], top=h.d["room_h"][0])
    for i in range(int(w // 4.2)): glass(h, o, D, 4.2 * i + .6, 4.2 * i + 3.6, .7, 3.0, bay=1.5)
    a, b = h.at(o, 3.9, 2.0), h.at(o, w - (3.6 if tub else 1.0), D - 1.7); h.put("basin", 0, 0, 0, 0, rect=[round(min(a[0], b[0]), 2), round(min(a[1], b[1]), 2), round(max(a[0], b[0]), 2), round(max(a[1], b[1]), 2)], wide=.4); h.putm(o, "pool_step", 3.5, D * .5, 270 + 180, 0, w=1.8)
    if tub: h.putm(o, "hot_tub", w - 1.9, D - 2.4, 0, 0, rad=1.0)
    h.putm(o, "hpic", w * .5, .1, 180, 0, print="pool_rules", w=.9, y=1.7); h.putm(o, "towel_bin", .1, 5.6, 270, 0); h.putm(o, "ring_buoy", .1, 3.8, 270, 0)
    for i, v in enumerate((3.2, 7.5)): h.putm(o, "lounger", .62, v, 180, 0, down=i == 1)
    for i in range(3): h.putm(o, "float", 5.0 + i * 1.5, D * .5 + h.R.uniform(-1, 1), h.R.randint(0, 359), 0, up=.35, kind=["ring", "duck", "noodle"][i])
    h.lampm(o, w * .35, 2.7, D * .5, [.72, .96, .94], 1.4, 8, 0); h.lampm(o, w * .8, 2.7, D * .5, [.72, .96, .94], 1.2, 7, 0); h.lootm(o, "pool", "Pool Locker", "locker_room", w - .5, 1.2, [.6, 1.8, .5], 0)
    if spawn: h.spawnm(o, "pool", spawn, 1.5, 6.2, 0)
    if note: h.notem(o, note[0], "wall", .1, 1.5, 1.4, 270, 0, title=note[1], text=note[2])


def office(h, o, D, S, note=None):
    w = o[4]; box_in(h, o, D, "office", [[1.4, 1.0, "swing", {"way": 1 if o[2] == 0 else -1, "color": S["door"]}]]); h.shut_window(o, D, 0, st="sheer", u=w / 2)
    h.putm(o, "manager", w * .5, D - 2.6, 0, 0); h.putm(o, "file_row", w - .1, 4.0, 90, 0, n=3); h.putm(o, "bunk", .7, D - 1.6, 270, 0); h.putm(o, "pinned", .1, 4.2, 270, 0, n=14, w=1.8); h.lampm(o, w / 2, 2.6, D / 2, [1.0, .90, .72], 1.2, 7, 0); h.lootm(o, "safe", "Office Safe", "place_safe", w - .6, 1.0, [.6, .8, .6], 0)
    if note: h.notem(o, note[0], note[3] if len(note) > 3 else "clipboard", w * .5, .78, D - 2.9, 0, 0, title=note[1], text=note[2])


def laundry(h, o, D, S, note=None):
    w = o[4]; box_in(h, o, D, "h_service", [[1.8, 1.6, "swing", {"way": 1 if o[2] == 0 else -1}]]); h.shut_window(o, D, 0, st="bare", u=w / 2) if w < 5 else None
    h.putm(o, "h_washer", w - .1, D * .35, 90, 0, n=3, size=.9); h.putm(o, "h_washer", w - .1, D * .72, 90, 0, n=2, size=.9, dryer=True); h.putm(o, "rack", .5, D * .55, 270, 0, w=2.6, fill="linen", full=.7); h.putm(o, "steel_table", w * .45, D * .6, 90, 0, w=2.0, d=.8); h.putm(o, "hk_cart", w * .4, 2.6, 80, 0); h.lampm(o, w / 2, 2.6, D / 2, [.9, 1.0, .92], 1.2, 7.5, 0); h.lootm(o, "linen", "Linen Cart", "hotel_linen", .8, 2.6, [1.1, 1.1, .5], 0, 90)
    if note: h.notem(o, note[0], "paper", w * .45, .95, D * .6, 0, 0, title=note[1], text=note[2])


def gym(h, o, D, S, note=None):
    w = o[4]; box_in(h, o, D, "h_service", [[1.6, 1.6, "swing", {"way": 1 if o[2] == 0 else -1, "window": True}]], floor_mat="rubber", floor=[1, 1, 1]); glass(h, o, D, .8, w - .8, .9, 2.9, bay=1.4)
    for i in range(max(1, int((w - 1.4) // 1.3))): h.putm(o, "h_treadmill", 1.1 + 1.3 * i, D - 1.8, 0, 0)
    h.putm(o, "weights", w - .1, 3.4, 90, 0); h.putm(o, "mirror", .1, 4.4, 270, 0, w=3.0, h=1.7, y=1.3, broken=True); h.putm(o, "gym_bike", 1.4, 4.2, 90, 0); h.lampm(o, w / 2, 2.6, D / 2, [.9, 1.0, .95], 1.2, 7.5, 0)
    if note: h.notem(o, note[0], "wall", w * .5, 1.5, .1, 180, 0, title=note[1], text=note[2])


def meeting(h, o, D, S, note=None, camp=True):
    w = o[4]; box_in(h, o, D, "h_ball", [[1.8, 1.6, "swing", {"way": 1 if o[2] == 0 else -1, "color": S["door"]}]])
    for i in range(int(w // 4.2)): h.shut_window(o, D, 0, u=4.2 * i + 2.1)
    if camp: h.putm(o, "cots", w * .5, D * .55, 0, 0, nx=max(3, int((w - 2) // 1.45)), nz=2); h.putm(o, "curtain_ward", w * .5, D * .55, 0, 0, w=w - 2.4); h.putm(o, "crates_mil", w - 1.4, 1.2, 180, 0)
    else: h.putm(o, "table", w * .5, D * .5, 0, 0, w=min(5.2, w - 2.4), d=1.2, n=10, color=[.12, .12, .13], down=.1); h.putm(o, "pinned", w * .5, D - .1, 0, 0, n=20, w=2.6)
    h.putm(o, "hpic", w - .1, D * .5, 90, 0, print="site_rules", w=.7, y=1.6); h.lampm(o, w / 2, 2.6, D / 2, [1.0, .90, .72], 1.3, 8, 0); h.lootm(o, "meet", "Supply Crate", "place_ward", .9, D - 1.0, [.9, .7, .6], 0)
    if note: h.notem(o, note[0], "paper", w * .5, .5 if camp else .78, D * .5, 0, 0, title=note[1], text=note[2])


def floor_things(h, L, lv, cw, kinds=("zombie_shambler",), sign=None, ice=None, D=9.1):
    """What every corridor has: exit signs, a few of the dead."""
    h.put("exit_sign", -L + 5.0, -cw / 2 + .09, 180, lv); h.put("exit_sign", L - 5.0, cw / 2 - .09, 0, lv); h.put("hpic", -L + 6.6, cw / 2 - .09, 0, lv, print="way_out", w=.5, y=1.55)
    for i, k in enumerate(kinds): h.spawn("f%d%s" % (lv, "abcdef"[i]), k, round(-L * .62 + 1.24 * L * (i + .5) / len(kinds), 1), 0, h.R.choice([90, 270]), lv)


def storey(h, lv, L, n, cw, W, D, opens, skip, kinds, base=(1, 21), dress=6, hall="h_hall"):
    wing(h, "x", -L, n, 0, cw, W, D, lv, {-1: base[0], 1: base[1]}, opens, skip, hall=hall, dress=dress); floor_things(h, L, lv, cw, kinds, D=D)


def alcove(h, o, lv, D):  # ice and drinks, open to the corridor
    h.wallm(o, 0, 0, o[4], 0, [[o[4] / 2, 1.6, "open", {"y1": 2.3}]], lv); h.wallm(o, 0, 0, 0, D, lv=lv); h.wallm(o, o[4], 0, o[4], D, lv=lv); h.wallm(o, 0, 3.4, o[4], 3.4, lv=lv); h.roomm(o, 0, 0, o[4], 3.4, "h_service", lv)
    h.putm(o, "ice", 1.0, 3.3, 0, lv); h.putm(o, "vending", 2.2, 3.35, 0, lv); h.putm(o, "vending", 3.3, 3.35, 0, lv, color=[.12, .26, .46]); h.putm(o, "bin", .5, .8, 0, lv); h.lampm(o, 2, 2.3, 1.7, [.86, 1.0, .92], .9, 5, lv); h.shut_window(o, D, lv, st="bare")


def entrance(h, x, z, S, text, w=11.0, d=7.6, y0=3.9, posts=None, **kw):
    """Porte-cochere before the front door at (x, z), z = the outside wall."""
    p = posts or [[-w / 2 + 1, -d / 2 + 1], [w / 2 - 1, -d / 2 + 1]]; h.out("h_porte", x, z - d / 2 - .1, 0, **dict(dict(w=w, d=d, y0=y0, h=.85, posts=p, color=S["dark"], text=text, ink=S.get("ink", [.94, .90, .80]), size=.5, word_lit=0, lit=.4), **kw)); h.lamp(x, y0 - .4, z - d / 2, [1.0, .84, .60], 1.4, 10, out=True)
