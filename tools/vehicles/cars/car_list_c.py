# car_list_c.py (D-225) - pickups, vans, trucks, bus and tractor. Invented makes, true sizes. The cab comes out of a hull like any car; frames, boxes, tanks and dual wheels are added.
# Depends on: car_list_a.py (helpers), car_body.py, car_trim.py, car_inside.py.
import numpy as np
from car_kit import *
import car_trim as T
import car_inside as I
import car_states as ST
from car_list_a import start, finish_common, scale_x
from car_list_b import poly, two


def pickup_66(m, st):
    """Hayes 100 '66: the farm truck."""
    L = 5.16
    d = dict(L=L, rail=1.665, tumble=0.150, crown=0.035, crown_p=2.6, roof_hw=0.68, hood_p=3.0, segs=4,
             plan=[(0, 0.90), (0.12, 0.940), (0.9, 0.965), (3.0, 0.970), (4.9, 0.965), (L, 0.945)],
             rocker=[(0, 0.50), (0.4, 0.46), (0.9, 0.40), (3.0, 0.40), (3.9, 0.44), (L, 0.52)],
             belt=[(0, 0.985), (0.3, 1.010), (1.5, 1.060), (2.86, 1.085), (3.1, 1.085), (L, 1.085)],
             prof=[(0, [(0, 0.060), (0.15, 0.022), (0.45, 0.012), (0.60, 0.012), (0.68, 0.0), (0.76, 0.0), (0.84, 0.012), (1, 0.032)])],
             hood=[(0, 0.995), (0.2, 1.050), (0.7, 1.110), (1.5, 1.150)], ledge=0.030,
             nose=[(0.40, 0.07), (0.60, 0.04), (0.80, 0.03), (1.02, 0.06)], nose_w=[(0, 0), (0.6, 0.004), (0.8, 0.018), (0.95, 0.07)],
             wind=(1.46, 1.140, 1.76, 1.690, 0.120, 0.014), roof=[(1.7, 1.690), (1.95, 1.745), (2.3, 1.765), (2.7, 1.745), (2.9, 1.70)],
             back=(2.92, 1.10, 2.86, 1.69, 0.0, 0.0), tail=[(0.40, 0.02), (1.1, 0.0)], tail_w=[(0, 0), (0.9, 0.0), (0.98, 0.012)],
             bottom_f=0.52, bottom_r=0.52, r_corner=0.040, r_shoulder=0.030, r_nose=0.030, r_tail=0.02, r_rail=0.045, r_pillar=0.030,
             arches=[dict(s=0.84, y=0.375, r=0.435, squash=0.98, flat=0.78), dict(s=3.80, y=0.375, r=0.430, squash=0.92, flat=0.78)],
             wheel=dict(R=0.365, w=0.200, rim=0.205, track=0.80),
             doors=[dict(name="f", f=[(1.50, 0.445), (1.46, 0.60), (1.46, 2.0)], r=[(2.60, 0.445), (2.60, 1.09), (2.64, 2.0)], bars=[[(1.86, 1.0), (1.90, 1.9)]])],
             seams=[[(2.955, 0), (2.955, 1.3)], [(2.975, 0), (2.975, 1.3)]], side_glass={},
             cabin=(1.46, 2.86), floor=0.50, cowl=0.14, frame=0.040, hood_in=0.010, cabin_hw=0.76, bay_hw=0.58, gate_y=0.62, gate_hw=0.76, bulkhead=True, shelf_y=1.09, bed_mat="plank", well=0.26)
    b = start(m, d, st)
    h = b.h
    b.side()
    gr = rect(-0.80, 0.80, 0.735, 0.925, 0.05)
    b.nose(holes=[gr])
    T.grille(b, h.nose, gr, "bars", 3, "chrome", 0.05, frame="chrome", t=0.022)
    T.round_lamp(b, h.nose, 0.655, 0.830, 0.090, out=0.018, bw=0.020)
    T.round_lamp(b, h.nose, 0.655, 0.665, 0.040, "amber", out=0.014, bw=0.010)
    b.front_top()
    b.top()
    cab_back(b, 0.44, 0.20)
    b.bed(floor=0.74, front=2.98, gate_open="tailgate" in m.pose)
    T.lens(b, h.tail, rect(0.80, 0.90, 0.78, 0.96, 0.02), "red", 0.006, both=True, bezel="chrome", bw=0.010, bout=0.008)
    T.bumper(b, 0.560, T.blade(0.150, 0.038), 0.050, 0.34)
    T.bumper(b, 0.530, T.slab(0.140, 0.03, 0.01), 0.055, 0.05, True, "paint")
    T.moulding(b, [(0, 0.862), (L, 0.885)], 0.20, 5.02, 0.022, 0.010, "chrome", [1.46, 2.604, 2.965])
    for a in b.arches:
        T.lip(b, a, t=0.016)
    T.handle(b, "f", 2.48, 0.99)
    T.mirror_door(b, "f", 1.70, 1.22, (0.15, 0.20), "west", arm=0.09)
    T.wipers(b, (0.20, -0.42), 0.40, 8, "chrome")
    T.plate(b, 0.66, True, x=-0.45, out=0.03)
    T.aerial(b, 1.20)
    I.cabin(b, [dict(s=2.62, w=1.40, bench=True, h=0.50)], 1.07, (1.50, 1.82), y_seat=0.74, burned=st.get("burned", False), dash_style="square", tunnel=False, steer_big=False)
    I.engine_bay(b, 0.18, 1.28)
    if m.level == 2:  # what is left in the bed
        g = np.random.default_rng(3)
        m.add(K.box((0.35, 0.86, -1.45), (0.55, 0.22, 0.35), 0.01, K.rot(V(0, 1, 0), 20)), "plank", "body", uv2=(0.2, 0))
        m.add(I.pad((-0.35, 0.80, -0.85), (0.8, 0.14, 0.9), 2.4, 3), "leaves", "body", uv2=(0.3, 0))
    finish_common(b, st, "dogdish", frame=True, tread="truck")
    return b


def cab_back(b, hw, hh, y=None, win=True):
    """Upright back wall of a pickup cab with its window."""
    h, m = b.h, b.m
    b.strip(b._wedge("c", "deck"), 1, both=True)
    g = h.region_cross("roof_back", h.X["back_base"], "c", d_up=h.r["pillar"])
    x0, y0, x1, y1 = g.bounds
    ym = (y0 + y1) / 2 + 0.02
    w = rect(-hw, hw, ym - hh, ym + hh, 0.05).intersection(g.buffer(-0.03))
    b.paint(g.difference(w), h.back, "body", 1, both=False)
    b._pane("back", w, h.back)
    P = h.back.at([(0.0, y0)])[0]
    xw = float(h.S(np.array([h.L / 2 - P[2]]), np.array([y0 - 0.05]))[0]) - 0.03
    m.add(K.box((0, (y0 + 0.45) / 2, P[2] + 0.012), (2 * xw, y0 - 0.45, 0.02), 0.0, bevel=0.0), "paint", uv2=(0, 0), rust=0.5)


def pickup_18(m, st):
    """Titanus 1500 '18 crew cab, the sort that never carried anything."""
    L = 5.86
    d = dict(L=L, rail=1.815, tumble=0.175, crown=0.035, crown_p=2.5, roof_hw=0.70, hood_p=3.0, segs=4, step=0.19,
             plan=[(0, 0.925), (0.12, 0.965), (0.7, 1.000), (4.0, 1.005), (5.5, 0.995), (L, 0.970)],
             rocker=[(0, 0.46), (0.5, 0.43), (1.0, 0.405), (4.0, 0.405), (4.9, 0.47), (L, 0.54)],
             belt=[(0, 1.080), (0.2, 1.130), (1.0, 1.175), (2.6, 1.215), (3.9, 1.235), (4.1, 1.240), (L, 1.240)],
             prof=[(0, [(0, 0.045), (0.12, 0.012), (0.30, 0.016), (0.52, 0.020), (0.72, 0.0), (0.75, 0.0), (0.79, 0.014), (1, 0.040)])],
             hood=[(0, 1.090), (0.15, 1.155), (0.6, 1.215), (1.5, 1.270)], ledge=0.020,
             nose=[(0.36, 0.08), (0.55, 0.02), (0.85, 0.0), (1.12, 0.07)], nose_w=[(0, 0), (0.5, 0.012), (0.8, 0.07), (0.92, 0.14), (1.0, 0.24)],
             wind=(1.50, 1.265, 2.20, 1.835, 0.130, 0.018), roof=[(2.1, 1.830), (2.4, 1.890), (2.9, 1.915), (3.6, 1.895), (3.95, 1.845)],
             back=(4.02, 1.245, 3.90, 1.830, -0.02, 0.0), tail=[(0.40, 0.04), (0.80, 0.0), (1.24, 0.01)], tail_w=[(0, 0), (0.85, 0.008), (0.95, 0.03), (1.02, 0.08)],
             bottom_f=0.47, bottom_r=0.54, r_corner=0.060, r_shoulder=0.040, r_nose=0.045, r_tail=0.02, r_rail=0.045, r_pillar=0.030,
             arches=[dict(s=0.97, y=0.405, r=0.475, squash=0.99, flat=0.82), dict(s=4.72, y=0.405, r=0.470, squash=0.97, flat=0.82)],
             wheel=dict(R=0.400, w=0.265, rim=0.232, track=0.855),
             doors=[dict(name="f", f=[(1.62, 0.46), (1.57, 0.62), (1.57, 2.1)], r=[(2.68, 0.46), (2.69, 1.21), (2.74, 2.1)]),
                    dict(name="r", f=[(2.688, 0.46), (2.698, 1.21), (2.748, 2.1)], r=[(3.74, 0.46), (3.76, 1.21), (3.78, 2.1)])],
             seams=[[(4.045, 0), (4.045, 1.5)], [(4.070, 0), (4.070, 1.5)], [(0.50, 0), (0.50, 0.74), (0.0, 0.78)]], nose_seams=[],
             cabin=(1.55, 3.92), floor=0.56, cowl=0.08, frame=0.036, hood_in=0.030, cabin_hw=0.82, bay_hw=0.62, gate_y=0.70, gate_hw=0.78, shelf_y=1.24, bed_mat="trim", well=0.32)
    b = start(m, d, st)
    h = b.h
    b.side()
    reg = h.region_cross("hood_front", None, "fc", d_up=h.r["nose"])
    lamp = poly((0.56, 0.86), (0.92, 0.87), (0.92, 1.045), (0.60, 1.035), r=0.015).intersection(reg.buffer(-0.008))
    gr = poly((-0.52, 0.80), (0.52, 0.80), (0.555, 1.045), (-0.555, 1.045), r=0.03)
    low = rect(-0.50, 0.50, 0.50, 0.58, 0.02)
    b.nose(holes=two(lamp) + [gr, low])
    T.lens(b, h.nose, lamp, "lamp", -0.004, both=True, bezel="trim", bw=0.006, bout=0.003)
    T.grille(b, h.nose, gr, "bars", 3, "chrome", 0.07, frame="chrome", t=0.030)
    T.grille(b, h.nose, low, "bars", 1, "trim", 0.05)
    T.lens(b, h.nose, rect(0.62, 0.74, 0.52, 0.59, 0.02), "lamp", 0.050, both=True, bezel="trim", lod=2)
    b.front_top(cowl_mat="trim")
    b.top()
    cab_back(b, 0.56, 0.19)
    b.bed(floor=0.80, front=4.09, gate_open="tailgate" in m.pose, wheel_box=(0.28, 0.20))
    tl = rect(0.80, 0.935, 0.86, 1.19, 0.02).intersection(b.tail_region.buffer(-0.006))
    T.lens(b, h.tail, tl, "red", 0.006, both=True, bezel="trim", bw=0.006, bout=0.008)
    T.bumper(b, 0.655, T.slab(0.235, 0.05, 0.03), 0.012, 0.30, False, "chrome")
    T.bumper(b, 0.620, T.slab(0.175, 0.05, 0.02), 0.055, 0.24, True, "chrome")
    if m.level:
        clad = unary_union([a.buffer(0.045, quad_segs=4) for a in b.arches]).intersection(b.region)
        m.add(panel(clad, h.side, b.step, 0.012, 0.014), "trim", "body", both=True, cast=False)
        for sx in (1, -1):
            m.add(K.tube(np.array([(sx * 0.97, 0.40, L / 2 - 1.62), (sx * 1.00, 0.38, L / 2 - 1.8), (sx * 1.00, 0.38, L / 2 - 3.7), (sx * 0.97, 0.40, L / 2 - 3.88)]), 0.036, 8), "trim")
    T.handle(b, "f", 2.56, 1.03, "grab", "chrome")
    T.handle(b, "r", 3.64, 1.04, "grab", "chrome")
    T.mirror_door(b, "f", 1.96, 1.29, (0.20, 0.22), "modern", "trim", arm=0.06)
    T.wipers(b, (0.22, -0.50), 0.60, 6)
    T.plate(b, 0.62, True, out=0.11)
    I.cabin(b, [dict(s=2.68, xs=(0.40, -0.40), w=0.56, h=0.66), dict(s=3.62, w=1.46, bench=True, head=True)], 1.22, (1.62, 2.12), wheel=(0.40, None), y_seat=0.84, burned=st.get("burned", False), dash_style="square")
    I.engine_bay(b, 0.36, 1.36)
    finish_common(b, st, "alloy6", frame=True, tread="snow")
    return b


VAN = dict(rail=1.90, tumble=0.135, crown=0.035, crown_p=2.8, roof_hw=0.74, hood_p=2.8, segs=4, step=0.21,
           belt=[(0, 0.93), (0.2, 0.985), (0.8, 1.080), (1.5, 1.130), (5.6, 1.145)],
           prof=[(0, [(0, 0.055), (0.15, 0.020), (0.45, 0.004), (0.62, 0.0), (0.66, 0.0), (0.70, 0.010), (1, 0.036)])],
           hood=[(0, 0.940), (0.15, 1.005), (0.5, 1.095), (1.05, 1.185)], ledge=0.018,
           nose=[(0.36, 0.07), (0.50, 0.03), (0.75, 0.02), (0.96, 0.08)], nose_w=[(0, 0), (0.5, 0.010), (0.8, 0.045), (0.92, 0.10), (1.0, 0.18)],
           wind=(1.02, 1.180, 1.72, 1.930, 0.110, 0.016),
           bottom_f=0.42, bottom_r=0.44, r_corner=0.055, r_shoulder=0.040, r_nose=0.035, r_rail=0.070, r_pillar=0.032)


def van_front(b, colour="lamp"):
    """The face the van, box truck and ambulance share: grille with square lamps, bumper, hood, windscreen."""
    h, m = b.h, b.m
    lamp = rect(0.60, 0.80, 0.735, 0.880, 0.012)
    gr = rect(-0.56, 0.56, 0.725, 0.895, 0.02)
    b.nose(holes=two(lamp) + [gr])
    T.lens(b, h.nose, lamp, "lamp", -0.015, both=True, bezel="trim", bw=0.012, bout=0.004)
    T.lens(b, h.nose, rect(0.60, 0.80, 0.675, 0.715, 0.008), "amber", 0.003, both=True)
    T.grille(b, h.nose, gr, "egg", 4, "trim", 0.05, vn=11, frame="trim")
    b.front_top(cowl_mat="trim")
    T.bumper(b, 0.540, T.blade(0.175, 0.040), 0.050, 0.32, False, "chrome")
    T.wipers(b, (0.12, -0.60), 0.58, 5)
    T.plate(b, 0.545, False, out=0.10)


def van_97(m, st):
    """Hauler 250 '97: work van, lettered by whoever owned it."""
    L = 5.46
    d = dict(VAN, L=L, plan=[(0, 0.905), (0.12, 0.95), (0.7, 0.995), (1.6, 1.005), (4.9, 1.005), (L, 0.985)],
             rocker=[(0, 0.40), (0.5, 0.34), (0.9, 0.31), (4.0, 0.31), (4.7, 0.36), (L, 0.42)],
             roof=[(1.6, 1.930), (1.95, 2.010), (2.5, 2.045), (4.6, 2.040), (L, 2.005)],
             tail=[(0.36, 0.03), (0.6, 0.0), (1.15, 0.005), (1.95, 0.075)], tail_w=[(0, 0), (0.8, 0.006), (0.95, 0.03), (1.02, 0.07)],
             arches=[dict(s=0.86, y=0.355, r=0.410, squash=0.98), dict(s=4.24, y=0.355, r=0.405, squash=0.92)],
             wheel=dict(R=0.352, w=0.225, rim=0.205, track=0.855),
             doors=[dict(name="f", f=[(1.34, 0.355), (1.27, 0.52), (1.27, 2.2)], r=[(2.24, 0.355), (2.24, 1.14), (2.28, 2.2)])],
             seams=[[(0.40, 0), (0.40, 0.60), (0, 0.64)], [(3.62, 0), (3.62, 3)]], cabin=(1.10, 5.30), floor=0.50, cowl=0.09, frame=0.038, hood_in=0.03, cabin_hw=0.84, bay_hw=0.58, gate_hinge_y=1.9, gate_leaves=[("gate", 0.81, 1), ("gate_r", -0.81, -1)])
    b = start(m, d, st)
    h = b.h
    b.side()
    van_front(b)
    b.top()
    gl = poly((0.006, 0.56), (0.80, 0.56), (0.80, 1.15), (0.72, 1.885), (0.006, 1.885), r=0.03)
    wl = poly((0.09, 1.20), (0.70, 1.20), (0.65, 1.70), (0.09, 1.70), r=0.06)
    tl = rect(0.86, 0.955, 0.78, 1.10, 0.015).intersection(h.region_cross("roof_back", None, "c", d_up=h.r["pillar"]).buffer(-0.006))
    b.hatch([gl, scale_x(gl)], [wl, scale_x(wl)], holes=two(tl), group=["gate", "gate_r"])
    T.lens(b, h.tail, tl, "red", 0.004, both=True, bezel="trim", bw=0.005, bout=0.007)
    if m.level == 2:
        for y in (0.75, 1.72):
            m.add(K.box(h.tail.at([(0.83, y)], 0.01)[0], (0.09, 0.06, 0.02), 0.0, bevel=0.006), "steel", both=True, rust=0.8, cast=False)
        T.handle(b, "f", 2.12, 0.99, "flap", "trim")
        m.add(K.box(h.tail.at([(0.07, 0.98)], 0.012)[0], (0.03, 0.14, 0.02), 0.0, bevel=0.006), "trim", cast=False)
        for s in (2.3, 3.4, 4.6):  # ladder rack, with a ladder
            z = L / 2 - s
            y = 2.115
            m.add(K.tube(np.array([(-0.80, y - 0.10, z), (-0.78, y, z), (0.78, y, z), (0.80, y - 0.10, z)]), 0.014, 5), "steel", rust=0.8)
        for x in (0.20, 0.58):
            m.add(K.box((x, 2.15, L / 2 - 3.5), (0.028, 0.07, 3.1), 0.0, bevel=0.0), "alloy")
        for i in range(10):
            z = L / 2 - 2.05 - i * 0.32
            m.add(K.cyl((0.20, 2.15, z), (0.58, 2.15, z), 0.014, 5), "alloy")
    T.bumper(b, 0.520, T.blade(0.140, 0.040), 0.055, 0.12, True, "chrome")
    T.side_decal(b, 2.36, 3.98, 1.30, 1.72, (0.004, 2.02, 0.996, 2.98))
    T.moulding(b, [(0, 0.70), (L, 0.71)], 1.30, 3.80, 0.045, 0.013, "trim", [1.27, 2.244, 3.62])
    T.mirror_door(b, "f", 1.62, 1.26, (0.17, 0.26), "tall", arm=0.07)
    T.plate(b, 0.70, True, x=0.0, group="gate", out=0.012)
    I.cabin(b, [dict(s=2.16, xs=(0.45, -0.45), w=0.52, h=0.66)], 1.12, (1.14, 1.62), wheel=(0.45, None), y_seat=0.80, burned=st.get("burned", False), dash_style="square")
    I.engine_bay(b, 0.24, 0.92)
    if m.level == 2:  # shelves in the back
        for sg in (1, -1):
            for y in (0.95, 1.35):
                m.add(K.box((sg * 0.66, y, -0.95), (0.30, 0.03, 2.3), 0.0, bevel=0.0), "steel", rust=0.7)
            for i in range(4):
                m.add(K.box((sg * 0.66, 1.06, -0.1 - i * 0.55), (0.24, 0.18, 0.34), 0.01), ["plank", "trim", "box", "steel"][i], uv2=(0.3, 0))
    finish_common(b, st, "dogdish", tread="truck")
    return b


# ---- trucks ------------------------------------------------------------------------------------------------------------------------------------------------
def duals(b, s, R, w, rim, track, gone=False, tread="truck", name="wheel_r"):
    """Twin wheels on one axle."""
    m = b.m
    z = b.h.L / 2 - s
    for sg, n in ((1, "l"), (-1, "r")):
        c = V(sg * track, R, z)
        T.wheel(m, name + n, c, R, w, rim, "truck", sg, tread, dish=0.95)
        T.wheel(m, name + n, c - V(sg * (w + 0.06), 0, 0), R, w, rim, "truck", sg, tread, segs=18, dish=0.3) if m.level else None
    if m.level:
        m.add(K.cyl((-track + 0.1, R, z), (track - 0.1, R, z), 0.07, 8), "under", cull=False, rust=0.7)
        if m.level == 2:
            m.add(I.pad((0, R, z), (0.42, 0.42, 0.40), 2.4, 2), "under", cull=False)


def front_axle(b, s, R, w, rim, track, steer=0.0):
    m = b.m
    z = b.h.L / 2 - s
    for sg, n in ((1, "l"), (-1, "r")):
        c = V(sg * track, R, z)
        T.wheel(m, "wheel_f" + n, c, R, w, rim, "truck", sg, "truck", dish=-0.25)
        if steer:
            m.pose.setdefault("wheel_f" + n, []).append((V(0, 1, 0), steer, c))
    if m.level:
        m.add(K.cyl((-track + 0.05, R - 0.04, z), (track - 0.05, R - 0.04, z), 0.05, 6), "under", cull=False)


def rails(b, s0, s1, y, w=0.43, h=0.20):
    """Ladder frame."""
    m, L = b.m, b.h.L
    for sx in (-w, w):
        m.add(K.box((sx, y, L / 2 - (s0 + s1) / 2), (0.08, h, s1 - s0), 0.0, bevel=0.0), "under", cull=False, rust=0.8, small=False)
    if m.level == 2:
        for s in np.arange(s0 + 0.4, s1, 0.9):
            m.add(K.box((0, y, L / 2 - s), (2 * w, h * 0.7, 0.07), 0.0, bevel=0.0), "under", rust=0.8)


def cargo_box(b, s0, s1, hw, y0, y1, mat="box", ribs=0, letters=None, door="roll", rail="alloy"):
    """Van body: walls, corner rails, roof, back door. With the group 'gate' opened you look inside."""
    m, L = b.m, b.h.L
    z0, z1 = L / 2 - s0, L / 2 - s1
    zc, yc = (z0 + z1) / 2, (y0 + y1) / 2
    op = b.st.get("open", {}).get("gate")
    near = m.level == 2
    n = max(2, int((s1 - s0) / 0.6)) if near else 2
    zz = np.linspace(z0, z1, n + 1)
    uv = (0.1, 0.0) if mat == "box" else (0, 0)
    rust = lambda P: np.clip(1.0 - (P[:, 1] - y0) / 0.35, 0.0, 1.0)
    for sg in (1, -1):
        yy = np.linspace(y0, y1, 4 if near else 2)
        G = np.array([[(sg * hw, y, z) for z in zz] for y in yy])
        m.add(strip(G, out=(sg, 0, 0)), mat, uv2=uv, rust=rust)
    top = np.array([[(x, y1 + 0.03 * (1 - (x / hw) ** 2), z) for z in zz] for x in np.linspace(-hw, hw, 5 if near else 2)])
    m.add(strip(top, out=(0, 1, 0)), mat, uv2=uv, rust=0.2)
    f = np.array([[(-hw, y0, z0), (hw, y0, z0)], [(-hw, y1, z0), (hw, y1, z0)]])
    m.add(strip(f, out=(0, 0, 1)), mat, uv2=uv, rust=rust)
    m.add(strip(np.array([[(-hw, y0, z0), (hw, y0, z0)], [(-hw, y0, z1), (hw, y0, z1)]]), out=(0, -1, 0)), "under", cull=False)
    fr = 0.09
    bk = lambda pts: m.add(strip(np.array(pts), out=(0, 0, -1)), mat, uv2=uv, rust=0.5, small=False)
    bk([[(-hw, y0, z1), (-hw + fr, y0, z1)], [(-hw, y1, z1), (-hw + fr, y1, z1)]])
    bk([[(hw - fr, y0, z1), (hw, y0, z1)], [(hw - fr, y1, z1), (hw, y1, z1)]])
    bk([[(-hw, y1 - 0.14, z1), (hw, y1 - 0.14, z1)], [(-hw, y1, z1), (hw, y1, z1)]])
    if near:
        for sg in (1, -1):  # rails along the edges
            m.add(K.box((sg * hw, y1, zc), (0.05, 0.06, z0 - z1 + 0.03), 0.0, bevel=0.01), rail, cast=False)
            m.add(K.box((sg * hw, y0 + 0.02, zc), (0.05, 0.10, z0 - z1 + 0.03), 0.0, bevel=0.01), rail, rust=0.8, cast=False)
            for z in (z0, z1):
                m.add(K.box((sg * (hw - 0.01), yc, z), (0.05, y1 - y0, 0.05), 0.0, bevel=0.01), rail, cast=False)
        m.add(K.box((0, y1, z0), (2 * hw, 0.06, 0.05), 0.0, bevel=0.01), rail, cast=False)
        m.add(K.box((0, y1, z1), (2 * hw, 0.06, 0.05), 0.0, bevel=0.01), rail, cast=False)
        for i in range(ribs):
            z = z0 + (z1 - z0) * (i + 1) / (ribs + 1)
            for sg in (1, -1):
                m.add(K.box((sg * (hw + 0.008), yc, z), (0.02, y1 - y0 - 0.12, 0.045), 0.0, bevel=0.004), mat, uv2=uv, rust=0.5, cast=False)
    xi, yi = hw - fr, y1 - 0.14
    if door == "roll":
        yo = y0 + (yi - y0) * (0.62 if op else 0.0)
        k = 9 if near else 1
        ys = np.linspace(yo, yi, k + 1)
        for a, c in zip(ys[:-1], ys[1:]):
            q = [[(-xi, a + 0.008, z1 + 0.03), (xi, a + 0.008, z1 + 0.03)], [(-xi, c - 0.004, z1 + 0.03), (xi, c - 0.004, z1 + 0.03)]]
            m.add(strip(np.array(q), out=(0, 0, -1)), mat, uv2=uv, rust=0.3, small=False)
        if near:
            m.add(K.box((0, yo + 0.12, z1 + 0.015), (0.18, 0.05, 0.03), 0.0, bevel=0.006), "steel", rust=0.8, cast=False)
    else:
        for sg, g in ((1, "gate"), (-1, "gate_r")):
            q = strip(np.array([[(sg * 0.004, y0 + 0.01, z1), (sg * xi, y0 + 0.01, z1)], [(sg * 0.004, yi, z1), (sg * xi, yi, z1)]]), out=(0, 0, -1))
            m.add(q, mat, g, uv2=uv, rust=0.5, small=False)
            m.add(K.box((sg * (0.004 + xi) / 2, (y0 + yi) / 2, z1 + 0.025), (xi - 0.01, yi - y0 - 0.02, 0.04), 0.0, bevel=0.0), mat, g, uv2=uv, cast=False)
            if near:
                for x in (0.14, 0.62):
                    m.add(K.cyl((sg * x, y0 + 0.05, z1 - 0.025), (sg * x, yi - 0.04, z1 - 0.025), 0.014, 6), "steel", g, rust=0.8, cast=False)
        if op:
            for sg, g in ((1, "gate"), (-1, "gate_r")):
                m.pose[g] = [(V(0, 1, 0), -sg * op, V(sg * xi, 0, z1 + 0.02))]
    if op and m.level:  # inside
        w = hw - 0.05
        z2 = z1 + 0.05
        for sg in (1, -1):
            m.add(strip(np.array([[(sg * w, y0 + 0.05, z0 - 0.05), (sg * w, y0 + 0.05, z2)], [(sg * w, y1 - 0.05, z0 - 0.05), (sg * w, y1 - 0.05, z2)]]), out=(-sg, 0, 0)), "plank", cull=False)
        m.add(strip(np.array([[(-w, y0 + 0.05, z0 - 0.05), (w, y0 + 0.05, z0 - 0.05)], [(-w, y1 - 0.05, z0 - 0.05), (w, y1 - 0.05, z0 - 0.05)]]), out=(0, 0, -1)), "plank", cull=False)
        m.add(strip(np.array([[(-w, y0 + 0.05, z0), (w, y0 + 0.05, z0)], [(-w, y0 + 0.05, z2), (w, y0 + 0.05, z2)]]), out=(0, 1, 0)), "plank", cull=False)
        m.add(strip(np.array([[(-w, y1 - 0.05, z0), (w, y1 - 0.05, z0)], [(-w, y1 - 0.05, z2), (w, y1 - 0.05, z2)]]), out=(0, -1, 0)), "box", cull=False, uv2=(0.1, 0))
        if near:
            g = np.random.default_rng(5)
            for i in range(5):
                k = g.uniform(0.35, 0.6)
                m.add(K.box((g.uniform(-w + 0.4, w - 0.4), y0 + 0.05 + k / 2, g.uniform(z2 + 0.5, z2 + 1.9)), (k, k, k), 0.01, K.rot(V(0, 1, 0), g.uniform(-30, 30))), "plank", uv2=(0.2, 0))
    if letters and m.level:
        u0, u1, v0, v1, uvr = letters
        for sg in (1, -1):
            r = V(0, 0, -sg)
            T.flat_decal(m, (sg * (hw + 0.012), (v0 + v1) / 2, L / 2 - (u0 + u1) / 2), r, (0, 1, 0), u1 - u0, v1 - v0, uvr, "lettering", off=0.004, base=0.0 if mat == "paint" else 0.5)


def cab_van(L, cab_end, **over):
    """Numbers of a van cab cut off behind the doors, on a truck frame."""
    d = dict(VAN, L=L, plan=[(0, 0.905), (0.12, 0.95), (0.7, 0.995), (1.6, 1.005), (L, 1.005)],
             rocker=[(0, 0.44), (0.5, 0.40), (0.95, 0.38), (L, 0.38)],
             roof=[(1.6, 1.930), (1.95, 2.005), (2.3, 2.020), (2.6, 2.00)], tail=[(0.3, L - cab_end), (2.2, L - cab_end)], tail_w=0.0,
             doors=[dict(name="f", f=[(1.34, 0.42), (1.27, 0.56), (1.27, 2.2)], r=[(2.24, 0.42), (2.24, 1.14), (2.28, 2.2)])],
             seams=[[(0.40, 0), (0.40, 0.60), (0, 0.64)]], cabin=(1.10, cab_end - 0.05), floor=0.58, cowl=0.09, frame=0.038, hood_in=0.03, cabin_hw=0.84, bay_hw=0.58, cab_end=cab_end, bottom_r=0.40, pan=0.5)
    d.update(over)
    return d


def cab_rest(b, st, axle_r, end):
    """Cab back, seats, engine, floor, frame, wheels of a truck with a van cab."""
    m, d, h = b.m, b.d, b.h
    b.top()
    b.hatch(Polygon(), None)
    T.mirror_door(b, "f", 1.62, 1.28, (0.18, 0.34), "west", arm=0.12)
    T.handle(b, "f", 2.12, 0.99, "flap", "trim")
    I.cabin(b, [dict(s=2.16, xs=(0.45, -0.45), w=0.52, h=0.66)], 1.12, (1.14, 1.62), wheel=(0.45, None), y_seat=0.84, burned=st.get("burned", False), dash_style="square")
    I.engine_bay(b, 0.24, 0.92)
    w = d["wheel"]
    I.underbody(b, False, 0, s1=d["cab_end"] - 0.05)
    rails(b, 0.6, end, 0.62)
    front_axle(b, d["arches"][0]["s"], w["R"], w["w"], w["rim"], w["track"], st.get("steer", 0.0))
    duals(b, axle_r, w["R"], w["w"], w["rim"], w["track"] - 0.02)
    if m.level:
        m.add(K.cyl((0.80, 0.52, h.L / 2 - 2.75), (0.80, 0.52, h.L / 2 - 3.45), 0.20, 12, bevel=0.02), "steel", rust=0.7)


def boxtruck_05(m, st):
    """Hauler 350 with a sixteen-foot box: GOOD LIFE MOVERS."""
    L = 7.30
    d = cab_van(L, 2.36, arches=[dict(s=0.90, y=0.395, r=0.450, squash=0.97)], wheel=dict(R=0.385, w=0.215, rim=0.215, track=0.86), axle_r=5.40)
    b = start(m, d, st)
    b.side()
    van_front(b)
    cab_rest(b, st, 5.40, L - 0.1)
    cargo_box(b, 2.44, L - 0.06, 1.20, 0.86, 3.12, "box", 0, (3.0, 6.6, 1.65, 2.65, (0.702, 0.634, 0.990, 0.742)))
    z = -L / 2
    if m.level:
        for sg in (1, -1):
            m.add(K.box((sg * 1.05, 0.66, z + 0.10), (0.14, 0.10, 0.03), 0.0, bevel=0.008), "red")
            m.add(K.box((sg * 0.95, 0.32, -L / 2 + 1.28), (0.44, 0.50, 0.012), 0.0, bevel=0.0), "rubber")
        m.add(K.box((0, 0.52, z + 0.06), (2.1, 0.14, 0.08), 0.0, bevel=0.01), "steel", rust=0.8)
    d["boxes"] = [[[0, 0.70, L / 2 - 1.2], [1.98, 1.0, 2.3]], [[0, 1.6, L / 2 - 1.9], [1.75, 0.85, 1.0]], [[0, 1.98, L / 2 - 4.85], [2.42, 2.34, 4.85]]]
    return b


def ambulance_02(m, st):
    """Hauler 350 ambulance: white box, orange band, lamps in every corner."""
    L = 6.40
    d = cab_van(L, 2.36, arches=[dict(s=0.90, y=0.375, r=0.435, squash=0.97)], wheel=dict(R=0.370, w=0.215, rim=0.205, track=0.86), axle_r=4.45, lower=[(0, 0.745), (L, 0.745)])
    b = start(m, d, st)
    b.side()
    van_front(b)
    cab_rest(b, st, 4.45, L - 0.1)
    cargo_box(b, 2.42, L - 0.08, 1.17, 0.56, 2.70, "paint", 0, (2.75, 4.35, 1.62, 2.02, (0.342, 0.634, 0.678, 0.742)), "double", "alloy")
    zb = -L / 2 + 0.08
    if m.level:
        for sg in (1, -1):  # coloured band, side door, lamps, wheel openings
            m.add(K.box((sg * 1.172, 1.18, L / 2 - 4.35), (0.010, 0.20, 3.80), 0.0, bevel=0.0), "paint", uv2=(0, 2), rust=0.1, cast=False)
            m.add(K.box((sg * 1.10, 0.62, L / 2 - 4.45), (0.17, 0.42, 1.02), 0.0, bevel=0.0), "rubber", cast=False)
            for s in (2.62, 6.10):
                m.add(K.box((sg * 1.18, 2.50, L / 2 - s), (0.04, 0.12, 0.24), 0.0, bevel=0.01), "red", small=False)
            m.add(K.box((sg * 0.98, 2.56, L / 2 - 2.40), (0.24, 0.12, 0.05), 0.0, bevel=0.01), "red", small=False)
            m.add(K.box((sg * 0.98, 2.56, zb - 0.015), (0.24, 0.12, 0.05), 0.0, bevel=0.01), "red", small=False)
            m.add(K.box((sg * 1.06, 0.95, zb - 0.015), (0.12, 0.26, 0.04), 0.0, bevel=0.01), "red", small=False)
        if m.level == 2:
            for (u0, u1) in ((3.0, 3.72), (5.15, 5.95)):  # lockers
                for sg in (1, -1):
                    o = K.outline([(u0, 0.62), (u1, 0.62), (u1, 1.06), (u0, 1.06)], 0.02, 2)
                    P = K.plate(o, 0.012, (0, 0, 0), (0, 0, 1), (0, 1, 0), 0.003)
                    Q = np.column_stack([sg * (1.170 + P[0][:, 2]), P[0][:, 1], L / 2 - np.abs(P[0][:, 0])])
                    m.add(K.fix((Q, P[1], P[2])), "paint", uv2=(0, 0), rust=0.5)
                    m.add(K.box((sg * 1.186, 0.86, L / 2 - u0 - 0.10), (0.012, 0.09, 0.07), 0.0, bevel=0.003), "chrome")
        m.add(K.box((0, 2.12, L / 2 - 2.0), (1.40, 0.13, 0.28), 0.03), "red", small=False)
        m.add(K.box((0, 0.45, zb - 0.14), (2.0, 0.06, 0.28), 0.0, bevel=0.01), "steel", rust=0.8)
        for sg in (1, -1):
            T.flat_decal(m, (sg * 0.55, 1.95, zb - 0.006), (-1, 0, 0), (0, 1, 0), 0.62, 0.22, (0.40, 0.758, 0.676, 0.868), "lettering", "gate" if sg > 0 else "gate_r", off=0.002)
    d["boxes"] = [[[0, 0.70, L / 2 - 1.2], [1.98, 1.0, 2.3]], [[0, 1.6, L / 2 - 1.9], [1.75, 0.85, 1.0]], [[0, 1.62, L / 2 - 4.35], [2.36, 2.18, 3.9]]]
    return b


def schoolbus_92(m, st):
    """Bus 14, Kearney Schools: hood in front, twelve windows a side."""
    L = 10.60
    y_sill = 1.66
    hood_end, wall = 1.52, 1.66
    d = dict(L=L, rail=2.72, tumble=0.075, crown=0.120, crown_p=2.2, roof_hw=1.05, hood_p=2.6, segs=4, step=0.34,
             plan=[(0, 0.86), (0.12, 0.90), (0.8, 0.98), (hood_end, 1.03), (hood_end + 0.02, 1.035), (wall - 0.02, 1.205), (wall, 1.215), (9.9, 1.215), (L, 1.18)],
             rocker=[(0, 0.58), (0.4, 0.52), (1.5, 0.50), (9.0, 0.50), (L, 0.56)],
             belt=[(0, 1.12), (0.2, 1.18), (hood_end, 1.36), (wall, y_sill - 0.01), (wall + 0.1, y_sill), (L, y_sill)],
             prof=[(0, [(0, 0.05), (0.15, 0.015), (0.6, 0.0), (0.85, 0.02), (1, 0.06)]), (hood_end, [(0, 0.05), (0.15, 0.015), (0.6, 0.0), (0.85, 0.02), (1, 0.06)]), (wall, [(0, 0.012), (0.05, 0.0), (1, 0.0)])],
             hood=[(0, 1.13), (0.15, 1.21), (0.6, 1.34), (1.6, 1.50)], ledge=[(0, 0.02), (hood_end, 0.02), (wall, 0.0), (L, 0.0)],
             nose=[(0.45, 0.06), (0.7, 0.02), (1.0, 0.02), (1.16, 0.08)], nose_w=[(0, 0), (0.6, 0.02), (0.85, 0.09), (0.98, 0.2)],
             wind=(1.60, 1.50, 1.84, 2.52, 0.030, 0.0), roof=[(1.7, 2.62), (1.9, 2.80), (2.2, 2.92), (2.8, 2.96), (9.8, 2.96), (10.3, 2.90), (L, 2.74)],
             tail=[(0.5, 0.05), (0.9, 0.0), (1.7, 0.0), (2.5, 0.06), (2.8, 0.16)], tail_w=[(0, 0), (0.8, 0.02), (1.05, 0.07), (1.25, 0.2)],
             bottom_f=0.58, bottom_r=0.56, r_corner=0.08, r_shoulder=0.06, r_nose=0.05, r_rail=0.12, r_pillar=0.05,
             arches=[dict(s=0.98, y=0.49, r=0.56, squash=0.97), dict(s=7.45, y=0.49, r=0.56, squash=0.80)],
             wheel=dict(R=0.480, w=0.255, rim=0.275, track=0.90), axle_r=7.45,
             side_glass={"w%02d" % i: [(1.98 + i * 0.695, y_sill), (1.98 + i * 0.695, 2.44), (2.615 + i * 0.695, 2.44), (2.615 + i * 0.695, y_sill)] for i in range(12)},
             rows=[0.12, 0.35, 0.62, 0.88], seams=[[(hood_end, 0), (hood_end, 3)], [(wall + 0.01, 0), (wall + 0.01, 1.7)], [(4.6, 0), (4.6, 1.66)], [(6.6, 0), (6.6, 1.66)], [(8.6, 0), (8.6, 1.66)]],
             rail_w=0.05, cabin=(1.70, 10.35), floor=0.92, cowl=0.08, hood_in=0.03, cabin_hw=1.12, bay_hw=0.60, gate_hinge_y=2.4, gate_leaves=[("gate", 0.37, 1)], shelf_y=1.6, wind_frame=0.05, well=0.36)
    b = start(m, d, st)
    h = b.h
    b.side()
    lamp = rect(0.60, 0.78, 0.86, 1.00, 0.012)
    gr = poly((-0.50, 0.72), (0.50, 0.72), (0.50, 1.06), (-0.50, 1.06), r=0.03)
    b.nose(holes=two(lamp) + [gr])
    T.lens(b, h.nose, lamp, "lamp", -0.012, both=True, bezel="trim", bw=0.012, bout=0.004)
    T.grille(b, h.nose, gr, "bars", 7, "trim", 0.06, frame="trim")
    b.front_top(cowl_mat="paint")
    b.top()
    gate = poly((-0.36, 0.72), (0.36, 0.72), (0.36, 2.42), (-0.36, 2.42), r=0.03)
    w1, w2 = rect(-0.28, 0.28, 1.72, 2.32, 0.05), poly((0.46, 1.76), (0.96, 1.76), (0.92, 2.32), (0.46, 2.32), r=0.05)
    w3 = rect(-0.28, 0.28, 1.05, 1.45, 0.05)
    b.hatch(gate, [w1, w2, scale_x(w2), w3], group="gate")
    T.bumper(b, 0.660, T.slab(0.24, 0.045, 0.02), 0.06, 0.22, False, "trim")
    T.bumper(b, 0.640, T.slab(0.22, 0.045, 0.02), 0.03, 0.20, True, "trim")
    for y, w in ((0.78, 0.07), (1.12, 0.07), (1.58, 0.05)):  # black rub rails
        T.moulding(b, [(0, y), (L, y)], 1.70, 10.40, w, 0.018, "trim", [6.80, 8.10] if y < 1.0 else (), lod=1)
    T.side_decal(b, 3.5, 6.7, 1.20, 1.50, (0.506, 0.52, 0.996, 0.605))
    for k, (face, y, cond) in enumerate(((h.wind, 2.60, True), (h.tail, 2.58, False))):
        z = L / 2 - (1.74 if cond else L - 0.03)
        f = 1 if cond else -1
        if m.level:
            m.add(K.box((0, 2.68, z + f * 0.01), (1.30, 0.22, 0.04), 0.0, bevel=0.01), "paint", uv2=(0, 0))
            T.flat_decal(m, (0, 2.68, z + f * 0.036), (f, 0, 0), (0, 1, 0), 1.22, 0.19, (0.004, 0.505, 0.496, 0.62), "lettering")
            for sg in (1, -1):
                for x, mt in ((0.74, "amber"), (0.93, "red")):
                    m.add(K.cyl((sg * x, 2.66, z - f * 0.05), (sg * x, 2.66, z + f * 0.05), 0.085, 12, bevel=0.015), mt, small=False)
    for x, mt in ((0.94, "red"), (0.94, "amber")):
        T.round_lamp(b, h.tail, x, 1.02 if mt == "red" else 1.28, 0.085, mt, "trim", out=0.02)
    if m.level:  # folding door on the right, stop arm, mirrors, crossing arm
        x = -1.222
        m.add(K.box((x, 1.42, L / 2 - 2.24), (0.012, 1.72, 0.62), 0.0, bevel=0.004), "trim")
        m.add(K.box((x - 0.012, 1.95, L / 2 - 2.24), (0.012, 0.62, 0.50), 0.0, bevel=0.0), "dark_glass", small=False)
        m.add(K.box((x - 0.012, 1.10, L / 2 - 2.24), (0.012, 0.62, 0.50), 0.0, bevel=0.0), "dark_glass", small=False)
        a = np.radians(np.arange(8) * 45 + 22.5)
        o = np.stack([np.cos(a), np.sin(a)], 1) * 0.23
        P = K.plate(o, 0.012, (1.235, 1.40, L / 2 - 2.62), (1, 0, 0), (0, 1, 0), 0.0)
        m.add(P, "red")
        for sg in (1, -1):
            m.add(K.tube(np.array([(sg * 1.02, 1.62, L / 2 - 1.55), (sg * 1.18, 2.0, L / 2 - 0.95), (sg * 1.10, 2.35, L / 2 - 1.65)]), 0.013, 5), "trim")
            m.add(K.box((sg * 1.20, 2.02, L / 2 - 0.93), (0.20, 0.34, 0.05), 0.03), "trim")
            m.add(I.pad((sg * 1.02, 1.52, L / 2 - 0.42), (0.24, 0.24, 0.12), 2.2, 2), "chrome")
            m.add(K.tube(np.array([(sg * 0.92, 1.25, L / 2 - 0.55), (sg * 1.02, 1.52, L / 2 - 0.46)]), 0.010, 5), "trim")
    T.wipers(b, (0.15, -0.65), 0.50, 6)
    T.plate(b, 0.90, True, x=-0.62, out=0.012)
    if m.level == 2:
        rows = [] if st.get("burned") else [dict(s=3.05 + i * 0.86, xs=(0.62, -0.62), w=0.92, h=0.62, head=False) for i in range(8)]
        I.cabin(b, [dict(s=2.35, xs=(0.62,), w=0.50, h=0.62, head=False)] + rows, 1.56, (1.78, 2.05), wheel=(0.62, None), y_seat=1.30, burned=st.get("burned", False), steer_big=True, tunnel=False)
    I.engine_bay(b, 0.30, 1.36)
    I.underbody(b, False, 0)
    rails(b, 0.5, L - 0.3, 0.60)
    w = d["wheel"]
    front_axle(b, 0.98, w["R"], w["w"], w["rim"], w["track"], st.get("steer", 0.0))
    duals(b, 7.45, w["R"], w["w"], w["rim"], 1.03)
    d["boxes"] = [[[0, 0.86, L / 2 - 0.85], [2.0, 1.02, 1.6]], [[0, 1.68, L / 2 - 6.13], [2.42, 2.52, 8.85]]]
    return b


def fender_pair(b, s, r, a0, a1, w, x, side=0.35, mat="paint", y=None, lod=0, R=None):
    m = b.m
    c = V(x, y if y is not None else R, b.h.L / 2 - s)
    f = K.fender(V(0, 0, 0), r, a0, a1, w, side, 0.006, n=18, m=9)
    P = f[0] * [1, 1, 1] + c
    m.add((P, f[1], f[2]), mat, "body", lod, uv2=(0, 0), rust=0.6, both=True)


def grain_58(m, st):
    """Hayes C-60 '58 with a grain box: round cab, separate fenders."""
    L = 6.90
    cab_end = 2.62
    d = dict(L=L, rail=1.92, tumble=0.170, crown=0.060, crown_p=2.2, roof_hw=0.64, hood_p=2.0, segs=5, cab_end=cab_end, axle_r=5.15,
             plan=[(0, 0.44), (0.3, 0.50), (1.1, 0.62), (1.30, 0.70), (1.46, 0.90), (1.7, 0.925), (cab_end, 0.90), (L, 0.90)],
             rocker=[(0, 0.80), (1.1, 0.78), (1.35, 0.60), (L, 0.60)], belt=[(0, 1.22), (0.3, 1.28), (1.3, 1.36), (1.6, 1.38), (L, 1.38)],
             prof=[(0, [(0, 0.03), (0.5, 0.0), (1, 0.05)]), (1.5, [(0, 0.06), (0.15, 0.015), (0.5, 0.0), (0.8, 0.012), (1, 0.05)])],
             hood=[(0, 1.27), (0.12, 1.36), (0.5, 1.45), (1.4, 1.53)], ledge=0.012,
             nose=[(0.6, 0.02), (0.9, 0.0), (1.2, 0.04), (1.3, 0.10)], nose_w=[(0, 0), (0.3, 0.02), (0.5, 0.10)],
             wind=(1.40, 1.500, 1.72, 1.965, 0.120, 0.016), roof=[(1.6, 1.95), (1.85, 2.04), (2.15, 2.07), (2.5, 2.02), (2.7, 1.95)], tail=[(0.5, L - cab_end), (2.2, L - cab_end + 0.12)], tail_w=[(0, 0), (0.6, 0.02), (0.95, 0.16)],
             bottom_f=0.80, bottom_r=0.62, r_corner=0.09, r_shoulder=0.075, r_nose=0.06, r_rail=0.06, r_pillar=0.045,
             arches=[dict(s=0.86, y=0.46, r=0.30)], wheel=dict(R=0.455, w=0.215, rim=0.265, track=0.86),
             doors=[dict(name="f", f=[(1.50, 0.64), (1.47, 0.8), (1.47, 2.2)], r=[(2.36, 0.64), (2.36, 1.38), (2.38, 2.2)])],
             cabin=(1.42, cab_end - 0.06), floor=0.74, cowl=0.10, frame=0.038, hood_in=0.02, cabin_hw=0.74, bay_hw=0.36, shelf_y=1.35, back_frame=0.1)
    d["arches"] = [dict(s=0.86, y=0.0, r=0.05)]
    b = start(m, d, st)
    h = b.h
    b.side()
    gr = rect(-0.33, 0.33, 0.86, 1.18, 0.06)
    b.nose(holes=[gr], lip=False)
    T.grille(b, h.nose, gr, "bars", 5, "chrome", 0.05, frame="chrome", t=0.026)
    b.front_top()
    b.top()
    bw = rect(-0.42, 0.42, 1.52, 1.82, 0.05)
    b.hatch(Polygon(), bw)
    w = d["wheel"]
    fender_pair(b, 0.86, 0.60, -96, 88, 0.52, 0.80, 0.42, R=0.44)
    if m.level:
        for sg in (1, -1):  # inner fender to the hood, running board, lamp pods, lens
            m.add(K.box((sg * 0.60, 0.78, L / 2 - 0.86), (0.10, 0.30, 0.95), 0.0, bevel=0.0), "under", cull=False)
            m.add(K.box((sg * 0.86, 0.545, L / 2 - 1.98), (0.36, 0.045, 1.12), 0.0, bevel=0.01), "paint", uv2=(0, 0), rust=0.9)
            c = V(sg * 0.76, 1.035, L / 2 - 0.42)
            m.add(K.lathe([(-0.20, 0.0), (-0.15, 0.065), (-0.02, 0.115), (0.05, 0.120), (0.055, 0.100)], c, V(0, 0, 1), 18), "paint", uv2=(0, 0), rust=0.5)
            q = K.lathe([(0.050, 0.100), (0.062, 0.06), (0.066, 0)], c, V(0, 0, 1), 18)
            m.add((q[0], q[1], (q[0][:, :2] - c[:2]) / 0.10, None), "lamp", uv2=(sg * 0.2 + 0.4, 1.0), small=False)
            m.add(K.cyl(c - V(0, 0.24, 0.02), c - V(0, 0.08, 0.02), 0.035, 8), "paint", uv2=(0, 0))
    p = np.array([(x, 0.66, L / 2 + 0.10 - 0.16 * abs(x) ** 3) for x in np.linspace(-1.02, 1.02, 11)])
    m.add(sweep(p, T.blade(0.18, 0.035) if m.level == 2 else T.slab(0.18, 0.03, 0.0)), "paint", uv2=(0, 0), rust=0.8, small=False)
    T.mirror_door(b, "f", 1.76, 1.55, (0.16, 0.24), "west", arm=0.12)
    T.handle(b, "f", 2.24, 1.27)
    T.wipers(b, (0.12, -0.42), 0.36, 10, "chrome")
    I.cabin(b, [dict(s=2.38, w=1.34, bench=True, h=0.48)], 1.36, (1.46, 1.74), y_seat=0.98, burned=st.get("burned", False), tunnel=False, steer_big=True)
    I.engine_bay(b, 0.20, 1.20)
    rails(b, 0.05, L - 0.1, 0.78)
    front_axle(b, 0.86, w["R"], w["w"], w["rim"], w["track"], st.get("steer", 0.0))
    duals(b, 5.15, w["R"], w["w"], w["rim"], 0.90)
    # grain box
    s0, s1, y0, y1, hw = 2.80, L, 1.08, 2.28, 1.16
    z0, z1 = L / 2 - s0, L / 2 - s1
    zc = (z0 + z1) / 2
    rust = lambda P: np.clip(1.0 - (P[:, 1] - y0) / 0.4, 0.1, 1.0)
    m.add(K.box((0, y0 - 0.06, zc), (2 * hw, 0.10, z0 - z1), 0.0, bevel=0.0), "under", cull=False, small=False)
    for sg in (1, -1):
        for x, o in ((hw, sg), (hw - 0.04, -sg)):
            n = 5 if m.level == 2 else 2
            G = np.array([[(sg * x, y, z) for z in np.linspace(z0, z1, n * 2)] for y in np.linspace(y0, y1, n)])
            m.add(strip(G, out=(o, 0, 0)), "paint", uv2=(0, 2), rust=rust)
        m.add(strip(np.array([[(sg * hw, y1, z0), (sg * hw, y1, z1)], [(sg * (hw - 0.04), y1, z0), (sg * (hw - 0.04), y1, z1)]]), out=(0, 1, 0)), "paint", uv2=(0, 2), rust=0.9)
        if m.level == 2:
            for z in np.linspace(z0 - 0.04, z1 + 0.04, 8):
                m.add(K.box((sg * (hw + 0.025), (y0 + y1) / 2, z), (0.05, y1 - y0, 0.07), 0.0, bevel=0.008), "paint", uv2=(0, 2), rust=0.7, cast=False)
            m.add(K.box((sg * (hw + 0.02), y1, zc), (0.06, 0.05, z0 - z1), 0.0, bevel=0.008), "paint", uv2=(0, 2), rust=0.8)
    for z, o, g in ((z0, 1, "body"), (z1, -1, "tailgate")):
        m.add(K.box((0, (y0 + y1) / 2, z - o * 0.02), (2 * hw - 0.02, y1 - y0, 0.04), 0.0, bevel=0.0), "paint", g, uv2=(0, 2), rust=0.6, small=False)
        if m.level == 2:
            for x in (-0.6, 0, 0.6):
                m.add(K.box((x, (y0 + y1) / 2, z + o * 0.02), (0.07, y1 - y0, 0.05), 0.0, bevel=0.008), "paint", g, uv2=(0, 2), rust=0.7)
    fl = np.array([[(-hw, y0 + 0.02, z0), (hw, y0 + 0.02, z0)], [(-hw, y0 + 0.02, z1), (hw, y0 + 0.02, z1)]])
    m.add(strip(fl, out=(0, 1, 0)), "plank", cull=False)
    if m.level:
        m.add(I.pad((0.1, y0 + 0.06, zc + 0.6), (1.9, 0.75, 2.4), 2.2, 4), "leaves", uv2=(0.2, 0))  # the last load, sprouted and rotten
        T.flat_decal(m, (hw + 0.004, 1.72, zc), (0, 0, -1), (0, 1, 0), 2.6, 0.60, (0.702, 0.760, 0.988, 0.868), "lettering", off=0.056, base=1.0)
        T.flat_decal(m, (-hw - 0.004, 1.72, zc), (0, 0, 1), (0, 1, 0), 2.6, 0.60, (0.702, 0.760, 0.988, 0.868), "lettering", off=0.056, base=1.0)
        for sg in (1, -1):
            m.add(K.box((sg * 0.85, 0.98, z1 - 0.01), (0.12, 0.08, 0.03), 0.0, bevel=0.008), "red")
            m.add(K.box((sg * 0.90, 0.42, L / 2 - 5.80), (0.46, 0.55, 0.012), 0.0, bevel=0.0), "rubber")
    d["boxes"] = [[[0, 0.98, L / 2 - 1.35], [1.75, 0.9, 2.5]], [[0, 1.72, L / 2 - 2.1], [1.5, 0.62, 0.95]], [[0, 1.64, zc], [2.4, 1.3, z0 - z1]]]
    return b


def semi_88(m, st):
    """Prairie Star 120 '88 road tractor: long hood, sleeper, two stacks."""
    L = 7.40
    cab_end = 4.55
    d = dict(L=L, rail=2.62, tumble=0.070, crown=0.060, crown_p=2.8, roof_hw=0.95, hood_p=3.4, segs=3, cab_end=cab_end, axle_r=5.75, step=0.26,
             plan=[(0, 0.56), (0.4, 0.60), (2.0, 0.76), (2.02, 0.765), (2.12, 1.06), (2.14, 1.07), (cab_end, 1.07), (L, 1.07)],
             rocker=[(0, 1.02), (1.9, 1.00), (2.1, 0.86), (L, 0.86)], belt=[(0, 1.70), (0.2, 1.74), (2.0, 1.86), (2.14, 1.90), (L, 1.90)],
             prof=[(0, [(0, 0.0), (1, 0.02)]), (2.12, [(0, 0.03), (0.06, 0.0), (1, 0.0)])],
             hood=[(0, 1.75), (0.1, 1.80), (2.1, 1.98)], ledge=0.02,
             nose=[(0.8, 0.05), (1.2, 0.02), (1.72, 0.05)], nose_w=[(0, 0), (0.5, 0.012), (0.65, 0.06)],
             wind=(2.08, 1.970, 2.36, 2.62, 0.030, 0.0), roof=[(2.2, 2.62), (2.45, 2.72), (2.9, 2.76), (4.2, 2.78), (cab_end, 2.74)], tail=[(0.8, L - cab_end), (2.9, L - cab_end)], tail_w=0.0,
             bottom_f=1.02, bottom_r=0.88, r_corner=0.035, r_shoulder=0.05, r_nose=0.05, r_rail=0.06, r_pillar=0.035,
             arches=[dict(s=1.10, y=0.0, r=0.05)], wheel=dict(R=0.520, w=0.275, rim=0.290, track=1.02),
             doors=[dict(name="f", f=[(2.24, 0.92), (2.21, 1.05), (2.21, 3)], r=[(3.10, 0.92), (3.10, 3)])],
             side_glass=dict(z=[(3.75, 1.98), (3.75, 2.32), (4.15, 2.32), (4.15, 1.98)]), seams=[[(2.03, 0), (2.03, 1.86)], [(3.20, 0), (3.20, 3)]],
             cabin=(2.16, cab_end - 0.08), floor=1.05, cowl=0.10, frame=0.05, hood_in=0.02, cabin_hw=0.96, bay_hw=0.48, shelf_y=1.9, lower=[(0, 1.22), (L, 1.22)])
    b = start(m, d, st)
    h = b.h
    b.side()
    gr = rect(-0.44, 0.44, 1.10, 1.66, 0.03)
    b.nose(holes=[gr])
    T.grille(b, h.nose, gr, "vert", 5, "chrome", 0.05, vn=17, frame="chrome")
    b.front_top()
    b.top()
    b.hatch(Polygon(), rect(-0.36, 0.36, 2.05, 2.40, 0.05))
    fender_pair(b, 1.10, 0.665, -98, 64, 0.56, 0.93, 0.30, R=0.50)
    w = d["wheel"]
    zf = L / 2
    if m.level:
        for sg in (1, -1):
            m.add(K.box((sg * 0.66, 0.86, zf - 1.10), (0.06, 0.34, 1.2), 0.0, bevel=0.0), "under", cull=False)
            # square lamps on a bar, tank with steps, stack, air cleaner, mirror, horn
            m.add(K.box((sg * 0.80, 1.12, zf - 0.16), (0.38, 0.17, 0.14), 0.0, bevel=0.012), "chrome")
            for x in (0.71, 0.89):
                q = rect(x * 1.0 - 0.075, x + 0.075, 1.055, 1.185, 0.01)
                T.flat_decal(m, (sg * x, 1.12, zf - 0.088), (1, 0, 0), (0, 1, 0), 0.15, 0.115, (0, 0, 1, 1), "lamp", off=0.004)
                it = m.items[-1]
                it[3] = (it[6] - 0.5) * [2, -2]
                it[6] = np.tile([0.3 + x + sg * 0.1, 1.2], (4, 1))
            m.add(K.cyl((sg * 0.98, 0.66, zf - 2.42), (sg * 0.98, 0.66, zf - 3.75), 0.29, 18, bevel=0.03), "alloy", small=False)
            if m.level == 2:
                for s in (2.62, 3.05, 3.55):
                    m.add(K.lathe([(-0.025, 0.292), (-0.025, 0.300), (0.025, 0.300), (0.025, 0.292)], (sg * 0.98, 0.66, zf - s), V(0, 0, 1), 18), "steel", rust=0.7)
                m.add(K.box((sg * 1.22, 0.62, zf - 2.85), (0.16, 0.03, 0.42), 0.0, bevel=0.0), "alloy")
                m.add(K.box((sg * 1.22, 0.90, zf - 2.85), (0.16, 0.03, 0.42), 0.0, bevel=0.0), "alloy")
            m.add(K.cyl((sg * 0.94, 1.00, zf - 4.68), (sg * 0.94, 2.55, zf - 4.68), 0.095, 12), "steel", rust=0.8, small=False)
            m.add(K.tube(K.curve([(sg * 0.94, 2.55, zf - 4.68), (sg * 0.94, 3.10, zf - 4.68), (sg * 0.95, 3.28, zf - 4.74), (sg * 0.98, 3.40, zf - 4.86)], 7), 0.062, 9, caps=False), "chrome")
            m.add(K.cyl((sg * 0.92, 1.42, zf - 1.88), (sg * 0.92, 2.02, zf - 1.88), 0.155, 14, bevel=0.03), "chrome")
        # sun visor, roof lamps, horns
        m.add(sweep(np.array([(x, 2.60, zf - 2.12 - 0.06 * x * x) for x in np.linspace(-0.96, 0.96, 7)]), np.array([(0.0, 0.05), (0.16, -0.10), (0.165, -0.09), (0.01, 0.065)])), "paint", uv2=(0, 0), rust=0.4)
        for x in (-0.8, -0.4, 0, 0.4, 0.8):
            m.add(I.pad((x, 2.775, zf - 2.55), (0.11, 0.06, 0.10), 2.4, 2), "amber")
    p = np.array([(x, 0.72, L / 2 + 0.06 - 0.14 * abs(x / 1.1) ** 4) for x in np.linspace(-1.16, 1.16, 13)])
    m.add(sweep(p, T.slab(0.34, 0.05, 0.03)), "chrome", small=False)
    T.mirror_door(b, "f", 2.55, 2.10, (0.17, 0.42), "west", arm=0.16)
    T.handle(b, "f", 3.00, 1.45, "flap")
    T.wipers(b, (0.15, -0.65), 0.42, 5)
    I.cabin(b, [dict(s=3.10, xs=(0.52, -0.52), w=0.54, h=0.70)], 1.86, (2.20, 2.55), wheel=(0.52, None), y_seat=1.42, burned=st.get("burned", False), steer_big=True, dash_style="square")
    I.engine_bay(b, 0.30, 1.85)
    if m.level == 2 and not st.get("burned"):
        m.add(I.pad((0, 1.55, L / 2 - 4.05), (1.85, 0.22, 0.75), 5, 3), "seat")
    rails(b, 0.1, L - 0.05, 0.86, 0.43, 0.24)
    front_axle(b, 1.10, w["R"], w["w"], w["rim"], w["track"], st.get("steer", 0.0))
    for s in (5.35, 6.65):
        duals(b, s, w["R"], w["w"], w["rim"], 1.05)
    if m.level:  # fifth wheel, deck plate, air tanks, mud flaps
        o = K.outline([(-0.46, -0.45), (-0.08, -0.45), (0, -0.05), (0.08, -0.45), (0.46, -0.45), (0.46, 0.30, 0.2), (-0.46, 0.30, 0.2)], 0.0, 3)
        m.add(K.plate(o, 0.07, (0, 1.12, L / 2 - 5.95), (0, 1, 0), (0, 0, 1), 0.01), "under", rust=0.6)
        m.add(K.box((0, 1.05, L / 2 - 5.95), (0.6, 0.12, 0.5), 0.0, bevel=0.01), "under")
        m.add(K.box((0, 1.00, L / 2 - 4.95), (0.9, 0.03, 0.6), 0.0, bevel=0.0), "alloy")
        for sg in (1, -1):
            m.add(K.box((sg * 0.92, 0.55, L / 2 - 7.33), (0.60, 0.70, 0.012), 0.0, bevel=0.0), "rubber")
            m.add(K.box((sg * 0.60, 0.86, -L / 2 + 0.03), (0.14, 0.09, 0.03), 0.0, bevel=0.008), "red")
    d["boxes"] = [[[0, 1.10, L / 2 - 1.1], [2.1, 1.5, 2.1]], [[0, 1.72, L / 2 - 3.35], [2.14, 2.1, 2.4]], [[0, 0.62, L / 2 - 5.95], [2.4, 0.95, 2.8]]]
    return b


def trailer_90(m, st):
    """Box trailer, twelve metres, on its landing legs."""
    L = 12.20
    from types import SimpleNamespace as NS
    b = NS(m=m, d=dict(L=L, plan=[(0, 1.28), (L, 1.28)], arches=[dict(s=9.9, r=0.5), dict(s=11.1, r=0.5)], wheel=dict(R=0.52, rim=0.29, track=1.04)), h=NS(L=L), st=st)
    cargo_box(b, 0.02, L - 0.02, 1.28, 1.18, 3.95, "box", 19, None, "double", "alloy")
    rails(b, 8.8, L - 0.2, 1.02, 0.45, 0.20)
    for s in (9.75, 11.05):
        duals(b, s, 0.52, 0.275, 0.29, 1.05)
    if m.level:
        for sg in (1, -1):
            m.add(K.box((sg * 0.80, 0.62, L / 2 - 2.4), (0.13, 1.10, 0.13), 0.0, bevel=0.01), "steel", rust=0.9)
            m.add(K.box((sg * 0.80, 0.03, L / 2 - 2.4), (0.30, 0.04, 0.30), 0.0, bevel=0.01), "steel", rust=0.9)
            m.add(K.box((sg * 1.0, 0.62, -L / 2 + 0.25), (0.60, 0.75, 0.012), 0.0, bevel=0.0), "rubber")
            for s in (0.3, 6.0, 11.9):
                m.add(K.box((sg * 1.30, 1.20, L / 2 - s), (0.02, 0.05, 0.12), 0.0, bevel=0.005), "amber")
            m.add(K.box((sg * 0.95, 1.10, -L / 2 + 0.01), (0.34, 0.12, 0.03), 0.0, bevel=0.008), "red")
        m.add(K.box((0, 0.85, L / 2 - 2.4), (1.5, 0.05, 0.05), 0.0, bevel=0.0), "steel", rust=0.9)
        m.add(K.box((0, 0.60, -L / 2 + 0.05), (2.0, 0.10, 0.10), 0.0, bevel=0.01), "steel", rust=0.9)
        for sg in (1, -1):
            m.add(K.box((sg * 0.6, 0.85, -L / 2 + 0.05), (0.08, 0.5, 0.08), 0.0, bevel=0.0), "steel", rust=0.9)
    b.d["boxes"] = [[[0, 2.58, 0], [2.56, 2.80, L - 0.04]], [[0, 0.6, L / 2 - 10.4], [2.5, 1.16, 2.5]], [[0, 0.6, L / 2 - 2.4], [1.75, 1.16, 0.3]]]
    return b


def tractor_72(m, st):
    """Harvest King 806 '72 row-crop tractor."""
    L = 3.90
    from types import SimpleNamespace as NS
    b = NS(m=m, d=dict(L=L, plan=[(0, 0.9), (L, 0.9)], arches=[dict(s=0.55, r=0.4), dict(s=2.95, r=0.8)], wheel=dict(R=0.40, rim=0.22, track=0.55)), h=NS(L=L), st=st)
    z = lambda s: L / 2 - s
    add = m.add
    # hood, grille, tank, engine, gearbox
    n = 2 if m.level == 2 else 0
    q = K.outline([(-0.24, 0.0), (0.24, 0.0), (0.25, 0.42, 0.07), (-0.25, 0.42, 0.07)], 0.0, 4)
    add(K.plate(q, 1.62, (0, 1.02, z(1.92)), (0, 0, 1), (0, 1, 0), 0.02), "paint", "hood", uv2=(1, 0), rust=0.35, small=False)
    add(K.box((0, 1.20, z(0.275)), (0.40, 0.44, 0.05), 0.0, bevel=0.01), "grille", uv2=(1.0, 0), small=False)
    for sg in (1, -1):
        q = K.lathe([(0.0, 0.075), (0.012, 0.05), (0.016, 0)], (sg * 0.15, 1.34, z(0.26)), V(0, 0, 1), 14)
        add((q[0], q[1], (q[0][:, :2] - [sg * 0.15, 1.34]) / 0.075, None), "lamp", uv2=(0.2 + sg * 0.1, 1.0))
        add(K.box((sg * 0.252, 1.30, z(1.10)), (0.006, 0.10, 1.4), 0.0, bevel=0.0), "box", uv2=(0.1, 0))
    add(K.box((0, 0.80, z(1.15)), (0.36, 0.44, 0.95), 0.0, bevel=0.03), "farm", uv2=(0, 0), rust=0.8, small=False)
    add(K.box((0, 0.72, z(2.35)), (0.44, 0.50, 1.6), 0.0, bevel=0.05), "farm", uv2=(0, 0), rust=0.7, small=False)
    add(K.box((0, 0.66, z(0.45)), (0.22, 0.30, 0.55), 0.0, bevel=0.02), "farm", uv2=(0, 0), rust=0.7)
    if m.level == 2:
        for i in range(6):
            add(K.cyl((0.18, 0.92, z(0.80 + i * 0.13)), (0.26, 0.92, z(0.80 + i * 0.13)), 0.035, 8), "steel", rust=0.9)
        add(K.cyl((-0.27, 0.80, z(1.0)), (-0.27, 1.02, z(1.0)), 0.06, 10), "farm", uv2=(0, 0))
        add(K.cyl((0, 0.98, z(0.60)), (0, 0.98, z(0.64)), 0.18, 12), "trim")
    add(K.tube(np.array([(0.10, 1.40, z(0.95)), (0.10, 1.95, z(0.95))]), 0.055, 10), "steel", rust=1.0, small=False)
    add(K.tube(K.curve([(0.10, 1.95, z(0.95)), (0.10, 2.20, z(0.95)), (0.10, 2.28, z(1.0))], 5), 0.032, 8, caps=False), "steel", rust=1.0)
    add(K.cyl((-0.10, 1.40, z(0.80)), (-0.10, 1.70, z(0.80)), 0.07, 10), "farm", uv2=(0, 0))
    # platform, fenders, seat, wheel, levers
    add(K.box((0, 0.98, z(2.35)), (0.90, 0.03, 0.75), 0.0, bevel=0.0), "under", rust=0.9, cull=False)
    for sg in (1, -1):
        f = K.fender(V(sg * 0.72, 0.80, z(2.95)), 0.93, -52, 62, 0.44, 0.25, 0.008, n=14, m=7)
        add(f, "paint", uv2=(2, 0), rust=0.6)
        add(K.box((sg * 0.52, 1.28, z(2.80)), (0.02, 0.72, 0.95), 0.0, bevel=0.0), "paint", uv2=(2, 0), rust=0.7)
    if not st.get("burned"):
        add(I.pad((0, 1.28, z(2.80)), (0.50, 0.11, 0.44), 4, 3), "seat")
        add(I.pad((0, 1.50, z(3.04)), (0.50, 0.38, 0.10), 4, 3, K.rot(V(1, 0, 0), -10)), "seat")
    add(K.cyl((0, 0.95, z(2.85)), (0, 1.24, z(2.85)), 0.05, 8), "steel", rust=0.9)
    I.steering(m, 0.0, 1.62, 2.28, L, 0.20, 40, 3)
    add(K.box((0, 1.46, z(2.02)), (0.44, 0.24, 0.10), 0.0, bevel=0.02), "trim")
    if m.level == 2:
        for x in (0.26, 0.33, -0.28):
            add(K.tube(np.array([(x, 1.0, z(2.55)), (x * 1.05, 1.34, z(2.45))]), 0.008, 5), "steel")
            add(I.pad((x * 1.05, 1.35, z(2.45)), (0.04, 0.05, 0.04), 2.2, 1), "rubber")
        for sg in (1, -1):  # hitch arms
            add(K.box((sg * 0.28, 0.55, z(3.62)), (0.04, 0.07, 0.75), 0.0, bevel=0.0), "steel", rust=1.0)
        add(K.box((0, 0.50, z(3.55)), (0.10, 0.04, 0.70), 0.0, bevel=0.0), "steel", rust=1.0)
    # wheels
    for sg, n in ((1, "l"), (-1, "r")):
        T.wheel(m, "wheel_f" + n, V(sg * 0.56, 0.40, z(0.55)), 0.40, 0.21, 0.21, "truck", sg, "truck", dish=0.2)
        T.wheel(m, "wheel_r" + n, V(sg * 0.80, 0.80, z(2.95)), 0.80, 0.44, 0.48, "truck", sg, "truck", dish=0.5, segs=30)
        if m.level == 2:  # lugs of the big tyres
            for i in range(20):
                a = 2 * np.pi * i / 20
                for h0 in (1, -1):
                    d1, d2 = a, a + 0.13
                    c = V(sg * 0.80, 0.80, z(2.95))
                    p = lambda x, aa, r: c + V(x, np.cos(aa) * r, np.sin(aa) * r)
                    o = 0.157 if h0 < 0 else 0.0
                    lo, hi = p(h0 * 0.01, d2 + o, 0.795), p(h0 * 0.215, d1 + o, 0.775)
                    add(K.tube(np.array([lo, hi]), 0.026, 4), "tyre", "wheel_r" + n, uv2=(0.5, 0.0), cull=False)
    add(K.cyl((-0.55, 0.42, z(0.55)), (0.55, 0.42, z(0.55)), 0.045, 8), "farm", uv2=(0, 0), cull=False)
    add(K.cyl((-0.75, 0.80, z(2.95)), (0.75, 0.80, z(2.95)), 0.10, 10), "farm", uv2=(0, 0), cull=False)
    b.d["boxes"] = [[[0, 0.90, L / 2 - 1.1], [0.62, 1.05, 1.75]], [[0, 0.88, L / 2 - 2.95], [2.05, 1.40, 1.55]]]
    return b
