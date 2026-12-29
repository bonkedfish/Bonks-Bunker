#!/usr/bin/env python3
"""build_final_grade.py - D-227 "The Final Grade", Old Flux's hammer: the fire axe's handle (grips, holds and animations stay valid) with a head welded from offcuts: a block, a chipping
pick, two side plates, weld beads round the seams. New faces take their steel from the axe blade's part of the texture. Writes assets/weapons/real/hammer_final_grade.glb.
Run from the project root; then --import. Needs numpy."""
import json, math, struct
import numpy as np
SRC, OUT = "assets/weapons/real/axe_fire.glb", "assets/weapons/real/hammer_final_grade.glb"
CUT = -.60           # what lies beyond (z) is the axe's head


def read(path):
    f = open(path, "rb").read(); n = struct.unpack("<I", f[12:16])[0]; j = json.loads(f[20:20 + n]); b = f[28 + n:]
    def acc(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        t = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}[a["componentType"]]; w = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        return np.frombuffer(b, t, a["count"] * w, o).reshape(-1, w)
    return j, b, acc


def main():
    j, b, acc = read(SRC); p = j["meshes"][0]["primitives"][0]; A = p["attributes"]
    P, N, U, I = acc(A["POSITION"]).astype(float), acc(A["NORMAL"]).astype(float), acc(A["TEXCOORD_0"]).astype(float), acc(p["indices"]).reshape(-1, 3)
    c = P[I].mean(1); keep = I[c[:, 2] > CUT]; head = I[(c[:, 2] < CUT) & (np.abs(P[I][:, :, 1].mean(1)) > .05)]
    # the blade's largest triangle gives the steel: new faces are laid over a small square round its middle
    e = P[head]; area = np.linalg.norm(np.cross(e[:, 1] - e[:, 0], e[:, 2] - e[:, 0]), axis=1); uv = U[head[area.argmax()]].mean(0)
    V, M, T, F = [P], [N], [U], [keep]; count = len(P)
    rng = np.random.default_rng(227)
    def face(q, k=.05):
        nonlocal count
        q = np.array(q, float); n = np.cross(q[1] - q[0], q[2] - q[0]); n /= np.linalg.norm(n) + 1e-9; o = uv + rng.uniform(-.02, .02, 2); s = k
        V.append(q); M.append(np.repeat(n[None], len(q), 0)); T.append(o + np.array([[0, 0], [s, 0], [s, s], [0, s]])[:len(q)]); F.append(np.array([[0, a, a + 1] for a in range(1, len(q) - 1)]) + count); count += len(q)
    def box(at, size, bevel=.006, taper=1.0):
        """a block with bevelled edges; taper = how much of its section is left at the +y end"""
        x, y, z = [s / 2 for s in size]; at = np.array(at); rings = []
        for yy, k, r in ((-y, 1, -bevel), (-y + bevel, 1, 0), (y - bevel, taper, 0), (y, taper, -bevel)):
            a, c2 = x * k + r, z * k + r; g = min(bevel, a * .5, c2 * .5)
            rings.append([at + np.array(v) for v in ((-a + g, yy, -c2), (a - g, yy, -c2), (a, yy, -c2 + g), (a, yy, c2 - g), (a - g, yy, c2), (-a + g, yy, c2), (-a, yy, c2 - g), (-a, yy, -c2 + g))])
        for r0, r1 in zip(rings, rings[1:]):
            for i in range(8): k = (i + 1) % 8; face([r0[i], r1[i], r1[k], r0[k]])
        for r, w in ((rings[0], 1), (rings[-1], -1)):
            m = sum(r) / 8
            for i in range(8): k = (i + 1) % 8; face([m, r[i], r[k]] if w > 0 else [m, r[k], r[i]])
    def bead(a, d, r=.0052):
        a, d = np.array(a, float), np.array(d, float); n = max(2, int(np.linalg.norm(d - a) / .0075)); ax = (d - a) / np.linalg.norm(d - a); s = np.cross(ax, [.3, .5, .8]); s /= np.linalg.norm(s); t = np.cross(ax, s); prev = None
        for i in range(n * 2 + 1):   # a row of dimes
            q = a + (d - a) * i / (n * 2); w = r * (1.0 if i % 2 else .72); ring = [q + (s * math.cos(u) + t * math.sin(u)) * w for u in np.linspace(0, 2 * math.pi, 7)[:-1]]
            if prev:
                for k in range(6): m = (k + 1) % 6; face([prev[k], prev[m], ring[m], ring[k]], .02)
            prev = ring
    z = -.690
    box((0, -.050, z), (.074, .130, .078), .009); box((0, .012, z), (.058, .030, .062), .003); box((0, .088, z), (.046, .130, .056), .005, .16)   # hammer face, neck, pick
    for s in (-1, 1): box((s * .031, -.005, z), (.008, .110, .094), .002)                                                                          # side plates
    box((0, 0, z + .062), (.050, .050, .050), .006); box((0, 0, z - .050), (.044, .046, .022), .004)                                               # the sleeve on the handle, its wedge
    for s in (-1, 1):
        for zz in (-.047, .047): bead((s * .036, -.056, z + zz), (s * .036, .046, z + zz))
        bead((s * .034, -.060, z - .046), (s * .034, -.060, z + .046))
    for u in range(8):
        a, d = math.tau * u / 8, math.tau * (u + 1) / 8; bead((math.cos(a) * .029, math.sin(a) * .029, z + .088), (math.cos(d) * .029, math.sin(d) * .029, z + .088), .0045)
    V, M, T, F = np.concatenate(V), np.concatenate(M), np.concatenate(T), np.concatenate(F)
    used, inv = np.unique(F, return_inverse=True); V, M, T, F = V[used], M[used], T[used], inv.reshape(-1, 3)
    blobs, views, accs = [], [], []
    def add(raw, target=None): o = sum(map(len, blobs)); views.append({"buffer": 0, "byteOffset": o, "byteLength": len(raw), **({"target": target} if target else {})}); blobs.append(raw + b"\0" * (-len(raw) % 4)); return len(views) - 1
    images = [{"bufferView": add(b[j["bufferViews"][i["bufferView"]].get("byteOffset", 0):][:j["bufferViews"][i["bufferView"]]["byteLength"]]), "mimeType": i["mimeType"]} for i in j["images"]]
    for v, t in ((V, "VEC3"), (M, "VEC3"), (T, "VEC2")): accs.append({"bufferView": add(v.astype(np.float32).tobytes(), 34962), "componentType": 5126, "count": len(v), "type": t, **({"min": v.min(0).tolist(), "max": v.max(0).tolist()} if v is V else {})})
    accs.append({"bufferView": add(F.astype(np.uint16).tobytes(), 34963), "componentType": 5123, "count": F.size, "type": "SCALAR"})
    g = {**j, "nodes": [{"name": "hammer_final_grade", "mesh": 0}], "meshes": [{"name": "hammer_final_grade", "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}, "indices": 3, "mode": 4, "material": 0}]}], "images": images, "accessors": accs, "bufferViews": views}
    body = b"".join(blobs); g["buffers"] = [{"byteLength": len(body)}]; js = json.dumps(g).encode(); js += b" " * (-len(js) % 4)
    open(OUT, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(body)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(body), 0x004E4942) + body)
    print("%s: %d vertices, %d triangles, %.0f kB" % (OUT, len(V), len(F), (28 + len(js) + len(body)) / 1000))


main()
