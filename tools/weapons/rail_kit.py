# rail_kit - D-219 what Dorn builds things from: modelling helpers (bevelled boxes, lathed parts, cables, coils, stickers), his worn
# materials, and make(): one mesh, one uv map, colour / roughness-metal / normal baked with Cycles, written as a .glb whose surface 1 is
# the glowing parts. Used by build_railgun.py and build_relay.py (sys.argv: project dir, work dir, texture px).
# Depends on: bpy 5 (Cycles), numpy, Pillow, assets/fonts.
import io, json, math, os, struct, sys
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image, ImageDraw, ImageFont

P, W = sys.argv[1], sys.argv[2]
PX = int(sys.argv[3]) if len(sys.argv) > 3 else 2048
os.makedirs(W, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
SC = bpy.context.scene
objs = []   # (object, bone)
glow = []   # (object, order, kind)
rng = np.random.default_rng(7)


# --- shapes ---------------------------------------------------------------------------------------
def finish(bm, name, mat, bevel, seg=2, bone=0, smooth=40):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); SC.collection.objects.link(o)
    if bevel:
        m = o.modifiers.new("b", "BEVEL"); m.width = bevel; m.segments = seg; m.limit_method = "ANGLE"; m.angle_limit = math.radians(35); m.harden_normals = False
    me.materials.append(MAT[mat])
    for p in me.polygons: p.use_smooth = True
    o["smooth"] = smooth
    objs.append((o, bone))
    return o


def box(c, s, mat, bevel=0.0012, rot=(0, 0, 0), bone=0, taper=None, seg=2):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        k = taper if taper and v.co.z < 0 else (1, 1)
        v.co = Vector((v.co.x * s[0] * k[0], v.co.y * s[1] * k[1], v.co.z * s[2]))
    bm.transform(Matrix.Translation(c) @ Matrix.Rotation(math.radians(rot[2]), 4, "Z") @ Matrix.Rotation(math.radians(rot[1]), 4, "Y") @ Matrix.Rotation(math.radians(rot[0]), 4, "X"))
    return finish(bm, "box", mat, bevel, seg, bone)


def axis_m(d):
    return Vector((0, 0, 1)).rotation_difference(Vector(d).normalized()).to_matrix().to_4x4()


def cyl(a, b, r, mat, bevel=0.0008, n=20, r2=None, bone=0, keep=False):
    a, b = Vector(a), Vector(b); L = (b - a).length
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=L)
    bm.transform(Matrix.Translation((a + b) / 2) @ axis_m(b - a))
    o = finish(bm, "cyl", mat, bevel, 2, bone)
    if keep: objs.pop()
    return o


def lathe(a, d, prof, mat, n=22, bone=0, smooth=40):  # prof: [(along, radius)]
    bm = bmesh.new(); M = Matrix.Translation(a) @ axis_m(d); rings = []
    for z, r in prof:
        rings.append([bm.verts.new(M @ Vector((r * math.cos(t * 2 * math.pi / n), r * math.sin(t * 2 * math.pi / n), z))) for t in range(n)])
    for q, w in zip(rings, rings[1:]):
        for i in range(n): bm.faces.new((q[i], q[(i + 1) % n], w[(i + 1) % n], w[i]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    return finish(bm, "lathe", mat, 0, 0, bone, smooth)


def tube(pts, r, mat, n=8, sub=10, bone=0, closed=False):
    P3 = [Vector(p) for p in pts]; path = []
    for i in range(len(P3) - 1):  # catmull-rom
        p0, p1, p2, p3 = P3[max(i - 1, 0)], P3[i], P3[i + 1], P3[min(i + 2, len(P3) - 1)]
        for k in range(sub):
            t = k / sub
            path.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    path.append(P3[-1])
    bm = bmesh.new(); rings = []; up = Vector((0.3, 1, 0.2)).normalized()
    for i, p in enumerate(path):
        d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized(); s = d.cross(up).normalized(); up = s.cross(d)
        rings.append([bm.verts.new(p + (s * math.cos(a) + up * math.sin(a)) * r) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)])
    for q, w in zip(rings, rings[1:]):
        for i in range(n): bm.faces.new((q[i], q[(i + 1) % n], w[(i + 1) % n], w[i]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(bm, "tube", mat, 0, 0, bone, 80)


def coil(z0, z1, y, rx, ry, wire, turns, mat):  # an oval winding round the rails
    n = 22; pts = []
    bm = bmesh.new(); rings = []; steps = turns * n
    for i in range(steps + 1):
        a = i / n * 2 * math.pi; z = z0 + (z1 - z0) * i / steps; c = Vector((rx * math.cos(a), y + ry * math.sin(a), z)); o = Vector((math.cos(a), math.sin(a), 0))
        rings.append([bm.verts.new(c + o * wire * math.cos(b) + Vector((0, 0, 1)) * wire * 1.02 * math.sin(b)) for b in (-1.35, -0.45, 0.45, 1.35)])
    for q, w in zip(rings, rings[1:]):
        for i in range(3): bm.faces.new((q[i], w[i], w[i + 1], q[i + 1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = finish(bm, "coil", mat, 0, 0, 0, 80)
    c = Vector((0, y, (z0 + z1) / 2)); me = o.data
    if sum((p.normal.dot(Vector((p.center.x, p.center.y - y, 0))) for p in me.polygons)) < 0: me.flip_normals()
    return o


def screw(at, d, r=0.0032, mat="steel"):
    d = Vector(d).normalized(); a = Vector(at)
    cyl(a - d * 0.001, a + d * 0.0022, r, mat, 0.0005, 6 if r > 0.003 else 10)
    if r <= 0.003:
        s = d.cross(Vector((0.3, 0.5, 0.8))).normalized(); box(a + d * 0.0022, (r * 1.7, 0.0007, 0.0006), "black", 0, tuple(math.degrees(q) for q in Matrix((s, d.cross(s), d)).transposed().to_euler()))


def label(c, u, v, w, h, rect, bone=0, round_=False):  # a flat sticker: centre, right, up, size, rect of the label sheet
    c, u, v = Vector(c), Vector(u).normalized(), Vector(v).normalized()
    bm = bmesh.new(); cs = [(math.cos(t * math.pi / 14), math.sin(t * math.pi / 14)) for t in range(28)] if round_ else ((-1, -1), (1, -1), (1, 1), (-1, 1))
    f = bm.faces.new([bm.verts.new(c + u * w / 2 * a + v * h / 2 * b) for a, b in cs]); l = bm.loops.layers.uv.new("lab")
    for lp, (a, b) in zip(f.loops, [((a + 1) / 2, (b + 1) / 2) for a, b in cs]): lp[l].uv = (rect[0] + (rect[2] - rect[0]) * a, rect[1] + (rect[3] - rect[1]) * b)
    return finish(bm, "label", "label", 0, 0, bone, 0)


def glow_obj(o, order, kind):
    objs.pop() if objs and objs[-1][0] is o else None
    glow.append((o, order, kind))


# --- the label sheet (drawn here) ------------------------------------------------------------------
def sheet():
    im = Image.new("RGB", (1024, 1024), (60, 60, 55)); d = ImageDraw.Draw(im); F = lambda n, s: ImageFont.truetype(os.path.join(P, "assets/fonts", n + ".ttf"), s)
    d.rectangle((0, 0, 511, 255), fill=(206, 196, 164))  # masking tape: Q.E.D.
    for i in range(700): x, y = rng.integers(0, 512), rng.integers(0, 256); d.line((x, y, x + rng.integers(5, 40), y), fill=tuple(int(k) for k in np.array((206, 196, 164)) + rng.integers(-10, 8)))
    d.text((256, 122), "Q. E. D.", font=F("marker", 128), fill=(28, 30, 60), anchor="mm")
    d.rectangle((512, 0, 1023, 255), fill=(26, 27, 28)); d.text((768, 60), "CAPACITOR CHARGE", font=F("overpass", 44), fill=(214, 210, 196), anchor="mm")
    for i, t in enumerate(("SAFE", "ARM")): d.text((640 + 256 * i, 200), t, font=F("overpass", 44), fill=(214, 210, 196), anchor="mm")
    d.rectangle((0, 256, 255, 511), fill=(228, 222, 200)); cx, cy = 128, 420  # gauge
    for i in range(41):
        a = math.radians(210 - i * 6); r0 = 150 if i % 5 else 134; d.line((cx + 165 * math.cos(a), cy - 165 * math.sin(a), cx + r0 * math.cos(a), cy - r0 * math.sin(a)), fill=(20, 20, 20) if i < 32 else (170, 30, 20), width=4)
    d.arc((cx - 165, cy - 165, cx + 165, cy + 165), 270, 300, fill=(170, 30, 20), width=9); d.text((cx, 350), "kV", font=F("overpass", 40), fill=(20, 20, 20), anchor="mm")
    a = math.radians(150); d.line((cx, cy, cx + 150 * math.cos(a), cy - 150 * math.sin(a)), fill=(160, 25, 15), width=6); d.ellipse((cx - 14, cy - 14, cx + 14, cy + 14), fill=(20, 20, 20))
    d.rectangle((256, 256, 767, 511), fill=(232, 176, 36)); d.polygon(((276, 486), (376, 286), (476, 486)), fill=(24, 22, 20)); d.polygon(((304, 470), (376, 326), (448, 470)), fill=(232, 176, 36))
    d.polygon(((382, 344), (350, 412), (374, 412), (362, 462), (404, 396), (380, 396), (396, 344)), fill=(24, 22, 20)); d.text((626, 330), "DO NOT", font=F("overpass", 60), fill=(24, 22, 20), anchor="mm"); d.text((626, 420), "LICK", font=F("anton", 104), fill=(24, 22, 20), anchor="mm")
    d.rectangle((768, 256, 1023, 511), fill=(206, 196, 164)); d.text((896, 340), "F=½L'I²", font=F("marker", 52), fill=(28, 30, 60), anchor="mm"); d.text((896, 430), "(yes)", font=F("marker", 48), fill=(28, 30, 60), anchor="mm")
    d.rectangle((0, 512, 1023, 767), fill=(40, 74, 104))  # capacitor sleeve print
    for x in range(0, 1024, 512):
        d.rectangle((x, 512, x + 74, 767), fill=(190, 194, 192))
        for y in range(540, 760, 50): d.rectangle((x + 18, y, x + 56, y + 9), fill=(40, 74, 104))
        d.text((x + 290, 590), "4700 µF", font=F("roboto_condensed", 74), fill=(214, 218, 214), anchor="mm"); d.text((x + 290, 680), "450 V  105°C", font=F("roboto_condensed", 50), fill=(214, 218, 214), anchor="mm")
    im = im.transpose(Image.FLIP_TOP_BOTTOM); im = im.transpose(Image.FLIP_TOP_BOTTOM); im.save(W + "/labels.png"); return W + "/labels.png"


def R(x0, y0, x1, y1): return (x0 / 1024, 1 - y1 / 1024, x1 / 1024, 1 - y0 / 1024)


# --- materials (procedural; baked below) -----------------------------------------------------------
def material(name, col, metal, rough, wear=None, wear_metal=1.0, noise=0.2, bump=0.15, scale=220.0, grime=0.5, stretch=(1, 1, 1), img=None, grain=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True; t = m.node_tree; N, L = t.nodes, t.links; N.clear()
    out = N.new("ShaderNodeOutputMaterial"); em = N.new("ShaderNodeEmission"); bs = N.new("ShaderNodeBsdfPrincipled")
    co = N.new("ShaderNodeTexCoord"); mp = N.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = stretch; L.new(co.outputs["Object"], mp.inputs[0])
    def nz(s, detail=6, dist=0.0):
        n = N.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = s; n.inputs["Detail"].default_value = detail; n.inputs["Distortion"].default_value = dist; L.new(mp.outputs[0], n.inputs["Vector"]); return n.outputs[0]
    def math_(op, a, b=None, c=None):
        n = N.new("ShaderNodeMath"); n.operation = op; n.use_clamp = op in ("MULTIPLY_ADD", "ADD", "SUBTRACT")
        for i, v in enumerate((a, b, c)):
            if v is None: continue
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: L.new(v, n.inputs[i])
        return n.outputs[0]
    def ramp(v, a, b):
        n = N.new("ShaderNodeMapRange"); n.interpolation_type = "SMOOTHSTEP"; L.new(v, n.inputs[0]); n.inputs[1].default_value = a; n.inputs[2].default_value = b; return n.outputs[0]
    def mix(f, a, b):
        n = N.new("ShaderNodeMix"); n.data_type = "RGBA"; L.new(f, n.inputs[0])
        for i, v in ((6, a), (7, b)):
            if isinstance(v, tuple): n.inputs[i].default_value = (*v[:3], 1)
            else: L.new(v, n.inputs[i])
        return n.outputs[2]
    fine, mid, big = nz(scale), nz(scale * 0.22, 8), nz(14, 5)
    base = col
    if img:
        im = N.new("ShaderNodeTexImage"); im.image = bpy.data.images.load(img, check_existing=True); uv = N.new("ShaderNodeUVMap"); uv.uv_map = "lab"; L.new(uv.outputs[0], im.inputs[0]); base = im.outputs[0]
    c = mix(math_("MULTIPLY", ramp(mid, 0.35, 0.7), noise * 4), base, tuple(k * 0.62 for k in col) if not img else (0.3, 0.27, 0.2))
    if grain:
        wv = N.new("ShaderNodeTexNoise"); wv.inputs["Scale"].default_value = 60; wv.inputs["Detail"].default_value = 9; wv.inputs["Distortion"].default_value = 1.2; mq = N.new("ShaderNodeMapping"); mq.inputs["Scale"].default_value = (2.4, 2.4, 0.16); L.new(co.outputs["Object"], mq.inputs[0]); L.new(mq.outputs[0], wv.inputs["Vector"])
        g = ramp(wv.outputs[0], 0.38, 0.64); c = mix(math_("MULTIPLY", g, grain), c, tuple(k * 0.28 for k in col))
    bev = N.new("ShaderNodeBevel"); bev.samples = 6; bev.inputs[0].default_value = 0.0035; geo = N.new("ShaderNodeNewGeometry"); dt = N.new("ShaderNodeVectorMath"); dt.operation = "DOT_PRODUCT"; L.new(bev.outputs[0], dt.inputs[0]); L.new(geo.outputs["Normal"], dt.inputs[1])
    edge = ramp(math_("SUBTRACT", 1.0, dt.outputs["Value"]), 0.005, 0.10)
    metalv, roughv = metal, math_("MULTIPLY_ADD", fine, 0.16, rough - 0.08)
    if wear:
        w = ramp(math_("ADD", math_("MULTIPLY", edge, 0.62), math_("MULTIPLY", mid, 0.72)), 0.64, 0.74)
        chips = ramp(nz(34, 9, 0.6), 0.69, 0.72); w = math_("MAXIMUM", w, chips)
        c = mix(w, c, wear); metalv = math_("MULTIPLY_ADD", w, wear_metal - metal, metal); roughv = math_("MULTIPLY_ADD", w, 0.38 - rough, roughv)
        height = math_("MULTIPLY", w, -0.6)
    else: height = 0.0
    scr = ramp(nz(500, 2), 0.66, 0.74) if metal > 0.5 else 0.0
    ao = N.new("ShaderNodeAmbientOcclusion"); ao.samples = 8; ao.inputs["Distance"].default_value = 0.022
    dirt = math_("MULTIPLY", ramp(ao.outputs["AO"], 0.95, 0.5), min(grime * 1.35, 1.0)); dirt = math_("MULTIPLY", dirt, ramp(big, 0.05, 0.5)); dust = math_("MULTIPLY", ramp(big, 0.45, 0.75), 0.34 * (0.4 + grime))
    c = mix(dirt, c, (0.055, 0.042, 0.03)); c = mix(dust, c, (0.33, 0.28, 0.2))
    roughv = math_("ADD", roughv, math_("MULTIPLY", dirt, 0.35)); metalv = math_("MULTIPLY", metalv, math_("SUBTRACT", 1.0, dirt)) if not isinstance(metalv, float) or metalv > 0 else 0.0
    bp = N.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = bump; bp.inputs["Distance"].default_value = 0.0006; L.new(math_("ADD", math_("MULTIPLY", fine, 0.6), height), bp.inputs["Height"]); L.new(bev.outputs[0], bp.inputs["Normal"]); L.new(bp.outputs[0], bs.inputs["Normal"])
    m["ch"] = 0; NODES[name] = (m, em, bs, out, c, roughv, metalv, ao.outputs["AO"]); return m


NODES, MAT = {}, {}
LAB = sheet()
for n, a in {
    "green": dict(col=(0.066, 0.082, 0.058), metal=0.0, rough=0.52, wear=(0.42, 0.41, 0.39), bump=0.35, scale=420.0, grime=0.7),   # hammertone instrument case
    "steel": dict(col=(0.2, 0.195, 0.185), metal=1.0, rough=0.42, wear=(0.4, 0.39, 0.37), bump=0.12, grime=0.7),
    "black": dict(col=(0.028, 0.028, 0.03), metal=0.0, rough=0.6, wear=(0.34, 0.34, 0.33), grime=0.35),
    "copper": dict(col=(0.42, 0.185, 0.095), metal=1.0, rough=0.33, wear=(0.86, 0.47, 0.3), noise=0.16, grime=0.6),
    "wire": dict(col=(0.33, 0.1, 0.035), metal=0.75, rough=0.3, noise=0.1, grime=0.55, bump=0.05),
    "fibre": dict(col=(0.3, 0.225, 0.09), metal=0.0, rough=0.5, wear=(0.42, 0.34, 0.17), wear_metal=0.0, noise=0.1, bump=0.3, scale=700.0, grime=0.7),
    "wood": dict(col=(0.135, 0.058, 0.026), metal=0.0, rough=0.42, wear=(0.27, 0.155, 0.08), wear_metal=0.0, grain=0.85, grime=0.6, bump=0.2),
    "rubber": dict(col=(0.022, 0.021, 0.02), metal=0.0, rough=0.82, noise=0.05, grime=0.2, bump=0.4, scale=900.0),
    "red": dict(col=(0.2, 0.018, 0.014), metal=0.0, rough=0.46, noise=0.08, grime=0.35, bump=0.05),
    "tape": dict(col=(0.052, 0.05, 0.046), metal=0.0, rough=0.7, wear=(0.13, 0.12, 0.105), wear_metal=0.0, bump=0.5, scale=1300.0, grime=0.4),
    "white": dict(col=(0.45, 0.42, 0.35), metal=0.0, rough=0.35, noise=0.08, grime=0.8, bump=0.05),
    "label": dict(col=(1, 1, 1), metal=0.0, rough=0.6, noise=0.05, grime=0.5, bump=0.08, img=LAB)}.items():
    MAT[n] = material(n, **a)


def make(name, out, bones=True, orm_div=2):
    dg = bpy.context.evaluated_depsgraph_get()
    def solid(o):
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); me.set_sharp_from_angle(angle=math.radians(o["smooth"])) if o["smooth"] else None; return me
    names = list(MAT); join = bmesh.new(); bl = join.verts.layers.int.new("bone"); lab = join.loops.layers.uv.new("lab"); sharp = []
    for o, b in objs:
        me = solid(o); t = bmesh.new(); t.from_mesh(me)
        if "lab" not in t.loops.layers.uv: t.loops.layers.uv.new("lab")
        tl = t.loops.layers.uv["lab"]; mi = names.index(o.data.materials[0].name); mp = {}
        for v in t.verts: q = join.verts.new(v.co); q[bl] = b; mp[v] = q
        for f in t.faces:
            try: g = join.faces.new([mp[v] for v in f.verts])
            except ValueError: continue
            g.material_index = mi; g.smooth = True
            for a, c in zip(g.loops, f.loops): a[lab].uv = c[tl].uv
        for e in t.edges:
            if not e.smooth:
                q = join.edges.get((mp[e.verts[0]], mp[e.verts[1]]))
                if q: q.smooth = False
        t.free()
    me = bpy.data.meshes.new(name); join.to_mesh(me); join.free()
    for n in names: me.materials.append(MAT[n])
    gun = bpy.data.objects.new(name, me); SC.collection.objects.link(gun)
    for o, _ in objs: o.hide_render = True
    for o, _, _ in glow: o.hide_render = True
    bpy.context.view_layer.objects.active = gun; gun.select_set(True)
    uvl = me.uv_layers.new(name="UVMap"); me.uv_layers.active = uvl; uvl.active_render = True
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0016, area_weight=0.4, scale_to_bounds=False)
    try: bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(rotate=True, margin=0.0016, shape_method="AABB")
    except Exception as e: print("pack", e)
    bpy.ops.object.mode_set(mode="OBJECT")
    print("tris", sum(len(p.vertices) - 2 for p in me.polygons))
    SC.render.engine = "CYCLES"; SC.cycles.samples = 5; SC.cycles.use_denoising = False; SC.render.threads_mode = "FIXED"; SC.render.threads = 2
    def bake(kind):
        img = bpy.data.images.new(kind, PX, PX, float_buffer=False); img.colorspace_settings.name = "sRGB" if kind == "col" else "Non-Color"
        for n, (m, em, bs, out, c, r, mt, ao) in NODES.items():
            t = m.node_tree; tn = t.nodes.get("BAKE") or t.nodes.new("ShaderNodeTexImage"); tn.name = "BAKE"; tn.image = img; t.nodes.active = tn
            src = {"col": c, "rough": r, "metal": mt, "ao": ao}.get(kind)
            for l in list(em.inputs[0].links) + list(out.inputs[0].links): t.links.remove(l)
            if kind == "nrm": t.links.new(bs.outputs[0], out.inputs[0]); continue
            if isinstance(src, float): em.inputs[0].default_value = (src, src, src, 1)
            else: t.links.new(src, em.inputs[0])
            t.links.new(em.outputs[0], out.inputs[0])
        SC.render.bake.margin = 6
        if kind == "nrm": bpy.ops.object.bake(type="NORMAL", normal_space="TANGENT")
        else: bpy.ops.object.bake(type="EMIT")
        img.filepath_raw = "%s/%s.png" % (W, kind); img.file_format = "PNG"; img.save(); print("baked", kind, flush=True)
    if "--nobake" not in sys.argv:
        for k in ("col", "rough", "metal", "ao", "nrm"): bake(k)


    # --- write the glb ---------------------------------------------------------------------------------------
    def arrays(me, uvname):
        me.calc_loop_triangles(); L = len(me.loops); vi = np.empty(L, int); me.loops.foreach_get("vertex_index", vi); co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
        nr = np.empty(L * 3); me.corner_normals.foreach_get("vector", nr); nr = nr.reshape(-1, 3); uv = np.zeros(L * 2)
        if uvname: me.uv_layers[uvname].data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 2); tri = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get("loops", tri)
        at = me.attributes.get("bone"); b = np.zeros(len(co), int)
        if at: at.data.foreach_get("value", b)
        full = np.c_[co[vi], np.round(nr, 3), np.round(uv, 6), b[vi]]; u, inv = np.unique(np.round(full, 6), axis=0, return_inverse=True); return u[:, :3], u[:, 3:6], u[:, 6:8], u[:, 8].astype(int), inv.ravel()[tri]
    pos, nrm, uv, bone, idx = arrays(me, "UVMap"); uv = np.c_[uv[:, 0], 1 - uv[:, 1]]
    gp = [np.zeros((0, 3)), np.zeros((0, 3)), np.zeros((0, 2)), np.zeros(0, int), np.zeros(0, int)]
    for o, order, kind in glow:
        a = arrays(solid(o), None); k = len(gp[0]); gp = [np.r_[gp[0], a[0]], np.r_[gp[1], a[1]], np.r_[gp[2], np.tile([order, kind], (len(a[0]), 1))], np.r_[gp[3], a[3]], np.r_[gp[4], a[4] + k]]
    blob = bytearray(); views, accs = [], []
    def view(d, t=None):
        while len(blob) % 4: blob.append(0)
        v = {"buffer": 0, "byteOffset": len(blob), "byteLength": len(d)}; v.update({"target": t} if t else {}); blob.extend(d); views.append(v); return len(views) - 1
    def acc(a, typ, comp, tgt, mm=False):
        q = {"bufferView": view(a.tobytes(), tgt), "componentType": comp, "count": len(a), "type": typ}
        if mm: q["min"] = a.min(0).tolist(); q["max"] = a.max(0).tolist()
        accs.append(q); return len(accs) - 1
    def prim(p, n, u, b, i, m):
        j = np.zeros((len(b), 4), np.uint8); j[:, 0] = b; f = np.float32
        return {"attributes": {"POSITION": acc(p.astype(f), "VEC3", 5126, 34962, True), "NORMAL": acc(n.astype(f), "VEC3", 5126, 34962), "TEXCOORD_0": acc(u.astype(f), "VEC2", 5126, 34962), "TEXCOORD_1": acc(p[:, 1:3].astype(f), "VEC2", 5126, 34962),
            **({"JOINTS_0": acc(j, "VEC4", 5121, 34962), "WEIGHTS_0": acc(np.tile(np.float32([1, 0, 0, 0]), (len(b), 1)), "VEC4", 5126, 34962)} if bones else {})}, "indices": acc(i.astype(np.uint32), "SCALAR", 5125, 34963), "mode": 4, "material": m}
    prims = [prim(pos, nrm, uv, bone, idx, 0), prim(gp[0], gp[1], gp[2], gp[3], gp[4], 1)]
    g8 = lambda k: Image.open("%s/%s.png" % (W, k)).convert("L")
    orm = Image.merge("RGB", (g8("ao"), g8("rough"), g8("metal"))); images, textures = [], []
    for im, q in ((Image.open(W + "/col.png").convert("RGB"), 93), (orm.resize((PX // orm_div, PX // orm_div), Image.LANCZOS), 92), (Image.open(W + "/nrm.png").convert("RGB"), 94)):
        b = io.BytesIO(); im.save(b, "JPEG", quality=q, subsampling=0); images.append({"bufferView": view(b.getvalue()), "mimeType": "image/jpeg"}); textures.append({"source": len(images) - 1, "sampler": 0})
    mats = [{"name": "rail_body", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicRoughnessTexture": {"index": 1}}, "occlusionTexture": {"index": 1}, "normalTexture": {"index": 2}},
            {"name": "rail_glow", "pbrMetallicRoughness": {"baseColorFactor": [0.6, 0.6, 0.55, 1], "metallicFactor": 0, "roughnessFactor": 0.2}}]
    while len(blob) % 4: blob.append(0)
    doc = {"asset": {"version": "2.0", "generator": "Bonk's Bunker rail_kit.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": name, "mesh": 0}], "meshes": [{"name": name, "primitives": prims}], "materials": mats, "textures": textures,
           "images": images, "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}], "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    js = json.dumps(doc, separators=(",", ":")).encode(); js += b" " * ((4 - len(js) % 4) % 4); os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "wb") as fh: fh.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob))); fh.write(struct.pack("<II", len(js), 0x4E4F534A) + js); fh.write(struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))
    print("glb %d + %d tris, box %s .. %s, %.1f MB" % (len(idx) // 3, len(gp[4]) // 3, pos.min(0).round(3), pos.max(0).round(3), os.path.getsize(out) / 1e6))
