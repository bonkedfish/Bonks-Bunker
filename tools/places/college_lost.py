"""college_lost.py - D-227 the lost wing of Central Community College: science, nursing lab with its dummies, lecture hall, electrics, plant room, diesel lab, welding shop (used by college_plan.py,
frame of "college_shops"). on() / at() / lamp() / box() / foe(): head of regional_rooms.py. Arcs, gas and acid: data/tuning/college.json (WingHazards); the boss: MaskFight."""
from regional_rooms import Set
DIM, COLD, WARM, RED, SICK = (.78, .88, 1.0), (.88, .96, 1.0), (1.0, .80, .54), (1.0, .36, .24), (.80, 1.0, .62)
BLUE, RUSTY, GREY = [.16, .26, .38], [.44, .20, .10], [.34, .36, .37]
APP, NUR = "dead_apprentice", "dead_practical"


def furnish(rooms, outer):
    s = Set(rooms, outer)
    for part in (halls, science, nursing, lecture, electric, shops): part(s)
    p = s.pieces
    # the elbow: the wall that divides the college runs across it, six metres before the held wing; trees that died in their tubs, his seam down the gate
    p.append(["lock_wall", -11.3, 36.3, -44, {"w": 16.9, "h": 3.0, "gap": [9.8, 13.0]}])
    p += [["pot_plant", -1.4, 41.0, 0, {"up": .3, "h": 2.0, "dead": True}], ["planter_bed", -1.4, 41.0, 0, {"w": 1.8, "d": 1.8, "h": .5}], ["mess", -4.6, 40.6, 0, {"rad": 2.4, "n": 40}], ["stain", -6.4, 41.4, 0, {"w": 2.6, "cell": 2}], ["stain", -3.0, 43.6, 0, {"w": 2.0, "cell": 13}], ["class_chair", -7.6, 45.8, 30, {}], ["drum", -4.4, 49.0, 0, {}], ["bedroll", -2.0, 50.6, 40, {}]]
    s.lights += [[-6.2, 3.4, 38.6, list(DIM), 1.0, 9.0, {}], [-3.6, 2.8, 47.6, list(WARM), 1.5, 9.0, {}]]
    s.spawns += [["elbow1", APP, -7.2, 38.6, 200, 0], ["elbow2", NUR, -2.6, 38.4, 200, 0], ["yard1", APP, 16.0, 12.0, 90, 0], ["yard2", "zombie_shambler", 32.0, 2.4, 180, 0]]
    return {"in": p, "loot": s.loot, "spawns": s.spawns, "lights": s.lights, "doors": s.doors}


def halls(s):
    on, at, lamp, box, foe = s.on, s.at, s.lamp, s.box, s.foe
    for t in (2.2, 28.6): on("cor", "w" if t < 5 else "e", t if t < 5 else 24.0, "lockers", .26, n=5, color=[BLUE, RUSTY][int(t) % 2])
    on("cor", "e", 11.0, "cork", w=1.8, n=8); at("cor", .5, 20.0, "med_cart", -90); at("cor", 2.3, 38.0, "gurney", 4, load="sheet"); at("cor", 1.0, 31.0, "gurney", 88, tilt=86); at("cor", 1.4, 12.0, "stain", w=2.6, cell=2); at("cor", 1.6, 26.0, "stain", w=2.4, cell=13); at("cor", 1.5, 33.0, "papers", rad=1.8, n=40); at("cor", 1.4, 6.0, "mess", rad=1.4, n=24); at("cor", 1.6, 41.6, "stain", w=2.8, cell=2)
    at("cor", 1.5, 23.6, "cable_run", 0, pts=[[1.4, -2.0], [.2, 0.0], [-.6, 2.4], [.4, 5.0]]); at("cor", 1.4, 24.6, "spill_pool", rad=1.2, color=[.20, .23, .24])
    for z, c, e in ((4.0, COLD, .8), (14.0, DIM, .9), (24.4, DIM, .8), (34.0, RED, .8), (40.6, DIM, .9)): lamp("cor", 1.5, z, c, e, 9)
    foe("cor", "cor1", NUR, 1.4, 15.0, 180); foe("cor", "cor2", APP, 1.6, 29.0, 0)
    on("auto_hall", "s", 1.4, "tool_chest", .3); on("auto_hall", "n", 3.6, "notice", print="sign_danger", w=.7); at("auto_hall", 3.0, 2.0, "stain", w=2.4, cell=14); lamp("auto_hall", 3.0, 2.0, WARM, .9, 7)
    on("shop_hall", "n", 4.6, "notice", print="sign_danger", w=.8); at("shop_hall", 1.0, 5.6, "drum", 0) ; at("shop_hall", 4.6, 5.8, "class_chair", 40, down=True); at("shop_hall", 2.8, 3.6, "stain", w=2.8, cell=2); lamp("shop_hall", 3.0, 3.4, RED, 1.0, 8); foe("shop_hall", "sh1", "zombie_brute", 3.0, 4.4, 180)
    on("office", "s", 3.0, "desk_teacher", .9, 180); on("office", "w", 4.6, "file_row", n=3); on("office", "n", 1.6, "whiteboard", w=2.0, lines=8); on("office", "n", 4.6, "gun_rack", .2); on("office", "e", 1.6, "bookcase", w=1.8, one=True, full=.6); lamp("office", 3.0, 3.0, WARM, 1.0, 7); box("office", "drawer", "Instructor's Drawer", "college_shop", 5.0, 4.4, [.5, .7, .5], 90); foe("office", "of1", APP, 2.2, 2.6, 180)
    on("wc_s", "w", 2.2, "stalls", .75, n=3, out=-1) ; on("wc_s", "s", 1.2, "sinks", .03, n=2); lamp("wc_s", 1.6, 3.4, COLD, .7, 6); at("wc_s", 2.9, 6.0, "bedroll", 80); at("wc_s", 1.2, 5.4, "stain", w=1.6, cell=2)


def science(s):
    on, at, lamp, box, foe = s.on, s.at, s.lamp, s.box, s.foe
    # chemistry: a hood that was left on, a class that tried to make soap, then medicine, then something else
    on("chem", "n", 2.6, "fume_hood"); on("chem", "n", 4.6, "fume_hood"); on("chem", "n", 8.4, "chem_shelf", w=3.2, full=.5); on("chem", "s", 3.0, "chem_shelf", w=2.8, full=.4); at("chem", 4.4, 4.4, "lab_bench", 0, w=3.6); at("chem", 4.4, 4.48, "lab_bench", 180, w=3.6); at("chem", 4.4, 7.6, "lab_bench", 0, w=3.6); at("chem", 4.4, 7.68, "lab_bench", 180, w=3.6)
    at("chem", 8.6, 7.8, "spill_pool", rad=1.7); at("chem", 7.6, 9.4, "spill_pool", rad=.9, color=[.46, .50, .10]); at("chem", 9.0, 5.0, "spill", rad=1.4, n=20); on("chem", "w", 9.4, "decon_shower", .7); on("chem", "s", 7.0, "whiteboard", w=3.0, lines=10); at("chem", 1.2, 8.4, "haz_drum", n=2)
    lamp("chem", 4.4, 4.4, SICK, 1.2, 9); lamp("chem", 9.0, 8.0, SICK, 1.3, 7); box("chem", "cab", "Reagent Cabinet", "regional_lab", .7, 1.0, [.8, 1.8, .6], 90); box("chem", "locker", "Goggles Locker", "khs_science_kit", 11.4, 5.9, [.5, 1.8, .5], 90, kind="locker"); foe("chem", "chem1", "zombie_spitter", 7.0, 5.8, 180); foe("chem", "chem2", NUR, 2.0, 6.0, 90)
    # biology: tanks, jars, the other skeleton
    at("bio", 3.6, 4.0, "lab_bench", 90, w=4.6); at("bio", 3.68, 4.0, "lab_bench", -90, w=4.6); at("bio", 7.4, 4.0, "lab_bench", 90, w=4.6); at("bio", 7.48, 4.0, "lab_bench", -90, w=4.6); on("bio", "n", 8.6, "chem_shelf", w=3.0, full=.7); on("bio", "s", 3.0, "tank", .4, w=2.0); on("bio", "s", 6.0, "tank", .4, w=1.6); at("bio", 10.6, 9.6, "skeleton_stand", 40); on("bio", "s", 9.0, "notice", print="chart_body", w=.9); on("bio", "n", 3.6, "whiteboard", w=2.8, lines=7)
    at("bio", 5.6, 8.0, "papers", rad=2.0, n=50); at("bio", 9.4, 4.0, "stain", w=2.4, cell=2); at("bio", 5.6, 7.4, "spill", rad=1.2, n=14); lamp("bio", 4.0, 4.0, DIM, 1.1, 9); lamp("bio", 8.4, 8.4, DIM, .9, 8); box("bio", "fridge", "Specimen Fridge", "regional_lab", 11.3, 1.0, [.8, 1.9, .7], 90); foe("bio", "bio1", NUR, 5.6, 6.8, 0); foe("bio", "bio2", "zombie_runner", 9.6, 6.6, 270)


def nursing(s):
    on, at, lamp, box, foe = s.on, s.at, s.lamp, s.box, s.foe
    # six beds, dummies in five of them; not every one of them is a dummy
    for i, z in enumerate((2.0, 5.2, 8.4, 11.6)):
        on("nursing", "w", z, "ward_bed", 1.1, 0, state="bare", crank=0); on("nursing", "w", z, "headwall", w=1.9, on=i == 1)
        if i != 2: on("nursing", "w", z, "manikin", 1.1, 0, pose="lie")
    for i, z in enumerate((3.0, 6.4)):
        on("nursing", "e", z, "ward_bed", 1.1, 0, state="bare", crank=0); on("nursing", "e", z, "manikin", 1.1, 0, pose="lie", skin=[.42, .28, .20])
    on("nursing", "n", 7.6, "whiteboard", w=2.8, lines=9); at("nursing", 6.6, 6.8, "nurse_station", 90, w=3.4, color=[.78, .78, .74]); at("nursing", 4.4, 3.6, "med_machine", 40, on=True); at("nursing", 4.6, 10.0, "med_cart", 100); at("nursing", 4.0, 7.2, "stain", w=2.8, cell=2); at("nursing", 5.4, 12.6, "manikin", 140, pose="floor"); at("nursing", 9.2, 2.4, "wheelchair", 200); at("nursing", 9.2, 2.4, "manikin", 200, pose="sit"); on("nursing", "s", 6.0, "wall_unit", w=3.4, color=[.78, .78, .74]); on("nursing", "s", 9.4, "drip", .4)
    at("nursing", 6.4, 3.0, "papers", rad=1.8, n=40); at("nursing", 7.6, 10.4, "stain", w=2.0, cell=2); lamp("nursing", 3.4, 3.6, COLD, 1.2, 8); lamp("nursing", 7.6, 9.4, COLD, 1.1, 9); lamp("nursing", 3.0, 11.4, RED, .7, 7)
    box("nursing", "supply", "Practice Supplies", "place_ward", 8.6, 13.4, [1.0, 1.8, .5], 0); box("nursing", "meds", "Locked Drug Trainer", "place_drugs", 11.3, 8.8, [.6, 1.2, .5], 90); foe("nursing", "nur1", NUR, 3.4, 8.4, 90); foe("nursing", "nur2", NUR, 5.2, 5.0, 180); foe("nursing", "nur3", NUR, 9.6, 6.6, 270)
    # the control room behind the glass
    on("sim", "s", 6.4, "console", .9, 180, w=2.4, lit=1); on("sim", "w", 3.4, "pc_row", n=3); on("sim", "n", 3.0, "rack", .3, w=2.4, fill="linen", full=.5); at("sim", 6.6, 1.6, "manikin", 0, pose="floor", skin=[.42, .28, .20]); at("sim", 6.0, 1.2, "manikin", 40, pose="floor"); lamp("sim", 4.4, 4.0, DIM, .9, 7); box("sim", "racks", "Simulator Rack", "place_electronics", 1.0, 6.2, [.7, 1.8, .6], 0); foe("sim", "sim1", NUR, 4.0, 3.2, 180)


def lecture(s):
    on, at, lamp, box, foe = s.on, s.at, s.lamp, s.box, s.foe
    # the lecture hall: orientation day, and nobody has dismissed them
    at("lecture", 8.0, 7.0, "seat_rows", 0, rows=7, n=20, cut=4, step=1.2, color=[.16, .22, .32])
    on("lecture", "n", 7.4, "screen_wall", w=6.0, h=3.0); at("lecture", 3.2, 2.6, "lectern", 180); at("lecture", 11.0, 2.6, "desk_teacher", 180); at("lecture", 7.4, 3.6, "stain", w=3.2, cell=2); at("lecture", 7.5, 12.0, "papers", rad=3.6, n=90); at("lecture", 5.0, 16.4, "bag_heap", 0); at("lecture", 1.2, 16.4, "chairs_stack"); on("lecture", "e", 2.6, "clock_wall", y=2.7)
    on("lecture", "e", 9.0, "acoustic_panels", w=16.0, n=9); on("lecture", "s", 10.6, "acoustic_panels", w=6.0, n=3); lamp("lecture", 7.4, 3.0, (1.0, .92, .78), 1.5, 9, 3.8); lamp("lecture", 4.0, 11.0, DIM, .8, 10, 3.8); lamp("lecture", 11.4, 14.0, RED, .8, 9, 3.4)
    box("lecture", "podium", "Welcome Packets", "place_lost", 12.6, 1.4, [.8, .6, .5], 0, kind="crate"); box("lecture", "coats", "Heap of Coats", "house_clothes", 3.0, 16.6, [.8, .6, .8], 0, kind="bag")
    for i, (x, z, e) in enumerate(((7.4, 5.4, "zombie_bloater"), (1.2, 9.0, APP), (14.2, 8.0, NUR), (7.6, 15.6, APP), (1.2, 14.2, "zombie_runner"))): foe("lecture", "lec%d" % i, e, x, z, 0)


def electric(s):
    on, at, lamp, box, foe = s.on, s.at, s.lamp, s.box, s.foe
    # practice walls that are still live
    for z in (5.6, 10.6): at("electrics", 3.4, z, "trainer", 0, w=3.6); at("electrics", 3.4, z + .12, "trainer", 180, w=3.6)
    on("electrics", "s", 3.4, "trainer", w=4.2); on("electrics", "n", 4.0, "switchboard", n=2); on("electrics", "w", 7.4, "tool_chest", .3, color=BLUE); on("electrics", "w", 10.0, "file_row", n=2); at("electrics", 2.0, 8.0, "cable_run", 0, pts=[[1.4, -2.0], [0, 0], [.8, 2.0], [-.4, 4.6]], n=3); at("electrics", 2.6, 13.2, "cable_run", 0, pts=[[1.6, -2.0], [.4, 0], [-1.2, 1.4], [-2.4, 2.2]], n=3)
    at("electrics", 3.2, 8.2, "spill_pool", rad=1.3, color=[.20, .23, .24]); at("electrics", 4.4, 14.6, "spill_pool", rad=1.0, color=[.20, .23, .24]); at("electrics", 3.0, 8.4, "stain", w=2.4, cell=6); at("electrics", 1.6, 3.4, "mess", rad=1.0, n=14); lamp("electrics", 3.0, 3.0, DIM, .8, 8, 3.4); lamp("electrics", 3.0, 13.0, DIM, .9, 8, 3.4)
    box("electrics", "spool", "Copper Cage", "college_copper", 5.2, 17.8, [.8, 1.2, .7], 90); foe("electrics", "el1", APP, 4.6, 12.6, 0); foe("electrics", "el2", "zombie_runner", 2.0, 16.6, 0)
    on("lockers", "w", 1.8, "lockers", .3, n=7, color=RUSTY); on("lockers", "s", 4.8, "lockers", .3, n=5, color=RUSTY); at("lockers", 3.4, 3.6, "bench"); on("lockers", "e", 5.6, "scrub_sinks", n=2); lamp("lockers", 3.0, 3.4, COLD, .8, 7, 3.2); box("lockers", "l1", "Apprentice Locker", "college_shop", .5, 6.2, [.5, 1.8, .5], 90, kind="locker"); foe("lockers", "lk1", APP, 2.4, 5.0, 180)
    # the plant room: this board still feeds half the shops
    on("plant", "e", 4.0, "switchboard", n=5); on("plant", "n", 2.0, "boiler", 1.0); on("plant", "w", 5.6, "pipe_run", w=6.0, n=4, top=4.2); at("plant", 1.8, 5.8, "generator", 90); at("plant", 4.4, 7.8, "haz_drum", n=2); at("plant", 3.4, 3.8, "stain", w=2.4, cell=14); lamp("plant", 3.0, 4.6, RED, 1.2, 9, 3.2); box("plant", "tools", "Plant Toolbox", "place_hardware", .8, 8.4, [.6, .4, .35], 0, kind="toolbox"); foe("plant", "pl1", "zombie_riot", 3.2, 2.6, 180)
    on("crib", "w", 2.6, "rack", .3, w=3.6, fill="boxes", full=.7); on("crib", "w", 6.4, "tool_chest", .3); on("crib", "n", 3.4, "rack", .3, w=3.0, fill="boxes", full=.6); at("crib", 4.4, 2.4, "weld_cart", 40); at("crib", 3.2, 5.0, "steel_table", 90, w=1.8); lamp("crib", 3.0, 4.0, WARM, 1.1, 8, 3.2); box("crib", "cage", "Tool Crib", "college_crib", .8, 7.6, [.9, 1.5, .6], 90); foe("crib", "cr1", APP, 2.6, 6.4, 180)


def shops(s):
    on, at, lamp, box, foe = s.on, s.at, s.lamp, s.box, s.foe
    # diesel and auto
    at("auto", 4.6, 6.4, "car_lift", 0, up=.18); at("auto", 11.8, 6.4, "car_lift", 0, up=1.7); at("auto", 17.6, 8.6, "engine_stand", 10); at("auto", 21.6, 8.4, "engine_stand", -20, color=[.12, .28, .18]); on("auto", "s", 3.0, "tool_chest", .3); on("auto", "s", 4.0, "tool_chest", .3, color=BLUE); on("auto", "s", 8.4, "tyre_rack", .4, n=6); on("auto", "s", 14.4, "steel_table", .4, w=2.6); on("auto", "s", 19.0, "machine", .5, kind="press")
    at("auto", 23.4, 2.6, "haz_drum", n=3); at("auto", 11.8, 5.0, "stain", w=3.4, cell=14); at("auto", 4.6, 8.6, "stain", w=2.6, cell=14); at("auto", 18.0, 4.0, "mess", rad=2.4, n=30); on("auto", "w", 1.6, "sinks", .03, n=2); at("auto", 11.8, 6.6, "engine_drop", 0)
    lamp("auto", 5.0, 6.0, WARM, 1.2, 10, 3.6); lamp("auto", 13.0, 6.0, COLD, 1.0, 10, 3.6); lamp("auto", 20.6, 7.0, WARM, 1.0, 9, 3.6); box("auto", "parts", "Parts Washer", "place_hardware", 23.6, 10.8, [1.0, 1.0, .7], 0); box("auto", "chest", "Snap Chest", "college_shop", 16.8, 10.9, [.8, 1.1, .5], 0); foe("auto", "au1", APP, 8.2, 8.6, 0); foe("auto", "au2", "zombie_brute", 15.0, 5.4, 270); foe("auto", "au3", APP, 21.0, 5.0, 180)
    # the welding shop: booths, a crane on rails, his last lesson
    at("weld", 16.4, .16, "weld_booths", 180, n=10, broken=[4, 5]) ; at("weld", 16.0, 12.4, "crane_rail", 0, w=28.0, span=15.0, y=3.75, at=.62, trolley=-.1, hook=2.3)
    at("weld", 9.4, 8.6, "weld_table", 4, w=2.4); at("weld", 14.6, 14.6, "weld_table", 90, w=2.4); at("weld", 21.4, 9.0, "weld_table", -6, w=2.4); at("weld", 24.4, 15.0, "plasma_table", 0); at("weld", 28.6, 9.4, "engine_welder", 90); on("weld", "e", 16.4, "steel_rack", .5, w=6.0); on("weld", "s", 25.0, "machine", .6, kind="press", color=[.20, .30, .40]); on("weld", "w", 11.0, "machine", .5, kind="drill"); on("weld", "w", 12.6, "machine", .4, kind="grinder")
    at("weld", 3.0, 14.6, "weld_cart", 60); at("weld", 20.0, 16.4, "weld_cart", -30); at("weld", 27.4, 4.2, "weld_cart", 150); at("weld", 17.0, 11.6, "welded_crane", 200); at("weld", 11.6, 12.0, "weld_screen", 20, w=2.4); at("weld", 22.4, 12.2, "weld_screen", -64, w=2.4)
    at("weld", 22.0, 7.0, "cable_run", 0, pts=[[6.0, 2.0], [2.0, .6], [-2.0, 1.4], [-6.0, .2], [-10.0, 1.0]], n=3); at("weld", 26.0, 12.0, "cable_run", 0, pts=[[2.4, -1.6], [0.0, .6], [-3.4, 1.2], [-6.0, -.4]], n=3)
    # the half by the big doors: what the class left there, and what somebody can stand behind while he strikes his arc
    at("weld", 7.0, 15.0, "plate_stack", 24, w=2.4); at("weld", 11.6, 17.9, "trailer_frame", 4, w=4.4); at("weld", 20.4, 14.0, "plate_stack", -70, w=2.2); at("weld", 5.0, 11.6, "big_pipe", 34, w=2.6, rad=.66); at("weld", 15.4, 17.4, "bottle_rack", 90, n=8); at("weld", 26.4, 19.4, "bottle_rack", 0, n=6)
    at("weld", 5.8, 18.2, "weld_table", 80, w=2.0); at("weld", 8.8, 13.0, "weld_screen", 70, w=2.2); at("weld", 19.4, 18.6, "weld_screen", 12, w=2.4); at("weld", 9.4, 20.6, "weld_cart", 20); at("weld", 13.2, 15.4, "scrap_heap", 0, rad=1.0, n=26); at("weld", 28.6, 14.6, "big_pipe", 100, w=2.0, rad=.52)
    at("weld", 10.0, 16.0, "cable_run", 0, pts=[[4.0, -1.4], [1.0, .4], [-2.0, -.6], [-5.0, 1.6]], n=3); at("weld", 24.0, 19.0, "stain", w=3.0, cell=6); at("weld", 12.0, 14.0, "mess", rad=2.6, n=26); lamp("weld", 9.0, 16.6, COLD, 1.1, 11, 3.9); lamp("weld", 21.0, 17.6, WARM, 1.1, 11, 3.9)
    for x, z, w, c in ((8.0, 12.0, 3.0, 6), (17.0, 9.0, 3.4, 6), (24.0, 11.6, 2.8, 14), (5.0, 17.6, 3.0, 13), (15.0, 17.0, 2.6, 2), (11.6, 5.0, 2.6, 6)): at("weld", x, z, "stain", w=w, cell=c)
    for x, z, c, e in ((5.0, 10.0, WARM, 1.0), (16.0, 6.0, COLD, 1.0), (17.0, 13.6, (1.0, .56, .26), 1.6), (27.0, 8.0, RED, 1.2), (26.0, 17.0, COLD, .8)): lamp("weld", x, z, c, e, 12, 3.9)
    box("weld", "locker", "Flux's Locker", "college_flux", 31.4, 21.2, [.6, 1.9, .5], 0, kind="locker"); box("weld", "gang", "Gang Box", "college_shop", 1.1, 8.8, [1.2, .9, .7], 90); foe("weld", "flux", "old_flux", 17.0, 9.6, 180); foe("weld", "we1", APP, 7.0, 15.6, 90); foe("weld", "we2", APP, 27.0, 18.0, 270)
