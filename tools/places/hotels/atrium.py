"""the Holiday Inn by 2nd Avenue: two storeys of rooms round a covered court with the pool, the bar and the putting green in it. The raiders who live there call themselves the Deep End."""
from hotel_slab import *

W, D, CWA = 4.2, 9.2, 26.4            # room width and depth; the court between the two rows of doors, galleries included
GAL = 2.2


def holiday():
    n = 20; L = n * W / 2; HD = CWA / 2 + D; G = CWA / 2 - GAL; R9 = 9.9       # 84 x 44.8 m
    S = base = dict(look="h_room", cloth=[.16, .36, .24], pad=[.46, .40, .30], wood=[.42, .28, .17], cur=[.22, .38, .28], chair=[.50, .36, .18], door=[.18, .32, .24], dark=[.16, .28, .21], art=["art_field", "art_cranes", "art_shapes_3", "art_bison"], shower=[.52, .58, .48], panel=[.42, .28, .17], carpet="carpet_lattice", ink=[.94, .90, .76])
    BRK, TAN, GRN, CR = [.64, .44, .33], [.62, .55, .43], [.16, .30, .22], [.70, .66, .55]
    h = Hotel("holiday_inn", "Holiday Inn", 81, 2, (1385.0, 1144.5), 0.0, 2 * L, 2 * HD, ways=[139959425], radius=72, frame=[.26, .20, .15], coping=GRN,
              window=dict(frame=[.26, .20, .15], reveal=[.50, .36, .28], sill=[.56, .52, .44], cur=S["cur"], mull=[.5], grille=[.40, .34, .27]), tints={"h_room.floor_mat": "carpet_lattice", "h_room.floor": [.60, .86, .66], "h_room": [[.72, .64, .48]], "h_hall.floor_mat": "carpet_lattice", "h_hall.floor": [.60, .86, .66]}); h.S = S; h.d["room_h"] = [3.0, 2.75]
    # shell: two rows of rooms with flat roofs, the court's roof over them with a band of windows
    h.outer("x", -HD, -L, L, -1); h.outer("x", HD, -L, L, 1)
    for at, dr in ((-L, -1), (L, 1)): h.outer("z", at, -HD, HD, dr); h.outer("z", at, -G, G, dr, 7.52, R9 + .5)
    for z, dr in ((-G, -1), (G, 1)): h.outer("x", z, -L, L, dr, 7.6, R9 + .5); h.skin("x", z, -L - .1, L + .1, dr, 0, [[7.5, R9 + .5, "stucco", TAN]], roof=R9)
    h.slab(0, -L, -HD, L, HD); h.slab(1, -L, -HD, L, -G); h.slab(1, -L, G, L, HD); h.slab(1, L - 2.6, -G, L, G); h.slab(1, -L, -G, -L + 2.6, G); h.roof(-L, -HD, L, -G); h.roof(-L, G, L, HD); h.roof(-L, -G, L, G, R9)
    A = dict(col=TAN, two=BRK, two_mat="stucco", mat="brick", out=0, top=.5, base=0, bay=None); B = dict(col=BRK, mat="brick", out=.45, top=.9, base=0, bay=None); T = dict(col=BRK, mat="brick", out=.9, top=3.2, base=0)
    for at, dr, pat in ((-HD, -1, [(3, A), (2, B), (3, A), (4, T), (3, A), (2, B), (3, A)]), (HD, 1, [(2, B), (4, A), (3, B), (4, A), (3, B), (4, A)])):
        i = 0; a = -L - .15
        for k, (m, P) in enumerate(pat): i += m; b = L + .15 if k == len(pat) - 1 else -L + i * W; strip(h, "x", at, dr, a, b, P); a = b
    for at, dr in ((-L, -1), (L, 1)):
        for a, b in ((-HD - .15, -G), (G, HD + .15)): strip(h, "z", at, dr, a, b, B)
        h.skin("z", at, -G, G, dr, 0, [[-.6, 7.6, "brick", BRK], [7.6, R9 + .5, "stucco", TAN]], roof=R9)
        h.hole("z", at, dr, -7.5, 7.5, 7.9, 9.7, "dark", bay=1.5); h.hole("z", at, dr, -.8, .8, .12, 2.4, "steel"); h.hole("z", at, dr, -8.6, -2.6, .5, 3.1, "glass", bay=1.5, transom=0, **({"broken": [2]} if dr > 0 else {"boards": [0, 1, 3]})); h.hole("z", at, dr, 2.6, 8.6, .5, 3.1, "glass", bay=1.5, transom=0)
    for z, dr in ((-G, -1), (G, 1)):
        for i in range(10): h.hole("x", z, dr, -L + 1.2 + i * 8.4, -L + 7.2 + i * 8.4, 8.2, 9.7, "dark", bay=1.5)
    M = lambda s, i, lv=0: h.modules("x", s, -L, n, 0, CWA, W, D)[i]; g = lambda s, a, b: frame(h, s, a, b, -L, W, CWA)
    stair(h, M(-1, 0), D, 2); stair(h, M(1, n - 1), D, 2, junk=(0,))
    x, z = lobby(h, g(-1, 8, 12), D, S, "HOLIDAY INN", ("desk", "Notice to all guests", "YOU ARE NOW ENTERING THE DEEP END.\n\nCheck-in: your boots.\nCheck-out: ha.\nTowels: 2 caps. Clean towels: do not be silly.\n\nNo running. We mean it. He does not like running."), floor="stone_floor"); entrance(h, x, z, S, "HOLIDAY INN", w=14.0, d=9.0, stone_mat="brick", stone=BRK, soffit=[.44, .32, .2])
    breakfast(h, g(-1, 12, 16), D, S, ("bar", "Menu of the Deep End", "RAT (small)\nRAT (ambitious)\nWHAT THE POOL GAVE US\nVENDING (Row A, since the Crowne)\n\nThe cook was at the Brix once. The cook does not want to talk about it."), spawn="raider_gunner"); office(h, g(-1, 5, 7), D, S, ("safe", "Ledger, bad handwriting", "Toll on 2nd Avenue: 14 caps, a hubcap, a trombone.\nColin's man paid in chips. Told him we only take real money. He laughed so hard he left his hat.\nCopperhead wants a cut. Told him the Deep End cuts by itself.")); laundry(h, g(1, 3, 4), D, S); meeting(h, g(1, 14, 17), D, S)
    used = {(-1, 0), (1, n - 1)} | {(-1, i) for i in (5, 6, 8, 9, 10, 11, 12, 13, 14, 15)} | {(1, i) for i in (3, 14, 15, 16)}
    wing(h, "x", -L, n, 0, CWA, W, D, 0, {-1: 1, 1: 21}, {(-1, 3): ("hoard", {}), (1, 1): ("looted", {}), (1, 6): ("gambler", {"note": ("paper", [2.8, .76, 7.3, 0], "Card game, running score", "Mags owes Pike a boot.\nPike owes Mags the other boot.\nThe Deep End owes nobody. We tried once. We found the dealer in the filter.")}), (1, 9): ("flooded", {}), (1, 11): ("lived_in", {}), (-1, 17): ("sniper", {})}, used, hall=None)
    wing(h, "x", -L, n, 0, CWA, W, D, 1, {-1: 1, 1: 21}, {(-1, 2): ("tidy", {}), (-1, 6): ("still", {}), (-1, 9): ("sniper", {"note": ("wall", [.1, 1.4, 6.4, 270], "Over the bed", "TOLL HOURS: always.\nIf it is a white truck, let it through. If it is a white truck and it stops, be somewhere else.\n\nPike did not listen. Pike has a clean shirt now. Pike does not know us.")}), (-1, 14): ("bride", {}), (1, 2): ("nest", {"busted": True}), (1, 5): ("listener", {}), (1, 10): ("chess", {}), (1, 15): ("barricaded", {"note": ("wall", [.10, 1.35, 6.6, 270], "Scratched, small", "I came for the pool. I had a reservation.\nThey put me on towels.\n\nIf you are from the Crowne: tell Mr Tilley I will be late checking out.")})}, {(-1, 0), (1, n - 1)}, hall=None)
    # the court: ceiling, galleries with rails, two open flights, the pool and what grew round it
    h.room(-L, -CWA / 2, L, CWA / 2, "h_pool", 0, top=9.4, open=True, floor_mat="stone_floor", floor=[.7, .62, .5]); h.put("court_roof", 0, 0, 0, 0, w=2 * L, d=2 * G, y=R9 - .35)
    for s in (-1, 1):
        h.room(-L, s * G, L, s * CWA / 2, "h_hall", 1, top=2.75, lid=False); h.put("rail_glass", 0, s * (G + .06), 0 if s < 0 else 180, 1, w=2 * L - 5.4); h.put("box", 0, s * (G + .02), 0, 0, w=2 * L - 5.2, d=.22, y0=3.75, y1=4.24, mat="wood", color=[.34, .23, .14]); h.room(-L, s * G, L, s * CWA / 2, "h_hall", 0, top=3.6, lid=False, no_floor=True)
        for i in range(9): h.put("clad_post", -L + 9.4 + 8.4 * i - 1.0, s * G, 0, 0, w=.42, h=3.7, base=.9)
        for i in range(5): h.lamp(-34 + 17 * i, 2.3, s * (G + 1.1), [1.0, .86, .62], 1.5, 8.5, 1)
    for s in (-1, 1): h.put("rail_glass", s * (L - 2.6), 0, 90, 1, w=2 * G); h.room(s * (L - 2.6), -G, s * L, G, "h_hall", 1, top=2.75, open=True)
    h.d["both"] = [[-L, -CWA / 2, L, CWA / 2, [0, 1]]]
    h.put("basin", 0, 0, 0, 0, rect=[-7.5, -4.6, 9.0, 4.6], wide=.5); h.put("pool_step", 1.0, -5.1, 0, 0, w=2.6); h.put("pool_step", 1.0, 5.1, 180, 0, w=2.6); h.put("hot_tub", 14.6, 0, 0, 0, rad=1.5); h.put("hpic", 7.1, -G - .3, 0, 0, print="pit_boss", w=.6, y=1.6)
    for x, z, y in ((-14.5, -7.0, 180), (-18.5, -7.0, 180), (-14.5, 7.6, 0), (18.6, 7.6, 0), (22.6, 7.6, 0)): h.put("cabana", x, z, y, 0, color=[[.20, .40, .52], [.62, .20, .12]][int(abs(x)) % 2])
    for x, z, y in ((-14.5, -8.0, 90), (-18.5, -8.0, 90), (18.6, 6.6, 90)): h.put("mattress", x, z, y, 0)
    for x, z in ((-16.5, -3.6), (18.0, 3.0), (-28, 4)): h.put("drum", x, z, 0, 0, lit=True)
    for x, z, w_, y in ((-22.4, -2.5, 5.0, 0), (24.4, -4.0, 6.0, 0)): h.put("scrap_wall", x, z, y, 0, w=w_)
    for x, z in ((-10.6, 7.4), (11.8, 8.4), (-9.8, -7.4), (12.4, -7.6), (30, 0), (-31, -6)): h.put("palm", x, z, h.R.randint(0, 359), 0, h=round(h.R.uniform(3.4, 5.2), 1), lean=round(h.R.uniform(-.3, .3), 2))
    h.put("bar_front", 30.5, 5.4, 0, 0, w=5.4, face=[.7, .55, .36], mat="plank"); h.put("bar_back", 30.5, 8.6, 0, 0, w=5.0); h.put("wall_word", 30.5, 8.9, 0, 0, y=3.0, text="THE DEEP END", font="righteous", size=.6, ink=[.4, .85, 1.0], lit=1, depth=.05); h.put("golf_green", -30.5, 0, 0, 0); h.put("tv_shrine", 38.6, -8.0, 90, 0); h.put("sandbags", 4.0, -8.6, 90, 0, w=4.0, rows=4); h.put("vending", -12.0, -10.4, 180, 0, color=[.50, .10, .08]); h.put("vending", -13.2, -10.4, 180, 0, color=[.12, .26, .46]); h.put("skeleton", 14.6, -.9, 0, 0, pose="sit", shirt=[.18, .32, .24], up=.2)
    for x, z, k in ((-4, -2, "duck"), (3, 1, "ring"), (6, -2.4, "mat"), (-2, 2.6, "ring")): h.put("float", x, z, h.R.randint(0, 359), 0, up=.35, kind=k)
    for i, (x, z) in enumerate(((-4, -7.2), (-1.8, -7.3), (4, 7.4), (6.2, 7.3), (8.0, -7.2))): h.put("lounger", x, z, 180 if z < 0 else 0, 0, down=i == 3)
    for x, z, r_ in ((-16, -6, 2.0), (20, 5, 2.4), (30, 2, 2.0), (0, 8.6, 2.6), (-30, -7, 2)): h.put("mess", x, z, 0, 0, rad=r_, n=26)
    for x in (-32, -16, 0, 16, 32): h.lamp(x, 7.4, 0, [.96, .96, .84], 2.9, 16)
    for i, (x, z, k) in enumerate(((-16, -4.4, "raider_gunner"), (18.0, 4.6, "raider_gunner"), (30.5, 3.0, "raider_gunner"), (-29, -4, "raider_gunner"), (11.0, -5.4, "raider_brute"))): h.spawn("d%d" % i, k, x, z, h.R.randint(0, 359))
    for i, (x, z, k) in enumerate(((-20, -G - 1.0, "raider_gunner"), (8, G + 1.0, "raider_gunner"), (28, -G - 1.0, "raider_gunner"))): h.spawn("g%d" % i, k, x, z, 0, 1)
    h.loot("gang", "The Deep End's Strongbox", "raider_stash", 33.8, 7.4, [.8, .7, .6], kind="safe"); h.loot("ammo", "Footlocker", "raider_ammo", -20.0, -9.4, [.9, .5, .5]); h.loot("bar", "Bar Cabinet", "bar_shelf", 27.0, 8.4, [1.0, 1.1, .5]); h.loot("cab", "Beach Bag", "hotel_suitcase", -15.6, 6.4, [.7, .4, .4], kind="bag")
    h.note("rules", "wall", 8.4, 1.6, -G + .27, 180, 0, "Pool rules, amended", "NO RUNNING.\nNO DIVING.\nNO GLASS. (all glass now)\nLIFEGUARD ON DUTY. He came up out of the drain in year two. We were not using the drain. He looks after us.\n\nFeeding: sunset.")
    h.note("mags", "paper", 30.2, 1.10, 5.1, 0, 0, "Bar tab, Mags", "Things I have seen from this stool:\n1. The Crowne with every light on, at 3:12, no power in the county.\n2. A bus going south with a goat painted on it, full of kids singing.\n3. The same bus, empty, every night since, same time, no sound.\n\nNumber 3 is why I drink. Number 2 is why I stop at four.")
    h.out("wall_word", 0, -HD - 1.1, 0, y=8.6, text="HOLIDAY INN", font="oswald", size=1.5, ink=[.94, .90, .76], lit=1, depth=.18); h.out("painted", 21, -HD - .1, 0, y=1.8, text="TOLL ROAD", size=.8, ink=[.66, .16, .08]); h.out("painted", -30, -HD - .1, 0, y=1.8, text="THE DEEP END", size=.7, ink=[.12, .34, .50])
    for x in (-30, -16, 18, 32): h.out("green_bed", x, -HD - 1.4, 0, w=9.0, d=1.5)
    h.out("sandbags", -10.6, -HD - 8.6, 0, w=3.5, rows=5); h.out("scrap_wall", 11.6, -HD - 9.6, 0, w=5.0); h.out("drum", 9.4, -HD - 8.4, 0, lit=True); h.out("hvac", -20, -17, 0, up=7.52, size=[3, 1.5, 2]); h.out("hvac", 24, 17, 90, up=7.52, size=[3, 1.5, 2])
    for q in h.d["spawns"]: pass
    h.spawn("out1", "raider_gunner", -8.0, -HD - 6.6, 0); h.spawn("out2", "raider_gunner", 8.4, -HD - 6.4, 0)
    return h


def closed_wing(key, name, seed, floors, at, rot, n, S, front, back, ends, hip=None, D=9.0, sill=None, **kw):
    """A wing nobody can enter: the outside whole, every window with its story, doors shut."""
    CW = 2.0; HD = CW / 2 + D; L = n * W / 2; h = Hotel(key, name, seed, floors, at, rot, 2 * L, 2 * HD, closed=True, **kw); h.S = S; slab_shell(h, L, HD, n, W, -L, front, back, ends); h.d["slabs"] = h.d["slabs"][:1]
    for lv in range(floors):
        for s in (-1, 1):
            for i, o in enumerate(h.modules("x", s, -L, n, 0, CW, W, D)):
                if (lv, s, i) in kw.get("gaps", ()): continue
                h.shut_window(o, D, lv)
        for at_, dr in ((-L, -1), (L, 1)):
            if lv: h.hole("z", at_, dr, -.8, .8, h.LV[lv] + .5, h.LV[lv] + 2.3, "hw_shut", ac=False, st="bare")
            else: h.hole("z", at_, dr, -.8, .8, .12, 2.3, "steel", shut=True)
    # solid all through: nobody falls into it
    h.d["blocks"] = [[-L, -HD, L, HD, h.top]]; return h, L, HD


def places():
    h = holiday(); S = h.S; BRK, TAN = [.64, .44, .33], [.62, .55, .43]; W_ = h.d["window"]; A = dict(col=TAN, two=BRK, two_mat="stucco", mat="brick", out=0, top=.5, base=0, bay=None); B = dict(col=BRK, mat="brick", out=.4, top=.9, base=0, bay=None)
    kw = dict(ways=[], silent=True, frame=h.d["frame"], coping=h.d["coping"], window=W_, radius=40)
    s, L, HD = closed_wing("holiday_south", "Holiday Inn", 82, 2, (1380.5, 1206.0), 0.0, 23, S, [(3, B), (6, A), (3, B), (6, A), (5, B)], [(5, A), (4, B), (6, A), (4, B), (4, A)], (B, B), **kw); s.out("hvac", 10, 0, 0, up=s.top, size=[3, 1.5, 2]); s.out("painted", -30, -HD - .1, 0, y=1.7, text="NOT IN USE. WE CHECKED.", size=.5, ink=[.12, .12, .13])
    w, L, HD = closed_wing("holiday_west", "Holiday Inn", 83, 2, (1316.5, 1165.8), 0.0, 12, S, [(4, A), (4, B), (4, A)], [(4, B), (4, A), (4, B)], (A, B), D=13.0, **kw); w.out("wall_word", 0, -HD - .5, 0, y=6.9, text="CONVENTION HALL", font="oswald", size=.7, ink=[.94, .90, .76], lit=-1, depth=.12); w.out("painted", 12, -HD - .1, 0, y=1.7, text="PIKE 4 EVER", size=.6, ink=[.62, .16, .08])
    return {q.key: q for q in (h, s, w)}
