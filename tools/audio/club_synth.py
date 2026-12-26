# club_synth - D-216 the instruments and effects behind the club music (build_club_tracks.py): drums, basses, chords, plucks,
# electric piano, brass, voices, plus reverb, delay, sidechain, sweeping filters and the loudness master. Everything is
# computed here from oscillators and noise (no samples, no real songs). Mono one-shots are float arrays; a Mix is stereo.
# Depends on: numpy, scipy.
import numpy as np
from scipy.signal import butter, sosfilt, sosfilt_zi, fftconvolve

SR = 44100
rng = np.random.default_rng(216)


def T(s):
    return np.arange(int(SR * s)) / SR


def hz(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def filt(x, kind, f, order=2):
    return sosfilt(butter(order, np.clip(np.asarray(f, float) / (SR / 2), 1e-5, 0.98), kind, output="sos"), x, axis=0)


def sweep_lp(x, cut, res=0.0):
    """Low-pass whose cutoff follows `cut` (Hz per sample or per block of 256); res adds a peak at the cutoff."""
    n = len(x); B = 256
    out = np.empty_like(x); z = None
    k = np.arange(0, n, B)
    cuts = np.interp(k, np.linspace(0, n, len(cut)), cut)
    cur = None; sos = None
    for i, c in zip(k, cuts):
        q = round(float(np.clip(c, 40, 17000)) / 4) * 4
        if q != cur:
            sos = butter(2, q / (SR / 2), "low", output="sos"); cur = q
        if z is None:
            z = sosfilt_zi(sos)
            z = z[:, :, None] * x[0] if x.ndim == 2 else z * x[0]
        out[i:i + B], z = sosfilt(sos, x[i:i + B], axis=0, zi=z)
    if res > 0:
        out = out + res * (out - filt(out, "low", 300))
    return out


def sat(x, d=1.5):
    return np.tanh(x * d) / np.tanh(d)


def adsr(n, a, d, s, r):
    e = np.ones(n) * s
    na, nd, nr = int(a * SR) + 1, int(d * SR) + 1, int(r * SR) + 1
    e[:na] = np.linspace(0, 1, na)[:n]
    m = min(nd, max(0, n - na)); e[na:na + m] = np.linspace(1, s, nd)[:m]
    nr = min(nr, n); e[-nr:] *= np.linspace(1, 0, nr) ** 1.5
    return e


def saw(f, t, ph=0.0):
    """Band-limited saw (polyBLEP); f may be an array."""
    f = np.broadcast_to(f, t.shape)
    p = (ph + np.cumsum(f) / SR) % 1.0
    dt = f / SR
    y = 2 * p - 1
    a = p < dt; b = p > 1 - dt
    u = p[a] / dt[a]; y[a] -= u + u - u * u - 1
    u = (p[b] - 1) / dt[b]; y[b] -= u * u + u + u + 1
    return y


def square(f, t, w=0.5, ph=0.0):
    return 0.5 * (saw(f, t, ph) - saw(f, t, ph + w))


# --- drums ------------------------------------------------------------------------------------------------
def kick(f0=48, punch=190, dec=0.22, click=0.5, drive=2.0, length=0.45):
    t = T(length)
    f = f0 + punch * np.exp(-t / 0.018) + 60 * np.exp(-t / 0.06)
    b = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / dec) * np.minimum(1, (length - t) / 0.05)
    c = filt(rng.normal(0, 1, t.size), "band", [2500, 7000]) * np.exp(-t / 0.004) * click
    return sat(b * 1.1 + c, drive)


def clap(tail=0.11, bright=1.0):
    t = T(0.35)
    n = filt(rng.normal(0, 1, t.size), "band", [900, 6500 * bright])
    e = sum(np.exp(-np.clip(t - d, 0, None) / 0.007) * (t >= d) for d in (0, 0.010, 0.021, 0.031)) + 0.8 * np.exp(-np.clip(t - 0.031, 0, None) / tail) * (t >= 0.031)
    return sat(n * e * 0.9, 1.3)


def snare(f=185, tail=0.13, snap=1.0):
    t = T(0.4)
    b = (np.sin(2 * np.pi * np.cumsum(f + 120 * np.exp(-t / 0.01)) / SR) + 0.5 * np.sin(2 * np.pi * f * 1.62 * t)) * np.exp(-t / 0.07)
    n = filt(rng.normal(0, 1, t.size), "high", 1800) * np.exp(-t / tail) * snap
    return sat(b * 0.8 + n * 0.55, 1.6)


def rim():
    t = T(0.09)
    return (np.sin(2 * np.pi * 1720 * t) + 0.6 * np.sin(2 * np.pi * 1130 * t)) * np.exp(-t / 0.012) * 0.7


def snap():
    t = T(0.25)
    n = filt(rng.normal(0, 1, t.size), "band", [1500, 4200])
    return n * (np.exp(-t / 0.006) + 0.5 * np.exp(-np.clip(t - 0.012, 0, None) / 0.03) * (t > 0.012)) * 1.3


_HAT = None


def hat(dec=0.035, bright=8000):
    t = T(min(0.5, dec * 7 + 0.02))
    x = sum(np.sign(np.sin(2 * np.pi * f * t + p)) for f, p in ((3270, 0), (4531, 1), (5437, 2), (6310, 3), (8112, 4), (9433, 5)))
    x = x * 0.12 + rng.normal(0, 0.5, t.size)
    return filt(x, "high", bright, 3) * np.exp(-t / dec) * np.linspace(1, 0, t.size) ** 0.3


def shaker():
    t = T(0.11)
    return filt(rng.normal(0, 1, t.size), "band", [5000, 12000]) * np.sin(np.pi * np.minimum(1, t / 0.09)) ** 2 * 0.6


def conga(f=220, dec=0.12):
    t = T(0.35)
    return sat(np.sin(2 * np.pi * np.cumsum(f * (1 + 0.25 * np.exp(-t / 0.012))) / SR) * np.exp(-t / dec) + 0.3 * filt(rng.normal(0, 1, t.size), "band", [800, 3000]) * np.exp(-t / 0.008), 1.2)


def cowbell():
    t = T(0.3)
    return filt(square(562, t) + square(845, t), "band", [500, 5000]) * np.exp(-t / 0.07) * 0.6


def crash(dec=0.9):
    t = T(2.6)
    x = rng.normal(0, 1, (t.size, 2))
    m = sum(np.sign(np.sin(2 * np.pi * f * t)) for f in (2110, 3170, 4330, 5870, 7210)) * 0.1
    return filt(x * 0.6 + m[:, None], "high", 4200) * np.exp(-t / dec)[:, None] * 0.55


# --- transitions --------------------------------------------------------------------------------------------
def riser(sec, lo=300, hi=9000):
    n = int(SR * sec); u = np.linspace(0, 1, n)
    x = rng.normal(0, 1, (n, 2))
    y = sweep_lp(x, lo * (hi / lo) ** u) - sweep_lp(x, 0.45 * lo * (hi / lo) ** u)
    f = 180 * 2 ** (u * 2.5)
    tone = saw(f, np.zeros(n)) * 0.18
    return (y * 0.8 + filt(tone, "high", 200)[:, None]) * (u ** 2.0)[:, None]


def impact():
    t = T(2.2)
    b = np.sin(2 * np.pi * np.cumsum(32 + 70 * np.exp(-t / 0.05)) / SR) * np.exp(-t / 0.55)
    n = filt(rng.normal(0, 1, (t.size, 2)), "low", 2600) * np.exp(-t / 0.25)[:, None]
    return sat(b[:, None] * 0.9 + n * 0.45, 1.4)


def downlift(sec=1.6):
    return riser(sec)[::-1] * 0.7


# --- pitched ------------------------------------------------------------------------------------------------
def supersaw(notes, dur, cut=(600, 5200, 0.25), a=0.005, d=0.2, s=0.7, r=0.08, det=0.12, voices=5, env_pow=1.0):
    """Stereo detuned saw chord with a filter envelope (from, peak, decay s)."""
    t = T(dur); out = np.zeros((t.size, 2))
    for m in notes:
        for v in range(voices):
            k = (v - (voices - 1) / 2) / max(1, (voices - 1) / 2)
            x = saw(hz(m + k * det), t, rng.random())
            pan = 0.5 + 0.45 * k * (1 if v % 2 else -1)
            out[:, 0] += x * np.cos(pan * np.pi / 2); out[:, 1] += x * np.sin(pan * np.pi / 2)
    out *= 0.5 / np.sqrt(len(notes) * voices)
    c = cut[0] + (cut[1] - cut[0]) * np.exp(-t / cut[2]) ** env_pow
    return sweep_lp(out, c, 0.15) * adsr(t.size, a, d, s, r)[:, None]


def bass(m, dur, cut=(180, 1400, 0.09), sub=0.8, drive=1.8, kind="saw", glide_from=None, r=0.03):
    t = T(dur)
    f = np.full(t.size, hz(m))
    if glide_from is not None:
        f = hz(m) * 2 ** (((glide_from - m) / 12) * np.exp(-t / 0.035))
    x = saw(f, t, 0.1) if kind == "saw" else square(f, t, 0.38)
    x = x * 0.7 + 0.35 * saw(f * 1.006, t, 0.6)
    x = sweep_lp(x, cut[0] + (cut[1] - cut[0]) * np.exp(-t / cut[2]), 0.3)
    s = np.sin(2 * np.pi * np.cumsum(f if m < 40 else f / 2) / SR)
    return sat(x * 0.7 + s * sub, drive) * adsr(t.size, 0.004, 0.1, 0.85, r)


def b808(m, dur, glide_to=None, glide_at=0.5, drive=2.6):
    t = T(dur)
    f = np.full(t.size, hz(m))
    if glide_to is not None:
        u = np.clip((t / dur - glide_at) / 0.18, 0, 1)
        f = f * 2 ** ((glide_to - m) / 12 * u)
    f = f + 90 * np.exp(-t / 0.014)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR)
    e = np.exp(-t / (0.75 * dur + 0.15)) * np.minimum(1, (dur - t) / 0.03)
    return filt(sat(x * e * 1.2, drive), "low", 2200) + 0.25 * x * e


def epiano(notes, dur, vel=0.8, trem=5.2, r=0.25):
    """FM tine piano, stereo tremolo."""
    t = T(dur + r); out = np.zeros((t.size, 2))
    for i, m in enumerate(notes):
        f = hz(m)
        tine = np.sin(2 * np.pi * f * 14 * t) * np.exp(-t / 0.06) * 0.35 * vel
        mod = np.sin(2 * np.pi * f * t) * (1.6 * vel * np.exp(-t / 0.5) + 0.25)
        x = np.sin(2 * np.pi * f * t + mod + tine) * np.exp(-t / (1.7 * (440 / f) ** 0.35))
        out += x[:, None]
    l = np.sin(2 * np.pi * trem * t) * 0.28
    out *= np.stack([1 + l, 1 - l], 1) * vel / np.sqrt(len(notes)) * 0.75
    return sat(out, 1.3) * np.minimum(1, (dur + r - t) / r)[:, None] * np.minimum(1, t / 0.003)[:, None]


def pluck(m, dur=0.35, cut=(500, 6500, 0.06), kind="sq"):
    t = T(dur)
    x = square(hz(m), t, 0.3) if kind == "sq" else saw(hz(m), t)
    x = x + 0.5 * saw(hz(m + 0.08), t, 0.3)
    return sweep_lp(x, cut[0] + (cut[1] - cut[0]) * np.exp(-t / cut[2]), 0.3) * np.exp(-t / (dur * 0.35)) * np.minimum(1, (dur - t) / 0.02) * 0.5


def bell(m, dur=1.6):
    t = T(dur); f = hz(m)
    x = np.sin(2 * np.pi * f * t + 2.2 * np.exp(-t / 0.35) * np.sin(2 * np.pi * f * 3.01 * t))
    x += 0.4 * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t / 0.4) + 0.2 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t / 0.09)
    return x * np.exp(-t / (dur * 0.28)) * np.minimum(1, (dur - t) / 0.03) * 0.5


def string(m, dur=0.5, damp=0.35, bright=0.7):
    """Karplus-Strong muted guitar / clav."""
    n = int(SR * dur); p = SR / hz(m); L = int(p)
    buf = filt(rng.uniform(-1, 1, L + 8), "low", 3000 + 9000 * bright)[8:]
    out = np.empty(n); k = 0
    cur = buf.copy(); g = 0.5 ** (1.0 / max(1.0, dur * damp * SR / L))
    while k < n:
        m2 = min(L, n - k); out[k:k + m2] = cur[:m2]; k += m2
        cur = g * (0.6 * cur + 0.4 * np.roll(cur, 1))
    return out * np.minimum(1, np.linspace(dur, 0, n) / 0.02) * np.minimum(1, np.linspace(0, dur, n) / 0.001)


def brass(notes, dur):
    t = T(dur); out = np.zeros((t.size, 2))
    for m in notes:
        f = hz(m) * 2 ** ((-0.6 * np.exp(-t / 0.03)) / 12) * (1 + 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(1, t / 0.3))
        for k, d in enumerate((-0.07, 0.05, 0.11)):
            x = saw(f * 2 ** (d / 12), t, rng.random())
            out[:, 0] += x * (0.8 if k != 1 else 0.5); out[:, 1] += x * (0.5 if k != 1 else 0.8)
    e = np.minimum(1, t / 0.035) * (0.65 + 0.35 * np.exp(-t / 0.12))
    return sat(sweep_lp(out * 0.35 / np.sqrt(len(notes)), 500 + 5200 * e * np.exp(-t / 0.9), 0.2) * e[:, None] * np.minimum(1, (dur - t) / 0.05)[:, None], 1.5)


VOW = {"ah": ((800, 1.0, 90), (1200, 0.6, 110), (2600, 0.25, 160)), "oh": ((480, 1.0, 80), (830, 0.6, 90), (2500, 0.12, 160)),
       "ooh": ((330, 1.0, 70), (720, 0.35, 90), (2300, 0.06, 150)), "eh": ((580, 1.0, 80), (1750, 0.5, 120), (2550, 0.25, 160)), "ee": ((300, 1.0, 60), (2250, 0.45, 130), (3000, 0.25, 170))}


def voice(m, dur, v0="ah", v1=None, breath=0.05, vib=0.35, a=0.02, r=0.06, scoop=-1.5):
    """A sung vowel (glottal saw through formants): chops and hooks - wordless on purpose."""
    t = T(dur)
    f = hz(m) * 2 ** ((scoop * np.exp(-t / 0.045) + vib * np.sin(2 * np.pi * 5.4 * t) * np.clip((t - 0.15) / 0.25, 0, 1)) / 12)
    g = filt(saw(f, t), "low", 5000, 1) + 0.5 * filt(saw(f * 1.007, t, 0.4), "low", 5000, 1) + rng.normal(0, breath, t.size)
    def form(v):
        return sum(filt(g, "band", [fr - bw, fr + bw], 1) * am for fr, am, bw in VOW[v])
    y = form(v0)
    if v1:
        u = np.clip(t / dur * 1.6 - 0.2, 0, 1)
        y = y * (1 - u) + form(v1) * u
    return sat(y * adsr(t.size, a, 0.1, 0.85, r) * 1.6, 1.3)


def shout(n=14, v0="eh", v1="ee", dur=0.32, base=50):
    """A crowd of people shouting one syllable ('hey'), stereo."""
    out = np.zeros((int(SR * (dur + 0.12)), 2))
    for _ in range(n):
        x = voice(base + rng.uniform(-4, 14), dur * rng.uniform(0.8, 1.1), v0, v1, 0.25, 0.0, 0.012, 0.1, -3)
        o = int(rng.uniform(0, 0.05) * SR); p = rng.random()
        m = min(x.size, len(out) - o)
        out[o:o + m, 0] += x[:m] * np.cos(p * np.pi / 2); out[o:o + m, 1] += x[:m] * np.sin(p * np.pi / 2)
    return out / np.sqrt(n)


# --- space -------------------------------------------------------------------------------------------------
_IR = {}


def reverb(x, sec=1.6, lo=350, hi=7000, pre=0.015):
    key = (sec, lo, hi, pre)
    if key not in _IR:
        t = T(sec)
        ir = np.random.default_rng(5).normal(0, 1, (t.size, 2)) * np.exp(-t * 6.9 / sec)[:, None]
        ir = filt(filt(ir, "high", lo), "low", hi)
        ir = np.concatenate([np.zeros((int(pre * SR), 2)), ir])
        _IR[key] = ir / np.sqrt((ir ** 2).sum(0))
    ir = _IR[key]
    return np.stack([fftconvolve(x[:, c], ir[:, c])[:len(x)] for c in (0, 1)], 1)


def pingpong(x, sec, fb=0.45, n=6, hp=300, lp=5000):
    out = np.zeros_like(x); d = int(sec * SR); y = filt(filt(x, "high", hp), "low", lp)
    for i in range(1, n + 1):
        if i * d >= len(x): break
        z = y if i % 2 else y[:, ::-1]
        out[i * d:] += z[:-i * d] * fb ** i
    return out


# --- a mix -------------------------------------------------------------------------------------------------
class Mix:
    """Named stereo buses on one grid: put(bus, sound, beat, gain, pan). beats are quarter notes; swing shifts odd 16ths."""

    def __init__(self, bpm, bars, tail=2.5, swing=0.0):
        self.beat = 60.0 / bpm; self.bars = bars; self.swing = swing
        self.n = int(round(SR * self.beat * 4 * bars)); self.total = self.n + int(tail * SR)
        self.bus = {}; self.kicks = []

    def put(self, bus, snd, beat, gain=1.0, pan=0.0):
        b = self.bus.setdefault(bus, np.zeros((self.total, 2)))
        s = beat * 4
        if self.swing and abs(s - round(s)) < 1e-6 and int(round(s)) % 2 == 1:
            beat = beat + self.swing * 0.25
        o = int(round(beat * self.beat * SR))
        if o < 0 or o >= self.total: return
        m = min(len(snd), self.total - o)
        if snd.ndim == 1:
            b[o:o + m, 0] += snd[:m] * gain * min(1, 1 - pan); b[o:o + m, 1] += snd[:m] * gain * min(1, 1 + pan)
        else:
            b[o:o + m] += snd[:m] * gain
        if bus == "kick": self.kicks.append(o)

    def duck(self, depth=0.75, rel=0.22):
        """Sidechain curve: down on every kick, back up over rel seconds."""
        e = np.ones(self.total)
        n = int(rel * SR); c = 1 - depth * (0.5 + 0.5 * np.cos(np.pi * np.linspace(0, 1, n))) ** 1.2
        a = int(0.004 * SR)
        for o in self.kicks:
            m = min(n, self.total - o)
            e[o:o + m] = np.minimum(e[o:o + m], c[:m])
        return filt(e, "low", 80, 1)[:, None]

    def auto(self, pts):
        """Piecewise-linear automation over bars -> one value per sample."""
        x = np.arange(self.total) / (self.beat * 4 * SR)
        return np.interp(x, [p[0] for p in pts], [p[1] for p in pts])


def limiter(x, ceil=0.89, rel=0.09, look=0.004):
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    pk = np.abs(x).max(1)
    g = np.minimum(1.0, ceil / np.maximum(pk, 1e-9))
    L = int(look * SR)
    g = minimum_filter1d(g, 2 * L + 1)
    # release: one-pole up (block of 32 keeps it quick)
    B = 32; gb = g[: len(g) // B * B].reshape(-1, B).min(1); k = np.exp(-B / (rel * SR)); y = np.empty_like(gb); c = 1.0
    for i, v in enumerate(gb):
        c = v if v < c else 1 - (1 - c) * k if 1 - (1 - c) * k < v else v
        y[i] = c
    gs = np.minimum(np.interp(np.arange(len(g)), np.arange(len(y)) * B + B / 2, y), g)
    gs = uniform_filter1d(gs, L)
    return np.clip(x * gs[:, None], -ceil, ceil)


# What a loud club record measures like: level of each third-octave band (Hz: dB, against the 63 Hz band).
TARGET = {31: -4, 40: -1.5, 50: 0, 63: 0, 80: -1, 100: -3, 125: -5, 160: -7, 200: -8, 250: -8.5, 315: -9, 400: -9.5, 500: -10, 630: -10.5, 800: -11, 1000: -11.5,
          1250: -12, 1600: -12.5, 2000: -13, 2500: -13.5, 3150: -14, 4000: -14.5, 5000: -15, 6300: -15.8, 8000: -16.8, 10000: -18.5, 12500: -21, 16000: -26}


def match_eq(x, ref, strength=0.8, lo=-9.0, hi=11.0):
    """Linear-phase EQ that brings the third-octave balance of `ref` (the loudest part) towards TARGET."""
    P = np.abs(np.fft.rfft(ref.mean(1))) ** 2; f = np.fft.rfftfreq(len(ref), 1 / SR)
    c = np.array(list(TARGET)); want = np.array(list(TARGET.values()), float)
    have = np.array([10 * np.log10(P[(f >= k / 1.122) & (f < k * 1.122)].sum() + 1e-12) for k in c])
    g = want - have; g -= np.median(g); g = np.convolve(np.pad(g, 1, "edge"), [.25, .5, .25], "valid") * strength
    g = np.clip(g, lo, hi)
    n = 8192; ff = np.fft.rfftfreq(n, 1 / SR)
    h = np.fft.irfft(10 ** (np.interp(np.log(np.maximum(ff, 1)), np.log(c), g) / 20)); h = np.roll(h, n // 2) * np.hanning(n)
    return np.stack([fftconvolve(x[:, k], h, "full")[n // 2:n // 2 + len(x)] for k in (0, 1)], 1), g


def level_sections(x, sections, bar_n, floor=8.0):
    """Quiet breaks come up so they stay loud in a club: at most `floor` * (1 - energy) dB under the loudest part."""
    r = [20 * np.log10(np.sqrt((x[b * bar_n:(b + n) * bar_n] ** 2).mean()) + 1e-9) for _, b, n, _ in sections]
    top = max(r); g = np.ones(len(x)); at = 0
    for (_, b, n, e), v in zip(sections, r):
        want = top - 1.0 - floor * (1 - e)
        g[b * bar_n:(b + n) * bar_n] = 10 ** (np.clip(want - v, -2, 9) / 20); at = (b + n) * bar_n
    g[at:] = g[at - 1]
    k = int(.03 * SR); g = np.convolve(np.pad(g, (0, k), "edge"), np.ones(k) / k, "full")[k - 1:k - 1 + len(x)]  # moves in the last 30 ms before the bar
    return x * g[:, None]


def master(x, drive_db, sections, bar_n, width=1.25):
    x = filt(x, "high", 27)
    best = max(sections, key=lambda s: s[3])
    x, _ = match_eq(x, x[best[1] * bar_n:(best[1] + best[2]) * bar_n])
    lowb = filt(x, "low", 120, 2); hi = x - lowb
    mid = hi.mean(1, keepdims=True); hi = mid + (hi - mid) * width  # wider above the bass, bass in the middle
    x = np.repeat(lowb.mean(1, keepdims=True), 2, 1) + hi
    x = level_sections(x, sections, bar_n)
    ref = x[best[1] * bar_n:(best[1] + best[2]) * bar_n]
    x = x / np.percentile(np.abs(ref), 99.9) * 10 ** (drive_db / 20)
    # gentle clip per band: the kick can't tear the highs apart
    lowb = filt(x, "low", 160, 2); hi = x - lowb
    x = np.tanh(lowb * 0.95) / 0.95 + np.tanh(hi * 0.9) / 0.9
    return limiter(x, 0.8)  # room for what the ogg encoder adds
