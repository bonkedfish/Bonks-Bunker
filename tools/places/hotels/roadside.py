"""the smaller hotels between the campus and 2nd Avenue, the convention centre south of Talmadge Street, and the ones further off that are only a front: La Quinta (the vending fair's
overflow), Comfort Inn (yellow bands waiting for the hospital), AmericInn (hunters), Quality Inn (an inspector), Convention Center (intake)."""
from hotel_slab import *
from hotels.atrium import closed_wing

CW, W = 2.2, 4.2


def style(**k): return dict(dict(look="h_room", wood=[.36, .25, .16], cur=[.40, .34, .28], art=["art_river", "art_field", "art_mill"], shower=[.60, .58, .50], dark=[.28, .24, .20], ink=[.94, .90, .80], panel=[.42, .29, .18]), **k)


def begin(key, name, seed, floors, at, rot, n, D, S, front, back, ends, window, hip=None, **kw):
    HD = CW / 2 + D; L = n * W / 2; h = Hotel(key, name, seed, floors, at, rot, 2 * L, 2 * HD, window=window, **kw); h.S = S; h.d["room_h"][0] = 3.0
    slab_shell(h, L, HD, n, W, -L, front, back, ends); end_windows(h, L, HD); M = lambda side, i: h.modules("x", side, -L, n, 0, CW, W, D)[i]; stair(h, M(-1, 0), D, floors); stair(h, M(1, n - 1), D, floors, junk=(0,)); return h, L, HD, M, (lambda s, a, b: frame(h, s, a, b, -L, W, CW))


def upper(h, L, n, D, opens, kinds, skip=(), base=(1, 21)):
    for lv in range(1, h.n): storey(h, lv, L, n, CW, W, D, opens.get(lv, {}), {(-1, 0), (1, n - 1)} | set(skip), kinds, base=base)


def hiproof(h, L, HD, rise, col, trim, gables=(), out=.8, wall=("stucco", [.6, .55, .45]), g=3.0):
    h.out("hip", 0, 0, 0, rect=[-L - .1, -HD - .1, L + .1, HD + .1], y0=h.top, y1=h.top + rise, out=out, mat="shingle", color=col, fascia=trim)
    for a, b, side in gables: h.out("gable", 0, 0, 0, rect=[-L + a * W - .1, -HD - .7 if side < 0 else 0, -L + b * W + .1, 0 if side < 0 else HD + .7], axis="z", y0=h.top, y1=h.top + g, out=.5, mat="shingle", color=col, wall=list(wall), fascia=trim, open=[1 if side < 0 else 0])


def laquinta():
    n = 14; D = 9.4; S = style(cloth=[.62, .36, .10], pad=[.50, .42, .30], cur=[.60, .46, .22], chair=[.20, .36, .34], door=[.44, .28, .14], dark=[.20, .36, .34], carpet="carpet_swirl", ink=[.98, .84, .40]); YE, TE, TER = [.72, .60, .38], [.18, .38, .36], [.56, .28, .16]
    A = dict(col=YE, out=0, top=.05, base=1.2, base_mat="stucco", base_col=TER, bay=None); B = dict(A, col=[.66, .50, .28], out=.5); T = dict(col=YE, out=1.0, top=2.4, base=1.2, base_mat="stucco", base_col=TER, bay=None)
    h, L, HD, M, g = begin("la_quinta", "La Quinta Inn & Suites", 91, 4, (1242.6, 1133.6), -90.0, n, D, S, [(1, B), (3, A), (1, B), (3, T), (2, A), (2, B), (2, A)], [(1, B), (4, A), (3, B), (4, A), (2, B)], (A, A), dict(frame=[.70, .66, .54], reveal=[.62, .50, .30], sill=[.70, .62, .46], cur=S["cur"], mull=[.5], grille=[.56, .48, .34], trim=[.05, .10, [.76, .70, .56]]),
                           ways=[956535827], radius=50, frame=[.70, .66, .54], coping=TE, tints={"h_hall.floor": [1.0, .74, .50], "h_hall": [[.52, .36, .20], [.80, .70, .50]], "h_room.floor_mat": "carpet_swirl", "h_room.floor": [1.0, .80, .56], "h_room": [[.80, .70, .50]]})
    x, z = lobby(h, g(-1, 5, 8), D, S, "LA QUINTA", ("desk", "Exhibitors' overflow, Plains States Vending Expo", "Room 104: Lou, Snack-O-Matic. Snores.\nRoom 105: moved because of 104.\nRoom 106: the prototype. It has its own room. It asked.\n\nNB: guest in 106 has not been outside since Friday. Guest in 106 is a machine."), floor="quarry"); entrance(h, x, z, S, "LA QUINTA", w=11, d=7.6, stone_mat="stucco", stone=TER)
    breakfast(h, g(-1, 8, 11), D, S, ("lunch", "Napkin with a flow chart", "HUNGRY -> insert coin -> nothing falls -> hit side -> TWO fall -> say thank you -> it hums\n\nIt hums the 3:12 tune.")); pool(h, g(1, 3, 6), D, S, tub=False); laundry(h, g(1, 6, 7), D, S); office(h, g(1, 7, 9), D, S)
    storey(h, 0, L, n, CW, W, D, {(-1, 3): ("hoard", {"note": ("paper", [2.2, .52, 6.4, 0], "Room 106, on the machine", "Prototype 9. Takes caps, chips, buttons, teeth (do NOT).\nGives: what you need, not what you press.\n\nGave Lou a bus ticket. White. He was so pleased. Do not press anything.")}), (1, 1): ("tidy", {})}, {(-1, 0), (1, n - 1)} | {(-1, i) for i in range(5, 11)} | {(1, i) for i in range(3, 9)}, ("zombie_shambler", "zombie_shambler"))
    upper(h, L, n, D, {1: {(-1, 2): ("gambler", {}), (-1, 7): ("looted", {}), (1, 4): ("lived_in", {}), (1, 9): ("nest", {"busted": True})}, 2: {(-1, 5): ("room_service", {}), (1, 7): ("shrine", {})}, 3: {(-1, 9): ("sniper", {}), (1, 3): ("tidy", {})}}, ("zombie_shambler", "zombie_runner"))
    hiproof(h, L, HD, 3.4, TE, [.76, .70, .56]); f = lambda i: -L + i * W; h.out("tower", 0, 0, 0, rect=[f(5) - .15, -HD - 1.16, f(8) + .15, -HD + 6], y0=h.top, y1=h.top + 2.4, cap="pyramid", y2=h.top + 6.2, out=.9, mat="shingle", color=TE, skin=["stucco", YE], fascia=[.76, .70, .56], solid=False)
    h.out("wall_word", f(6.5), -HD - 1.3, 0, y=h.top - .3, text="LA QUINTA", font="oswald", size=1.2, ink=[.98, .84, .40], lit=0, depth=.16)
    return h


def comfort():
    n = 16; D = 9.1; S = style(cloth=[.36, .16, .30], pad=[.46, .40, .38], cur=[.40, .30, .36], chair=[.44, .36, .26], door=[.30, .20, .24], dark=[.34, .20, .28], carpet="carpet_lattice"); BG, MA, WH = [.66, .60, .48], [.40, .20, .24], [.72, .69, .60]
    A = dict(col=BG, mat="siding", out=0, top=.05, base=1.1, base_mat="brick", base_col=[.60, .42, .34], bay=None); B = dict(A, col=[.58, .50, .40], out=.5)
    h, L, HD, M, g = begin("comfort_inn", "Comfort Inn", 92, 3, (1293.0, 1044.2), 90.0, n, D, S, [(2, A), (2, B), (2, A), (4, A), (2, A), (2, B), (2, A)], [(2, B), (4, A), (4, B), (4, A), (2, B)], (A, A), dict(frame=WH, reveal=[.62, .57, .46], sill=WH, cur=S["cur"], mull=[.5], grille=[.54, .50, .42], trim=[.04, .10, WH]),
                           ways=[251849614, 1187505099], radius=50, frame=WH, coping=WH, tints={"h_lobby.ceiling": ["grid_pale", [.78, .74, .70], {"lit": .3, "step": 5, "fallen": .02, "hang": .1}], "h_hall.floor_mat": "carpet_lattice", "h_hall.floor": [.74, .62, .90], "h_hall": [[.44, .34, .36], [.74, .68, .56]], "h_room.floor": [.80, .70, .84], "h_room.mat": "wall_paper", "h_room": [[.74, .66, .50]]})
    x, z = lobby(h, g(-1, 6, 10), D, S, "COMFORT INN", ("desk", "Yellow desk, transport list", "All yellow bands wait HERE for the bus to 22nd Avenue.\nBus every forty minutes.\nBus every two hours.\nBus tomorrow.\nPlease be comfortable.\n\nPencil, underneath: rang the hospital from the payphone. A nurse answered. She whispered: do not send any more. Then she said: send blankets.")); entrance(h, x, z, S, "COMFORT INN", w=12.5, d=9.0, stone_mat="brick", stone=[.60, .42, .34], post_color=WH)
    meeting(h, g(-1, 10, 13), D, S, ("ward", "Cot 4", "Temperature 39.2 and a yellow band and a view of the car park.\n\nThe man in cot 3 is a poet. He says: we are the comfort in Comfort Inn. The man in cot 5 threw a shoe at him.\n\nLater: cot 3 is empty. Cot 5 kept the other shoe. He holds it.")); breakfast(h, g(-1, 3, 6), D, S); pool(h, g(1, 5, 9), D, S); office(h, g(1, 9, 11), D, S); laundry(h, g(1, 4, 5), D, S)
    storey(h, 0, L, n, CW, W, D, {(1, 2): ("sickroom", {})}, {(-1, 0), (1, n - 1)} | {(-1, i) for i in range(3, 13)} | {(1, i) for i in range(4, 11)}, ("zombie_shambler", "zombie_spitter", "zombie_shambler"))
    upper(h, L, n, D, {1: {(-1, 3): ("sickroom", {"note": ("clipboard", [1.2, .02, 5.4, 0], "Tape on the headboard", "If I am not here I am on the bus.\nIf the bus is not here I am at the window.\nIf I am not at the window please water me.")}), (-1, 8): ("packed", {}), (1, 5): ("nest", {"busted": True}), (1, 11): ("chess", {})}, 2: {(-1, 5): ("flooded", {}), (1, 8): ("newlyweds", {}), (-1, 12): ("listener", {})}}, ("zombie_shambler", "zombie_shambler"))
    hiproof(h, L, HD, 4.0, [.36, .28, .26], WH, [(2, 4, -1), (6, 10, -1), (12, 14, -1), (0, 2, 1), (6, 10, 1), (14, 16, 1)], wall=("siding", [.58, .50, .40]), g=3.2); h.out("wall_word", 0, -HD - .8, 0, y=h.top + .9, text="COMFORT INN", font="oswald", size=.9, ink=[.94, .78, .30], lit=1, depth=.14)
    return h


def americinn():
    n = 17; D = 8.0; S = style(cloth=[.40, .16, .12], pad=[.42, .34, .24], cur=[.36, .24, .18], chair=[.34, .22, .14], door=[.34, .22, .14], dark=[.28, .20, .15], art=["art_bison", "art_cranes", "art_mill"], wood=[.44, .30, .18], carpet="carpet_lattice", panel=[.44, .30, .18]); LOG, SH, WH = [.52, .38, .25], [.30, .26, .22], [.70, .66, .55]
    A = dict(col=[.58, .50, .38], mat="siding", out=0, top=.05, base=1.4, base_col=[.66, .60, .52], bay=None); B = dict(A, col=LOG, mat="plank", out=.6)
    h, L, HD, M, g = begin("americinn", "AmericInn", 93, 2, (1443.0, 940.6), 176.9, n, D, S, [(2, A), (2, B), (3, A), (3, B), (3, A), (2, B), (2, A)], [(3, A), (3, B), (5, A), (3, B), (3, A)], (B, B), dict(frame=WH, reveal=[.50, .42, .31], sill=WH, cur=S["cur"], mull=[.5], grille=[.46, .40, .31], trim=[.05, .12, WH]),
                           ways=[251849615], radius=48, frame=WH, coping=WH, tints={"h_hall.floor_mat": "carpet_lattice", "h_hall.floor": [.86, .70, .56], "h_hall": [[.44, .30, .18], [.72, .62, .44]], "h_room.floor_mat": "carpet_lattice", "h_room.floor": [.80, .72, .60], "h_room.mat": "plank", "h_room": [[.62, .48, .32]]})
    x, z = lobby(h, g(-1, 7, 10), D, S, "AMERICINN", ("desk", "Hunters' board", "Crane season: cancelled (cranes have opinions now).\nPheasant: 2.\nRabbit, large: 1. VERY large. It came through the wall of 118. We have moved the hunt to not being in 118.\n\nLodge rule: what you shoot you cook. What shoots back you leave."), floor="plank"); entrance(h, x, z, S, "AMERICINN", w=11, d=8, post_mat="wood", post_color=LOG)
    breakfast(h, g(-1, 10, 13), D, S); office(h, g(1, 6, 8), D, S); laundry(h, g(1, 5, 6), D, S); pool(h, g(1, 8, 12), D, S)
    storey(h, 0, L, n, CW, W, D, {(-1, 4): ("sniper", {}), (1, 2): ("burned", {})}, {(-1, 0), (1, n - 1)} | {(-1, i) for i in range(7, 13)} | {(1, i) for i in range(5, 12)}, ("giant_jackrabbit", "zombie_shambler"))
    upper(h, L, n, D, {1: {(-1, 3): ("still", {}), (-1, 9): ("lived_in", {"note": ("paper", [.34, .78, 5.6, 270], "Trophy tag, no trophy", "12-point buck. Missed. Missed. Missed.\nIt stood in the car park of the Quality Inn, reading the sign. I would swear to that in court.\n\nI have not hunted since. We nod.")}), (1, 5): ("chess", {}), (1, 10): ("nest", {"busted": True})}}, ("zombie_shambler", "zombie_shambler"))
    hiproof(h, L, HD, 4.6, SH, WH, [(2, 4, -1), (7, 10, -1), (13, 15, -1), (3, 6, 1), (11, 14, 1)], wall=("plank", LOG), g=3.8); h.out("wall_word", .0, -HD - .9, 0, y=h.top + 1.1, text="AMERICINN", font="oswald", size=.85, ink=[.94, .84, .60], lit=0, depth=.14)
    return h


def quality():
    n = 12; D = 9.2; S = style(cloth=[.16, .34, .28], pad=[.44, .44, .38], cur=[.30, .40, .34], chair=[.46, .40, .22], door=[.18, .30, .26], dark=[.16, .30, .26], carpet="carpet_tiles", ink=[.96, .80, .36]); BRK, CR = [.60, .36, .28], [.70, .66, .56]
    A = dict(col=BRK, mat="brick", out=0, top=.6, base=0, bay=None, cornice=.3, cornice_col=CR); B = dict(col=CR, out=.5, top=1.4, base=1.0, base_mat="brick", base_col=BRK, bay=None, cornice=.35, cornice_col=CR)
    h, L, HD, M, g = begin("quality_inn", "Quality Inn", 94, 3, (1448.6, 843.8), 178.0, n, D, S, [(1, B), (4, A), (3, B), (3, A), (1, B)], [(2, B), (4, A), (2, B), (4, A)], (A, A), dict(frame=[.24, .24, .22], reveal=[.48, .30, .23], sill=CR, cur=S["cur"], mull=[.5], grille=[.40, .30, .24], trim=[.03, .09, CR]),
                           ways=[251849617], radius=46, frame=[.24, .24, .22], coping=CR, tints={"h_lobby.ceiling": ["grid_pale", [.80, .77, .68], {"lit": .3, "step": 4, "fallen": .03, "hang": .1}], "h_hall.floor_mat": "carpet_tiles", "h_hall.floor": [.74, .92, .80], "h_hall": [[.32, .42, .36], [.74, .72, .62]], "h_room.floor": [.74, .92, .82], "h_room.mat": "wall_paper", "h_room": [[.66, .66, .52]]})
    x, z = lobby(h, g(-1, 5, 8), D, S, "QUALITY INN", ("desk", "Inspection report, page 212", "Lobby: 1 dead plant (-2), 1 dead guest (-2), carpet (-5).\nStaff: none (+3, no complaints).\nBell: works.\n\nI was sent to inspect this hotel the week it happened. Nobody has told me to stop. Room by room. I am on the third floor now. It is not good, but it is consistent.")); entrance(h, x, z, S, "QUALITY INN", w=11, d=7.4, stone_mat="brick", stone=BRK)
    breakfast(h, g(-1, 8, 11), D, S); office(h, g(1, 4, 6), D, S); laundry(h, g(1, 3, 4), D, S); gym(h, g(1, 6, 8), D, S)
    storey(h, 0, L, n, CW, W, D, {(-1, 2): ("tidy", {}), (1, 1): ("looted", {})}, {(-1, 0), (1, n - 1)} | {(-1, i) for i in range(5, 11)} | {(1, i) for i in range(3, 8)}, ("zombie_shambler", "zombie_shambler"))
    upper(h, L, n, D, {1: {(-1, 3): ("tidy", {}), (-1, 8): ("flooded", {}), (1, 5): ("nest", {"busted": True})}, 2: {(-1, 6): ("boardroom", {"note": ("clipboard", [1.7, .77, 6.2, 0], "Final grade", "307: my own room. Bed: slept in alone. Window: faces the Crowne. Fifth floor light goes on at 3:12.\n\nCleanliness 2. Comfort 1. Company 0.\nOverall: would stay again. Would have to.\n\nSigned, the Inspector")}), (1, 3): ("lived_in", {}), (1, 8): ("swans", {})}}, ("zombie_shambler", "zombie_riot"))
    h.out("wall_word", 2.1, -HD - .75, 0, y=h.top + .3, text="QUALITY INN", font="oswald", size=1.0, ink=[.96, .80, .36], lit=1, depth=.16); h.out("roof_screen", 0, 0, 0, w=9, d=6, up=h.top)
    return h


def stopped_queue(h):
    """The front half of the intake hall: nine lanes where the queue stopped. Must stay the LAST thing put into the hall (what comes before keeps its places and its colliders: the map
    cells were baked with them). Everything is low and without colliders, but for the crates along the front wall, whose colliders stay in the strip that the walk map leaves free along a wall."""
    lane = lambda i: -28 + 7 * i
    for x in (-13, 13): h.lamp(x, 5.4, -15, [.90, 1.0, .94], 2.6, 14)
    for i in range(9):
        x = lane(i) + 1.8; h.put("queue_left", x, -20.6, 0, 0, len=[12.4, 11.0, 12.4, 9.0, 12.4, 10.4, 12.4, 11.6, 8.0][i])
        if i in (1, 4, 6): h.put("queue_left", x - .85, -17.2, 0, 0, len=6.6)
        if i < 8: h.put(*(("cots", lane(i) + 4.9, -14.6, 0, 0) if i in (1, 4, 6) else ("bedrolls", lane(i) + 4.9, -14.8, 0 if i % 4 else 180, 0)), **(dict(nx=2, nz=4, gx=1.35, gz=2.6, missing=.1, ghost=True) if i in (1, 4, 6) else dict(nx=3, nz=5, gx=1.02, gz=2.3, missing=.14)))
        h.put("bands", x + .3, -8.0, 0, 0, n=26, rad=.7)
    h.put("bedrolls", -34.6, -15.0, 90, 0, nx=9, nz=2, gx=1.05, gz=2.3); h.put("cots", 34.6, -11.6, 0, 0, nx=2, nz=3, ghost=True)
    for x, z, r_ in ((-34.8, -21.8, 1.7), (-17.4, -21.9, 1.3), (17.2, -21.9, 1.4), (27.0, -21.6, 1.1)): h.put("bag_heap", x, z, 0, 0, rad=r_, h=.27, ghost=True)
    for x, w_ in ((-30.4, ["BANDS, WHITE", "BANDS, WHITE", "BANDS, WHITE"]), (-23.0, ["RATIONS", "BLANKETS 40", "RATIONS"]), (21.4, ["LISTS A - K", "LISTS L - Z", "PENCILS"]), (30.8, ["SITE 3", "FILTERS", "SITE 3"])): h.put("crates_mil", x, -23.62, 180, 0, words=w_, slim=True)
    h.put("crates_mil", 0, -23.62, 180, 0, words=["TICKETS 1 - 9999"], at=[[0, 0, 0]], slim=True)
    for x, t in ((-21, "HAVE YOUR NUMBER READY"), (0, "ONE BAG EACH. ONE NAME EACH."), (21, "DO NOT SWAP BANDS")): h.put("sign_hang", x, -21.4, 0, 0, y=4.0, ceil=7.9, w=5.2, h=.62, text=t, tilt=[-3, 0, 5][(x + 21) // 21])
    # lines on the floor from the doors: green, white, yellow
    for c, x0, z, x1 in (([.10, .30, .12], -10.9, -22.5, -26.2), ([.55, .54, .48], -9.1, -21.9, -5.2), ([.55, .54, .48], 9.1, -21.9, 1.8), ([.56, .42, .06], 10.9, -22.5, 29.8)):
        h.put("rug", x0, (-24 + z) / 2, 0, 0, w=.14, d=z + 24 + .14, mat="paint", color=c); h.put("rug", (x0 + x1) / 2, z, 0, 0, w=abs(x1 - x0) + .14, d=.14, mat="paint", color=c); h.put("rug", x1, (z - 8.6) / 2, 0, 0, w=.14, d=-8.6 - z, mat="paint", color=c)
    h.note("queue", "paper", 1.6, .02, -21.2, 20, 0, "Rules of the queue, not the government's", "1. A bag holds your place. Nobody moves a bag.\n2. Shoes hold your place at night.\n3. If the bag's owner is at the desk and does not come back, the bag stays. He is still in front of you.\n4. Lane 5 sings. Lane 6 has asked lane 5 to stop.\n5. The number is not you.\n\n(Different pen:) Day 9. Nobody in front of me but bags.")
    h.note("tickets", "clipboard", 0, .62, -23.62, 200, 0, "Ticket desk, supply sheet", "Tickets ordered: 9,999. Tickets issued: 4,117.\nTickets handed back: 0.\n\nQuestion from the floor: what happens when we get to the end of the roll?\nAnswer from upstairs: we will not get to the end of the roll.\n\nQuestion from the floor: is that good?\n\n(No answer from upstairs.)")


def convention():
    """Younes Convention Center: the hall where the first weeks began. Take a number. A gallery on its west side catches the bridge from the Fairfield."""
    hw, hd = 37.5, 37.5; TOP = 9.6; R_ = 8.4; ST, SA, BR, DK = [.66, .62, .55], [.64, .59, .49], [.42, .33, .25], [.24, .23, .22]; S = style(cloth=[.2, .3, .34], chair=[.46, .38, .24], door=[.28, .2, .14])
    h = Hotel("younes_center", "Younes Convention Center", 95, 2, (1219.8, 1045.6), 0.0, 75.0, 75.0, ways=[261415376], radius=62, frame=[.18, .17, .16], coping=[.3, .28, .25], steel_door=[.36, .34, .31]); h.S = S; h.top = 8.4; h.d.update(roof_y=R_, top=R_); h.d["room_h"] = [3.4, 2.75]
    for ax, at, dr in (("x", -hd, -1), ("x", hd, 1), ("z", -hw, -1), ("z", hw, 1)): h.outer(ax, at, -37.5, 37.5, dr, y1=TOP)
    h.slab(0, -hw, -hd, hw, hd); h.roof(-hw, -hd, hw, hd, R_); P = lambda col, t, mat="stucco": [[-.6, 1.2, "ledgestone", ST, .07], [1.2, 1.42, "stucco", CAP, .12], [1.42, t, mat, col]]; rf = dict(roof=R_)
    def run(ax, at, dr, marks):
        s = marks[0]
        for e, col, out, t in marks[1:]: h.skin(ax, at, s, e, dr, out, P(col, t), **rf); s = e
    run("x", -hd, -1, [-37.65, (-28, BR, .45, 10.4), (-17, SA, 0, 9.6)]); h.skin("x", -hd, -17, -13, -1, .9, [[-.6, 11.0, "ledgestone", ST]], **rf); h.skin("x", -hd, -13, 13, -1, .3, [[-.6, .4, "ledgestone", ST, .05], [.4, 10.4, "stucco", DK]], **rf); h.skin("x", -hd, 13, 17, -1, .9, [[-.6, 11.0, "ledgestone", ST]], **rf); run("x", -hd, -1, [17, (28, SA, 0, 9.6), (37.65, BR, .45, 10.4)])
    run("x", hd, 1, [-37.65, (-20, SA, 0, 9.6), (-8, BR, .45, 10.4), (8, SA, 0, 9.6), (20, BR, .45, 10.4), (37.65, SA, 0, 9.6)]); [run("z", at, dr, [-37.65, (-26, BR, .45, 10.4), (-6, SA, 0, 9.6), (6, BR, .45, 10.4), (26, SA, 0, 9.6), (37.65, BR, .45, 10.4)]) for at, dr in ((-hw, -1), (hw, 1))]
    for x0, x1 in ((-12.4, -3.0), (3.0, 12.4)): h.hole("x", -hd, -1, x0, x1, .5, 7.4, "glass", bay=1.6, transom=3.3, **({"broken": [2]} if x0 < 0 else {"boards": [1]}))
    h.hole("x", -hd, -1, -2.6, -.3, .12, 2.75, "door"); h.hole("x", -hd, -1, .3, 2.6, .12, 2.75, "door"); h.hole("x", -hd, -1, -2.6, 2.6, 3.3, 7.4, "glass", bay=1.7, transom=0); h.hole("z", hw, 1, 20.0, 23.8, .12, 4.0, "dock"); h.hole("z", hw, 1, 25.2, 26.7, .12, 2.3, "steel"); h.hole("x", hd, 1, -14.75, -13.25, .12, 2.3, "steel"); h.hole("z", -hw, -1, 14.9, 17.5, 4.32, 7.0, "none")   # z 16.2: the bridge
    for x in (-34, -24, 20, 32): h.hole("x", hd, 1, x, x + 3.0, 1.6, 3.8, "dark", bay=1.0)
    for z in (-34, -20, 8): h.hole("z", hw, 1, z, z + 3.0, 1.6, 3.8, "dark", bay=1.0); h.hole("z", -hw, -1, z, z + 3.0, 1.6, 3.8, "dark", bay=1.0)
    h.out("h_porte", 0, -hd - 6.6, 0, w=20, d=10.4, y0=4.5, h=1.0, posts=[[-8.4, -3.8], [8.4, -3.8], [-8.4, 3.6], [8.4, 3.6]], color=DK, text="CONVENTION CENTER", ink=[.94, .90, .80], size=.6, word_lit=0, lit=.3); h.out("wall_word", 0, -hd - .5, 0, y=8.9, text="YOUNES CENTER", font="oswald", size=1.0, ink=[.94, .90, .80], lit=-1, depth=.14)
    # foyer in front, the hall behind it, stores in the south-east, the gallery in the west
    h.part("x", -24, -hw, hw, [[-10, 4.0, "open", {"y1": 2.9}], [10, 4.0, "open", {"y1": 2.9}]], top=8.1); h.part("x", 20, 8, hw, [[14, 1.8, "swing", {"way": 1}]], top=8.1); h.part("z", 8, 20, hd, [], top=8.1); h.room(-hw, -hd, hw, -24, "h_lobby", top=6.6); h.room(-hw, -24, hw, 20, "h_ball", top=7.9, floor_mat="concrete", floor=[.56, .54, .5]); h.room(-hw, 20, 8, hd, "h_ball", top=7.9, floor_mat="concrete", floor=[.56, .54, .5]); h.room(8, 20, hw, hd, "stock", top=5.0)
    h.slab(1, -hw, 10.0, -33.0, 26.0); h.room(-hw, 10.0, -33.0, 26.0, "h_hall", 1, top=2.75, open=True, lid=False); h.put("box", -35.25, 18.0, 0, 0, w=4.5, d=16.0, y0=3.86, y1=4.19, mat="alum", color=DK); h.put("rail_glass", -33.05, 18.0, 90, 1, w=16.0); h.put("rail_glass", -34.4, 10.06, 0, 1, w=2.6)
    h.put("stair_flight", -36.6, 3.6 + .2, 270, 0, y=4.2, run=6.2, w=1.7, sides=[1.0, -1.0], wood=[.3, .3, .3], carpet=[.2, .2, .2])
    for x in (-33.3,): [h.put("clad_post", x, z, 0, 0, w=.45, h=3.8) for z in (11, 18, 25)]
    h.d["both"] = [[-hw, -24, hw, hd, [0, 1]]]
    h.put("h_reception", 0, -26.6, 0, 0, w=10, pods=3); h.put("hpic", -4.4, -24.1, 0, 0, print="site_number", w=2.4, y=3.4); h.put("hpic", 4.4, -24.1, 0, 0, print="site_bands", w=1.4, y=3.0); h.put("painted", 0, -24.12, 0, 0, text="INTAKE", size=1.0, y=5.2, ink=[.52, .10, .07]); h.put("rug", 0, -31, 0, 0, w=12, d=7)
    for i in range(5): h.put("queue_rail", -20 + 4 * i, -33 + 2 * (i % 2), 0, 0, n=2) if i != 2 else None
    for x, z in ((-28, -31), (28, -31)): h.put("wait_chairs", x, z, 0, 0, n=5); h.put("wait_chairs", x, z + 2.4, 180, 0, n=5); h.put("bag_heap", x * .8, -27, 0, 0, n=22, rad=1.4, h=1.0)
    # the hall: nine lanes of rails to nine desks, the board with the numbers, showers, cots and the pens
    for i in range(9): x = -28 + 7 * i; h.put("queue_rail", x, -19, 270, 0, n=5); h.put("sort_desk", x + 1.8, -6.0, 0, 0, text="LANE %d" % (i + 1)); h.put("papers", x + 1.6, -9, 0, 0, n=14, rad=1.0)
    for z in (1.0, 7.0): h.put("curtain_ward", 0, z, 0, 0, w=56)
    h.put("decon", -20, 4.0, 0, 0); h.put("decon", -12, 4.0, 0, 0); h.put("decon", 12, 4.0, 0, 0); h.put("tank_water", -16, 4.6, 0, 0); h.put("tank_water", 16, 4.6, 0, 0); h.put("cots", -14, 14.6, 0, 0, nx=22, nz=3, missing=.2); h.put("cots", 22, 13.4, 0, 0, nx=16, nz=2, missing=.24); h.put("cots", -14, 28, 0, 0, nx=20, nz=3, missing=.3); h.put("bag_heap", 30, 2, 0, 0, n=60, rad=3.4, h=2.0)
    for x, z, w_ in ((0, 36.6, 5), (-28, 35.6, 6)): h.put("crates_mil", x, z, 180, 0); h.put("crates_mil", x + 2.6, z, 180, 0, words=["BANDS, GREEN", "BANDS, YELLOW", "BANDS, WHITE"])
    h.put("painted", 8.09 - .18, 29, 90, 0, text="GREEN STAY / WHITE GO / YELLOW PRAY", size=.6, y=3.6, ink=[.12, .12, .13]); h.put("suit_mask", -37.3, 0, 270, 0); h.put("suit_mask", -37.3, -1.0, 270, 0); h.put("skeleton", 1.8, -5.1, 0, 0, pose="desk", shirt=[.68, .67, .62]); h.put("skeleton", -14, 11, 60, 0, pose="floor", shirt=[.4, .2, .16]); h.put("skeleton", 23, 9.4, 200, 0, pose="sit", shirt=[.2, .3, .24]); h.put("nest", 33.6, -20, 0, 0, rad=1.5); h.put("mess", 0, -12, 0, 0, rad=7, n=70); h.put("mess", 0, 18, 0, 0, rad=8, n=60)
    for x, z in ((-10, -3), (14, 10), (-24, 20)): h.put("stain", x, z, 0, 0, w=2.2, cell=2)
    h.put("racking", 22, 36.4, 0, 0, w=10); h.put("forklift", 27, 27, 120, 0); h.put("chairs_stack", 10, 24, 270, 0, n=9); h.put("chairs_stack", 10, 25.2, 270, 0, n=9); h.put("pallets", 33, 33, 0, 0, n=7); h.put("cartons", 14, 32, 0, 0)
    for x in (-26, 0, 26): h.lamp(x, 5.0, -30.6, [1.0, .91, .75], 1.8, 13); h.lamp(x, 5.4, -15, [.90, 1.0, .94], 3.2, 16); h.lamp(x, 6.4, 4, [.90, 1.0, .94], 1.7, 14)
    for x, z in ((-24, 26), (-4, 26), (22, 28)): h.lamp(x, 5.4 if x < 8 else 4.2, z, [1.0, .92, .76], 1.6, 13)
    for i, (k, x, z) in enumerate((("zombie_shambler", -16, -26.4), ("zombie_shambler", 14, -29), ("zombie_shambler", -25.6, -12), ("zombie_runner", 9.4, -13), ("zombie_shambler", 23.4, -12), ("zombie_riot", 0, -1.8), ("zombie_shambler", -6, 9.4), ("zombie_bloater", 28, 9.2), ("zombie_shambler", -20, 23.4), ("zombie_shambler", 2, 24), ("zombie_brute", 20, 29))): h.spawn("c%d" % i, k, x, z, h.R.randint(0, 359))
    h.loot("till", "Intake Desk", "bar_register", 6.0, -25.6, [.7, .7, .45]); h.loot("med", "Medical Crate", "place_ward", -24, 4.4, [.9, .7, .6]); h.loot("site", "Site 3 Crate", "hotel_site3", 32.4, -8, [1.0, .7, .7], kind="crate"); h.loot("bagA", "Suitcase, White Tag", "hotel_suitcase", 26.4, 5.4, [.8, .35, .5], kind="bag"); h.loot("bagB", "Duffel Bag", "hotel_suitcase", -31.6, 32, [.8, .4, .45], kind="bag"); h.loot("store", "Warehouse Crate", "place_hardware", 12.4, 22.6, [1.1, .8, .7], kind="crate"); h.loot("rare", "Dispatch Case", "hotel_rare", -34.4, 24.6, [.6, .45, .4], 1, 0, kind="safe")
    h.note("number", "paper", 0, 1.10, -26.8, 0, 0, "Your number", "4,118\n\nPlease wait.\nPlease wait.\nPlease wait.\n\nThe board has said 4,117 for a very long time. Somewhere behind the curtain a little bell has just gone ding.")
    h.note("lane", "clipboard", -19.0, .76, -5.9, 0, 0, "Lane 2, last sheet", "Day 1: we asked their names.\nDay 3: we asked their numbers.\nDay 5: we asked them to hold still.\nDay 8: told to sort by 'yield'. Asked what that means. Told: you will know it when you see it grow.\n\nI took a white band off a boy and put a green one on. Nobody noticed. Do that. If you find this and you still have a lane: do that.")
    h.note("gallery", "terminal", -35.4, .02, 22.6, 90, 1, "Observation post", "VIEW: GOOD.\nCROWD: CALM.\nBuses 1 to 8: correct. Bus 6 left with 0 aboard and arrived with 44. Do not log.\nBus 9: driver returned on foot, 22:10, asked for a glass of water, asked for his passengers' names, sat down in the lobby of the Crowne next to the night manager. They are both still there, in a manner of speaking.")
    stopped_queue(h)
    h.d["box"] = [-hw, -hd, hw, hd]; h.d["roads"] = [1187505102]; h.out("walk", 0, 0, 0, rects=[[-13.0, -50.6, 13.0, -37.6], [-30.0, -40.4, -13.0, -38.2], [13.0, -40.4, 30.0, -38.2]], y=.10)
    for x in (-23.0, 23.0): h.out("green_bed", x, -42.0, 0, w=10.0, d=1.8)
    h.out("queue_rail", -6, -42.6, 90, n=3); h.out("queue_rail", 6, -42.6, 90, n=3); h.out("flood_light", -15.6, -45, 30); h.out("army_tent", 21.0, -47.6, 0, w=5, d=8); h.out("dumpster", 39.6, 30.4, 90); h.out("pallets", 39.4, 18.6, 0, n=9); h.lamp(0, 4.0, -44, [1.0, .84, .60], 1.7, 13, out=True)
    for x, z in ((-20, -8), (16, -10), (-10, 16), (24, 24)): h.out("hvac", x, z, 0, up=R_, size=[3.6, 1.8, 2.4])
    return h


def fronts():
    out = []; WH = [.72, .69, .60]; win = lambda cur, rev, gr, trim=None, fr=WH: dict(dict(frame=fr, reveal=rev, sill=WH, cur=cur, mull=[.5], grille=gr), **({"trim": [.05, .11, trim]} if trim else {}))
    def add(key, name, seed, fl, at, rot, n, S, front, back, ends, w, D, ways, sign, radius, col=[.94, .90, .80], roof=None, dy=.2, dz=.62, **kw):
        h, L, HD = closed_wing(key, name, seed, fl, at, rot, n, S, front, back, ends, D=D, ways=ways, radius=radius, window=w, frame=w["frame"], coping=kw.pop("coping", WH), **kw)
        a, b = n // 2 - 1.5, n // 2 + 1.5; f = lambda i: -L + i * W; m = (f(a) + f(b)) / 2
        h.d["outer"][0]["holes"] = [q for q in h.d["outer"][0]["holes"] if q[3] > 3.6 or q[1] < f(a) - .3 or q[0] > f(b) + .3]; h.hole("x", -HD, -1, m - 5.6, m - 1.5, .5, 3.1, "dark", bay=1.4, boards=seed % 2 == 0); h.hole("x", -HD, -1, m + 1.5, m + 5.6, .5, 3.1, "dark", bay=1.4); h.hole("x", -HD, -1, m - 1.1, m + 1.1, .12, 2.7, "dark", bay=1.1, boards=True)
        entrance(h, m, -HD, S, sign, w=11, d=7.4); h.out("wall_word", m, -HD - dz, 0, y=h.top + dy, text=sign, font="oswald", size=1.0, ink=col, lit=[0, 1, 2][seed % 3], depth=.16)
        if roof: roof(h, L, HD)
        else: h.out("roof_screen", 0, 0, 0, w=8, d=5, up=h.top)
        for x in (f(1), f(n - 3)): h.out("green_bed", x + 2, -HD - 1.4, 0, w=7.0, d=1.5)
        out.append(h); return h
    S = style(dark=[.16, .26, .38]); BL, GY, LT = [.20, .34, .48], [.46, .46, .44], [.70, .68, .61]
    h = add("holiday_express", "Holiday Inn Express", 101, 4, (1323.6, 2057.4), -90.0, 14, S, [(2, dict(col=GY, out=.4, top=1.2, base=1.2, bay=None)), (3, dict(col=LT, out=0, top=.8, base=1.2, bay=GY)), (4, dict(col=BL, out=.8, top=2.4, base=1.2, bay=None)), (3, dict(col=LT, out=0, top=.8, base=1.2, bay=GY)), (2, dict(col=GY, out=.4, top=1.2, base=1.2, bay=None))], [(4, dict(col=LT, out=0, top=.8, base=1.2, bay=GY)), (6, dict(col=GY, out=.4, top=1.2, base=1.2, bay=None)), (4, dict(col=LT, out=0, top=.8, base=1.2, bay=GY))], (dict(col=GY, out=0, top=1.2, base=1.2),) * 2, win([.40, .44, .48], [.52, .52, .48], [.40, .40, .38], None, [.2, .2, .2]), 9.2, [139959424], "HOLIDAY INN EXPRESS", 48, dz=1.0, dy=1.0)
    h.out("painted", -20, -10.3, 0, y=1.8, text="FULL. TRY 2027.", size=.5, ink=[.12, .12, .13])
    S = style(dark=[.24, .34, .26]); A = dict(col=[.66, .60, .46], out=0, top=.05, base=1.0, base_mat="stucco", base_col=[.46, .40, .30], bay=None); G = dict(A, col=[.36, .46, .36], out=.4)
    add("microtel", "Microtel Inn & Suites", 102, 3, (1725.0, 1073.0), 90.0, 12, S, [(2, G), (3, A), (3, G), (3, A), (1, G)], [(3, A), (2, G), (4, A), (3, G)], (A, A), win([.30, .38, .32], [.56, .51, .40], [.46, .42, .33], WH), 7.6, [1049374612], "MICROTEL", 42, dy=.65, roof=lambda h, L, HD: hiproof(h, L, HD, 3.0, [.24, .36, .28], WH, [(5, 8, -1)], wall=("stucco", [.36, .46, .36]), g=2.6))
    S = style(dark=[.22, .32, .26]); A = dict(col=[.74, .71, .60], mat="siding", out=0, top=.05, base=1.1, base_mat="brick", base_col=[.58, .36, .28], bay=None); B = dict(A, out=.6)
    h = add("country_inn", "Country Inn & Suites", 103, 3, (1721.0, 943.6), 90.0, 14, S, [(2, B), (3, A), (4, B), (3, A), (2, B)], [(2, B), (4, A), (3, B), (3, A), (2, B)], (A, A), win([.34, .40, .32], [.66, .62, .52], [.60, .57, .48], WH), 9.0, [251849613], "COUNTRY INN & SUITES", 46, col=[.24, .36, .28], roof=lambda h, L, HD: hiproof(h, L, HD, 4.4, [.30, .34, .32], WH, [(0, 2, -1), (5, 9, -1), (12, 14, -1), (0, 2, 1), (6, 9, 1), (12, 14, 1)], wall=("siding", [.74, .71, .60]), g=3.6)); h.out("bench", 8.4, -11.6, 180); h.out("bench", -10.4, -11.6, 180)
    S = style(dark=[.16, .28, .44]); A = dict(col=[.70, .64, .50], out=0, top=.7, base=1.1, base_mat="brick", base_col=[.58, .42, .32], bay=None, cornice=.3); B = dict(A, col=[.60, .48, .34], out=.5, top=1.4)
    add("days_inn", "Days Inn", 104, 4, (1667.2, 924.0), -88.0, 10, S, [(2, B), (2, A), (2, B), (2, A), (2, B)], [(3, A), (4, B), (3, A)], (A, A), win([.32, .40, .50], [.60, .55, .43], [.50, .46, .36], WH), 8.6, [1038108849], "DAYS INN", 42, col=[.10, .18, .36])
    # the Clarion: an old two-storey house round a court, seen as four wings
    S = style(dark=[.34, .20, .14]); A = dict(col=[.62, .56, .44], two=[.62, .40, .30], two_mat="stucco", mat="brick", out=0, top=.5, base=0, bay=None); B = dict(col=[.60, .38, .28], mat="brick", out=.4, top=1.0, base=0, bay=None); w = win([.44, .30, .22], [.50, .34, .26], [.44, .36, .28], None, [.28, .22, .17])
    add("clarion", "Clarion Inn", 105, 2, (1675.6, 703.4), 180.0, 20, S, [(3, B), (5, A), (4, B), (5, A), (3, B)], [(6, A), (8, B), (6, A)], (B, B), w, 15.2, [149697880], "CLARION INN", 66, roads=[149697882], coping=[.34, .20, .14], dy=.1)
    for k, at, rot, n, D in (("clarion_east", (1707.6, 650.4), 90.0, 16, 10.0), ("clarion_west", (1665.0, 652.4), -90.0, 16, 9.0), ("clarion_north", (1675.6, 595.0), 0.0, 9, 14.0)):
        q, L, HD = closed_wing(k, "Clarion Inn", 106 + n, 2, at, rot, n, S, [(n // 2, A), (n - n // 2, B)], [(n // 3, B), (n - n // 3, A)], (B, A), D=D, ways=[], silent=True, radius=30, window=w, frame=w["frame"], coping=[.34, .20, .14]); q.out("hvac", 4, 0, 0, up=q.top, size=[2.8, 1.4, 1.9]); out.append(q)
    return out


def places(): return {h.key: h for h in [laquinta(), comfort(), americinn(), quality(), convention()] + fronts()}
