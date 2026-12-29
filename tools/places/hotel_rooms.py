"""hotel_rooms.py - D-226 the guest rooms of the hotels: what a room has when it leaves the factory (bath by the door, bed or beds, a long desk unit, drapes, the box under the window), and the
stories that happened in them since. guest(h, o, no, lv, D, story, S) builds one that can be entered; closed(h, o, no, lv, D, S) a shut door and a window. S = the hotel's style:
cloth, wood, cur, chair, door colours, look names, art numbers. A story gets the room's frame (u from the door side 0 to the headboards W, v from the corridor 0 to the window D)."""
STORIES = {}


def story(f): STORIES[f.__name__] = f; return f


def guest(h, o, no, lv, D, name="tidy", S=None, beds=None, key=None, tv=None, look=None, busted=False, table="hotel_room", win=None, note=None):
    R = h.R; W = o[4]; S = S or h.S; look = look or S["look"]; B = 2.55; BU = 1.55; beds = beds or R.choice(["king", "queens"]); st = lambda *a: R.choice(a or ("slept", "slept", "bare", "made"))
    c = dict(no=no, lv=lv, D=D, W=W, S=S, beds=beds, B=B, BU=BU, bed="slept", tv=tv or R.choice(["on", "on", "crooked", "gone", "floor"]), shut=R.uniform(.1, .8), light=[1.0, .88, .68], e=1.6, mess=8, base=True, bath=True, table=table, win=win or R.choice(["drawn", "half", "half", "bare", "broken"]), extra=[], lamp=R.random() < .5, case=True, loot=True)
    fn = STORIES[name]; pre = getattr(fn, "pre", None); c.update(pre(h) if pre else {}); beds = c["beds"]; busted = busted or name == "nest"; BU = c["BU"] = 2.45 if name == "nest" else BU  # (what sleeps there comes out: a hole, not a door)
    h.roomm(o, 0, 0, BU, B, look, lv, lid=False, **c.get("ropt", {})); h.roomm(o, 0, B, W, D, look, lv, lid_uv=[0, 0, W, D], **c.get("ropt", {})); h.roomm(o, BU, 0, W, B, "h_bath", lv, lid=False, top=2.45)
    h.wallm(o, 0, 0, 0, D, lv=lv); h.wallm(o, W, 0, W, D, lv=lv); h.wallm(o, BU, B, W, B, lv=lv); h.wallm(o, BU, 0, BU, B, [[1.98, .85, "swing", {"way": 1 if o[2] in (0, 270) != o[3] else -1, "turn": R.randint(60, 110), "color": S["door"]}]], lv=lv, t=.12)
    du = .78; dw = 1.9 if BU > 2 else 1.5 if busted else .95; dm = 1.14 if BU > 2 else .86
    h.wallm(o, 0, 0, W, 0, [[du if not busted else dm, dw, "none", {"y1": 2.1}]], lv=lv)
    if busted: h.putm(o, "wall_hole", dm, 0, 0, lv, w=dw, h=2.1); h.putm(o, "door_down", 1.0, 1.35, 12, lv, color=S["door"], n=str(no))
    else:
        x, z = h.at(o, .30 if not o[3] else 1.255, 0); dk = dict(name="Room %s" % no, number=str(no), kind="motel", color=S["door"], h=2.1)
        if key: dk["key"] = key
        if c.get("open_door"): dk["open"] = True
        h.door("r%s" % no, x, z, o[2], .95, lv, **dk)
    h.windowm(o, W / 2 - .95, W / 2 + .95, D, h.LV[lv] + .24, h.LV[lv] + 2.34, "hw", st=c["win"], **c.get("wopt", {}))
    if c["bath"]: h.putm(o, S.get("bath", "bathroom"), (BU + W) / 2 + .02, .10, 180, lv, w=W - BU - .2, curtain=S.get("shower", [.60, .58, .50])); h.putm(o, "mirror", 3.62 if o[3] else 2.2, .1, 180, lv, w=.9, h=.8, y=1.5, broken=R.random() < .4)
    if c["case"] and S.get("kitchen"):  # long stay: a galley along the wall, a shorter desk
        h.putm(o, "kitchenette", .10, 3.95, 270, lv, w=2.5, wood=S["wood"], used=c["mess"] > 0); h.putm(o, "hcase", .10, 6.7, 270, lv, w=2.4, wood=S["wood"], tv=c["tv"], cloth=S["cloth"], top=S.get("top", [.56, .53, .47]))
    elif c["case"]: h.putm(o, "hcase", .10, 5.0, 270, lv, w=3.2, wood=S["wood"], tv=c["tv"], cloth=S["cloth"], top=S.get("top", [.56, .53, .47]))
    if c["base"]:
        if name != "nest": h.putm(o, "wardrobe", .10, 1.95, 270, lv, wood=S["wood"])
        h.putm(o, "ptac", W / 2, D - .15, 0, lv)
        b = c["bed"]; bs = (b, st()) if isinstance(b, str) and b != "made" else ((b, b) if isinstance(b, str) else b)
        if beds == "queens":
            for v, s in zip((3.95, 6.35), bs): h.putm(o, "hbed", W - 1.22, v, 90, lv, w=1.45, state=s, cloth=S["cloth"], wood=S["wood"], panel=1.9, **({"pad": S["pad"]} if "pad" in S else {}))
            h.putm(o, "nightstand", W - .32, 5.15, 90, lv, wood=S["wood"], lit=c["lamp"])
        else:
            h.putm(o, "hbed", W - 1.22, 5.0, 90, lv, w=1.93, state=bs[0], cloth=S["cloth"], wood=S["wood"], panel=3.4, **({"pad": S["pad"]} if "pad" in S else {})); h.putm(o, "nightstand", W - .32, 3.72, 90, lv, wood=S["wood"], lit=c["lamp"]); h.putm(o, "nightstand", W - .32, 6.28, 90, lv, wood=S["wood"], lit=False)
            if c.get("lounge", True): h.putm(o, "lounge", W - .75, 7.95, 60, lv, color=S["chair"], foot=R.random() < .4)
        h.putm(o, "hpic", W - .1, 5.0 if beds == "king" else 5.15, 90, lv, y=1.82, w=.95, print=R.choice(S["art"]), framed="wood", wood=S["wood"])
    h.putm(o, "hdrapes", W / 2, D - .15, 0, lv, **dict(dict(w=1.9, cur=S["cur"], shut=c["shut"], wood=S["wood"]), **c.get("drape", {})))
    if c["mess"]: h.putm(o, "mess", W * .45, D * .62, 0, lv, rad=1.3, n=c["mess"])
    h.lampm(o, 1.8, 2.25, 5.0, c["light"], c["e"], 6.2, lv); h.lampm(o, 2.6, 2.1, 1.3, [.92, 1.0, .92], .6, 3.4, lv)
    fn(h, o, c)
    if c["loot"]:
        kind, t, u, v, size, y, k = R.choice([("Nightstand Drawer", c["table"], 1.0, 7.55, [.45, .55, .45], 0, ""), ("Suitcase", "hotel_suitcase", 1.25, 7.6, [.7, .30, .45], 0, "bag"), ("Duffel Bag", "hotel_suitcase", .95, 7.7, [.7, .35, .4], 0, "bag"), ("Room Cabinet", c["table"], .42, 7.6, [.6, .9, .45], 0, "")])
        if c["table"] != "hotel_room": kind, t, u, v, size, y, k = "Nightstand Drawer", c["table"], 1.0, 7.55, [.45, .55, .45], 0, ""  # (somebody left something here on purpose)
        h.lootm(o, "r%s_a" % no, kind, t, u, v, size, lv, R.choice([0, 90, 200]), **({"kind": k} if k else {}))
    if note: h.notem(o, "r%s" % no, note[0], *note[1], lv=lv, title=note[2], text=note[3], **(note[4] if len(note) > 4 else {}))


def closed(h, o, no, lv, D, S=None, st=None, window=True, **opt):
    S = S or h.S; h.putm(o, "shut_door", .78, -.09, 0, lv, n=str(no), color=S["door"], **opt)
    if window: h.shut_window(o, D, lv, st=st)


# --- the stories ------------------------------------------------------------------------------------------------------
@story
def tidy(h, o, c): h.putm(o, "towel_swans", c["W"] - 1.6, 5.0 if c["beds"] == "king" else 3.95, 90, c["lv"], n=1, up=.70)
tidy.pre = lambda h: dict(bed="made", mess=0, tv="on", win="drawn", light=[1.0, .84, .60])


@story
def looted(h, o, c): h.putm(o, "suitcase", 1.35, 7.4, 40, c["lv"], open=True); h.putm(o, "mess", 1.4, 3.6, 0, c["lv"], rad=.9, n=14); h.putm(o, "papers", 1.3, 6.4, 0, c["lv"], n=12, rad=.6)
looted.pre = lambda h: dict(bed="bare", mess=26, tv="gone", win="broken")


@story
def barricaded(h, o, c):
    h.putm(o, "barricade", 2.05, 2.86, 180, c["lv"], w=1.25); h.putm(o, "tally", .1, 7.9, 270, c["lv"], n=h.R.randint(24, 70), y=1.7, row=4); h.putm(o, "mattress", 1.5, 7.6, 90, c["lv"]); h.putm(o, "trap_cans", 1.1, 3.5, 0, c["lv"], w=1.6); h.putm(o, "water_jugs", 3.6, 8.3, 0, c["lv"], n=6)
    h.putm(o, "skeleton", 3.3, 7.4, 130, c["lv"], pose="sit", shirt=[.40, .22, .18])
barricaded.pre = lambda h: dict(bed=("flipped", "bare"), beds="queens", mess=16, win="boards", case=False, lamp=False)


@story
def lived_in(h, o, c):
    h.putm(o, "garden", 2.1, 8.25, 0, c["lv"], n=4, alive=.8); h.putm(o, "water_jugs", .4, 8.5, 90, c["lv"], n=5); h.putm(o, "pinned", c["W"] - .09, 6.9, 90, c["lv"], n=9, w=1.0, string=False)
    h.putm(o, "bottles_on", .32, 5.9, 0, c["lv"], n=5, rad=.16, up=.78); h.putm(o, "rug", 1.4, 4.4, 0, c["lv"], w=1.2, d=2.0, mat="carpet_lattice")
lived_in.pre = lambda h: dict(bed="slept", beds="king", mess=5, win="half", light=[1.0, .86, .62], lounge=False, drape={"shut": .12})


@story
def bride(h, o, c):
    h.putm(o, "dress", c["W"] - .08, 7.6, 90, c["lv"]); h.putm(o, "cake", .36, 6.1, 0, c["lv"], up=.78); h.putm(o, "balloons", 1.5, 4.0, 0, c["lv"], n=9); h.putm(o, "bottles_on", 1.5, 7.4, 0, c["lv"], n=8, rad=.4); h.putm(o, "candles", .36, 4.2, 0, c["lv"], n=8, rad=.2, up=.78, lit=.6)
bride.pre = lambda h: dict(bed="made", beds="king", mess=6, tv="on", lounge=False)


@story
def newlyweds(h, o, c):
    h.putm(o, "skeleton", c["W"] - 1.25, 5.42, 90, c["lv"], pose="bed", shirt=[.10, .10, .11], trousers=[.10, .10, .11], up=.64); h.putm(o, "skeleton", c["W"] - 1.25, 4.58, 90, c["lv"], pose="bed", shirt=[.70, .67, .60], trousers=[.70, .67, .60], up=.64)
    h.putm(o, "bottles_on", c["W"] - .4, 6.3, 0, c["lv"], n=3, rad=.12, up=.57); h.putm(o, "balloons", 1.3, 7.4, 0, c["lv"], n=5); h.putm(o, "candles", 1.2, 5.0, 0, c["lv"], n=14, rad=.6, ring=False, lit=.0)
newlyweds.pre = lambda h: dict(bed="made", beds="king", mess=0, tv="on", win="drawn", shut=.95, e=.9)


@story
def flooded(h, o, c):
    a, b = h.at(o, .1, .1), h.at(o, c["W"] - .1, c["D"] - .16); h.put("flood", 0, 0, 0, c["lv"], rect=[round(min(a[0], b[0]), 2), round(min(a[1], b[1]), 2), round(max(a[0], b[0]), 2), round(max(a[1], b[1]), 2)])
    for u, v, y in ((.095, 6.8, 270), (c["W"] - .095, 7.5, 90), (c["W"] - .095, 3.1, 90)): h.putm(o, "wall_mark", u, v, y, c["lv"], y=1.3, w=2.2, cell=h.R.choice([14, 0, 14]))
flooded.pre = lambda h: dict(bed="soaked", mess=0, win="broken", light=[.62, .84, .74], e=.9, tv="floor", ropt={"wall": [.42, .44, .34]})


@story
def burned(h, o, c):
    a, b = h.at(o, .02, c["B"]), h.at(o, c["W"] - .02, c["D"] - .1); h.put("burnt", 0, 0, 0, c["lv"], rect=[round(min(a[0], b[0]), 2), round(min(a[1], b[1]), 2), round(max(a[0], b[0]), 2), round(max(a[1], b[1]), 2)], h=2.72)
    h.putm(o, "skeleton", 1.1, 3.4, 150, c["lv"], pose="floor", shirt=[.05, .045, .04], trousers=[.05, .045, .04])
burned.pre = lambda h: dict(base=False, case=False, bath=True, mess=0, win="broken", light=[1.0, .66, .40], e=.8, drape={"shut": 0.0, "torn": True}, loot=False)


@story
def nest(h, o, c): h.putm(o, "nest", 2.0, 6.3, 0, c["lv"], rad=1.35); h.putm(o, "stain", 1.0, 3.2, 0, c["lv"], w=1.7, cell=2); h.putm(o, "wall_mark", .1, 6.0, 270, c["lv"], y=1.4, w=1.6, cell=3); h.spawnm(o, "n%s" % c["no"], h.R.choice(["zombie_runner", "zombie_shambler", "zombie_spitter"]), 1.5, 4.4, c["lv"])
nest.pre = lambda h: dict(base=False, case=False, mess=22, win="broken", light=[.9, .62, .40], e=.8, drape={"shut": .3, "torn": True})


@story
def hoard(h, o, c):
    for i, (u, v) in enumerate(((.5, 4.0), (.5, 5.2), (.5, 6.4), (2.0, 8.3), (3.3, 8.2), (3.5, 6.9))): h.putm(o, "cartons" if i % 2 else "crates_mil", u, v, 270 if u < 1 else 0, c["lv"], **({} if i % 2 else {"at": [[0, 0, 0], [.1, .62, 0]]}))
    h.putm(o, "water_jugs", 2.2, 3.2, 0, c["lv"], n=12); h.putm(o, "mattress", c["W"] - 1.2, 4.8, 90, c["lv"]); h.lootm(o, "r%s_h" % c["no"], "Footlocker", "raider_stash", 2.2, 6.4, [.9, .5, .5], c["lv"], 20)
hoard.pre = lambda h: dict(base=False, case=False, mess=14, win="boards", light=[1.0, .78, .48])


@story
def swans(h, o, c):
    h.putm(o, "towel_swans", c["W"] - 1.2, 3.2, 90, c["lv"], n=24, row=8, gap=.26, up=.68); h.putm(o, "towel_swans", 1.3, 3.0, 90, c["lv"], n=66, row=6, gap=.30); h.putm(o, "towel_swans", .36, 3.9, 0, c["lv"], n=9, row=1, gap=.24, up=.78); h.putm(o, "hk_cart", 3.6, 7.9, 88, c["lv"]); h.putm(o, "skeleton", 2.4, 8.2, 200, c["lv"], pose="sit", shirt=[.40, .44, .50])
swans.pre = lambda h: dict(bed="made", beds="king", mess=0, tv="on", win="sheer", light=[1.0, .90, .72], e=1.5, lounge=False)


@story
def sickroom(h, o, c):
    for v in (4.2, 6.4): h.putm(o, "drip", 1.7, v, 0, c["lv"])
    h.putm(o, "bottles_on", c["W"] - .4, 5.15, 0, c["lv"], n=9, rad=.14, up=.57, kind="pills"); h.putm(o, "bottles_on", .34, 5.6, 0, c["lv"], n=16, rad=.2, up=.78, kind="pills"); h.putm(o, "skeleton", c["W"] - 1.3, 3.95, 90, c["lv"], pose="bed", shirt=[.52, .60, .60], trousers=[.52, .60, .60], up=.64); h.putm(o, "bin", c["W"] - .4, 8.0, 0, c["lv"]); h.putm(o, "stain", 1.5, 5.2, 0, c["lv"], w=1.2, cell=0)
    h.putm(o, "pinned", .09, 7.7, 270, c["lv"], n=8, w=.9, string=False); h.lootm(o, "r%s_m" % c["no"], "Medicine Box", "place_ward", .9, 8.5, [.5, .35, .35], c["lv"], 90)
sickroom.pre = lambda h: dict(bed=("slept", "soaked"), beds="queens", mess=8, win="sheer", light=[.86, 1.0, .86])


@story
def listener(h, o, c):
    h.putm(o, "radio_desk", 1.4, 8.35, 0, c["lv"]); h.putm(o, "pinned", c["W"] - .09, 6.6, 90, c["lv"], n=26, w=2.4, h=1.2); h.putm(o, "mattress", 3.1, 4.2, 0, c["lv"]); h.putm(o, "painted", .09, 7.4, 270, c["lv"], text="IT COUNTS BACK", size=.24, y=1.75, ink=[.36, .05, .04])
listener.pre = lambda h: dict(base=False, tv="floor", mess=16, win="half", light=[.72, .95, .82])


@story
def den(h, o, c):
    h.putm(o, "tent_sheet", 1.7, 7.5, 12, c["lv"]); h.putm(o, "crib", 3.4, 8.3, 0, c["lv"]); h.putm(o, "pinned", .09, 7.6, 270, c["lv"], n=12, w=1.6, h=.6, y=.9, string=False); h.putm(o, "candles", 1.7, 6.5, 0, c["lv"], n=4, rad=.2); h.putm(o, "painted", .09, 7.3, 270, c["lv"], text="NO ZOMBYS", size=.20, y=1.5, ink=[.12, .22, .42])
den.pre = lambda h: dict(bed=("slept", "made"), beds="queens", mess=10, win="drawn", tv="on")


@story
def shrine(h, o, c):
    h.putm(o, "tv_shrine", 2.1, c["D"] - .7, 0, c["lv"]); h.putm(o, "candles", 2.1, 7.3, 0, c["lv"], n=26, rad=.95, ring=True, lit=.5)
    for i, (u, v) in enumerate(((1.4, 5.6), (2.8, 5.7), (2.1, 5.1))): h.putm(o, "skeleton", u, v, 180, c["lv"], pose="sit", shirt=[[.40, .20, .16], [.22, .30, .24], [.36, .34, .42]][i])
    h.putm(o, "mess", 2, 4, 0, c["lv"], rad=1.4, n=16)
shrine.pre = lambda h: dict(base=False, case=False, mess=0, win="drawn", shut=.9, light=[.70, .80, .74], e=.7)


@story
def still(h, o, c):
    h.putm(o, "still", 1.6, 7.9, 0, c["lv"]); h.putm(o, "bottles_on", 2.2, 7.0, 0, c["lv"], n=22, rad=.7); h.putm(o, "cartons", 3.4, 8.2, 0, c["lv"]); h.putm(o, "skeleton", 1.2, 5.9, 60, c["lv"], pose="floor", shirt=[.30, .34, .22]); h.putm(o, "painted", .09, 7.6, 270, c["lv"], text="BATHTUB RESERVE", size=.17, y=1.8, ink=[.12, .11, .10])
still.pre = lambda h: dict(bed="bare", beds="king", mess=14, win="half", lounge=False, bath=True)


@story
def chess(h, o, c):
    h.putm(o, "table", 2.0, 7.7, 0, c["lv"], w=.8, d=.8, n=2, down=0.0, chair="bent"); h.putm(o, "chess", 2.0, 7.7, 0, c["lv"], up=.745); h.putm(o, "skeleton", 2.0, 8.42, 0, c["lv"], pose="chair", shirt=[.24, .28, .40]); h.putm(o, "skeleton", 2.0, 6.98, 180, c["lv"], pose="chair", shirt=[.42, .32, .20]); h.putm(o, "tally", .1, 7.7, 270, c["lv"], n=48, y=1.75, row=3)
chess.pre = lambda h: dict(bed="slept", beds="queens", mess=4, win="sheer", lounge=False)


@story
def room_service(h, o, c):
    for i, (u, v) in enumerate(((3.5, 7.9), (2.5, 8.2), (2.4, 2.95), (3.6, 6.9))): h.putm(o, "service_cart", u, v, [10, 80, 40, 160][i], c["lv"])
    h.putm(o, "skeleton", c["W"] - 1.2, 5.0, 90, c["lv"], pose="bed", shirt=[.66, .63, .55], trousers=[.66, .63, .55], up=.66)
room_service.pre = lambda h: dict(bed="slept", beds="king", mess=12, tv="on", lounge=False, win="drawn")


@story
def boardroom(h, o, c):
    h.putm(o, "pinned", c["W"] - .09, 5.5, 90, c["lv"], n=40, w=4.4, h=1.4); h.putm(o, "sort_desk", 1.9, 6.3, 0, c["lv"]); h.putm(o, "candles", 1.0, 8.0, 0, c["lv"], n=6, rad=.2); h.putm(o, "painted", c["W"] - .09, 5.5, 90, c["lv"], text="WHO COUNTS THE COUNTERS", size=.20, y=2.42, ink=[.42, .06, .05])
boardroom.pre = lambda h: dict(base=False, mess=10, win="drawn", shut=1.0)


@story
def clean_shirt(h, o, c):
    h.putm(o, "suit_mask", c["W"] - .1, 7.2, 90, c["lv"]); h.putm(o, "suit_mask", c["W"] - .1, 7.9, 90, c["lv"], mask=False); h.putm(o, "crates_mil", 1.3, 8.3, 0, c["lv"], words=["SITE 3 / LISTS", "SITE 3 / LISTS", "BANDS, YELLOW"]); h.putm(o, "papers", .4, 5.8, 0, c["lv"], n=5, rad=.1, up=.78)
clean_shirt.pre = lambda h: dict(bed="made", beds="king", mess=0, tv="on", win="drawn", light=[.92, .98, 1.0], e=1.5, lounge=False)


@story
def gambler(h, o, c):
    h.putm(o, "table", 2.8, 7.5, 0, c["lv"], rad=.55, n=2, chair="bent", down=.3); h.putm(o, "cards_on", 2.8, 7.5, 0, c["lv"], up=.745); h.putm(o, "bottles_on", 1.2, 7.9, 0, c["lv"], n=9, rad=.4); h.putm(o, "skeleton", 2.8, 8.3, 0, c["lv"], pose="chair", shirt=[.40, .16, .14]); h.lootm(o, "r%s_g" % c["no"], "Cash Box", "hotel_gambler", 1.2, 8.5, [.45, .3, .35], c["lv"], 10)
gambler.pre = lambda h: dict(bed="slept", beds="king", mess=12, lounge=False, win="half")


@story
def sniper(h, o, c):
    h.putm(o, "sandbags", 1.1, 7.9, 90, c["lv"], w=2.0, rows=3); h.putm(o, "bedroll", 3.0, 6.4, 80, c["lv"]); h.putm(o, "ammo", 1.4, 7.2, 20, c["lv"]); h.putm(o, "ammo", 2.4, 7.4, -30, c["lv"]); h.putm(o, "tally", .1, 6.6, 270, c["lv"], n=37, y=1.6); h.lootm(o, "r%s_s" % c["no"], "Ammo Crate", "raider_ammo", 3.6, 8.3, [.7, .45, .45], c["lv"], 0)
sniper.pre = lambda h: dict(base=False, case=False, mess=16, win="broken", drape={"shut": .1, "torn": True})


@story
def packed(h, o, c):
    h.putm(o, "suitcase", 1.3, 3.5, 20, c["lv"], open=False); h.putm(o, "suitcase", 1.7, 3.9, 70, c["lv"], open=False, color=[.18, .24, .34]); h.putm(o, "luggage_cart", 1.2, 7.8, 80, c["lv"], full=True); h.putm(o, "bands", .34, 5.7, 0, c["lv"], up=.78)
packed.pre = lambda h: dict(bed=("made", "slept"), mess=2, tv="on", win="drawn")


@story
def tunnel(h, o, c):  # a way knocked through to the next room (its partner has the same hole in its own wall list)
    h.putm(o, "mess", 1.5, 6.6, 0, c["lv"], rad=1.2, n=20); h.putm(o, "crate", 1.0, 8.2, 12, c["lv"]); h.putm(o, "mattress", 1.5, 7.2, 90, c["lv"])
tunnel.pre = lambda h: dict(bed="bare", mess=12, win="boards", case=False)


# --- corridors --------------------------------------------------------------------------------------------------------
def hall_dress(h, axis, a, b, mid, lv, cw, n=6, colors=None):
    """Lamps every 7 m and the leftovers of five years along a corridor from a to b (its middle at mid)."""
    R = h.R; L = b - a; P = lambda s, q: (s, mid + q) if axis == "x" else (mid + q, s); base = 0 if axis == "x" else 90
    for i in range(max(1, round(L / 7.5))): x, z = P(a + L * (i + .5) / max(1, round(L / 7.5)), 0); h.lamp(x, 2.35, z, (colors or [1.0, .90, .72]), 1.5, 8.0, lv)
    for i in range(n):
        x, z = P(a + L * (i + R.random()) / n, R.uniform(-.4, .4)); k = R.choice(["mess", "mess", "stain", "papers", "suitcase", "stain", "mess", "tray"])
        if k == "mess": h.put("mess", x, z, 0, lv, rad=.8, n=R.randint(6, 16))
        elif k == "stain": h.put("stain", x, z, 0, lv, w=round(R.uniform(1.0, 1.9), 1), cell=R.choice([2, 13, 0, 14, 13]))
        elif k == "papers": h.put("papers", x, z, 0, lv, n=9, rad=.6)
        elif k == "suitcase": x, z = P(a + L * (i + R.random()) / n, (cw / 2 - .35) * R.choice([-1, 1])); h.put("suitcase", x, z, base + R.randint(-20, 20), lv, open=R.random() < .5, color=R.choice([[.34, .22, .14], [.20, .26, .34], [.40, .14, .12]]))
        else: x, z = P(a + L * (i + .5) / n, -(cw / 2 - .3)); h.put("tray_out", x, z, base, lv)
    for i in range(max(2, n // 2)): x, z = P(a + L * R.random(), -cw / 2 + .092); h.put("wall_mark", x, z, base + 180, lv, y=round(R.uniform(1.0, 1.7), 2), w=round(R.uniform(.8, 1.6), 1), cell=R.choice([1, 14, 5, 4, 3]))


def wing(h, axis, first, n, zc, cw, W, D, lv, base, opens, skip=(), S=None, hall="h_hall", ends=(None, None), dress=6):
    """One storey of a wing: the corridor, and for every module a room that can be entered (opens[(side, i)] = (story, options)), a shut one, or nothing (skip: stairs, lifts ...).
    base = {side: number of module 0}; numbers run on along the corridor."""
    a, b = first, first + n * W
    for side in (-1, 1):
        for i, o in enumerate(h.modules(axis, side, first, n, zc, cw, W, D)):
            if (side, i) in skip: continue
            no = "%d%02d" % (lv + 1, base[side] + i)
            if (side, i) in opens: st, kw = opens[(side, i)]; guest(h, o, no, lv, D, st, S, **kw)
            else: h.wallm(o, 0, 0, W, 0, [], lv); closed(h, o, no, lv, D, S)
    q = (a if ends[0] is None else ends[0], b if ends[1] is None else ends[1])
    if not hall: return
    (h.room(q[0], zc - cw / 2, q[1], zc + cw / 2, hall, lv) if axis == "x" else h.room(zc - cw / 2, q[0], zc + cw / 2, q[1], hall, lv))
    hall_dress(h, axis, q[0], q[1], zc, lv, cw, dress)


def stair(h, o, D, levels, roof=False, locks={}, exit=None, junk=()):
    """Two flights a storey in one module, landing at the corridor, doors 1.5 m wide; roof = the last flight goes on to the roof; locks {level: key item} = that storey's door is a locked one."""
    W = o[4]
    for lv in range(levels):
        last = lv == levels - 1 and not roof; up = LV(h, lv + 1); rise = up - LV(h, lv); way = 1 if o[2] in (0, 270) else -1
        if lv in locks:
            h.wallm(o, 0, 0, W, 0, [[W / 2, 1.5, "none", {"y1": 2.15}]], lv); x, z = h.at(o, W / 2 - .75 if not o[3] else W / 2 + .75, 0); h.door("stair_%d" % lv, x, z, o[2], 1.5, lv, name="Floor %d" % (lv + 1), key=locks[lv], kind="steel", color=[.36, .34, .31], h=2.15)
        else: h.wallm(o, 0, 0, W, 0, [[W / 2, 1.5, "swing", {"way": way, "color": [.40, .38, .34], "window": True}]], lv)
        h.wallm(o, 0, 0, 0, D, lv=lv); h.wallm(o, W, 0, W, D, lv=lv)
        h.roomm(o, 0, 0, W, D, "stair", lv, top=rise - (.3 if last else 0), well=not last)
        if not last:
            h.putm(o, "stairs_in", W / 2, 0, 0, lv, rise=round(rise, 3), w=W, d=D, no=lv + 1, mir=o[3], junk=1 if lv in junk else 0); a, b = h.at(o, .08, 1.7), h.at(o, W - .08, D - .15); h.well(lv + 1 if lv + 1 < h.n else 99, a[0], a[1], b[0], b[1])
        h.lampm(o, W / 2, 2.5, .9, [1.0, .88, .68], .9, 6.0, lv)
    if roof: x, z = h.at(o, W / 2, D / 2); h.out("stair_head", x, z, o[2], w=W, d=D, up=h.top)


def LV(h, i): return h.LV[i] if i < h.n else h.top
