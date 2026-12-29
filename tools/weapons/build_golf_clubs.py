#!/usr/bin/env python3
"""build_golf_clubs.py - D-227 the two golf clubs that are weapons: assets/weapons/real/iron_seven.glb and driver_handicap.glb (run from the project root). They lie in the hand like
bat_baseball.glb: the grip round z 0, the shaft along -z, the club face to +y; metres. The Handicap is a driver whose head has been drilled, loaded with lead and studded with blazer
buttons. Needs numpy only."""
import json, math, struct
import numpy as np
MATS = {"rubber": ([.045, .045, .05], 0, .82), "steel": ([.60, .61, .62], 1, .28), "tape": ([.55, .50, .38], 0, .9), "wood": ([.17, .035, .03], .1, .22), "gold": ([.72, .52, .20], 1, .30), "lead": ([.20, .20, .21], .8, .55), "blood": ([.15, .02, .015], 0, .6), "green": ([.05, .16, .09], 0, .5)}


class Mesh:
    def __init__(self): self.p = {}

    def add(self, mat, v, f):
        """v (n, 3), f triangles; normals smoothed where faces meet at less than 40 degrees"""
        v, f = np.asarray(v, float), np.asarray(f, int); fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); ar = np.linalg.norm(fn, axis=1); k = ar > 1e-12; f, fn = f[k], fn[k] / ar[k][:, None]
        by = {}
        for i, t in enumerate(f):
            for a in t: by.setdefault(tuple(np.round(v[a], 6)), []).append(i)
        V, N = [], []
        for i, t in enumerate(f):
            for a in t:
                near = [j for j in by[tuple(np.round(v[a], 6))] if fn[j] @ fn[i] > .76]; n = fn[near].sum(0); V.append(v[a]); N.append(n / np.linalg.norm(n))
        q = self.p.setdefault(mat, [[], []]); q[0] += V; q[1] += N

    def loft(self, mat, rings, cap=True):
        n = len(rings[0]); v = [p for r in rings for p in r]; f = []
        for i in range(len(rings) - 1):
            for j in range(n): a, b, c, d = i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j; f += [(a, b, c), (a, c, d)]
        if cap:
            for i, s in ((0, 1), (len(rings) - 1, -1)):
                v.append(np.mean(rings[i], 0)); c = len(v) - 1
                for j in range(n): f.append((c, i * n + (j + 1) % n, i * n + j) if s > 0 else (c, i * n + j, i * n + (j + 1) % n))
        self.add(mat, v, f)

    def rod(self, mat, prof, n=14):  # [(z, r)] from +z to -z
        a = np.linspace(0, 2 * np.pi, n, endpoint=False); self.loft(mat, [np.stack([np.cos(a) * r, np.sin(a) * r, np.full(n, z)], 1) for z, r in prof])

    def ball(self, mat, c, h, n=12, m=7, power=2.0):
        rings = []
        for i in range(1, m):
            t = math.pi * i / m - math.pi / 2; a = np.linspace(0, 2 * np.pi, n, endpoint=False); r = math.cos(t)
            sg = lambda x: np.sign(x) * np.abs(x) ** (2 / power)
            rings.append(np.asarray(c) + np.stack([sg(np.cos(a)) * r * h[0], sg(np.sin(a)) * r * h[1], np.full(n, math.sin(t)) * -h[2]], 1))
        self.loft(mat, rings)

    def save(self, path, name):
        blob, views, acc, prims, mats = b"", [], [], [], []
        for k, (V, N) in self.p.items():
            V, N = np.array(V, "<f4"), np.array(N, "<f4"); uv = np.stack([V[:, 2] * 4, V[:, 0] * 4 + V[:, 1] * 4], 1).astype("<f4"); idx = np.arange(len(V), dtype="<u4"); at = {}
            for nm, a, ty in (("POSITION", V, "VEC3"), ("NORMAL", N, "VEC3"), ("TEXCOORD_0", uv, "VEC2"), ("i", idx, "SCALAR")):
                views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes}); blob += a.tobytes()
                acc.append({"bufferView": len(views) - 1, "componentType": 5125 if nm == "i" else 5126, "count": len(a), "type": ty, **({"min": V.min(0).tolist(), "max": V.max(0).tolist()} if nm == "POSITION" else {})}); at[nm] = len(acc) - 1
            i = at.pop("i"); c, me, ro = MATS[k]; mats.append({"name": k, "pbrMetallicRoughness": {"baseColorFactor": [*c, 1], "metallicFactor": me, "roughnessFactor": ro}}); prims.append({"attributes": at, "indices": i, "material": len(mats) - 1})
        g = json.dumps({"asset": {"version": "2.0", "generator": "build_golf_clubs.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": name, "mesh": 0}], "meshes": [{"name": name, "primitives": prims}], "materials": mats, "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
        g += b" " * (-len(g) % 4); blob += b"\0" * (-len(blob) % 4)
        open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(g) + len(blob)) + struct.pack("<II", len(g), 0x4E4F534A) + g + struct.pack("<II", len(blob), 0x004E4942) + blob); print(path, sum(len(v[0]) // 3 for v in self.p.values()), "triangles")


def shaft(m, end, wrap):
    m.rod("rubber", [(.100, .006), (.099, .0148), (.09, .0152)] + [(.085 - i * .012, .0142 + .0006 * (i % 2) - .00012 * i) for i in range(22)] + [(-.185, .0105), (-.186, .008)], 16)
    m.rod("steel", [(-.18, .0074)] + [q for i in range(5) for q in ((-.25 - i * (end - .3) / 5, .0072 - i * .0003), (-.252 - i * (end - .3) / 5, .0069 - i * .0003))] + [(-end, .0052)], 12)
    if wrap:
        for i in range(wrap): m.rod("tape", [(-.20 - i * .021, .0088), (-.205 - i * .021, .0100), (-.216 - i * .021, .0100), (-.221 - i * .021, .0088)], 12)


def iron():
    m = Mesh(); L = .86; shaft(m, L, 0); m.rod("rubber", [(-L + .03, .0068), (-L + .028, .0085), (-L, .0088)], 12)
    m.loft("steel", [np.stack([np.cos(a) * r + x, np.sin(a) * r + y, np.full(12, z)], 1) for a in [np.linspace(0, 2 * np.pi, 12, endpoint=False)] for z, r, x, y in ((-L, .0075, 0, 0), (-L - .03, .0085, 0, 0), (-L - .045, .0095, 0, .004))])
    out = [(.000, -.030), (.012, -.058), (.040, -.074), (.070, -.080), (.084, -.066), (.082, -.036), (.060, -.012), (.030, .002), (.006, .004)]   # the blade: y along the sole, z down
    lof = math.radians(33); f = []
    for t, s in ((-.0035, 1.0), (-.0045, .97), (.0045, .97), (.0035, 1.0)):
        c = np.mean(out, 0); f.append([((-t) * math.cos(lof) + (z - c[1]) * s * math.sin(lof) * .4, c[0] + (y - c[0]) * s, -L - .03 + c[1] + (z - c[1]) * s) for y, z in out])
    m.loft("steel", [np.array(r) for r in f])
    for i in range(6): m.loft("lead", [np.array([(.0052 + .0005 * k, .018, -L - .056 - i * .0065 - .001), (.0052 + .0005 * k, .066, -L - .062 - i * .0065 - .001), (.0052 + .0005 * k, .066, -L - .062 - i * .0065 + .001), (.0052 + .0005 * k, .018, -L - .056 - i * .0065 + .001)]) + [(-.0045 + (-L - .056 - i * .0065 + L + .07) * .22) * 0, 0, 0] for k in (-14, 1)], True)
    m.ball("blood", [.002, .052, -L - .082], [.007, .022, .014]); return m


def driver():
    m = Mesh(); L = .94; shaft(m, L, 7); m.rod("gold", [(-L + .05, .0075), (-L + .048, .0095), (-L + .02, .0095), (-L + .018, .0075)], 12); m.rod("lead", [(-L + .02, .0075), (-L - .03, .0100)], 12)
    c = [0, .036, -L - .052]; m.ball("wood", c, [.046, .062, .036], 24, 12, 2.6); m.ball("lead", [.012, .036, -L - .075], [.036, .048, .016], 20, 8, 3.0)
    m.loft("steel", [np.array([(x, .036 + math.cos(a) * .050 * s, -L - .052 + math.sin(a) * .028 * s) for a in np.linspace(0, 2 * np.pi, 18, endpoint=False)]) for x, s in ((-.040, .96), (-.0475, 1.0), (-.0495, .97))])
    for i in range(9):   # gold blazer buttons, driven in
        a = i * 2 * np.pi / 9 + .2; m.ball("gold", [.012 + .010 * math.cos(a * 3), .036 + math.cos(a) * .046, -L - .046 + math.sin(a) * .030], [.0085, .0085, .0065], 10, 6)
    for i in range(4): m.rod("tape", [(-.55 - i * .022, .0085), (-.557 - i * .022, .0098), (-.566 - i * .022, .0098), (-.573 - i * .022, .0085)], 10)
    m.ball("blood", [-.050, .046, -L - .058], [.003, .020, .012]); return m


iron().save("assets/weapons/real/iron_seven.glb", "iron_seven"); driver().save("assets/weapons/real/driver_handicap.glb", "driver_handicap")
