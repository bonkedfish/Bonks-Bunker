# tools/audio/bike_sound_preview.py (D-223) - mixes a listening sample of every motorcycle engine out of the game's own loops the way BikeSound does (bands by revs, on / off by
# the throttle, pops), without the game: idle, two blips, three gears flat out, shut off, down to idle. Usage: python3 bike_sound_preview.py <project root> <out.mp3>
# Needs numpy + ffmpeg. Prints how even the loudness is over the revs. Depends on: assets/audio/bike_engine, bike_pop, bike_shift, data/audio/bike_engines.json.
import json, os, subprocess, sys
import numpy as np

ROOT, OUT = sys.argv[1], sys.argv[2]
SR = 44100
rng = np.random.default_rng(1)


def read(p):
    return np.frombuffer(subprocess.run(["ffmpeg", "-v", "quiet", "-i", os.path.join(ROOT, "assets/audio", p), "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"], capture_output=True).stdout, np.float32).astype(float)


meta = json.load(open(os.path.join(ROOT, "data/audio/bike_engines.json")))["engines"]
BANDS = ["idle", "low", "mid", "high"]
RED = {"single": 10500, "twin": 9000, "inline4": 14500, "vtwin": 6500, "bigtwin": 5800, "boxer": 7200}
out = []
for e, revs in meta.items():
    red, idle = RED[e], revs["idle"]
    k = [(0, idle, 0), (1.6, idle, 0), (1.7, idle, 1), (2.0, red * 0.6, 1), (2.05, red * 0.6, 0), (2.7, idle * 1.1, 0), (3.0, idle * 1.1, 1), (3.35, red * 0.7, 1), (3.4, red * 0.7, 0), (4.2, idle, 0),
         (4.6, idle * 1.3, 1), (7.0, red * 0.96, 1), (7.05, red * 0.96, 0), (7.3, red * 0.62, 0), (7.35, red * 0.62, 1), (9.4, red * 0.95, 1), (9.45, red * 0.95, 0), (9.7, red * 0.68, 0), (9.75, red * 0.68, 1), (12.0, red * 0.9, 1),
         (12.05, red * 0.9, 0), (14.5, red * 0.3, 0), (15.5, idle, 0), (16.5, idle, 0)]
    t = np.arange(int(16.5 * SR)) / SR
    rpm = np.interp(t, [a for a, _, _ in k], [b for _, b, _ in k])
    load = np.interp(t, [a for a, _, _ in k], [c for _, _, c in k])
    x = np.zeros(len(t))
    lr = np.log(rpm)
    b = [np.log(revs[q]) for q in BANDS]
    for i, q in enumerate(BANDS):
        up = np.ones(len(t)) if i == 0 else np.clip((lr - b[i - 1]) / (b[i] - b[i - 1]), 0, 1)
        dn = np.ones(len(t)) if i == 3 else np.clip((b[i + 1] - lr) / (b[i + 1] - b[i]), 0, 1)
        w = np.sin(np.where(lr <= b[i], up, dn) * np.pi / 2)
        pos = np.cumsum(rpm / revs[q])
        push = np.clip((load - 0.02) / 0.43, 0, 1)
        push = push * push * (3 - 2 * push)
        for g, m in (("on", np.sin(push * np.pi / 2) * 10 ** (load * 2 / 20)), ("off", np.cos(push * np.pi / 2))):
            s = read("bike_engine/%s_%s_%s.ogg" % (e, q, g))
            p = pos % (len(s) - 1)
            j = p.astype(int)
            x += (s[j] * (1 - p + j) + s[j + 1] * (p - j)) * w * m
    flat = [20 * np.log10(np.sqrt((x[(t > a) & (t < a + 0.25)] ** 2).mean())) for a in np.arange(4.7, 6.8, 0.25)]
    print("%-8s loudness while pulling through 1st: %.1f .. %.1f dB" % (e, min(flat), max(flat)))
    for a in (7.1, 9.5):
        s = read("bike_shift/bike_shift_%d.ogg" % rng.integers(1, 5))
        x[int(a * SR):int(a * SR) + len(s)] += s * 0.35
    a = 12.15
    for _ in range(4):
        s = read("bike_pop/bike_pop_%d.ogg" % rng.integers(1, 7))
        x[int(a * SR):int(a * SR) + len(s)] += s * rng.uniform(0.3, 0.7)
        a += rng.uniform(0.06, 0.25)
    out += [x, np.zeros(int(0.7 * SR))]
y = np.concatenate(out)
y = np.tanh(y * 1.3) * 0.9
subprocess.run(["ffmpeg", "-v", "quiet", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-b:a", "128k", OUT], input=y.astype(np.float32).tobytes(), check=True)
