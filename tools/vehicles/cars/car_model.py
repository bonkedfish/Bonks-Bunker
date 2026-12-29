# car_model.py (D-225) - collects the pieces of one car, moves its groups (doors on their hinges, hood, trunk, wheels), dents it, leaves out what nobody can see, casts the soft
# shadows and writes near / mid / far for tools/vehicles/bake_cars.tscn. Vertex data (read by shaders/car.gdshader): COLOR = soft shadow, worn edge, rust (how
# near to an arch, sill or seam), material number / 255; UV by material; UV2 = (panel number, colour zone) on paint, place in the lettering picture on decals.
# Depends on: car_kit.py, ../bike_model.py (corner normals, shadow rays), Blender's bpy (mathutils BVH).
import json
import numpy as np
from car_kit import *  # (first: brings Blender's mathutils)
import bike_model as BM
from mathutils import Vector
from mathutils.bvhtree import BVHTree

MATS = ["paint", "chrome", "trim", "rubber", "under", "tyre", "rim", "alloy", "seat", "dash", "lamp", "red", "amber", "dark_glass", "grille", "decal", "wood", "mirror",
        "carpet", "white", "blue", "plank", "box", "engine", "spring", "lettering", "steel", "farm", "glass", "leaves"]
MAT = {n: i for i, n in enumerate(MATS)}
SMALL = [0.45, 0.13, 0.0]


class Model:
    def __init__(self, level):
        self.level = level  # 2 near, 1 mid, 0 far
        self.items = []     # [group, P, F, T, N, mat, uv2, rust, angle]
        self.pose = {}      # group -> list of (axis, degrees, about) or (3,) moves
        self.gone = set()
        self.piece = 0
        K.Q = [0.22, 0.40, 0.72][level]

    def add(self, m, mat, group="body", lod=0, uv2=None, rust=0.0, angle=38.0, both=False, cull=True, small=True, cast=True):
        """lod = coarsest level it is still made at; both = the same on the other side (group _l -> _r).
        cast = False: trim lying on the paint, throws no soft shadow on it."""
        if m is None or self.level < lod or len(m[1]) == 0:
            return
        if both:
            self.add(mirror(m), mat, group.replace("_fl", "_fr").replace("_rl", "_rr") if group.startswith(("door", "wheel")) else group, lod, uv2, rust, angle, cull=cull, small=small, cast=cast)
        P, F, T = m[0], m[1], m[2]
        N = m[3] if len(m) > 3 and m[3] is not None else np.full((len(P), 3), np.nan)
        if small and self.level < 2 and np.linalg.norm(np.ptp(P, axis=0)) < SMALL[self.level]:
            return
        self.piece += 1
        if uv2 is None:
            uv2 = ((self.piece * 0.61803) % 1.0, 0.0)
        if callable(uv2):
            uv2 = uv2(P)
        uv2 = np.broadcast_to(np.asarray(uv2, float), (len(P), 2))
        r = np.broadcast_to(np.asarray(rust(P) if callable(rust) else rust, float), (len(P),))
        self.items.append([group, P, F, T, N, MAT[mat], uv2, r, angle, cull, cast])

    def finish(self, warp=None):
        """Moves the groups, then bends everything by warp(P) -> P."""
        out = []
        for it in self.items:
            g, P, F, T, N, mat, uv2, r, ang, cull, cast = it
            if g in self.gone:
                continue
            for mv in self.pose.get(g, []):
                if len(mv) == 3 and np.ndim(mv[1]) == 0 and np.ndim(mv[0]) == 1:
                    R = K.rot(mv[0], mv[1])
                    o = np.asarray(mv[2], float)
                    P, N = (P - o) @ R.T + o, N @ R.T
                else:
                    P = P + np.asarray(mv[0], float)
            if warp is not None:
                e = 0.004
                Q = warp(P)
                J = np.stack([(warp(P + e * a) - warp(P - e * a)) / (2 * e) for a in np.eye(3)], 2)
                ok = ~np.isnan(N[:, 0])
                if ok.any():
                    Ji = np.linalg.inv(J[ok] + np.eye(3) * 1e-4)
                    n = np.einsum("kji,kj->ki", Ji, N[ok])
                    N = N.copy()
                    N[ok] = n / np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
                    bent = np.linalg.norm(J[ok] - np.eye(3), axis=(1, 2)) > 0.45  # folded sheet metal has hard creases: normals from its triangles
                    N[np.flatnonzero(ok)[bent]] = np.nan
                    ang = 24.0
                P = Q
            out.append([g, P, F, T, N, mat, uv2, r, ang, cull, cast])
        return out


def soup(shapes):
    rows, tri, keep, n = [], [], [], 0
    for g, P, F, T, N, mat, uv2, r, ang, cull, cast in shapes:
        cn, edge = BM.corner_normals(P, F, ang)
        i = F.ravel()
        own = N[i]
        bad = np.isnan(own[:, 0])
        nn = np.where(bad[:, None], cn, own)
        rows.append(np.column_stack([P[i], nn, T[i], np.zeros(len(i)), edge, r[i], np.full(len(i), mat), uv2[i]]))
        tri.append(np.arange(len(i)) + n)
        keep.append(np.full(len(F), not cull))
        n += len(i)
    A = np.vstack(rows)
    key = np.round(A * ([5000] * 3 + [60] * 3 + [2000] * 2 + [1, 12, 40, 1] + [4000] * 2)).astype(np.int64)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    return A[first], inv.reshape(-1)[np.concatenate(tri)].reshape(-1, 3), np.concatenate(keep)


def bvh(shapes, skip_glass=True):
    P, F, n = [], [], 0
    for s in shapes:
        P.append(s[1]); F.append(s[2] + n); n += len(s[1])
    P, F = np.vstack(P), np.vstack(F)
    return BVHTree.FromPolygons(P.tolist(), F.tolist(), all_triangles=True)


def visible(A, I, tree, keep, rays=30):
    """Drops triangles from whose middle no ray gets out into the open."""
    D = BM.sphere(rays)
    DV = [Vector(d) for d in D]
    P = A[:, :3]
    a, b, c = P[I[:, 0]], P[I[:, 1]], P[I[:, 2]]
    n = np.cross(b - a, c - a)
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-14)[:, None]
    ok = keep.copy()
    for q in ((a + b + c) / 3, (a * 4 + b + c) / 6, (b * 4 + a + c) / 6, (c * 4 + a + b) / 6):
        for i in np.flatnonzero(~ok):
            o = Vector(q[i] + n[i] * 0.001)
            for j in np.argsort(-(D @ n[i]))[:rays // 2 - 2]:
                if D[j][1] < -0.55 and q[i][1] < 0.6:
                    continue  # seen only from under the ground
                if tree.ray_cast(o, DV[j], 6.0)[0] is None:
                    ok[i] = True
                    break
    I = I[ok]
    used = np.unique(I)
    to = np.full(len(A), -1)
    to[used] = np.arange(len(used))
    return A[used], to[I]


def shade(A, tree, rays, reach=0.7):
    """Soft shadow per point; the ground under the car counts too."""
    D = BM.sphere(rays)
    DV = [Vector(d) for d in D]
    P, N = A[:, :3], A[:, 3:6]
    pk = np.round(np.column_stack([P * 200, N * 3])).astype(np.int64)
    _, first, inv = np.unique(pk, axis=0, return_index=True, return_inverse=True)
    ao = np.empty(len(first))
    for k, i in enumerate(first):
        o = Vector(P[i] + N[i] * 0.004)
        c = D @ N[i]
        got = total = 0.0
        for j in np.flatnonzero(c > 0.1):
            w = c[j]
            total += w
            hit = tree.ray_cast(o, DV[j], reach)
            dist = hit[3] if hit[0] is not None else reach
            if D[j][1] < -0.05 and P[i][1] > 0:
                dist = min(dist, max(P[i][1], 0.01) / -D[j][1])
            got += w * min(1.0, (dist / reach) ** 0.75)
        ao[k] = got / total if total else 1.0
    A[:, 8] = np.clip(ao[inv.reshape(-1)] * 1.12, 0, 1)


def pack(blobs, meta, name, A, I, at):
    A = A.astype(np.float32)
    col = np.clip(np.round(np.column_stack([A[:, 8:11] * 255, A[:, 11]])), 0, 255).astype(np.uint8)
    meta[name] = {"n": len(A), "tris": len(I), "at": at}
    for b in (A[:, :3], A[:, 3:6], A[:, 6:8], A[:, 12:14]):
        blobs.append(np.ascontiguousarray(b).tobytes()); at += len(blobs[-1])
    blobs.append(col.tobytes()); at += len(blobs[-1])
    blobs.append(I[:, ::-1].astype(np.int32).tobytes()); at += len(blobs[-1])
    return at


def write(path, near, mid, far, info, rays=26):
    """near / mid / far = finished item lists."""
    blobs, parts, at = [], {}, 0
    G = MAT["glass"]
    solid = [s for s in near if s[5] != G]
    glass = [s for s in near if s[5] == G]
    tree = bvh(solid)
    A, I, keep = soup(solid)
    A, I = visible(A, I, tree, keep)
    shade(A, bvh([s for s in solid if s[10]]), rays)
    at = pack(blobs, parts, "near", A, I, at)
    if glass:
        A, I, _ = soup(glass)
        A[:, 8] = 1
        at = pack(blobs, parts, "glass", A, I, at)
    for name, its in (("mid", mid), ("far", far)):
        A, I, keep = soup(its)
        t = bvh(its)
        A, I = visible(A, I, t, keep, 22)
        shade(A, t, 18)
        A[:, 9] *= 0.15
        at = pack(blobs, parts, name, A, I, at)
    open(path + ".bin", "wb").write(b"".join(blobs))
    json.dump({"parts": parts, "info": info}, open(path + ".json", "w"))
    return {k: v["tris"] for k, v in parts.items()}
