"""build_futsal_sounds2.py - D-226 more of the futsal court, synthesized (CC0, made here): boards, cage, body on ball, a slide over turf, a shout for the ball and the crowd -
a worn tape out of a horn loudspeaker, so it may sound small and a little tired. Usage: python3 tools/audio/build_futsal_sounds2.py assets/audio  (needs numpy)."""
import numpy as np, os, sys, wave
SR = 44100; out = sys.argv[1]; rng = np.random.default_rng(226)


def save(name, x, k=0, peak=.85):
    d = os.path.join(out, name); os.makedirs(d, exist_ok=True); x = x / max(1e-6, np.abs(x).max()) * peak
    with wave.open(os.path.join(d, f"{name}_{k}.wav"), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())


def band(x, lo, hi, soft=.25):  # by spectrum, soft edges
    n = len(x); f = np.fft.rfftfreq(n, 1 / SR); X = np.fft.rfft(x); l = np.log2(np.maximum(f, 1))
    g = 1 / (1 + np.exp(-(l - np.log2(lo)) / soft * 4)) * 1 / (1 + np.exp((l - np.log2(hi)) / soft * 4)); return np.fft.irfft(X * g, n)


T = lambda s: np.arange(int(SR * s)) / SR
for k in range(3):  # a ball on a wooden board: a dull knock, the panel's own tone, a rattle of its frame
    t = T(.5); f = 82 + 9 * k
    x = np.sin(2 * np.pi * f * t * (1 + .25 * np.exp(-t / .01))) * np.exp(-t / .07) + .5 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t / .035)
    x += .55 * band(rng.normal(0, 1, len(t)), 300, 2600) * np.exp(-t / .012) / 1.0
    r = band(rng.normal(0, 1, len(t)), 900, 4200) * np.maximum(0, np.sin(2 * np.pi * (31 + 4 * k) * t)) ** 6 * np.exp(-t / .11); save("futsal_wall", x + .5 * r, k)
for k in range(3):  # wire netting: a shiver of many thin tones
    t = T(.9); x = np.zeros(len(t))
    for i in range(26):
        f = rng.uniform(900, 5200); x += np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t / rng.uniform(.05, .28)) * rng.uniform(.2, 1) * (1 + .6 * np.sin(2 * np.pi * rng.uniform(9, 26) * t))
    save("futsal_cage", x * np.minimum(1, t / .004) + 2.2 * band(rng.normal(0, 1, len(t)), 120, 900) * np.exp(-t / .03), k, .7)
for k in range(3):  # leather on leg
    t = T(.22); x = np.sin(2 * np.pi * (105 + 14 * k) * t * (1 + .5 * np.exp(-t / .008))) * np.exp(-t / .035) + .8 * band(rng.normal(0, 1, len(t)), 500, 3000) * np.exp(-t / .009); save("futsal_body", x, k)
for k in range(2):  # sliding over sand-filled turf
    t = T(.75); e = np.minimum(1, t / .05) * np.exp(-np.maximum(0, t - .18) / .17); x = band(rng.normal(0, 1, len(t)), 700, 6500) * e * (1 + .5 * band(rng.normal(0, 1, len(t)), 8, 40) * 12)
    save("futsal_slide", x + .9 * np.sin(2 * np.pi * 75 * t) * np.exp(-t / .05), k, .75)


def voice(t, f, vowel, breath=.12):  # a throat: pulses through three formants
    ph = np.cumsum(f) / SR; p = (ph % 1.0); src = np.where(p < .55, np.sin(np.pi * p / .55) ** 2, 0) ; src = np.diff(src, prepend=0) * 18 + rng.normal(0, breath, len(t)); x = np.zeros(len(t))
    for (fc, bw, a) in vowel: x += a * band(src, fc - bw, fc + bw, .12)
    return x


A = [(760, 130, 1.0), (1250, 150, .7), (2600, 260, .3)]; O = [(480, 90, 1.0), (860, 110, .75), (2500, 260, .18)]; E_ = [(520, 90, 1.0), (1850, 200, .6), (2600, 260, .35)]
for k in range(3):  # "hey!"
    t = T(.42); base = [175, 205, 150][k]; f = base * (1 + .28 * np.sin(np.pi * np.clip(t / .3, 0, 1))) * (1 + .012 * np.sin(2 * np.pi * 6 * t))
    e = np.minimum(1, t / .035) * np.where(t > .2, np.exp(-(t - .2) / .06), 1); save("futsal_call", voice(t, f, E_, .2) * e, k)


def horn(x):  # the loudspeaker: no low end, a honk at 1.2 kHz, a little overdriven, tape wow
    n = len(x); w = np.cumsum(1 + .004 * np.sin(2 * np.pi * .7 * np.arange(n) / SR)) ; x = np.interp(np.clip(w - w[0], 0, n - 1), np.arange(n), x)
    x = band(x, 380, 4300, .3); x = x / np.abs(x).max(); x = x + .7 * band(x, 1000, 1500); x = np.tanh(2.2 * x) + .012 * band(rng.normal(0, 1, n), 900, 5000)
    x = band(x, 300, 4600, .3); d = int(.083 * SR); y = x.copy(); y[d:] += .28 * x[:-d]; y[2 * d:] += .12 * x[:-2 * d]; return y


def crowd(secs, vowel, f_of, env, people=34, clap=0.0):
    t = T(secs); x = np.zeros(len(t))
    for i in range(people):
        b = rng.choice([1, 1, 1.75]) * rng.uniform(115, 190); late = max(0, rng.normal(.1, .07)); tt = np.maximum(0, t - late)
        x += voice(t, b * f_of(tt) * (1 + .015 * np.sin(2 * np.pi * rng.uniform(4, 7) * t + i)), [(c * rng.uniform(.93, 1.08), w, a) for c, w, a in vowel], .3) * env(tt) * (t > late) * rng.uniform(.4, 1)
    if clap:
        for i in range(people):
            r = rng.uniform(3.2, 5.5); s = rng.uniform(.3, .7)
            while s < secs - .1:
                a = int(s * SR); m = int(.02 * SR); x[a:a + m] += clap * rng.normal(0, 1, m) * np.exp(-np.arange(m) / (.004 * SR)) * rng.uniform(.5, 1); s += 1 / r * rng.uniform(.9, 1.1)
    return x


for k in range(2):
    save("futsal_crowd_goal", horn(crowd(3.4, A, lambda t: 1.35 + .35 * np.minimum(1, t / .5) - .12 * np.clip(t - 1.6, 0, 2), lambda t: np.minimum(1, t / .16) * np.exp(-np.maximum(0, t - 1.2) / .9), clap=2.2)), k, .8)
    save("futsal_crowd_ooh", horn(crowd(1.7, O, lambda t: 1.35 - .33 * np.clip(t / 1.1, 0, 1), lambda t: np.minimum(1, t / .12) * np.exp(-np.maximum(0, t - .55) / .3), 26)), k, .7)
print("ok")
