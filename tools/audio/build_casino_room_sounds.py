# D-216 the sound of the Golden Loper, all synthesised here (CC0, ours): casino_piano (an original swing tune, 32 bars at 116, seamless; its notes go to
# data/casino/piano_notes.json so the keys move with it), casino_murmur (a room of people talking, no words), casino_slots (the slot floor, all in C like real ones),
# casino_neon (buzz), and one-shots: casino_glass, casino_riffle, casino_coins, casino_jackpot, casino_jackpot_far, casino_wheel_tick.
# Usage: python3 build_casino_room_sounds.py <project dir> [name ...]. Depends on: numpy, scipy, ffmpeg (libvorbis).
import sys, os, json, subprocess, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve, lfilter
P = sys.argv[1]; ONLY = sys.argv[2:]; SR = 44100
rng = np.random.default_rng(1961)

def save(name, x, idx=0, peak=0.8, q=4):
    d = os.path.join(P, "assets/audio", name); os.makedirs(d, exist_ok=True); x = np.asarray(x, float); x = x / max(1e-9, np.abs(x).max()) * peak
    tmp = "/tmp/%s_%d.wav" % (name, idx)
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())
    out = os.path.join(d, "%s_%d.ogg" % (name, idx)); subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(q), out], check=True); os.remove(tmp)
    rms = 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9); print("%-22s %d  %5.1f s  peak %.2f  rms %5.1f dB  %d kB" % (name, idx, len(x) / SR, np.abs(x).max(), rms, os.path.getsize(out) // 1024))

def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo, hi], "bandpass", fs=SR, output="sos"), x)
def lp(x, f, o=2): return sosfilt(butter(o, f, "low", fs=SR, output="sos"), x)
def hp(x, f, o=2): return sosfilt(butter(o, f, "high", fs=SR, output="sos"), x)
def room(x, sec=0.9, mix=0.25, dark=3500, loop=False):
    n = int(sec * 1.6 * SR); ir = lp(rng.normal(0, 1, n), dark) * np.exp(-np.arange(n) / SR / sec * 4.6); ir[:int(.012 * SR)] *= 0.2; ir /= np.sqrt(np.sum(ir ** 2))
    w = fftconvolve(x, ir)
    if loop: t = w[len(x):]; w = w[:len(x)]; w[:len(t)] += t
    else: x = np.r_[x, np.zeros(n - 1)]
    return x * (1 - mix * 0.5) + w * mix
def add(o, s, t, wrap=True):
    i = int(t * SR); n = len(o)
    if wrap:
        idx = (i + np.arange(len(s))) % n; np.add.at(o, idx, s)
    else:
        m = min(len(s), n - i); o[i:i + m] += s[:m]

def piano_note(m, vel, dur):
    f = 440 * 2 ** ((m - 69) / 12); n = int(min(dur + 0.5, 4.0) * SR); t = np.arange(n) / SR; o = np.zeros(n); B = 0.00025 * 2 ** ((m - 60) / 14)
    for k in range(1, min(26, int(9000 / f)) + 1):
        fk = f * k * np.sqrt(1 + B * k * k); a = np.exp(-k * (0.36 - 0.16 * vel)) * (0.35 if k % 8 == 0 else 1.0) / (1 + 0.02 * k); d = (2.4 * 2 ** (-(m - 48) / 17)) / (1 + 0.24 * k)
        for det in (-0.35, 0.4): o += a * np.sin(2 * np.pi * fk * 2 ** (det / 1200) * t + rng.random() * 0.6) * (0.75 * np.exp(-t / (d * 0.35)) + 0.25 * np.exp(-t / d))
    h = bp(rng.normal(0, 1, n), 700, 3200) * np.exp(-t / 0.007) * 0.55; o = o * np.minimum(1, t / 0.0025) + h
    off = int(dur * SR); e = np.ones(n); e[off:] = np.exp(-np.arange(n - off) / SR / 0.07); return o * e * vel ** 1.5 * (1.0 if m < 60 else 1.25)

def bass_note(m, vel, dur):
    f = 440 * 2 ** ((m - 69) / 12); n = int(dur * SR); t = np.arange(n) / SR; o = sum(np.exp(-k * 0.75) * np.sin(2 * np.pi * f * k * t) * np.exp(-t * (1.6 + 0.9 * k)) for k in range(1, 9))
    return (o * np.minimum(1, t / 0.008) + lp(rng.normal(0, 1, n), 900) * np.exp(-t / 0.02) * 0.25) * vel * np.minimum(1, (n - np.arange(n)) / 1500)

def piano():
    bpm = 116; beat = 60 / bpm; bars = 32; N = int(round(bars * 4 * beat * SR)); o = np.zeros(N); b = np.zeros(N); dr = np.zeros(N); notes = []; r = np.random.default_rng(30)
    # A A' B A'' in F, our own changes. (root, quality)
    Q = {"6": (0, 4, 7, 9), "7": (0, 4, 10, 14), "m7": (0, 3, 7, 10), "maj": (0, 4, 7, 11), "o": (0, 3, 6, 9)}
    A = [(5, "6"), (2, "7"), (7, "m7"), (0, "7"), (5, "6"), (10, "7"), (5, "6"), (0, "7")]; A2 = A[:6] + [(0, "7"), (5, "6")]; Bp = [(9, "m7"), (2, "7"), (7, "m7"), (0, "7"), (10, "maj"), (11, "o"), (7, "7"), (0, "7")]
    ch = A + A2 + Bp + A2; sw = lambda x: (np.floor(x) + (0.0 if x % 1 < .25 else 0.64)) * beat
    motif = [[(0, 9, 1), (1, 7, .5), (1.5, 9, .5), (2, 12, 1.5)], [(0.5, 10, .5), (1, 9, .5), (1.5, 6, .5), (2, 2, 1)], [(0, 10, .5), (.5, 9, .5), (1, 10, .5), (1.5, 14, 1.5)], [(0.5, 12, .5), (1, 10, .5), (1.5, 7, .5), (2, 4, 1), (3.5, 12, .5)]]
    for i, (root, q) in enumerate(ch):
        t0 = i * 4; iv = Q[q]; ro = 36 + root - (12 if root > 7 else 0) + 5 - 5
        for k, (bt, m, v) in enumerate(((0, ro, .85), (1, ro + 12 + iv[1], .5), (2, ro + (7 if q != "o" else 6), .75), (3, ro + 12 + iv[1], .5))):
            if k % 2 == 0:
                for mm in (m, m + 12) if i % 4 != 3 else (m,): add(o, piano_note(mm, v * 0.62, beat * 0.9), (t0 + bt) * beat); notes.append([(t0 + bt) * beat, mm, beat * 0.9])
                add(b, bass_note(m, v, beat * 1.7), (t0 + bt) * beat + 0.004)
            else:
                for j in iv[1:]: add(o, piano_note(ro + 24 + j - (12 if ro + 24 + j > 66 else 0), v * 0.62, beat * 0.42), (t0 + bt) * beat + 0.004 * j / 4); notes.append([(t0 + bt) * beat, ro + 24 + j - (12 if ro + 24 + j > 66 else 0), beat * .42])
        ph = i % 8; line = motif[i % 4] if (i // 8) != 2 else [(x + 0.5 if x < 3 else x, d - 2, l) for x, d, l in motif[(i + 2) % 4]]
        scale = np.array([0, 2, 4, 5, 7, 9, 10 if q in ("7", "m7") else 11]) + 5; chord = (np.array(iv) + root) % 12
        if ph in (6, 7) and r.random() < 0.8: line = [(x / 2 + (ph == 6) * 0.5, 12 - 2 * n + (n % 3), .5) for n, x in enumerate(range(0, 6))]
        for x, dgr, l in line:
            if r.random() < 0.07: continue
            m = 65 + dgr
            if x % 1 == 0 and m % 12 not in chord: m += min((c - m) % 12 if (c - m) % 12 <= 6 else (c - m) % 12 - 12 for c in chord) if False else sorted(((c - m) % 12 if (c - m) % 12 <= 6 else (c - m) % 12 - 12 for c in chord), key=abs)[0]
            elif m % 12 not in (scale % 12): m -= 1
            t = t0 * beat + sw(x) + r.normal(0, 0.006); v = 0.62 + 0.18 * r.random(); add(o, piano_note(m, v, l * beat * 0.95), t); notes.append([max(t, 0), m, l * beat * .95])
            if r.random() < 0.22: add(o, piano_note(m + 12, v * 0.6, l * beat * .8), t + 0.012); notes.append([max(t, 0), m + 12, l * beat * .8])
            if r.random() < 0.15: add(o, piano_note(m - 1, v * 0.45, 0.06), t - 0.055)
        for k in range(4):   # brushes, barely
            n = int(.22 * SR); s = hp(rng.normal(0, 1, n), 3000) * np.sin(np.pi * np.arange(n) / n) ** 2 * (0.5 if k % 2 == 0 else 1.0); add(dr, s, (t0 + k) * beat)
    x = o / np.abs(o).max() + 0.42 * b / np.abs(b).max() + 0.045 * dr / np.abs(dr).max(); t = np.arange(N) / SR
    x = np.tanh(x * 1.15); x = room(x, 0.8, 0.24, 4200, True); x = hp(np.tile(x, 2), 45)[N:]; save("casino_piano", x, 0, 0.85, 5)
    notes.sort(); json.dump({"note": "D-216 the notes of assets/audio/casino_piano (written by tools/audio/build_casino_room_sounds.py): [start s, midi note, seconds]; casino_room.gd moves the keys and the stage light with them.",
        "seconds": round(N / SR, 4), "beat_s": round(beat, 5), "notes": [[round(float(a), 3), int(m), round(float(l), 3)] for a, m, l in notes]}, open(os.path.join(P, "data/casino/piano_notes.json"), "w"))

VOW = [(730, 1090, 2440), (570, 840, 2410), (300, 870, 2240), (530, 1840, 2480), (390, 1990, 2550), (640, 1190, 2390), (490, 1350, 1690), (270, 2290, 3010)]
def talker(sec, f0, r, busy):
    """somebody talking: glottal pulses through moving formants, in phrases with pauses; no words"""
    n = int(sec * SR); out = np.zeros(n); t = r.random() * 3
    while t < sec - 0.4:
        ph = 0.8 + r.random() * 2.6; base = f0 * r.uniform(0.92, 1.12); tt = 0.0
        while tt < ph and t + tt < sec - 0.3:
            d = r.uniform(0.09, 0.24); m = int(d * SR); a = np.linspace(0, 1, m); f = base * (1.12 - 0.22 * tt / ph + 0.10 * r.normal() * a); p = np.cumsum(f) / SR; g = 2 * (p % 1) - 1; g = lp(g, 2600, 1) + r.normal(0, 0.05, m)
            v = VOW[r.integers(8)]; k = 1.0 if f0 < 150 else 1.17; s = sum(w * bp(g, max(80, F * k * .9), F * k * 1.1, 1) for F, w in zip(v, (1.0, 0.55, 0.22))); s *= np.sin(np.pi * a) ** 0.6 * r.uniform(0.5, 1.0); i = int((t + tt) * SR); out[i:i + m] += s
            if r.random() < 0.4: c = int(0.05 * SR); q = hp(r.normal(0, 1, c), 2500) * np.sin(np.pi * np.arange(c) / c) * 0.05; j = min(i + m, n - c); out[j:j + c] += q
            tt += d * r.uniform(0.85, 1.25)
        t += ph + (r.exponential(2.2) if r.random() < busy else r.exponential(6))
    return out

def murmur():
    for idx, (cnt, sec, busy, seed) in enumerate(((26, 23.0, 0.75, 1), (15, 19.0, 0.5, 2))):
        r = np.random.default_rng(seed); n = int(sec * SR); x = np.zeros(n)
        for k in range(cnt):
            v = talker(sec, r.uniform(92, 135) if k % 2 else r.uniform(165, 225), r, busy); dist = r.uniform(0.15, 1.0) ** 1.5; v = lp(v, 900 + 3000 * dist, 1) * (0.2 + dist); x += np.roll(v, r.integers(n))
        for k in range(3 if idx == 0 else 2):   # a laugh now and then, far back
            t = r.uniform(1, sec - 3); f = r.uniform(150, 260)
            for j in range(r.integers(5, 9)):
                m = int(.10 * SR); a = np.arange(m) / SR; p = np.cumsum(np.full(m, f * (1.25 - 0.05 * j))) / SR; s = lp(2 * (p % 1) - 1, 2400, 1); s = bp(s, 600, 1000, 1) + 0.5 * bp(s, 1200, 1800, 1); add(x, lp(s, 1800) * np.sin(np.pi * np.arange(m) / m) * 0.9, t + j * 0.165)
        x = room(x, 0.9, 0.55, 2600, True); save("casino_murmur", x, idx, 0.6, 3)

def blip(f, d, kind):
    n = int(d * SR); t = np.arange(n) / SR; e = np.minimum(1, t / .004) * np.exp(-t / d * 3.5)
    if kind == 0: return np.sin(2 * np.pi * f * t + 1.6 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t * 9)) * e
    if kind == 1: return np.tanh(3 * np.sin(2 * np.pi * f * t)) * e * 0.45
    if kind == 2: return (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 6) + 0.25 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 12)) * e
    return np.sin(2 * np.pi * f * (1 + 0.006 * np.sin(2 * np.pi * 6 * t)) * t) * e

def slots():
    for idx in range(2):
        r = np.random.default_rng(70 + idx); sec = 26.0 + idx * 5; x = np.zeros(int(sec * SR)); C = np.array([0, 4, 7, 9, 12, 14, 16, 19, 24])
        for k in range(95 + idx * 25):
            t = r.uniform(0, sec); kind = r.integers(4); g = r.uniform(0.18, 0.62) ** 2.0; base = 60 + 12 * r.integers(0, 2); mode = r.integers(5)
            if mode == 0: seq = [(i * 0.09, C[i % 9]) for i in range(r.integers(6, 12))]
            elif mode == 1: seq = [(i * 0.13, C[[0, 2, 4, 2][i % 4]]) for i in range(r.integers(8, 16))]
            elif mode == 2: seq = [(i * 0.16 + (i % 2) * 0.03, C[r.integers(9)]) for i in range(r.integers(6, 10))]
            elif mode == 3: seq = [(i * 0.07, 12) for i in range(r.integers(10, 26))]     # credits ticking up
            else: seq = [(0, 0), (.22, 4), (.44, 7), (.66, 12), (.66, 16), (.66, 19)]
            f = r.uniform(900, 6000); s = np.zeros(int((seq[-1][0] + 1.0) * SR))
            for a, m in seq: add(s, blip(440 * 2 ** ((base + m - 69) / 12), 0.5 if mode in (0, 4) else 0.16, kind), a, False)
            add(x, lp(s, f, 1) * g, t)
        for k in range(22):  # reels thudding to a stop
            t = r.uniform(0, sec); g = r.uniform(.1, .4)
            for j in range(3): n = int(.08 * SR); q = np.arange(n) / SR; add(x, (np.sin(2 * np.pi * 150 * q) + lp(r.normal(0, 1, n), 1800) * .7) * np.exp(-q / .014) * g, t + j * 0.42)
        save("casino_slots", room(x, 1.0, 0.45, 3500, True), idx, 0.6, 3)

def neon():
    n = int(4 * SR); t = np.arange(n) / SR; x = sum(np.sin(2 * np.pi * 120 * k * t) * a for k, a in ((1, .5), (2, .3), (3, .35), (5, .2), (9, .12), (15, .06))) * (1 + .15 * np.sin(2 * np.pi * .5 * t)); nz = np.fft.irfft(np.fft.rfft(rng.normal(0, 1, n)) * (np.abs(np.fft.rfftfreq(n, 1 / SR) - 4200) < 1600), n); save("casino_neon", x + nz * .5, 0, 0.5, 3)

def ping(fs, d, n): t = np.arange(n) / SR; return sum(a * np.sin(2 * np.pi * f * t + rng.random() * 6) * np.exp(-t / (d / (1 + i * .6))) for i, (f, a) in enumerate(fs))
def shots():
    for i in range(5):
        n = int(.9 * SR); f = rng.uniform(2100, 3600); x = ping([(f, 1), (f * 1.52, .6), (f * 2.31, .4), (f * 3.4, .2)], .16, n) + hp(rng.normal(0, 1, n), 5000) * np.exp(-np.arange(n) / SR / .003) * .5
        if i in (1, 3): y = np.zeros(n); y[int(.09 * SR):] = x[:n - int(.09 * SR)] * .6; x = x + y
        if i == 4:      # ice
            x = np.zeros(n)
            for k in range(6): add(x, ping([(rng.uniform(2600, 5200), 1), (rng.uniform(5200, 7800), .5)], .03, int(.15 * SR)) * rng.uniform(.3, 1), .06 * k + rng.uniform(0, .03), False)
        save("casino_glass", room(x, .5, .2), i, .6)
    def clay(g=1): n = int(.05 * SR); t = np.arange(n) / SR; f = rng.uniform(3000, 4300); return (np.sin(2 * np.pi * f * t) * .5 + np.sin(2 * np.pi * f * 1.62 * t) * .35 + rng.normal(0, 1, n) * .45) * np.exp(-t / .0045) * g
    for i in range(3):  # two stacks riffled into one
        x = np.zeros(int(1.5 * SR)); t = 0.05
        for k in range(18 + 3 * i): add(x, clay(rng.uniform(.5, 1)), t, False); t += .021 + .012 * abs(np.sin(k * .5)) + rng.uniform(0, .008)
        t += .16
        for k in range(3): add(x, clay(1.2), t + .05 * k, False)
        save("casino_riffle", x, i, .6)
    for i in range(2):  # a tray filling
        d = 3.2 + i * 1.5; x = np.zeros(int((d + .8) * SR)); t = 0.0
        while t < d: f = rng.uniform(2400, 5600); add(x, ping([(f, 1), (f * 1.47, .7), (f * 2.09, .5), (f * 2.9, .3)], .05, int(.25 * SR)) * rng.uniform(.3, 1), t, False); t += rng.exponential(.045) + .012
        n = len(x); x += bp(rng.normal(0, 1, n), 300, 900) * .05 * (np.arange(n) < d * SR); save("casino_coins", room(x, .5, .2), i, .7)
    n = int(5.4 * SR); x = np.zeros(n)
    for k in range(44): add(x, ping([(1244, 1), (2520, .7), (3890, .5), (5400, .3)], .28, int(.5 * SR)) * .6, k * .082, False)
    for k, m in enumerate([60, 64, 67, 72, 76, 79, 84, 79, 84, 88, 91, 96] * 2): add(x, blip(440 * 2 ** ((m - 69) / 12), .4, 1) * .9, k * .15, False)
    save("casino_jackpot", room(x, .8, .3), 0, .8); y = lp(x, 1700, 2); save("casino_jackpot_far", room(y, 1.8, .9, 1800), 0, .5, 3)
    for i in range(2): n = int(.09 * SR); t = np.arange(n) / SR; save("casino_wheel_tick", (np.sin(2 * np.pi * (900 + 120 * i) * t) + .6 * np.sin(2 * np.pi * 2300 * t) + rng.normal(0, .4, n)) * np.exp(-t / .009), i, .6)

ALL = dict(piano=piano, murmur=murmur, slots=slots, neon=neon, shots=shots)
for k in (ONLY or ALL): ALL[k]()
