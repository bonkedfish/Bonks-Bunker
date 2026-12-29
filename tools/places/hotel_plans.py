#!/usr/bin/env python3
"""hotel_plans.py - D-226 writes data/landmarks/places/hotel_*.json: the hotels round the Crowne Plaza (run from the project root, then build_places and place_on_map.py).
Each hotel has its own file in tools/places/hotels/ (outline, facade, floors, rooms and who lived in them); the common tools are in hotel_kit.py, the guest rooms in hotel_rooms.py.
Usage: python3 tools/places/hotel_plans.py [name ...]   (names of the files; none = all)"""
import importlib, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hotel_kit import write

ALL = ["crowne", "campus", "atrium", "roadside"]
PYLON = {  # letters, face, ink, second board
    "hampton": ("HAMPTON INN", [.12, .20, .40], [.94, .92, .86], "FAMILIES ONLY"), "fairfield": ("FAIRFIELD INN", [.16, .26, .30], [.94, .90, .78], "NO VACANCY"), "candlewood": ("CANDLEWOOD", [.18, .30, .22], [.94, .88, .70], "WE ARE 38"),
    "tru_home2": ("TRU + HOME2", [.14, .36, .60], [.94, .93, .88], "POOL IS NEUTRAL"), "holiday_inn": ("HOLIDAY INN", [.12, .32, .20], [.95, .92, .84], "TOLL: BOOTS"), "la_quinta": ("LA QUINTA", [.18, .38, .36], [.98, .84, .40], "EXACT CHANGE"),
    "comfort_inn": ("COMFORT INN", [.38, .18, .30], [.96, .86, .60], "BUS TO 22ND AVE"), "americinn": ("AMERICINN", [.40, .14, .12], [.95, .92, .84], "HUNTERS WELCOME"), "quality_inn": ("QUALITY INN", [.14, .30, .24], [.96, .80, .36], "GRADE: C MINUS"),
    "younes_center": ("CONVENTION CENTER", [.20, .19, .18], [.94, .90, .80], "TAKE A NUMBER"), "holiday_express": ("HOLIDAY INN EXPRESS", [.14, .30, .46], [.94, .93, .88], "FULL. TRY 2027"), "microtel": ("MICROTEL", [.22, .34, .26], [.94, .90, .76], None),
    "country_inn": ("COUNTRY INN", [.22, .30, .22], [.94, .90, .76], None), "days_inn": ("DAYS INN", [.80, .60, .14], [.14, .20, .36], "DAYS: 1,204"), "clarion": ("CLARION INN", [.40, .16, .12], [.95, .90, .78], None)}


def board(name, face, ink, second):
    w = max(3.6, .42 * len(name) + .8); r = [{"y": 8.2, "w": w, "h": 2.0, "text": name, "font": "oswald", "size": .74, "face": face, "ink": ink, "lit": 1}]
    return r + ([{"y": 6.2, "w": w, "h": 1.3, "text": second, "font": "oswald", "size": .4, "face": [.80, .77, .66], "ink": [.12, .12, .13], "lit": -1}] if second else [])


if __name__ == "__main__":
    from hotel_sites import grounds, ground_of, ground_y, other_lots
    mods = {n: importlib.import_module("hotels." + n) for n in ALL}; made = {n: m.places() for n, m in mods.items()}; every = [h for hs in made.values() for h in hs.values()]
    for h in every: h.done()
    for h in every:  # joined and neighbouring houses stand on one level, the others on their own ground
        k = h.key; g = -1.95 if k.startswith(("crowne", "hampton", "candlewood", "tru_", "la_q", "comfort")) else -1.72 if k in ("holiday_inn", "holiday_south", "holiday_west") else -3.2 if k in ("fairfield", "younes_center") else -2.25 if k.startswith("clarion") else None
        h.d["terrain_y"] = g if g is not None else round(ground_y(*h.d["at"]), 2)
    # the ground is shared out in one go, so all are drawn whichever is written; lots keep away from neighbours on another level
    level = {h.key: h.d["terrain_y"] for h in every}; taken = [(g, level[h.key]) for h in every for g in ground_of(h)] + [(g, None) for g in other_lots()]
    for k, v in PYLON.items():
        h = next(q for q in every if q.key == k); own = [g.buffer(13 if y is not None and abs(y - level[k]) > .05 else 0) for g, y in taken if not (g.equals(ground_of(h)[0]))]; n = len(own)
        grounds(h, own, most=5 if h.d["d"] < 70 else 6, cars=8, board=board(*v)); taken += [(g, level[k]) for g in own[n:]]
    for n in sys.argv[1:] or ALL:
        m = mods[n]; hs = made[n]; words = {"%s_%s" % (h.key, k): v for h in hs.values() for k, v in h.words().items()}
        lore = "data/lore/hotels_%s.json" % n; os.makedirs("data/lore", exist_ok=True); open(lore, "w").write(json.dumps({"note": "D-226 what can be read in the hotels. WRITTEN BY tools/places/hotel_plans.py from tools/places/hotels/%s.py (PlaceNotes puts them there; format: notes.json)." % n, "notes": words}, indent="\t", ensure_ascii=False) + "\n")
        print(lore, len(words), "notes")
        write({k: h.done() for k, h in hs.items()}, "data/landmarks/places/hotel_%s.json" % n, "D-226 %s WRITTEN BY tools/places/hotel_plans.py - change it in tools/places/hotels/%s.py (format: tools/landmarks/places/tall_shell.gd)." % (" ".join(m.__doc__.split(".")[0].split()) + ".", n))
