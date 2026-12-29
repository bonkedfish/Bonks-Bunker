# tools/audio/build_bike_sounds.py (D-083, rebuilt for D-223) - synthesizes all motorcycle sounds (no downloads, no recordings).
# Engines (single, twin, inline4, vtwin, bigtwin, boxer): the pressure pulse of every firing, a little different each time, at each type's own firing angles, goes down an
# exhaust pipe (an open tube that throws the wave back: a comb filter), through the silencer; on top the intake's roar, the valve gear's ticking, gears and chain.
# Four loops per engine by revs (idle, low, mid, high), each on the gas (_on) and rolling off it (_off: thin, burbling). Loops hold a whole number of engine cycles and
# are taken from the steady state, so they join without a click. Writes assets/audio/bike_engine/<engine>_<band>_<on|off>.ogg and the revs each was made at to
# data/audio/bike_engines.json; loops assets/audio/bike_loop/{road,loose,wind,chain,shaft,skid_road,skid_loose}.ogg; one-shots assets/audio/bike_<event>/*.ogg.
# Needs Python 3 + numpy + scipy + ffmpeg (libvorbis). Usage: python3 build_bike_sounds.py <project root> [--check] (--check prints spectrum, loudness and loop joins)
import json, os, subprocess, sys
import numpy as np
from scipy.signal import butter, lfilter, sosfilt

SR = 44100
ROOT = sys.argv[1]
rng = np.random.default_rng(223)

# fire: crank angles of the firings (720 = one cycle), tau = length of a pressure pulse (s) at low revs, pipe = length of the exhaust (m), back = how much the open end
# throws back, muffle = silencer low-pass (Hz), body = resonances (Hz, width, gain), clatter / whine / intake = valve gear, gears, air box, rough = how uneven the firings are,
# drive = overload of the open exhaust, thin = how little bass is left in the air (Hz); idle, red = revs.
ENGINES = {
    "single": {"thin": 520, "fire": [0], "tau": 0.0026, "pipe": 0.95, "back": 0.62, "muffle": 3600, "body": [(150, 60, 0.9), (420, 160, 0.7), (1500, 700, 0.35)], "clatter": 0.5, "whine": 0.10, "intake": 0.7, "rough": 0.10, "drive": 2.2, "idle": 1500, "red": 11000},
    "twin": {"thin": 600, "fire": [0, 270], "tau": 0.0026, "pipe": 1.25, "back": 0.55, "muffle": 3000, "body": [(120, 50, 0.9), (330, 130, 0.7), (1100, 500, 0.35)], "clatter": 0.55, "whine": 0.12, "intake": 0.6, "rough": 0.08, "drive": 1.8, "idle": 1100, "red": 9000},
    "inline4": {"thin": 420, "fire": [0, 180, 360, 540], "tau": 0.0013, "pipe": 0.75, "back": 0.45, "muffle": 6500, "body": [(260, 120, 0.6), (780, 300, 0.8), (2300, 1000, 0.55)], "clatter": 0.30, "whine": 0.35, "intake": 0.9, "rough": 0.04, "drive": 1.5, "idle": 1500, "red": 14500},
    "vtwin": {"thin": 540, "fire": [0, 315], "tau": 0.0040, "pipe": 1.5, "back": 0.60, "muffle": 2600, "body": [(75, 35, 1.1), (190, 80, 0.9), (700, 350, 0.40)], "clatter": 0.7, "whine": 0.06, "intake": 0.5, "rough": 0.13, "drive": 2.6, "idle": 900, "red": 6500},
    "bigtwin": {"thin": 460, "fire": [0, 315], "tau": 0.0047, "pipe": 1.9, "back": 0.50, "muffle": 1900, "body": [(60, 28, 1.2), (150, 60, 0.9), (520, 260, 0.30)], "clatter": 0.55, "whine": 0.08, "intake": 0.45, "rough": 0.12, "drive": 2.0, "idle": 850, "red": 5800},
    "boxer": {"thin": 560, "fire": [0, 360], "tau": 0.0030, "pipe": 1.35, "back": 0.50, "muffle": 2500, "body": [(105, 45, 1.0), (290, 110, 0.7), (950, 420, 0.35)], "clatter": 0.85, "whine": 0.22, "intake": 0.5, "rough": 0.07, "drive": 1.6, "idle": 950, "red": 7200},
}
BANDS = [("idle", 0.0), ("low", 0.30), ("mid", 0.60), ("high", 0.94)]
LOOP_S = 2.4


def encode(x, path, q=5):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    x = np.clip(x, -1, 1).astype(np.float32)
    subprocess.run(["ffmpeg", "-v", "quiet", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), path], input=x.tobytes(), check=True)


def norm(x, db=-2.0):
    pk = np.abs(x).max()
    return x * (10 ** (db / 20) / pk) if pk > 0 else x


def level(x, rms_db, peak_db=-1.0):
    """To a loudness (rms), softly held under a peak."""
    r = np.sqrt((x ** 2).mean()) + 1e-12
    x = x * 10 ** (rms_db / 20) / r
    p = 10 ** (peak_db / 20)
    return np.tanh(x / p) * p


def loop3(f, n):
    """Runs a filter over three laps of a loop and keeps the last: its start fits its end."""
    return lambda x: f(np.tile(x, 3))[2 * n:3 * n]


def bp(x, f, w):
    lo, hi = max(f - w / 2, 20), min(f + w / 2, SR * 0.48)
    return sosfilt(butter(1, [lo, hi], "band", fs=SR, output="sos"), x)


def lp(x, f, n=2):
    return sosfilt(butter(n, min(f, SR * 0.47), "low", fs=SR, output="sos"), x)


def hp(x, f, n=2):
    return sosfilt(butter(n, f, "high", fs=SR, output="sos"), x)


def engine(e, rpm, on):
    cycles = max(2, round(LOOP_S * rpm / 120.0))
    rpm = cycles * 120.0 / LOOP_S
    n = int(LOOP_S * SR)
    cyc = n / cycles
    rev = rpm / e["red"]
    x = np.zeros(n)
    air = np.zeros(n)
    ticks = np.zeros(n)
    tau = e["tau"] * (1.0 - 0.45 * rev)
    m = int(min(tau * 9, 0.045) * SR)
    t = np.arange(m) / SR
    load = 1.0 if on else 0.30
    fires = len(e["fire"])
    for c in range(cycles):
        for k, ang in enumerate(e["fire"]):
            at = (c + ang / 720.0) * cyc
            wild = e["rough"] * (1.0 if on else 2.2) * (1.4 - rev)
            amp = max(0.05, 1.0 + rng.normal(0, wild)) * (1.0 if k == 0 or fires > 2 else 0.90)
            if not on and rng.random() < 0.16:
                amp *= rng.choice([0.25, 1.9])  # a missed one, then a fat one: burble
            tt = tau * (1.0 + rng.normal(0, 0.04))
            pulse = amp * (t / tt) * np.exp(1 - t / tt) - 0.35 * amp * (t / (tt * 2.6)) * np.exp(1 - t / (tt * 2.6))
            i = int(at + rng.normal(0, 0.0012 * cyc))
            np.add.at(x, (i + np.arange(m)) % n, pulse)
            np.add.at(air, (int(at + cyc * 0.5) + np.arange(m)) % n, amp * np.exp(-t / (tau * 1.5)) * np.sin(np.pi * np.minimum(t / (tau * 4), 1)))
        for a in np.arange(0, 720, 720 / (4 * max(fires, 2) / 2)):  # cams and rockers
            i = int((c + a / 720.0) * cyc + rng.normal(0, 14))
            q = int(0.004 * SR)
            np.add.at(ticks, (i + np.arange(q)) % n, rng.uniform(0.5, 1.2) * rng.normal(0, 1, q) * np.exp(-np.arange(q) / (0.0009 * SR)))
    env = x / (np.abs(x).max() + 1e-9)
    hiss = rng.normal(0, 1, n)
    x = x + (0.10 + 0.16 * rev) * hiss * np.clip(env, 0, 1)        # hot gas tears along the pipe
    D = int(2 * e["pipe"] / 420.0 * SR)                            # there and back in hot gas
    a = np.zeros(D + 2)
    a[0] = 1.0
    a[D], a[D + 1] = e["back"] * 0.6, e["back"] * 0.4              # the open end turns the wave over
    x = loop3(lambda y: lfilter([1.0], a, y), n)(x)
    tone = sum(g * loop3(lambda y, f=f, w=w: bp(y, f, w), n)(x) for f, w, g in e["body"])
    x = 0.55 * x + 1.5 * tone
    x = loop3(lambda y: hp(y, e["thin"], 1), n)(x)                 # what travels through the air is how fast the flow changes: bass thins out
    x /= np.sqrt((x ** 2).mean()) + 1e-9
    x = np.tanh(x * 0.62 * e["drive"] * (0.55 + 0.45 * load))      # loud things are never clean
    x = loop3(lambda y: lp(y, e["muffle"] * (0.8 + 0.75 * rev) * (1.0 if on else 0.62), 1), n)(x)
    x = loop3(lambda y: hp(hp(y, 45), e["thin"] * 0.35, 1), n)(x)
    roar = loop3(lambda y: bp(y, 300 + 500 * rev, 420), n)(air * (1 + 0.8 * hiss)) * e["intake"] * load
    tick = loop3(lambda y: bp(y, 3400, 2600), n)(ticks) * e["clatter"] * (0.55 + 0.25 * (1 - rev))
    s = np.arange(n) / n
    teeth = 23 if e["red"] > 8000 else 17
    whine = np.sin(2 * np.pi * round(cycles * 2 * teeth) * s) * (1 + 0.3 * np.sin(2 * np.pi * cycles * 2 * s)) + 0.5 * np.sin(2 * np.pi * round(cycles * 2 * teeth * 2.37) * s)
    whine *= e["whine"] * rev * 0.10
    r = np.sqrt((x ** 2).mean())
    q = lambda y, g: y / (np.sqrt((y ** 2).mean()) + 1e-9) * r * g if np.abs(y).max() > 0 else y
    x = x + q(roar, 0.34 * e["intake"] * (0.4 + rev) * load) + q(tick, 0.16 * e["clatter"] * (1.5 - rev)) + whine * r * 6
    want = (-17.5 if on else -22.5) + (2.5 * rev if on else 1.5 * rev)
    return level(x, want), rpm


def noise_loop(sec, f):
    n = int(sec * SR)
    return loop3(f, n)(rng.normal(0, 1, n))


def slow(n, k, lo, hi):
    """A smooth wander that closes on itself."""
    s = np.arange(n) / n
    y = sum(rng.normal(0, 1) * np.sin(2 * np.pi * (i * s + rng.random())) / i ** 0.5 for i in range(1, k + 1))
    y = (y - y.min()) / (y.max() - y.min())
    return lo + (hi - lo) * y


def loops():
    out = {}
    n = int(3.0 * SR)
    x = noise_loop(3.0, lambda y: bp(y, 320, 480) + 0.5 * bp(y, 900, 900) + 0.12 * bp(y, 2600, 2000))
    out["road"] = level(x * slow(n, 9, 0.75, 1.1), -22)
    g = np.zeros(n)
    for _ in range(900):  # stones and dry stalks under the tyre
        i, m = rng.integers(0, n), int(rng.uniform(0.002, 0.012) * SR)
        np.add.at(g, (i + np.arange(m)) % n, rng.uniform(0.2, 1.0) ** 2 * rng.normal(0, 1, m) * np.exp(-np.arange(m) / (m * 0.25)))
    x = loop3(lambda y: bp(y, 1700, 2600), n)(g) * 1.3 + noise_loop(3.0, lambda y: bp(y, 240, 360)) * 0.35 + noise_loop(3.0, lambda y: bp(y, 1200, 1500)) * 0.22
    out["loose"] = level(x * slow(n, 14, 0.6, 1.15), -21)
    n4 = int(4.0 * SR)
    x = noise_loop(4.0, lambda y: lp(y, 420) + 0.35 * bp(y, 900, 900)) * slow(n4, 14, 0.55, 1.2)
    out["wind"] = level(x, -20)
    # chain: a rattle of links with the slap of the lower run; shaft: a low gear hum
    n2 = int(2.0 * SR)
    c = np.zeros(n2)
    links = 220
    for i in range(links):
        m = int(0.005 * SR)
        a = rng.uniform(0.5, 1.0) * (1.6 if i % 11 == 0 else 1.0)
        np.add.at(c, (int(i / links * n2 + rng.normal(0, 25)) + np.arange(m)) % n2, a * rng.normal(0, 1, m) * np.exp(-np.arange(m) / (0.0011 * SR)))
    out["chain"] = level(loop3(lambda y: bp(y, 3600, 3200) + 0.6 * bp(y, 1300, 800), n2)(c), -26)
    s = np.arange(n2) / n2
    x = sum(g * np.sin(2 * np.pi * f * s * 2.0 + p) for f, g, p in ((180, 1.0, 0), (360, 0.5, 1), (541, 0.35, 2), (903, 0.15, 3))) * (1 + 0.15 * np.sin(2 * np.pi * 22 * s))
    out["shaft"] = level(x + noise_loop(2.0, lambda y: bp(y, 700, 700)) * 2.0, -26)
    # tyre locked on the road: stick-slip squeal over scrubbing; on loose ground: a long scrape
    n25 = int(2.5 * SR)
    s = np.arange(n25) / n25
    f = 920 + 70 * np.sin(2 * np.pi * 5 * s) + 40 * np.sin(2 * np.pi * 13 * s + 1)
    ph = 2 * np.pi * np.cumsum(f) / SR
    ph *= 2 * np.pi * round(ph[-1] / (2 * np.pi)) / ph[-1]
    sq = np.sin(ph) + 0.55 * np.sin(2 * ph + 0.4) + 0.30 * np.sin(3 * ph) + 0.12 * np.sin(5 * ph)
    sq = np.tanh(sq * 1.4) * slow(n25, 16, 0.35, 1.0)
    out["skid_road"] = level(0.55 * sq + 1.1 * noise_loop(2.5, lambda y: bp(y, 1500, 1800)) + 0.5 * noise_loop(2.5, lambda y: bp(y, 260, 260)), -18)
    n3 = int(2.5 * SR)
    g = np.zeros(n3)
    for _ in range(2200):
        i, m = rng.integers(0, n3), int(rng.uniform(0.002, 0.010) * SR)
        np.add.at(g, (i + np.arange(m)) % n3, rng.uniform(0.1, 1.0) ** 2 * rng.normal(0, 1, m) * np.exp(-np.arange(m) / (m * 0.3)))
    out["skid_loose"] = level(loop3(lambda y: bp(y, 1400, 2400), n3)(g) + 0.5 * noise_loop(2.5, lambda y: bp(y, 380, 600)), -18)
    return out


def ping(n, parts):
    t = np.arange(n) / SR
    return sum(g * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t / d) for f, d, g in parts)


def events():
    out = {}
    # gear change: dogs meet (a dull knock in a full gearbox), the lever ticks
    out["bike_shift"] = []
    for k in range(4):
        n = int(0.22 * SR)
        w = rng.uniform(0.92, 1.08)
        x = ping(n, [(92 * w, 0.030, 1.0), (185 * w, 0.020, 0.7), (640 * w, 0.008, 0.45), (1430 * w, 0.005, 0.30), (2900 * w, 0.003, 0.18)])
        x[: int(0.004 * SR)] += rng.normal(0, 0.5, int(0.004 * SR))
        i = int(rng.uniform(0.028, 0.045) * SR)
        y = ping(n - i, [(140 * w, 0.018, 0.5), (2100 * w, 0.004, 0.25)])
        x[i:] += y
        out["bike_shift"].append(norm(lp(np.tanh(x * 1.3), 5200), -4))
    # unburnt gas going off in the hot pipe when the throttle shuts
    out["bike_pop"] = []
    for k in range(6):
        n = int(rng.uniform(0.16, 0.30) * SR)
        t = np.arange(n) / SR
        a = rng.uniform(0.0008, 0.0022)
        x = (t / a) * np.exp(1 - t / a) * 1.6 + rng.normal(0, 1, n) * np.exp(-t / 0.010) * 0.8
        D = int(2 * rng.uniform(0.9, 1.5) / 430.0 * SR)
        q = np.zeros(D + 1)
        q[0], q[D] = 1.0, 0.68
        x = lfilter([1.0], q, x)
        x = lp(np.tanh((x + bp(x, 210, 120) * 1.5) * 1.2), rng.uniform(1800, 4200))
        x *= np.minimum(1, (n - np.arange(n)) / (0.04 * SR))
        out["bike_pop"].append(norm(x, -4 - k * 0.8))
    # kickstand: spring and steel
    out["bike_stand"] = []
    for k in range(2):
        n = int(0.35 * SR)
        x = ping(n, [(520, 0.02, 0.6), (1650, 0.03, 0.5), (3300, 0.02, 0.35), (4700, 0.015, 0.2), (130, 0.03, 0.8)])
        i = int(0.09 * SR)
        x[i:] += 0.5 * ping(n - i, [(2300, 0.05, 0.4), (3700, 0.04, 0.3)])
        out["bike_stand"].append(norm(x, -8))
    # starter motor, two compressions, then it catches and settles
    out["bike_start"] = []
    for k, name in enumerate(("twin", "vtwin")):
        n = int(0.75 * SR)
        t = np.arange(n) / SR
        f = 210 + 25 * np.sign(np.sin(2 * np.pi * 7.5 * t)) * np.exp(-t) + 40 * t
        ph = 2 * np.pi * np.cumsum(f) / SR
        whirr = np.tanh(1.5 * (np.sin(ph) + 0.6 * np.sin(3 * ph) + 0.4 * np.sin(7 * ph))) * (0.6 + 0.4 * np.abs(np.sin(2 * np.pi * 7.5 * t)))
        whirr = bp(whirr, 1500, 2600) + 0.3 * bp(rng.normal(0, 1, n), 3000, 2500)
        whirr *= np.minimum(1, t / 0.02)
        e = ENGINES[name]
        run, _ = engine(e, e["idle"] * 2.1, True)
        run2, _ = engine(e, e["idle"] * 1.15, True)
        m = int(1.1 * SR)
        fade = np.linspace(0, 1, m)
        tail = run[:m] * (1 - fade) + run2[:m] * fade
        tail *= np.minimum(1, np.arange(m) / (0.05 * SR)) * np.minimum(1, (m - np.arange(m)) / (0.45 * SR))
        x = np.concatenate([norm(whirr, -13), np.zeros(m - int(0.12 * SR))])
        x[-m:] += tail * 1.6
        out["bike_start"].append(norm(x, -3))
    # it coughs and dies
    parts = []
    for rpm, a in ((950, 1.0), (700, 0.8), (480, 0.7), (300, 0.45)):
        r, _ = engine(ENGINES["vtwin"], max(rpm, 260), False)
        parts.append(r[: int(120.0 / rpm * SR * 0.9)] * a)
    x = np.concatenate(parts)
    x *= np.linspace(1, 0.15, len(x))
    x = np.concatenate([x, 0.12 * ping(int(0.3 * SR), [(90, 0.05, 1), (700, 0.03, 0.4)])])
    out["bike_stall"] = [norm(x, -5)]
    # down: the blow, plastic breaks, metal scrapes and tumbles
    out["bike_crash"] = []
    for k in range(3):
        n = int(rng.uniform(1.7, 2.3) * SR)
        t = np.arange(n) / SR
        x = 1.6 * np.sin(2 * np.pi * (58 - 12 * t) * t) * np.exp(-t / 0.09) + bp(rng.normal(0, 1, n), 700, 900) * np.exp(-t / 0.05) * 3
        grind = bp(rng.normal(0, 1, n), 2300, 2600) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 9 * t + 3 * np.sin(7 * t)))) + 0.6 * bp(np.sign(np.sin(2 * np.pi * 173 * t + 5 * np.sin(11 * t))), 1900, 1500)
        x += 0.9 * grind * np.clip((t - 0.06) / 0.05, 0, 1) * np.exp(-t / 0.55)
        for _ in range(7):
            i = int(abs(rng.normal(0.35, 0.35)) * SR)
            if i < n - 2000:
                f0 = rng.uniform(420, 1500)
                x[i:] += rng.uniform(0.3, 0.9) * ping(n - i, [(f0, 0.10, 0.5), (f0 * 2.76, 0.07, 0.35), (f0 * 5.4, 0.03, 0.2), (110, 0.03, 0.6)])
        for _ in range(26):
            i = int(rng.exponential(0.22) * SR) + 200
            m = int(0.01 * SR)
            if i < n - m:
                x[i:i + m] += rng.uniform(0.2, 0.8) * hp(rng.normal(0, 1, m), 2500) * np.exp(-np.arange(m) / 90)
        x *= np.minimum(1, (n - np.arange(n)) / (0.3 * SR))
        out["bike_crash"].append(norm(np.tanh(x * 0.9), -1))
    # refuel: the can glugs into the tank
    n = int(2.0 * SR)
    x = 0.05 * bp(rng.normal(0, 1, n), 1800, 1800)
    at = 0.06
    while at < 1.75:
        i, m = int(at * SR), int(0.14 * SR)
        tt = np.arange(m) / SR
        f = rng.uniform(170, 260)
        x[i:i + m] += rng.uniform(0.6, 1.0) * np.sin(2 * np.pi * (f + 900 * tt) * tt) * np.exp(-tt / 0.045) + 0.25 * bp(rng.normal(0, 1, m), 900, 900) * np.exp(-tt / 0.03)
        at += rng.uniform(0.13, 0.21)
    out["bike_refuel"] = [norm(x * np.minimum(1, (n - np.arange(n)) / (0.15 * SR)), -6)]
    return out


def main():
    check = "--check" in sys.argv
    meta = {}
    old = os.path.join(ROOT, "assets/audio/bike_engine")
    if os.path.isdir(old):
        for f in os.listdir(old):
            os.remove(os.path.join(old, f))
    for name, e in ENGINES.items():
        meta[name] = {}
        for band, k in BANDS:
            rpm = e["idle"] if band == "idle" else e["red"] * k
            for on in (True, False):
                x, real = engine(e, rpm, on)
                encode(x, os.path.join(old, "%s_%s_%s.ogg" % (name, band, "on" if on else "off")))
                if check:
                    S = np.abs(np.fft.rfft(x)) ** 2
                    f = np.fft.rfftfreq(len(x), 1 / SR)
                    share = [S[(f >= a) & (f < b)].sum() / S.sum() for a, b in ((20, 120), (120, 500), (500, 2000), (2000, 12000))]
                    print("%-8s %-4s %-3s %6.0f rpm rms %5.1f dB peak %5.1f join %.3f | <120 %2.0f%% <500 %2.0f%% <2k %2.0f%% <12k %2.0f%%" % (name, band, "on" if on else "off", real, 20 * np.log10(np.sqrt((x ** 2).mean())),
                          20 * np.log10(np.abs(x).max()), abs(x[0] - x[-1]) / (np.abs(np.diff(x)).max() + 1e-9), *[100 * v for v in share]))
            meta[name][band] = round(real, 1)
    note = ("Written by tools/audio/build_bike_sounds.py (D-083, D-223): the rpm each engine loop in assets/audio/bike_engine/<engine>_<band>_<on|off>.ogg was made at. "
            "BikeSound plays each loop at pitch rpm / this rpm, crossfades the bands by revs and on / off by the throttle.")
    with open(os.path.join(ROOT, "data/audio/bike_engines.json"), "w") as f:
        json.dump({"note": note, "engines": meta}, f, indent="\t")
        f.write("\n")
    for k, x in loops().items():
        encode(x, os.path.join(ROOT, "assets/audio/bike_loop", k + ".ogg"))
    for ev, takes in events().items():
        d = os.path.join(ROOT, "assets/audio", ev)
        if os.path.isdir(d):
            for f in os.listdir(d):
                os.remove(os.path.join(d, f))
        for i, x in enumerate(takes):
            encode(x, os.path.join(d, "%s_%d.ogg" % (ev, i + 1)))
    print("bike sounds written")


main()
