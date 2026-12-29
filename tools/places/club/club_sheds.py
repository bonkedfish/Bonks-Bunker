"""club_sheds.py - D-227 the small houses of the Kearney Country Club, each a place of its own (used by club_plan.py): cart barn, greenkeeper's shed, halfway house on the course, pool
house with the snack bar; and who stands about outside. A shed's own frame: x across, z front (-) to back (+), origin = its middle; "at" is map metres, terrain_y its own level."""
W, D, ST = [.74, .72, .65], [.34, .21, .13], [.40, .42, .40]
GREEN, CLAP, STONE, ROOF = [.15, .25, .18], [.71, .68, .59], [.62, .57, .47], [.335, .32, .30]
WARM, COOL = [1.0, .84, .58], [.90, .96, 1.0]
PADS = []          # every shed's level comes with its own entry
MAP = (-153.0, -2394.0)


def shed(name, x, z, rot, y, w, d, top, skin, **o):
    return {"name": name, "silent": True, "at": [round(MAP[0] + x, 2), round(MAP[1] + z, 2)], "rot": rot, "terrain_y": y, "w": w, "d": d, "top": top, "ceil": o.pop("ceil", 2.9), "roof_y": top - .5, "ways": o.pop("ways", []),
            "skin": {"all": skin}, "frame": W, "steel_door": GREEN, "roof": ["asphalt", [.3, .29, .28]], "parts": o.pop("parts", []), "radius": 25, "map_size": "store", "in": [], "lights": [], "loot": [], "spawns": [], **o}


def gable(w, d, y0, y1, axis, color=ROOF, wall=CLAP):
    return ["gable", 0, 0, 0, {"color": color, "mat": "shingle", "soffit": [.62, .59, .51], "fascia": W, "rect": [-w / 2, -d / 2, w / 2, d / 2], "axis": axis, "y0": y0, "y1": y1, "out": .55, "wall": ["siding", wall]}]


def cart_barn(y):
    skin = [[-.6, .5, "ledgestone", STONE], [.5, 3.6, "siding", GREEN]]
    big = lambda a, b: [a, b, .12, 2.7, "open"]
    p = shed("Cart Barn", 32.65, 35.5, 34.4, 25.3, 18.0, 11.0, 3.6, skin, ways=[492456541, 492456640], ceil=3.0,
             walls={"n": [big(-7.6, -4.4), big(-1.6, 1.6), big(4.4, 7.6)], "s": [[-6.5, -4.5, 1.2, 2.3, "glass", {"transom": 0, "broken": [0]}], [5.4, 6.9, .12, 2.3, "steel"]], "e": [[-1.0, 1.0, 1.0, 2.3, "glass", {"transom": 0}]]},
             rooms=[[-9, -5.5, 9, 5.5, "warehouse"]])
    p["parts"] = [["z", 4.2, 1.6, 5.5, [[3.4, 1.5, "swing", {"way": 1}]]], ["x", 1.6, 4.2, 9.0, []]]
    p["rooms"] = [[-9, -5.5, 9, 1.6, "warehouse"], [-9, 1.6, 4.2, 5.5, "warehouse"], [4.2, 1.6, 9, 5.5, "kc_service"]]
    p["out"] = [gable(18, 11, 3.6, 6.4, "x", wall=GREEN), ["wall_word", 0, -5.68, 0, {"y": 3.15, "text": "CART BARN", "font": "bebas", "size": .42, "ink": W}], ["club_cart", -6.4, -8.4, 164, {"number": "11", "bags": 2}], ["club_cart", 1.2, -8.0, 200, {"number": "4", "tilt": 0, "bags": 1}],
                ["club_paving", 0, 0, 0, {"rects": [[-9.4, -10.4, 9.4, -5.65]], "y": .04, "mat": "concrete", "color": [.42, .41, .38], "weeds": 30}], ["drum", 9.6, -6.4, 0, {"lit": True}], ["club_board", 3.0, -6.4, 0, {"lines": "CARTS RETURN BY DUSK|WALKERS RETURN BY LUCK", "w": 1.9, "h": .8, "foot": .9, "paint": "raider"}]]
    p["in"] = [["club_cart", x, z, yaw, {"number": n, "bags": b, "tilt": t}] for x, z, yaw, n, b, t in ((-7.2, -1.6, 0, "2", 1, 0), (-4.9, -1.2, 4, "3", 0, 0), (-2.6, -1.7, -3, "5", 1, 0), (-.2, -1.3, 2, "8", 0, 0), (4.6, -2.4, -24, "9", 2, 0), (7.0, -.6, 95, "13", 0, 88))]
    p["in"] += [["racking", -6.6, 4.9, 180, {"w": 3.6}], ["club_bags", -2.0, 4.98, 180, {"n": 7}], ["club_packs", 1.4, 4.2, 200, {}], ["club_balls", 1.6, -3.4, 0, {"rad": 1.8, "n": 40}], ["mess", -4.0, 2.6, 0, {"rad": 1.6, "n": 16}], ["bedroll", 8.0, 2.6, 90, {"color": GREEN}], ["bedroll", 8.0, 4.0, 86, {"color": [.4, .11, .09]}],
                ["low_table", 6.2, 2.7, 0, {}], ["club_board", -8.86, -1.6, 90, {"lines": "TIPS|ARE NOT|OPTIONAL", "w": 1.1, "h": .8, "foot": 0, "y": 1.7, "size": .2}]]
    p["lights"] = [[-5.0, 2.7, -1.0, WARM, 1.8, 9], [4.0, 2.7, -1.6, WARM, 1.6, 9], [6.6, 2.6, 3.6, WARM, 1.0, 5], [0, 3.0, -7.2, WARM, 1.4, 9, {"out": True}]]
    p["loot"] = [["bags", "Caddies' Bags", "club_caddie", -.4, 5.0, [.9, 1.0, .5], 180, {"kind": "bag"}], ["bench", "Workbench", "raider_ammo", 8.4, -4.4, [.7, .5, .6], 270], ["coat", "Coat by the Bedroll", "club_caddie", 7.2, 5.0, [.6, .4, .5], 180, {"kind": "bag"}]]
    p["spawns"] = [["barn1", "kcc_caddie", -1.4, 1.0, 0, 0], ["barn2", "kcc_caddie", 2.6, -3.8, 20, 0], ["barn3", "kcc_enforcer", -5.4, -7.0, 0, 0]]
    return p


def greenkeeper(y):
    skin = [[-.6, 3.3, "siding", [.30, .32, .27]]]
    p = shed("Greenkeeper's Shed", -38.0, 96.0, -90, 21.45, 10.0, 7.0, 3.3, skin, walls={"n": [[-3.8, -.8, .12, 2.7, "open"], [1.6, 3.4, 1.0, 2.2, "glass", {"transom": 0}]], "e": [[-1.0, .8, .12, 2.3, "steel"]], "w": [[-1.0, 1.0, 1.1, 2.2, "glass", {"transom": 0, "broken": [0]}]]},
             rooms=[[-5, -3.5, 5, 3.5, "barn"]])
    p["out"] = [gable(10, 7, 3.3, 5.4, "x", [.28, .29, .27], [.30, .32, .27]), ["club_board", -4.4, -4.6, 8, {"lines": "GREENKEEPER|KNOCK, THEN|STAY OUT", "w": 1.3, "h": .9, "foot": .9, "size": .18}], ["pallets", 4.2, -4.6, 8, {"n": 5}], ["sacks", 2.4, -4.4, 0, {}], ["drum", -5.8, -2.4, 0, {}], ["propane", 5.7, 1.6, 90, {}]]
    p["in"] = [["club_cart", -2.4, .4, 182, {"number": "1", "bags": 0}], ["racking", 1.6, 2.9, 180, {"w": 3.4}], ["counter", 4.4, 1.0, 270, {"w": 2.2, "regs": [], "front": ["wood", [.4, .3, .2]]}], ["bedroll", 3.8, -2.4, 90, {"color": GREEN}], ["club_flags", -4.6, 2.6, 90, {}] if False else ["club_bags", -3.2, 3.1, 180, {"n": 4}],
               ["mess", .4, -.6, 0, {"rad": 1.6, "n": 14}], ["sacks", -4.2, 2.4, 20, {}]]
    p["lights"] = [[.4, 2.6, .2, WARM, 1.7, 8]]
    p["loot"] = [["tools", "Tool Shelf", "raider_ammo", 2.8, 2.9, [1.0, .8, .5], 180], ["tin", "Lunch Tin", "place_kitchen", 4.35, .2, [.4, .3, .3], 270, {"y": 1.05}], ["bag", "Bag of the Greens Committee", "club_caddie", 2.6, -3.0, [.6, .4, .4], 0, {"kind": "bag"}]]
    p["spawns"] = [["green1", "kcc_enforcer", -2.2, -6.0, 0, 0]]
    return p


def halfway(y):
    skin = [[-.6, .55, "ledgestone", STONE], [.55, 3.3, "siding", CLAP]]
    p = shed("Halfway House", 171.0, -97.0, 0, 24.95, 9.0, 6.0, 3.3, skin, walls={"n": [[-3.6, .4, 1.05, 2.4, "drive"], [1.8, 3.4, .12, 2.5, "door"]], "e": [[-1.2, 1.0, 1.0, 2.4, "glass", {"transom": 0, "broken": [0]}]], "s": [[-3.2, -1.6, 1.4, 2.3, "glass", {"transom": 0}]]},
             rooms=[[-4.5, -3, 4.5, 3, "kitchen"]])
    p["out"] = [gable(9, 6, 3.3, 5.6, "x"), ["club_paving", 0, 0, 0, {"rects": [[-5.4, -8.6, 5.4, -3.15]], "y": .04, "weeds": 40}], ["wall_word", -1.6, -3.2, 0, {"y": 2.95, "text": "HALFWAY HOUSE", "font": "bebas", "size": .34, "ink": [.16, .24, .18]}],
                ["club_parasol", -3.0, -6.4, 10, {"up": .04, "state": "open", "n": 4, "color": GREEN}], ["club_parasol", 2.6, -6.8, 40, {"up": .04, "state": "torn", "n": 3, "color": [.4, .11, .09]}], ["club_cart", 6.6, -5.0, 120, {"number": "6", "bags": 1}], ["club_balls", 0, -5.4, 0, {"rad": 1.6, "n": 30}],
                ["club_board", -5.8, -4.4, 20, {"lines": "HOT DOG 4 CAPS|BEER 3 CAPS|HOPE 11 YEARS", "w": 1.5, "h": 1.0, "foot": .9, "size": .19}]]
    p["in"] = [["prep", -1.6, 0.2, 0, {"w": 2.6}], ["griddle", -3.0, 2.5, 180, {"w": 1.4}], ["sink3", .4, 2.55, 180, {}], ["rack", 4.0, 1.6, 270, {"w": 1.6, "fill": "cans", "full": .5}], ["soda", 3.6, -.8, 270, {"w": 1.4}], ["mess", 1.6, .4, 0, {"rad": 1.4, "n": 14}]]
    p["lights"] = [[0, 2.6, .2, WARM, 1.8, 7], [-1.6, 2.6, -4.6, WARM, 1.2, 7, {"out": True}]]
    p["loot"] = [["till", "Snack Till", "bar_register", -.2, -2.55, [.4, .3, .4], 0, {"y": 1.06}], ["fridge", "Beer Fridge", "club_bar", 2.4, 2.5, [.8, 1.7, .6], 180], ["pantry", "Bun Shelf", "place_kitchen", 4.0, 2.4, [.5, 1.2, .5], 270]]
    p["spawns"] = [["half1", "kcc_member", -2.4, -4.8, 0, 0], ["half2", "kcc_caddie", 5.2, -6.8, 60, 0], ["half3", "kcc_member", 1.2, -1.0, 0, 0]]
    return p


def pool_house(y):
    """In the north-west corner of the pool deck: changing rooms and the snack bar."""
    skin = [[-.6, .55, "ledgestone", STONE], [.55, 3.2, "siding", CLAP]]
    p = shed("Pool House", 23.4, -37.2, 180, y, 11.0, 5.0, 3.2, skin, walls={"n": [[-4.9, -1.5, 1.05, 2.4, "drive"], [.5, 2.0, .12, 2.3, "door"], [3.3, 4.8, .12, 2.3, "door"]], "e": [[-1.4, .4, 1.5, 2.3, "glass", {"transom": 0}]], "s": [[-4.4, -2.9, .12, 2.3, "steel"]]},
             rooms=[[-5.5, -2.5, -.5, 2.5, "kitchen"], [-.5, -2.5, 2.6, 2.5, "kc_locker_b"], [2.6, -2.5, 5.5, 2.5, "kc_locker"]], ceil=2.8)
    p["parts"] = [["z", -.5, -2.5, 2.5, []], ["z", 2.6, -2.5, 2.5, []]]
    p["out"] = [gable(11, 5, 3.2, 5.2, "x"), ["wall_word", -3.2, -2.7, 0, {"y": 2.85, "text": "SNACK BAR", "font": "bebas", "size": .34, "ink": [.16, .24, .18]}], ["club_board", 5.0, -3.4, 0, {"lines": "SHOWER BEFORE|YOU SWIM|SHOWER ANYWAY", "w": 1.1, "h": .9, "foot": .8, "size": .16}]]
    p["in"] = [["prep", -3.0, .2, 0, {"w": 2.4}], ["chest_freezer", -1.4, 1.9, 180, {}], ["soda", -4.9, 1.0, 90, {"w": 1.2}], ["club_bench", 1.0, 1.9, 180, {"w": 1.6}], ["club_showers", 2.45, .6, 90, {"n": 2}], ["club_lockers", 5.35, .6, 90, {"n": 6}], ["club_bench", 4.0, 1.9, 180, {"w": 1.4}], ["mess", -3.0, -1.0, 0, {"rad": 1.2, "n": 12}]]
    p["lights"] = [[-3.0, 2.5, 0, WARM, 1.6, 6], [1.0, 2.5, 0, COOL, 1.0, 5], [4.0, 2.5, 0, COOL, 1.0, 5], [-3.2, 2.6, -3.8, WARM, 1.2, 7, {"out": True}]]
    p["loot"] = [["till", "Snack Bar Till", "bar_register", -1.9, -2.05, [.4, .3, .4], 0, {"y": 1.06}], ["freezer", "Ice Cream Freezer", "place_kitchen", -4.7, 2.0, [.8, .9, .6], 180], ["locker", "Pool Locker", "club_locker", 5.0, 1.9, [.5, 1.8, .5], 270, {"kind": "locker"}]]
    p["spawns"] = [["pool1", "kcc_member", -1.0, -5.4, 0, 0]]
    return p


def places(y):
    return {"kcc_cart_barn": cart_barn(y), "kcc_pool_house": pool_house(y), "kcc_halfway": halfway(y), "kcc_greenkeeper": greenkeeper(y)}


def outside_foes():
    """Who stands about on the grounds: [name, enemy, x, z, yaw, storey, {height}] in the clubhouse's frame; the heights are the ground's there, a hand's breadth more."""
    return [["gate1", "kcc_member", 5.6, 95.4, 180, 0, {"y": -6.7}], ["gate2", "kcc_enforcer", -1.6, 97.0, 180, 0, {"y": -6.6}], ["lot1", "kcc_caddie", -20.0, 54.0, 90, 0, {"y": -3.2}], ["ring1", "kcc_member", -8.6, 9.4, 200, 0, {"y": .2}],
            ["porte", "kcc_enforcer", -12.6, 9.2, 180, 0, {"y": .2}], ["terr1", "kcc_member", 7.4, 3.6, 170, 0, {"y": .2}], ["terr2", "kcc_member", 18.6, 5.8, 200, 0, {"y": .2}], ["deck1", "kcc_member", 47.0, -11.0, 250, 0, {"y": .2}], ["court1", "kcc_member", 76.0, 66.0, 90, 0, {"y": -7.2}]]
