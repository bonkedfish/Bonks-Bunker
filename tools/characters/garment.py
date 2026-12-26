# garment - the geometry steps of the clothes fitting: moving a garment from one body to another, skin weights from
# the body, skinning and its inverse, pattern changes (length, ease), subdivision, hems, and which skin a garment
# covers. Pure numpy; used by fit_outfits.py. Depends on: numpy, scipy, bpy (subdivision and ray casts only).
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree


def triangles(faces):
    """(triangles by vertex, triangles by loop index)."""
    t, l, k = [], [], 0
    for f in faces:
        for j in range(1, len(f) - 1):
            t.append((f[0], f[j], f[j + 1]))
            l.append((k, k + j, k + j + 1))
        k += len(f)
    return np.array(t), np.array(l)


def normals(v, t):
    n = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    o = np.zeros_like(v)
    for k in range(3):
        np.add.at(o, t[:, k], n)
    return o / (np.linalg.norm(o, axis=1, keepdims=True) + 1e-12)


def adjacency(faces, n):
    """Row-normalised neighbour matrix."""
    i, j = [], []
    for f in faces:
        for k in range(len(f)):
            i += [f[k], f[(k + 1) % len(f)]]
            j += [f[(k + 1) % len(f)], f[k]]
    a = coo_matrix((np.ones(len(i)), (i, j)), (n, n)).tocsr()
    a.data[:] = 1.0
    return a.multiply(1.0 / np.maximum(np.asarray(a.sum(1)), 1.0)).tocsr()


def parts(faces, n):
    """Label per vertex: connected piece of cloth."""
    i = [f[k] for f in faces for k in range(len(f))]
    j = [f[(k + 1) % len(f)] for f in faces for k in range(len(f))]
    return connected_components(coo_matrix((np.ones(len(i)), (i, j)), (n, n)), False)[1]


def boundary(faces):
    """The open edges of a mesh as loops of vertices (neckline, hems)."""
    cnt = {}
    for f in faces:
        for k in range(len(f)):
            a, b = int(f[k]), int(f[(k + 1) % len(f)])
            cnt[(min(a, b), max(a, b))] = cnt.get((min(a, b), max(a, b)), 0) + 1
    e = np.array([k for k, c in cnt.items() if c == 1]).reshape(-1, 2)
    if not len(e):
        return []
    u, inv = np.unique(e, return_inverse=True)
    inv = inv.reshape(-1, 2)
    lab = connected_components(coo_matrix((np.ones(len(e)), (inv[:, 0], inv[:, 1])), (len(u), len(u))), False)[1]
    return [u[lab == k] for k in range(lab.max() + 1)]


def _knn(src, q, k, eps):
    d, i = cKDTree(src).query(q, k=k)
    w = 1.0 / (d + eps) ** 2
    return i, w / w.sum(1, keepdims=True)


def move_to_body(v, body_from, body_to):
    """Carries a garment fitted on one full base mesh to another one (same vertex numbering)."""
    i, w = _knn(body_from, v, 8, 0.003)
    return v + ((body_to - body_from)[i] * w[..., None]).sum(1)


def relay(v, faces, fixed, band):
    """Lays the cloth within `band` m (along the cloth) of the vertices `fixed` out again as one smooth skirt between
    them and the cloth above: takes out folds and flaps. Returns (new v, 0..1 how much each vertex is in the band)."""
    from scipy.sparse import identity
    from scipy.sparse.csgraph import dijkstra
    from scipy.sparse.linalg import spsolve
    i = np.array([f[k] for f in faces for k in range(len(f))])
    j = np.array([f[(k + 1) % len(f)] for f in faces for k in range(len(f))])
    g = coo_matrix((np.linalg.norm(v[i] - v[j], axis=1) + 1e-6, (i, j)), (len(v), len(v))).tocsr()
    d = dijkstra(g, False, np.nonzero(fixed)[0], min_only=True, limit=band * 1.01)
    free = (d < band) & ~fixed
    a = (identity(len(v), format="csr") - adjacency(faces, len(v)))[free]
    out = v.copy()
    out[free] = np.column_stack([spsolve(a[:, free].tocsc(), -(a[:, ~free] @ v[~free])[:, k]) for k in range(3)])
    return out, np.where(free, np.clip(2 - 2 * d / band, 0, 1), 0.0)


def body_weights(v, faces, body_v, body_w, smooth=6, keep=None):
    """Skin weights for cloth from the skin under it, evened out over the cloth so no fold tears at the armpits;
    `keep` (0..1 per vertex): how much a vertex keeps the skin's own weights (hems and neckline, where skin shows)."""
    i, k = _knn(body_v, v, 6, 0.002)
    w0 = (body_w[i] * k[..., None]).sum(1)
    a = adjacency(faces, len(v))
    w = w0.copy()
    for _ in range(smooth):
        w = 0.4 * w + 0.6 * (a @ w)
        if keep is not None:
            w += (w0 - w) * keep[:, None]
    return limit_weights(w)


def limit_weights(w, most=4):
    w = w.copy()
    order = np.argsort(-w, axis=1)
    np.put_along_axis(w, order[:, most:], 0.0, axis=1)
    w[w < 0.004] = 0.0
    return w / w.sum(1, keepdims=True)


def blend(w, xf):
    """Per-vertex 3x4 skinning matrices; xf: (bones, 3, 4) movement from rest."""
    return np.tensordot(w, xf, 1)


def skin(v, m):
    return np.einsum("nij,nj->ni", m[:, :, :3], v) + m[:, :, 3]


def unskin(p, m):
    return np.linalg.solve(m[:, :, :3], (p - m[:, :, 3])[..., None])[..., 0]


def subdivide(v, faces, uv_loops, levels):
    """Catmull-Clark through Blender. Returns v, faces, per-loop uv."""
    import bpy
    me = bpy.data.meshes.new("g")
    me.from_pydata(v.tolist(), [], [list(map(int, f)) for f in faces])
    me.uv_layers.new(name="uv").data.foreach_set("uv", np.asarray(uv_loops, np.float32).ravel())
    ob = bpy.data.objects.new("g", me)
    bpy.context.scene.collection.objects.link(ob)
    mod = ob.modifiers.new("s", "SUBSURF")
    mod.levels = mod.render_levels = levels
    mod.uv_smooth = "PRESERVE_BOUNDARIES"
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    m2 = ev.to_mesh()
    nv = np.empty(len(m2.vertices) * 3, np.float32)
    m2.vertices.foreach_get("co", nv)
    uv = np.empty(len(m2.loops) * 2, np.float32)
    m2.uv_layers[0].data.foreach_get("uv", uv)
    f2 = [np.array(p.vertices[:]) for p in m2.polygons]
    bpy.data.objects.remove(ob)
    return nv.reshape(-1, 3).astype(float), f2, uv.reshape(-1, 2).astype(float)


def seat(v, w, who, body_v, body_w, body_t, poses, gap, rounds=4):
    """Lifts the cloth vertices `who` (those beside openings, where skin shows) to `gap` m off the skin's real triangles
    in every pose of `poses` (per-bone movements). Returns (v, how many were still under the skin in each pose)."""
    from mathutils.bvhtree import BVHTree
    v, ids = v.copy(), np.nonzero(who)[0]
    m = [blend(w[ids], xf) for xf in poses]
    skins = [skin(body_v, blend(body_w, xf)) for xf in poses]
    trees = [BVHTree.FromPolygons(b.tolist(), body_t.tolist()) for b in skins]
    left = []
    for r in range(rounds + 1):
        left = []
        for xf, tree in zip(m, trees):
            p, under = skin(v[ids], xf), 0
            for k in range(len(ids)):
                at, n, _, _ = tree.find_nearest(p[k].tolist(), 0.05)
                if at is None:
                    continue
                d = float(np.dot(p[k] - np.array(at), np.array(n)))
                under += d < 0
                if d < gap and r < rounds:
                    p[k] += np.array(n) * (gap - d)
            left.append(under)
            if r < rounds:
                v[ids] = unskin(p, xf)
    return v, left


def covered(v, faces, poses, reach=0.09, margin=0.025, under=0.035, loose=None, never=None):
    """(hidden, below): vertices of a surface under cloth with nothing uncovered within `margin` m, and all under cloth.
    poses: one or more (surface vertices, [(cloth vertices, triangles)]); hidden in any of them counts, when the cloth is near at
    rest (5 cm; 8 cm for vertices flagged `loose`: the armpits, where cloth hangs free with the arms out).
    never: vertices that stay (bare arms beside a sleeveless top).
    under: how far below the surface cloth still counts (cloth squeezed into the armpit, double-layered hems)."""
    from mathutils.bvhtree import BVHTree
    t, _ = triangles(faces)
    hid = np.zeros(len(v), bool)
    near = None
    for pv, cloth in poses:
        n = normals(pv, t)
        trees = [BVHTree.FromPolygons(c.tolist(), tr.tolist()) for c, tr in cloth]
        if near is None:
            near = np.min([cKDTree(c).query(v)[0] for c, _ in cloth], axis=0) < (0.05 if loose is None else 0.05 + 0.03 * loose)
            if never is not None:
                near &= ~never
        for i in np.nonzero(near & ~hid)[0]:
            p, d = pv[i], n[i]
            for tr in trees:
                if (tr.ray_cast((p - d * 0.012).tolist(), d.tolist(), reach + 0.012)[0] is not None
                        or tr.ray_cast(p.tolist(), (-d).tolist(), under)[0] is not None
                        or tr.find_nearest(p.tolist(), 0.012)[0] is not None):
                    hid[i] = True
                    break
    used = np.zeros(len(v), bool)
    used[t.ravel()] = True
    if loose is not None:   # small islands left bare inside the armpits: hidden too
        lab = parts([f for f in faces if not hid[f].any()], len(v))
        size = np.bincount(lab)
        off = np.bincount(lab, weights=~(near & loose)) > 0
        hid |= (size[lab] < 0.04 * len(v)) & ~off[lab]
    below = hid.copy()
    open_ = v[used & ~hid]
    if len(open_):
        hid &= cKDTree(open_).query(v)[0] > margin
    return hid, below


def poking(faces, v, below, openings, poses, depth=0.035, edge=0.008):
    """Skin vertices that come through the cloth in any of `poses` (same form as in covered), of those `below` it at rest
    and not within `edge` m of its openings: hiding them can't open a hole, the cloth is right there."""
    from mathutils.bvhtree import BVHTree
    t, _ = triangles(faces)
    out = np.zeros(len(v), bool)
    ok = (cKDTree(openings).query(v)[0] > edge) & below
    for pv, cloth in poses:
        n = normals(pv, t)
        trees = [BVHTree.FromPolygons(c.tolist(), tr.tolist()) for c, tr in cloth]
        near = np.min([cKDTree(c).query(pv)[0] for c, _ in cloth], axis=0) < depth
        for i in np.nonzero(near & ok & ~out)[0]:
            out[i] = any(tr.ray_cast(pv[i].tolist(), (-n[i]).tolist(), depth)[0] is not None for tr in trees)
    ring = np.zeros(len(v), bool)
    for f in faces:
        if out[f].any():
            ring[f] = True
    return out | ring & ok
