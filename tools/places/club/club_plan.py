#!/usr/bin/env python3
"""club_plan.py - D-227 writes data/landmarks/places/club.json (the Kearney Country Club: clubhouse with grounds, cart barn, halfway house, greenkeeper's shed), its notes
(data/lore/club.json) and the ground under it (entry "country_club" of data/map/landmarks.json: level steps, holes, drives). Run from the project root, then place_on_map.py, then
build_places -- --only=kcc_clubhouse,kcc_cart_barn,kcc_halfway,kcc_greenkeeper. Change it in tools/places/club/*.py. Frame of the clubhouse: x east, z south, origin = map (-153, -2394).
Uses the wall finder of regional_plan.py (D-226) with this house's own rooms."""
import json, os, re, sys
sys.path[:0] = ["tools/places", "tools/places/club"]
import regional_plan as kit
import club_house_plan as house, club_outside as outside, club_sheds as sheds
Y = 28.6                       # the club's level, metres over the map's datum
AT = [-153.0, -2394.0]
CELLAR = [[-0.2, -23.6, 9.95, -9.8], [1.9, -29.3, 3.7, -23.6]]     # what is dug out under and behind the house
STAIR_DOWN = [7.98, -21.4, 9.92, -17.0]


def clubhouse():
    kit.RECTS, kit.ROOMS, kit.OPEN, kit.DOORS, kit.EXTRA, kit.TITLES = house.RECTS, house.ROOMS, house.OPEN, list(house.DOORS), house.EXTRA, house.TITLES
    kit.HALLS = ("foyer", "stairhall", "landing", "cor", "ballroom")
    p = {"name": "Kearney Country Club", "silent": True, "at": AT, "rot": 0.0, "terrain_y": Y, "w": 48.0, "d": 48.0, "ways": [968031951, 968031952], "roads": [334903864], "rects": house.RECTS, "top": 7.0, "ceil": 3.2, "storeys": 2, "roof_y": 6.96, "low_top": 3.8, "low_roof": 3.6, "radius": 140,
         "start": [-15.0, 15.0], "reach": [[17, .12, -10], [11.6, 3.6, -15], [4, 3.6, -4], [4, -3.4, -20]], "chunks": [[-24, -6, -6, 4, "a"], [-24, -24, -6, -6, "w"], [-6, -24, 10, -13.5, "n"], [-6, -13.5, 10, -6, "b"], [10, -24, 24, -6, "c"]],
         "wells": [[10, -24, 24, -6], [-18.92, -12.5, -14.0, -6.2], [7.98, -20.4, 9.92, -17.1]], "floor_wells": [STAIR_DOWN], "dug": CELLAR, "roof_wells": [], "frame": [.74, .72, .65], "curtain": [.52, .46, .36], "steel_door": [.14, .24, .18], "coping": [.6, .58, .5], "roof": ["asphalt", [.3, .29, .28]]}
    p["skin"] = outside.skin(); p["openings"] = house.OPENINGS; p["parts"] = kit.parts()
    p["rooms"] = [[*r[1:5], r[5], {**({"lv": 1} if r[0] else {}), **r[6]}] for r in house.ROOMS.values()]
    p["out"] = outside.everything(house.OPENINGS)
    try:
        import club_rooms
        p.update(club_rooms.furnish(house.ROOMS, kit.on_outline))
    except ImportError: p.update({"in": [], "lights": [], "loot": [], "spawns": [], "doors": []})
    p["spawns"] = p["spawns"] + sheds.outside_foes(); p["nodes"] = [["res://scripts/ai/bosses/club_hearing.gd", "Hearing", {}], ["res://scripts/world/club_manners.gd", "Manners", {}]]
    p["in"] = p["in"] + kit.plates(); p["lights"] = p["lights"] + outside.lamps()
    p["foot"] = [q[:4] for q in house.RECTS]
    return p


def ground():
    """The site in steps instead of one plate: house, pool, parking, courts; between them the hill as it is."""
    raw = open("data/map/landmarks.json").read(); i = raw.index('\t"country_club": {'); j = raw.index("\n\t}", i) + 3
    e = json.loads("{" + raw[i:j] + "}")["country_club"]
    e["note"] = "Kearney Country Club, 2800 19th Ave (D-079, D-080, anew D-227): the golf course (tee signs, flags, the playable round) and the ground of the whole club; clubhouse, pool, courts and sheds are the places kcc_* (tools/places/club). Origin = clubhouse, map (-153, -2394). The course is painted onto the terrain from ground_paint; it is playable (CourseGolf, D-086); rough_trees line the holes (D-098). Pads, holes, roads and no_plant_rects are written by tools/places/club/club_plan.py."
    old = [r for r in e["no_plant_rects"] if r not in ([-48, -46, 90, 116], [-60, -46, 90, 115])]
    mine = [[-29, -34, 27, 13], [-32, 4, 2, 35], [-8, 30, 13, 116], [-38, 43, -5, 66], [14, -44, 54, -4], [55, 38, 97, 82], [16, 20, 49, 52]]
    e["terrain_y"] = Y; e.pop("terrain_pad", None); e["terrain_pad_blend_m"] = 6.0
    e["terrain_pads"] = [[-28, -32, 27, 12.5], [14, -41.5, 53, -4], [-37, 44.5, -6, 63.5, 25.2], [56, 40, 96, 81, 21.05]] + sheds.PADS
    e["ground_holes"] = [[30.0, -34.0, 46.0, -13.0]] + CELLAR
    e["no_plant_rects"] = mine + [r for r in old if r not in mine]
    e["exclusions"] = [[x, z, 9] for x, z in ((-16, -14), (0, -14), (16, -14), (-15, -2), (28, -38), (32, 35), (-38, 90), (-38, 104), (70, 60), (86, 60), (-20, 54))]
    e["replaces_osm_ways"] = [968031951, 968031952, 492456541, 492456640]
    e["replaces_roads"] = [334903864]; e["roads"] = outside.roads()
    e["plants_file"] = "res://data/landmarks/country_club_plants.json"; e["plants_free"] = True
    e = {k: e[k] for k in ("note", "lat", "lon", "rotation_deg", "scene", "replaces_osm_ways", "replaces_roads", "roads", "exclusions", "terrain_y", "terrain_pads", "terrain_pad_blend_m", "ground_holes", "no_plant_rects", "plants_file", "plants_free", "ground_paint", "rough_trees")}
    f = lambda v: json.dumps(v, ensure_ascii=False)
    body = ",\n".join("\t\t%s: %s" % (f(k), f(v)) for k, v in e.items())
    raw = raw[:i] + '\t"country_club": {\n%s\n\t}' % body + raw[j:]
    json.loads(raw); open("data/map/landmarks.json", "w").write(raw)


def main():
    places = {"kcc_clubhouse": clubhouse(), **sheds.places(Y)}
    f = lambda v: json.dumps(v, ensure_ascii=False)
    rows = []
    for k, p in places.items():
        inner = []
        for q, v in p.items():
            if isinstance(v, list) and v and isinstance(v[0], (list, dict)): inner.append("\t\t\t%s: [\n%s\n\t\t\t]" % (f(q), ",\n".join("\t\t\t\t" + f(e) for e in v)))
            else: inner.append("\t\t\t%s: %s" % (f(q), f(v)))
        rows.append('\t\t"%s": {\n%s\n\t\t}' % (k, ",\n".join(inner)))
    open("data/landmarks/places/club.json", "w").write('{\n\t"note": "Written by tools/places/club/club_plan.py (D-227): change it there.",\n\t"places": {\n%s\n\t}\n}\n' % ",\n".join(rows))
    json.load(open("data/landmarks/places/club.json")); ground()
    p = places["kcc_clubhouse"]; print("club: %d rooms, %d walls, %d pieces inside, %d outside, %d loot, %d enemies" % (len(p["rooms"]), len(p["parts"]), len(p["in"]), len(p["out"]), len(p["loot"]), len(p["spawns"])))


if __name__ == "__main__": main()
