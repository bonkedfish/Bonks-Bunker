# bike_model.py (D-223) - collects the solids of one motorcycle into its moving parts, smooths them, finds worn edges, casts the soft shadows (AO) into the vertices
# and writes them for tools/vehicles/bake_bikes.tscn. Vertex data (read by shaders/bike.gdshader): COLOR = AO, edge, heat, material + 32 x decal cell; UV by material;
# UV2 = place on the decal cell (0..1) or (a number per piece, 0). Depends on: bike_kit.py, Blender's bpy (mathutils BVH).
import json
import numpy as np
import bike_kit as K
from mathutils import Vector
from mathutils.bvhtree import BVHTree

MATS = ["paint", "trim", "frame", "chrome", "alu", "case", "steel", "tyre", "plastic", "seat", "lamp", "red", "amber", "disc", "pipe", "gold", "gauge", "chain",
        "grille", "decal", "blue", "canvas", "glass"]
MAT = {n: i for i, n in enumerate(MATS)}
GLASS = MAT["glass"]
SMALL = [0.50, 0.10]  # m: pieces smaller than this are left out of the far / mid mesh


class Model:
    def __init__(self, level):
        self.level = level          # 2 near, 1 mid, 0 far
        self.parts = {}
        self.part = "body"
        self.piece = 0
        K.Q = [0.10, 0.23, 0.70][level]

    def add(self, m, mat, lod=0, cell=0, uv2=None, heat=0.0, angle=38.0, part=None, both=False, keep_uv=True):
        """lod = the coarsest level this piece is still made at. cell = decal cell 1..6. uv2 / heat = array per point or function of the points. both = mirrored copy too."""
        if self.level < lod:
            return
        if both:
            self.add(m, mat, lod, cell, uv2, heat, angle, part)
            m = K.mirror(m)
        self.piece += 1
        P, F, T = m
        if len(F) == 0 or (self.level < 2 and np.linalg.norm(np.ptp(P, axis=0)) < SMALL[self.level]):
            return
        if callable(uv2):
            uv2 = uv2(P)
        if callable(heat):
            heat = heat(P)
        seed = (self.piece * 0.61803) % 1.0
        if uv2 is None:
            uv2 = np.tile([seed, 0.0], (len(P), 1))
        self.parts.setdefault(part or self.part, []).append((P, F, T, MAT[mat], cell, np.asarray(uv2, float), np.broadcast_to(np.asarray(heat, float), (len(P),)), angle))

    def tris(self):
        return {k: sum(len(s[1]) for s in v) for k, v in self.parts.items()}


def corner_normals(P, F, angle):
    _, w = np.unique(np.round(P, 5), axis=0, return_inverse=True)
    w = w.reshape(-1)
    a, b, c = P[F[:, 0]], P[F[:, 1]], P[F[:, 2]]
    fn = np.cross(b - a, c - a)
    area = np.maximum(np.linalg.norm(fn, axis=1), 1e-14)
    un = fn / area[:, None]
    ang = np.empty(F.shape)  # weight by the corner's angle
    for i in range(3):
        u, v = P[F[:, (i + 1) % 3]] - P[F[:, i]], P[F[:, (i + 2) % 3]] - P[F[:, i]]
        d = (u * v).sum(1) / np.maximum(np.linalg.norm(u, axis=1) * np.linalg.norm(v, axis=1), 1e-14)
        ang[:, i] = np.arccos(np.clip(d, -1, 1))
    corner = w[F].ravel()
    face = np.repeat(np.arange(len(F)), 3)
    wt = ang.ravel()
    order = np.argsort(corner, kind="stable")
    cs = corner[order]
    start = np.r_[0, np.flatnonzero(np.diff(cs)) + 1]
    size = np.diff(np.r_[start, len(cs)])
    gs = np.repeat(size, size)
    first = np.repeat(np.repeat(start, size), gs)
    A = np.repeat(order, gs)
    off = np.arange(len(A)) - np.repeat(np.cumsum(gs) - gs, gs)
    B = order[first + off]
    dot = (un[face[A]] * un[face[B]]).sum(1)
    ok = dot > np.cos(np.radians(angle))
    N = np.zeros((len(corner), 3))
    np.add.at(N, A[ok], un[face[B[ok]]] * wt[B[ok]][:, None])
    N /= np.maximum(np.linalg.norm(N, axis=1), 1e-12)[:, None]
    # how much the surface bends away at this point (convex = worn edge)
    cen = P[F].mean(1)
    at = P[F].reshape(-1, 3)
    bend = np.zeros(len(corner))
    d = cen[face[B]] - at[A]
    d /= np.maximum(np.linalg.norm(d, axis=1), 1e-9)[:, None]
    np.maximum.at(bend, A, -(d * un[face[A]]).sum(1))
    return N, np.clip(bend * 1.6 - 0.15, 0, 1)


def soup(shapes):
    """One vertex list + indices out of a part's shapes."""
    rows, tri, n = [], [], 0
    for P, F, T, mat, cell, uv2, heat, angle in shapes:
        N, edge = corner_normals(P, F, angle)
        i = F.ravel()
        rows.append(np.column_stack([P[i], N, T[i], np.zeros(len(i)), edge, heat[i], np.full(len(i), (mat + 32 * cell)), uv2[i]]))
        tri.append(np.arange(len(i)) + n)
        n += len(i)
    A = np.vstack(rows)
    key = np.round(A * ([20000] * 3 + [100] * 3 + [5000] * 2 + [1, 20, 60, 1] + [5000] * 2)).astype(np.int64)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    return A[first], inv.reshape(-1)[np.concatenate(tri)].reshape(-1, 3)


def sphere(n):
    i = np.arange(n) + 0.5
    phi = np.arccos(1 - 2 * i / n)
    th = np.pi * (1 + 5 ** 0.5) * i
    return np.stack([np.cos(th) * np.sin(phi), np.sin(th) * np.sin(phi), np.cos(phi)], 1)


def shade(part, A, tree, rays, reach=0.35):
    dirs = [Vector(d) for d in sphere(rays)]
    D = sphere(rays)
    P, N = A[:, :3], A[:, 3:6]
    pk = np.round(np.column_stack([P * 500, N * 4])).astype(np.int64)
    _, first, inv = np.unique(pk, axis=0, return_index=True, return_inverse=True)
    ao = np.empty(len(first))
    for k, i in enumerate(first):
        o = Vector(P[i] + N[i] * 0.0025)
        c = D @ N[i]
        got = total = 0.0
        for j in np.flatnonzero(c > 0.08):
            w = c[j]
            total += w
            hit = tree.ray_cast(o, dirs[j], reach)
            if hit[0] is None:
                got += w
            else:
                got += w * (hit[3] / reach) ** 0.8 * 0.85
        ao[k] = got / total if total else 1.0
    A[:, 8] = ao[inv.reshape(-1)]


def seen(A, I, tree, rays=44):
    """Leaves out triangles nobody can see (inside the engine, backs of covers): no ray from their middle gets out."""
    D = [Vector(d) for d in sphere(rays)]
    N = sphere(rays)
    P = A[:, :3]
    a, b, c = P[I[:, 0]], P[I[:, 1]], P[I[:, 2]]
    n = np.cross(b - a, c - a)
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-14)[:, None]
    keep = np.zeros(len(I), bool)
    for q in ((a + b + c) / 3, (a * 4 + b + c) / 6, (b * 4 + a + c) / 6, (c * 4 + a + b) / 6):
        for i in np.flatnonzero(~keep):
            o = Vector(q[i] + n[i] * 0.0006)
            for j in np.argsort(-(N @ n[i]))[:rays // 2 - 2]:
                if tree.ray_cast(o, D[j], 3.0)[0] is None:
                    keep[i] = True
                    break
    I = I[keep]
    used = np.unique(I)
    to = np.full(len(A), -1)
    to[used] = np.arange(len(used))
    return A[used], to[I]


def tree_of(shapes):
    P, F, n = [], [], 0
    for s in shapes:
        P.append(s[0]); F.append(s[1] + n); n += len(s[0])
    P, F = np.vstack(P), np.vstack(F)
    return BVHTree.FromPolygons(P.tolist(), F.tolist(), all_triangles=True)


def write(path, near, mid, far, points, rays=64):
    """near = parts; mid / far = one mesh of the standing bike. Glass is kept apart (its own draw)."""
    blobs, meta, at = [], {"parts": {}, "points": points}, 0
    solid = lambda shapes: [s for s in shapes if s[3] != GLASS]
    glass = lambda shapes: [s for s in shapes if s[3] == GLASS]
    whole = [s for k, v in near.parts.items() for s in solid(v)]
    tree = tree_of(whole)
    jobs = {}
    for k, v in near.parts.items():
        jobs[k] = solid(v)
        if glass(v):
            jobs[k + "_glass"] = glass(v)
    for name, m in (("mid", mid), ("far", far)):
        jobs[name] = [s for k, v in m.parts.items() if k != "stand" for s in solid(v)]
    for k, shapes in jobs.items():
        if not shapes:
            continue
        A, I = soup(shapes)
        spin = k in ("fwheel", "rwheel")
        if not k.endswith("_glass"):
            A, I = seen(A, I, tree_of(shapes))
        shade(k, A, tree_of(shapes) if spin else tree, rays if k not in ("mid", "far") else 32)
        if k in ("mid", "far"):
            A[:, 9] *= 0.2  # coarse corners are not worn edges
        A = A.astype(np.float32)
        col = np.clip(np.round(np.column_stack([A[:, 8:11] * 255, A[:, 11]])), 0, 255).astype(np.uint8)
        rec = {"n": len(A), "tris": len(I), "at": at}
        for b in (A[:, :3], A[:, 3:6], A[:, 6:8], A[:, 12:14]):
            blobs.append(np.ascontiguousarray(b).tobytes()); at += len(blobs[-1])
        blobs.append(col.tobytes()); at += len(blobs[-1])
        blobs.append(I[:, ::-1].astype(np.int32).tobytes()); at += len(blobs[-1])  # Godot's fronts wind the other way
        meta["parts"][k] = rec
    open(path + ".bin", "wb").write(b"".join(blobs))
    json.dump(meta, open(path + ".json", "w"))
    return {k: v["tris"] for k, v in meta["parts"].items()}
