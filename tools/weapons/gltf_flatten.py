# gltf_flatten — reads a Sketchfab glTF (scene.gltf + scene.bin + textures/) and returns every mesh primitive with
# its node transforms baked in: positions, normals, uvs, indices and its material index. Used by
# bake_real_weapons.py (D-127). Pure numpy, no rendering.
# Depends on: numpy.
import json
import os
import numpy as np

_TYPES = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
_COUNT = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def load(folder):
    with open(os.path.join(folder, "scene.gltf"), encoding="utf-8") as f:
        g = json.load(f)
    bins = [open(os.path.join(folder, b["uri"]), "rb").read() for b in g["buffers"]]
    return g, bins


def accessor(g, bins, i):
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    dt = np.dtype(_TYPES[a["componentType"]])
    n = _COUNT[a["type"]]
    off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = v.get("byteStride", dt.itemsize * n)
    raw = np.frombuffer(bins[v["buffer"]], dtype=np.uint8, count=stride * (a["count"] - 1) + dt.itemsize * n, offset=off)
    out = np.lib.stride_tricks.as_strided(raw, shape=(a["count"], dt.itemsize * n), strides=(stride, 1)).copy()
    out = out.view(dt).reshape(a["count"], n)
    if a.get("normalized"):
        out = out.astype(np.float32) / np.iinfo(dt).max
    return out


def _local(node):
    if "matrix" in node:
        return np.array(node["matrix"], dtype=np.float64).reshape(4, 4).T
    t = np.array(node.get("translation", [0, 0, 0]), dtype=np.float64)
    x, y, z, w = node.get("rotation", [0, 0, 0, 1])
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    s = np.array(node.get("scale", [1, 1, 1]), dtype=np.float64)
    m = np.eye(4)
    m[:3, :3] = r * s
    m[:3, 3] = t
    return m


# [{pos (n,3), nrm (n,3) or None, uv (n,2) or None, idx (m,), material}] in scene space.
def primitives(g, bins):
    out = []
    scene = g["scenes"][g.get("scene", 0)]

    def walk(ni, parent):
        node = g["nodes"][ni]
        m = parent @ _local(node)
        if "mesh" in node:
            for p in g["meshes"][node["mesh"]]["primitives"]:
                if p.get("mode", 4) != 4:
                    continue
                at = p["attributes"]
                pos = accessor(g, bins, at["POSITION"]).astype(np.float64)
                pos = (np.c_[pos, np.ones(len(pos))] @ m.T)[:, :3]
                nrm = None
                if "NORMAL" in at:
                    nm = np.linalg.inv(m[:3, :3]).T
                    nrm = accessor(g, bins, at["NORMAL"]).astype(np.float64) @ nm.T
                    nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-9)
                uv = accessor(g, bins, at["TEXCOORD_0"]).astype(np.float64) if "TEXCOORD_0" in at else None
                idx = accessor(g, bins, p["indices"]).ravel().astype(np.uint32) if "indices" in p \
                    else np.arange(len(pos), dtype=np.uint32)
                if np.linalg.det(m[:3, :3]) < 0:
                    idx = idx.reshape(-1, 3)[:, ::-1].ravel()
                out.append({"pos": pos, "nrm": nrm, "uv": uv, "idx": idx, "material": p.get("material", -1)})
        for c in node.get("children", []):
            walk(c, m)

    for ni in scene["nodes"]:
        walk(ni, np.eye(4))
    return out


# Loose pieces of a triangle list: one id per triangle (triangles sharing a corner position are one piece). Pieces are
# numbered by np.unique over the ids, so the numbers stay the same from run to run (D-213, gun_parts.json "from").
def loose_pieces(pos, tri, tol=1e-5):
    u, inv = np.unique(np.round(pos / tol).astype(np.int64), axis=0, return_inverse=True)
    inv = inv.ravel()
    par = np.arange(len(u))

    def find(x):
        while par[x] != x:
            par[x] = par[par[x]]
            x = par[x]
        return x

    for a, b, c in inv[tri]:
        ra, rb = find(a), find(b)
        par[rb] = ra
        par[find(c)] = ra
    root = np.array([find(i) for i in range(len(u))])
    return np.unique(root[inv[tri[:, 0]]], return_inverse=True)[1].ravel()
