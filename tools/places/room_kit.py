"""room_kit.py - D-227 a house planned as rooms: rooms are rectangles, the partitions between them follow from the rooms and the doors (the method of regional_plan.py, for any house).
House(rects, rooms, open, doors, extra).parts() -> "parts" of the plan; .plates(titles, halls) -> door plates; write() -> data/landmarks/places/<file>.json.
room = [storey, x0, z0, x1, z1, look, {options}]; open = pairs of rooms that are one space; door = (storey, axis, at, middle, width, kind, options); extra = walls as in the plan.
Used by college_plan.py. Furnishing: Set in regional_rooms.py."""
import json
PT = .16


class House:
    def __init__(self, rects, rooms, open, doors, extra=()):
        self.rects, self.rooms, self.open, self.doors, self.extra = rects, rooms, open, doors, list(extra)

    def on_outline(self, lv, axis, at, s):
        """Is there an outer wall of this storey at this spot?"""
        i = 1 if axis == "x" else 0; j = 1 - i
        f = lambda a: any(q[i] < a < q[i + 2] and q[j] < s < q[j + 2] and q[4] > lv for q in self.rects)
        return f(at - .05) != f(at + .05)

    def parts(self):
        R = self.rooms; lines, gaps = {}, {}
        def cover(lv, axis, at, a, b): lines.setdefault((lv, axis, round(at, 3)), []).append((a, b))
        for r in R.values():
            lv, x0, z0, x1, z1 = r[:5]
            cover(lv, "x", z0, x0, x1); cover(lv, "x", z1, x0, x1); cover(lv, "z", x0, z0, z1); cover(lv, "z", x1, z0, z1)
        for a, b in self.open:
            p, q = R[a], R[b]; hit = 0
            for axis, i in (("x", 2), ("z", 1)):
                j = 3 - i
                for at in {p[i], p[i + 2]} & {q[i], q[i + 2]}:
                    lo, hi = max(p[j], q[j]), min(p[j + 2], q[j + 2])
                    if hi - lo > .1 and (p[i] == at) != (q[i] == at): gaps.setdefault((p[0], axis, round(at, 3)), []).append((lo, hi)); hit += 1
            if not hit: print("OPEN BUT APART", a, b)
        for e in self.extra: gaps.setdefault((e[5].get("lv", 0), e[0], e[1]), []).append((e[2], e[3]))
        out = []; left = list(self.doors)
        for (lv, axis, at), runs in sorted(lines.items()):
            free = gaps.get((lv, axis, at), [])
            cuts = sorted({v for r in runs + free for v in r} | {v for q in self.rects for v in ((q[0], q[2]) if axis == "x" else (q[1], q[3]))})
            run = None; mine = []
            for a, b in zip(cuts, cuts[1:]):
                if b - a < .01: continue
                m = (a + b) / 2
                wall = any(x < m < y for x, y in runs) and not any(x < m < y for x, y in free) and not self.on_outline(lv, axis, at, m)
                if wall and run and abs(run[1] - a) < .01: run[1] = b
                elif wall: run = [a, b]; mine.append(run)
                else: run = None
            for a, b in mine:
                holes = [d for d in left if d[0] == lv and d[1] == axis and abs(d[2] - at) < .01 and a < d[3] < b]
                for h in holes: left.remove(h)
                out.append([axis, at, a, b, [[h[3], h[4], h[5], h[6]] for h in sorted(holes, key=lambda h: h[3])], {"lv": lv} if lv else {}])
        for d in left: print("DOOR IN NO WALL", d)
        return out + self.extra

    def plates(self, titles, halls):
        """A plate beside the door of every room of `titles`, on the side of the hall."""
        out = []
        for name, text in titles.items():
            lv, x0, z0, x1, z1 = self.rooms[name][:5]; q = (x0, z0, x1, z1)
            for d in self.doors:
                if d[0] != lv or d[5] not in ("swing", "arch", "open", "none"): continue
                i, j = (1, 0) if d[1] == "x" else (0, 1)
                if not (abs(d[2] - q[i]) < .01 or abs(d[2] - q[i + 2]) < .01) or not q[j] < d[3] < q[j + 2]: continue
                way = -1 if abs(d[2] - q[i]) < .01 else 1
                at = d[2] + way * .5; hall = [k for k, r in self.rooms.items() if r[0] == lv and r[1 + i] < at < r[3 + i] and r[1 + j] < d[3] < r[3 + j]]
                if not hall or not hall[0].startswith(halls): continue
                w = max(d[4], 1.5 if d[4] >= 1.0 and d[5] != "arch" else 0) / 2 + .42
                s = d[3] + w if d[3] + w < q[j + 2] - .3 else d[3] - w
                p = [s, d[2] + way * (PT / 2 + .002)] if d[1] == "x" else [d[2] + way * (PT / 2 + .002), s]
                yaw = (180 if way > 0 else 0) if d[1] == "x" else (-90 if way > 0 else 90)
                out.append(["plate", round(p[0], 2), round(p[1], 2), yaw, {"text": text}]); break
            else: print("no plate for", name)
        return out


def write(path, note, places):
    f = lambda v: json.dumps(v, ensure_ascii=False); blocks = []
    for key, p in places.items():
        rows = []
        for k, v in p.items():
            if isinstance(v, list) and v and isinstance(v[0], (list, dict)): rows.append("\t\t\t%s: [\n%s\n\t\t\t]" % (f(k), ",\n".join("\t\t\t\t" + f(e) for e in v)))
            else: rows.append("\t\t\t%s: %s" % (f(k), f(v)))
        blocks.append("\t\t%s: {\n%s\n\t\t}" % (f(key), ",\n".join(rows)))
        print("%s: %d rooms, %d walls, %d pieces inside, %d outside, %d loot, %d enemies" % (key, len(p["rooms"]), len(p["parts"]), len(p["in"]), len(p["out"]), len(p["loot"]), len(p["spawns"])))
    s = '{\n\t"note": %s,\n\t"places": {\n%s\n\t}\n}\n' % (f(note), ",\n".join(blocks)); json.loads(s); open(path, "w").write(s)
