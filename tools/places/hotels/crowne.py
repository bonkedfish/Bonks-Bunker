"""the Crowne Plaza on Talmadge Street, in two wings that meet at an angle as the real ones do, its water park and the conference centre behind it.
Wing east = "crowne_plaza" (lobby, bar and grill, kitchen; mezzanine; the lifts at the knee), wing west = "crowne_plaza_west" (coffee shop, offices, laundry, gym). Each wing is drawn in its
own frame; they share the corner KNEE and a wedge between them, half of it belongs to each. Processing Site 3 was here in the first weeks; quest sq_checkout starts at the desk."""
import math
from hotel_kit import *
from hotel_rooms import *

KNEE = (991.1, 926.8)                 # where the two fronts meet, map metres (OSM way 1049374198)
ROT_E, ROT_W = -173.0, -133.6
CW, D, W = 2.2, 9.1, 4.2
HD = CW / 2 + D                       # 10.2: half a wing's depth
LE, LW = 22.5, 23.5                   # half lengths
WEDGE = 7.3                           # the wedge's outer edge, each half
PARK = ((928.3, 941.9), 177.0)
CONF = ((980.7, 846.35), -12.11)


def origin(rot, x, z):                # where a wing's middle lies if its point (x, z) is the knee
    q = world((0, 0), rot, x, z); return KNEE[0] - q[0], KNEE[1] - q[1]


BACK = [.40, .365, .315]
LIGHT, TAUPE, DARK, STONE, CAP = [.60, .565, .49], [.44, .395, .335], [.235, .23, .225], [.66, .64, .60], [.58, .55, .49]
STYLE = dict(look="h_room", cloth=[.16, .24, .34], pad=[.42, .40, .35], wood=[.26, .18, .12], cur=[.30, .34, .38], chair=[.46, .38, .24], door=[.25, .175, .12], art=["art_cranes", "art_river", "art_shapes_0", "art_shapes_1", "art_field"])
WINDOW = {"frame": [.15, .145, .14], "reveal": [.24, .235, .23], "sill": [.30, .29, .28], "cur": [.30, .34, .38], "mull": [.34], "grille": [.22, .215, .21], "trim": [.035, .09, [.62, .59, .52]]}
COMMON = dict(frame=[.15, .145, .14], coping=[.2, .195, .19], steel_door=[.36, .34, .31], window=WINDOW, tints={"h_hall.floor": [.80, .78, .74], "h_room.floor": [.62, .66, .72]})


def facade(h, axis, at, dir, a, b, field, out, top, bays=(), base=3.75, y0=-.6, spandrel=DARK, base_mat="ledgestone", stone=STONE, cap=CAP, mat="stucco", belt=True, roof=True, cornice=None):
    """One strip a..b: stone foot, belt course, plain field up to the parapet; window bays [middle, half width] are set back 9 cm in a dark colour from the first floor to under the parapet."""
    foot = [[y0, base, base_mat, stone, .07]] + ([[base, base + .32, "stucco", cap, .13]] if belt else []) if y0 < base else []
    lo = max(y0, base + (.32 if belt else 0)) if foot else y0; rf = {"roof": h.top, "cap": h.d.get("coping")} if roof else {}
    if cornice: rf.update(cornice=cornice[0], cornice_color=cornice[1])
    hi = h.LV[-1] + 2.62; s = a
    for m, hw in sorted(bays) + [(None, 0)]:
        e = b if m is None else m - hw
        if e - s > .02: h.skin(axis, at, s, e, dir, out, foot + [[lo, h.top + top, mat, field]], **rf)
        if m is None: break
        h.skin(axis, at, m - hw, m + hw, dir, max(0, out - .09), ([[y0, base, base_mat, stone, .07 + min(.09, out)]] + ([[base, base + .32, "stucco", cap, .13 + min(.09, out)]] if belt else []) if foot else []) + [[lo, hi, "stucco", spandrel]])
        h.skin(axis, at, m - hw, m + hw, dir, out, [[hi, h.top + top, mat, field]], **rf); s = m + hw


def east():
    h = Hotel("crowne_plaza", "Crowne Plaza", 2021, 5, origin(ROT_E, LE, -HD), ROT_E, 45.0, 20.4, ways=[1049374198], radius=95, **COMMON); h.S = STYLE
    X = [round(-LE + i * W, 3) for i in range(11)]; f = lambda i: (X[i] + X[i + 1]) / 2          # module edges; the last 3 m (19.5..22.5) are lifts and linen
    h.outer("x", -HD, -LE, X[5], -1); h.outer("x", -HD, X[5], 0, -1, y1=7.2); h.outer("x", -HD, X[5], 21, -1, 7.2); h.outer("x", -HD, 21, LE, -1); h.outer("x", HD, -LE, LE + WEDGE, 1); h.outer("z", -LE, -HD, HD, -1)
    h.outer("x", -20.0, 0, 21, -1, y1=7.95); h.outer("z", 0, -20.0, -HD, -1, y1=7.95); h.outer("z", 21, -20.0, -HD, 1, y1=7.95)
    for lv in range(5):
        h.slab(lv, -LE, -HD, LE, HD); h.slab(lv, LE, -HD, LE + WEDGE, HD)
        h.tri(lv, [(LE, -HD), (LE, HD), (LE + WEDGE, HD)], look="h_hall" if lv else "h_lobby", sides=[["x", HD, -1.0, LE, LE + WEDGE]])
    h.slab(0, 0, -20, 21, -HD); h.roof(-LE, -HD, LE, HD); h.roof(0, -20, 21, -HD, 7.2); h.tri("roof", [(LE, -HD), (LE, HD), (LE + WEDGE, HD)])
    # --- the front: stair tower, then bays that stand out and lie back by turns
    facade(h, "x", -HD, -1, -LE - .15, X[1], DARK, .42, 2.3)
    for i0, i1, col, out, top in ((1, 3, LIGHT, .0, .95), (3, 5, TAUPE, .55, 1.55)): facade(h, "x", -HD, -1, X[i0], X[i1], col, out, top, [(f(i), 1.16) for i in range(i0, i1)])
    h.skin("x", -HD, X[5], 0, -1, 0, [[-.6, 3.75, "ledgestone", STONE, .07], [3.75, 4.07, "stucco", CAP, .13], [4.07, 7.2, "stucco", LIGHT]]); facade(h, "x", -HD, -1, X[5], X[7], LIGHT, .0, .95, [(f(5), 1.16), (f(6), 1.16)], y0=7.2, base=0)
    facade(h, "x", -HD, -1, X[7], X[9], TAUPE, .55, 1.55, [(f(i), 1.16) for i in (7, 8)], y0=7.2, base=0); facade(h, "x", -HD, -1, X[9], 21, LIGHT, .0, .95, [(f(9), 1.16)], y0=7.2, base=0); facade(h, "x", -HD, -1, 21, LE + .12, LIGHT, .0, .95)
    facade(h, "x", HD, 1, -LE - .15, X[1], TAUPE, .42, 2.3, [(f(0), 1.16)], spandrel=BACK)
    for i0, i1, col, out, top in ((1, 4, LIGHT, .0, .95), (4, 7, [.54, .49, .415], .45, 1.45), (7, 9, LIGHT, 0, .95)): facade(h, "x", HD, 1, X[i0], X[i1], col, out, top, [(f(i), 1.16) for i in range(i0, i1)], spandrel=BACK)
    facade(h, "x", HD, 1, X[9], LE, TAUPE, .45, 1.45); facade(h, "x", HD, 1, LE, LE + WEDGE + .1, DARK, .15, 2.3)
    facade(h, "z", -LE, -1, -HD - .15, -4.2, DARK, .42, 2.3); facade(h, "z", -LE, -1, -4.2, 4.2, TAUPE, 0, 1.45, [(0, .95)]); facade(h, "z", -LE, -1, 4.2, HD + .15, DARK, .42, 2.3)
    # the lobby's glass box
    fr = {"cap": [.2, .195, .19], "roof": 7.2}; post = [[-.6, .3, "ledgestone", STONE, .05], [.3, 7.95, "stucco", DARK]]; st = [[-.6, 7.95, "ledgestone", STONE]]
    for a, b in ((-.15, 2.0), (19.0, 21.15)): h.skin("x", -20.0, a, b, -1, .35, st, **fr)
    h.skin("x", -20.0, 2.0, 19.0, -1, .0, post, **fr)
    for at, dr in ((0, -1), (21, 1)): h.skin("z", at, -20.15, -17.6, dr, .3, st, **fr); h.skin("z", at, -17.6, -HD, dr, 0, post, **fr)
    gl = lambda *a, **o: h.hole(*a, "glass", **dict({"bay": 1.55, "transom": 3.3}, **o))
    gl("x", -20.0, -1, 2.2, 8.0, .45, 6.6, broken=[1]); gl("x", -20.0, -1, 13.0, 18.8, .45, 6.6, boards=[2]); gl("x", -20.0, -1, 8.4, 12.6, 3.3, 6.6, transom=0)
    h.hole("x", -20.0, -1, 8.4, 10.3, .12, 2.75, "door"); h.hole("x", -20.0, -1, 10.7, 12.6, .12, 2.75, "door"); gl("z", 0, -1, -17.2, -11.0, .45, 6.6); gl("z", 21, 1, -17.2, -11.0, .45, 6.6, broken=[0])
    h.out("h_porte", 10.5, -26.4, 0, w=16.0, d=11.6, y0=4.7, h=.95, posts=[[-6.6, -4.4], [6.6, -4.4], [-6.6, 4.0], [6.6, 4.0]], color=DARK, text="CROWNE PLAZA", ink=[.94, .90, .80], size=.62, word_lit=1, lit=.4)
    for x0, x1 in ((X[1] + .5, X[2] + 1.6), (X[3], X[5] - .3)): h.hole("x", -HD, -1, x0, x1, .75, 3.1, "glass", bay=1.6, transom=2.5)
    for i in (2, 3, 4, 6, 7, 8): h.hole("x", HD, 1, f(i) - .95, f(i) + .95, 1.35, 3.0, "hw_shut", st=h.R.choice(["boards", "bare", "sheer"]), ac=False)
    h.hole("x", HD, 1, -16.75, -15.25, .12, 2.3, "steel"); h.hole("z", -LE, -1, -.75, .75, .12, 2.3, "steel"); h.hole("x", HD, 1, 23.35, 26.85, .12, 2.75, "arch")
    h.out("flat_canopy", -LE - .5, 0, 90, w=2.8); h.out("flat_canopy", -16, HD + .15, 180, w=2.6)
    h.out("wall_word", -11.9 + .4, -HD - .72, 0, y=h.top + .55, text="CROWNE PLAZA", font="oswald", size=1.0, ink=[.94, .90, .80], lit=1, depth=.16); h.out("wall_word", -LE - .17, 0, 90, y=h.top + .45, text="CROWNE PLAZA", font="oswald", size=.95, ink=[.94, .90, .80], lit=0, depth=.16)
    h.out("roof_screen", 6, 2.5, 0, w=13, d=6, up=h.top); h.out("roof_screen", -10, 3.5, 0, w=6, d=5, up=h.top)
    # --- windows of the stairs, the corridor's end, the knee
    for lv in range(1, 5):
        fr0 = h.modules("x", -1, X[0], 10, 0, CW, W, D)[0]; h.windowm(fr0, 1.2, 3.0, D, h.LV[lv] - .9, h.LV[lv] + .9, "hw", st="bare", ac=False); h.hole("z", -LE, -1, -.85, .85, h.LV[lv] + .5, h.LV[lv] + 2.3, "hw", ac=False, st="bare")
        h.hole("x", HD, 1, LE + .5, LE + WEDGE - .5, h.LV[lv] + .25, h.LV[lv] + 2.7, "glass", bay=1.25, transom=h.LV[lv] + 1.0)
    # --- upper floors
    KEY5 = "key_crowne"
    stair(h, h.modules("x", -1, X[0], 1, 0, CW, W, D)[0], D, 5, roof=True, locks={4: KEY5}, junk=(2,))
    opens = {1: {(1, 2): ("den", {"note": ("paper", [.35, .78, 5.75, 270], "A note under a plastic dinosaur", "RULES FOR THE TENT\n1. No zombys.\n2. Grown ups may come in if they are crying.\n3. If the counting people come, we are FOUR, not five. Toby is a coat.\n4. Mum said the bus is nicer than the tent. Mum has not seen the tent.")}),
                 (1, 5): ("room_service", {"note": ("paper", [.34, .78, 6.1, 270], "Room service slip, table 4", "Room 216. 11 club sandwiches, 11 lemonades.\nGuest signs as: the Federal Government.\n\nKitchen note: he eats one bite of each and writes down which one. Do not ask. He tips in clean one-dollar bills, all the same number.")}),
                 (-1, 3): ("tidy", {}), (-1, 1): ("looted", {})},
             2: {(-1, 4): ("chess", {"note": ("paper", [3.86, .58, 5.15, 90], "Score sheet", "Game 1 to 47: draw.\nGame 48: he moved the horse. I said it was my turn. He said it was his. We agreed to sleep on it.\n\nIt has been my turn for a while now.")}),
                 (-1, 7): ("gambler", {"note": ("paper", [2.8, .76, 7.3, 0], "An IOU on hotel paper", "I, D. Hooper, waffle attendant, owe Colin of the Casino ONE (1) vending machine, full.\n\nI do not have a vending machine. I know where 212 of them are. The ballroom, behind the wedding. If anybody asks: they fell off the convention.")}),
                 (1, 3): ("barricaded", {"note": ("wall", [.10, 1.35, 6.6, 270], "Written on the wallpaper", "They knock, and it's their voice, and they say it's checkout.\nIt is not checkout. I paid until Sunday.")}), (1, 6): ("tidy", {"beds": "king"})},
             3: {(-1, 2): ("swans", {"note": ("clipboard", [3.6, 1.215, 7.9, 0], "Marisol's ledger", "4th floor.\n402 green. 403 green. 405 YELLOW, the hospital on 22nd. 406 yellow. 408 white, gone in the night, bed still warm, towels unused. I count towels. They count people. My numbers are the honest ones.\n\nBus 9: forty-one yellow bands. I packed them forty-one sandwiches.\n\nThe little ones I took across the road to the Hampton before the count. 312. Knock like housekeeping.\n\nThe swans are so that somebody was expected.\n- M. Quint", {"flag": "sq_checkout_ledger"})}),
                 (-1, 6): ("clean_shirt", {"note": ("terminal", [.36, .78, 5.6, 270], "Site 3 laptop", "SITE 3, DAY 11. Guests processed: 4,117. Guests remaining: 380. Difference is within tolerance.\n\nDAY 12. Night manager continues to check people out politely. This is not our procedure. It is slower. People seem to prefer it.\n\nDAY 13. Night manager asked where Bus 9 is. Told him: in transit. He wrote it in his own book, in ink. Move him to 5, for observation.")}),
                 (1, 4): ("newlyweds", {"note": ("paper", [.35, .78, 6.0, 270], "A place card, both sides written on", "June and Walt. Ballroom North, five o'clock.\n\nWe did get married. The groundwater man did it, he is a notary. The vending people threw quarters. Best day of my life, and I have had several since it all ended.\n\nIf you find us: we were not sad. We were tired. Close the drapes, would you.")}), (1, 7): ("burned", {})},
             4: {(-1, 3): ("clean_shirt", {}), (-1, 6): ("sickroom", {}), (1, 2): ("packed", {})}}
    suite = {(1, i) for i in (5, 6, 7, 8)}
    for lv in range(1, 5):
        skip = {(-1, 0)} | ({(-1, 5), (-1, 6), (-1, 7), (-1, 8), (-1, 9)} if lv == 1 else set()) | (suite if lv == 4 else set()) | {(1, 9)}
        wing(h, "x", X[0], 10, 0, CW, W, D, lv, {-1: 1, 1: 11}, opens[lv], skip, ends=(-LE, LE))
        # the last bit before the knee: linen in front, the lifts behind, their doors look into the knee
        h.part("x", CW / 2, X[9], LE, [], lv); h.part("z", LE, CW / 2, HD, [], lv); h.part("z", X[10], -HD, -CW / 2, [], lv); h.part("x", -CW / 2, X[10], LE, [[21.0, 1.5, "open", {"y1": 2.3}]], lv); h.part("z", LE, -HD, -CW / 2, [], lv)
        h.room(X[10], -HD, LE, -CW / 2, "h_service", lv); h.put("ice", 21.0, -9.6, 180, lv); h.put("vending", 22.1, -6.6, 90, lv); h.put("vending", 22.1, -5.2, 90, lv, color=[.12, .26, .46]); h.put("hk_cart", 20.2, -6.0, 90, lv, tilt=0); h.put("rack", 19.75, -3.6, 270, lv, w=2.0, fill="linen", full=.6); h.lamp(21, 2.3, -5.5, [.86, 1.0, .92], .9, 5.5, lv); h.loot("ice_%d" % lv, "Linen Shelf", "hotel_linen", 19.9, -8.3, [.6, 1.6, .9], lv)
        h.put("lift", LE + .02, 5.6, 270, lv, n=2, st=[["shut", "ajar"], ["ajar", "shut"], ["shut", "shut"], ["open", "shut"]][lv - 1], floor=str(lv + 1), **({"note": ["USE STAIRS|(they don't)", "STUCK SINCE|DAY 2", "MIND THE|NO LIFT", "5: NO"][lv - 1]}))
        h.put("plate", LE + .02, 2.2, 270, lv, text="FLOOR %d|%s" % (lv + 1, {1: "201 - 251", 2: "301 - 351", 3: "401 - 451", 4: "SUITES"}[lv]), size=.10, w=.8); h.put("hpic", LE + .02, 8.9, 270, lv, print="way_out", w=.55, y=1.55); h.put("lounge", 25.6, 8.6, 200, lv, color=STYLE["chair"]); h.put("lounge", 24.2, 8.9, 160, lv, color=STYLE["chair"]); h.put("plant", 23.1, 9.6, 0, lv); h.lamp(24.6, 2.4, 5.5, [1.0, .82, .56], 1.1, 7.0, lv)
        h.put("exit_sign", -18.0, -CW / 2 + .09, 180, lv)
        if lv == 1: h.wallm((X[5], -CW / 2, 0, False, W), 0, 0, W, 0, [], lv); h.put("shut_door", f(5), -CW / 2 + .09, 180, lv, n="206", color=STYLE["door"])
        for i, (x, k) in enumerate(((-9.0, "zombie_shambler"), (3.0, "zombie_shambler"), (15.0, ["zombie_runner", "zombie_bloater", "zombie_spitter", "zombie_brute"][lv - 1]))): h.spawn("h%d%s" % (lv, "abc"[i]), k, x, 0, 90, lv)
    # the mezzanine over the lobby (2nd floor)
    h.room(X[6], -HD, X[10], -CW / 2, "h_lobby", 1, floor_mat="carpet_swirl", floor=[.8, .78, .74]); h.part("z", X[6], -HD, -CW / 2, [], 1)
    for x in (X[6] + .3, X[8], X[10] - .3): h.put("clad_post", x, -1.35, 0, 1, w=.5, h=2.75, base=0.0, color=[.30, .21, .14], mat="wood")
    h.put("rail_glass", 11.1, -10.12, 0, 1, w=16.6); h.put("sofa_l", 5.4, -3.0, 0, 1, w=2.4, color=[.20, .28, .36]); h.put("low_table", 5.4, -4.5, 0, 1); h.put("sofa_l", 5.4, -6.0, 180, 1, w=2.4, color=[.20, .28, .36]); h.put("high_table", 10.8, -4.6, 0, 1, w=3.2); h.put("table", 15.6, -7.6, 0, 1, rad=.45, n=3); h.put("table", 17.6, -4.2, 0, 1, rad=.45, n=4, down=.5); h.put("mess", 11, -7, 0, 1, rad=2.5, n=26); h.put("sandbags", 8.6, -9.4, 90, 1, w=4.0, rows=4); h.put("ammo", 9.4, -8.6, 20, 1); h.put("bedroll", 11.6, -8.6, 80, 1)
    h.loot("mezz", "Ammo Crate", "raider_ammo", 13.2, -9.3, [.8, .5, .5], 1); h.lamp(5.4, 2.4, -4.5, [1.0, .80, .52], 1.3, 7, 1); h.lamp(13.5, 2.4, -5.5, [1.0, .80, .52], 1.3, 7.5, 1); h.spawn("mezz", "zombie_shambler", 14, -6, 0, 1)
    h.note("mezz", "paper", 10.6, 1.07, -4.5, 0, 1, "A napkin with a drawing of the lobby", "From up here you can hit anybody at the desk. I timed it.\n\nNobody has come to the desk in four months. I still have the shot. I check every morning. It is a very good shot.")
    # --- the ground floor: lobby
    h.d["both"] = [[0, -20, LE, -1, [0, 1]]]; h.room(0, -HD, X[10], 8.0, "h_lobby"); h.room(X[10], -HD, LE, CW / 2, "h_lobby"); h.room(0, -20, 21, -HD, "h_lobby", top=6.9)
    h.part("z", 0, -HD, HD, [[-6.0, 3.6, "arch", {"y1": 2.9}]]); h.part("x", 8.0, 0, X[10], [[5.0, 1.0, "swing", {"way": 1, "color": STYLE["door"]}]]); h.part("z", X[10], CW / 2, HD); h.part("x", CW / 2, X[10], LE); h.part("z", LE, CW / 2, HD)
    h.put("box", 1.35, -HD, 0, 0, w=2.7, d=.3, y0=3.6, y1=6.9, mat="plaster", color=[.60, .56, .48], solid=True); h.put("box", 20.25, -HD, 0, 0, w=1.5, d=.3, y0=3.6, y1=6.9, mat="plaster", color=[.60, .56, .48], solid=True); h.put("box", 11.1, -HD + .05, 0, 0, w=16.8, d=.34, y0=3.55, y1=4.18, mat="wood", color=[.30, .21, .14])
    for x in (2.9, 8.4, 13.9, 19.4): h.put("clad_post", x, -HD + .1, 0, 0, w=.55, h=3.6)
    h.put("ring_lamp", 10.5, -15.2, 0, 0, y=4.6, ceil=6.9); h.put("h_reception", 11.5, 5.0, 0, 0, w=8.0, pods=3, wood=[.34, .23, .15]); h.put("wall_panel", 11.5, 7.9, 0, 0, w=9.0, h=3.4); h.put("hotel_word", 11.5, 7.84, 0, 0, y=2.5, text="CROWNE PLAZA", size=.42, ink=[.85, .74, .48], depth=.05)
    h.put("rug", 10.5, -15.0, 0, 0, w=9.5, d=6.0); h.put("sofa_l", 4.4, -15.6, 90, 0, w=2.6); h.put("sofa_l", 2.9, -13.0, 200, 0, w=2.0, color=[.46, .34, .18]); h.put("low_table", 3.2, -14.6, 0, 0); h.put("lounge", 17.8, -13.4, 60, 0, color=[.46, .38, .24]); h.put("lounge", 18.2, -15.8, 100, 0, color=[.46, .38, .24]); h.put("low_table", 16.8, -14.6, 90, 0); h.put("palm", 1.0, -19.0, 0, 0, h=3.6); h.put("palm", 20.0, -19.0, 0, 0, h=3.4, lean=-.2)
    # what Site 3 left in it: in at the doors, along the rails, past the tables, to the cots or out again; paper all the way
    for x, z, n in ((8.0, -18.2, 3), (12.9, -18.2, 3)): h.put("queue_rail", x, z, 270, 0, n=n)
    for i, z in enumerate((-8.4, -6.6, -4.8)): h.put("queue_rail", 2.2 + (1.2 if i % 2 else 0), z, 0, 0, n=5 - i % 2)
    for z, t in ((-8.0, "NAMES A - K"), (-5.0, "NAMES L - Z"), (-2.0, "FEVER? SAY SO")): h.put("sort_desk", 15.0, z, 90, 0, text=t); h.put("crates_mil", 17.6, z + .3, 90, 0, words=["SITE 3", "BANDS, GREEN", "BANDS, YELLOW", "LISTS"]); h.put("papers", 13.4, z, 0, 0, n=16, rad=.8)
    h.put("cots", 4.4, 1.4, 0, 0, nx=5, nz=1); h.put("cots", 4.4, 4.6, 0, 0, nx=5, nz=1); h.put("curtain_ward", 4.4, -.5, 0, 0, w=7.6); h.put("curtain_ward", 4.4, 3.0, 0, 0, w=7.6, h=1.7); h.put("tank_water", 1.0, -9.4, 0, 0); h.put("crates_mil", 1.1, 7.2, 180, 0, words=["BLANKETS 40", "RATIONS", "PROPERTY OF NOBODY"])
    for x, z, y, op, c in ((9.4, 1.6, 20, False, [.34, .22, .14]), (9.9, 2.3, 70, True, [.20, .26, .34]), (9.2, 3.2, -30, False, [.40, .14, .12]), (12.0, -9.0, 50, True, [.24, .30, .22]), (6.8, -11.9, 10, False, [.30, .24, .2])): h.put("suitcase", x, z, y, 0, open=op, color=c)
    for i, (x, z) in enumerate(((10.5, -17.0), (10.6, -12.6), (9.0, -9.4), (11.6, -7.0), (11.8, -3.4), (11.0, -.4), (12.4, 2.6), (20.6, -1.0))): h.put("papers", x, z, 0, 0, n=14 + 3 * (i % 3), rad=.9)
    h.put("luggage_cart", 18.4, 6.4, 80, 0, full=False); h.put("luggage_cart", 20.6, -8.8, 10, 0); h.put("skeleton", 5.85, 1.5, 0, 0, pose="bed", shirt=[.30, .36, .44], up=.44); h.put("chairs_stack", 18.9, -9.4, 90, 0, n=7)
    h.put("bag_heap", 20.9, -3.6, 0, 0, n=30, rad=1.25, h=1.2); h.put("bag_heap", 9.6, 1.9, 0, 0, n=14, rad=.9, h=.6); h.put("bag_heap", 17.4, -18.6, 0, 0, n=16, rad=1.0, h=.7)
    h.put("hpic", .09, -9.0, 270, 0, print="site_bands", w=.8, y=1.65); h.put("hpic", .09, -3.0, 270, 0, print="site_buses", w=.8, y=1.65); h.put("hpic", .09, -1.6, 270, 0, print="site_rules", w=.8, y=1.65); h.put("hpic", X[10] - .09, 3.4, 90, 0, print="directory", w=.8, y=1.65, framed="wood"); h.put("hpic", X[10] - .09, 4.8, 90, 0, print="missing_bus", w=.42, y=1.5); h.put("hpic", 21.6, CW / 2 - .09, 0, 0, print="vending_expo", w=.62, y=1.6); h.put("bands", 15.0, -2.4, 0, 0, up=.76); h.put("mess", 11, -2, 0, 0, rad=3.4, n=40); h.put("stain", 12.6, -1.4, 0, 0, w=1.8, cell=2); h.put("stain", 6.4, 1.0, 0, 0, w=1.4, cell=13)
    h.put("lift", LE + .02, 5.6, 270, 0, n=2, st=["ajar", "shut"], floor="1", note="BROKEN.|SO IS EVERYTHING"); h.put("plant", 23.2, 9.5, 0, 0); h.put("sign_hang", 25.0, 6.6, 0, 0, y=2.95, ceil=3.6, w=2.6, text="CONFERENCE NORTH")
    for x, y, z, e, rg in ((10.5, 5.2, -15.0, 2.0, 11), (5, 2.9, -4.5, 1.4, 8.5), (15, 2.9, -4.5, 1.4, 8.5), (11.5, 2.9, 3.6, 1.7, 8.5), (24.6, 2.9, 5.5, 1.1, 7)): h.lamp(x, y, z, [1.0, .91, .75], e, rg)
    h.loot("till", "Front Desk Drawer", "bar_register", 9.6, 6.9, [.6, .7, .45]); h.loot("lost", "Lost and Found Box", "place_lost", 17.6, 7.4, [.6, .5, .5]); h.loot("lugg", "Suitcase", "hotel_suitcase", 10.0, -10.6, [.75, .32, .5], 0, 40, kind="bag"); h.loot("site", "Site 3 Crate", "hotel_site3", 18.6, -3.6, [.9, .7, .7], 0, 90, kind="crate")
    h.note("desk", "paper", 11.4, 1.10, 4.9, 0, 0, "On the front desk, in fountain pen", "TO WHOEVER TAKES THE DESK\n\nBreakfast is over. The pool is closed. The fifth floor is not available, whatever they tell you.\n\nIf you need a bed, take one. If you need an answer: Marisol, housekeeping, wrote down everything I was told not to. Her cart is on the fourth floor. She folds when she is frightened.\n\nPlease ring the bell when you leave. I like to know.\n\nA. Tilley, Night Manager (31 years)", flag="sq_checkout_start", requires=["!boss_night_manager_dead"], before="The ink has run. \"...ring the bell when you leave. I like to know.\"")
    h.note("bell", "none", 13.2, 1.15, 4.85, 0, 0, "Check him out", "TILLEY, AMBROSE. Room: all of them. Nights: 31 years and then some.\nBalance: paid.\n\nYou ring the bell. Somewhere upstairs, for the first time in years, nothing moves.", flag="sq_checkout_done", requires=["boss_night_manager_dead", "sq_checkout_start"], before="A brass bell. You ring it. Five floors up, something heavy puts down its pen.")
    h.note("queue", "clipboard", 15.0, .76, -7.7, 270, 0, "Intake sheet, letters A to K", "Name. Age. Any fever? Any relatives we should not mention?\n\nAlvarez, Beth, 34. GREEN.\nBauer, Hank, 61. YELLOW. Says it is hay fever. It is always hay fever.\nBooker, Toby, 5. (not here. his sister says he is a coat)\nBrandt, twins. One GREEN, one YELLOW. They have swapped. We think.")
    # office behind the desk
    h.room(0, 8.0, X[10], HD, "office"); h.put("manager", 9.0, 9.9, 0, 0); h.put("file_row", 13.5, 9.95, 0, 0, n=4); h.put("bunk", 17.6, 9.4, 90, 0); h.put("tv", 1.0, 8.2, 180, 0); h.lamp(8, 2.6, 9.1, [1.0, .86, .62], 1.1, 6); h.lamp(16, 2.6, 9.1, [1.0, .86, .62], .8, 5); h.loot("safe", "Office Safe", "place_safe", 1.2, 9.6, [.7, .9, .6]); h.loot("keys", "Key Cabinet", "place_motel", 11.6, 9.9, [.8, 1.6, .3])
    h.note("office", "paper", 9.0, .78, 9.6, 0, 0, "Carbon copy of a cheque", "Pay to: Crowne Plaza Kearney\nThe sum of: all of it\nFor: 172 rooms, 1 ballroom, 1 water park, until further notice\nSigned: an eagle\n\nPencilled below: Bank says the account number is a phone number. I rang it. It said thank you.")
    # bar and grill, kitchen, toilets
    h.room(X[1], -HD, 0, 2.0, "diner"); h.part("x", 2.0, X[1], 0, [[-14.0, 1.5, "swing", {"way": 1, "window": True}], [-5.2, 2.6, "hatch", {"y0": 1.0, "y1": 2.0}]]); h.part("z", X[1], -HD, 2.0, [[0, 1.5, "open"]])
    h.put("bar_front", -7.6, -1.0, 0, 0, w=5.6); h.put("bar_back", -8.6, 1.9, 0, 0, w=3.6); h.put("host", -1.2, -8.3, 270, 0); h.put("pendant", -7.6, -1.2, 0, 0, n=4, gap=1.4, y=2.1, ceil=3.6)
    for i, (x, z) in enumerate(((-16.6, -8.8), (-13.6, -8.9), (-10.4, -8.9), (-7.0, -8.8), (-3.6, -8.8))): h.put("diner_booth", x, z, 0, 0, color=[.30, .10, .08], wood=[.26, .18, .12])
    for i, (x, z) in enumerate(((-15.6, -5.0), (-12.2, -5.2), (-6.4, -5.2), (-15.8, -2.0))): h.put("table", x, z, 0, 0, w=1.2, d=.8, n=4, color=[.30, .12, .09], top=[.36, .24, .15], down=.25)
    h.put("drum", -2.6, -3.0, 0, 0, lit=True); h.put("bedroll", -1.4, -4.4, 80, 0); h.put("bedroll", -3.9, -2.6, 20, 0); h.put("mattress", -1.6, .6, 0, 0); h.put("crates_mil", -3.6, 1.3, 180, 0, at=[[0, 0, 0], [.1, .62, 0]], words=["RATIONS", "SITE 3"]); h.put("bottles_on", -2.4, -1.4, 0, 0, n=16, rad=.7); h.put("water_jugs", -.7, -1.8, 90, 0, n=6)
    h.put("wall_word", -9.0, 1.88, 0, 0, y=3.05, text="GRILL & SPIRITS", font="oswald", size=.42, ink=[1.0, .55, .22], lit=1, depth=.05); h.put("mess", -9, -5, 0, 0, rad=3.4, n=36); h.put("stain", -10.8, -3.4, 0, 0, w=1.6, cell=2); h.put("skeleton", -6.4, -5.95, 180, 0, pose="chair", shirt=[.44, .16, .12]); h.put("skeleton", -7.0, -1.75, 0, 0, pose="sit", shirt=[.20, .22, .26])
    for x, z in ((-15, -6), (-9, -6.4), (-3.4, -5), (-7.6, -.6)): h.lamp(x, 2.8, z, [1.0, .70, .40], 1.4, 7)
    h.loot("bar", "Liquor Cabinet", "bar_shelf", -11.6, 1.6, [1.0, 1.1, .5]); h.loot("regb", "Bar Register", "bar_register", -5.0, -.95, [.4, .3, .38], 0, 180, y=1.1)
    h.note("bar", "paper", -8.6, 1.10, -1.15, 0, 0, "Tab, never closed", "Vending Expo, party of 30.\n40 beers. 12 whiskeys. 1 lemonade.\nDay 2: 60 beers.\nDay 3: they paid in quarters. It took four hours. Nobody had anywhere to be.\nDay 4: men in clean shirts bought the bar. All of it. They poured it out. Into labelled jars.")
    h.room(X[1], 2.0, 0, HD, "kitchen"); h.put("hood", -11.6, 9.6, 0, 0, w=5.0); h.put("fryer", -13.4, 9.6, 0, 0); h.put("griddle", -11.4, 9.6, 0, 0); h.put("oven", -9.4, 9.6, 0, 0); h.put("prep", -11.4, 6.2, 0, 0, w=3.4); h.put("prep", -6.0, 6.2, 0, 0, w=2.4); h.put("pass", -5.2, 2.5, 180, 0, w=2.6); h.put("rack", -.5, 8.0, 90, 0, w=2.4, fill="cans", full=.4); h.put("ice", -.7, 4.6, 90, 0); h.put("mop", -17.6, 9.6, 0, 0); h.put("skeleton", -8.8, 4.4, 70, 0, pose="floor", shirt=[.68, .66, .60], hat="chef"); h.put("stain", -8.7, 4.6, 0, 0, w=1.5, cell=2); h.put("mess", -8, 5, 0, 0, rad=2.5, n=18); h.lamp(-13, 2.8, 6, [.92, 1.0, .92], 1.4, 8); h.lamp(-5, 2.8, 6, [.92, 1.0, .92], 1.2, 7.5)
    h.loot("fridge", "Kitchen Fridge", "place_kitchen", -3.4, 9.7, [1.0, 1.9, .8]); h.loot("dry", "Pantry Shelf", "place_kitchen", -17.7, 5.0, [.6, 1.8, 1.4]); h.spawn("cook", "zombie_bloater", -10.0, 7.8)
    h.note("kitchen", "paper", -10.4, .94, 6.2, 0, 0, "Kitchen order book, last page", "4,117 lunches in 13 days. On a grill built for ninety.\n\nRenata says if one more clean shirt asks what is IN the soup she will tell him. It is the vending machines. We are down to Row C.\n\nHave noticed they never eat it themselves. They only weigh it.")
    h.room(-LE, -CW / 2, X[1], CW / 2, "h_service")
    h.part("x", CW / 2, -LE, X[1], [[-20.4, 1.0, "swing", {"way": 1, "color": STYLE["door"]}]]); h.room(-LE, CW / 2, X[1], HD, "toilet"); h.part("z", X[1], 2.0, HD); h.put("stalls", -20.4, 9.9, 0, 0, n=3); h.put("sinks", -22.2, 4.0, 270, 0, n=2); h.put("mirror", -22.34, 4.0, 270, 0, w=1.6, h=.8, y=1.5, broken=True); h.lamp(-20.4, 2.6, 5, [.9, 1.0, .92], .9, 6); h.lamp(-20.4, 2.6, 0, [1.0, .86, .6], .8, 5); h.put("exit_sign", -LE + .16, 0, 270, 0)
    # --- the suite on the top floor and who lives in it
    a, b = X[5], X[9]; m = 8.4; lv = 4
    h.part("x", CW / 2, a, b, [[2.7, 1.5, "swing", {"way": 1, "color": STYLE["door"]}]], lv); h.part("z", a, CW / 2, HD, [], lv); h.part("z", b, CW / 2, HD, [], lv); h.part("z", m, CW / 2, HD, [[3.4, 1.5, "swing", {"way": 1, "color": STYLE["door"]}]], lv); h.room(a, CW / 2, m, HD, "h_lobby", lv, floor_mat="carpet_swirl", floor=[.8, .78, .74]); h.room(m, CW / 2, b, HD, "h_room", lv)
    for i in (5, 6, 7, 8): h.hole("x", HD, 1, f(i) - .95, f(i) + .95, h.LV[lv] + .24, h.LV[lv] + 2.34, "hw", st="half" if i % 2 else "bare"); h.put("hdrapes", f(i), HD - .15, 0, lv, w=1.9, cur=STYLE["cur"], shut=.3)
    h.put("h_reception", 4.0, 7.0, 0, lv, w=4.4, wood=[.34, .23, .15])
    h.put("table", 3.2, 3.6, 0, lv, w=5.2, d=1.0, n=10, chair="bent", top=[.36, .24, .15], down=0.0)
    for i, x in enumerate((1.05, 2.05, 3.05, 4.05, 5.35)): h.put("skeleton", x, 4.33 if i % 2 else 2.88, 0 if i % 2 else 180, lv, pose="chair", shirt=[[.40, .18, .14], [.20, .28, .38], [.60, .56, .48], [.24, .32, .22], [.44, .36, .20]][i])
    h.put("candles", 3.2, 3.6, 0, lv, n=9, rad=.4, up=.745, lit=.7); h.put("luggage_cart", -.6, 8.6, 0, lv); h.put("luggage_cart", 7.4, 8.9, 0, lv); h.put("suitcase", 6.2, 8.9, 20, lv, open=False); h.put("suitcase", 6.8, 7.9, 60, lv, open=False, color=[.2, .26, .34]); h.put("hbed", 13.9, 5.6, 90, lv, w=1.93, state="made", cloth=[.36, .10, .09], wood=STYLE["wood"], panel=3.4); h.put("nightstand", 14.9, 4.3, 90, lv, wood=STYLE["wood"], lit=True); h.put("hcase", 8.6, 7.4, 270, lv, w=3.2, wood=STYLE["wood"], tv="on", cloth=[.36, .10, .09]); h.put("wardrobe", 11.9, 1.3, 180, lv); h.put("tally", b - .1, 8.4, 90, lv, n=110, y=1.9, row=5); h.put("hpic", -1.4, 6.0, 270, lv, print="art_bison", w=1.3, y=1.7, framed="wood")
    h.lamp(3.2, 2.4, 4.0, [1.0, .74, .42], 1.6, 8, lv); h.lamp(4, 2.4, 8.4, [1.0, .74, .42], 1.0, 6, lv); h.lamp(12.4, 2.4, 6, [1.0, .74, .42], 1.3, 7.5, lv); h.spawn("tilley", "night_manager", 6.6, 6.0, 0, lv); h.loot("nm_safe", "The Night Manager's Safe", "hotel_night_manager", 14.6, 9.4, [.8, 1.0, .7], lv, 0, kind="safe"); h.loot("nm_case", "Guest Luggage", "hotel_suitcase", 9.6, 9.5, [.8, .4, .5], lv, 0, kind="bag")
    h.note("register", "paper", 4.2, 1.10, 6.9, 0, lv, "The night register", "Checked in: 4,117.\nChecked out, properly, with a receipt: 1,803.\nTaken by bus, no receipt: 2,273.\nBus 9: forty-one. I have their room keys. I will not close the page.\n\nThey have put me on the fifth floor so I stop asking. They do not understand nights. You do not stop. You make the rounds.\n\nSome of the guests have come back. They do not remember their room numbers. I do.")
    a, b, e = 22.9, 27.3, 31.4; h.outer("z", a, HD, e, -1, y1=4.0); h.outer("z", b, HD, e, 1, y1=4.0); h.slab(0, a, HD, b, e); h.roof(a, HD, b, e, 3.7); h.room(a, HD, b, e, "h_hall", 0, top=2.9)
    for at, dr in ((a, -1), (b, 1)): h.skin("z", at, HD, e, dr, 0, [[-.6, .5, "ledgestone", STONE, .05], [.5, 4.0, "stucco", DARK]], roof=3.7); h.hole("z", at, dr, HD + 1.0, 28.6, .6, 2.8, "glass", bay=1.5, transom=0, broken=[4] if dr > 0 else [9])
    h.lamp(25.1, 2.5, 16, [1.0, .90, .72], 1.0, 8); h.lamp(25.1, 2.5, 25, [1.0, .90, .72], .9, 8); h.put("mess", 25.1, 20, 0, 0, rad=1.6, n=16); h.put("suitcase", 26.4, 23.4, 30, 0, open=True); h.put("papers", 25.0, 14.0, 0, 0, n=14)
    h.d["box"] = [-LE, -20.2, LE + WEDGE, e]
    grounds(h)
    return h


def grounds(h):
    """In front of the entrance: drive, kerbs, what the camp left."""
    h.d["map_size"] = "major"; h.d["roads"] = [1241022570, 1241022571, 1241022572, 1241022573]  # the drop-off loop: paved with the canopy
    h.out("walk", 0, 0, 0, rects=[[-1.0, -32.6, 21.6, -20.15]], y=.10); h.out("walk", 0, 0, 0, rects=[[-24.4, -12.2, -1.0, -10.2]], y=.10)
    h.out("green_bed", -4.6, -13.2, 0, w=6.0, d=1.6); h.out("green_bed", -13.0, -13.2, 0, w=8.0, d=1.6); h.out("green_bed", 23.4, -26.0, 90, w=10.0, d=1.6); h.out("green_bed", -2.4, -27.0, 90, w=10.0, d=1.6); h.out("bin", 7.0, -21.0, 0); h.out("bench", 3.6, -21.2, 180); h.out("luggage_cart", 15.4, -21.6, 30, full=False); h.out("sandbags", 20.6, -30.0, 0, w=3.0, rows=5); h.out("sandbags", .6, -30.0, 0, w=3.0, rows=5)
    h.out("queue_rail", 6.6, -22.6, 90, n=3); h.out("queue_rail", 14.2, -22.6, 90, n=3); h.out("flood_light", 19.4, -23.4, 200); h.out("painted", 20.0, -20.55, 0, y=1.9, text="SITE 3", size=.7, ink=[.62, .16, .08]); h.out("mark", 1.0, -20.62, 0, y=1.7, w=1.4, h=1.4, cell=12); h.out("runs", -20.4, -10.8, 0, list=[[0, 14.2, 3.2, 3.6, 1], [.4, 10.6, 2.4, 2.8, 1]])
    h.out("rope_sheets", -7.8, -10.82, 0, y=9.0, len=5.4); h.lamp(10.5, 4.1, -26.4, [1.0, .82, .56], 1.8, 13, out=True)


def places():
    import sys
    from hotels import crowne_more as M
    C = sys.modules[__name__]; hs = [east(), M.west(C), M.park(C), M.conference(C)]; return {h.key: h for h in hs + M.grounds(C, hs)}
