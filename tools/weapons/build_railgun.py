# build_railgun - D-219: Dorn's railgun "Q.E.D.", modelled, painted and baked here from nothing (ours, CC0): two copper rails in glass-fibre
# clamps with wound coils, four big capacitors, an instrument case as receiver with a gauge and five neon tubes, shotgun wood, cables.
# Writes assets/weapons/real/railgun_dorn.glb: surface 0 = everything (baked colour / roughness-metal / normal), surface 1 = the glowing
# parts, uv.x = when they light up while charging (0 capacitors .. 1 muzzle), uv.y = kind (0.25 tube, 0.75 coil ring) for shaders/rail_glow.
# Bones as data/weapons/gun_parts.json "railgun_dorn" lists them (bolt, trigger, mag). Gun space: metres, grip at the origin, muzzle -z, y up.
# Usage: python3.13 build_railgun.py <project dir> <work dir> [texture px] ; ~6 min. Depends on: rail_kit.py.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rail_kit import *

PARTS = ["bolt", "trigger", "mag"]
# --- the gun ----------------------------------------------------------------------------------------
RY = 0.092  # bore height
# receiver: instrument case, a lid with a seam, louvres, rear cap
box((0, 0.072, -0.095), (0.056, 0.078, 0.29), "green", 0.0045, seg=3); box((0, 0.1125, -0.095), (0.0585, 0.004, 0.293), "steel", 0.001); box((0, 0.030, -0.095), (0.046, 0.012, 0.27), "black", 0.002)
box((0, 0.072, 0.054), (0.05, 0.07, 0.014), "steel", 0.003); box((0, 0.076, -0.244), (0.062, 0.082, 0.014), "steel", 0.003)
for z in (-0.225, -0.13, 0.03):
    for s in (-1, 1): screw((s * 0.0285, 0.104, z), (s, 0, 0), 0.0034); screw((s * 0.0285, 0.042, z), (s, 0, 0), 0.0034)
for i in range(6): box((0.0285, 0.058, -0.005 + i * 0.009), (0.004, 0.026, 0.0045), "green", 0.0012, (0, 24, 0))
# left side (towards you): the panel, the gauge, two toggles, tape with its name
box((-0.0292, 0.076, -0.112), (0.004, 0.062, 0.105), "black", 0.0015); label((-0.0314, 0.057, -0.112), (0, 0, 1), (0, 1, 0), 0.066, 0.022, R(512, 0, 1023, 255))
cyl((-0.031, 0.085, -0.135), (-0.0385, 0.085, -0.135), 0.0195, "steel", 0.0015, 28); label((-0.0387, 0.0855, -0.135), (0, 0, 1), (0, 1, 0), 0.034, 0.034, R(0, 256, 255, 511), round_=True)
for z in (-0.097, -0.079): cyl((-0.031, 0.088, z), (-0.035, 0.088, z), 0.0052, "steel", 0.0006, 6); cyl((-0.035, 0.088, z), (-0.047, 0.093 if z < -0.09 else 0.083, z), 0.0019, "steel", 0.0005, 10, 0.0028)
box((-0.0288, 0.071, 0.0), (0.0012, 0.032, 0.072), "label", 0, (0, 0, 0)); objs.pop(); label((-0.0289, 0.078, -0.007), (0, 0.05, 1), (0, 1, -0.05), 0.076, 0.034, R(0, 0, 511, 255))
label((0.0289, 0.083, -0.165), (0, 0, -1), (0, 1, 0), 0.06, 0.03, R(256, 256, 767, 511)); label((0.0289, 0.083, -0.03), (0, -0.06, -1), (0, 1, -0.06), 0.032, 0.03, R(768, 256, 1023, 511))
# five neon tubes on the lid in a steel cradle: the charge, readable from behind
box((0, 0.1165, -0.075), (0.034, 0.005, 0.15), "black", 0.0012)
for i in range(6): box((0, 0.122, -0.003 - i * 0.0288), (0.032, 0.012, 0.0035), "steel", 0.0008)
for i in range(5):
    z = -0.0174 - i * 0.0288
    for x in (-0.008, 0.008): glow_obj(lathe((x, 0.1235, z + 0.0122), (0, 0, -1), [(0, 0.0012), (0.001, 0.0044), (0.003, 0.0054), (0.0214, 0.0054), (0.0234, 0.0044), (0.0244, 0.0012)], "white", 14, 0, 80), 0.05 + i * 0.13, 0.25)
# rails, clamps, coils
for s in (-1, 1): box((s * 0.0125, RY, -0.555), (0.0095, 0.021, 0.63), "copper", 0.0012)
Z = [-0.262, -0.345, -0.428, -0.511, -0.594, -0.677, -0.76]
for i, z in enumerate(Z):
    box((0, RY, z), (0.058, 0.056, 0.013), "fibre", 0.004, seg=2)
    for s in (-1, 1):
        for t in (-1, 1): screw((s * 0.0215, RY + t * 0.0205, z - 0.0065), (0, 0, -1), 0.0036); screw((s * 0.0215, RY + t * 0.0205, z + 0.0065), (0, 0, 1), 0.0036)
for s in (-1, 1):
    for t in (-1, 1): cyl((s * 0.0215, RY + t * 0.0205, Z[0]), (s * 0.0215, RY + t * 0.0205, Z[-1]), 0.0021, "steel", 0, 8)
for i in range(1, 6):
    a, b = Z[i] - 0.0115, Z[i + 1] + 0.0115; coil(a - 0.009, b + 0.009, RY, 0.0205, 0.0172, 0.0019, 12, "wire")
    for e, z in enumerate((a - 0.003, b + 0.003)): glow_obj(lathe((0, RY, z + 0.0025), (0, 0, -1), [(0, 0.0165), (0.0008, 0.0212), (0.0042, 0.0212), (0.005, 0.0165)], "white", 28, 0, 30), 0.25 + (i - 1) * 0.16 + e * 0.07, 0.75)
    tube([(0.021, RY + 0.012, a - 0.008), (0.032, RY + 0.022, a), (0.034, RY + 0.019, z + 0.02), (0.031, RY + 0.012, z + 0.006)], 0.0017, "red" if i % 2 else "rubber", 6, 5)
# muzzle: a slotted steel fork round white ceramic
box((0, RY, -0.8), (0.03, 0.028, 0.06), "white", 0.002)
for t in (-1, 1): box((0, RY + t * 0.0195, -0.822), (0.05, 0.009, 0.108), "steel", 0.002)
for s in (-1, 1): box((s * 0.0235, RY, -0.86), (0.0055, 0.046, 0.024), "steel", 0.0015); box((s * 0.0125, RY, -0.866), (0.009, 0.019, 0.012), "copper", 0.0012)
# capacitors 2 x 2 under a copper bus, strapped
for ix, x in enumerate((-0.0195, 0.0195)):
    for iz, z in enumerate((-0.218, -0.258)):
        lathe((x, 0.036, z), (0, -1, 0), [(0, 0.004), (0.0004, 0.0165), (0.002, 0.0182), (0.007, 0.0184), (0.0085, 0.0174), (0.0105, 0.0184), (0.098, 0.0184), (0.1, 0.0172), (0.1006, 0.004)], "steel", 26)
        bm = bmesh.new(); lay = bm.loops.layers.uv.new("lab"); n = 26; r = 0.01866; a0 = ix * 2.6 + iz * 1.3 + 2.2
        rr = R(0, 512, 1023, 767)
        for k in range(n):
            q = [bm.verts.new((x + r * math.cos(a0 + j * 2 * math.pi / n), y, z + r * math.sin(a0 + j * 2 * math.pi / n))) for j, y in ((k, 0.024), (k + 1, 0.024), (k + 1, -0.06), (k, -0.06))]
            f = bm.faces.new(q); u0, u1 = k / n, (k + 1) / n
            for lp, (u, v) in zip(f.loops, ((u0, 1), (u1, 1), (u1, 0), (u0, 0))): lp[lay].uv = (rr[2] - (rr[2] - rr[0]) * u, rr[1] + (rr[3] - rr[1]) * v)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); finish(bm, "sleeve", "label", 0, 0, 0, 80)
        cyl((x, -0.064, z), (x, -0.0705, z), 0.0052, "copper", 0.0006, 6)
        glow_obj(lathe((x, -0.0585, z), (0, -1, 0), [(0, 0.0182), (0.0006, 0.0196), (0.0034, 0.0196), (0.004, 0.0182)], "white", 26, 0, 30), 0.0, 0.5)
box((0, -0.0685, -0.218), (0.052, 0.0028, 0.011), "copper", 0.0008); box((0, -0.0685, -0.258), (0.052, 0.0028, 0.011), "copper", 0.0008)
for y in (0.0, -0.045): box((0, y, -0.238), (0.081, 0.009, 0.0815), "steel", 0.004, seg=2)
box((0, 0.0335, -0.238), (0.072, 0.008, 0.08), "black", 0.002)
# forend: old shotgun wood on a steel channel
bm = bmesh.new(); prof = [(-0.020, 0.060), (-0.0245, 0.050), (-0.0235, 0.036), (-0.014, 0.0265), (0, 0.0245), (0.014, 0.0265), (0.0235, 0.036), (0.0245, 0.050), (0.020, 0.060)]; rings = []
for z, k in ((-0.302, 0.86), (-0.31, 1.0), (-0.35, 1.03), (-0.40, 0.98), (-0.45, 1.02), (-0.478, 0.95), (-0.488, 0.78)): rings.append([bm.verts.new((x * k, 0.060 + (y - 0.060) * k, z)) for x, y in prof])
for q, w in zip(rings, rings[1:]):
    for i in range(len(prof)): bm.faces.new((q[i], w[i], w[(i + 1) % len(prof)], q[(i + 1) % len(prof)]))
bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges], cuts=1, smooth=0.6, use_grid_fill=True); finish(bm, "forend", "wood", 0, 0, 0, 50)
box((0, 0.0625, -0.395), (0.03, 0.006, 0.2), "steel", 0.0015)
for z in (-0.325, -0.462): box((0, 0.045, z), (0.0525, 0.043, 0.006), "steel", 0.003)
# grip (wood, tape), guard, trigger
bm = bmesh.new(); rings = []; n = 14
for y, z, a, b in ((0.03, -0.012, 0.0165, 0.0265), (0.012, -0.004, 0.0158, 0.0245), (-0.012, 0.006, 0.0165, 0.0235), (-0.04, 0.0155, 0.0172, 0.0238), (-0.068, 0.0245, 0.0165, 0.0245), (-0.082, 0.029, 0.0182, 0.0265), (-0.088, 0.031, 0.0165, 0.0245)):
    rings.append([bm.verts.new((a * abs(math.cos(t)) ** 0.8 * np.sign(math.cos(t)), y + 0.32 * b * math.sin(t) * 0.6, z + b * abs(math.sin(t)) ** 0.85 * np.sign(math.sin(t)))) for t in np.linspace(0, 2 * math.pi, n, endpoint=False)])
for q, w in zip(rings, rings[1:]):
    for i in range(n): bm.faces.new((q[i], q[(i + 1) % n], w[(i + 1) % n], w[i]))
bm.faces.new(rings[0]); bm.faces.new(rings[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges], cuts=1, smooth=0.7, use_grid_fill=True); finish(bm, "grip", "wood", 0, 0, 0, 60)
for i in range(7):
    y = -0.014 - i * 0.0075; z = 0.0067 + i * 0.0026; pts = [(0.0176 * math.cos(t), y + 0.0055 * math.sin(t) + 0.0075 * t / 6.283 * -1, z + 0.0246 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 13)]; o = tube(pts, 0.0036, "tape", 6, 2)
tube([(0, 0.028, -0.05), (0, 0.0, -0.053), (0, -0.0125, -0.066), (0, -0.0145, -0.09), (0, -0.0125, -0.116), (0, 0.002, -0.128), (0, 0.028, -0.13)], 0.0032, "steel", 8, 5)
tube([(0, 0.031, -0.083), (0, 0.02, -0.0865), (0, 0.009, -0.092), (0, 0.0, -0.0955)], 0.0038, "steel", 8, 4, PARTS.index("trigger") + 1)
# the charging lever (right) and its slot
box((0.0295, 0.092, -0.06), (0.003, 0.011, 0.115), "black", 0.001)
B = PARTS.index("bolt") + 1; cyl((0.028, 0.092, -0.1), (0.05, 0.092, -0.1), 0.0042, "steel", 0.0008, 14, bone=B); lathe((0.048, 0.092, -0.1), (1, 0, 0), [(0, 0.005), (0.003, 0.0085), (0.01, 0.0095), (0.017, 0.0085), (0.02, 0.004)], "black", 18, B); box((0.0305, 0.092, -0.1), (0.004, 0.016, 0.02), "steel", 0.001, bone=B)
# the sled with its scrap slug: goes in under the case, just behind the capacitors
G = PARTS.index("mag") + 1; box((0, 0.002, -0.167), (0.03, 0.05, 0.036), "steel", 0.003, bone=G); box((0, -0.0245, -0.167), (0.036, 0.006, 0.042), "black", 0.002, bone=G); box((0, 0.031, -0.167), (0.02, 0.016, 0.03), "copper", 0.002, bone=G)
cyl((0, 0.04, -0.150), (0, 0.04, -0.188), 0.0062, "steel", 0.0012, 6, bone=G); box((-0.0157, 0.004, -0.167), (0.0014, 0.026, 0.022), "red", 0.0005, bone=G)
# stock: two pipes, clamps, a wooden cheek, a rubber pad
cyl((0, 0.088, 0.05), (0, 0.082, 0.255), 0.0098, "steel", 0.001, 18); cyl((0, 0.045, 0.05), (0, -0.004, 0.25), 0.0082, "steel", 0.001, 16)
box((0, 0.04, 0.262), (0.034, 0.128, 0.018), "steel", 0.004, (-4, 0, 0)); box((0, 0.04, 0.279), (0.037, 0.136, 0.02), "rubber", 0.007, (-4, 0, 0), seg=3)
for i in range(6): box((0, -0.008 + i * 0.019, 0.2905 - i * 0.0013), (0.03, 0.005, 0.003), "rubber", 0.001, (-4, 0, 0))
box((0, 0.096, 0.158), (0.037, 0.026, 0.12), "wood", 0.0095, (-2, 0, 0), seg=4)
for z in (0.112, 0.204): box((0, 0.0905, z), (0.0395, 0.0385, 0.008), "steel", 0.0055, (-2, 0, 0), seg=3)
box((0, 0.045, 0.155), (0.012, 0.075, 0.01), "steel", 0.002, (-8, 0, 0)); lathe((-0.0225, 0.05, 0.085), (1, 0, 0), [(0, 0.004), (0.0015, 0.013), (0.043, 0.013), (0.045, 0.004)], "black", 20)
# cables from the bank to the breech, a coiled cord to the panel, zip ties
tube([(-0.026, -0.0685, -0.225), (-0.044, -0.062, -0.215), (-0.047, -0.01, -0.2), (-0.042, 0.03, -0.195), (-0.03, 0.05, -0.2)], 0.0046, "red", 10, 8); tube([(0.026, -0.0685, -0.225), (0.044, -0.062, -0.212), (0.047, -0.01, -0.196), (0.042, 0.03, -0.195), (0.03, 0.05, -0.2)], 0.0046, "rubber", 10, 8)
tube([(-0.02, 0.118, -0.225), (-0.026, 0.128, -0.25), (-0.028, 0.124, -0.3), (-0.026, 0.12, -0.35), (-0.012, 0.117, -0.36)], 0.0034, "red", 8, 7); tube([(0.02, 0.118, -0.225), (0.026, 0.13, -0.25), (0.029, 0.125, -0.3), (0.026, 0.12, -0.35), (0.012, 0.117, -0.36)], 0.0034, "rubber", 8, 7)
pts = []
for i in range(96):
    k = i / 95; a = i * 2 * math.pi / 8; c = Vector((0.031, 0.05 - 0.03 * math.sin(k * 3.14), 0.045 + 0.13 * k)); pts.append(c + Vector((0.0052 * math.cos(a), 0.0052 * math.sin(a), 0)))
tube([(0.022, 0.06, 0.03)] + pts + [(0.012, 0.05, 0.19)], 0.0016, "rubber", 5, 2)
for z in (-0.3,): box((0, 0.122, z), (0.066, 0.004, 0.005), "black", 0.001)
# sights: a peep behind, a post on the last clamp
SY = 0.156
box((0, 0.121, 0.03), (0.022, 0.02, 0.02), "steel", 0.002); box((0, 0.137, 0.03), (0.005, 0.02, 0.008), "steel", 0.001)
bm = bmesh.new(); n = 24
for (ro, ri) in ((0.0098, 0.0066),):
    v = [[bm.verts.new((r * math.cos(t * 2 * math.pi / n), SY + r * math.sin(t * 2 * math.pi / n), z)) for t in range(n)] for r, z in ((ro, 0.027), (ro, 0.033), (ri, 0.033), (ri, 0.027))]
    for k in range(4):
        for i in range(n): bm.faces.new((v[k][i], v[k][(i + 1) % n], v[(k + 1) % 4][(i + 1) % n], v[(k + 1) % 4][i]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces); finish(bm, "peep", "black", 0.0006, 1, 0, 50)
box((0, 0.128, Z[-1]), (0.012, 0.022, 0.011), "steel", 0.0015); box((0, 0.145, Z[-1]), (0.0024, 0.024, 0.006), "black", 0.0006)
for s in (-1, 1): box((s * 0.0085, 0.146, Z[-1]), (0.0022, 0.026, 0.009), "steel", 0.0006, (0, 0, -s * 10))

make("railgun_dorn", os.path.join(P, "assets/weapons/real/railgun_dorn.glb"))
