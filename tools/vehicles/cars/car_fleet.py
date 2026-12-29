# car_fleet.py (D-225) - which bodies there are and which states each one is made in; make() builds one at one level of detail.
# Depends on: car_list_*.py, car_states.py, car_model.py.
import numpy as np
from car_model import Model, MAT
import car_states as ST
import car_list_a as A
import car_list_b as B
import car_list_c as C

BODIES = {"sedan_80": A.sedan_80, "sedan_50": B.sedan_50, "coupe_68": B.coupe_68, "muscle_70": B.muscle_70, "sedan_03": B.sedan_03, "hatch_94": B.hatch_94, "wagon_78": B.wagon_78,
          "minivan_96": B.minivan_96, "suv_95": B.suv_95, "crossover_15": B.crossover_15, "police_06": B.police_06,
          "pickup_66": C.pickup_66, "pickup_18": C.pickup_18, "van_97": C.van_97, "boxtruck_05": C.boxtruck_05, "ambulance_02": C.ambulance_02, "schoolbus_92": C.schoolbus_92,
          "grain_58": C.grain_58, "semi_88": C.semi_88, "trailer_90": C.trailer_90, "tractor_72": C.tractor_72}
CRASH = {"crash": ("front", 0.55, 0.35), "steer": 17, "flat": ["fl"]}
FLAT = {"flat": ["fl", "rl"]}
STATES = {
    "sedan_50": {"closed": {}, "doors": {"open": {"door_fl": 58, "door_rl": 46}, "flat": ["fr"]}, "trunk": {"open": {"trunk": 55}, "flat": ["rl", "rr"]}, "hood": {"open": {"hood": 48}}, "flat": {"flat": ["fr", "rr", "rl"]},
                 "burned": {"burned": True, "open": {"door_fr": 30}}},
    "coupe_68": {"closed": {}, "doors": {"open": {"door_fl": 60}, "flat": ["rl"]}, "hood": {"open": {"hood": 45}, "flat": ["fr"]}, "crash": CRASH, "flat": FLAT},
    "muscle_70": {"closed": {}, "doors": {"open": {"door_fl": 58, "door_fr": 34}}, "hood": {"open": {"hood": 47}, "flat": ["rl"]}, "crash": CRASH, "blocks": {"blocks": True, "open": {"hood": 47}}},
    "sedan_80": {"closed": {}, "doors": {"open": {"door_fl": 62, "door_rr": 55}, "flat": ["rr"]}, "hood": {"open": {"hood": 50}, "flat": ["rl"]}, "trunk": {"open": {"trunk": 58, "door_fl": 40}}, "crash": CRASH,
                 "side": {"crash": ("side", 0.55, 0), "flat": ["fl"]}, "blocks": {"blocks": True}, "burned": {"burned": True, "open": {"door_fl": 35}}},
    "sedan_03": {"closed": {}, "doors": {"open": {"door_fl": 60, "door_rl": 52}}, "trunk": {"open": {"trunk": 62}, "flat": ["rr"]}, "crash": CRASH, "side": {"crash": ("side", 0.5, 0)}, "flat": FLAT, "burned": {"burned": True}},
    "hatch_94": {"closed": {}, "doors": {"open": {"door_fl": 60, "trunk": 72}}, "crash": CRASH, "flat": {"flat": ["fl", "fr", "rl", "rr"]}, "burned": {"burned": True, "open": {"trunk": 70}}},
    "wagon_78": {"closed": {}, "doors": {"open": {"door_fr": 55, "trunk": 74}, "flat": ["rl"]}, "hood": {"open": {"hood": 47}}, "side": {"crash": ("side", 0.5, 0), "flat": ["fl", "rl"]}, "flat": FLAT},
    "minivan_96": {"closed": {}, "doors": {"open": {"door_fl": 55, "door_rr": "slide"}}, "trunk": {"open": {"trunk": 76, "door_rl": "slide"}, "flat": ["rl"]}, "crash": CRASH, "flat": FLAT},
    "suv_95": {"closed": {}, "doors": {"open": {"door_fl": 60, "door_fr": 58}}, "hood": {"open": {"hood": 48}, "flat": ["fr"]}, "crash": CRASH, "blocks": {"blocks": True, "open": {"trunk": 72}}},
    "crossover_15": {"closed": {}, "doors": {"open": {"door_fl": 60, "door_rr": 55}}, "crash": CRASH, "side": {"crash": ("side", 0.5, 0)}, "burned": {"burned": True, "open": {"trunk": 70}}},
    "police_06": {"closed": {"flat": ["rr"]}, "doors": {"open": {"door_fl": 60, "door_fr": 57}}, "trunk": {"open": {"trunk": 58, "door_fl": 40}}, "crash": CRASH, "burned": {"burned": True, "open": {"door_fr": 40}}},
    "pickup_66": {"closed": {}, "doors": {"open": {"door_fl": 58, "tailgate": 88}}, "hood": {"open": {"hood": 47}, "flat": ["fl"]}, "flat": {"flat": ["fr", "rl", "rr"], "open": {"tailgate": 88}}, "blocks": {"blocks": True, "open": {"hood": 47}}},
    "pickup_18": {"closed": {}, "doors": {"open": {"door_fl": 60, "door_fr": 40}}, "hood": {"open": {"hood": 47}, "flat": ["rl"]}, "crash": CRASH, "flat": {"flat": ["fl"], "open": {"tailgate": 88}}},
    "van_97": {"closed": {}, "doors": {"open": {"door_fl": 58, "gate": 100}}, "flat": {"flat": ["fr", "rr"]}, "crash": CRASH, "burned": {"burned": True, "open": {"gate": 95}}},
    "boxtruck_05": {"closed": {}, "doors": {"open": {"door_fl": 56, "gate": 1}}, "flat": {"flat": ["fl"]}},
    "ambulance_02": {"closed": {}, "doors": {"open": {"door_fr": 56, "gate": 105}}, "crash": CRASH},
    "schoolbus_92": {"closed": {}, "flat": {"flat": ["fl", "rl"], "open": {"gate": 80}}, "crash": {"crash": ("front", 0.6, 0.35), "steer": 14, "open": {"gate": 60}}, "burned": {"burned": True, "open": {"gate": 85}}},
    "grain_58": {"closed": {}, "flat": {"flat": ["fr", "rl"]}, "doors": {"open": {"door_fl": 58, "hood": 40}}},
    "semi_88": {"closed": {}, "doors": {"open": {"door_fl": 60}, "flat": ["fr"]}, "burned": {"burned": True, "open": {"door_fr": 35}}},
    "trailer_90": {"closed": {}, "doors": {"open": {"gate": 108}}},
    "tractor_72": {"closed": {}, "flat": {"flat": ["fl", "rl"]}},
}


def names(want):
    out = []
    for b, sts in STATES.items():
        for s in sts:
            n = b + "." + s
            if not want or b in want or n in want:
                out.append(n)
    return out


def make(name, level):
    body, state = name.split(".")
    st = STATES[body][state]
    m = Model(level)
    b = BODIES[body](m, st)
    if st.get("burned"):
        for it in m.items:
            if it[5] in (MAT["glass"], MAT["dark_glass"], MAT["tyre"]):
                it[0] = "_gone"
        m.gone.add("_gone")
    warp = None
    if "crash" in st:
        k, depth, off = st["crash"]
        warp = ST.crash(k, b.h.L, b.d["plan"][len(b.d["plan"]) // 2][1], depth, off)
    its = m.finish(warp)
    s2 = dict(st)
    if st.get("burned"):
        w = b.d["wheel"]
        s2["sink"] = w["R"] - w["rim"] - 0.004
    its = ST.settle(its, b, s2, MAT["tyre"])
    P = np.vstack([i[1] for i in its if i[0] in ("body", "wheel_fl", "wheel_rl", "blocks")])
    h = b.h
    info = {"body": body, "state": state, "length": h.L, "min": P.min(0).tolist(), "max": P.max(0).tolist(), "boxes": boxes(b)}
    return its, info


def boxes(b):
    """2-3 boxes a player bumps into and can stand on: [centre, size] in the car's frame."""
    if "boxes" in b.d:
        return b.d["boxes"]
    h, d = b.h, b.d
    L = h.L
    s = np.linspace(0.1, L - 0.1, 9)
    hw = float(h.plan(s).max())
    y0 = 0.18
    top = lambda a, c: float(np.mean(h.belt(np.linspace(a, c, 5)))) + 0.015
    a0, r0, r1 = float(h.a0["s"][0]), float(h.r0["s"][0]), float(h.r1["s"][0])
    c0 = L if h.two_box else float(h.c0["s"][0])
    bx = lambda s0, s1, w, lo, hi: [[0.0, (lo + hi) / 2, L / 2 - (s0 + s1) / 2], [w, hi - lo, s1 - s0]]
    out = [bx(0.04, L - 0.04, 2 * hw - 0.02, y0, top(0.3, L - 0.3))]
    out.append(bx((a0 + r0 * 2) / 3, (c0 + r1 * 2) / 3, 2 * (float(h.r0["x"][0]) + 0.05), top(0.3, L - 0.3), float(np.max(h.roof_c(np.linspace(r0, r1, 9))))))
    return out
