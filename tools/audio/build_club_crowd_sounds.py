# build_club_crowd_sounds - D-216 the people of Sweet Sensations, synthesised: applause, cheers and whistles, a room full of talk
# (loop), glasses. Usage: python3 build_club_crowd_sounds.py <project dir> -> assets/audio/club_crowd/*.ogg
# Depends on: club_synth.py, numpy, ffmpeg.
import os, subprocess, sys, wave
import numpy as np
from club_synth import *

R = np.random.default_rng(77)


def add(out, x, at, g=1.0, pan=0.5, wrap=False):
    o = int(at * SR); s = np.stack([x * np.cos(pan * np.pi / 2), x * np.sin(pan * np.pi / 2)], 1) * g
    if wrap:
        k = (np.arange(len(s)) + o) % len(out); np.add.at(out, k, s); return
    m = min(len(s), len(out) - o)
    if m > 0: out[o:o + m] += s[:m]


def one_clap():
    t = T(.09); f = R.uniform(700, 1900)
    n = filt(R.normal(0, 1, t.size), "band", [f * .7, min(f * 2.4, 9000)])
    return n * np.exp(-t / R.uniform(.006, .016)) * np.minimum(1, t / .0008)


def applause(sec, people, peak=0.25):
    out = np.zeros((int(SR * (sec + .4)), 2)); claps = [one_clap() for _ in range(60)]
    for _ in range(people):
        t = R.uniform(0, .5); rate = R.uniform(.19, .29); g = R.uniform(.3, 1); p = R.random(); c = R.integers(60); stop = sec * R.uniform(.45, 1)
        while t < stop:
            add(out, claps[(c + R.integers(3)) % 60], t, g, p); t += rate * R.uniform(.9, 1.1) * (1 + .5 * (t / sec) ** 3)
    t = np.arange(len(out)) / SR
    return out * (np.minimum(1, t / (sec * peak)) * np.minimum(1, (sec + .4 - t) / (sec * .35)))[:, None]


def whoo(base, dur):
    t = T(dur); f = hz(base) * 2 ** ((9 * np.minimum(1, t / (dur * .35)) - 6 * np.clip((t / dur - .5) / .5, 0, 1)) / 12) * (1 + .012 * np.sin(2 * np.pi * 6 * t))
    g = filt(saw(f, t), "low", 3500, 1) + R.normal(0, .25, t.size)
    y = sum(filt(g, "band", [a - b, a + b], 1) * w for a, w, b in ((430, 1, 90), (980, .8, 130), (2500, .2, 200)))
    return sat(y * 2.2, 1.6) * adsr(t.size, .04, .1, .9, .2)


def whistle(dur=.7):
    t = T(dur); f = 1900 + 900 * np.sin(np.pi * np.minimum(1, t / dur * 1.4)) + 260 * (t > dur * .55)
    return (np.sin(2 * np.pi * np.cumsum(f) / SR) + .08 * R.normal(0, 1, t.size)) * adsr(t.size, .03, .05, .9, .1) * .5


def cheer(sec, n, whistles):
    out = np.zeros((int(SR * (sec + .6)), 2))
    for _ in range(n):
        d = R.uniform(.5, min(1.5, sec * .7)); add(out, whoo(R.uniform(52, 67), d), R.uniform(0, max(.05, sec - d) * .8), R.uniform(.25, .8), R.random())
    for _ in range(whistles): add(out, whistle(R.uniform(.5, .9)), R.uniform(.2, sec * .6), .3, R.random())
    return out


def talk(sec, voices):
    """People talking without words: syllables of changing vowels at speech rhythm, far more than one at a time."""
    out = np.zeros((int(SR * sec), 2)); vs = list(VOW)
    for v in range(voices):
        base = R.uniform(43, 50) if v % 2 else R.uniform(52, 58); t = R.uniform(0, 2); p = R.random(); g = R.uniform(.25, 1)
        while t < sec:
            for _ in range(R.integers(4, 12)):
                d = R.uniform(.08, .24)
                add(out, voice(base + R.uniform(-3, 4), d, vs[R.integers(5)], vs[R.integers(5)], .35, 0, .02, .04, R.uniform(-2, 1)), t % sec, g * R.uniform(.5, 1), p, True); t += d + R.uniform(0, .05)
            t += R.uniform(.4, 2.6)
    return filt(filt(out, "high", 180), "low", 4200)


def clink(f):
    t = T(.6)
    return sum(np.sin(2 * np.pi * f * k * t) * np.exp(-t / d) * a for k, d, a in ((1, .16, 1), (2.32, .09, .6), (4.25, .05, .4), (6.63, .025, .3))) * .4


def save(name, x, peak, wet=.35, loop=False):
    if loop:
        n = len(x); x = np.concatenate([x, x, x]); x = (x + reverb(x, 1.5) * wet)[n:2 * n]
    else:
        x = np.concatenate([x, np.zeros((int(.9 * SR), 2))]); x = x + reverb(x, 1.5) * wet
    x = x / np.abs(x).max() * peak; w = "/tmp/clubc_%s.wav" % name
    with wave.open(w, "wb") as f:
        f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR); f.writeframes((x * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", os.path.join(OUT, name + ".ogg")], check=True)


OUT = os.path.join(sys.argv[1], "assets/audio/club_crowd"); os.makedirs(OUT, exist_ok=True)
for i in range(2):
    a = applause(5.5, 34); c = cheer(4.2, 9, 2); a = a / np.abs(a).max(); c = c / np.abs(c).max() * .5
    n = max(len(a), len(c)); save("applause_%d" % i, np.pad(a, ((0, n - len(a)), (0, 0))) + np.pad(c, ((0, n - len(c)), (0, 0))), .8)
for i in range(3): save("cheer_%d" % i, cheer(1.8, 8 + 2 * i, i % 2 + (i == 2)), .75)
save("talk_loop", talk(16.0, 26), .5, .4, True)
for i, f in enumerate((1980, 2430, 2890)): save("clink_%d" % i, np.stack([clink(f)] * 2, 1), .5, .15)
