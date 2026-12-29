"""college_held.py - D-227 the held wing of Central Community College: classes go on, people sleep in the classrooms, eat in the commons, grow food in the yard (used by college_plan.py, frame of
"college"). on() / at() / lamp() / box(): head of regional_rooms.py. Nobody hostile here. The words lie in data/lore/college.json, the people in data/quests/quest_sites.json (cc_*)."""
from regional_rooms import Set
WARM, COOL, LAMP, BLUE = (1.0, .86, .64), (.94, 1.0, .96), (1.0, .74, .46), [.16, .26, .38]
OAK, RED, GREEN = [.56, .42, .27], [.46, .12, .09], [.16, .30, .22]
INK = [.10, .13, .30]
# words by hand on the two boards that matter (Label3D: style, text, x, y, z, yaw, size)
SIGNS = [["spray", "MONDAY        ENROLLED 71   PRESENT 69\nSOUP: CORN. AGAIN. IT IS CORN.\nWATCH: DEKE / VOSS / DEKE / DEKE\nBELL FROM THE HIGH SCHOOL: 3x\nDAYS SINCE LAST INCIDENT:  4", -1.13, 1.72, -12.7, -90, 64, {"lv": 0, "color": INK, "vis": 16.0, "px": .0021}],
         ["spray", "TODAY: THE NOTE\n1  what happened\n2  what to do\n3  nothing else\n\nFLOOR ROTTEN. WALK LEFT.", 19.13, 1.55, 7.1, 90, 64, {"lv": 0, "color": INK, "vis": 16.0, "px": .0027}],
         ["spray", "DEAN\'S LIST\n(everybody)", 5.87, 1.5, 38.7, -90, 64, {"lv": 0, "color": [.42, .10, .08], "vis": 12.0, "px": .0042}]]
CLOTH = [[.36, .40, .26], [.24, .30, .42], [.44, .26, .20], [.40, .36, .28], [.28, .28, .32]]


def furnish(rooms, outer):
    s = Set(rooms, outer)
    for part in (hall, bridge, sleep, teach, street, far_end): part(s)
    return {"signs": SIGNS, "in": s.pieces, "loot": s.loot, "spawns": s.spawns, "lights": s.lights, "doors": s.doors}


def hall(s):
    on, at, lamp, box = s.on, s.at, s.lamp, s.box
    # the commons: a desk at the door, long tables, a stove corner, sofas, the bunk room behind sheets
    at("commons", 4.4, 6.0, "h_reception", 90, w=3.4); on("commons", "w", 6.6, "cork", w=2.2, n=22); at("commons", 1.2, 14.0, "pot_plant", h=1.15)
    for i, z in enumerate((14.0, 16.6)): at("commons", 11.4, z, "banquet_long", 0, w=6.0, n=6)
    at("commons", 11.4, 11.4, "banquet_long", 0, w=6.0, n=6)
    on("commons", "e", 11.4, "whiteboard", w=3.0, h=1.5, y=1.7, lines=0); on("commons", "e", 15.0, "slat_wall", w=3.4, y0=.4, y1=3.0, color=OAK); s.pieces.append(["wall_letters", -1.12, -10.6, 90, {"zone": "h", "y": 4.4, "size": .62, "text": "SCHOOL IS IN SESSION", "ink": [.17, .27, .38]}])
    at("commons", 20.2, 5.6, "condiments", 90); at("commons", 19.6, 1.0, "sandbags", 90, w=2.4, rows=4); at("commons", 14.9, 1.2, "sandbags", 90, w=1.0, rows=5)
    at("commons", 20.6, 2.2, "gun_table", 90); at("commons", 14.0, 2.6, "chair", 200); on("commons", "n", 13.6, "wall_mark", w=1.3, cell=10)
    at("commons", 3.4, 17.6, "sofa_l", 0); at("commons", 3.6, 19.2, "low_table"); on("commons", "w", 17.6, "bookcase", w=2.6, h=1.5, one=True, n=4); at("commons", 6.6, 18.8, "arm_chair", 240); at("commons", 5.2, 18.0, "rug", w=5.0, d=3.6, color=[.52, .34, .26])
    for i in range(3): at("commons", 3.3 + i * 2.2, 2.2, "sheet_wall", 90, w=2.2, color=[[.58, .55, .47], [.34, .38, .44], [.50, .40, .30]][i])
    for i in range(4): at("commons", 2.2 + i * 2.2, 2.3, "bunk", 0, levels=2, color=CLOTH[i])
    at("commons", 3.0, 4.5, "lockers", 0, n=9, color=BLUE); at("commons", 3.0, 5.0, "lockers", 180, n=9, color=BLUE); at("commons", 8.2, 4.7, "bookcase", 0, w=3.4, h=1.7, full=.6); at("commons", 5.6, 3.9, "wash_line", 0, w=8.4); at("commons", 5.2, 1.2, "wash_line", 0, w=7.0)
    at("commons", 11.0, 1.6, "stove", 180); at("commons", 12.2, 2.2, "class_chair", 150); at("commons", 9.9, 2.5, "class_chair", 215); at("commons", 12.4, .8, "cartons", 0, n=3)
    # the middle of the house: one counter, one stove, everybody's boots, the wall of cans under the hatch
    at("commons", 12.2, 7.9, "camp_counter", 180, w=6.0); at("commons", 17.0, 7.1, "stove", 180); at("commons", 8.4, 7.9, "pot_plant", kind=1, **{"in": "bucket"}); at("commons", 12.4, 6.3, "rag_rug", w=4.6, d=1.0)
    on("commons", "e", 3.7, "can_wall", .0, w=3.6, rows=8); on("commons", "s", 7.8, "water_barrels", .5, n=3); on("commons", "w", 7.2, "boots_row", n=5); on("commons", "e", 17.5, "kids_drawings", w=1.2, n=6)
    for z in (7.4, 13.0, 18.2): at("commons", 11.2, z, "bunting", 0, w=21.4, y=4.0)
    at("commons", 18.9, 17.0, "card_fort", 20); at("commons", 16.0, 15.0, "toys", 0, rad=.8); at("commons", 6.6, 8.3, "sacks", 0, n=5); at("commons", 1.3, 7.0, "luggage_cart", 80); at("commons", 14.2, 5.4, "pallets", 0, n=2); at("commons", 14.2, 5.4, "cartons", 0, n=6)
    lamp("commons", 12.2, 8.0, LAMP, 2.2, 7, y=2.5); at("commons", 5.4, 14.6, "rag_rug", w=2.6, d=1.7)
    at("commons", 11.4, 3.3, "rag_rug", w=2.8, d=1.7); at("commons", 8.0, 15.4, "milk_crates", 180, n=6, cols=3); at("commons", 1.0, 5.2, "milk_crates", 90, n=4, cols=2); at("commons", 1.0, 15.2, "pot_plant", kind=1); at("commons", 1.0, 20.0, "pot_plant", h=.8, **{"in": "bucket"})
    for z in (5.4, 9.6): at("commons", 11.0, z + 2.4, "bulb_string", 0, w=21.0, y=4.6)
    at("commons", 11.0, 16.6, "bulb_string", 0, w=21.0, y=4.6)
    for x in (12.4, 16.2): at("commons", x, 19.9, "planter_bed", w=3.2, d=1.0, h=.5)
    at("commons", 12.4, 19.9, "greens", up=.5, w=3.0, d=.8); at("commons", 16.2, 19.9, "greens", up=.5, w=3.0, d=.8); at("commons", 1.0, 16.4, "greens_pot"); at("commons", 1.0, 19.0, "greens_pot")
    at("commons", 17.6, 13.0, "round_table", 20, n=4); at("commons", 6.4, 12.6, "tape_floor", 0, w=6.0, color=[.70, .58, .12]); at("commons", 6.4, 11.0, "tape_floor", 0, w=6.0, color=[.70, .58, .12]); at("commons", 9.9, 5.2, "suitcase", 40); at("commons", 8.2, 6.0, "arm_chair", 200); at("commons", 21.6, 6.4, "dish_cart", 90)
    at("commons", 17.4, 8.4, "bin"); at("commons", 21.4, 13.8, "tank_water", 90); at("commons", 21.2, 9.0, "vending", 90)
    for x, z, c in ((5.0, 9.8, 3), (16.4, 9.6, 4), (15.6, 18.0, 5)): at("commons", x, z, "stain", w=2.0, cell=[14, 13, 6][c % 3])
    for x, z in ((5.6, 6.8), (11.4, 11.6), (11.4, 16.0), (18.6, 4.0), (4.6, 17.8)): lamp("commons", x, z, WARM, 1.9, 11, y=3.7)
    at("commons", 11.4, 11.4, "supper", 0); at("commons", 11.4, 14.0, "supper", 0); at("commons", 11.4, 16.6, "supper", 0)
    box("commons", "lost", "Lost and Found, Alphabetical", "place_lost", 5.6, 8.2, [.7, .6, .5], 0, kind="crate"); box("commons", "watch", "Night Watch Locker", "college_watch", 21.9, .8, [.5, 1.8, .5], 90, kind="locker")
    # kitchen
    on("kitchen", "e", 2.4, "griddle", .45); on("kitchen", "e", 4.8, "oven", .45, n=2); on("kitchen", "e", 3.6, "hood", .45, w=4.6, ceil=3.2); at("kitchen", 5.0, 4.0, "prep", 90, w=3.2); on("kitchen", "n", 3.0, "sink3", .4); on("kitchen", "n", 6.4, "rack", .3, w=2.2, fill="cans", full=.7); on("kitchen", "s", 5.6, "rack", .3, w=3.0, fill="cans", full=.55); on("kitchen", "s", 8.6, "sacks", .5, n=5)
    at("kitchen", 5.0, 4.0, "stockpots", 90); at("kitchen", 1.4, 7.0, "dish_cart", 0); on("kitchen", "w", 6.4, "notice", print="sign_wash", w=.4); lamp("kitchen", 4.6, 4.4, WARM, 1.6, 9); box("kitchen", "pantry", "Pantry, Counted Daily", "place_kitchen", 9.3, 8.4, [.9, 1.9, .8], 90)
    # toilets and showers, laundry on a line
    on("wc", "w", 3.4, "stalls", .75, n=3, out=1); on("wc", "e", 5.4, "sinks", .03, n=3); lamp("wc", 2.6, 4.2, COOL, .9, 7); at("wc", 3.4, 1.0, "mop", 0)
    on("showers", "e", 2.2, "stalls", .75, n=2, out=-1); on("showers", "n", 1.6, "sinks", .03, n=2); on("showers", "w", 4.4, "h_washer", .4, n=2); at("showers", 2.0, 6.0, "linen_cart", 80); at("showers", 2.6, 4.6, "wash_line", 90, w=3.6); lamp("showers", 2.4, 4.0, COOL, 1.0, 7)
    on("hall_e", "n", 9.2, "lockers", .26, n=3, color=BLUE); on("hall_e", "n", 4.9, "coat_hooks", n=6); on("hall_e", "n", 4.9, "boots_row", n=6); on("hall_e", "s", 5.0, "kids_drawings", w=3.0, n=12); lamp("hall_e", 5.0, 1.5, WARM, 1.1, 8)


def bridge(s):
    on, at, lamp, box = s.on, s.at, s.lamp, s.box
    # library: every book is there, and so is the fine
    for i, z in enumerate((2.0, 4.4, 6.8)): at("library", 3.0, z, "bookcase", 0, w=3.4, full=.85)
    on("library", "n", 5.4, "bookcase", w=2.6, one=True, full=.8)
    on("library", "s", 2.6, "bookcase", w=4.2, one=True, h=2.2, full=.8); on("library", "s", 7.2, "bookcase", w=3.2, one=True, h=2.2, full=.7)
    at("library", 3.0, 11.6, "reading_table", 0, w=2.6, n=3); at("library", 7.6, 10.4, "desk_pair", 90)
    at("library", 3.0, 13.4, "pot_plant", kind=1); at("library", 5.6, 8.2, "rag_rug", w=2.4, d=1.6); at("library", 3.0, 10.6, "bulb_string", 0, w=6.0, y=2.9); at("library", 1.3, 9.0, "floor_lamp"); at("library", 6.9, 6.0, "arm_chair", 250); at("library", 7.6, 13.9, "pot_plant"); at("library", 3.0, 8.4, "rug", w=4.4, d=2.4, color=[.28, .34, .30])
    lamp("library", 3.0, 3.2, WARM, 1.5, 8); lamp("library", 4.6, 10.6, WARM, 1.7, 9); box("library", "returns", "Book Return", "place_lost", 8.7, 7.2, [.6, 1.1, .6], 90); box("library", "fines", "Box of Fines", "college_fines", 7.4, 9.7, [.3, .2, .3], 20, y=.76, kind="crate")
    # distance learning: a studio with a wall of dead screens, now the radio
    on("radio", "n", 2.6, "whiteboard", w=2.6, lines=6); at("radio", 3.6, 4.4, "radio_desk", 180); at("radio", 6.2, 5.6, "console", 160, w=2.4, lit=2); on("radio", "s", 3.4, "pc_row", n=3, crt=False); on("radio", "s", 7.6, "file_row", n=2); on("radio", "n", 6.6, "notice", print="map_town", w=1.5)
    at("radio", 1.0, 7.4, "studio_light", 40); at("radio", 8.4, 1.0, "studio_light", 220); on("radio", "w", 7.6, "tally", w=1.4); at("radio", .9, 2.2, "milk_crates", 90, n=4, cols=2); at("radio", 3.6, 5.8, "rag_rug", w=2.4, d=1.5); at("radio", 2.4, 6.0, "cable_run", 0, pts=[[0, 0], [2.0, -.6], [4.2, -.2]]); lamp("radio", 4.4, 4.0, LAMP, 1.4, 8); box("radio", "parts", "Spare Valves", "place_electronics", 8.9, 7.9, [.6, .8, .5], 90)
    # clinic
    for i, z in enumerate((1.8, 4.4)): on("clinic", "w", z, "ward_bed", 1.1, 0, state=["made", "slept"][i]); on("clinic", "w", z + 1.2, "drip", .7)
    on("clinic", "n", 6.8, "wall_unit", w=3.4, color=[.78, .78, .74]); at("clinic", 5.4, 6.6, "exam_table", 90); on("clinic", "s", 2.4, "rack", .3, w=2.6, fill="drugs", full=.45); at("clinic", 7.6, 7.2, "med_cart", 90); on("clinic", "s", 6.2, "notice", print="chart_body", w=.8); on("clinic", "s", 8.0, "notice", print="chart_eye", w=.5)
    at("clinic", 3.4, 3.2, "screen_fold", 90); lamp("clinic", 3.2, 4.4, COOL, 1.5, 8); lamp("clinic", 7.2, 4.4, COOL, 1.0, 6); box("clinic", "cab", "Practice Drug Cabinet", "place_ward", 9.0, 1.3, [.8, 1.8, .5], 90)
    # corridors: lockers, cork, a bell made of a gas bottle
    on("cor_b", "w", 14.8, "lockers", .26, n=2, color=BLUE); at("cor_b", .4, 27.2, "bin", 0); on("cor_b", "w", 21.6, "cork", w=1.4, n=12)
    lamp("cor_b", 1.5, 5.0, WARM, 1.1, 8); lamp("cor_b", 1.5, 14.6, WARM, 1.1, 9); lamp("cor_b", 1.5, 25.0, WARM, 1.1, 9); at("link", 1.5, 6.0, "stain", w=2.0, cell=14); on("link", "e", 4.0, "lockers", .26, n=6, color=RED); lamp("link", 1.5, 6.0, WARM, 1.0, 8)
    on("cor_c", "n", 1.6, "lockers", .26, n=5, color=BLUE); on("cor_c", "n", 9.6, "lockers", .26, n=5, color=BLUE); on("cor_c", "s", 3.6, "lockers", .26, n=8, color=GREEN); on("cor_c", "s", 22.4, "cork", w=2.2, n=20); on("cor_c", "n", 29.4, "bench", .4); at("cor_c", 33.9, .7, "cartons", 90, n=4)
    on("cor_c", "e", 1.5, "boards", .06, w=2.0, y0=.4, y1=2.6, n=6); at("cor_c", 18.0, 1.5, "stain", w=2.2, cell=13)
    on("cor_c", "s", 15.6, "coat_hooks", n=5, **{"from": 3}); on("cor_c", "s", 27.6, "kids_drawings", w=2.6, n=11); on("cor_c", "s", 27.6, "boots_row", n=6); at("cor_c", 17.0, 1.5, "bulb_string", 0, w=30.0, y=2.95)
    for x in (5.0, 14.0, 22.6, 31.0): lamp("cor_c", x, 1.5, WARM, 1.1, 9)


def sleep(s):
    on, at, lamp, box = s.on, s.at, s.lamp, s.box
    # classrooms with beds in them: rows still in alphabetical order
    for i in range(3): on("bunks_a", "w", 2.0 + i * 3.1, "bunk", 1.05, 0, levels=2, color=CLOTH[i]); at("bunks_a", 7.78, 1.9 + i * 3.1, "nook", 90, color=CLOTH[(i + 2) % 5])
    on("bunks_a", "s", 4.4, "whiteboard", w=2.4, lines=6); at("bunks_a", 4.5, 3.0, "low_table"); at("bunks_a", 4.5, 5.6, "rug", w=2.2, d=6.0, color=[.40, .30, .26]); at("bunks_a", 5.7, .8, "suitcase", 10); at("bunks_a", 5.9, 3.6, "suitcase", 80); on("bunks_a", "n", 3.73, "flue_stove", .85, d=.85); at("bunks_a", 4.5, 3.0, "candles"); on("bunks_a", "s", 1.6, "milk_crates", n=6, cols=3); on("bunks_a", "w", 6.6, "kids_drawings", w=1.0, n=5, y=1.9)
    for z in (3.6, 6.7): at("bunks_a", 7.5, z, "sheet_wall", 0, w=2.4, color=[[.36, .40, .44], [.56, .50, .40]][z > 5])
    for z in (4.4, 8.4): at("bunks_a", 4.4, z, "bulb_string", 0, w=8.2, y=2.9)
    at("bunks_a", 4.6, 9.6, "rag_rug", w=2.4, d=1.6); lamp("bunks_a", 4.5, 4.0, LAMP, 1.4, 8); lamp("bunks_a", 4.5, 9.0, LAMP, 1.0, 7)
    box("bunks_a", "trunk", "Shared Trunk", "house_clothes", 8.2, 11.2, [.9, .5, .5], 0, kind="crate")
    for i in range(3): on("bunks_b", "e", 2.0 + i * 3.1, "bunk", 1.05, 0, levels=2, color=CLOTH[i + 1])
    on("bunks_b", "w", 3.0, "sofa", .5, w=2.0, color=[.30, .34, .40]); on("bunks_b", "w", 6.4, "bookcase", w=2.0, one=True, h=1.3, n=3); at("bunks_b", 3.0, 3.6, "round_table", n=3); on("bunks_b", "w", 10.0, "tv_shrine", .4); at("bunks_b", 3.4, 7.8, "wash_line", 0, w=4.4); on("bunks_b", "n", 3.73, "flue_stove", .85, d=.85); on("bunks_b", "w", 8.4, "milk_crates", n=6, cols=2); at("bunks_b", 2.6, 6.2, "rag_rug", w=2.6, d=1.7); at("bunks_b", 4.4, 6.2, "bulb_string", 0, w=8.2, y=2.9); at("bunks_b", .8, .9, "pot_plant", h=.9); on("bunks_b", "s", 8.0, "coat_hooks", n=4); on("bunks_b", "s", 8.0, "boots_row", n=4);
    for z in (3.55, 6.65): at("bunks_b", 7.6, z, "sheet_wall", 0, w=2.2, color=[[.50, .40, .30], [.34, .38, .44]][z > 5])
    on("bunks_b", "s", 5.8, "tally", w=1.2); lamp("bunks_b", 4.0, 4.0, LAMP, 1.4, 8); lamp("bunks_b", 4.0, 9.0, LAMP, .9, 7); box("bunks_b", "drawer", "Somebody's Drawer", "house_drawer", .6, 8.4, [.5, .8, .5], 90)
    for i, z in enumerate((9.6,)): at("bunks_b", 7.78, z + .4, "nook", 90, color=CLOTH[3])
    at("bunks_b", 4.0, 9.4, "rag_rug", w=2.6, d=1.8); at("bunks_b", 4.4, 8.6, "arm_chair", 200); at("bunks_b", 3.0, 9.4, "arm_chair", 140); at("bunks_b", 4.0, 10.2, "candles"); at("bunks_b", 4.4, 3.4, "bunting", 0, w=8.0, y=2.9, sag=.3)
    # the maker lab: the store of the college (vendor behind the hatch)
    on("maker", "n", 2.2, "machine", .4, kind="drill"); on("maker", "n", 4.0, "machine", .4, kind="grinder"); on("maker", "n", 7.0, "machine", .6, kind="saw", color=[.36, .20, .12]); on("maker", "w", 4.4, "gun_rack", .2); on("maker", "e", 2.3, "tool_board", w=2.9); on("maker", "w", 7.6, "tool_chest", .3); on("maker", "w", 8.6, "tool_chest", .3, color=BLUE); at("maker", 4.6, 5.0, "weld_table", 90, w=2.4); at("maker", 2.6, 8.4, "weld_table", 0, w=1.8); at("maker", 6.4, 5.2, "engine_stand", 20); at("maker", 1.2, 2.4, "steel_rack", 90, w=2.4); at("maker", 3.0, 6.8, "weld_cart", 200); at("maker", 4.6, 10.8, "milk_crates", 0, n=6, cols=3); at("maker", 6.6, 9.0, "rag_rug", w=1.8, d=1.2); at("maker", 4.4, 6.6, "bulb_string", 0, w=8.4, y=2.9); at("maker", 5.2, 1.5, "stain", w=2.4, cell=13); on("maker", "e", 7.6, "rack", .3, w=2.8, fill="boxes", full=.7)
    at("maker", 6.4, 11.0, "shop_hatch", 0, w=2.6); lamp("maker", 4.4, 4.6, COOL, 1.6, 9); lamp("maker", 6.4, 9.6, LAMP, 1.3, 6); box("maker", "bin", "Offcut Bin", "place_hardware", .8, 11.0, [.8, .8, .6], 0)
    # supplies
    for t in (2.4, 6.4): on("store", "e", t, "rack", .3, w=3.4, fill="cans" if t < 4 else "boxes", full=.75)
    on("store", "n", 3.0, "rack", .3, w=3.6, fill="drugs", full=.5); on("store", "w", 8.4, "sacks", .5, n=6); at("store", 3.2, 6.4, "pallets", 0, n=3); at("store", 3.2, 6.4, "cartons", 0, n=6); lamp("store", 3.6, 5.4, WARM, 1.2, 8); box("store", "ledger", "Tuition Crate", "college_tuition", 6.8, 10.9, [.9, .7, .6], 0, kind="crate")


def teach(s):
    on, at, lamp, box = s.on, s.at, s.lamp, s.box
    # greenhouse lab: seedlings under lamps, the corn that survived
    on("class_bio", "e", 4.0, "lab_bench", w=4.4); on("class_bio", "w", 6.4, "lab_bench", w=5.0); at("class_bio", 5.0, 5.4, "seed_table", 0, w=2.6); at("class_bio", 5.0, 8.2, "seed_table", 0, w=2.6); on("class_bio", "n", 3.4, "whiteboard", w=2.6, lines=9); at("class_bio", 1.0, 1.2, "skeleton_stand", 200); on("class_bio", "e", 9.4, "chem_shelf", w=2.2); lamp("class_bio", 5.0, 5.4, (1.0, .70, .84), 1.7, 7, y=2.3); lamp("class_bio", 4.0, 9.4, COOL, 1.0, 7); box("class_bio", "seeds", "Seed Drawer", "college_seeds", .7, 10.4, [.5, .9, .5], 90)
    # room 111: the class that never stopped
    on("class_103", "w", 5.6, "whiteboard", w=4.2, h=1.4, y=1.65, lines=0); at("class_103", 1.7, 9.0, "lectern", -90, text="CCC"); at("class_103", 1.7, 5.4, "desk_teacher", 90); at("class_103", 7.4, 5.6, "class_tables", 90, nx=4, nz=4, gx=2.2, gz=1.75, wild=.0, kept=.9); on("class_103", "e", 3.0, "cork", w=2.0, n=22); on("class_103", "e", 8.6, "bookcase", w=2.6, one=True, h=1.5, n=4); on("class_103", "s", 11.0, "pot_plant", .5); on("class_103", "n", 1.4, "notice", print="map_town", w=1.2)
    for x in (4.0, 8.6): lamp("class_103", x, 5.6, COOL, 1.6, 9)
    box("class_103", "desk", "Confiscated Things", "college_confiscated", 1.7, 6.6, [.6, .7, .6], 90)
    # child care, now the quiet room
    at("kids", 4.0, 4.6, "rug", w=5.0, d=4.6, color=[.30, .42, .50]); at("kids", 7.6, 6.2, "rag_rug", w=2.6, d=1.8); on("kids", "w", 5.0, "kids_drawings", w=3.6, n=15); on("kids", "w", 9.0, "milk_crates", n=6, cols=3); at("kids", 6.4, 5.0, "bulb_string", 0, w=12.0, y=2.9); at("kids", 2.0, 3.2, "crib", 20); at("kids", 9.6, 5.8, "card_fort", -100); at("kids", 4.0, 4.6, "toys", 0, rad=1.3); at("kids", 6.0, 9.4, "rug", w=3.0, d=2.4, color=[.46, .34, .26]); at("kids", 5.8, 9.6, "low_table"); at("kids", 6.4, 6.4, "bunting", 90, w=11.0, y=2.95, sag=.35); at("kids", 1.0, 10.6, "pot_plant", h=.9); on("kids", "s", 2.6, "boots_row", n=5); on("kids", "s", 9.0, "milk_crates", n=6, cols=3); on("kids", "e", 3.0, "bookcase", w=2.4, one=True, h=1.0, n=3); on("kids", "e", 7.2, "sofa", .5, w=2.0, color=[.46, .34, .20]); at("kids", 6.0, 6.8, "gym_ball", color=[.62, .30, .10], r=.24); at("kids", 9.4, 8.6, "bunk", 90, levels=1, color=CLOTH[0]); at("kids", 9.4, 3.4, "bunk", 90, levels=1, color=CLOTH[3]); on("kids", "n", 8.6, "whiteboard", w=2.6, lines=4); on("kids", "n", 11.0, "art", cell=5, w=.5); lamp("kids", 4.0, 4.6, LAMP, 1.4, 8); lamp("kids", 9.4, 6.4, LAMP, .9, 7); box("kids", "toys", "Toy Chest", "place_store", 12.0, 10.6, [.9, .6, .6], 0, kind="crate")


def street(s):
    on, at, lamp, box = s.on, s.at, s.lamp, s.box
    # the dean: the last person in Kearney who answers letters
    at("dean", 4.4, 4.6, "desk_teacher", 0, big=True); at("dean", 3.4, 6.8, "class_chair", 0); at("dean", 5.4, 6.8, "class_chair", 10); on("dean", "n", 4.6, "bookcase", w=4.2, one=True, h=2.2, full=.75); on("dean", "e", 3.4, "file_row", n=4); at("dean", 1.0, 10.4, "pot_plant"); on("dean", "e", 8.2, "whiteboard", w=2.6, lines=0); at("dean", 4.4, 5.6, "rug", w=4.4, d=3.6, color=[.44, .22, .18]); on("dean", "s", 1.6, "diplomas", w=1.4); lamp("dean", 4.4, 4.6, LAMP, 1.6, 8); lamp("dean", 6.4, 9.4, WARM, 1.0, 7); box("dean", "safe", "Dean's Safe", "place_safe", .7, 1.0, [.6, .8, .6])
    on("records", "e", 3.0, "file_row", n=6); on("records", "e", 7.0, "file_row", n=5); on("records", "w", 4.4, "file_row", n=6); at("records", 5.0, 6.0, "desk_pair", 0); at("records", 5.0, 3.0, "mess", rad=1.6, n=20); at("records", 4.0, 8.6, "papers", rad=1.6, n=40); lamp("records", 5.0, 5.6, WARM, 1.2, 8); box("records", "tray", "Unclaimed Transcripts", "place_lost", 1.0, 10.8, [.6, .8, .5], 0)
    on("math", "w", 5.0, "whiteboard", w=4.0, h=1.4, y=1.65, lines=11); at("math", 6.8, 5.4, "class_tables", 90, nx=4, nz=4, gx=2.2, gz=1.75, wild=.15, kept=.4); at("math", 1.8, 9.2, "desk_teacher", 90); on("math", "e", 5.4, "cork", w=1.8, n=10); lamp("math", 4.0, 5.4, COOL, 1.3, 9); lamp("math", 9.0, 5.4, COOL, .9, 8)
    on("wc_a", "w", 3.6, "stalls", .75, n=3, out=1); on("wc_a", "e", 4.0, "sinks", .03, n=3); lamp("wc_a", 3.2, 5.4, COOL, .8, 7); at("wc_a", 4.4, 9.4, "mop")
    # community room: chairs in a ring, a stage of pallets, the notice of the next meeting
    at("community", 17.2, 5.8, "pallet_stage", 90, w=6.0, d=3.0); at("community", 16.6, 4.2, "lectern", 90, text="CCC", y0=.33); at("community", 9.0, 5.8, "bunting", 0, w=17.0, y=2.95, sag=.35); on("community", "n", 13.4, "coat_hooks", n=6); on("community", "n", 13.4, "boots_row", n=6); on("community", "e", 5.8, "whiteboard", w=3.4, h=1.5, y=1.9, lines=5)
    at("community", 8.8, 5.8, "chair_rows", 90, nx=7, nz=6); on("community", "n", 2.6, "bookcase", w=2.6, one=True, h=1.1, n=2); at("community", 1.4, 9.4, "round_table", n=3); at("community", 1.4, 5.0, "round_table", n=4); on("community", "s", 18.6, "pot_plant", .5); at("community", 18.2, 1.2, "chairs_stack"); on("community", "n", 16.4, "cork", w=2.2, n=20)
    for x in (3.6, 9.6, 16.0): lamp("community", x, 5.8, WARM, 1.6, 10)
    box("community", "collection", "Collection Plate", "college_fines", 15.0, 2.0, [.4, .3, .4], 0, y=.0, kind="crate")
    # corridor of the street front
    for t in (28.5, 40.5): on("cor_a", "s", t, "lockers", .26, n=8, color=[BLUE, GREEN][int(t) % 2])
    on("cor_a", "n", 28.6, "lockers", .26, n=10, color=RED); on("cor_a", "s", 2.4, "bench", .4); on("cor_a", "n", 18.4, "cork", w=2.0, n=16)
    for x in (4.0, 13.0, 23.0): lamp("cor_a", x, 1.5, WARM, 1.1, 9)
    lamp("cor_a", 36.0, 1.5, COOL, .8, 9); lamp("cor_a", 52.0, 1.5, COOL, .6, 9); at("cor_a", 44.0, 1.5, "tape_floor", 0, w=2.6, color=[.70, .58, .12]); at("cor_a", 50.0, 1.4, "mess", rad=1.6, n=24); at("cor_a", 60.0, 1.5, "papers", rad=1.6, n=30); at("cor_a", 40.0, 1.5, "stain", w=2.4, cell=13)


def far_end(s):
    on, at, lamp, box = s.on, s.at, s.lamp, s.box
    # the cold end: rooms nobody heats
    on("class_a", "w", 5.0, "whiteboard", w=4.0, h=1.4, y=1.65, lines=4); at("class_a", 7.0, 5.6, "class_tables", 90, nx=4, nz=4, gx=2.2, gz=1.75, wild=.5, kept=.2); at("class_a", 10.8, 10.2, "stacked_tables", 90, n=4); lamp("class_a", 5.0, 5.6, COOL, .9, 9); box("class_a", "bag", "Forgotten Backpack", "place_lost", 9.4, 9.6, [.5, .4, .4], 30, kind="bag"); at("class_a", 6.0, 6.0, "papers", rad=2.6, n=50)
    on("class_b", "e", 5.6, "pc_row", n=4, crt=True); on("class_b", "w", 5.6, "pc_row", n=4, crt=True); on("class_b", "n", 5.0, "whiteboard", w=3.0, lines=5); at("class_b", 6.0, 6.0, "spill", rad=1.8, n=20); at("class_b", 7.0, 10.0, "mess", rad=1.5, n=24); lamp("class_b", 6.0, 5.6, COOL, .7, 9); box("class_b", "rack", "Server Cupboard", "place_electronics", 11.2, 10.8, [.7, 1.8, .6], 0)
    for x in (2.0, 5.0, 8.0): at("testing", x, 3.4, "study_booth", 0); at("testing", x, 6.6, "study_booth", 180)
    on("testing", "n", 6.0, "notice", print="sign_quiet", w=.6); lamp("testing", 5.0, 5.0, COOL, .7, 8); box("testing", "exam", "Sealed Exams", "college_exams", 9.4, 10.6, [.6, 1.1, .5], 0); on("testing", "w", 9.0, "clock_wall", y=2.2)
    at("faculty", 5.4, 5.4, "table", 0, w=2.2, d=1.0, n=6, down=.4); on("faculty", "n", 7.6, "wall_unit", w=2.8); on("faculty", "e", 3.0, "sofa", .5, w=2.0, color=[.34, .30, .26]); on("faculty", "e", 6.4, "vending"); on("faculty", "w", 5.0, "lockers", .3, n=6, color=GREEN); at("faculty", 6.0, 8.6, "mess", rad=1.8, n=30); lamp("faculty", 5.4, 5.4, WARM, .8, 8); box("faculty", "fridge", "Faculty Fridge (Initial Your Food)", "college_fridge", 9.6, .8, [.8, 1.8, .7], 0)
    # art room; and room 127, where the roof came in
    for i, (x, z, y) in enumerate(((3.0, 3.6, 20), (5.6, 5.2, -30), (8.4, 3.4, 60), (3.6, 7.6, 160), (8.0, 7.4, 220))): at("art", x, z, "easel", y, cell=i)
    on("art", "e", 5.4, "chem_shelf", w=2.6, full=.5); on("art", "w", 5.0, "wall_unit", w=3.0); at("art", 5.8, 5.6, "dummy", 30, pose="stand"); at("art", 6.0, 9.4, "weld_table", 0, w=2.0); lamp("art", 6.0, 5.4, WARM, .9, 9); at("art", 6.4, 6.4, "spill_pool", rad=.8, color=[.40, .10, .08]); box("art", "chest", "Paint Chest", "place_store", 11.2, 10.6, [.8, .9, .6], 0)
    at("storm", 7.4, 5.0, "roof_fall", 0, w=6.4, d=6.0); at("storm", 3.0, 8.4, "class_tables", 90, nx=2, nz=2, gx=2.0, gz=1.75, wild=.9, kept=.1); on("storm", "w", 4.6, "whiteboard", w=3.6, h=1.4, y=1.65, lines=3); at("storm", 7.6, 5.4, "stain", w=4.2, cell=14); at("storm", 3.0, 3.0, "papers", rad=2.0, n=36); lamp("storm", 6.0, 5.0, (.80, .90, 1.0), .7, 9); box("storm", "desk", "Teacher's Desk Under the Roof", "place_lost", 1.8, 10.4, [1.2, .75, .6], 0)
