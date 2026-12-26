# build_flower_atlas.py - D-219: models 16 bedding plants as real geometry (blades, petals, stems) and renders each from the side with a clear background into
# one 2048 px atlas (4 x 4 tiles, 1 m wide each unless "h" says less) for assets/yanney/flower_atlas.png. Everything is ours, no photo is used.
# Colours are bled under the clear parts so far mipmaps show no pale fringe. Run: python3.13 tools/yanney/build_flower_atlas.py <tmp dir> [tile numbers]
# Tile order = "species" in data/landmarks/yanney_beds.json. Depends on: bpy, numpy, Pillow.
import bpy, math, random, sys, os
import numpy as np

TMP = sys.argv[1]
ONLY = [int(a) for a in sys.argv[2:]]
T = 512
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/yanney/flower_atlas.png")


class M:
    def __init__(s): s.v, s.f, s.c = [], [], []
    def strip(s, pts, wid, side, col0, col1):
        """ribbon through pts, half widths wid, across `side`; colour runs col0 -> col1"""
        b = len(s.v); n = len(pts)
        for i, p in enumerate(pts):
            t = i / (n - 1); c = [a + (d - a) * t for a, d in zip(col0, col1)]
            for q in (-1, 0, 1):
                s.v.append(tuple(np.add(p, np.multiply(side, q * wid[i])) + np.array([0, 0, -abs(q) * wid[i] * 0.35]))); s.c.append(c if q else [x * 0.86 for x in c])
        for i in range(n - 1):
            for q in range(2):
                a = b + i * 3 + q; s.f.append((a, a + 1, a + 4, a + 3))


def jit(c, a, r): 
    k = 1 + r.uniform(-a, a); return [min(1, max(0, x * k * (1 + r.uniform(-a, a) * .35))) for x in c]


def blade(m, r, root, ang, length, width, col, tip, droop=0.8, lean=0.35, seg=7):
    d = np.array([math.cos(ang), math.sin(ang), 0.]); side = np.array([-math.sin(ang), math.cos(ang), 0.])
    pts, w, p = [], [], np.array(root, float); a = lean
    for i in range(seg):
        t = i / (seg - 1); pts.append(p.copy()); w.append(width * (0.6 + 1.2 * t) * (1 - t) ** 0.55 + 0.0006 if t < 1 else 0.0004)
        p = p + (d * math.sin(a) + np.array([0, 0, math.cos(a)])) * length / (seg - 1); a += droop / (seg - 1) * (0.4 + 1.4 * t)
    m.strip(pts, w, side, col, tip)
    return pts[-1]


def leaf(m, r, base, d, length, width, col, tip, curl=0.5):
    d = np.array(d, float); d /= np.linalg.norm(d); side = np.cross(d, [0, 0, 1.]); n = np.linalg.norm(side); side = side / n if n > 1e-3 else np.array([1., 0, 0])
    up = np.cross(side, d); pts, w = [], []
    for i in range(6):
        t = i / 5; pts.append(np.array(base) + d * length * t + up * length * (curl * (0.25 - (t - 0.5) ** 2) - curl * 0.5 * t * t)); w.append(width * math.sin(math.pi * min(0.98, t ** 0.75 * 0.96 + 0.03)))
    m.strip(pts, w, side, col, tip)


def stem(m, r, a, b, w, col, bow=0.03):
    a, b = np.array(a, float), np.array(b, float); o = np.array([r.uniform(-bow, bow), r.uniform(-bow, bow), 0])
    for side in ([1., 0, 0], [0, 1., 0]):
        m.strip([a + (b - a) * t + o * math.sin(math.pi * t) for t in np.linspace(0, 1, 5)], [w * (1 - .4 * t) for t in np.linspace(0, 1, 5)], np.array(side), col, col)


def daisy(m, r, c, rad, n, pw, col, tip, eye, face, droop=0.0, eye_h=0.3):
    face = np.array(face, float); face /= np.linalg.norm(face); u = np.cross(face, [0.3, 0.9, 0.1]); u /= np.linalg.norm(u); v = np.cross(face, u)
    o = r.uniform(0, 7)
    for i in range(n):
        a = o + math.tau * i / n; d = u * math.cos(a) + v * math.sin(a); side = -u * math.sin(a) + v * math.cos(a)
        L = rad * r.uniform(.85, 1.08); pts = [np.array(c) + d * L * t + face * (L * (0.18 * t - (0.25 + droop) * t * t)) for t in (0.12, .4, .7, .92, 1)]
        m.strip(pts, [pw * .5, pw * .95, pw, pw * .7, pw * .15], side, jit(col, .12, r), jit(tip, .12, r))
    if eye:
        ball(m, r, np.array(c) + face * rad * .1 * eye_h, rad * .3, eye, 1 + eye_h, face)


def ball(m, r, c, rad, col, sq=1.0, up=(0, 0, 1.)):
    b = len(m.v); up = np.array(up, float); u = np.cross(up, [0.3, 0.9, 0.1]); u /= np.linalg.norm(u); w = np.cross(up, u)
    for i in range(5):
        th = math.pi * i / 4
        for j in range(8):
            ph = math.tau * j / 8; m.v.append(tuple(np.array(c) + (u * math.cos(ph) + w * math.sin(ph)) * rad * math.sin(th) + up * rad * sq * math.cos(th))); m.c.append(jit(col, .25, r))
    for i in range(4):
        for j in range(8):
            m.f.append((b + i * 8 + j, b + i * 8 + (j + 1) % 8, b + i * 8 + 8 + (j + 1) % 8, b + i * 8 + 8 + j))


G = [.13, .21, .06]; G2 = [.24, .33, .1]; GY = [.36, .36, .13]; DRY = [.5, .39, .2]; TAN = [.62, .5, .3]; BR = [.23, .15, .09]; SAGE = [.3, .36, .26]


def root(r, rx=.3, ry=.16): 
    a, q = r.uniform(0, math.tau), math.sqrt(r.random()); return np.array([math.cos(a) * rx * q, math.sin(a) * ry * q, 0])


def mound(m, r, n, h, w, lw, ll, col, tip, dry=.12, rx=.33):
    """leafy stems filling a dome"""
    for _ in range(n):
        b = root(r, rx); a = math.atan2(b[1], b[0]) + r.uniform(-.8, .8); k = np.linalg.norm(b / [rx, .16, 1]); H = h * (1 - .45 * k * k) * r.uniform(.7, 1.05)
        e = b * w + np.array([math.cos(a) * .05, math.sin(a) * .04, H]); c = jit(col, .2, r); t = jit(tip if r.random() > dry else DRY, .15, r)
        stem(m, r, b * .6, e, .0025, c)
        for i in range(max(4, int(H / ll * 2.4))):
            t_ = r.uniform(.12, 1.); p = b * .6 + (e - b * .6) * t_; q = r.uniform(0, math.tau)
            leaf(m, r, p, [math.cos(q), math.sin(q), r.uniform(.05, .8)], ll * r.uniform(.6, 1.1), lw, c, t)
        yield e


def spikes(m, r, tops, L, rad, n, col, tip):
    for e in tops:
        x = np.array([r.uniform(-.05, .05), r.uniform(-.05, .05), L * r.uniform(.6, 1.15)]); stem(m, r, e, e + x, .003, jit(G2, .2, r))
        for i in range(n):
            t = i / n; q = i * 2.4; p = e + x * (.12 + .88 * t); R = rad * (1 - .5 * t)
            leaf(m, r, p, [math.cos(q), math.sin(q), .5], R, R * .38, jit(col, .2, r), jit(tip, .2, r), .3)


def rose(m, r, c, R, col):
    f = np.array([r.uniform(-.6, .6), -1, r.uniform(.2, 1.1)])
    for k, (s, n) in enumerate(((1, 6), (.72, 5), (.45, 4))):
        daisy(m, r, np.array(c) + f / np.linalg.norm(f) * R * .16 * k, R * s, n, R * s * .55, [x * (.8 - .1 * k) for x in col], col, None, f, droop=-.35 * (k + 1))


def make(i, r):
    m = M(); up = lambda: [r.uniform(-.6, .6), r.uniform(-1.1, -.1), r.uniform(.5, 1.3)]
    if i == 0: spikes(m, r, [e for e in mound(m, r, 46, .42, 1.1, .022, .075, G, G2)], .3, .034, 34, [.62, .035, .03], [.8, .08, .05])
    if i == 1:
        for e in mound(m, r, 120, .3, 1.35, .016, .05, G, G2): daisy(m, r, e + [0, 0, .012], .043, 5, .025, [.45, .02, .22], [.75, .07, .42], [.7, .6, .3], up(), -.1)
    if i == 2:
        for e in mound(m, r, 60, .5, 1.25, .013, .07, G, G2):
            for _ in range(12): daisy(m, r, e + np.array([r.gauss(0, .035), r.gauss(0, .035), r.uniform(0, .05)]), .019, 5, .012, [.75, .45, .55], [.86, .66, .72], [.5, .15, .25], up())
    if i == 3:
        for e in mound(m, r, 90, .42, 1.2, .008, .07, G, G2): daisy(m, r, e + [0, 0, .03], .036, 9, .012, [.8, .45, .03], [.9, .62, .06], [.45, .25, .03], up())
    if i == 4:
        for e in mound(m, r, 170, .2, 1.4, .007, .035, SAGE, G2, .2):
            for _ in range(7): daisy(m, r, e + np.array([r.gauss(0, .022), r.gauss(0, .022), r.uniform(0, .025)]), .012, 4, .009, [.72, .72, .68], [.88, .87, .82], None, up())
    if i == 5: spikes(m, r, [e for e in mound(m, r, 80, .32, 1.3, .013, .045, SAGE, [.36, .42, .28])], .34, .022, 30, [.2, .13, .42], [.38, .28, .66])
    if i == 6:
        for e in mound(m, r, 30, .62, 1.2, .022, .13, G, G2, .25): daisy(m, r, e + [0, 0, .06], .058, 12, .014, [.6, .2, .4], [.74, .42, .58], [.42, .17, .05], [r.uniform(-.3, .3), -.35, 1], 1.0, .9); stem(m, r, e, e + [0, 0, .06], .004, G2)
        for _ in range(9): e = root(r, .4) + [0, 0, r.uniform(.6, .85)]; stem(m, r, [e[0] * .7, e[1] * .6, 0], e, .004, BR); ball(m, r, e, .021, [.13, .08, .05], 1.2)
    if i == 7:
        for e in mound(m, r, 48, .52, 1.25, .022, .1, G, G2, .2): daisy(m, r, e + [0, 0, .04], .055, 13, .013, [.78, .4, .02], [.88, .6, .05], [.07, .035, .02], up(), .2, .7)
    if i in (8, 9):
        for _ in range(26):
            b = root(r, .16, .1); a = math.atan2(b[1], b[0]) + r.uniform(-.9, .9); e = b + np.array([math.cos(a) * r.uniform(.05, .34), math.sin(a) * .16, r.uniform(.35, .86)]); stem(m, r, b, e, .006, [.2, .17, .08], .05)
            for _ in range(20):
                t = r.uniform(.2, 1); p = b + (e - b) * t; q = r.uniform(0, 7); c = jit(G, .25, r)
                for s in (-.5, 0, .5): leaf(m, r, p + np.array([math.cos(q), math.sin(q), .2]) * .03 * (1 - abs(s)), [math.cos(q + s * 1.6), math.sin(q + s * 1.6), .25], .062, .02, c, jit(G2 if r.random() > .15 else DRY, .2, r))
            if r.random() < .85: rose(m, r, e + [0, 0, .02], r.uniform(.034, .052), jit([.55, .03, .04] if i == 8 else r.choice([[.8, .5, .52], [.85, .72, .62], [.75, .3, .4]]), .1, r))
            if r.random() < .5: ball(m, r, e + np.array([r.uniform(-.08, .08), 0, -.03]), .012, [.5, .13, .04])
    if i == 10:
        for _ in range(230): blade(m, r, root(r, .09, .07), r.uniform(0, 7), r.uniform(.45, .8), .004, jit(G2, .25, r), jit(DRY, .2, r), r.uniform(.9, 1.9), r.uniform(.05, .45))
        for _ in range(34):
            b = root(r, .07, .05); a = r.uniform(0, 7); e = b + np.array([math.cos(a) * r.uniform(.02, .2), math.sin(a) * .1, r.uniform(.78, .96)]); stem(m, r, b, e, .0024, TAN)
            for k in range(46): t = k / 46; q = k * 2.4; leaf(m, r, e + (e - b) * (-.24 + .25 * t), [math.cos(q), math.sin(q), 2.2], .035 * (1.1 - t), .0026, jit(TAN, .2, r), jit([.72, .6, .4], .15, r))
    if i == 11:
        for _ in range(420): blade(m, r, root(r, .2, .12), r.uniform(0, 7), r.uniform(.4, .95), .0045, jit(r.choice([G, G2, G2, GY]), .25, r), jit(r.choice([DRY, TAN, GY]), .2, r), r.uniform(.3, 1.3), r.uniform(.02, .35))
    if i == 12:
        for _ in range(150):
            b = root(r, .3, .16); q = r.uniform(0, 7); e = b * 1.25 + [0, 0, .06 + .24 * r.random() * (1 - .5 * abs(b[0]) / .3)]; stem(m, r, b, e, .003, [.25, .06, .07]); c = jit([.2, .05, .07], .3, r)
            for s in range(-2, 3): leaf(m, r, e, [math.cos(q + s * .55), math.sin(q + s * .55), .25], .068, .03, c, jit([.36, .13, .1], .25, r), .3)
        for _ in range(16):
            e = root(r, .3) + [0, 0, r.uniform(.4, .62)]; stem(m, r, [e[0] * .8, e[1], 0], e, .0025, [.35, .12, .1])
            for _ in range(16): ball(m, r, e + np.array([r.gauss(0, .014), r.gauss(0, .014), -r.uniform(0, .16)]), .0055, [.7, .35, .35])
    if i == 13:
        for _ in range(75): 
            b = root(r, .1, .07); q = r.uniform(0, 7); L = r.uniform(.12, .32); e = b + np.array([math.cos(q) * L * .9, math.sin(q) * L * .5, r.uniform(.12, .4)]); stem(m, r, b, e, .005, G2); leaf(m, r, e, [math.cos(q), math.sin(q), -.15], .2, .062, jit(G, .2, r), jit(G2 if r.random() > .3 else DRY, .2, r), .7)
        for _ in range(6): e = root(r, .1) + [0, 0, r.uniform(.6, .78)]; spikes(m, r, [e - [0, 0, .3]], .3, .022, 14, [.5, .42, .6], [.62, .55, .7]); stem(m, r, [0, 0, 0], e - [0, 0, .3], .004, G2)
    if i == 14:
        for e in mound(m, r, 42, .72, 1.3, .008, .07, DRY, TAN, .9): ball(m, r, e, .016, BR); [leaf(m, r, e, [math.cos(q), math.sin(q), .4], .03, .004, BR, DRY) for q in np.linspace(0, 6.2, 9)]
        for _ in range(120): blade(m, r, root(r, .32, .14), r.uniform(0, 7), r.uniform(.25, .7), .004, jit(DRY, .2, r), jit(TAN, .2, r), r.uniform(.5, 2.2), r.uniform(.05, .7))
    if i == 15:  # creeper, seen flat on a wall: fills the tile
        for _ in range(26):
            p = np.array([r.uniform(-.48, .48), .02, 0.]); a = r.uniform(-.35, .35)
            for _ in range(r.randint(12, 26)):
                n = p + np.array([math.sin(a) * .045, 0, .045]); stem(m, r, p, n, .003, BR, 0); p = n; a += r.uniform(-.4, .4)
                if abs(p[0]) > .47 or p[2] > .96: break
                for _ in range(3):
                    q = r.uniform(0, 7); c = jit(r.choice([G, G, G2, G, G2, G, [.3, .13, .05]]), .25, r); b = p + np.array([math.cos(q) * .035, -r.uniform(.01, .07), math.sin(q) * .03]); q2 = r.uniform(-1.1, 1.1); y2 = -r.uniform(.15, 1.1)
                    for s in (-.8, 0, .8): leaf(m, r, b, [math.cos(-1.57 + s + q2), y2, math.sin(-1.57 + s + q2)], .055, .021, c, jit(c, .2, r), .15)
    return m


HGT = [1, .78, .92, .86, .66, 1.02, 1, 1, 1, 1, 1.05, 1, .9, .95, 1.05, 1]  # metres a tile shows (fills the tile better)

def render(i):
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; r = random.Random(900 + i); m = make(i, r)
    me = bpy.data.meshes.new("p"); me.from_pydata([tuple(float(x) for x in v) for v in m.v], [], m.f); ca = me.color_attributes.new("Col", 'FLOAT_COLOR', 'POINT')
    ca.data.foreach_set("color", np.array([list(c) + [1] for c in m.c], np.float32).ravel()); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); o = bpy.data.objects.new("p", me); s.collection.objects.link(o)
    mt = bpy.data.materials.new("m"); mt.use_nodes = True; nt = mt.node_tree; nt.nodes.clear(); a = nt.nodes.new("ShaderNodeVertexColor"); a.layer_name = "Col"; d = nt.nodes.new("ShaderNodeBsdfDiffuse"); t = nt.nodes.new("ShaderNodeBsdfTranslucent"); x = nt.nodes.new("ShaderNodeMixShader"); u = nt.nodes.new("ShaderNodeOutputMaterial")
    x.inputs[0].default_value = .35
    for n in (d, t): nt.links.new(a.outputs[0], n.inputs[0])
    nt.links.new(d.outputs[0], x.inputs[1]); nt.links.new(t.outputs[0], x.inputs[2]); nt.links.new(x.outputs[0], u.inputs[0]); me.materials.append(mt)
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .95
    l = bpy.data.lights.new("s", 'SUN'); l.energy = 1.6; l.angle = .6; lo = bpy.data.objects.new("s", l); lo.rotation_euler = (.55, .25, 0); s.collection.objects.link(lo)
    h = HGT[i]; c = bpy.data.cameras.new("c"); c.type = 'ORTHO'; c.ortho_scale = h; co = bpy.data.objects.new("c", c); co.location = (0, -5, h / 2 - .004); co.rotation_euler = (math.pi / 2, 0, 0); s.collection.objects.link(co); s.camera = co
    s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'; s.cycles.samples = 28; s.cycles.use_denoising = False; s.cycles.max_bounces = 3; s.render.film_transparent = True; s.render.threads_mode = 'FIXED'; s.render.threads = 2
    s.render.resolution_x = s.render.resolution_y = T; s.view_settings.view_transform = 'Standard'; s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'; s.render.filepath = f"{TMP}/t{i}.png"; bpy.ops.render.render(write_still=True)


for i in range(16):
    if not ONLY or i in ONLY: render(i)
from PIL import Image, ImageFilter
A = np.zeros((T * 4, T * 4, 4), np.float32)
for i in range(16):
    im = np.asarray(Image.open(f"{TMP}/t{i}.png").convert("RGBA")).astype(np.float32) / 255
    al = im[..., 3:]; col = im[..., :3] * al; w = al.copy(); out = im[..., :3].copy(); need = al[..., 0] < .5
    for rad in (2, 5, 12, 30, 90):  # bleed the colour outwards
        k = lambda a: np.stack([np.asarray(Image.fromarray((a[..., q] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(rad))) / 255. for q in range(a.shape[2])], 2)
        c2, w2 = k(col), k(w); ok = need & (w2[..., 0] > .02); out[ok] = (c2 / np.maximum(w2, 1e-4))[ok]; need &= ~ok
    out[need] = (.2, .24, .1); al = np.clip(al * 1.25, 0, 1)
    if i == 15:  # ragged outline, so strands overlap without straight edges
        q = Image.fromarray(np.random.default_rng(15).integers(0, 255, (14, 14), np.uint8)).resize((T, T), Image.BICUBIC); q = np.asarray(q) / 255.; g = np.abs(np.linspace(-1, 1, T))
        al *= ((1 - np.maximum(g[None], g[:, None]) ** 2 - .45 * (g[None] ** 2 + g[:, None] ** 2) + .55 * (q - .5)) > .12)[..., None]
    if i != 15: al[:, :3] = 0; al[:, -3:] = 0; al[:3] = 0
    y, x = divmod(i, 4); A[y * T:y * T + T, x * T:x * T + T] = np.concatenate([out, al], 2)
os.makedirs(os.path.dirname(OUT), exist_ok=True); im = Image.fromarray((A * 255 + .5).astype(np.uint8)); im.save(OUT)
bg = Image.new("RGBA", im.size, (120, 130, 150, 255)); bg.alpha_composite(im); bg.convert("RGB").resize((1400, 1400)).save(f"{TMP}/view.jpg")
