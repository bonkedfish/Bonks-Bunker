# build_club_tracks - D-216 the DJ set of Sweet Sensations: six original tracks (deep house, house, bounce, slow r&b, trap,
# electro funk) written here as notes and played by club_synth.py. Each file starts on beat 1, lasts exactly its bars and
# rings out after them (the next track starts on top of the ring). Whole set = 480 s, so six of them fill the 48-minute day exactly (DayNight's clock starts them).
# Usage: python3 build_club_tracks.py <project dir> [track id ...]
# Writes assets/audio/club_music/<id>.ogg and the "tracks" of data/club/music.json (bpm, start, sections with energy, kick pattern).
# Depends on: club_synth.py, numpy, scipy, ffmpeg (libvorbis).
import json, os, subprocess, sys, wave
import numpy as np
from club_synth import *


def bars_of(sections):
    out = []; b = 0
    for name, n, e in sections:
        out.append((name, b, n, e)); b += n
    return out


def four(m, b0, n, g=1.0, K=None, last_fill=True):
    for b in range(b0, b0 + n):
        for q in range(4):
            if last_fill and b == b0 + n - 1 and q == 3 and n >= 4: continue
            m.put("kick", K, b * 4 + q, g)


def fill(m, bar, S, style="roll"):
    seq = [0, .5, 1, 1.25, 1.5, 1.75] if style == "roll" else [0, .25, .5, 1, 1.5]
    for i, s in enumerate(seq):
        m.put("drums", S, bar * 4 + 2 + s, 0.45 + 0.08 * i)


def snare_build(m, b0, n, S):
    """Snare roll that doubles: quarters, eighths, sixteenths."""
    for b in range(n):
        step = 1.0 if b < n / 2 else 0.5 if b < n * 0.75 else 0.25
        k = np.arange(0, 4, step)
        for q in k:
            if b == n - 1 and q >= 3.5: continue
            u = (b + q / 4) / n
            m.put("drums", S, (b0 + b) * 4 + q, 0.2 + 0.5 * u ** 1.5)


def deep():
    """'Last Light on Central' - C minor, warm chords in dotted rhythm, round bass, congas, a far voice."""
    bpm = 120.0
    sec = bars_of([("intro", 4, .35), ("groove", 8, .6), ("break", 4, .3), ("drop", 8, .85), ("break", 4, .35), ("drop", 8, .9), ("outro", 4, .4)])
    m = Mix(bpm, 40, swing=0.16)
    K, C, H, O, SH, S = kick(46, 170, 0.15, .5, 1.8, .34), clap(.13, .8), hat(.028), hat(.14, 7000), shaker(), snare(190, .1)
    CG = [conga(196), conga(262), conga(330, .07)]
    chords = [(48, [58, 62, 63, 67, 70]), (44, [58, 60, 63, 67, 72]), (41, [56, 60, 63, 67, 68]), (43, [58, 62, 65, 69, 70])]
    stab = {}
    for i, (_, ch) in enumerate(chords):
        stab[i] = epiano(ch, 0.42, .95, r=.2) + 0.55 * np.pad(supersaw(ch, 0.5, (350, 2600, .1), det=.1, r=.2), ((0, int(SR * .62) - int(SR * .5)), (0, 0)))
    for name, b0, n, e in sec:
        dr = name in ("groove", "drop", "intro", "outro")
        if dr: four(m, b0, n, 1.0, K, name != "outro")
        for b in range(b0, b0 + n):
            c = ((b // 2) % 4); root, ch = chords[c]
            if name != "intro" or b >= b0 + 2:
                if dr:
                    m.put("drums", C, b * 4 + 1, .62); m.put("drums", C, b * 4 + 3, .62)
            for q in range(4):
                if dr: m.put("hats", O, b * 4 + q + .5, .42 * (1 if name != "intro" else .7), .15)
            for s in range(16):
                if dr and name != "outro": m.put("hats", SH, b * 4 + s / 4, .35 + .25 * (s % 4 == 2), -.3)
                if name == "drop" and s % 2 == 1: m.put("hats", H, b * 4 + s / 4, .28, .3)
            if name in ("drop", "groove"):
                for q, d, g in ((.75, 0, .5), (1.75, 1, .45), (2.25, 1, .3), (2.75, 0, .5), (3.5, 2, .4), (3.75, 2, .3)): m.put("perc", CG[d], b * 4 + q, g, -.25 + .25 * d)
            # chords: dotted push
            hits = (0, .75, 1.5, 2.75) if b % 2 == 0 else (.25, 1.0, 1.75, 3.25)
            for h in hits:
                m.put("chords", stab[c], b * 4 + h, .75 if name != "break" else .6)
            if name in ("break",) and b % 2 == 0:
                m.put("pad", supersaw(ch, 4.0, (300, 1500, 2.0), a=.6, r=.8, s=.8), b * 4, .5)
            if name in ("groove", "drop", "outro") or (name == "intro" and b >= b0 + 2):
                for q, off, d in ((.5, 0, .2), (1.0, 0, .16), (1.75, 7, .16), (2.5, 12, .2), (3.0, 10, .12), (3.5, 0, .2)):
                    m.put("bass", bass(root - 12 + (11 if off == 10 and c == 1 else off), d, (160, 900, .08), .95, 1.7), b * 4 + q, .85)
        if name == "drop":
            hook = [(0, 75, 1.0), (1.5, 72, .4), (2, 70, .9), (4, 72, 1.4), (6.5, 67, .4), (7, 70, .8), (8, 75, .9), (9.5, 77, .4), (10, 75, .8), (12, 74, 1.6)]
            for r in range(n // 4):
                for q, nt, d in hook: m.put("vox", voice(nt - 12, d, "ooh", "ah", .12, .5), (b0 + r * 4) * 4 + q, .42, .1)
        if name in ("break",):
            m.put("fx", riser(4 * 4 * m.beat * .5), (b0 + n - 2) * 4, .5)
            m.put("fx", downlift(1.5), b0 * 4, .5)
            for q, nt in ((0, 63), (4, 60), (8, 58), (12, 62)): m.put("vox", voice(nt, 1.6, "ah", "oh", .15), b0 * 4 + q + .5, .45)
            fill(m, b0 + n - 1, S)
        if name == "drop":
            m.put("fx", crash(), b0 * 4, .55); m.put("fx", impact(), b0 * 4, .5)
    d = m.duck(.7, .24); B = m.bus
    fl = m.auto([(0, 700), (4, 6000), (12, 9000), (13, 1500), (16, 7000), (17, 15000), (24, 15000), (25, 1500), (28, 9000), (29, 16000), (36, 16000), (40, 900)])
    music = sweep_lp(B["chords"] * .9 + B["pad"], fl) * d
    vx = B["vox"]; vx = vx * .8 + pingpong(vx, m.beat * .75, .5) * .7
    wet = reverb(music * .5 + vx * .7 + B["drums"] * .12 + B["perc"] * .3, 2.2)
    x = B["kick"] * .95 + B["bass"] * d * .62 + music * .75 + vx * .5 * (0.4 + .6 * d) + B["drums"] * .5 + B["hats"] * .36 + B["perc"] * .42 + B["fx"] * .5 + wet * .28
    return "Last Light on Central", "deep house", bpm, sec, "four", master(x, 2.0, sec, int(round(m.beat * 4 * SR)))[:m.total]


def house():
    """'Platte River Pressure' - A minor big-room house: offbeat bass, supersaw chords, chopped vocal hook."""
    bpm = 124.0
    sec = bars_of([("intro", 4, .5), ("groove", 8, .65), ("build", 4, .55), ("drop", 8, 1.0), ("break", 4, .3), ("build", 4, .6), ("drop", 8, 1.0)])
    m = Mix(bpm, 40)
    K, C, H, O, S = kick(50, 230, .13, .9, 2.2, .32), clap(.12), hat(.03), hat(.16, 6800), snare(200, .12)
    RD = hat(.32, 6000)
    prog = [(45, [60, 64, 67, 69, 72]), (41, [60, 64, 65, 69, 72]), (48, [60, 64, 67, 71, 74]), (43, [59, 62, 67, 71, 74])]
    chop = {(v, nt): voice(nt, .17, v[0], v[1], .08, 0, .008, .04, -2.5) for v in (("ah", "eh"), ("oh", None), ("eh", "ee")) for nt in (69, 72, 76, 67, 74, 71)}
    for name, b0, n, e in sec:
        if name in ("intro", "groove", "drop"): four(m, b0, n, 1.0, K)
        if name == "build": snare_build(m, b0, n, S); m.put("fx", riser(n * 4 * m.beat), b0 * 4, .8)
        for b in range(b0, b0 + n):
            root, ch = prog[b % 4]
            if name in ("groove", "drop") or (name == "intro" and b >= b0 + 2):
                m.put("drums", C, b * 4 + 1, .8); m.put("drums", C, b * 4 + 3, .8)
            if name != "break":
                for q in range(4): m.put("hats", O, b * 4 + q + .5, .5 if name != "build" else .3, .1)
            if name in ("groove", "drop"):
                for s in range(16): m.put("hats", H, b * 4 + s / 4, (.38, .2, .3, .26)[s % 4], -.25)
            if name == "drop":
                for q in range(4): m.put("hats", RD, b * 4 + q, .3, .3)
                for q, d in ((0, .42), (.75, .42), (1.5, .6), (2.5, .3), (3, .42), (3.5, .3)):
                    m.put("saws", supersaw([c + 0 for c in ch] + [ch[0] + 24], d * m.beat * 1.25 + .05, (900, 9500, .28), voices=7, det=.16, r=.06), b * 4 + q, 1.0)
            if name in ("groove", "drop"):
                for q in range(4):
                    for h, g, o in ((.5, 1, 0), (.75, .8, 12 if q % 2 else 0)):
                        m.put("bass", bass(root - 12 + o, .2, (200, 2100, .07), .9, 2.0), b * 4 + q + h, .95 * g)
            if name == "groove":
                for i, s in enumerate((0, .75, 1.5, 2.25, 3.0, 3.5)): m.put("pluck", pluck(ch[(i * 2 + b) % 5] + 12, .3), b * 4 + s, .5, .5 * (-1) ** i)
            if name in ("break", "build"):
                if name == "break" or b < b0 + n: m.put("pad", supersaw(ch, 4 * m.beat, (700, 3800, 1.4), a=.12, r=.3, voices=5), b * 4, .8)
                for i in range(16):
                    if name == "build" or i % 2 == 0: m.put("pluck", pluck((ch * 2)[i % 7] + 12, .28, (500, 5200, .08)), b * 4 + i / 4, .4, .6 * np.sin(i))
            if name == "build": m.put("bass", bass(root - 12, 4 * m.beat * .95, (150, 700, .5), .6), b * 4, .4)
        if name in ("drop", "break") or name == "groove":
            hook = [(0, ("ah", "eh"), 69), (.75, ("ah", "eh"), 72), (1.5, ("oh", None), 76), (2.5, ("eh", "ee"), 74), (3.25, ("oh", None), 72), (4.75, ("ah", "eh"), 72), (5.5, ("oh", None), 69), (6.5, ("eh", "ee"), 67), (7, ("oh", None), 69)]
            for r in range(n // 2):
                if name == "groove" and r % 2 == 0: continue
                for q, v, nt in hook: m.put("vox", chop[(v, nt)], (b0 + r * 2) * 4 + q, .8 if name == "drop" else .55, .15 * (-1) ** int(q * 4))
        if name == "drop":
            m.put("fx", crash(1.1), b0 * 4, .8); m.put("fx", impact(), b0 * 4, .9); m.put("fx", crash(.7), (b0 + 4) * 4, .5)
            for b in range(b0 + 1, b0 + n, 2): m.put("shout", shout(), b * 4 + 3.5, .5)
            fill(m, b0 + n - 1, S)
    d = m.duck(.82, .26); B = m.bus
    fl = m.auto([(0, 400), (4, 2500), (12, 5000), (16, 12000), (16.02, 17000), (24, 17000), (24.1, 1800), (28, 5000), (32, 13000), (32.02, 17000), (40, 17000)])
    mus = sweep_lp(B["pluck"] * .8 + B["pad"] * .9, fl) * (0.35 + .65 * d) + B["saws"] * d * 1.1
    vx = B["vox"]; vx = vx + pingpong(vx, m.beat * .75, .42) * .55
    wet = reverb(mus * .45 + vx * .5 + B["drums"] * .18 + B["shout"] * .8, 1.9)
    x = B["kick"] * 1.0 + B["bass"] * d * .6 + mus * .62 + vx * .4 * (.5 + .5 * d) + B["drums"] * .55 + B["hats"] * .36 + B["shout"] * .5 + B["fx"] * .5 + wet * .27
    return "Platte River Pressure", "house", bpm, sec, "four", master(x, 2.0, sec, int(round(m.beat * 4 * SR)))[:m.total]


def bounce():
    """'Gravel Road Bounce' - D minor club hip-hop, 92 bpm: brass, 808, claps, crowd shouts, muted guitar."""
    bpm = 92.0
    sec = bars_of([("intro", 4, .4), ("groove", 8, .65), ("drop", 8, .95), ("break", 4, .4), ("drop", 8, 1.0)])
    m = Mix(bpm, 32, swing=0.22)
    K, C, S, H, O = kick(52, 170, .2, .7, 2.6), clap(.14), snare(180, .12), hat(.026), hat(.12, 7200)
    CB = cowbell()
    roots = [38, 38, 34, 33]
    gt = {nt: string(nt, .24, .3, .8) for nt in (62, 65, 69, 57, 60, 64, 58, 61, 67, 74, 72)}
    riff = [(0, 62), (.5, 65), (.75, 69), (1.5, 62), (2, 60), (2.5, 62), (3.25, 57), (3.5, 60)]
    kpat = (0, .75, 1.75, 2.5, 2.75)
    H5 = [shout(16, "eh", "ee", .28, 52) for _ in range(3)]; HO = [shout(16, "oh", None, .4, 48) for _ in range(2)]
    for name, b0, n, e in sec:
        for b in range(b0, b0 + n):
            r = roots[b % 4]
            tr = {38: 0, 34: -4, 33: -5}[r]
            full = name in ("groove", "drop")
            if full or (name == "intro" and b >= 2):
                for q in (kpat if b % 2 == 0 else (0, .75, 2.25, 2.5, 3.75)): m.put("kick", K, b * 4 + q, 1.0 if q in (0, 2.5) else .8)
                for q in (1, 3): m.put("drums", C, b * 4 + q, .8); m.put("drums", S, b * 4 + q, .5)
            if full or name == "intro":
                for s in range(8): m.put("hats", H, b * 4 + s / 2, .5 if s % 2 == 0 else .34, .2)
                if b % 2: [m.put("hats", H, b * 4 + 3.5 + k / 8, .3 + .08 * k, .2) for k in range(4)]
                m.put("hats", O, b * 4 + 1.5, .36, -.2)
            if full:
                seq = ((0, .7), (.75, .6), (1.75, .6), (2.5, 1.2))
                for i, (q, d) in enumerate(seq): m.put("bass", b808(r, d * m.beat + .1, r + 12 if (i == 3 and b % 4 == 3) else None), b * 4 + q, .95)
            for q, nt in riff:
                if name != "drop" or b % 2 == 0: m.put("guitar", gt.get(nt + (0 if name == "break" else 0), gt[62]), b * 4 + q, .7, .35)
            if name == "drop":
                ch = {0: [62, 65, 69], -4: [58, 62, 65], -5: [57, 61, 64]}[tr]
                for q, d in ((0, .22), (.75, .2), (1.5, .55), (3, .2), (3.25, .2)) if b % 2 == 0 else ((0, .22), (.75, .2), (1.5, .3), (2.5, .9)):
                    m.put("brass", brass([c for c in ch] + [ch[0] - 12], d * m.beat * 1.3), b * 4 + q, .9)
                m.put("shout", H5[b % 3], b * 4 + 1, .8); m.put("shout", H5[(b + 1) % 3], b * 4 + 3, .8)
                for q in (0.5, 1.25, 2, 3.5): m.put("perc", CB, b * 4 + q, .3, -.4)
            if name in ("intro", "break"):
                m.put("pad", supersaw({0: [62, 65, 69], -4: [58, 62, 65], -5: [57, 61, 64]}[tr], 4 * m.beat, (250, 1300, 1.0), a=.1, r=.3), b * 4, .5)
                m.put("shout", HO[b % 2], b * 4 + 3, .7)
            if name == "break": m.put("drums", snap(), b * 4 + 1, .8); m.put("drums", snap(), b * 4 + 3, .8)
        if name == "drop":
            m.put("fx", crash(), b0 * 4, .7); m.put("fx", impact(), b0 * 4, .8)
            lead = [(0, 74, .5), (.75, 74, .4), (1.5, 77, .8), (3, 74, .4), (3.5, 72, .4), (4, 70, .7), (5, 69, .5), (6, 72, 1.4)]
            for r2 in range(n // 2):
                if r2 % 2 == 1 or b0 > 16:
                    for q, nt, d in lead: m.put("lead", pluck(nt, d * m.beat, (600, 5000, .2), "saw"), (b0 + r2 * 2) * 4 + q, .5, -.15)
        if name == "break": m.put("fx", riser(2 * 4 * m.beat), (b0 + 2) * 4, .55); fill(m, b0 + n - 1, S, "x")
        if name == "intro": fill(m, b0 + n - 1, S, "x")
    d = m.duck(.45, .16); B = m.bus
    gtw = B["guitar"]; gtw = gtw + pingpong(gtw, m.beat * .75, .35, 4) * .4
    mus = (B["pad"] + gtw * .9 + B["lead"] * .7) * (.4 + .6 * d) + B["brass"] * .8
    wet = reverb(mus * .3 + B["shout"] * .7 + B["drums"] * .22 + B["brass"] * .3, 1.4)
    x = B["kick"] * .95 + B["bass"] * d * .78 + mus * .62 + B["drums"] * .62 + B["hats"] * .36 + B["perc"] * .4 + B["shout"] * .55 + B["fx"] * .45 + wet * .28
    return "Gravel Road Bounce", "hip-hop", bpm, sec, "bounce", master(x, 2.0, sec, int(round(m.beat * 4 * SR)))[:m.total]


def velvet():
    """'Velvet Fallout' - slow r&b in E flat, 72 bpm: electric piano, finger snaps, sub, a breathy lead and answers."""
    bpm = 72.0
    sec = bars_of([("intro", 4, .3), ("groove", 8, .5), ("drop", 8, .75), ("outro", 4, .4)])
    m = Mix(bpm, 24, swing=0.24)
    K, S, SN, H, O = kick(47, 120, .26, .25, 1.6), snare(170, .16, .9), snap(), hat(.024, 9000), hat(.2, 7500)
    prog = [(39, [58, 62, 65, 67]), (36, [58, 63, 65, 67]), (44, [60, 63, 67, 70]), (46, [56, 60, 63, 67])]
    ep = {i: epiano(ch, 2.0 * 60 / 72, .85) for i, (_, ch) in enumerate(prog)}
    ep2 = {i: epiano(ch[1:], .5, .55) for i, (_, ch) in enumerate(prog)}
    for name, b0, n, e in sec:
        for b in range(b0, b0 + n):
            i = b % 4; root, ch = prog[i]
            m.put("ep", ep[i], b * 4 - (.0), .95); m.put("ep", ep2[i], b * 4 + 2.5, .7); m.put("ep", ep2[i], b * 4 + 3.25, .5)
            for k, s in enumerate((.75, 1.25, 1.75)): m.put("ep", epiano([ch[k + 1] + 12], .3, .5), b * 4 + s, .5)
            if name != "intro" or b >= 2:
                for q in (0, 1.75, 2.5) if b % 2 == 0 else (0, .75, 2.25, 2.5): m.put("kick", K, b * 4 + q, .95 if q == 0 else .7)
                m.put("drums", SN, b * 4 + 1, .8); m.put("drums", SN, b * 4 + 3, .8)
                if name == "drop": m.put("drums", S, b * 4 + 1, .6); m.put("drums", S, b * 4 + 3, .6)
                for s in range(16):
                    if s % 2 == 0 or name == "drop": m.put("hats", H, b * 4 + s / 4, (.4, .16, .3, .2)[s % 4], .25)
                if b % 2: [m.put("hats", H, b * 4 + 2.75 + k / 12, .22 + .05 * k, .25) for k in range(3)]
                m.put("hats", O, b * 4 + 3.5, .22, -.3)
                for q, off, d in ((0, 0, 1.3), (1.75, 0, .5), (2.5, 7 if i != 1 else 10, .8), (3.5, 12, .35)):
                    m.put("bass", bass(root - 12 + off if root - 12 + off > 26 else root + off, d * m.beat, (110, 420, .15), 1.0, 1.4, "sq"), b * 4 + q, .9)
            if name in ("drop", "outro"): m.put("pad", supersaw([c for c in ch] + [ch[0] + 12], 4 * m.beat, (400, 1900, 1.8), a=.4, r=.6, det=.09), b * 4, .55)
            if b % 4 == 3: m.put("bells", bell(ch[3] + 12, 2.0), b * 4 + 3, .4, .4)
        lead = [(0, 70, .9, "ooh", "ah"), (1, 74, .5, "ah", None), (1.5, 75, 1.4, "ah", "oh"), (3.25, 74, .3, "oh", None), (3.5, 72, .5, "oh", "ooh"), (4, 70, 1.6, "ooh", "ah"), (6.5, 67, .5, "ah", None), (7, 70, .9, "ah", "ooh"),
                (8, 72, .8, "ooh", "ah"), (9, 75, .6, "ah", None), (9.75, 77, 1.3, "ah", "eh"), (11.5, 75, .4, "eh", None), (12, 74, 1.1, "oh", "ah"), (13.5, 72, .5, "ah", None), (14, 70, 1.8, "ah", "ooh")]
        if name in ("groove", "drop"):
            for r in range(n // 4):
                for q, nt, d, v0, v1 in lead:
                    if name == "groove" and r == 0 and q > 7: continue
                    m.put("vox", voice(nt - 12, d * m.beat, v0, v1, .16, .45, .05, .14, -1.2), (b0 + r * 4) * 4 + q, .62)
                    if name == "drop":
                        m.put("harm", voice(nt - 12 - (3 if nt in (75, 70, 77) else 4), d * m.beat, v0, v1, .2, .4, .07, .16), (b0 + r * 4) * 4 + q + .02, .4, -.6)
                        m.put("harm", voice(nt - (7 if nt == 74 else 5), d * m.beat, "ooh", None, .2, .4, .07, .16), (b0 + r * 4) * 4 + q + .03, .26, .6)
        if name == "drop":
            m.put("fx", crash(1.0), b0 * 4, .4)
            for b in range(b0, b0 + n):
                for i, s in enumerate((.5, 1.5, 2.25, 3.75)): m.put("gtr", string(prog[b % 4][1][i % 4] + 12, .4, .4, .5), b * 4 + s, .5, -.5)
        if name == "outro":
            m.put("vox", voice(67, 3.0, "ooh", "ah", .2, .5, .2, .8), b0 * 4 + 8, .5)
            m.put("ep", epiano([51, 58, 62, 65, 67, 74], 3.2, .9, r=1.0), 24 * 4, .9)
        if name == "groove": m.put("fx", riser(4 * m.beat), (b0 + n - 1) * 4, .3)
    d = m.duck(.35, .22); B = m.bus
    vx = B["vox"] + B["harm"]; vx = vx + pingpong(vx, m.beat * .75, .4, 5, 500, 3500) * .45
    mus = (B["ep"] * .9 + B["pad"] * .7) * (.6 + .4 * d) + B["bells"] * .6 + B.get("gtr", 0) * .7
    wet = reverb(mus * .5 + vx * .8 + B["drums"] * .4, 2.8, 300, 6000)
    x = B["kick"] * .85 + B["bass"] * d * .7 + mus * .75 + vx * .5 + B["drums"] * .55 + B["hats"] * .32 + B["fx"] * .4 + wet * .34
    return "Velvet Fallout", "slow r&b", bpm, sec, "slow", master(x, 2.0, sec, int(round(m.beat * 4 * SR)))[:m.total]


def siren():
    """'Siren Season' - F sharp minor trap, 140 bpm half-time: 808 slides, bell line, hat rolls, a wailing siren lead."""
    bpm = 140.0
    sec = bars_of([("intro", 4, .4), ("build", 4, .55), ("drop", 12, 1.0), ("break", 8, .35), ("build", 4, .6), ("drop", 12, 1.0)])
    m = Mix(bpm, 44)
    K, C, S, H, O = kick(50, 230, .16, .9, 3.0), clap(.16), snare(200, .15, 1.1), hat(.022, 8500), hat(.15, 7000)
    mel = [(0, 66), (.75, 69), (1.5, 73), (2.5, 71), (3, 69), (4, 66), (4.75, 69), (5.5, 74), (6.5, 73), (7.25, 69)]
    bl = {nt: bell(nt, 1.5) for nt in (66, 69, 73, 71, 74, 78, 81, 85, 84, 86)}
    b8 = [[(0, 30, 1.6, None), (1.75, 30, .5, None), (2.5, 30, 1.3, 42), (6, 28, .7, None), (6.75, 30, 1.1, None)],
          [(0, 26, 1.6, None), (1.75, 26, .5, None), (2.5, 26, 1.3, 38), (5.5, 28, .8, None), (6.5, 29, 1.3, 41)]]
    r2 = np.random.default_rng(7)
    H5 = [shout(16, "eh", "ee", .26, 50) for _ in range(3)]
    for name, b0, n, e in sec:
        if name == "build": snare_build(m, b0, n, S); m.put("fx", riser(n * 4 * m.beat, 250, 11000), b0 * 4, .8)
        for b in range(b0, b0 + n, 2):
            j = (b // 2) % 2
            for q, nt in mel: m.put("bell", bl[nt] if name != "drop" else bl[nt] + .5 * np.pad(pluck(nt + 12, .3), (0, bl[nt].size - int(SR * .3))), b * 4 + q, .62, .35 * np.sin(q * 2))
            m.put("pad", supersaw([54, 57, 61, 64] if j == 0 else [50, 57, 61, 66], 8 * m.beat, (250, 1700, 2.5), a=.3, r=.5, det=.14), b * 4, .6 if name != "drop" else .4)
            if name == "drop":
                for q, nt, d, g in b8[j]:
                    m.put("bass", b808(nt, d * m.beat + .12, g), b * 4 + q, 1.0); m.put("kick", K, b * 4 + q, 1.0)
                for h in (2, 6): m.put("drums", C, b * 4 + h, .95); m.put("drums", S, b * 4 + h, .7)
                s = 0.0
                while s < 8:
                    roll = r2.random() < .22 and (s % 1 == .5)
                    if roll:
                        k = int(r2.choice([3, 4, 6]))
                        for i in range(k): m.put("hats", H, b * 4 + s + .5 * i / k, .3 + .3 * i / k, .3)
                    else: m.put("hats", H, b * 4 + s, .5 if s % 1 == 0 else .36, .15)
                    s += .5
                m.put("hats", O, b * 4 + 3.5, .4, -.3)
                m.put("shout", H5[b // 2 % 3], b * 4 + 2, .7); m.put("shout", H5[(b // 2 + 1) % 3], b * 4 + 6, .7)
            if name in ("break", "intro"):
                for h in (2, 6): m.put("drums", snap(), b * 4 + h, .7)
                for q, nt, d, g in b8[j][:1]: m.put("bass", b808(nt, 3 * m.beat, None), b * 4 + q, .55)
                if name == "break":
                    for q, nt, d in ((0, 61, 1.8), (2.5, 64, .8), (3.5, 66, 1.5), (5.5, 64, .8), (6.5, 61, 1.2)): m.put("vox", voice(nt, d * m.beat, "oh", "ah", .18, .4), b * 4 + q, .6)
        if name == "drop":
            m.put("fx", impact(), b0 * 4, 1.0); m.put("fx", crash(1.2), b0 * 4, .8); m.put("fx", crash(.8), (b0 + 8) * 4, .5)
            t = T(4 * m.beat)
            wail = saw(hz(78) * 2 ** (np.sin(2 * np.pi * t / (2 * m.beat)) * 3 / 12), t) * np.minimum(1, t / .1) * np.minimum(1, (t[-1] - t) / .2)
            for b in range(b0 + 4, b0 + n, 4): m.put("wail", sweep_lp(wail, np.array([800, 3500, 1200])), b * 4, .35, .3)
            fill(m, b0 + n - 1, S)
    d = m.duck(.6, .2); B = m.bus
    be = B["bell"]; be = be + pingpong(be, m.beat * .75, .45) * .5
    wl = B["wail"] + pingpong(B["wail"], m.beat, .5) * .5
    vx = B["vox"] + pingpong(B["vox"], m.beat * 1.5, .45) * .5
    fl = m.auto([(0, 900), (4, 3000), (8, 12000), (8.02, 17000), (20, 17000), (20.1, 2500), (28, 5000), (32, 14000), (44, 17000)])
    mus = sweep_lp(be * .8 + B["pad"] * .8, fl) * (.35 + .65 * d) + wl * .45
    wet = reverb(mus * .5 + vx * .7 + B["drums"] * .3 + B["shout"] * .7, 2.4)
    x = B["kick"] * .85 + B["bass"] * .85 * (.4 + .6 * d) + mus * .68 + vx * .45 + B["drums"] * .62 + B["hats"] * .4 + B["shout"] * .5 + B["fx"] * .5 + wet * .3
    return "Siren Season", "trap", bpm, sec, "half", master(x, 2.0, sec, int(round(m.beat * 4 * SR)))[:m.total]


def neon():
    """'Neon Prairie' - E minor electro funk: slapped synth bass, clavinet, talking lead, hand claps, a big singalong 'oh'."""
    bars = 40
    bpm = bars * 240.0 / (480.0 - sum(b * 240.0 / t for b, t in ((40, 120.0), (40, 124.0), (32, 92.0), (24, 72.0), (44, 140.0))))
    sec = bars_of([("intro", 4, .45), ("groove", 8, .65), ("drop", 8, .9), ("break", 4, .4), ("build", 4, .6), ("drop", 8, 1.0), ("outro", 4, .5)])
    m = Mix(bpm, bars, swing=0.12)
    K, C, S, H, O = kick(50, 210, .13, .8, 2.2, .32), clap(.12, 1.1), snare(195, .13), hat(.03), hat(.15, 7000)
    CB = cowbell()
    prog = [(40, [55, 59, 62, 66]), (45, [55, 60, 64, 67]), (36, [55, 59, 64, 67]), (47, [54, 57, 62, 66])]
    rf = [(0, 0, .3), (.75, 12, .12), (1, 0, .2), (1.5, 10, .14), (1.75, 12, .14), (2.25, 0, .2), (2.75, 7, .14), (3, 10, .2), (3.5, 12, .12), (3.75, 3, .12)]
    cl = {}
    for name, b0, n, e in sec:
        if name in ("intro", "groove", "drop", "outro"): four(m, b0, n, 1.0, K, name != "outro")
        if name == "build": snare_build(m, b0, n, S); m.put("fx", riser(n * 4 * m.beat), b0 * 4, .7)
        for b in range(b0, b0 + n):
            root, ch = prog[b % 4]
            if name not in ("break", "build"):
                for q in (1, 3): m.put("drums", C, b * 4 + q, .8); m.put("drums", S, b * 4 + q, .5)
                for q in range(4): m.put("hats", O, b * 4 + q + .5, .4, .2)
                for s in range(16): m.put("hats", H, b * 4 + s / 4, (.36, .18, .28, .24)[s % 4], -.2)
            if name in ("groove", "drop", "build", "outro") or (name == "intro" and b >= 2):
                for q, o, dd in rf:
                    if root == 36: o = {10: 7, 3: 4}.get(o, o)  # the C major bar
                    m.put("bass", bass(root - 12 + o if root > 38 else root + o, dd, (250, 3000, .05), .8, 2.2, "sq"), b * 4 + q, .9 if name != "build" else .55)
            for i, s in enumerate((.25, .5, 1.25, 1.75, 2.5, 2.75, 3.25)):
                nt = ch[(i + b) % 4] + 12
                if nt not in cl: cl[nt] = string(nt, .16, .25, 1.0)
                if name != "break": m.put("clav", cl[nt], b * 4 + s, .7, .4)
            if name in ("drop", "break", "build"):
                m.put("pad", supersaw(ch, 4 * m.beat, (500, 3400, .9), a=.03, r=.2, det=.12), b * 4, .6)
            if name == "drop":
                for q in (0, 1.5, 3): m.put("saws", supersaw([c + 12 for c in ch], .3, (800, 7500, .15), voices=5), b * 4 + q, .7)
                for q in (.5, 1.5, 2.25, 3.25): m.put("perc", CB, b * 4 + q, .3, -.4)
        talk = [(0, 64, .4, "ah", "ee"), (.75, 67, .3, "oh", None), (1.25, 71, .7, "oh", "ah"), (2.5, 69, .4, "eh", None), (3, 67, .6, "ah", "oh"), (4, 64, .9, "oh", "ee"), (5.5, 62, .4, "ah", None), (6, 64, 1.2, "oh", "ah")]
        if name in ("groove", "drop"):
            for r in range(n // 2):
                if name == "groove" and r % 2 == 0: continue
                for q, nt, d, v0, v1 in talk:
                    m.put("vox", voice(nt, d * m.beat, v0, v1, .02, .0, .01, .04, -.6), (b0 + r * 2) * 4 + q, .55)
                    if name == "drop": m.put("vox", pluck(nt + 12, d * m.beat, (800, 5000, .3), "saw"), (b0 + r * 2) * 4 + q, .3, -.3)
        if name in ("break", "drop"):
            for r in range(n // 4):
                for q, nt in ((0, 59), (3, 62), (4, 64), (8, 67), (11, 66), (12, 62)):
                    for k in range(3): m.put("gang", voice(nt - (12 if k == 2 else 0) + rng.uniform(-.15, .15), 1.9 * m.beat, "oh", None, .2, .3, .05, .2), (b0 + r * 4) * 4 + q + rng.uniform(0, .03), .4, (k - 1) * .7)
        if name == "drop":
            m.put("fx", crash(1.0), b0 * 4, .7); m.put("fx", impact(), b0 * 4, .8); fill(m, b0 + n - 1, S, "x")
        if name == "break":
            for b in range(b0, b0 + n):
                for q in (1, 3): m.put("drums", C, b * 4 + q, .6)
    d = m.duck(.7, .22); B = m.bus
    fl = m.auto([(0, 500), (4, 5000), (12, 9000), (12.02, 17000), (20, 17000), (20.1, 1500), (28, 12000), (28.02, 17000), (36, 17000), (40, 1200)])
    mus = sweep_lp(B["clav"] * .9 + B["pad"] * .7, fl) * (.4 + .6 * d) + B["saws"] * d * .8
    vx = B["vox"] + pingpong(B["vox"], m.beat * .75, .4) * .4 + B["gang"] * .7
    wet = reverb(mus * .3 + vx * .6 + B["drums"] * .22, 1.7)
    x = B["kick"] * .98 + B["bass"] * d * .62 + mus * .66 + vx * .46 + B["drums"] * .58 + B["hats"] * .36 + B["perc"] * .4 + B["fx"] * .45 + wet * .28
    return "Neon Prairie", "electro funk", bpm, sec, "four", master(x, 2.0, sec, int(round(m.beat * 4 * SR)))[:m.total]


ORDER = [("deep", deep), ("house", house), ("bounce", bounce), ("velvet", velvet), ("siren", siren), ("neon", neon)]

if __name__ == "__main__":
    proj = sys.argv[1]; only = sys.argv[2:]
    out = os.path.join(proj, "assets/audio/club_music"); os.makedirs(out, exist_ok=True)
    path = os.path.join(proj, "data/club/music.json"); os.makedirs(os.path.dirname(path), exist_ok=True)
    data = json.load(open(path)) if os.path.exists(path) else {}
    old = {t["id"]: t for t in data.get("tracks", [])}
    start = 0.0; tracks = []
    for tid, fn in ORDER:
        if only and tid not in only:
            t = old[tid]; t["start"] = round(start, 4); tracks.append(t); start += t["bars"] * 240.0 / t["bpm"]; continue
        rng.bit_generator.state = np.random.default_rng(216).bit_generator.state
        title, style, bpm, sec, pulse, x = fn()
        wav = "/tmp/club_%s.wav" % tid
        with wave.open(wav, "wb") as w:
            w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
            dith = np.random.default_rng(1).uniform(-.5, .5, x.shape)
            w.writeframes((x * 32767 + dith).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4.5", "-map_metadata", "-1", os.path.join(out, tid + ".ogg")], check=True)
        bars = sec[-1][1] + sec[-1][2]
        tracks.append({"id": tid, "title": title, "style": style, "file": "res://assets/audio/club_music/%s.ogg" % tid, "bpm": round(bpm, 6), "bars": bars, "start": round(start, 4),
                       "pulse": pulse, "sections": [{"name": n, "bar": b, "bars": k, "energy": e} for n, b, k, e in sec]})
        start += bars * 240.0 / bpm
        print(tid, title, "%.2f bpm %d bars %.2fs" % (bpm, bars, bars * 240 / bpm), "peak %.2f rms %.1f dB" % (np.abs(x).max(), 20 * np.log10(np.sqrt((x ** 2).mean()))), flush=True)
    data["set_seconds"] = round(start, 4); data["tracks"] = tracks
    json.dump(data, open(path, "w"), indent=1)
    print("set", start)
