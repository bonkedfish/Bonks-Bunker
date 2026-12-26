# fbx_io - reads and patches MakeHuman's binary FBX exports in place (numpy), so everything the game relies on
# (node / bone / material names, bind poses, textures, units) stays byte-for-byte what MakeHuman wrote and only the
# vertices, normals, UVs, faces and skin weights of chosen meshes change. Used by fit_outfits.py.
# Depends on: Blender's python module (bpy, 4.2+) for its io_scene_fbx parser / encoder, numpy.
import array
import copy
import sys

import numpy as np


def _blender_fbx():
    import bpy  # noqa: F401  (must be loaded first)
    import addon_utils
    if "io_scene_fbx" not in sys.modules:
        addon_utils.enable("io_scene_fbx", default_set=False)
    from io_scene_fbx import encode_bin, parse_fbx
    return parse_fbx, encode_bin


UNIT = 0.1  # MakeHuman writes decimetres (UnitScaleFactor 10); everything here is metres


def child(e, name):
    for c in e.elems:
        if c.id == name:
            return c
    return None


class Mesh:
    """One skinned mesh: v (n,3) m, faces list, loop uv, dense weights (n, bones)."""


class FbxFile:
    def __init__(self, path):
        self.pf, self.enc = _blender_fbx()
        self.path = path
        self.root, self.version = self.pf.parse(path)
        self.objs = {o.props[0]: o for o in child(self.root, b"Objects").elems}
        self.links = [tuple(c.props) for c in child(self.root, b"Connections").elems]
        self.kids = {}
        for c in self.links:
            self.kids.setdefault(c[2], []).append(c[1])
        self.bones = []      # names in file order
        self.bone_id = {}
        for i, o in self.objs.items():
            if o.id == b"Model" and o.props[2] == b"LimbNode":
                self.bone_id[i] = len(self.bones)
                self.bones.append(self.name(o))
        self.parent = [-1] * len(self.bones)
        for c in self.links:
            if c[1] in self.bone_id and c[2] in self.bone_id:
                self.parent[self.bone_id[c[1]]] = self.bone_id[c[2]]
        self.meshes = {}
        self.link_xf = {}    # bone index -> TransformLink (column vectors, metres)
        for i, o in self.objs.items():
            if o.id == b"Geometry":
                m = self._mesh(i, o)
                self.meshes[m.name] = m

    @staticmethod
    def name(o):
        return o.props[1].split(b"\x00")[0].decode()

    @staticmethod
    def _mat(e):
        m = np.array(e.props[0], float).reshape(4, 4).T
        m[:3, 3] *= UNIT
        return m

    def _mesh(self, gid, g):
        m = Mesh()
        m.geo, m.gid, m.name = g, gid, self.name(g)
        m.v = np.array(child(g, b"Vertices").props[0], float).reshape(-1, 3) * UNIT
        pvi = np.array(child(g, b"PolygonVertexIndex").props[0], int)
        ends = np.nonzero(pvi < 0)[0]
        m.loops = np.where(pvi < 0, -pvi - 1, pvi)
        starts = np.concatenate([[0], ends[:-1] + 1])
        m.faces = [m.loops[a:b + 1] for a, b in zip(starts, ends)]
        m.fstart = starts
        uvl = child(g, b"LayerElementUV")
        m.uv = np.array(child(uvl, b"UV").props[0], float).reshape(-1, 2)
        m.uvi = np.array(child(uvl, b"UVIndex").props[0], int)
        m.w = np.zeros((len(m.v), len(self.bones)))
        m.clusters = {}
        for s in self.kids.get(gid, []):
            if self.objs[s].props[2] != b"Skin":
                continue
            m.skin_id = s
            for c in self.kids.get(s, []):
                cl = self.objs[c]
                b = next(self.bone_id[k] for k in self.kids[c] if k in self.bone_id)
                m.clusters[b] = cl
                self.link_xf[b] = self._mat(child(cl, b"TransformLink"))
                m.transform = self._mat(child(cl, b"Transform"))
                ix = child(cl, b"Indexes")
                if ix is not None and len(ix.props) and len(ix.props[0]):
                    np.add.at(m.w[:, b], np.array(ix.props[0], int), np.array(child(cl, b"Weights").props[0], float))
        return m


    # --- changing and saving -----------------------------------------------------------------------------------------

    def matrices(self):
        """{bone name: (cluster Transform, TransformLink) props} as stored, to give new clusters their bind pose."""
        out = {}
        for m in self.meshes.values():
            for b, cl in m.clusters.items():
                out[self.bones[b]] = (child(cl, b"Transform").props[0], child(cl, b"TransformLink").props[0])
        return out

    def take_skeleton(self, other):
        """Gives this file the bone places and bind poses of `other` (same rig on the body these clothes are for)."""
        mats = other.matrices()
        src = {(o.id, self.name(o)): o for o in other.objs.values() if o.id == b"Model" and o.props[2] == b"LimbNode"}
        for i, o in self.objs.items():
            if i in self.bone_id:
                child(o, b"Properties70").elems[:] = child(src[(o.id, self.name(o))], b"Properties70").elems
        byname = {}
        for o in other.objs.values():
            if o.id == b"Pose":
                byname = {other.name(other.objs[child(n, b"Node").props[0]]): child(n, b"Matrix").props[0]
                          for n in o.elems if n.id == b"PoseNode" and child(n, b"Node").props[0] in other.bone_id}
        for o in self.objs.values():
            if o.id == b"Pose":
                for n in o.elems:
                    if n.id == b"PoseNode" and child(n, b"Node").props[0] in self.bone_id:
                        child(n, b"Matrix").props[0] = byname[self.name(self.objs[child(n, b"Node").props[0]])]
        for m in self.meshes.values():
            for b, cl in m.clusters.items():
                child(cl, b"Transform").props[0], child(cl, b"TransformLink").props[0] = mats[self.bones[b]]

    def set_mesh(self, name, v, faces, uv_loops, normals, w, bind):
        """Replaces mesh `name`: v m, faces, uv per loop, normal per vertex, weights (n, bones in this file's order);
        `bind`: matrices() of a file whose meshes use every bone needed."""
        m = self.meshes[name]
        g = m.geo
        keep = np.unique(np.concatenate(faces))   # loose vertices are dropped
        new = -np.ones(len(v), int)
        new[keep] = np.arange(len(keep))
        v, normals, w = v[keep], normals[keep], w[keep]
        loops = np.concatenate([new[f] for f in faces])
        pvi = loops.copy()
        ends = np.cumsum([len(f) for f in faces]) - 1
        pvi[ends] = -pvi[ends] - 1
        uv, uvi = np.unique(np.round(uv_loops, 6), axis=0, return_inverse=True)
        d, i32 = (lambda a: array.array("d", np.asarray(a, float).ravel())), (lambda a: array.array("i", np.asarray(a).ravel().tolist()))
        child(g, b"Vertices").props[0] = d(v / UNIT)
        child(g, b"PolygonVertexIndex").props[0] = i32(pvi)
        nl, ul = child(g, b"LayerElementNormal"), child(g, b"LayerElementUV")
        child(nl, b"Normals").props[0], child(nl, b"NormalsIndex").props[0] = d(normals), i32(loops)
        child(ul, b"UV").props[0], child(ul, b"UVIndex").props[0] = d(uv), i32(uvi)
        objects, conns = child(self.root, b"Objects"), child(self.root, b"Connections")
        proto = next(iter(m.clusters.values()))
        for b in range(len(self.bones)):
            ids = np.nonzero(w[:, b] > 0)[0]
            cl = m.clusters.get(b)
            if cl is None:
                if not len(ids):
                    continue
                cl = copy.deepcopy(proto)
                cl.props[0] = max(self.objs) + 1
                cl.props[1] = self.bones[b].encode() + b"\x00\x01SubDeformer"
                child(cl, b"Transform").props[0], child(cl, b"TransformLink").props[0] = bind[self.bones[b]]
                objects.elems.append(cl)
                self.objs[cl.props[0]] = cl
                m.clusters[b] = cl
                bid = next(k for k, x in self.bone_id.items() if x == b)
                for a, z in ((cl.props[0], m.skin_id), (bid, cl.props[0])):
                    c = copy.deepcopy(conns.elems[0])
                    c.props[:] = [b"OO", a, z]
                    conns.elems.append(c)
            child(cl, b"Indexes").props[0] = i32(ids)
            child(cl, b"Weights").props[0] = d(w[ids, b])
        m.v, m.faces, m.w = v, [new[f] for f in faces], w

    def clone_mesh(self, old, new, diffuse=None, normal=None):
        """A second copy of mesh `old` with its own model, skin, material and textures, called `new`; `diffuse` /
        `normal`: file names in textures/ it uses instead (extra garments from packs)."""
        def grab(i, out):
            out.append(i)
            for k in self.kids.get(i, []):
                if k not in out and k not in self.bone_id and self.objs[k].id != b"NodeAttribute":
                    grab(k, out)
            return out
        geo = self.meshes[old].gid
        model = next(c[2] for c in self.links if c[1] == geo and self.objs[c[2]].id == b"Model")
        ids, top = grab(model, []), max(self.objs)
        remap = {i: top + 1 + k for k, i in enumerate(ids)}
        objects, conns = child(self.root, b"Objects"), child(self.root, b"Connections")
        for i in ids:
            o = copy.deepcopy(self.objs[i])
            o.props[0] = remap[i]
            n, rest = o.props[1].split(b"\x00", 1)
            o.props[1] = n.replace(old.encode(), new.encode()) + b"\x00" + rest
            if o.id in (b"Texture", b"Video"):
                old_file = child(o, b"RelativeFilename").props[0].replace(b"\\", b"/").split(b"/")[-1]
                want = normal if b"normal" in old_file.lower() else diffuse
                if want:
                    for e in o.elems:
                        if e.id in (b"RelativeFilename", b"Filename"):
                            e.props[0] = b"textures\\" + want.encode()
                        if e.id == b"Properties70":
                            for q in e.elems:
                                if q.props[0] == b"Path":
                                    q.props[4] = b"textures\\" + want.encode()
            objects.elems.append(o)
            self.objs[remap[i]] = o
        for c in list(conns.elems):
            a, z = c.props[1], c.props[2]
            if a in remap or z in remap:
                c = copy.deepcopy(c)
                c.props[1], c.props[2] = remap.get(a, a), remap.get(z, z)
                conns.elems.append(c)
        self.links = [tuple(c.props) for c in conns.elems]
        self.kids = {}
        for c in self.links:
            self.kids.setdefault(c[2], []).append(c[1])
        self.meshes[new] = self._mesh(remap[geo], self.objs[remap[geo]])
        self.meshes[new].name = new

    def drop_mesh(self, name):
        """Takes a mesh (its model, geometry, skin and clusters) out of the file."""
        m = self.meshes.pop(name)
        gone = {m.gid, m.skin_id} | {cl.props[0] for cl in m.clusters.values()}
        gone |= {c[2] for c in self.links if c[1] == m.gid and self.objs[c[2]].id == b"Model"}
        objects, conns = child(self.root, b"Objects"), child(self.root, b"Connections")
        objects.elems[:] = [o for o in objects.elems if o.props[0] not in gone]
        conns.elems[:] = [c for c in conns.elems if c.props[1] not in gone and c.props[2] not in gone]
        for o in objects.elems:
            if o.id == b"Pose":
                o.elems[:] = [n for n in o.elems if n.id != b"PoseNode" or child(n, b"Node").props[0] not in gone]
                child(o, b"NbPoseNodes").props[0] = sum(n.id == b"PoseNode" for n in o.elems)
        self.objs = {o.props[0]: o for o in objects.elems}
        self.links = [tuple(c.props) for c in conns.elems]
        self.kids = {}
        for c in self.links:
            self.kids.setdefault(c[2], []).append(c[1])

    def save(self, path):
        add = {"S": "string", "I": "int32", "L": "int64", "D": "float64", "F": "float32", "Y": "int16", "C": "char",
               "R": "bytes", "i": "int32_array", "l": "int64_array", "d": "float64_array", "f": "float32_array",
               "b": "bool_array", "c": "byte_array"}

        def conv(e):
            o = self.enc.FBXElem(e.id)
            for p, t in zip(e.props, bytes(e.props_type).decode()):
                getattr(o, "add_" + add[t])(p)
            o.elems = [conv(c) for c in e.elems]
            return o
        self.enc.write(path, conv(self.root), self.version)


if __name__ == "__main__":
    for p in sys.argv[1:]:
        f = FbxFile(p)
        print(p, len(f.bones), "bones")
        for n, m in f.meshes.items():
            print("  %-28s v %5d f %5d  lo %s hi %s" % (n, len(m.v), len(m.faces), m.v.min(0).round(3), m.v.max(0).round(3)))
