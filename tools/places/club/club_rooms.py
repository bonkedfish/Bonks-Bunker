"""club_rooms.py - D-227 what stands in the rooms of the Kearney Country Club: furniture, lamps, loot, people, doors (used by club_plan.py, frame of club_house_plan.py). The members who hold
the house keep it up: rugs, silver, flowers, and a list of everybody they turned away. Words to the notes: club_words.py. on() / at() as in regional_rooms.py."""
from regional_rooms import Set
GREEN, RED, BLUE, CREAM = [.13, .27, .18], [.40, .11, .09], [.16, .22, .34], [.62, .57, .44]
WARM, LOW, FIRE, COOL = (1.0, .84, .58), (1.0, .72, .42), (1.0, .56, .26), (.90, .96, 1.0)
MEMBERS = ["CHAIRMAN PRO TEM", "TREASURER", "GREENS COMMITTEE", "HOUSE COMMITTEE", "MEMBER, GOOD STANDING", "MEMBER, POOR LOSER", "SHOT 71", "SHOT 3 MEN", "HOLE IN ONE, NO WITNESS LEFT", "PAST CHAIRMAN", "PAST CHAIRMAN (LATE)", "LADIES' CHAMPION"]
_n = [0]


def portrait(s, room, side, t, w=.8, y=1.8, **o):
    i = _n[0]; _n[0] += 1
    s.on(room, side, t, "club_portrait", print="member_%d" % (i % 8), text=MEMBERS[i % len(MEMBERS)], w=w, y=y, **o)


def ground(s):
    on, at, lamp, box, foe = s.on, s.at, s.lamp, s.box, s.foe
    # foyer: silver, flowers, and the guest book
    on("foyer", "w", 2.0, "club_trophies", w=2.4, text="CLUB CHAMPIONS", broken=1); on("foyer", "e", 1.9, "club_trophies", w=2.4, text="MEMBER GUEST")
    at("foyer", 4.0, 4.6, "rug", 0, w=4.2, d=3.0, color=GREEN); at("foyer", 4.0, 4.5, "club_round", 0); at("foyer", 4.0, 4.5, "club_ledger", 12, y=.80)
    on("foyer", "w", 7.4, "club_wing", .5, 0, color=RED); on("foyer", "e", 7.6, "club_wing", .5, 0, color=RED); portrait(s, "foyer", "w", 7.3, .9, 2.0); portrait(s, "foyer", "e", 7.6, .9, 2.0)
    at("foyer", 1.0, 9.3, "club_urn", size=.8); at("foyer", 7.0, 9.3, "club_urn", size=.8); at("foyer", 4.0, 4.5, "chandelier", y=2.55, ceil=3.18, tilt=3)
    lamp("foyer", 4.0, 4.6, WARM, 2.2, 9, y=2.3); lamp("foyer", 1.4, 2.0, WARM, .8, 3.6, y=1.9); lamp("foyer", 6.6, 2.0, WARM, .8, 3.6, y=1.9)
    box("foyer", "case", "Trophy Case", "club_silver", .5, 3.55, [.5, .9, .5], 90); foe("foyer", "door1", "kcc_member", 2.4, 6.6, 180); foe("foyer", "door2", "kcc_enforcer", 5.8, 7.0, 180)
    # cloak room: whatever the applicants gave up at the door
    on("cloak", "w", 1.9, "club_coats", w=3.0); on("cloak", "e", 1.6, "club_coats", w=2.6); on("cloak", "e", 8.0, "club_shelf", w=2.0, h=2.2, full=.2); at("cloak", 2.6, 7.6, "bag_heap", 20, n=9); at("cloak", 2.4, 5.0, "suitcase", 40); at("cloak", 1.0, 8.8, "suitcase", 100)
    on("cloak", "w", 7.4, "club_board", lines="CHECK|WEAPONS|HOPE|DENIM", w=1.1, h=1.2, foot=0, y=1.75, size=.2); lamp("cloak", 2.5, 4.0, WARM, 1.3, 7); box("cloak", "lost", "Checked Belongings", "place_lost", 3.9, 9.3, [1.0, .6, .6], 0, kind="bag"); box("cloak", "coats", "Members' Blazers", "place_clothes", .75, 4.4, [.6, 1.0, .5], 90)
    # applicants: the longest list in Kearney
    for i, t in enumerate((.9, 1.7, 2.5)): on("waiting", "e", t, "chair", .42, 0, kind="vinyl", color=GREEN)
    on("waiting", "e", 1.7, "skeleton", .42, pose="sit", hat=True); on("waiting", "e", .9, "skeleton", .42, pose="sit")
    for t in (6.8, 7.6, 8.4, 9.2): on("waiting", "e", t, "chair", .42, 0, kind="vinyl", color=GREEN)
    on("waiting", "e", 8.4, "skeleton", .42, pose="sit"); on("waiting", "w", 8.0, "club_desk", .9, 0, w=1.5); on("waiting", "w", 8.0, "chair", .35, 180, kind="vinyl", color=RED)
    on("waiting", "n", 2.5, "club_word", text="NOW SERVING", y=2.35, size=.16, ink=[.30, .24, .14]); on("waiting", "n", 2.5, "club_word", text="3", y=1.75, size=.62, ink=[.45, .10, .08]); on("waiting", "w", 2.2, "notice", print="sign_seated", w=.5); on("waiting", "w", 1.2, "plant", .5)
    at("waiting", 2.3, 3.4, "papers", rad=1.0, n=30); at("waiting", 3.9, 3.6, "low_table", 0); at("waiting", 2.6, 8.8, "mess", rad=1.2, n=12); lamp("waiting", 2.6, 5.0, COOL, 1.2, 7); box("waiting", "purse", "Applicant No. 4's Bag", "place_lost", 4.3, 5.4, [.4, .3, .3], 90, kind="bag"); foe("waiting", "clerk", "kcc_member", 1.6, 7.0, 0)
    # the secretary
    at("office", 2.7, 4.4, "club_desk", 180, w=1.9); at("office", 2.7, 3.4, "club_wing", 180, color=RED); on("office", "n", 2.0, "club_shelf", w=2.4); on("office", "s", 3.8, "file_row", n=4); on("office", "w", 1.0, "club_shelf", w=1.2, h=2.2); portrait(s, "office", "n", 4.1, .7)
    at("office", 2.4, 6.2, "arm_chair", 0); at("office", 2.6, 5.4, "papers", rad=1.1, n=26); lamp("office", 2.6, 4.2, WARM, 1.5, 7); box("office", "safe", "Secretary's Safe", "place_safe", .55, 6.95, [.7, .9, .6], 180); box("office", "desk", "Desk Drawers", "club_office", 3.55, 3.8, [.4, .6, .4], 180); foe("office", "sec", "kcc_member", 1.4, 5.6, 90)
    # stair hall
    s.pieces.append(["club_stair", -17.95, -6.9, 90, {"run": 5.6, "y": 3.48, "w": 1.92, "sides": [1.0], "grand": True, "carpet": [.36, .10, .09]}])
    on("stairhall", "e", 1.2, "club_portrait", print="member_0", text="THE CHAIRMAN", w=1.2, y=1.95); on("stairhall", "e", 6.3, "club_bench", .3, w=1.6, color=RED); at("stairhall", 4.8, 3.8, "rug", 90, w=4.4, d=2.4, color=RED); lamp("stairhall", 4.4, 3.8, WARM, 1.9, 9, y=4.6)
    s.pieces.append(["chandelier", -15.6, -9.4, 0, {"y": 5.0, "ceil": 6.58, "lv": 0, "zone": "s"}]); at("stairhall", 7.2, 7.0, "plant")
    # the nineteenth hole
    on("bar", "n", 3.5, "bar_back", w=5.4, full=.7, wood=[.30, .19, .12]); on("bar", "n", 3.5, "bar_front", 1.75, w=5.4, wood=[.30, .19, .12], mat="wood", face=[.36, .23, .15], top=[.26, .20, .16])
    on("bar", "s", 2.5, "club_hearth", w=2.7, lit=True); at("bar", 1.2, 5.3, "club_wing", -60, color=RED); at("bar", 3.9, 5.4, "club_wing", 60, color=RED); at("bar", 2.5, 4.9, "low_table", 0); at("bar", 2.5, 5.2, "rug", 0, w=3.2, d=2.2, color=GREEN)
    at("bar", 8.0, 4.7, "club_cards", 12, n=4); at("bar", 10.4, 1.9, "club_cards", 40, n=4); at("bar", 6.2, 6.4, "high_table", 0)
    portrait(s, "bar", "w", 1.4, .7, 2.05); portrait(s, "bar", "e", 1.6, .8, 2.05); on("bar", "e", 6.7, "tv", y=2.2); on("bar", "n", 9.9, "club_word", text="WHAT HAPPENS ON 19 STAYS ON 19", y=2.42, size=.15, w=2.6, ink=[.66, .52, .26]); at("bar", 5.6, 3.6, "mess", rad=1.6, n=14)
    lamp("bar", 3.5, 2.2, LOW, 1.7, 7, y=2.6); lamp("bar", 8.2, 4.4, WARM, 1.6, 7, y=2.5); lamp("bar", 2.5, 6.0, FIRE, 1.6, 5.5, y=.8)
    for x in (2.0, 3.5, 5.0): at("bar", x, 1.95, "pendant", y=2.15, ceil=3.18)
    box("bar", "shelf", "Top Shelf", "club_bar", 5.75, .5, [.5, .9, .5]); box("bar", "till", "Bar Till", "bar_register", 1.0, 1.9, [.4, .3, .4], 180, y=1.10); foe("bar", "bar1", "kcc_member", 3.0, 3.6, 0); foe("bar", "bar2", "kcc_member", 9.2, 3.4, 90); foe("bar", "bar3", "kcc_enforcer", 6.6, 5.4, 180)
    # dining room: laid for a dinner that is still on
    for x, z, n in ((1.6, 1.7, 5), (7.5, 1.4, 4), (7.4, 6.2, 5)): at("dining", x, z, "banquet", x * 40 % 360, rad=.72, n=n, cloth=[.70, .67, .58], color=GREEN, missing=.0, down=.08)
    on("dining", "s", 1.7, "buffet_bar", w=2.4, wood=[.34, .21, .13]); at("dining", 4.5, 3.8, "chandelier", y=2.5, ceil=3.18); portrait(s, "dining", "e", 1.0, .7, 2.0); portrait(s, "dining", "w", 1.6, .7, 2.0); portrait(s, "dining", "e", 6.4, .7, 2.0)
    at("dining", 4.4, 5.8, "host", 180); lamp("dining", 4.5, 3.8, WARM, 1.9, 8, y=2.4); box("dining", "silver", "Silver Drawer", "club_silver", 1.0, 3.35, [.9, .9, .45], 90); foe("dining", "din1", "kcc_member", 5.4, 5.4, 0); foe("dining", "din2", "kcc_caddie", 3.6, 2.4, 180)
    # corridor
    for x, y in ((3.0, 0), (12.5, 0), (24.2, 0)): at("cor", x, 1.5, "rug", 0, w=5.0, d=1.5, color=GREEN)
    for t, sd in ((2.4, "s"), (10.4, "n"), (17.6, "s"), (18.4, "n"), (24.5, "n")): portrait(s, "cor", sd, t, .75, 1.9)
    on("cor", "n", 14.0, "club_bench", .32, w=1.5); on("cor", "s", 12.1, "club_trophies", w=1.2, text="LOST BALLS, FOUND"); on("cor", "w", 1.5, "club_mirror", w=.9, h=1.3, y=1.6); on("cor", "n", 20.5, "club_bust", .3)
    for x in (4.0, 13.0, 22.0, 30.0): lamp("cor", x, 1.5, WARM, 1.1, 7, y=2.7)
    foe("cor", "cor1", "kcc_member", 8.0, 1.5, 90); foe("cor", "cor2", "kcc_enforcer", 27.0, 1.5, 270); at("cor", 20.0, 1.6, "stain", w=1.8, cell=2)
    # pro shop
    at("proshop", 6.8, 5.0, "counter", 90, w=2.4, regs=[.4], front=["wood", [.44, .30, .19]]); on("proshop", "e", 3.0, "club_clubs", w=4.4); on("proshop", "s", 1.7, "club_visors", w=2.4); on("proshop", "n", 1.3, "club_bags", .1, n=5); at("proshop", 2.6, 4.2, "club_putters", 0)
    at("proshop", 4.6, 2.6, "clothes", 0, w=1.6); at("proshop", 4.4, 4.6, "dummy", 160, pose="stand", color=RED, hat=True); at("proshop", 5.2, 4.0, "club_balls", rad=1.6, n=40); at("proshop", 3.4, 3.0, "rug", 90, w=3.0, d=2.0, color=GREEN)
    lamp("proshop", 3.0, 3.4, WARM, 1.5, 8); lamp("proshop", 7.2, 4.4, WARM, 1.1, 6); box("proshop", "till", "Pro Shop Till", "bar_register", 6.8, 4.3, [.4, .3, .4], 90, y=1.06); box("proshop", "stock", "Pro Shop Stock", "club_pro", 8.3, 6.6, [.9, 1.0, .6], 90); box("proshop", "case", "Ball Display", "club_pro", 5.6, .45, [1.0, .9, .5]); foe("proshop", "pro", "kcc_member", 7.8, 5.2, 270)
    # gentlemen
    on("men", "w", 3.2, "club_lockers", n=12, names=["TILLER", "OAKES", "PAST DUE", "HASK", "VACANT", "BRIGG", "DECEASED", "DECEASED", "PELL", "M. OAKES", "VACANT", "THE LATE"]); on("men", "n", 4.4, "club_lockers", n=8, **{"from": 13}); at("men", 3.6, 3.6, "club_bench", 90, w=2.4)
    at("men", 5.2, 4.0, "club_wing", -70, color=GREEN); on("men", "e", 3.9, "club_mirror", w=.8, h=1.0); at("men", 3.0, 4.8, "stain", w=1.6, cell=2); lamp("men", 3.4, 3.8, WARM, 1.5, 8); box("men", "l1", "Locker 7", "club_locker", .6, 6.75, [.5, 1.9, .5], 90, kind="locker"); box("men", "l2", "Golf Bag", "club_locker", 6.4, 1.0, [.5, .9, .4], 0, kind="bag"); foe("men", "men1", "kcc_member", 4.6, 5.6, 0)
    on("showers", "e", 1.75, "club_showers", n=3); lamp("showers", 1.2, 1.8, COOL, .9, 5); at("showers", 1.0, 2.6, "stain", w=1.4, cell=2)
    on("sauna", "e", 2.0, "club_sauna", w=3.6, stove_x=-1.35, stove_z=-2.3); lamp("sauna", 1.4, 2.0, FIRE, 1.2, 4.5, y=2.1); on("sauna", "e", 1.4, "skeleton", .45, up=.46, pose="sit"); box("sauna", "bucket", "Sauna Bucket", "club_locker", .5, 3.6, [.35, .35, .35], 0)
    # ladies
    on("women", "w", 3.2, "club_lockers", n=10, color=[.62, .52, .44], names=["VOSS", "D. VOSS", "HASK", "CHAMPION", "RUNNER UP", "VACANT", "L. TILLER", "THE EX", "BRIGG", "NO."]); on("women", "e", 2.2, "club_mirror", w=2.0, h=.9, y=1.55); on("women", "e", 2.2, "sinks", .03, n=3)
    at("women", 3.2, 3.4, "club_bench", 90, w=2.0, color=[.48, .24, .24]); at("women", 4.6, 5.8, "club_wing", -40, color=[.48, .24, .24]); on("women", "n", 4.2, "stalls", .75, n=2, out=1); lamp("women", 3.0, 3.4, WARM, 1.4, 8); box("women", "l1", "Champion's Locker", "club_locker", .6, 6.4, [.5, 1.9, .5], 90, kind="locker"); foe("women", "lad", "kcc_member", 3.8, 4.8, 180)
    # kitchen: dinner for twelve
    on("kitchen", "w", 1.6, "griddle", .45); on("kitchen", "w", 4.4, "oven", .45, n=2); on("kitchen", "w", 3.0, "hood", .45, w=4.4, ceil=3.2); at("kitchen", 3.6, 3.2, "prep", 90, w=2.8); on("kitchen", "e", 5.6, "sink3", .4); on("kitchen", "e", 2.9, "rack", .3, w=1.6, fill="cans", full=.6)
    lamp("kitchen", 3.4, 3.6, COOL, 1.7, 9); at("kitchen", 2.6, 5.6, "stain", w=1.6, cell=13); box("kitchen", "fridge", "Walk-in Fridge", "place_kitchen", 6.4, 4.2, [.9, 1.9, .7], 270); box("kitchen", "pantry", "Pantry", "place_kitchen", 1.0, 6.9, [1.2, 1.7, .6], 180); foe("kitchen", "cook", "kcc_caddie", 4.8, 4.6, 180)
    # staff stair: up over down
    s.pieces += [["club_stair", 8.95, -22.2, -90, {"run": 5.2, "y": 3.48, "w": 1.86, "sides": [-1.0, 1.0], "wood": [.42, .33, .24]}], ["club_stair", 8.95, -17.0, 90, {"run": 5.0, "y": -3.52, "w": 1.98, "sides": [1.0], "wood": [.40, .30, .21], "zone": "c"}]]
    lamp("stair_b", 1.0, 1.2, WARM, 1.0, 6, y=2.6)
    ballroom(s)


def ballroom(s):
    """The arena: the chairman's hall. Pillars, tables to hide behind, the stage with his chair, the musicians' balcony with the ball gun."""
    at, on, lamp, box, foe = s.at, s.on, s.lamp, s.box, s.foe
    R = "ballroom"
    s.pieces.append(["club_mezz", 10.09, -15.0, 0, {"w": 8.0, "d": 2.7, "up": 3.48, "zone": "h"}]); s.pieces.append(["club_ball_machine", 11.6, -16.4, -90, {"up": 3.48, "zone": "h", "gun": True}])
    h = {"zone": "h"}
    on(R, "n", 8.4, "stage_low", w=8.6, d=3.4, **h); on(R, "n", 8.4, "club_throne", 1.05, up=.5, **h)
    on(R, "n", 8.4, "club_portrait", print="member_0", text="PRESCOTT LYLE WINTHROP III", w=1.9, y=4.3, roll=0, **h); on(R, "n", 4.0, "club_portrait", print="member_4", text="PAST CHAIRMAN", w=1.0, y=4.0, **h); on(R, "n", 12.6, "club_portrait", print="member_6", text="PAST CHAIRMAN (LATE)", w=1.0, y=4.0, roll=9, **h)
    on(R, "e", 9.0, "club_hearth", w=3.2, top=6.38, fire=1.6, d=.6, **h); at(R, 7.6, 10.4, "club_dance", rad=2.6, **h)
    for x, z in ((4.4, 5.2), (10.2, 5.4), (4.4, 15.6), (10.2, 15.6)): at(R, x, z, "club_pillar", h=6.38, **h)
    for x, z, n, f in ((2.6, 5.6, 6, 0), (12.0, 13.3, 6, 0), (5.6, 13.4, 5, 0), (9.6, 7.8, 0, 1), (6.0, 7.4, 0, 1), (2.6, 12.0, 0, 1)):
        at(R, x, z, "club_tipped" if f else "banquet", (x * 47) % 360, **h, **({} if f else {"rad": .85, "n": n, "cloth": [.70, .67, .58], "color": GREEN, "missing": .1, "down": .15}))
    at(R, 1.9, 2.3, "club_piano", 130, **h); on(R, "e", 15.6, "bar_front", .9, 0, w=2.6, wood=[.30, .19, .12], mat="wood", face=[.36, .23, .15], **h); on(R, "e", 15.6, "bar_back", w=2.6, full=.8, wood=[.30, .19, .12], **h)
    for x, z in ((7.0, 6.0), (7.0, 12.6)): at(R, x, z, "chandelier", y=4.9, ceil=6.38, tilt=4 if z > 9 else 0, **h)
    for a, b in (((.2, 1.0), (13.6, 0, 9.0)), ((.2, 16.8), (13.6, 0, -9.0)), ((.2, 9.0), (13.6, 0, 7.4)), ((.2, 9.0), (13.6, 0, -7.0))): at(R, a[0], a[1], "club_garland", y=5.6, to=[b[0], 5.6, b[2]], **h)
    at(R, 7.6, 16.9, "club_board", lines="MEMBERSHIP DINNER|TONIGHT|AND EVERY NIGHT", w=1.7, h=1.1, foot=.7, size=.2, **h); at(R, 8.8, 11.6, "mess", rad=2.8, n=30, **h); at(R, 7.6, 4.6, "club_balls", rad=2.4, n=50, **h)
    lamp(R, 7.0, 6.0, WARM, 3.2, 12, y=4.6); lamp(R, 7.0, 12.8, WARM, 3.2, 12, y=4.6); lamp(R, 12.4, 9.0, FIRE, 2.0, 7, y=.9); lamp(R, 8.4, 1.8, (1.0, .9, .7), 1.6, 6, y=3.6); lamp(R, 1.4, 9.0, LOW, 1.0, 5, y=2.6)
    box(R, "chest", "The Chairman's Purse", "club_purse", 11.9, 1.1, [1.0, .6, .6], 0, y=.5, kind="crate"); box(R, "bar", "Champagne Bucket", "club_bar", 13.3, 17.2, [.4, .5, .4], 270)
    s.spawns.append(["chairman", "kcc_chairman", 18.4, -19.3, 180, 0]); foe(R, "ball1", "kcc_enforcer", 5.4, 10.4, 0); foe(R, "ball2", "kcc_enforcer", 9.8, 10.8, 0)


def upstairs(s):
    on, at, lamp, box, foe = s.on, s.at, s.lamp, s.box, s.foe
    s.pieces += [["club_rail_in", -13.95, -9.35, 90, {"lv": 1, "w": 6.3}], ["club_rail_in", -15.4, -12.55, 0, {"lv": 1, "w": 2.9}]]
    portrait(s, "landing", "e", 3.6, 1.0, 1.8); portrait(s, "landing", "w", 3.0, 1.1, 1.8); lamp("landing", 7.0, 3.6, WARM, 1.4, 7, y=2.70)
    # the committee: twelve chairs, one box of balls
    at("committee", 6.6, 5.8, "club_council", 0, w=6.6); on("committee", "n", 10.5, "club_hearth", w=2.6, top=2.98, lit=False); at("committee", 6.6, 5.8, "rug", 0, w=8.4, d=4.2, color=RED); at("committee", 6.6, 5.8, "chandelier", y=2.35, ceil=2.98)
    for t in (1.4, 4.6): portrait(s, "committee", "n", t, .95, 1.75)
    portrait(s, "committee", "w", 2.0, .95, 1.75); on("committee", "e", 1.4, "club_shelf", w=1.8); on("committee", "w", 8.6, "club_bench", .3, w=1.4); at("committee", 2.1, 5.8, "chair", -90, kind="vinyl", color=RED)
    lamp("committee", 6.6, 5.8, WARM, 2.2, 9, y=2.10); lamp("committee", 11.4, 2.0, WARM, .9, 5, y=2.00); box("committee", "box", "Committee Petty Cash", "club_committee", 12.3, 8.9, [.7, .7, .5], 270); foe("committee", "com1", "kcc_member", 3.6, 3.4, 90); foe("committee", "com2", "kcc_member", 9.6, 3.2, 270); foe("committee", "com3", "kcc_enforcer", 10.6, 8.6, 0)
    # records: everybody who was told no
    for t in (1.2, 3.8, 6.2): on("archive", "w", t, "club_shelf", w=1.9 if t != 3.8 else 1.0, full=.95) if t != 3.8 else None
    on("archive", "n", 3.0, "file_row", n=6); on("archive", "e", 3.0, "file_row", n=5); at("archive", 2.5, 4.2, "club_desk", 90, w=1.5); at("archive", 2.4, 7.6, "papers", rad=1.5, n=90); on("archive", "s", 3.8, "cartons", .4, n=5); lamp("archive", 2.5, 4.4, WARM, 1.3, 7, y=2.50); box("archive", "files", "Rejected Applications", "club_office", 4.5, 5.4, [.5, 1.2, .6], 270); foe("archive", "arc", "kcc_member", 2.6, 6.2, 180)
    # card room
    at("cards", 1.7, 2.0, "club_cards", 20, n=4); at("cards", 3.2, 5.2, "club_cards", 0, n=4); on("cards", "e", 1.4, "club_shelf", w=1.4); portrait(s, "cards", "e", 3.6, .7, 1.75); on("cards", "s", 1.4, "bar_back", w=1.8, full=.6); lamp("cards", 2.4, 3.4, LOW, 1.7, 7, y=2.10); at("cards", 2.4, 3.6, "mess", rad=1.4, n=14); box("cards", "pot", "The Pot", "club_silver", 4.3, 6.9, [.5, .5, .5], 180); foe("cards", "car1", "kcc_member", 3.8, 2.6, 180)
    # corridor upstairs
    for x in (5.0, 16.0, 26.5): at("cor_u", x, 1.5, "rug", 0, w=5.0, d=1.5, color=RED); lamp("cor_u", x, 1.5, WARM, 1.1, 7, y=2.50)
    for t, sd in ((9.6, "n"), (17.2, "s"), (18.0, "n"), (25.6, "s"), (26.0, "n")): portrait(s, "cor_u", sd, t, .75, 1.75)
    on("cor_u", "n", 6.6, "club_bench", .32, w=1.4); on("cor_u", "s", 21.6, "club_bust", .3); at("cor_u", .7, .8, "luggage_cart", 0); foe("cor_u", "up1", "kcc_enforcer", 12.0, 1.4, 270); foe("cor_u", "up2", "kcc_member", 28.0, 1.5, 270); at("cor_u", 22.4, 1.4, "tray_out", 0)
    # the chairman's rooms
    on("sitting", "e", 5.6, "club_desk", 1.3, 0, w=2.0); on("sitting", "e", 5.6, "club_wing", .45, 0, color=[.10, .10, .12]); on("sitting", "n", 2.4, "club_hearth", w=2.4, top=2.98, lit=True); at("sitting", 1.6, 2.6, "club_wing", 200, color=BLUE); at("sitting", 3.3, 2.7, "club_wing", 160, color=BLUE); at("sitting", 2.4, 2.2, "low_table", 0); at("sitting", 5.4, 4.4, "rug", 0, w=5.0, d=3.2, color=BLUE)
    on("sitting", "n", 8.4, "club_shelf", w=2.4); portrait(s, "sitting", "e", 2.6, 1.0, 1.8); on("sitting", "w", 5.2, "club_trophies", w=2.2, text="PERSONAL BESTS"); at("sitting", 5.6, 4.0, "chandelier", y=2.4, ceil=2.98); lamp("sitting", 5.4, 4.0, WARM, 2.0, 8, y=2.00); lamp("sitting", 2.4, 1.2, FIRE, 1.2, 5, y=0.80)
    box("sitting", "safe", "The Chairman's Safe", "club_committee", 10.4, 7.0, [.7, 1.0, .6], 180); box("sitting", "humidor", "Humidor", "club_bar", 8.4, 3.3, [.5, .4, .4], 0); foe("sitting", "sit", "kcc_enforcer", 6.4, 5.6, 180)
    on("bedroom", "w", 3.0, "club_poster", 1.15, color=RED); on("bedroom", "n", 5.8, "wardrobe", .35); on("bedroom", "s", 2.2, "club_bags", .1, n=4); on("bedroom", "e", 1.6, "club_mirror", w=.9, h=1.6, y=1.35); at("bedroom", 4.2, 3.2, "rug", 90, w=3.4, d=2.2, color=BLUE); at("bedroom", 5.4, 6.6, "club_wing", 30, color=BLUE); portrait(s, "bedroom", "w", 5.6, .8, 1.75)
    lamp("bedroom", 3.6, 3.6, WARM, 1.5, 7, y=2.30); box("bedroom", "night", "Chairman's Nightstand", "club_key", .55, 5.0, [.5, .6, .45], 90)
    on("bath_c", "n", 1.5, "sinks", .03, n=1); on("bath_c", "s", 2.2, "toilet", .4); at("bath_c", 1.0, 6.4, "club_tub", 90); lamp("bath_c", 1.5, 3.6, COOL, 1.0, 6, y=2.40); box("bath_c", "cabinet", "Medicine Cabinet", "place_ward", 2.6, .5, [.5, 1.2, .4], 0)
    suites(s)
    on("linen", "w", 3.6, "rack", .3, w=5.0, fill="linen", full=.7); on("linen", "e", 5.6, "rack", .3, w=2.6, fill="linen", full=.5); at("linen", 3.4, 2.0, "hk_cart", 80); at("linen", 1.9, 1.4, "bedroll", 10, color=GREEN); at("linen", 2.8, 1.6, "bedroll", -8, color=RED); at("linen", 3.7, 4.4, "club_packs", 30); lamp("linen", 2.4, 3.6, WARM, 1.2, 7, y=2.40); box("linen", "caddies", "Caddies' Tip Jar", "club_caddie", 4.2, .6, [.4, .4, .4]); foe("linen", "lin", "kcc_caddie", 2.6, 4.6, 180)
    lamp("stair_bu", 1.0, 1.4, WARM, .9, 6, y=2.40)


def suites(s):
    """Three guest suites: one lived in, one of a member who is no longer one, one kept for an applicant they like."""
    on, at, lamp, box, foe = s.on, s.at, s.lamp, s.box, s.foe
    on("suite1", "w", 5.6, "hbed", 1.05, state="slept", w=1.6, color=GREEN); on("suite1", "n", 5.4, "wardrobe", .35); at("suite1", 4.2, 4.0, "club_wing", 200, color=GREEN); on("suite1", "n", 1.0, "dresser", .3); at("suite1", 3.6, 5.6, "rug", 90, w=2.6, d=1.8, color=RED); portrait(s, "suite1", "w", 2.6, .6, 1.75)
    lamp("suite1", 3.2, 3.6, WARM, 1.4, 7, y=2.30); box("suite1", "case", "Suitcase", "hotel_suitcase", 5.4, 6.6, [.7, .35, .5], 20, kind="bag"); foe("suite1", "su1", "kcc_member", 4.4, 5.2, 90); on("nook1", "e", 2.6, "club_bags", .1, n=3)
    on("suite2", "w", 5.4, "hbed", 1.05, state="bare", w=1.6, color=BLUE); at("suite2", 4.0, 3.6, "papers", rad=1.6, n=60); on("suite2", "n", 4.6, "wardrobe", .35); at("suite2", 5.2, 4.2, "arm_chair", 70); on("suite2", "w", 2.2, "wall_mark", cell=4, w=1.4, y=1.5); lamp("suite2", 3.2, 3.8, LOW, 1.1, 7, y=2.30)
    box("suite2", "wall", "Behind the Wardrobe", "hotel_rare", 1.0, .6, [.6, .5, .4], 0); at("suite2", 1.4, 2.2, "skeleton", 30, pose="lie"); at("nook2", 1.6, 2.4, "suitcase", 40)
    on("suite3", "w", 5.4, "hbed", 1.05, state="made", w=1.6, color=RED); on("suite3", "n", 4.8, "dresser", .3); at("suite3", 4.2, 4.6, "club_cards", 0, n=2, rad=.5); on("suite3", "n", 1.4, "club_coats", w=1.6, full=.9); on("nook3", "e", 2.2, "club_mirror", w=.9, h=1.6, y=1.3); at("suite3", 3.4, 5.8, "rug", 90, w=2.6, d=1.8, color=GREEN); lamp("suite3", 3.2, 3.8, WARM, 1.5, 7, y=2.30); box("suite3", "gift", "Welcome Basket", "club_bar", 5.6, 1.0, [.5, .5, .5]); foe("suite3", "su3", "kcc_caddie", 4.8, 6.4, 0)
    for i in (1, 2, 3):
        r = "bath%d" % i
        on(r, "n", 1.9, "toilet", .42); on(r, "s", 1.0, "sinks", .03, n=1); lamp(r, 1.3, 1.8, COOL, .8, 4.5, y=2.40); at(r, 1.3, 1.8, "stain", w=1.2, cell=2)
    box("bath2", "mirror", "Behind the Mirror", "place_ward", .6, 3.2, [.4, .8, .3], 180)


def cellar(s):
    """Wine, dues, and the way in for whoever does not use the front door."""
    c = {"zone": "c", "up": -3.52}
    P = s.pieces
    P.append(["club_vault", 0, 0, 0, {"zone": "c", "up": -.12, "y": -3.4, "top": -.82, "rooms": [[0, -23.5, 7.86, -16.4, "concrete", [.40, .35, .29]], [7.86, -23.5, 9.94, -16.4, "concrete", [.44, .42, .38]], [0, -16.4, 4.6, -9.95, "concrete", [.40, .39, .36]], [4.6, -16.4, 9.94, -9.95, "plank", [.42, .30, .20]]], "wells": [[7.98, -21.4, 9.92, -17.0]],
              "walls": [["x", -23.5, 0, 9.94, [[2.1, 3.5, 2.12]], 1], ["x", -9.95, 0, 9.94, [], -1], ["z", 0, -23.5, -9.95, [], 1], ["z", 10.14, -23.5, -9.95, [], -1], ["x", -16.4, 0, 7.98, [[1.2, 2.9, 2.1]]], ["x", -16.4, 7.98, 9.94, []], ["z", 7.78, -23.5, -16.4, [[-23.42, -21.3, 2.3]]], ["z", 4.6, -16.4, -9.95, [[-13.9, -12.7, 2.1]]]]}])
    P.append(["club_hatch", 2.8, -23.64, 0, {"up": -.12, "w": 1.6, "run": 5.5, "deep": 3.4, "zone": "c"}])
    q = lambda name, x, z, yaw=0, /, **o: P.append([name, x, z, yaw, {**c, **o}])
    q("club_wine", 4.9, -23.3, 180, w=2.0, full=.55); q("club_wine", .18, -17.9, -90, w=1.4, full=.4); q("club_wine", .18, -20.6, -90, w=3.4, full=.6); q("club_barrels", 5.6, -16.6, 0, n=4); q("club_barrels", 4.2, -19.6, 90, n=2, two=False); q("club_cards", 2.6, -18.9, 10, n=3, rad=.55)
    q("h_boiler", 1.2, -10.9, 180); q("pipe_run", .2, -13.4, -90, w=5.0, n=3, top=2.4); q("cartons", 4.0, -10.6, 20, n=3); q("bunk", 1.0, -13.6, 0); q("club_packs", 3.6, -12.7, 70); q("bedroll", 2.4, -14.6, 80, color=GREEN)
    q("club_shelf", 7.4, -10.1, 0, w=2.6, h=2.1, full=.9); q("rack", 9.7, -12.2, 90, w=3.0, fill="boxes", full=.7); q("club_trophies", 6.4, -16.22, 180, w=2.4, text="DUES IN KIND"); q("club_bags", 9.0, -15.9, 180, n=2); q("ammo", 5.4, -10.6, 20)
    L = lambda x, z, col, e, r: s.lights.append([x, -4.95, z, list(col), e, r, {"lv": 1}])   # lamps of storey 1 shine on the cellar's layer
    L(3.4, -20.2, LOW, 1.4, 8); L(8.9, -22.4, WARM, .8, 5); L(2.2, -13.2, WARM, 1.2, 7); L(7.4, -13.2, LOW, 1.3, 7)
    b = lambda id, name, table, x, z, size, yaw=0, **o: s.loot.append(["cellar_" + id, name, table, x, z, size, yaw, {"y": -3.52, **o}])
    b("wine", "Vintage Crate", "club_bar", 7.2, -18.2, [.9, .6, .6], 20, kind="crate"); b("dues", "The Dues Chest", "club_vault", 7.4, -14.6, [1.3, .8, .7], 0, kind="crate"); b("safe", "Founders' Safe", "club_vault", 9.3, -10.6, [.8, 1.2, .7], 180); b("boots", "Applicants' Boots", "place_clothes", 5.3, -11.8, [.6, .6, .9], 90); b("caddie", "Caddie's Bindle", "club_caddie", 1.0, -15.4, [.5, .35, .4], 0, kind="bag")
    s.door("dues", 4.6, -13.9, -90, 1.2, name="The Dues", key="key_kcc_dues", kind="cage", y=-3.52)
    for id, e, x, z in (("cel1", "kcc_caddie", 5.8, -20.4), ("cel2", "kcc_enforcer", 2.6, -12.6)): s.spawns.append([id, e, x, z, 180, 0, {"y": -3.4}])


def furnish(R, outer):
    _n[0] = 0
    s = Set(R, outer); ground(s); upstairs(s); cellar(s)
    return {"in": s.pieces, "lights": s.lights, "loot": s.loot, "spawns": s.spawns, "doors": s.doors}
