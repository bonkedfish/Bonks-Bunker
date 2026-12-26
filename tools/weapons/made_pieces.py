# made_pieces — small geometry the downloaded gun models lack (D-213): shotgun shells, rifle rounds, a bolt plate and
# dark boxes that fill what shows when a magazine is out. They use the gun's own material (no extra draw call): each
# paint is a small plain patch painted onto texture space no triangle uses. Used by bake_real_weapons.py.
# Depends on: numpy, Pillow.
import numpy as np
from PIL import Image, ImageDraw

# base colour (sRGB 0..255), roughness, metal
PAINT = {"dark": ((9, 9, 10), 0.95, 0.0), "steel": ((92, 92, 96), 0.38, 0.95), "brass": ((196, 156, 84), 0.34, 0.95),
         "copper": ((176, 108, 74), 0.36, 0.95), "red": ((132, 26, 20), 0.55, 0.0)}
PATCH = 20  # px on a 1024 texture
SIDES = 14


# Finds `n` unused PATCH-sized squares: (patch size 0..1, {paint: uv centre}). uv = the triangles' corners (3 rows each).
def free_spots(uv, n, px=1024):
    im = Image.new("L", (px, px), 0)
    dr = ImageDraw.Draw(im)
    for t in uv.reshape(-1, 3, 2):
        t = (t - np.floor(t.min(0))) * px
        dr.polygon([tuple(p) for p in t], fill=1, outline=1)
    used = np.pad(np.cumsum(np.cumsum(np.asarray(im, np.int64), 0), 1), ((1, 0), (1, 0)))
    room = PATCH + 6
    spots, taken = [], []
    for y in range(0, px - room, 8):
        for x in range(0, px - room, 8):
            if used[y + room, x + room] - used[y, x + room] - used[y + room, x] + used[y, x]:
                continue
            if any(abs(x - a) < room and abs(y - b) < room for a, b in taken):
                continue
            taken.append((x, y))
            spots.append(((x + room / 2) / px, (y + room / 2) / px))
            if len(spots) == n:
                return (PATCH + 4) / px, dict(zip(PAINT, spots))
    raise SystemExit("no unused texture space for the made pieces' paint")


def paint(im, spots, kind):
    size, at = spots
    dr = ImageDraw.Draw(im)
    for name, (u, v) in at.items():
        rgb, rough, metal = PAINT[name]
        col = {"base": rgb, "mr": (255, int(rough * 255), int(metal * 255)), "normal": (128, 128, 255)}[kind]
        w, h = im.size
        dr.rectangle([(u - size / 2) * w, (v - size / 2) * h, (u + size / 2) * w, (v + size / 2) * h],
                     fill=col + ((255,) if im.mode == "RGBA" else ()))
    return im


# One made piece: (positions, normals, paint name per vertex, triangles).
def build(shape):
    pos, nrm, col, tri = [], [], [], []
    at = np.array(shape["at"], float)
    if "size" in shape:
        a = np.radians(shape.get("pitch", 0))
        r = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
        a = np.radians(shape.get("roll", 0))
        r = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]]) @ r
        half = np.array(shape["size"], float) / 2
        for ax in range(3):
            for s in (-1, 1):
                n = np.zeros(3)
                n[ax] = s
                u, v = np.roll(n, 1), np.roll(n, 2) * s
                b = len(pos)
                for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    pos.append(at + r @ ((n + np.abs(u) * i * 1.0 + np.abs(v) * j) * half))
                    nrm.append(r @ n)
                    col.append(shape["paint"])
                quad = [[b, b + 1, b + 2], [b, b + 2, b + 3]]
                fn = np.cross(pos[b + 1] - pos[b], pos[b + 2] - pos[b])
                tri += quad if fn @ (r @ n) > 0 else [q[::-1] for q in quad]
        return np.array(pos), np.array(nrm), col, np.array(tri)
    rings = shape["rings"]
    for c in shape.get("copies", [[0, 0, 0]]):
        o = at + np.array(c, float)
        for (r0, z0, _), (r1, z1, p1) in zip(rings, rings[1:]):
            slope = np.array([z0 - z1, r1 - r0])  # radial, z part of the normal
            if r0 == r1 == 0 or not slope.any():
                continue
            slope = slope / np.linalg.norm(slope)
            b = len(pos)
            for k in range(SIDES + 1):
                a = 2 * np.pi * k / SIDES
                d = np.array([np.cos(a), np.sin(a), 0])
                for rr, zz in ((r0, z0), (r1, z1)):
                    pos.append(o + d * rr + [0, 0, zz])
                    nrm.append(d * slope[0] + np.array([0, 0, slope[1]]))
                    col.append(p1)
            for k in range(SIDES):
                i = b + k * 2
                for t in ([i, i + 1, i + 2], [i + 1, i + 3, i + 2]):
                    fn = np.cross(pos[t[1]] - pos[t[0]], pos[t[2]] - pos[t[0]])
                    if np.linalg.norm(fn) > 1e-12:
                        tri.append(t if fn @ (nrm[t[0]] + nrm[t[1]] + nrm[t[2]]) > 0 else t[::-1])
    return np.array(pos), np.array(nrm), col, np.array(tri)
