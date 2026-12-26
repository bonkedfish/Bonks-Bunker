# build_loper - D-216 the leaping golden statue: pronghorn_shape LEAP -> one smooth skin (distance field, marching cubes) -> decimated,
# smooth-shaded, vertex colours (gold; dark horns, nose, hooves; pale rump, belly and throat) -> assets/casino/models/loper.glb.
# Usage: python3 build_loper.py field /tmp/loper.npz ; python3.13 build_loper.py mesh /tmp/loper.npz <out.glb>. Depends on: numpy, scikit-image, bpy.
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pronghorn_shape as ps

if sys.argv[1] == "field":
    from skimage.measure import marching_cubes
    P = ps.parts(ps.LEAP)
    lo = np.min([np.minimum(a, b) - max(ra, rb) for a, b, ra, rb, _ in P], 0) - 0.03
    hi = np.max([np.maximum(a, b) + max(ra, rb) for a, b, ra, rb, _ in P], 0) + 0.03
    st = 0.0075
    n = np.ceil((hi - lo) / st).astype(int)
    ax = [lo[i] + np.arange(n[i]) * st for i in range(3)]
    G = np.stack(np.meshgrid(*ax, indexing="ij"), -1).astype(np.float32)
    K = {"body": 0.055, "neck": 0.06, "rump": 0.035, "head": 0.03, "nose": 0.012, "ear": 0.012, "horn": 0.010, "eye": 0.006, "leg": 0.03, "hoof": 0.006}
    d = np.full(G.shape[:3], 9.0, np.float32)
    col = []
    for a, b, ra, rb, t in P:
        d = ps.smin(d, ps.sdf(G, a, b, ra, rb).astype(np.float32), K[t])
    # sculpted lines: a groove between neck and shoulder, muscle over the haunch
    v, f, nr, _ = marching_cubes(d, 0.0, spacing=(st,) * 3)
    v = v + lo
    best = np.full(len(v), 9.0); tag = np.zeros(len(v), int)
    names = sorted({p[4] for p in P})
    for a, b, ra, rb, t in P:
        x = ps.sdf(v, a, b, ra, rb); m = x < best
        best[m] = x[m]; tag[m] = names.index(t)
    np.savez(sys.argv[2], v=v, f=f, tag=tag, names=names, nr=nr)
    print(len(v), len(f), lo, hi)
else:
    import bpy
    z = np.load(sys.argv[2]); v, f, tag, names, nr = z["v"], z["f"], z["tag"], list(z["names"]), z["nr"]
    gold = np.array([1.0, 0.72, 0.28]); dark = np.array([0.10, 0.06, 0.04]); pale = np.array([1.0, 0.90, 0.66])
    c = np.tile(gold, (len(v), 1))
    for t in ("horn", "nose", "hoof", "eye"):
        c[tag == names.index(t)] = dark
    c[tag == names.index("rump")] = pale
    # throat bands, belly
    na = np.radians(ps.LEAP["body"]); up = np.array([-np.sin(na), np.cos(na), 0])
    body = np.isin(tag, [names.index("body")]) & ((v @ up) < -0.13)
    c[body] = pale
    neck = np.isin(tag, [names.index("neck")]); ang = np.radians(ps.LEAP["neck"]); al = v @ np.array([np.cos(ang), np.sin(ang), 0]); fr = v @ np.array([np.sin(ang), -np.cos(ang), 0])
    band = neck & (fr > np.percentile(fr[neck], 62)) & ((np.sin(al * 34) > 0.25))
    c[band] = pale
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = bpy.data.meshes.new("Loper"); me.from_pydata(v[:, [0, 1, 2]].tolist(), [], f[:, ::-1].tolist()); me.update()
    ca = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    ca.data.foreach_set("color", np.c_[c, np.ones(len(c))].astype(np.float32).ravel())
    ob = bpy.data.objects.new("Loper", me); bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    sm = ob.modifiers.new("s", "SMOOTH"); sm.factor = 0.5; sm.iterations = 4
    de = ob.modifiers.new("d", "DECIMATE"); de.ratio = 15000 / len(f)
    for m in ("s", "d"): bpy.ops.object.modifier_apply(modifier=m)
    bm_check = sum(p.normal.dot(p.center - ob.matrix_world.translation) for p in me.polygons)
    if bm_check < 0: me.flip_normals()
    bpy.ops.object.shade_smooth()
    mat = bpy.data.materials.new("gold"); mat.use_nodes = True
    va = mat.node_tree.nodes.new("ShaderNodeVertexColor"); va.layer_name = "Color"
    bs = mat.node_tree.nodes["Principled BSDF"]; mat.node_tree.links.new(va.outputs[0], bs.inputs["Base Color"]); bs.inputs["Metallic"].default_value = 1; bs.inputs["Roughness"].default_value = 0.25
    me.materials.append(mat)
    bpy.ops.export_scene.gltf(filepath=sys.argv[3], export_format="GLB", export_yup=False, export_vertex_color="MATERIAL")
    print("tris", len(me.polygons), sum(1 for _ in me.vertices))
