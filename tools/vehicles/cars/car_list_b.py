# car_list_b.py (D-225) - more passenger cars: fifties sedan, land yacht, muscle car, a plain sedan of the 2000s, hatchback, wood-sided wagon, minivan, off-roader, crossover, cruiser.
# Invented makes. Depends on: car_list_a.py (helpers), car_body.py, car_trim.py, car_inside.py.
import numpy as np
from car_kit import *
import car_trim as T
import car_inside as I
from car_list_a import start, finish_common, scale_x


def two(p):
    return [p, scale_x(p)]


def poly(*pts, r=0.02):
    return rounded(Polygon(pts), r)


def sedan_50(m, st):
    """Buckley Statesman '54: round shoulders, chrome teeth, two colours."""
    L = 5.02
    d = dict(L=L, rail=1.49, tumble=0.185, crown=0.075, crown_p=2.2, roof_hw=0.62, hood_p=2.4, segs=5, step=0.16,
             plan=[(0, 0.80), (0.10, 0.865), (0.35, 0.915), (1.2, 0.945), (2.6, 0.950), (3.9, 0.935), (4.6, 0.885), (4.9, 0.82), (L, 0.74)],
             rocker=[(0, 0.40), (0.4, 0.33), (0.9, 0.25), (3.8, 0.25), (4.4, 0.32), (L, 0.42)],
             belt=[(0, 0.80), (0.10, 0.875), (0.35, 0.945), (1.6, 1.015), (2.7, 1.030), (3.3, 1.020), (4.2, 0.975), (4.7, 0.885), (L, 0.74)],
             prof=[(0, [(0, 0.10), (0.15, 0.045), (0.4, 0.006), (0.62, 0.0), (0.85, 0.020), (1, 0.055)]),
                   (2.4, [(0, 0.075), (0.15, 0.030), (0.4, 0.004), (0.62, 0.0), (0.85, 0.022), (1, 0.055)]),
                   (3.7, [(0, 0.075), (0.15, 0.02), (0.4, -0.018), (0.62, -0.022), (0.85, 0.006), (1, 0.055)])],
             hood=[(0, 0.815), (0.06, 0.88), (0.25, 0.975), (0.8, 1.055), (1.65, 1.095)], ledge=0.012,
             nose=[(0.30, 0.075), (0.45, 0.02), (0.62, 0.0), (0.76, 0.012), (0.86, 0.05), (0.98, 0.13)], nose_w=[(0, 0), (0.4, 0.004), (0.62, 0.012), (0.78, 0.065), (0.92, 0.19)],
             wind=(1.62, 1.085, 2.02, 1.515, 0.115, 0.022), roof=[(1.9, 1.50), (2.15, 1.565), (2.65, 1.605), (3.1, 1.590), (3.5, 1.52)],
             back=(3.98, 1.03, 3.46, 1.52, -0.115, 0.055), deck=[(3.8, 1.04), (4.2, 1.015), (4.65, 0.93), (L, 0.76)], deck_p=2.2,
             tail=[(0.30, 0.10), (0.45, 0.03), (0.6, 0.0), (0.80, 0.055), (0.95, 0.2)], tail_w=[(0, 0), (0.45, 0.02), (0.7, 0.10), (0.92, 0.26)],
             bottom_f=0.40, bottom_r=0.42, r_corner=0.13, r_shoulder=0.085, r_nose=0.075, r_tail=0.09, r_rail=0.055, r_pillar=0.030,
             arches=[dict(s=0.90, y=0.35, r=0.395, squash=0.97), dict(s=3.83, y=0.35, r=0.385, squash=0.80)],
             wheel=dict(R=0.345, w=0.185, rim=0.195, track=0.745),
             doors=[dict(name="f", f=[(1.66, 0.30), (1.56, 0.45), (1.56, 1.9)], r=[(2.64, 0.30), (2.64, 1.02), (2.69, 1.9)]),
                    dict(name="r", f=[(2.648, 0.30), (2.648, 1.02), (2.698, 1.9)], r=[(3.30, 0.30), (3.48, 0.85), (3.50, 1.05), (3.62, 1.9)], bars=[[(3.27, 0.9), (3.30, 1.8)]])],
             cabin=(1.62, 3.55), floor=0.32, cowl=0.11, frame=0.036, hood_in=0.055, lid_in=0.06, cabin_hw=0.72, glass_trim="chrome", wind_frame=0.034, back_frame=0.10, bay_hw=0.50)
    b = start(m, d, st)
    h = b.h
    b.side()
    gr = poly((-0.52, 0.50), (0.52, 0.50), (0.56, 0.60), (0.50, 0.73), (-0.50, 0.73), (-0.56, 0.60), r=0.05)
    b.nose(holes=[gr])
    T.grille(b, h.nose, gr, "vert", 2, "chrome", 0.07, t=0.055, vn=9, frame="chrome")
    if m.level:
        for y in (0.615,):
            T.bumper(b, y, T.blade(0.055, 0.035), 0.02, 0.02, mat="chrome", n=13, lod=1)
    T.round_lamp(b, h.nose, 0.685, 0.775, 0.088, out=0.045, bw=0.026)
    T.round_lamp(b, h.nose, 0.665, 0.575, 0.040, "amber", out=0.02, bw=0.012)
    b.front_top()
    b.top()
    b.rear_glass()
    b.deck(lid=rect(-0.50, 0.50, 0.60, 1.2, 0.05))
    T.round_lamp(b, h.tail, 0.655, 0.715, 0.050, "red", out=0.03, bw=0.018)
    T.round_lamp(b, h.tail, 0.650, 0.605, 0.028, "white", out=0.012, bw=0.01)
    pr = T.blade(0.155, 0.055)
    for rear in (False, True):
        T.bumper(b, 0.47, pr, 0.075, 0.42, rear, arc=0.012)
        if m.level == 2:
            for sx in (-0.38, 0.38):  # guards
                z = (h.L / 2 + 0.115) * (-1 if rear else 1)
                m.add(I.pad((sx, 0.52, z), (0.085, 0.24, 0.10), 3, 3), "chrome")
    se = [1.56, 2.644, 3.47]
    T.moulding(b, [(0.2, 0.735), (1.5, 0.745), (3.0, 0.735), (3.45, 0.70)], 0.32, 3.46, 0.030, 0.016, "chrome", se)
    T.moulding(b, [(3.4, 0.86), (4.0, 0.80), (4.8, 0.70)], 3.50, 4.72, 0.030, 0.016, "chrome")
    T.moulding(b, lambda s: h.rocker(s) + 0.035, 1.36, 3.42, 0.045, 0.010, "chrome", se)
    T.moulding(b, lambda s: h.belt(s) + 0.016, 1.60, 3.55, 0.018, 0.010, "chrome", se)
    if m.level == 2:  # ornament on the hood
        P = h.hood.at(np.stack([np.linspace(0.14, 0.62, 6), np.zeros(6)], 1), 0.018)
        m.add(K.tube(P, [0.012, 0.030, 0.026, 0.018, 0.012, 0.006], 8), "chrome", "hood")
        P = h.hood.at([(0.20, 0)])[0]
        for sg in (-1, 1):
            m.add(strip(np.array([[P + V(0, 0.030, 0.0), P + V(0, 0.034, -0.10)], [P + V(sg * 0.17, 0.060, -0.14), P + V(sg * 0.15, 0.060, -0.20)]]), out=(0, 1, 0)), "chrome", "hood")
            m.add(strip(np.array([[P + V(0, 0.026, 0.0), P + V(0, 0.028, -0.10)], [P + V(sg * 0.17, 0.056, -0.14), P + V(sg * 0.15, 0.056, -0.20)]]), out=(0, -1, 0)), "chrome", "hood")
    for a in b.arches:
        T.lip(b, a, t=0.012)
    T.handle(b, "f", 2.52, 0.93)
    T.handle(b, "r", 3.38, 0.92)
    T.mirror_door(b, "f", 1.80, 1.065, (0.12, 0.13), "chrome", arm=0.07)
    T.wipers(b, (0.32, -0.32), 0.34, 14, "chrome")
    T.plate(b, 0.70, True, group="trunk", out=0.02)
    T.plate(b, 0.40, False, out=0.10)
    T.aerial(b, 1.30)
    I.cabin(b, [dict(s=2.55, w=1.34, bench=True, h=0.60), dict(s=3.42, w=1.30, bench=True, h=0.60)], 1.02, (1.64, 1.96), burned=st.get("burned", False), dash_style="round", steer_big=False)
    I.engine_bay(b, 0.22, 1.42)
    I.trunk_well(b)
    finish_common(b, st, "chrome", dish=0.05)
    return b


def coupe_68(m, st):
    """Corsair Monarch '68: five metres seventy of land yacht, two doors, vinyl roof, tail lamps across the back."""
    L = 5.68
    d = dict(L=L, rail=1.285, tumble=0.175, crown=0.030, crown_p=2.6, roof_hw=0.70, hood_p=4.0, segs=3, frameless=True, step=0.18,
             plan=[(0, 0.925), (0.10, 0.955), (0.9, 0.985), (2.6, 0.985), (3.6, 0.975), (4.4, 1.000), (5.3, 0.965), (L, 0.93)],
             rocker=[(0, 0.37), (0.6, 0.28), (1.0, 0.225), (4.2, 0.225), (4.8, 0.29), (L, 0.36)],
             belt=[(0, 0.835), (0.3, 0.862), (1.9, 0.895), (3.1, 0.885), (3.75, 0.885), (4.15, 0.930), (4.8, 0.915), (L, 0.865)],
             prof=[(0, [(0, 0.07), (0.2, 0.030), (0.45, 0.012), (0.70, 0.0), (0.86, 0.004), (0.90, 0.010), (1, 0.030)]),
                   (3.3, [(0, 0.05), (0.2, 0.022), (0.45, 0.012), (0.70, 0.004), (0.86, 0.0), (0.90, 0.010), (1, 0.034)]),
                   (4.4, [(0, 0.05), (0.2, 0.022), (0.45, 0.018), (0.70, 0.010), (0.86, 0.0), (0.90, 0.012), (1, 0.030)])],
             hood=[(0, 0.80), (0.3, 0.845), (1.9, 0.935)], ledge=0.030,
             nose=[(0.30, 0.10), (0.45, 0.07), (0.62, 0.045), (0.84, 0.015)], nose_w=[(0, 0.03), (0.3, 0.02), (0.7, 0.0), (0.88, 0.008), (0.96, 0.03)],
             wind=(1.98, 0.925, 2.58, 1.295, 0.125, 0.020), roof=[(2.5, 1.300), (2.85, 1.350), (3.3, 1.362), (3.75, 1.345), (4.1, 1.30)],
             back=(4.42, 0.935, 4.02, 1.290, -0.03, 0.010), deck=[(4.3, 0.945), (4.9, 0.925), (L, 0.845)], deck_p=4.0,
             tail=[(0.30, 0.11), (0.45, 0.06), (0.70, 0.0), (0.90, 0.03)], tail_w=[(0, 0.02), (0.7, 0.0), (0.88, 0.012), (0.96, 0.035)],
             bottom_f=0.38, bottom_r=0.38, r_corner=0.030, r_shoulder=0.022, r_nose=0.020, r_tail=0.022, r_rail=0.035, r_pillar=0.022,
             arches=[dict(s=1.02, y=0.345, r=0.40, squash=0.90, flat=0.75), dict(s=4.24, y=0.345, r=0.40, squash=0.52, flat=0.7)],
             wheel=dict(R=0.345, w=0.215, rim=0.192, track=0.80),
             doors=[dict(name="f", f=[(1.98, 0.27), (1.92, 0.45), (1.92, 1.0)], r=[(3.33, 0.27), (3.36, 1.0)])],
             side_glass=dict(fw=[(2.0, 0.85), (2.0, 1.4), (3.335, 1.4), (3.335, 0.85)], qw=[(3.350, 0.85), (3.350, 1.4), (3.76, 1.4), (3.90, 0.85)]),
             cabin=(1.98, 4.05), floor=0.28, cowl=0.12, hood_in=0.03, lid_in=0.03, cabin_hw=0.80, glass_trim="chrome", bay_hw=0.60, lower=[(0, 0.40), (L, 0.40)])
    b = start(m, d, st)
    h = b.h
    b.side()
    gr = rect(-0.86, 0.86, 0.565, 0.765, 0.012)
    b.nose(holes=[gr])
    T.grille(b, h.nose, gr, "bars", 6, "chrome", 0.06, frame="chrome")
    for cx in (0.60, 0.775):
        T.round_lamp(b, h.nose, cx, 0.665, 0.072, out=0.008, bw=0.012)
    b.front_top()
    b.top()
    b.rear_glass()
    tl = rect(-0.84, 0.84, 0.585, 0.745, 0.012)
    b.deck(lid=rect(-0.70, 0.70, 0.76, 1.2, 0.0), holes=[tl])
    T.lens(b, h.tail, rect(0.20, 0.835, 0.592, 0.738, 0.008), "red", -0.006, both=True, bezel="chrome", bw=0.012, bout=0.008)
    if m.level:
        m.add(panel(tl, h.tail, 0.4, -0.02), "grille", uv2=(0.0, 0))
        for x in (0.36, 0.52, 0.68):
            m.add(panel(rect(x - 0.006, x + 0.006, 0.590, 0.740), h.tail, 0.3, 0.004, 0.012), "chrome", both=True) if m.level == 2 else None
        T.lens(b, h.tail, rect(-0.17, 0.17, 0.60, 0.73, 0.008), "grille", -0.008)
    for rear in (False, True):
        T.bumper(b, 0.475, T.blade(0.165, 0.045), 0.045, 0.40, rear)
    se = [1.92, 3.345]
    T.moulding(b, [(0, 0.385), (L, 0.385)], 1.46, 3.82, 0.055, 0.012, "chrome", se)
    T.moulding(b, lambda s: h.belt(s) - 0.030, 0.06, 5.62, 0.012, 0.008, "chrome", se)
    T.moulding(b, [(0, 0.625), (L, 0.625)], 1.46, 4.80, 0.018, 0.009, "chrome", se)
    for a in b.arches:
        T.lip(b, a, t=0.014, mat="chrome")
    T.handle(b, "f", 3.20, 0.76)
    T.mirror_door(b, "f", 2.18, 0.94, (0.15, 0.10), "chrome", arm=0.05)
    T.wipers(b, (0.10, -0.55), 0.48, 5, "chrome")
    T.plate(b, 0.50, True, out=0.10)
    T.plate(b, 0.47, False, out=0.10)
    T.aerial(b, 1.75)
    I.cabin(b, [dict(s=3.02, w=1.44, bench=True, h=0.56), dict(s=3.92, w=1.30, bench=True, h=0.52)], 0.87, (2.0, 2.42), wheel=(0.40, None), y_seat=0.38, burned=st.get("burned", False), dash_style="square")
    I.engine_bay(b, 0.20, 1.78)
    I.trunk_well(b)
    finish_common(b, st, "cover", exhaust=2)
    return b


def muscle_70(m, st):
    """Stallard Rebel 440: long hood, short tail, stripes, scoop."""
    L = 4.72
    d = dict(L=L, rail=1.215, tumble=0.205, crown=0.030, crown_p=2.4, roof_hw=0.62, hood_p=3.0, segs=4, frameless=True, stripes=(0.19, 0.20),
             plan=[(0, 0.885), (0.12, 0.915), (0.85, 0.945), (2.2, 0.925), (2.9, 0.925), (3.7, 0.965), (4.4, 0.925), (L, 0.88)],
             rocker=[(0, 0.36), (0.5, 0.27), (0.9, 0.205), (3.7, 0.205), (4.1, 0.28), (L, 0.38)],
             belt=[(0, 0.785), (0.3, 0.822), (1.7, 0.880), (2.6, 0.865), (3.2, 0.895), (3.8, 0.935), (4.4, 0.915), (L, 0.885)],
             prof=[(0, [(0, 0.09), (0.2, 0.04), (0.5, 0.008), (0.72, 0.0), (0.88, 0.014), (1, 0.040)]),
                   (2.4, [(0, 0.06), (0.2, 0.028), (0.5, 0.014), (0.72, 0.0), (0.88, 0.010), (1, 0.040)]),
                   (3.7, [(0, 0.07), (0.2, 0.030), (0.5, 0.0), (0.72, 0.0), (0.88, 0.020), (1, 0.065)])],
             hood=[(0, 0.755), (0.2, 0.805), (1.0, 0.895), (1.75, 0.935)], ledge=0.030,
             nose=[(0.30, 0.14), (0.42, 0.10), (0.56, 0.055), (0.80, 0.0)], nose_w=[(0, 0.035), (0.35, 0.028), (0.65, 0.010), (0.80, 0.012), (0.95, 0.07)],
             wind=(1.75, 0.925, 2.36, 1.232, 0.105, 0.018), roof=[(2.3, 1.235), (2.6, 1.285), (2.95, 1.295), (3.3, 1.265), (3.6, 1.20)],
             back=(4.20, 0.945, 3.42, 1.235, -0.05, 0.010), deck=[(4.0, 0.955), (4.4, 0.940), (L, 0.905)], deck_p=3.0,
             tail=[(0.30, 0.13), (0.50, 0.07), (0.70, 0.03), (0.90, 0.0)], tail_w=[(0, 0.0), (0.6, 0.01), (0.8, 0.03), (0.95, 0.08)],
             bottom_f=0.36, bottom_r=0.38, r_corner=0.050, r_shoulder=0.045, r_nose=0.028, r_tail=0.020, r_rail=0.040, r_pillar=0.024,
             arches=[dict(s=0.90, y=0.335, r=0.385, squash=0.98), dict(s=3.68, y=0.345, r=0.395, squash=0.93, lean=0.05)],
             wheel=dict(R=0.335, w=0.235, rim=0.192, track=0.79),
             doors=[dict(name="f", f=[(1.76, 0.25), (1.70, 0.42), (1.70, 1.0)], r=[(2.86, 0.25), (2.93, 1.0)])],
             side_glass=dict(fw=[(1.8, 0.8), (1.8, 1.4), (2.905, 1.4), (2.905, 0.8)], qw=[(2.920, 0.8), (2.920, 1.4), (3.18, 1.4), (3.42, 0.8)]),
             cabin=(1.75, 3.55), floor=0.26, cowl=0.12, hood_in=0.035, lid_in=0.05, cabin_hw=0.74, glass_trim="rubber", bay_hw=0.55, back_frame=0.045)
    b = start(m, d, st)
    h = b.h
    b.side()
    gr = poly((-0.76, 0.565), (0.76, 0.565), (0.79, 0.64), (0.76, 0.715), (-0.76, 0.715), (-0.79, 0.64), r=0.02)
    b.nose(holes=[gr])
    T.grille(b, h.nose, gr, "bars", 5, "trim", 0.08, frame="chrome", t=0.006)
    for cx in (0.50, 0.665):
        T.round_lamp(b, h.nose, cx, 0.640, 0.066, out=-0.02, bw=0.010)
    T.lens(b, h.nose, rect(0.50, 0.66, 0.385, 0.425, 0.01), "amber", 0.004, both=True)
    b.front_top()
    if m.level:  # twin scoops
        for sg in ((1, -1)):
            c = h.hood.at([(1.02, sg * 0.19)])[0]
            q = K.loft([[0.20, -0.008, 0.055, 0.050, 0.03, 3.5, 3], [0.10, 0, 0.075, 0.052, 0.03, 3.5, 3], [-0.18, -0.01, 0.060, 0.030, 0.03, 3, 3], [-0.36, -0.03, 0.03, 0.02, 0.02, 2.4, 2]], 8, 14, (0, 0))
            m.add(K.move(q, c), "paint", "hood", uv2=(0, 1), rust=0.05)
            m.add(K.box(c + V(0, 0.018, 0.200), (0.092, 0.034, 0.006), 0.0), "rubber", "hood")
    b.top()
    b.rear_glass()
    tl = rect(-0.74, 0.74, 0.655, 0.790, 0.02)
    b.deck(lid=rect(-0.62, 0.62, 0.80, 1.2, 0.0), holes=[tl])
    m.add(panel(tl, h.tail, 0.3, -0.03), "grille", uv2=(0.0, 0), lod=0, small=False)
    for x in (0.31, 0.47, 0.63):
        T.lens(b, h.tail, rect(x - 0.065, x + 0.065, 0.672, 0.773, 0.015), "red", -0.006, both=True, bezel="chrome", bw=0.008, bout=0.004, lod=1)
    if m.level:  # spoiler
        x = np.linspace(-0.80, 0.80, 9)
        pr = K.outline([(-0.05, -0.02), (0.05, -0.02), (0.055, 0.035), (0.02, 0.045)], 0.008, 2)
        p = np.stack([-x, 0.945 - 0.03 * (np.abs(x) / 0.8) ** 3, np.full(9, -L / 2 + 0.075) + 0.05 * (np.abs(x) / 0.8) ** 3], 1)
        m.add(sweep(p, pr), "paint", "trunk", uv2=(0, 0), rust=0.2)
    T.bumper(b, 0.480, T.blade(0.095, 0.030), 0.030, 0.30, False)
    T.bumper(b, 0.520, T.blade(0.105, 0.030), 0.030, 0.30, True)
    for a in b.arches:
        T.lip(b, a, t=0.012)
    T.handle(b, "f", 2.76, 0.765, "flap")
    T.mirror_door(b, "f", 1.98, 0.90, (0.14, 0.095), "modern", "paint", arm=0.04)
    T.wipers(b, (0.10, -0.52), 0.44, 5)
    T.plate(b, 0.60, True, out=0.012)
    I.cabin(b, [dict(s=2.72, xs=(0.36, -0.36), w=0.50, h=0.66, head=False), dict(s=3.42, w=1.16, bench=True, h=0.44)], 0.86, (1.78, 2.16), y_seat=0.34, burned=st.get("burned", False), dash_style="square")
    I.engine_bay(b, 0.20, 1.58)
    I.trunk_well(b, 0.42)
    finish_common(b, st, "alloy5", exhaust=2)
    return b


def sedan_03(m, st):
    """Meridian S '03: the car everybody had: plastic bumpers in body colour, round corners."""
    L = 4.82
    d = dict(L=L, rail=1.365, tumble=0.205, crown=0.045, crown_p=2.3, roof_hw=0.62, hood_p=2.6, segs=5,
             plan=[(0, 0.80), (0.15, 0.845), (0.6, 0.895), (1.6, 0.912), (3.0, 0.912), (3.9, 0.895), (4.5, 0.855), (L, 0.79)],
             rocker=[(0, 0.24), (0.5, 0.20), (0.95, 0.19), (3.7, 0.19), (4.3, 0.22), (L, 0.30)],
             belt=[(0, 0.665), (0.15, 0.715), (0.6, 0.815), (1.5, 0.915), (2.6, 0.950), (3.7, 0.970), (4.4, 0.965), (L, 0.90)],
             prof=[(0, [(0, 0.055), (0.12, 0.025), (0.35, 0.004), (0.55, 0.0), (0.80, 0.020), (1, 0.065)]),
                   (1.3, [(0, 0.045), (0.12, 0.008), (0.17, 0.020), (0.5, 0.012), (0.735, 0.0), (0.76, 0.003), (0.80, 0.017), (1, 0.052)]), (4.0, [(0, 0.045), (0.12, 0.010), (0.17, 0.016), (0.5, 0.008), (0.735, -0.004), (0.76, 0.0), (0.80, 0.015), (1, 0.052)])],
             hood=[(0, 0.655), (0.12, 0.735), (0.5, 0.850), (1.0, 0.930), (1.5, 0.975)], ledge=0.016,
             nose=[(0.20, 0.09), (0.32, 0.03), (0.48, 0.0), (0.60, 0.02), (0.72, 0.09), (0.80, 0.18)], nose_w=[(0, 0), (0.3, 0.018), (0.6, 0.10), (0.78, 0.24), (0.90, 0.42)],
             wind=(1.46, 0.975, 2.18, 1.385, 0.150, 0.020), roof=[(2.05, 1.385), (2.35, 1.440), (2.8, 1.462), (3.25, 1.445), (3.7, 1.36)],
             back=(4.26, 0.985, 3.58, 1.385, -0.135, 0.030), deck=[(4.0, 1.00), (4.45, 0.995), (L, 0.945)], deck_p=2.6,
             tail=[(0.24, 0.07), (0.40, 0.01), (0.55, 0.0), (0.62, 0.035), (0.80, 0.055), (0.95, 0.03)], tail_w=[(0, 0), (0.35, 0.02), (0.65, 0.10), (0.80, 0.22), (0.90, 0.36)],
             bottom_f=0.235, bottom_r=0.30, r_corner=0.085, r_shoulder=0.050, r_nose=0.045, r_tail=0.028, r_rail=0.045, r_pillar=0.028,
             arches=[dict(s=0.93, y=0.315, r=0.360, squash=1.0), dict(s=3.68, y=0.315, r=0.355, squash=0.98)],
             wheel=dict(R=0.312, w=0.205, rim=0.196, track=0.775),
             doors=[dict(name="f", f=[(1.56, 0.255), (1.44, 0.45), (1.42, 0.8), (1.50, 1.7)], r=[(2.54, 0.255), (2.56, 0.95), (2.62, 1.7)]),
                    dict(name="r", f=[(2.548, 0.255), (2.568, 0.95), (2.628, 1.7)], r=[(3.28, 0.255), (3.42, 0.75), (3.50, 0.98), (3.70, 1.7)], bars=[[(3.27, 0.8), (3.34, 1.6)]])],
             seams=[[(0.60, 0.0), (0.60, 0.56), (0.42, 0.60), (0.0, 0.60)], [(4.02, 0.0), (4.02, 0.60), (4.3, 0.63), (5.0, 0.63)]], nose_seams=[[(-1, 0.700), (1, 0.700)]],
             cabin=(1.46, 3.60), floor=0.27, cowl=0.07, frame=0.036, hood_in=0.022, lid_in=0.045, cabin_hw=0.72, bay_hw=0.55, back_frame=0.03)
    b = start(m, d, st)
    h = b.h
    b.side()
    lamp = poly((0.36, 0.585), (0.70, 0.590), (0.80, 0.640), (0.80, 0.70), (0.66, 0.715), (0.40, 0.680), r=0.02).intersection(h.region_cross("hood_front", None, "fc", d_up=h.r["nose"]).buffer(-0.01))
    gr = poly((-0.31, 0.585), (0.31, 0.585), (0.335, 0.672), (-0.335, 0.672), r=0.02)
    low = poly((-0.46, 0.275), (0.46, 0.275), (0.40, 0.365), (-0.40, 0.365), r=0.03)
    fog = rect(0.54, 0.68, 0.30, 0.365, 0.02)
    b.nose(holes=two(lamp) + [gr, low] + two(fog))
    T.lens(b, h.nose, lamp, "lamp", -0.004, both=True, bezel="trim", bw=0.005, bout=0.002)
    T.lens(b, h.nose, fog, "lamp", -0.02, both=True, lod=1, bezel="trim", bw=0.014, bout=0.004)
    T.grille(b, h.nose, gr, "bars", 4, "trim", 0.04, frame="chrome")
    T.grille(b, h.nose, low, "bars", 3, "trim", 0.05)
    b.front_top(cowl_mat="trim")
    b.top()
    b.rear_glass()
    tail = poly((0.44, 0.700), (0.82, 0.690), (0.82, 0.905), (0.52, 0.900), r=0.02)
    pl = rect(-0.24, 0.24, 0.70, 0.86, 0.02)
    b.deck(lid=poly((-0.62, 0.655), (0.62, 0.655), (0.62, 1.2), (-0.62, 1.2), r=0.02), holes=two(tail.intersection(h.region_cross("deck_back", None, "rc", d_up=h.r["tail"]).buffer(-0.006))))
    tl = tail.intersection(b.tail_region.buffer(-0.006))
    T.lens(b, h.tail, tl.difference(sbox(-1, 0.0, 0.62, 2)), "red", 0.003, both=True, bezel="trim", bw=0.005, bout=0.007)
    T.lens(b, h.tail, tl.intersection(sbox(-1, 0.0, 0.617, 2)), "red", 0.003, both=True, group="trunk", bezel="trim", bw=0.005, bout=0.007)
    T.moulding(b, [(0, 0.525), (L, 0.545)], 1.45, 3.36, 0.045, 0.012, "paint", [1.43, 2.555, 3.33])
    for a in b.arches:
        T.lip(b, a, t=0.014)
    T.handle(b, "f", 2.43, 0.80, "grab", "paint")
    T.handle(b, "r", 3.28, 0.815, "grab", "paint")
    T.mirror_door(b, "f", 1.74, 0.975, (0.18, 0.125), "modern", "paint", arm=0.035)
    T.wipers(b, (0.22, -0.42), 0.55, 6)
    T.plate(b, 0.785, True, group="trunk", out=0.008)
    T.plate(b, 0.48, False, out=0.010)
    I.cabin(b, [dict(s=2.52, xs=(0.36, -0.36), w=0.50), dict(s=3.42, w=1.28, bench=True, head=True)], 0.93, (1.50, 2.02), burned=st.get("burned", False))
    I.engine_bay(b, 0.32, 1.32, big=False)
    I.trunk_well(b)
    finish_common(b, st, "alloy10")
    return b


def hatch_94(m, st):
    """Pip 1.3 '94: the small one."""
    L = 3.78
    d = dict(L=L, rail=1.300, tumble=0.150, crown=0.035, crown_p=2.4, roof_hw=0.58, hood_p=2.8, segs=4,
             plan=[(0, 0.735), (0.12, 0.775), (0.6, 0.812), (1.6, 0.820), (2.9, 0.812), (3.5, 0.785), (L, 0.75)],
             rocker=[(0, 0.27), (0.4, 0.22), (0.75, 0.20), (3.1, 0.20), (3.4, 0.24), (L, 0.30)],
             belt=[(0, 0.655), (0.15, 0.705), (0.6, 0.795), (1.2, 0.860), (2.4, 0.885), (3.4, 0.900), (L, 0.90)],
             prof=[(0, [(0, 0.055), (0.15, 0.020), (0.4, 0.0), (0.66, 0.002), (0.70, 0.008), (0.85, 0.018), (1, 0.040)])],
             hood=[(0, 0.660), (0.12, 0.730), (0.5, 0.830), (1.15, 0.915)], ledge=0.016,
             nose=[(0.24, 0.07), (0.38, 0.0), (0.52, 0.0), (0.60, 0.03), (0.76, 0.09)], nose_w=[(0, 0), (0.35, 0.012), (0.6, 0.05), (0.74, 0.12), (0.84, 0.22)],
             wind=(1.15, 0.910, 1.72, 1.320, 0.115, 0.014), roof=[(1.6, 1.315), (1.9, 1.362), (2.4, 1.378), (3.0, 1.360), (3.4, 1.32), (3.7, 1.29)],
             tail=[(0.26, 0.05), (0.42, 0.0), (0.56, 0.0), (0.60, 0.035), (0.88, 0.055), (1.30, 0.33)], tail_w=[(0, 0), (0.4, 0.015), (0.62, 0.06), (0.75, 0.13), (0.85, 0.24)],
             bottom_f=0.27, bottom_r=0.30, r_corner=0.060, r_shoulder=0.035, r_nose=0.030, r_rail=0.040, r_pillar=0.030,
             arches=[dict(s=0.72, y=0.285, r=0.325, squash=1.0), dict(s=3.08, y=0.285, r=0.315, squash=0.97)],
             wheel=dict(R=0.283, w=0.170, rim=0.170, track=0.695),
             doors=[dict(name="f", f=[(1.20, 0.245), (1.11, 0.42), (1.11, 1.6)], r=[(2.28, 0.245), (2.30, 0.88), (2.36, 1.6)])],
             side_glass=dict(q=[(2.42, 0.8), (2.47, 1.5), (3.22, 1.5), (3.18, 0.8)]),
             seams=[[(0.46, 0.0), (0.46, 0.50), (0.0, 0.53)], [(3.36, 0.0), (3.36, 0.52), (4.0, 0.565)]], nose_seams=[],
             cabin=(1.14, 3.36), floor=0.25, cowl=0.07, frame=0.034, hood_in=0.022, cabin_hw=0.64, bay_hw=0.48, gate_hinge_y=1.27, bulkhead=True, shelf_y=0.72)
    b = start(m, d, st)
    h = b.h
    b.side()
    reg = h.region_cross("hood_front", None, "fc", d_up=h.r["nose"])
    lamp = poly((0.36, 0.545), (0.73, 0.555), (0.73, 0.665), (0.38, 0.655), r=0.02).intersection(reg.buffer(-0.008))
    gr = rect(-0.31, 0.31, 0.575, 0.640, 0.02)
    low = rect(-0.42, 0.42, 0.285, 0.345, 0.02)
    b.nose(holes=two(lamp) + [gr, low])
    T.lens(b, h.nose, lamp, "lamp", -0.004, both=True, bezel="trim", bw=0.006)
    T.grille(b, h.nose, gr, "bars", 2, "trim", 0.04)
    T.grille(b, h.nose, low, "bars", 1, "trim", 0.04)
    T.lens(b, h.nose, rect(0.52, 0.66, 0.40, 0.445, 0.012), "amber", 0.003, both=True)
    b.front_top(cowl_mat="trim")
    b.top()
    gate = poly((-0.62, 0.62), (0.62, 0.62), (0.60, 0.9), (0.53, 1.285), (-0.53, 1.285), (-0.60, 0.9), r=0.03)
    win = poly((-0.57, 0.93), (0.57, 0.93), (0.49, 1.235), (-0.49, 1.235), r=0.05)
    tl = rect(0.635, 0.745, 0.64, 0.87, 0.02)
    b.hatch(gate, win, holes=two(tl))
    T.lens(b, h.tail, tl, "red", 0.004, both=True, bezel="trim", bw=0.005, bout=0.007)
    T.moulding(b, [(0, 0.50), (L, 0.515)], 1.12, 2.72, 0.040, 0.012, "trim", [1.11, 2.295])
    for rear in (False, True):
        T.bumper(b, 0.475, T.slab(0.045, 0.012, 0.005), 0.004, 0.36, rear, "trim", lod=1)
    for a in b.arches:
        T.lip(b, a, t=0.014)
    T.handle(b, "f", 2.18, 0.775, "flap", "trim")
    T.mirror_door(b, "f", 1.40, 0.915, (0.15, 0.10), "modern", "trim", arm=0.03)
    T.wipers(b, (0.16, -0.40), 0.46, 6)
    T.plate(b, 0.72, True, group="trunk", out=0.012)
    T.plate(b, 0.42, False, out=0.012)
    I.cabin(b, [dict(s=2.12, xs=(0.33, -0.33), w=0.47), dict(s=2.92, w=1.14, bench=True, h=0.48)], 0.875, (1.18, 1.62), wheel=(0.33, None), y_seat=0.38, burned=st.get("burned", False))
    I.engine_bay(b, 0.28, 1.02, big=False)
    finish_common(b, st, "steel")
    return b


def wagon_78(m, st):
    """Homestead Estate '78: nine seats and printed wood."""
    L = 5.46
    d = dict(L=L, rail=1.385, tumble=0.150, crown=0.032, crown_p=2.6, roof_hw=0.70, hood_p=3.6, segs=3, step=0.19,
             plan=[(0, 0.945), (0.12, 0.965), (1.0, 0.99), (4.4, 0.99), (5.2, 0.97), (L, 0.95)],
             rocker=[(0, 0.38), (0.6, 0.29), (1.0, 0.24), (4.1, 0.24), (4.7, 0.30), (L, 0.38)],
             belt=[(0, 0.825), (0.25, 0.850), (1.75, 0.915), (3.4, 0.930), (L, 0.930)],
             prof=[(0, [(0, 0.055), (0.15, 0.025), (0.4, 0.010), (0.66, 0.0), (0.70, 0.0), (0.74, 0.009), (0.9, 0.018), (1, 0.034)])],
             hood=[(0, 0.830), (0.2, 0.865), (1.75, 0.965)], ledge=0.022,
             nose=[(0.30, 0.09), (0.45, 0.06), (0.65, 0.045), (0.86, 0.065)], nose_w=[(0, 0), (0.6, 0.006), (0.82, 0.022), (0.97, 0.07)],
             wind=(1.72, 0.955, 2.26, 1.400, 0.095, 0.012), roof=[(2.2, 1.405), (2.5, 1.448), (3.4, 1.465), (4.6, 1.455), (5.2, 1.42)],
             tail=[(0.30, 0.09), (0.45, 0.045), (0.70, 0.035), (0.93, 0.045), (1.40, 0.42)], tail_w=[(0, 0), (0.6, 0.006), (0.80, 0.022), (0.97, 0.07)],
             bottom_f=0.40, bottom_r=0.40, r_corner=0.040, r_shoulder=0.026, r_nose=0.022, r_rail=0.030, r_pillar=0.024,
             arches=[dict(s=1.03, y=0.345, r=0.395, squash=0.96, flat=0.74), dict(s=4.04, y=0.345, r=0.385, squash=0.88, flat=0.72)],
             wheel=dict(R=0.340, w=0.215, rim=0.192, track=0.815),
             doors=[dict(name="f", f=[(1.80, 0.29), (1.74, 0.42), (1.74, 1.8)], r=[(2.84, 0.29), (2.84, 0.93), (2.89, 1.8)]),
                    dict(name="r", f=[(2.848, 0.29), (2.848, 0.93), (2.898, 1.8)], r=[(3.62, 0.29), (3.76, 0.80), (3.80, 0.95), (3.80, 1.8)])],
             side_glass=dict(q=[(3.90, 0.8), (3.90, 1.6), (4.98, 1.6), (5.12, 0.8)]),
             cabin=(1.74, 5.05), floor=0.30, cowl=0.12, frame=0.034, hood_in=0.004, cabin_hw=0.80, bay_hw=0.60, glass_trim="chrome", gate_hinge_y=1.37)
    b = start(m, d, st)
    h = b.h
    b.side()
    # printed wood between two chrome strips
    f0, f1 = (lambda s: 0.36 + 0 * s), (lambda s: h.belt(s) - 0.085)
    if m.level:
        s = np.linspace(0.16, 5.32, 30)
        w = Polygon(np.vstack([np.stack([s, f0(s)], 1), np.stack([s, f1(s)], 1)[::-1]])).intersection(b.region.buffer(-0.01))
        for k, p in b.doors.items():
            m.add(panel(w.intersection(p.buffer(-0.012)), h.side, b.step, 0.0025), "wood", "door_" + k + "l", both=True, uv2=(0, 0), rust=0.25, cast=False)
        w = w.difference(unary_union([p.buffer(0.018) for p in b.doors.values()]))
        m.add(panel(w, h.side, b.step, 0.0025), "wood", "body", both=True, uv2=(0, 0), rust=0.3, cast=False)
        se = [1.74, 2.844, 3.74]
        T.moulding(b, f1, 0.16, 5.32, 0.022, 0.011, "chrome", se)
        T.moulding(b, f0, 1.46, 3.62, 0.022, 0.011, "chrome", se)
        T.moulding(b, f0, 4.46, 5.32, 0.022, 0.011, "chrome")
    gr = rect(-0.44, 0.44, 0.585, 0.790, 0.012)
    lamps = [rect(0.485, 0.665, 0.70, 0.80, 0.012), rect(0.485, 0.665, 0.585, 0.685, 0.012)]
    lamps = [rect(0.49, 0.675, 0.625, 0.755, 0.012), rect(0.69, 0.875, 0.625, 0.755, 0.012)]
    b.nose(holes=[gr] + lamps + [scale_x(p) for p in lamps])
    for p in lamps:
        T.lens(b, h.nose, p, "lamp", -0.02, both=True, bezel="chrome", bw=0.010, bout=0.004)
    T.grille(b, h.nose, gr, "vert", 5, "chrome", 0.06, vn=21, frame="chrome")
    T.lens(b, h.nose, rect(0.52, 0.85, 0.565, 0.605, 0.008), "amber", 0.003, both=True)
    b.front_top()
    b.top()
    gate = poly((-0.74, 0.60), (0.74, 0.60), (0.74, 0.94), (0.66, 1.375), (-0.66, 1.375), (-0.74, 0.94), r=0.03)
    win = poly((-0.69, 0.975), (0.69, 0.975), (0.615, 1.330), (-0.615, 1.330), r=0.05)
    tl = rect(0.775, 0.925, 0.60, 0.885, 0.012)
    b.hatch(gate, win, holes=two(tl))
    T.lens(b, h.tail, tl, "red", 0.003, both=True, bezel="chrome", bw=0.008)
    for rear in (False, True):
        T.bumper(b, 0.480, T.blade(0.150, 0.040), 0.075, 0.45, rear)
        T.bumper(b, 0.485, T.slab(0.045, 0.028, 0.012), 0.108, 0.42, rear, "rubber", lod=1)
    if m.level:  # roof rack
        for sg in (1, -1):
            s = np.linspace(2.75, 4.95, 7)
            P = h.roof.at(np.stack([s, np.full(7, sg * 0.56)], 1), 0.065)
            P[0, 1] -= 0.05
            P[-1, 1] -= 0.05
            m.add(K.tube(P, 0.012, 6), "chrome", lod=1)
            for q in P[1:-1:2]:
                m.add(K.cyl(q, q - V(0, 0.07, 0), 0.010, 6), "chrome")
        for s in (3.1, 3.7, 4.3, 4.8):
            z = L / 2 - s
            y = float(h.R(np.array([s]), np.array([0.5]))[0]) + 0.062
            m.add(K.tube(np.array([(-0.56, y, z), (0, y + 0.012, z), (0.56, y, z)]), 0.010, 5), "chrome", lod=2)
        for i in range(5):
            m.add(K.box(h.roof.at([(3.9, -0.4 + i * 0.2)], 0.008)[0], (0.03, 0.012, 1.7), 0.0, bevel=0.0), "chrome")
    for a in b.arches:
        T.lip(b, a, t=0.013, mat="chrome")
    T.handle(b, "f", 2.72, 0.79, "flap")
    T.handle(b, "r", 3.62, 0.79, "flap")
    T.mirror_door(b, "f", 1.96, 0.985, (0.16, 0.10), "chrome", arm=0.05)
    T.wipers(b, (0.10, -0.58), 0.50, 6)
    T.plate(b, 0.72, True, group="trunk", out=0.014)
    T.plate(b, 0.48, False, out=0.13)
    T.aerial(b)
    I.cabin(b, [dict(s=2.74, w=1.46, bench=True, head=True), dict(s=3.64, w=1.44, bench=True), dict(s=4.55, w=1.40, bench=True, h=0.46, dy=0.03)], 0.91, (1.76, 2.16), burned=st.get("burned", False), dash_style="square")
    I.engine_bay(b, 0.18, 1.55)
    finish_common(b, st, "cover")
    return b


def minivan_96(m, st):
    """Carry-All '96: sliding door, room for the whole team."""
    L = 4.76
    d = dict(L=L, rail=1.62, tumble=0.170, crown=0.045, crown_p=2.4, roof_hw=0.68, hood_p=2.4, segs=4, step=0.19,
             plan=[(0, 0.82), (0.15, 0.875), (0.6, 0.94), (1.5, 0.965), (3.9, 0.965), (4.5, 0.945), (L, 0.91)],
             rocker=[(0, 0.26), (0.5, 0.21), (0.9, 0.20), (3.8, 0.20), (4.3, 0.24), (L, 0.32)],
             belt=[(0, 0.70), (0.2, 0.785), (0.7, 0.905), (1.2, 0.985), (2.4, 1.010), (L, 1.020)],
             prof=[(0, [(0, 0.055), (0.15, 0.020), (0.4, 0.0), (0.62, 0.004), (0.85, 0.022), (1, 0.050)])],
             hood=[(0, 0.700), (0.15, 0.790), (0.5, 0.925), (1.1, 1.050)], ledge=0.014,
             nose=[(0.22, 0.09), (0.36, 0.015), (0.50, 0.0), (0.62, 0.035), (0.80, 0.13), (0.90, 0.22)], nose_w=[(0, 0), (0.4, 0.03), (0.7, 0.11), (0.86, 0.22), (0.95, 0.34)],
             wind=(1.05, 1.045, 1.92, 1.645, 0.130, 0.024), roof=[(1.8, 1.640), (2.1, 1.710), (2.7, 1.745), (3.7, 1.735), (4.4, 1.69), (4.7, 1.66)],
             tail=[(0.26, 0.06), (0.42, 0.0), (0.58, 0.0), (0.64, 0.035), (1.02, 0.055), (1.62, 0.25)], tail_w=[(0, 0), (0.5, 0.012), (0.75, 0.05), (0.88, 0.11), (0.98, 0.22)],
             bottom_f=0.25, bottom_r=0.32, r_corner=0.070, r_shoulder=0.045, r_nose=0.040, r_rail=0.055, r_pillar=0.036,
             arches=[dict(s=0.90, y=0.325, r=0.370, squash=1.0), dict(s=3.80, y=0.325, r=0.360, squash=0.95)],
             wheel=dict(R=0.322, w=0.205, rim=0.192, track=0.82),
             doors=[dict(name="f", f=[(1.40, 0.255), (1.30, 0.42), (1.30, 2.0)], r=[(2.26, 0.255), (2.28, 1.0), (2.33, 2.0)]),
                    dict(name="r", f=[(2.268, 0.255), (2.288, 1.0), (2.338, 2.0)], r=[(3.38, 0.255), (3.40, 1.0), (3.43, 2.0)])],
             side_glass=dict(q=[(3.52, 0.9), (3.54, 1.9), (4.42, 1.9), (4.50, 0.9)]),
             seams=[[(0.55, 0.0), (0.55, 0.60), (0.0, 0.64)], [(4.18, 0.0), (4.18, 0.60), (5.0, 0.635)]],
             cabin=(1.10, 4.45), floor=0.33, cowl=0.09, frame=0.036, hood_in=0.028, cabin_hw=0.78, bay_hw=0.55, gate_hinge_y=1.60)
    b = start(m, d, st)
    h = b.h
    b.side()
    reg = h.region_cross("hood_front", None, "fc", d_up=h.r["nose"])
    lamp = poly((0.38, 0.590), (0.82, 0.610), (0.82, 0.735), (0.40, 0.710), r=0.02).intersection(reg.buffer(-0.008))
    gr = rect(-0.33, 0.33, 0.605, 0.705, 0.03)
    low = rect(-0.50, 0.50, 0.28, 0.36, 0.03)
    b.nose(holes=two(lamp) + [gr, low])
    T.lens(b, h.nose, lamp, "lamp", -0.004, both=True, bezel="trim", bw=0.005, bout=0.002)
    T.grille(b, h.nose, gr, "bars", 4, "trim", 0.05, frame="chrome")
    T.grille(b, h.nose, low, "bars", 2, "trim", 0.05)
    b.front_top(cowl_mat="trim")
    b.top()
    gate = poly((-0.76, 0.66), (0.76, 0.66), (0.76, 1.05), (0.68, 1.615), (-0.68, 1.615), (-0.76, 1.05), r=0.04)
    win = poly((-0.69, 1.08), (0.69, 1.08), (0.625, 1.545), (-0.625, 1.545), r=0.07)
    tl = rect(0.785, 0.905, 0.70, 1.10, 0.02)
    b.hatch(gate, win, holes=two(tl.intersection(h.region_cross("roof_back", None, "c", d_up=h.r["pillar"]).buffer(-0.006))))
    T.lens(b, h.tail, tl.intersection(b.tail_region.buffer(-0.006)), "red", 0.004, both=True, bezel="trim", bw=0.005, bout=0.007)
    se = [1.30, 2.275, 3.39]
    T.moulding(b, [(0, 0.56), (L, 0.57)], 1.30, 3.42, 0.055, 0.013, "trim", se)
    if m.level == 2:  # rail of the sliding door
        T.moulding(b, [(0, 0.955), (L, 0.965)], 3.45, 4.40, 0.022, 0.004, "rubber")
    for a in b.arches:
        T.lip(b, a, t=0.014)
    T.handle(b, "f", 2.14, 0.87, "flap", "trim")
    T.handle(b, "r", 2.44, 0.87, "flap", "trim")
    T.mirror_door(b, "f", 1.62, 1.06, (0.19, 0.15), "modern", "trim", arm=0.04)
    T.wipers(b, (0.35, -0.35), 0.58, 4)
    T.plate(b, 0.86, True, group="trunk", out=0.012)
    T.plate(b, 0.47, False, out=0.012)
    I.cabin(b, [dict(s=2.26, xs=(0.38, -0.38), w=0.52, h=0.64), dict(s=3.10, xs=(0.30, -0.42), w=0.48), dict(s=3.98, w=1.34, bench=True, head=True)], 1.03, (1.15, 1.80), wheel=(0.38, None), y_seat=0.56, burned=st.get("burned", False))
    I.engine_bay(b, 0.36, 0.98, big=False)
    finish_common(b, st, "cover")
    return b


def suv_95(m, st):
    """Bluffs 4x4 '95: ladder frame, roof rack, the school run on mud tyres."""
    L = 4.78
    d = dict(L=L, rail=1.665, tumble=0.130, crown=0.035, crown_p=2.6, roof_hw=0.66, hood_p=3.2, segs=4, step=0.19,
             plan=[(0, 0.865), (0.12, 0.895), (0.8, 0.915), (3.6, 0.918), (4.5, 0.905), (L, 0.885)],
             rocker=[(0, 0.50), (0.5, 0.44), (0.9, 0.395), (3.6, 0.395), (4.1, 0.45), (L, 0.52)],
             belt=[(0, 0.955), (0.3, 0.985), (1.4, 1.055), (2.6, 1.085), (L, 1.085)],
             prof=[(0, [(0, 0.045), (0.15, 0.018), (0.4, 0.006), (0.60, 0.0), (0.64, 0.0), (0.68, 0.008), (0.85, 0.016), (1, 0.034)])],
             hood=[(0, 0.965), (0.2, 1.005), (0.8, 1.070), (1.42, 1.115)], ledge=0.020,
             nose=[(0.40, 0.06), (0.60, 0.03), (0.80, 0.02), (0.98, 0.055)], nose_w=[(0, 0), (0.5, 0.010), (0.75, 0.035), (0.90, 0.095)],
             wind=(1.40, 1.105, 1.92, 1.690, 0.100, 0.014), roof=[(1.85, 1.690), (2.15, 1.745), (2.8, 1.770), (3.9, 1.760), (4.5, 1.725)],
             tail=[(0.40, 0.06), (0.60, 0.03), (1.08, 0.035), (1.68, 0.17)], tail_w=[(0, 0), (0.6, 0.008), (0.80, 0.035), (0.92, 0.09)],
             bottom_f=0.52, bottom_r=0.52, r_corner=0.050, r_shoulder=0.032, r_nose=0.028, r_rail=0.036, r_pillar=0.026,
             arches=[dict(s=0.88, y=0.385, r=0.445, squash=1.0, flat=0.80), dict(s=3.70, y=0.385, r=0.440, squash=0.97, flat=0.80)],
             wheel=dict(R=0.372, w=0.245, rim=0.196, track=0.775),
             doors=[dict(name="f", f=[(1.46, 0.45), (1.42, 0.60), (1.42, 2.0)], r=[(2.40, 0.45), (2.41, 1.08), (2.45, 2.0)]),
                    dict(name="r", f=[(2.408, 0.45), (2.418, 1.08), (2.458, 2.0)], r=[(3.10, 0.45), (3.30, 0.90), (3.38, 1.10), (3.38, 2.0)])],
             side_glass=dict(q=[(3.48, 0.95), (3.48, 1.9), (4.38, 1.9), (4.46, 0.95)]),
             cabin=(1.42, 4.50), floor=0.52, cowl=0.10, frame=0.036, hood_in=0.010, cabin_hw=0.74, bay_hw=0.55, gate_hinge_y=1.64, lower=[(0, 0.60), (L, 0.60)])
    b = start(m, d, st)
    h = b.h
    b.side()
    lamp = rect(0.50, 0.745, 0.745, 0.905, 0.02)
    gr = rect(-0.44, 0.44, 0.735, 0.915, 0.02)
    b.nose(holes=two(lamp) + [gr])
    T.lens(b, h.nose, lamp, "lamp", -0.012, both=True, bezel="chrome", bw=0.010)
    T.lens(b, h.nose, rect(0.765, 0.845, 0.750, 0.900, 0.015).intersection(b.nose_region.buffer(-0.005)), "amber", 0.003, both=True)
    T.grille(b, h.nose, gr, "bars", 3, "chrome", 0.06, frame="chrome", t=0.018)
    b.front_top(cowl_mat="trim")
    b.top()
    gate = poly((-0.70, 0.70), (0.70, 0.70), (0.70, 1.10), (0.64, 1.655), (-0.64, 1.655), (-0.70, 1.10), r=0.03)
    win = poly((-0.64, 1.13), (0.64, 1.13), (0.59, 1.60), (-0.59, 1.60), r=0.05)
    tl = rect(0.725, 0.845, 0.76, 1.06, 0.015)
    b.hatch(gate, win, holes=two(tl.intersection(h.region_cross("roof_back", None, "c", d_up=h.r["pillar"]).buffer(-0.006))))
    T.lens(b, h.tail, tl.intersection(b.tail_region.buffer(-0.006)), "red", 0.004, both=True, bezel="trim", bw=0.005, bout=0.007)
    for rear in (False, True):
        T.bumper(b, 0.610, T.blade(0.165, 0.040), 0.060, 0.34, rear)
        T.bumper(b, 0.700, T.slab(0.030, 0.050, 0.008), 0.040, 0.32, rear, "trim", lod=1)
    T.moulding(b, [(0, 0.72), (L, 0.73)], 1.36, 3.22, 0.070, 0.016, "trim", [1.42, 2.413, 3.26])
    if m.level:
        for sg in (1, -1):
            P = h.roof.at(np.stack([np.linspace(2.3, 4.35, 6), np.full(6, sg * 0.55)], 1), 0.06)
            P[0, 1] -= 0.055
            P[-1, 1] -= 0.055
            m.add(K.tube(P, 0.014, 6), "trim", lod=1)
        for s in (2.75, 3.85):
            P = h.roof.at([(s, -0.55), (s, 0), (s, 0.55)], 0.055)
            m.add(K.tube(P, 0.012, 5), "trim")
        for sx in (1, -1):  # running board
            m.add(K.box((sx * 0.90, 0.385, L / 2 - 2.33), (0.16, 0.035, 1.75), 0.0, bevel=0.01), "trim")
    for a in b.arches:
        T.lip(b, a, t=0.03, mat="trim")
    T.handle(b, "f", 2.29, 0.955, "flap", "trim")
    T.handle(b, "r", 3.18, 0.965, "flap", "trim")
    T.mirror_door(b, "f", 1.66, 1.14, (0.19, 0.14), "modern", "trim", arm=0.05)
    T.wipers(b, (0.18, -0.45), 0.50, 6)
    T.plate(b, 0.90, True, group="trunk", out=0.012)
    T.aerial(b)
    I.cabin(b, [dict(s=2.36, xs=(0.36, -0.36), w=0.52, h=0.64), dict(s=3.22, w=1.32, bench=True, head=True)], 1.07, (1.45, 1.82), y_seat=0.70, burned=st.get("burned", False))
    I.engine_bay(b, 0.20, 1.24)
    finish_common(b, st, "alloy5", frame=True, tread="snow")
    return b


def crossover_15(m, st):
    """Aster X '15: the newest thing on the lot when the sirens went."""
    L = 4.58
    d = dict(L=L, rail=1.545, tumble=0.215, crown=0.045, crown_p=2.3, roof_hw=0.62, hood_p=2.4, segs=5, step=0.17,
             plan=[(0, 0.80), (0.12, 0.850), (0.5, 0.905), (1.4, 0.925), (3.0, 0.925), (3.9, 0.915), (4.4, 0.865), (L, 0.81)],
             rocker=[(0, 0.27), (0.5, 0.235), (0.9, 0.225), (3.5, 0.225), (4.1, 0.28), (L, 0.36)],
             belt=[(0, 0.80), (0.12, 0.855), (0.5, 0.935), (1.3, 1.010), (2.4, 1.055), (3.4, 1.110), (4.2, 1.155), (L, 1.16)],
             prof=[(0, [(0, 0.035), (0.10, 0.006), (0.22, 0.012), (0.45, 0.020), (0.72, 0.0), (0.745, 0.002), (0.79, 0.020), (1, 0.055)]),
                   (2.3, [(0, 0.030), (0.10, 0.004), (0.20, 0.018), (0.40, 0.036), (0.72, 0.0), (0.745, 0.002), (0.79, 0.022), (1, 0.052)])],
             hood=[(0, 0.790), (0.1, 0.870), (0.4, 0.975), (1.2, 1.080)], ledge=0.014,
             nose=[(0.24, 0.10), (0.36, 0.03), (0.52, 0.0), (0.72, 0.015), (0.86, 0.09), (0.96, 0.2)], nose_w=[(0, 0), (0.3, 0.02), (0.6, 0.10), (0.80, 0.25), (0.92, 0.42)],
             wind=(1.26, 1.080, 2.02, 1.575, 0.150, 0.022), roof=[(1.9, 1.570), (2.2, 1.630), (2.7, 1.660), (3.4, 1.640), (4.0, 1.580), (4.3, 1.54)],
             tail=[(0.30, 0.09), (0.45, 0.01), (0.62, 0.0), (0.70, 0.04), (1.10, 0.045), (1.54, 0.36)], tail_w=[(0, 0), (0.4, 0.025), (0.65, 0.09), (0.82, 0.21), (0.92, 0.36)],
             bottom_f=0.27, bottom_r=0.36, r_corner=0.075, r_shoulder=0.050, r_nose=0.045, r_rail=0.045, r_pillar=0.030,
             arches=[dict(s=0.90, y=0.355, r=0.405, squash=0.99), dict(s=3.56, y=0.355, r=0.405, squash=0.98)],
             wheel=dict(R=0.352, w=0.225, rim=0.226, track=0.790),
             doors=[dict(name="f", f=[(1.44, 0.30), (1.36, 0.50), (1.34, 0.9), (1.42, 1.9)], r=[(2.36, 0.30), (2.38, 1.05), (2.45, 1.9)]),
                    dict(name="r", f=[(2.368, 0.30), (2.388, 1.05), (2.458, 1.9)], r=[(3.02, 0.30), (3.22, 0.85), (3.36, 1.12), (3.52, 1.9)])],
             side_glass=dict(q=[(3.55, 1.0), (3.60, 1.8), (3.92, 1.8), (4.02, 1.0)]),
             seams=[[(0.46, 0.0), (0.46, 0.66), (0.0, 0.70)], [(4.0, 0.0), (4.0, 0.66), (5.0, 0.72)]],
             cabin=(1.30, 4.15), floor=0.36, cowl=0.06, frame=0.034, hood_in=0.022, cabin_hw=0.74, bay_hw=0.55, gate_hinge_y=1.52, glass_trim="rubber")
    b = start(m, d, st)
    h = b.h
    b.side()
    reg = h.region_cross("hood_front", None, "fc", d_up=h.r["nose"])
    lamp = poly((0.40, 0.700), (0.82, 0.760), (0.82, 0.850), (0.62, 0.835), (0.42, 0.765), r=0.012).intersection(reg.buffer(-0.008))
    gr = poly((-0.30, 0.640), (0.30, 0.640), (0.38, 0.755), (-0.38, 0.755), r=0.015)
    low = poly((-0.55, 0.330), (0.55, 0.330), (0.46, 0.520), (-0.46, 0.520), r=0.03)
    fog = poly((0.62, 0.42), (0.76, 0.45), (0.76, 0.53), (0.62, 0.50), r=0.015).intersection(reg.buffer(-0.008))
    b.nose(holes=two(lamp) + [gr, low] + two(fog))
    T.lens(b, h.nose, lamp, "lamp", -0.004, both=True, bezel="trim", bw=0.005, bout=0.002)
    T.lens(b, h.nose, fog, "lamp", -0.01, both=True, bezel="trim", lod=1)
    T.grille(b, h.nose, gr, "bars", 3, "chrome", 0.05, frame="chrome")
    T.grille(b, h.nose, low, "egg", 5, "trim", 0.05, vn=13)
    b.front_top(cowl_mat="trim")
    b.top()
    gate = poly((-0.66, 0.74), (0.66, 0.74), (0.68, 1.12), (0.55, 1.530), (-0.55, 1.530), (-0.68, 1.12), r=0.04)
    win = poly((-0.60, 1.155), (0.60, 1.155), (0.50, 1.475), (-0.50, 1.475), r=0.05)
    reg2 = h.region_cross("roof_back", None, "c", d_up=h.r["pillar"])
    tl = poly((0.44, 0.94), (0.86, 0.90), (0.86, 1.08), (0.50, 1.06), r=0.015).intersection(reg2.buffer(-0.006))
    b.hatch(gate, win, holes=two(tl))
    T.lens(b, h.tail, tl.difference(gate.buffer(0.004)), "red", 0.004, both=True, bezel="trim", bw=0.005, bout=0.007)
    T.lens(b, h.tail, tl.intersection(gate.buffer(-0.002)), "red", 0.004, both=True, group="trunk", bezel="trim", bw=0.005, bout=0.007)
    # black plastic round the arches and along the sill
    if m.level:
        r = b.region
        clad = unary_union([a.buffer(0.050, quad_segs=4) for a in b.arches])
        s = np.linspace(-0.1, L + 0.1, 20)
        clad = clad.union(Polygon(np.vstack([np.stack([s, h.rocker(s) + 0.085], 1), [[L + 0.1, -1], [-0.1, -1]]]))).intersection(r)
        for k, p in b.doors.items():
            m.add(panel(clad.intersection(p.buffer(-0.002)), h.side, b.step, 0.010, 0.012), "trim", "door_" + k + "l", both=True, cast=False)
        m.add(panel(clad.difference(unary_union([p.buffer(0.006) for p in b.doors.values()])), h.side, b.step, 0.010, 0.012), "trim", "body", both=True, cast=False)
        for face, y0 in ((h.nose, 0.30), (h.tail, 0.44)):
            g = (b.nose_region if face is h.nose else b.tail_region).intersection(sbox(-2, 0, 2, y0))
            m.add(panel(g.difference(low), face, 0.25, 0.008, 0.01), "trim", cast=False)
    T.handle(b, "f", 2.24, 0.91, "grab", "paint")
    T.handle(b, "r", 3.14, 0.945, "grab", "paint")
    T.mirror_door(b, "f", 1.66, 1.09, (0.18, 0.14), "modern", "paint", arm=0.035)
    T.wipers(b, (0.25, -0.40), 0.58, 5)
    T.plate(b, 0.86, True, group="trunk", out=0.012)
    T.plate(b, 0.57, False, out=0.012)
    I.cabin(b, [dict(s=2.32, xs=(0.37, -0.37), w=0.52, h=0.64), dict(s=3.18, w=1.30, bench=True, head=True)], 1.05, (1.32, 1.90), wheel=(0.37, None), y_seat=0.54, burned=st.get("burned", False))
    I.engine_bay(b, 0.36, 1.12, big=False)
    finish_common(b, st, "alloy6")
    return b


def police_06(m, st):
    """Guardian '06 police cruiser: black and white, push bar, light bar."""
    L = 5.30
    d = dict(L=L, rail=1.385, tumble=0.190, crown=0.040, crown_p=2.4, roof_hw=0.66, hood_p=2.8, segs=4,
             plan=[(0, 0.87), (0.15, 0.915), (0.7, 0.965), (2.6, 0.985), (4.2, 0.970), (5.0, 0.92), (L, 0.865)],
             rocker=[(0, 0.27), (0.6, 0.225), (1.05, 0.21), (4.0, 0.21), (4.7, 0.26), (L, 0.34)],
             belt=[(0, 0.730), (0.2, 0.775), (0.8, 0.840), (1.7, 0.905), (2.8, 0.940), (4.2, 0.955), (4.9, 0.940), (L, 0.89)],
             prof=[(0, [(0, 0.055), (0.14, 0.022), (0.4, 0.006), (0.66, 0.0), (0.685, 0.002), (0.73, 0.014), (1, 0.050)])],
             hood=[(0, 0.730), (0.15, 0.785), (0.6, 0.875), (1.66, 0.985)], ledge=0.018,
             nose=[(0.22, 0.09), (0.34, 0.02), (0.50, 0.0), (0.60, 0.035), (0.80, 0.085)], nose_w=[(0, 0), (0.4, 0.016), (0.7, 0.07), (0.86, 0.15), (0.97, 0.28)],
             wind=(1.62, 0.980, 2.28, 1.405, 0.120, 0.016), roof=[(2.2, 1.405), (2.5, 1.455), (3.0, 1.475), (3.5, 1.458), (3.95, 1.39)],
             back=(4.42, 0.985, 3.88, 1.400, -0.10, 0.020), deck=[(4.2, 1.00), (4.8, 0.985), (L, 0.93)], deck_p=2.8,
             tail=[(0.28, 0.07), (0.42, 0.01), (0.58, 0.0), (0.64, 0.035), (0.93, 0.045)], tail_w=[(0, 0), (0.5, 0.02), (0.75, 0.07), (0.88, 0.15), (0.97, 0.26)],
             bottom_f=0.26, bottom_r=0.34, r_corner=0.070, r_shoulder=0.045, r_nose=0.035, r_tail=0.030, r_rail=0.040, r_pillar=0.026,
             arches=[dict(s=1.03, y=0.340, r=0.390, squash=0.98), dict(s=3.94, y=0.340, r=0.385, squash=0.95)],
             wheel=dict(R=0.335, w=0.225, rim=0.205, track=0.825),
             doors=[dict(name="f", f=[(1.74, 0.275), (1.68, 0.45), (1.68, 1.7)], r=[(2.74, 0.275), (2.76, 0.94), (2.82, 1.7)]),
                    dict(name="r", f=[(2.748, 0.275), (2.768, 0.94), (2.828, 1.7)], r=[(3.54, 0.275), (3.68, 0.78), (3.76, 0.97), (3.98, 1.7)], bars=[[(3.52, 0.8), (3.57, 1.6)]])],
             seams=[[(0.62, 0.0), (0.62, 0.58), (0.0, 0.62)], [(4.40, 0.0), (4.40, 0.60), (5.5, 0.64)]],
             cabin=(1.64, 3.90), floor=0.29, cowl=0.08, frame=0.036, hood_in=0.022, lid_in=0.045, cabin_hw=0.78, bay_hw=0.58, two_door=True)
    b = start(m, d, st)
    h = b.h
    b.side()
    for it in m.items:  # white doors
        if it[0].startswith("door") and it[5] == 0:
            it[6] = np.column_stack([it[6][:, 0], np.full(len(it[1]), 1.0)])
    reg = h.region_cross("hood_front", None, "fc", d_up=h.r["nose"])
    lamp = poly((0.46, 0.630), (0.86, 0.640), (0.86, 0.755), (0.47, 0.745), r=0.015).intersection(reg.buffer(-0.008))
    gr = rect(-0.41, 0.41, 0.640, 0.745, 0.02)
    low = rect(-0.48, 0.48, 0.300, 0.385, 0.03)
    b.nose(holes=two(lamp) + [gr, low])
    T.lens(b, h.nose, lamp, "lamp", 0.002, both=True, bezel="trim", bw=0.005)
    T.grille(b, h.nose, gr, "egg", 5, "trim", 0.05, vn=15, frame="trim")
    T.grille(b, h.nose, low, "bars", 2, "trim", 0.05)
    b.front_top(cowl_mat="trim")
    b.top()
    b.rear_glass()
    tl = poly((0.50, 0.700), (0.90, 0.690), (0.90, 0.885), (0.52, 0.885), r=0.02).intersection(h.region_cross("deck_back", None, "rc", d_up=h.r["tail"]).buffer(-0.006))
    b.deck(lid=poly((-0.64, 0.665), (0.64, 0.665), (0.64, 1.2), (-0.64, 1.2), r=0.02), holes=two(tl))
    T.lens(b, h.tail, tl.difference(sbox(-1, 0, 0.64, 2)), "red", 0.003, both=True, bezel="trim", bw=0.005, bout=0.007)
    T.lens(b, h.tail, tl.intersection(sbox(-1, 0, 0.637, 2)), "red", 0.003, both=True, group="trunk", bezel="trim", bw=0.005, bout=0.007)
    T.moulding(b, [(0, 0.560), (L, 0.575)], 1.50, 3.50, 0.045, 0.013, "trim", [1.68, 2.755, 3.60])
    # lettering, light bar, push bar, spotlight
    T.side_decal(b, 1.86, 2.62, 0.62, 0.86, (0.012, 0.632, 0.316, 0.744), group="door_fl", on_b=True)
    T.side_decal(b, 4.42, 4.92, 0.70, 0.85, (0.40, 0.758, 0.676, 0.868))
    T.side_decal(b, -0.40, 0.40, 0.68, 0.86, (0.012, 0.632, 0.316, 0.744), face=h.tail, both=False, group="trunk")
    y = 1.50
    z = L / 2 - 2.86
    if m.level:
        m.add(K.box((0, y, z), (1.16, 0.035, 0.24), 0.03), "trim", lod=0)
        for sg in (1, -1):
            m.add(I.pad((sg * 0.40, y + 0.075, z), (0.34, 0.11, 0.26), 6, 3), "red" if sg > 0 else "blue", lod=0, small=False)
        m.add(I.pad((0, y + 0.06, z), (0.40, 0.08, 0.22), 6, 2), "white")
        m.add(K.cyl(h.side.at([(1.80, 1.02)])[0] + V(0.09, 0.08, 0.02), h.side.at([(1.80, 1.02)])[0] + V(0.10, 0.08, 0.13), 0.065, 14, bevel=0.01), "chrome", "body")
    if m.level:
        for sx in (0.30, -0.30):
            m.add(K.box((sx, 0.52, L / 2 + 0.09), (0.05, 0.56, 0.06), 0.0, bevel=0.012), "trim", lod=1)
        for yy in (0.74, 0.50, 0.30):
            m.add(K.tube(np.array([(-0.42, yy, L / 2 + 0.09), (0.42, yy, L / 2 + 0.09)]), 0.024, 8), "trim", lod=1)
        for sg in (1, -1):
            m.add(K.tube(K.bent([(sg * 0.42, 0.74, L / 2 + 0.09), (sg * 0.72, 0.72, L / 2 + 0.05), (sg * 0.76, 0.40, L / 2 + 0.02), (sg * 0.42, 0.32, L / 2 + 0.09)], 0.08), 0.018, 7), "trim", lod=1)
    for a in b.arches:
        T.lip(b, a, t=0.014)
    T.handle(b, "f", 2.62, 0.80, "flap", "trim")
    T.handle(b, "r", 3.50, 0.81, "flap", "trim")
    T.mirror_door(b, "f", 1.94, 0.985, (0.17, 0.115), "modern", "trim", arm=0.04)
    T.wipers(b, (0.16, -0.50), 0.54, 6)
    T.plate(b, 0.60, True, out=0.010)
    I.cabin(b, [dict(s=2.72, xs=(0.40, -0.40), w=0.54, h=0.64), dict(s=3.66, w=1.36, bench=True)], 0.93, (1.68, 2.16), wheel=(0.40, None), burned=st.get("burned", False))
    if m.level == 2 and not st.get("burned"):  # cage behind the front seats
        for i in range(9):
            x = -0.60 + 0.15 * i
            m.add(K.tube(np.array([(x, 0.80, L / 2 - 2.98), (x, 1.36, L / 2 - 3.02)]), 0.006, 4), "trim")
        for yy in (0.80, 1.08, 1.36):
            m.add(K.tube(np.array([(-0.66, yy, L / 2 - 3.0), (0.66, yy, L / 2 - 3.0)]), 0.010, 5), "trim")
    I.engine_bay(b, 0.34, 1.50)
    I.trunk_well(b)
    finish_common(b, st, "dogdish")
    return b
