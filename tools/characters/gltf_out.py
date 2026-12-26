# gltf_out - writes one skinned person as .gltf + .bin with textures as links to shared image files next to it (so
# Godot keeps one texture for everybody who wears it). Corners that share place and UV are welded; normals per vertex.
# Used by build_cast.py. Depends on: numpy.
import json
import os
import zlib   # the .bin's checksum goes into the .gltf: Godot re-imports only when that file changed

import numpy as np


class Gltf:
    def __init__(self, bones, parent, rest):
        """rest: (bones, 4, 4) bone -> model, metres."""
        self.buf, self.views, self.acc = bytearray(), [], []
        self.nodes, self.meshes, self.mats, self.texs, self.imgs = [], [], [], [], []
        local = [rest[i] if p < 0 else np.linalg.inv(rest[p]) @ rest[i] for i, p in enumerate(parent)]
        for b, m in zip(bones, local):
            self.nodes.append({"name": b, "rotation": _quat(m[:3, :3]), "translation": [float(x) for x in m[:3, 3]]})
        for i, p in enumerate(parent):
            if p >= 0:
                self.nodes[p].setdefault("children", []).append(i)
        self.roots = [i for i, p in enumerate(parent) if p < 0]
        ibm = np.array([np.linalg.inv(m).T for m in rest], np.float32)
        self.skin = {"joints": list(range(len(bones))), "skeleton": self.roots[0],
                     "inverseBindMatrices": self._put(ibm.reshape(-1, 16), 5126, "MAT4")}

    def _put(self, a, ctype, kind, target=None, minmax=False):
        while len(self.buf) % 4:
            self.buf.append(0)
        v = {"buffer": 0, "byteOffset": len(self.buf), "byteLength": a.nbytes}
        if target:
            v["target"] = target
        self.buf += a.tobytes()
        self.views.append(v)
        d = {"bufferView": len(self.views) - 1, "componentType": ctype, "count": len(a), "type": kind}
        if minmax:
            d["min"], d["max"] = a.min(0).tolist(), a.max(0).tolist()
        self.acc.append(d)
        return len(self.acc) - 1

    def material(self, name, diffuse, normal=None, rough=0.9, cut=False, two_sided=True):
        m = {"name": name, "doubleSided": two_sided, "pbrMetallicRoughness":
             {"baseColorTexture": {"index": self._tex(diffuse)}, "metallicFactor": 0.0, "roughnessFactor": rough}}
        if normal:
            m["normalTexture"] = {"index": self._tex(normal)}
        if cut:
            m["alphaMode"], m["alphaCutoff"] = "MASK", 0.4
        self.mats.append(m)
        return len(self.mats) - 1

    def _tex(self, uri):
        if uri not in [i["uri"] for i in self.imgs]:
            self.imgs.append({"uri": uri})
            self.texs.append({"source": len(self.imgs) - 1, "sampler": 0})
        return [i["uri"] for i in self.imgs].index(uri)

    def mesh(self, name, v, tri, uv_tri, n, w, mat, tag=None):
        """v, n, w per vertex; tri (t, 3); uv_tri (t, 3, 2) with v up. tag: (t, 4) 0..255 per triangle, written as the
        vertex colour (corners of differently tagged triangles are not welded)."""
        key = np.column_stack([tri.reshape(-1), np.round(uv_tri.reshape(-1, 2) * 16384).astype(np.int64)])
        if tag is not None:
            key = np.column_stack([key, np.repeat(tag, 3, 0)])
        u, inv = np.unique(key, axis=0, return_inverse=True)
        at = u[:, 0]
        uv = np.empty((len(u), 2), np.float32)
        uv[inv.reshape(-1)] = uv_tri.reshape(-1, 2)
        uv[:, 1] = 1 - uv[:, 1]
        o = np.argsort(-w[at], axis=1)[:, :4]
        ww = np.take_along_axis(w[at], o, 1)
        ww = (ww / ww.sum(1, keepdims=True)).astype(np.float32)
        o[ww == 0] = 0
        nn = n[at] / (np.linalg.norm(n[at], axis=1, keepdims=True) + 1e-12)
        att = {"POSITION": self._put(v[at].astype(np.float32), 5126, "VEC3", 34962, True),
               "NORMAL": self._put(nn.astype(np.float32), 5126, "VEC3", 34962),
               "TEXCOORD_0": self._put(uv, 5126, "VEC2", 34962),
               "JOINTS_0": self._put(o.astype(np.uint16), 5123, "VEC4", 34962),
               "WEIGHTS_0": self._put(ww, 5126, "VEC4", 34962)}
        if tag is not None:
            att["COLOR_0"] = self._put(u[:, 3:7].astype(np.uint8), 5121, "VEC4", 34962)
            self.acc[att["COLOR_0"]]["normalized"] = True
        ix = self._put(inv.reshape(-1).astype(np.uint32), 5125, "SCALAR", 34963)
        self.meshes.append({"name": name, "primitives": [{"attributes": att, "indices": ix, "material": mat}]})
        self.nodes.append({"name": name, "mesh": len(self.meshes) - 1, "skin": 0})
        self.roots.append(len(self.nodes) - 1)
        return len(u), len(tri)

    def save(self, path):
        name = os.path.splitext(os.path.basename(path))[0]
        open(path[:-5] + ".bin", "wb").write(self.buf)
        doc = {"asset": {"version": "2.0", "generator": "Bonk's Bunker build_cast.py",
               "extras": {"bin": zlib.crc32(self.buf)}}, "scene": 0,
               "scenes": [{"name": name, "nodes": self.roots}], "nodes": self.nodes, "meshes": self.meshes,
               "skins": [self.skin], "materials": self.mats, "textures": self.texs, "images": self.imgs,
               "samplers": [{"magFilter": 9729, "minFilter": 9987}], "accessors": self.acc, "bufferViews": self.views,
               "buffers": [{"uri": name + ".bin", "byteLength": len(self.buf)}]}
        json.dump(doc, open(path, "w"), separators=(",", ":"))


def _quat(r):
    """Rotation matrix to [x, y, z, w]."""
    r = r / np.linalg.norm(r, axis=0)
    k = np.array([[r[0, 0] - r[1, 1] - r[2, 2], 0, 0, 0], [r[0, 1] + r[1, 0], r[1, 1] - r[0, 0] - r[2, 2], 0, 0],
                  [r[0, 2] + r[2, 0], r[1, 2] + r[2, 1], r[2, 2] - r[0, 0] - r[1, 1], 0],
                  [r[2, 1] - r[1, 2], r[0, 2] - r[2, 0], r[1, 0] - r[0, 1], r[0, 0] + r[1, 1] + r[2, 2]]]) / 3
    v = np.linalg.eigh(k, "L")[1][:, 3]
    return [float(x) for x in (v if v[3] >= 0 else -v)]
