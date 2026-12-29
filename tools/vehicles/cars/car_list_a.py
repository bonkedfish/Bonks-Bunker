# car_list_a.py (D-225) - the passenger cars: numbers and trim of every body. Invented makes; sizes like the real cars of their time.
# Each function builds one body on Model m in state st and returns the Body. Depends on: car_body.py, car_trim.py, car_inside.py, car_states.py.
import numpy as np
from car_kit import *
from car_body import Body
import car_trim as T
import car_inside as I
import car_states as ST


def start(m, d, st):
    b = Body(m, d)
    b.st = st
    ST.hinges(b, st)
    return b


def finish_common(b, st, wheels="steel", exhaust=1, frame=False, steer=0.0, tread="road", dish=0.0, segs=26):
    m = b.m
    if st.get("blocks"):
        ST.blocks(b, m)
    T.axle_set(b, wheels, tread, segs, gone=["wheel_" + k for k in (("fl", "fr", "rl", "rr") if st.get("blocks") else st.get("no_wheel", []))], steer=st.get("steer", steer), dish=dish)
    I.underbody(b, frame, exhaust)


def sedan_80(m, st):
    """Plainsman LX '85: the square family sedan, vinyl seats, rub strips, four sealed beams."""
    L = 5.05
    d = dict(L=L, rail=1.335, tumble=0.165, crown=0.035, crown_p=2.6, roof_hw=0.66, hood_p=3.2, segs=3,
             plan=[(0, 0.865), (0.12, 0.895), (0.9, 0.918), (2.5, 0.925), (4.2, 0.915), (4.9, 0.89), (L, 0.865)],
             rocker=[(0, 0.40), (0.55, 0.30), (0.95, 0.235), (3.9, 0.235), (4.4, 0.30), (L, 0.40)],
             belt=[(0, 0.80), (0.2, 0.822), (1.6, 0.905), (2.8, 0.925), (3.9, 0.925), (4.7, 0.905), (L, 0.875)],
             prof=[(0, [(0, 0.055), (0.12, 0.030), (0.35, 0.010), (0.60, 0.0), (0.635, 0.0), (0.665, 0.009), (0.85, 0.016), (1, 0.030)])],
             hood=[(0, 0.815), (0.15, 0.838), (0.9, 0.915), (1.62, 0.965)], ledge=0.022,
             nose=[(0.30, 0.075), (0.42, 0.055), (0.60, 0.045), (0.84, 0.075)], nose_w=[(0, 0), (0.5, 0.008), (0.72, 0.026), (0.90, 0.085)],
             wind=(1.60, 0.955, 2.17, 1.352, 0.085, 0.012), roof=[(2.1, 1.360), (2.35, 1.398), (2.9, 1.418), (3.4, 1.410), (3.75, 1.380)],
             back=(4.10, 0.965, 3.74, 1.365, -0.05, 0.012), deck=[(4.0, 0.965), (4.6, 0.955), (L, 0.915)], deck_p=3.4,
             tail=[(0.30, 0.09), (0.45, 0.06), (0.70, 0.04), (0.92, 0.065)], tail_w=[(0, 0), (0.6, 0.012), (0.75, 0.028), (0.90, 0.075)],
             bottom_f=0.40, bottom_r=0.40, r_corner=0.045, r_shoulder=0.028, r_nose=0.022, r_tail=0.025, r_rail=0.030, r_pillar=0.020,
             arches=[dict(s=1.00, y=0.335, r=0.385, squash=0.98, flat=0.72), dict(s=3.80, y=0.335, r=0.375, squash=0.95, flat=0.72)],
             wheel=dict(R=0.325, w=0.205, rim=0.192, track=0.775),
             doors=[dict(name="f", f=[(1.70, 0.285), (1.635, 0.42), (1.635, 1.7)], r=[(2.72, 0.285), (2.72, 0.92), (2.775, 1.7)]),
                    dict(name="r", f=[(2.728, 0.285), (2.728, 0.92), (2.783, 1.7)], r=[(3.47, 0.285), (3.56, 0.80), (3.64, 0.95), (3.86, 1.7)], bars=[[(3.42, 0.8), (3.44, 1.6)]])],
             seams=[], cabin=(1.62, 3.72), floor=0.30, cowl=0.10, frame=0.034, hood_in=0.004, lid_in=0.035, lower=[(0, 0.44), (L, 0.44)], cabin_hw=0.74)
    b = start(m, d, st)
    b.side()
    lamps = [rect(0.40, 0.575, 0.62, 0.745, 0.012), rect(0.585, 0.76, 0.62, 0.745, 0.012)]
    gr = rect(-0.355, 0.355, 0.565, 0.775, 0.015)
    sides = [scale_x(p) for p in lamps]
    b.nose(holes=lamps + sides + [gr])
    h = b.h
    for p in lamps:
        T.lens(b, h.nose, p, "lamp", -0.020, both=True, bezel="chrome", bw=0.010, bout=0.004)
    T.lens(b, h.nose, rect(0.785, 0.850, 0.60, 0.755, 0.01), "amber", 0.004, both=True, bezel="chrome", bw=0.006, bout=0.006)
    T.grille(b, h.nose, gr, "egg", 5, "chrome", 0.055, vn=17, frame="chrome")
    b.front_top()
    b.top()
    b.rear_glass()
    tl = rect(0.50, 0.835, 0.60, 0.76, 0.012)
    b.deck(lid=rect(-0.62, 0.62, 0.575, 1.2, 0.02), holes=[tl, scale_x(tl)])
    T.lens(b, h.tail, rect(0.50, 0.72, 0.60, 0.76, 0.012), "red", -0.004, both=True, bezel="chrome", bw=0.008, bout=0.006)
    T.lens(b, h.tail, rect(0.732, 0.835, 0.60, 0.76, 0.012), "amber", -0.004, both=True)
    T.lens(b, h.tail, rect(0.40, 0.49, 0.62, 0.74, 0.01), "white", 0.003, both=True, group="trunk")
    # rubber faced chrome bumpers
    for rear in (False, True):
        T.bumper(b, 0.475, T.blade(0.135, 0.035), 0.075, 0.42, rear, "chrome")
        T.bumper(b, 0.480, T.slab(0.045, 0.028, 0.012), 0.105, 0.40, rear, "rubber", lod=1)
    T.moulding(b, [(0, 0.665), (2.5, 0.675), (L, 0.675)], 0.14, 0.60, 0.038, 0.014, "rubber")
    se = [1.635, 2.725, 3.52]
    T.moulding(b, [(0, 0.600), (2.5, 0.605), (L, 0.605)], 1.40, 3.42, 0.042, 0.016, "rubber", se)
    T.moulding(b, [(0, 0.600), (L, 0.605)], 4.20, 4.92, 0.042, 0.016, "rubber")
    T.moulding(b, lambda s: h.belt(s) + 0.012, 1.68, 3.62, 0.016, 0.008, "chrome", se)
    for a in b.arches:
        T.lip(b, a, t=0.013, mat="chrome")
    T.handle(b, "f", 2.60, 0.80, "flap")
    T.handle(b, "r", 3.42, 0.80, "flap")
    T.mirror_door(b, "f", 1.80, 0.985, (0.16, 0.10), "modern", "paint", arm=0.045)
    T.wipers(b)
    T.plate(b, 0.655, True, group="trunk", out=0.014)
    T.plate(b, 0.475, False, out=0.12)
    T.aerial(b)
    bn = st.get("burned", False)
    I.cabin(b, [dict(s=2.62, w=1.36, bench=True, head=True), dict(s=3.55, w=1.32, bench=True)], 0.90, (1.62, 2.02), burned=bn, dash_style="square")
    I.engine_bay(b, 0.16, 1.45)
    I.trunk_well(b)
    finish_common(b, st, "cover")
    return b


def scale_x(p):
    return shapely.affinity.scale(p, -1, 1, origin=(0, 0))
