# D-218 sounds of Hunter Conner's fight, all synthesised here (CC0, ours): his whistle (a little tune of our own in a minor key, five notes and a slide),
# the sniper's laser (charge, tick, lock), the breaker (buzz, power_down, power_up), the PA's click, the scoreboard's fall, fire catching, dodgeballs,
# shoes squeaking on varnish (the warning before each blow), cover being hit and breaking, the sting when he sees you, a roar (breath and voice band, no word).
# Usage: python3 build_hunter_sounds.py <project dir>. Depends on: numpy, scipy, ffmpeg (libvorbis).
import sys, os, subprocess, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
P = sys.argv[1]; SR = 44100; rng = np.random.default_rng(904)

def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo, hi], "bandpass", fs=SR, output="sos"), x)
def lp(x, f, o=2): return sosfilt(butter(o, f, "low", fs=SR, output="sos"), x)
def hp(x, f, o=2): return sosfilt(butter(o, f, "high", fs=SR, output="sos"), x)
def T(s): return np.arange(int(s * SR)) / SR
def N(s): return rng.normal(0, 1, int(s * SR))
def gym(x, sec=1.6, mix=0.3, dark=3200):  # the hall's own echo: long, dark, a slap from the far wall
    n = int(sec * SR); ir = lp(rng.normal(0, 1, n), dark) * np.exp(-np.arange(n) / SR / sec * 5.5); ir[int(.05 * SR)] += 6; ir[int(.11 * SR)] += 3; ir /= np.sqrt(np.sum(ir ** 2))
    return np.r_[x, np.zeros(n - 1)] * (1 - mix * .4) + fftconvolve(x, ir) * mix
def sweep(f): return np.sin(2 * np.pi * np.cumsum(f) / SR)
def save(name, x, peak=0.8, idx=0):
    d = os.path.join(P, "assets/audio", name); os.makedirs(d, exist_ok=True); x = np.asarray(x, float); x = x / np.abs(x).max() * peak
    f = int(.01 * SR); x[-f:] *= np.linspace(1, 0, f); tmp = "/tmp/h_%s.wav" % name
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())
    out = os.path.join(d, "%s_%d.ogg" % (name, idx)); subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", out], check=True); os.remove(tmp)
    print("%-16s %d %4.1f s  rms %5.1f dB  %3d kB" % (name, idx, len(x) / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9), os.path.getsize(out) // 1024))

def whistle(notes):  # [semitones from a5, seconds, slide-in semitones]
    fs = []; amp = []
    for st, s, sl in notes:
        t = T(s); f = 880 * 2 ** ((st + sl * np.exp(-t / .035)) / 12); vib = 1 + .007 * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - .16) / .15, 0, 1)
        fs.append(f * vib); amp.append(np.minimum(1, t / .035) * np.minimum(1, (s - t) / .05) if st > -90 else t * 0)
    f = np.concatenate(fs); a = np.concatenate(amp); air = bp(rng.normal(0, 1, len(f)), 1200, 5200)
    return gym((sweep(f) + .09 * sweep(f * 2) + .10 * air) * a, 1.9, .42)
save("hunter_whistle", whistle([(0, .34, -2), (3, .34, -1), (2, .22, 1), (0, .5, 1), (-99, .16, 0), (-4, .34, -2), (-1, .95, -3)]), .6)
save("hunter_whistle", whistle([(0, .34, -2), (3, .34, -1), (7, .5, -2), (6, .3, 1), (3, .95, 2)]), .6, 1)
t = T(1.6); save("laser_charge", sweep(320 + 900 * (t / 1.6) ** 2) * np.minimum(1, t / .3) * (1 - t / 1.6) ** .4 * .5 + .15 * bp(N(1.6), 2500, 6000) * (t / 1.6), .32)
t = T(.05); save("laser_tick", np.sin(2 * np.pi * 2350 * t) * np.exp(-t / .009), .35)
o = np.zeros(int(.34 * SR))
for s in (0, .11):
    t = T(.12); i = int(s * SR); o[i:i + len(t)] += np.sin(2 * np.pi * 3100 * t) * np.exp(-t / .02) + bp(N(.12), 1500, 7000) * np.exp(-t / .004)
save("laser_lock", o, .7)
t = T(1.9); hum = sum(np.sin(2 * np.pi * 60 * k * t) / k for k in (2, 4, 6, 10, 14)); gate = (np.sin(2 * np.pi * 5.3 * t) + .6 * np.sin(2 * np.pi * 2.1 * t) > -.2).astype(float); gate = lp(gate, 60)
save("breaker_buzz", hum * gate + .5 * hp(N(1.9), 3000) * (gate > .5) * (rng.random(len(t)) > .985) * 4, .5)
t = T(2.6); clack = bp(N(2.6), 300, 3800) * np.exp(-t / .012); th = sweep(46 + 60 * np.exp(-t / .05)) * np.exp(-t / .42); wind = sweep(120 * np.exp(-t / .8) + 24) * np.exp(-t / 1.0) * .5 + sweep(240 * np.exp(-t / .8) + 48) * np.exp(-t / .8) * .22
save("power_down", gym(clack * 1.5 + th * 1.5 + wind, 2.4, .45, 1800), .95)
t = T(2.2); o = np.zeros(len(t))
for s, a in ((0, 1.), (.32, .7), (.55, .8), (.78, .6), (1.0, .75)):
    i = int(s * SR); u = t[:len(t) - i]; o[i:] += a * (bp(rng.normal(0, 1, len(u)), 250, 3000) * np.exp(-u / .012) + sweep(52 + 50 * np.exp(-u / .04)) * np.exp(-u / .16))
save("power_up", gym(o + .16 * sum(np.sin(2 * np.pi * 120 * k * t) / k for k in (1, 2, 3)) * np.clip(t / 1.5, 0, 1) * np.clip((2.2 - t) / .5, 0, 1), 1.8, .35), .85)
t = T(.55); save("pa_click", gym(bp(N(.55), 900, 3200) * (np.exp(-t / .006) * 3 + .16 * (t < .5)) + .22 * np.sin(2 * np.pi * 1240 * t) * np.clip((t - .12) / .05, 0, 1) * np.exp(-np.clip(t - .2, 0, 1) / .09), 1.3, .4, 2600), .55)
t = T(2.4); o = lp(N(2.4), 170) * np.exp(-t / .5) * 5 + sweep(36 + 44 * np.exp(-t / .06)) * np.exp(-t / .55) * 1.6 + bp(N(2.4), 400, 5200) * np.exp(-t / .07)
for i in range(60):
    s = abs(rng.normal(0, .35)); f = rng.uniform(300, 4200); u = T(.3); j = int(s * SR); o[j:j + len(u)] += rng.uniform(.05, .35) * np.sin(2 * np.pi * f * u) * np.exp(-u / rng.uniform(.02, .11))
save("board_down", gym(o, 2.6, .4), .98)
t = T(1.1); save("fire_catch", lp(N(1.1), 900) * np.minimum(1, t / .13) * np.exp(-t / .34) + .4 * bp(N(1.1), 700, 2600) * np.minimum(1, t / .2) * np.exp(-t / .22), .75)
t = T(.4); save("ball_throw", bp(N(.4), 250, 1500) * np.exp(-((t - .11) / .06) ** 2) + .4 * lp(N(.4), 700) * np.exp(-((t - .2) / .1) ** 2), .55)
t = T(.8); save("ball_burst", gym(sweep(95 + 230 * np.exp(-t / .02)) * np.exp(-t / .085) * 1.3 + lp(N(.8), 1100) * np.exp(-t / .16) * .9, 1.0, .25), .8)
for i, (f0, f1, s) in enumerate(((1500, 2300, .17), (1900, 1450, .21), (1250, 2050, .14))):
    t = T(s); f = f0 + (f1 - f0) * (t / s) + 60 * np.sin(2 * np.pi * 61 * t); e = np.minimum(1, t / .012) * np.minimum(1, (s - t) / .03)
    save("shoe_squeak", gym((sweep(f) + .45 * sweep(f * 2.02) + .2 * sweep(f * 3.1)) * e * (1 + .5 * np.sin(2 * np.pi * 118 * t)), .9, .22), .55, i)
t = T(.5); save("cover_hit", bp(N(.5), 180, 2600) * np.exp(-t / .03) + sweep(120 + 160 * np.exp(-t / .02)) * np.exp(-t / .07) + .3 * bp(N(.5), 1800, 6000) * (rng.random(len(t)) > .996) * 5 * np.exp(-t / .2), .8)
t = T(1.1); o = lp(N(1.1), 420) * np.exp(-t / .12) * 3 + bp(N(1.1), 300, 3500) * np.exp(-t / .06)
for i in range(26):
    s = rng.exponential(.16); u = T(.12); j = int(min(s, .9) * SR); o[j:j + len(u)] += rng.uniform(.2, .7) * bp(rng.normal(0, 1, len(u)), 400, 3800) * np.exp(-u / .014)
save("cover_break", gym(o, 1.0, .25), .9)
t = T(1.3); save("spot_sting", gym(sum(sweep(np.full(len(t), f) * (1 + .012 * np.exp(-t / .1))) for f in (311, 330, 466, 494)) * np.minimum(1, t / .01) * np.exp(-t / .3) + bp(N(1.3), 200, 900) * np.exp(-t / .05), 1.6, .4), .6)
t = T(.95); f = 118 + 44 * np.sin(np.pi * np.clip(t / .8, 0, 1)) + 5 * lp(N(.95), 30) / .05 * .1; src = sum(sweep(f * k) / k ** .8 for k in range(1, 22)) + .8 * N(.95)
o = bp(src, 520, 760) * 1.2 + bp(src, 1000, 1300) * .8 + bp(src, 2300, 2900) * .35 + lp(src, 260) * .5; e = np.minimum(1, t / .09) * np.minimum(1, (.95 - t) / .22)
save("hunter_roar", gym(np.tanh(o * e * .8), 1.5, .3), .8)
