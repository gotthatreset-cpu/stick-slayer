"""Make the game's own sounds, from nothing but arithmetic.

    "<Blender>/5.x/python/bin/python.exe" tools/audio/make_sounds.py [id ...]
    "<Blender>/5.x/python/bin/python.exe" tools/audio/measure.py

Writes assets/audio/sfx/<id>.ogg, <id>_2.ogg and so on. No recording and no
library goes into them, so there is nobody to credit. The same seed gives the
same file. What each is for, and how loud it is played, is in
scripts/audio/sound_bank.gd; docs/EFFECTS.md has the measurements.

Everything has some of itself between 300 and 3000 Hz: that is all a phone's
speaker has, and a boom made only of bass is silence on one.
"""

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ogg  # noqa: E402

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "sfx")
TAU = 2 * np.pi


# ------------------------------------------------------------------ the tools

def span(seconds):
    return np.arange(int(seconds * RATE)) / RATE


SAD = {4: 3, 9: 8, 11: 10}  # nothing in this game is in a major key


def note(semitones, root=523.25):
    """So many semitones over a low G sharp, in minor whatever was asked for."""
    semitones = semitones // 12 * 12 + SAD.get(semitones % 12, semitones % 12)
    return root * 0.794 * 2 ** (semitones / 12.0)


def sweep(t, points):
    """A curve through (second, value) points, smooth in pitch."""
    at, values = zip(*points)
    return np.exp(np.interp(t, at, np.log(np.maximum(values, 1e-6))))


def phase(hz, t):
    return TAU * np.cumsum(np.broadcast_to(hz, t.shape)) / RATE


def tone(hz, t, parts=(1.0,)):
    """Sines at whole multiples of hz, which may move; parts are how loud."""
    p = phase(hz, t)
    return sum(a * np.sin(p * (k + 1)) for k, a in enumerate(parts))


def hit(t, fall, rise=0.002):
    """Struck at once, dying away over about `fall` seconds."""
    return np.minimum(t / rise, 1.0) * np.exp(-t / fall * 2.2)


def swell(t, up, hold, down):
    return np.interp(t, [0, up, up + hold, up + hold + down], [0, 1, 1, 0]) ** 1.5


def band(x, low, high, steep=2.0):
    """Keep what is between low and high, with soft shoulders."""
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    keep = np.ones_like(f)
    if low > 0:
        keep *= 1 / (1 + (low / np.maximum(f, 1e-3)) ** (2 * steep))
    if high > 0:
        keep *= 1 / (1 + (f / high) ** (2 * steep))
    return np.fft.irfft(np.fft.rfft(x) * np.sqrt(keep), len(x))


def moving(x, hz, sharp=2.0):
    """A band that follows hz: what turns hiss into a whoosh."""
    low = part = 0.0
    out = np.empty_like(x)
    f = 2 * np.sin(np.pi * np.minimum(np.broadcast_to(hz, x.shape), RATE / 7) / RATE)
    q = 1.0 / sharp
    for i in range(len(x)):
        low += f[i] * part
        high = x[i] - low - q * part
        part += f[i] * high
        out[i] = part
    return out


def voice(x, formants):
    """Give a buzz a mouth: (hz, width, loudness) each."""
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    shape = 0.04 + sum(a * np.exp(-((f - hz) / wide) ** 2) for hz, wide, a in formants)
    return np.fft.irfft(np.fft.rfft(x) * shape, len(x))


def buzz(hz, t, dull=1.0):
    """A saw made of as many sines as fit, so that it never screeches."""
    many = int(min(9000 / float(np.max(hz)), 40))
    return tone(hz, t, [1.0 / (k + 1) ** dull for k in range(many)])


def bell(hz, t, fall, ratios=(1, 2.76, 5.40, 8.93), loud=(1, 0.45, 0.2, 0.08)):
    out = np.zeros_like(t)
    for r, a in zip(ratios, loud):
        if hz * r < 12000:
            out += a * np.sin(TAU * hz * r * t) * hit(t, fall / r ** 0.55)
    return out


def mallet(hz, t, fall=0.35):
    """Wood with a felt head: warm, and over soon."""
    return (np.sin(TAU * hz * t) * hit(t, fall, 0.003) + 0.35 * np.sin(TAU * hz * 4 * t) * hit(t, fall * 0.22)
            + 0.10 * np.sin(TAU * hz * 9.2 * t) * hit(t, 0.03))


def brass(hz, t, bright=1.0):
    """Opens up as it gets louder, as a horn does. Give it an envelope after."""
    lip = 1 + 0.004 * np.sin(TAU * 5.2 * t) * np.minimum(t / 0.3, 1)
    open_ = np.minimum(t / 0.07, 1.0) * bright
    p = phase(hz * lip, t)
    top = float(np.max(hz))
    return sum(np.sin(p * k) * np.exp(-(k - 1) / (0.8 + 3.0 * open_)) for k in range(1, 12) if top * k < 9000)


def lay(seconds, *things):
    """(second, sound, loudness) each, into one."""
    out = np.zeros(int(seconds * RATE))
    for at, x, loud in things:
        i = int(at * RATE)
        n = min(len(x), len(out) - i)
        if n > 0:
            out[i:i + n] += x[:n] * loud
    return out


def even(x):
    return x / max(np.abs(x).max(), 1e-9)


def room(x, seconds, wet, rng, dull=3500):
    """A few walls round it."""
    t = span(seconds)
    tail = band(rng.standard_normal(len(t)), 250, dull) * np.exp(-t / seconds * 5.0)
    tail[:int(0.008 * RATE)] = 0
    size = len(x) + len(tail)
    wetted = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(tail, size), size)
    wetted *= np.sqrt(np.mean(x ** 2) / max(np.mean(wetted[:len(x)] ** 2), 1e-12))
    out = wetted * wet
    out[:len(x)] += x
    return out


def drive(x, much):
    """Press it into a soft ceiling: thick, and heard on a small speaker."""
    return np.tanh(even(x) * much) / np.tanh(much)


def loudest(x, window=0.05):
    """RMS of its loudest twentieth of a second, which is what one hears."""
    n = min(int(window * RATE), len(x))
    sums = np.cumsum(np.concatenate([[0.0], x ** 2]))
    return np.sqrt(((sums[n:] - sums[:-n]) / n).max())


def finished(x, level, loop=False):
    """No hum under it, no click at either end, and as loud as it should be."""
    x = band(x - x.mean(), 45, 0)
    if loop:
        # The end laid over the beginning, so that the seam is not one.
        n = int(0.5 * RATE)
        up = np.sin(np.linspace(0, np.pi / 2, n))
        x = np.concatenate([x[:n] * up + x[-n:] * up[::-1], x[n:-n]])
    else:
        # Cut what nobody hears off the end, then let both ends down gently.
        heard = np.nonzero(np.abs(x) > np.abs(x).max() * 0.0025)[0]
        x = x[:min(heard[-1] + int(0.02 * RATE), len(x))].copy()
        up, down = int(0.0015 * RATE), min(int(0.03 * RATE), len(x) // 4)
        x[:up] *= np.linspace(0, 1, up)
        x[-down:] *= np.linspace(1, 0, down) ** 1.5
        x = np.concatenate([np.zeros(60), x, np.zeros(64)])
    x = x * 10 ** (level / 20) / loudest(x)
    limit = 10 ** (-2.0 / 20)
    if np.abs(x).max() > limit:
        x = np.tanh(x / limit * 0.9) * limit  # rounds the few tops off
    return x


# ------------------------------------------------------------- the fight

def swish(rng, k):
    t = span(0.17 + 0.02 * (k % 3))
    end = t[-1]
    up = 1.0 + 0.10 * (k - 2)
    hz = sweep(t, [(0, 700 * up), (end * 0.42, 2700 * up), (end, 900 * up)])
    air = moving(band(rng.standard_normal(len(t)), 0, 4200), hz, 1.6)
    return band(air, 0, 4200) * np.sin(np.pi * np.minimum(t / end, 1) ** 0.75) ** 2


def swish_big(rng, k):
    t = span(0.42)
    hz = sweep(t, [(0, 260), (0.20, 1500 + 200 * k), (0.42, 300)])
    air = moving(rng.standard_normal(len(t)), hz, 2.2)
    return (air + 0.25 * tone(hz * 0.25, t, (1, 0.5))) * np.sin(np.pi * t / t[-1]) ** 2


def hit_soft(rng, k):
    """A fist into a pillow with something in it."""
    t = span(0.20)
    f = 1 + 0.09 * (k - 1.5)
    body = tone(sweep(t, [(0, 330 * f), (0.05, 165 * f), (0.2, 105 * f)]), t, (1, 0.5, 0.2)) * hit(t, 0.11)
    slap = band(rng.standard_normal(len(t)), 350, 2100 * f) * hit(t, 0.035, 0.001)
    wet = tone(sweep(t, [(0, 520 * f), (0.07, 260 * f), (0.2, 200)]), t) * hit(t, 0.05, 0.006)
    return drive(body + slap * 0.9 + wet * 0.35, 1.5)


def modes(rng, t, hz, fall, spread=0.0):
    """Something struck that rings at several places at once."""
    return sum(a * np.sin(TAU * h * (1 + rng.uniform(-spread, spread)) * t) * hit(t, fall / (1 + n * 0.35), 0.001)
               for n, (h, a) in enumerate(hz))


def hit_hard(rng, k):
    """Wood and stone."""
    t = span(0.20)
    f = 1 + 0.08 * (k - 1.5)
    knock = modes(rng, t, [(390 * f, 1.0), (910 * f, 0.7), (1540 * f, 0.45), (2380 * f, 0.2)], 0.09, 0.03)
    click = band(rng.standard_normal(len(t)), 900, 4200) * hit(t, 0.014, 0.0006)
    thump = tone(sweep(t, [(0, 210 * f), (0.2, 95)]), t, (1, 0.4)) * hit(t, 0.10)
    return drive(knock * 0.8 + click * 0.9 + thump * 0.7, 1.4)


def hit_ice(rng, k):
    """Glass that does not break."""
    t = span(0.26)
    f = 1 + 0.07 * (k - 1.0)
    ring = modes(rng, t, [(1240 * f, 1.0), (1985 * f, 0.6), (2870 * f, 0.40), (4150 * f, 0.15)], 0.16, 0.02)
    crunch = band(rng.standard_normal(len(t)), 1200, 4800) * hit(t, 0.022, 0.0006)
    thump = tone(sweep(t, [(0, 260), (0.2, 120)]), t, (1, 0.4)) * hit(t, 0.08)
    return ring * 0.55 + crunch * 0.6 + thump * 0.7


def hit_crit(rng, k):
    """The same blow, and a blade that rings with it."""
    t = span(0.55)
    f = [1.0, 1.06, 0.95][k]
    ring = modes(rng, t, [(1046 * f, 0.9), (1661 * f, 0.7), (2350 * f, 0.5), (3290 * f, 0.25), (4480 * f, 0.1)],
                 0.42, 0.01) * (1 + 0.25 * np.sin(TAU * 11 * t))
    crack = band(rng.standard_normal(len(t)), 500, 4500) * hit(t, 0.03, 0.0006)
    thump = tone(sweep(t, [(0, 400), (0.06, 170), (0.3, 80)]), t, (1, 0.6, 0.3)) * hit(t, 0.20)
    return drive(ring * 0.42 + crack * 1.1 + thump * 1.2, 1.6)


def hit_titan(rng, k):
    """Once in fifteen seconds: the ground gives way."""
    t = span(1.7)
    boom = drive(tone(sweep(t, [(0, 260), (0.07, 110), (0.5, 58), (1.7, 42)]), t, (1, 0.8, 0.5, 0.35, 0.2))
                 * hit(t, 0.85, 0.001), 2.6)
    crack = band(rng.standard_normal(len(t)), 250, 5200) * hit(t, 0.09, 0.0005)
    ring = modes(rng, t, [(392, 0.8), (587, 0.6), (784, 0.5), (1175, 0.3)], 1.0)
    stones = []
    for _i in range(26):
        at = rng.uniform(0.10, 1.1)
        s = span(0.05)
        stone = band(rng.standard_normal(len(s)), 300, rng.uniform(1200, 3200)) * hit(s, 0.03)
        stones.append((at, stone, rng.uniform(0.15, 0.6) * np.exp(-at * 1.6)))
    return room(boom + crack * 1.1 + ring * 0.25 + lay(1.7, *stones) * 0.8, 0.9, 0.3, rng)


# ------------------------------------------------------------- the monsters

def mob_squeak(rng, k):
    """Small ones. A rasp, from a throat that has not been used for years."""
    t = span(0.17 + 0.02 * k)
    shape = [[(0, 780), (0.05, 1350), (0.2, 720)], [(0, 1100), (0.04, 1500), (0.10, 1050), (0.2, 1250)],
             [(0, 620), (0.07, 1120), (0.2, 900)], [(0, 1400), (0.06, 900), (0.12, 1200), (0.22, 700)]][k]
    hz = sweep(t, shape) * 0.46 * (1 + 0.05 * np.sin(TAU * 47 * t))
    cry = even(voice(buzz(hz, t, 0.8), [(900, 420, 1.0), (1900, 600, 0.45)])) * (0.6 + 0.4 * np.sin(phase(58, t)))
    rasp = even(band(rng.standard_normal(len(t)), 900, 3600)) * 0.35
    return drive(cry + rasp, 1.8) * swell(t, 0.012, 0.06, t[-1] - 0.075)


def mob_grunt(rng, k):
    """Big ones. "Oof"."""
    t = span(0.26)
    low = [112, 94, 126, 82][k]
    hz = sweep(t, [(0, low * 1.15), (0.05, low * 1.3), (0.26, low * 0.75)]) * (1 + 0.03 * np.sin(TAU * 41 * t))
    mouth = [(560, 190, 1.0), (980, 240, 0.7), (2300, 400, 0.12)]
    breath = band(rng.standard_normal(len(t)), 400, 1800) * 0.16
    return drive(voice(buzz(hz, t, 0.9), mouth) + breath, 1.8) * swell(t, 0.02, 0.05, 0.18)


def mob_chirp(rng, k):
    """Those that fly: a croak."""
    a, b = [(1180, 1480), (1480, 1110), (990, 1320)][k]
    t = span(0.22)
    hz = np.where(t < 0.085, a, b) * (1 + 0.03 * np.sin(TAU * 22 * t))
    two = swell(t, 0.01, 0.03, 0.05) + np.interp(t, [0.085, 0.10, 0.14, 0.22], [0, 1, 0.8, 0]) ** 1.5
    hz = hz * 0.62
    air = moving(rng.standard_normal(len(t)), hz * 2, 3.0) * 0.45
    return drive(even(tone(hz, t, (1, 0.5, 0.35, 0.2)) * (0.55 + 0.45 * np.sin(phase(71, t)))) + air, 1.8) * two


def mob_pop(rng, k):
    """And gone: something wet, and the weight of it."""
    t = span(0.30)
    f = 1 + 0.12 * (k - 1.5)
    bubble = tone(sweep(t, [(0, 240 * f), (0.055, 980 * f), (0.3, 1000 * f)]), t, (1, 0.3, 0.1)) * swell(
        t, 0.006, 0.03, 0.035)
    puff = moving(rng.standard_normal(len(t)), sweep(t, [(0, 1500 * f), (0.3, 420)]), 1.2) * hit(t, 0.16, 0.012)
    thump = tone(sweep(t, [(0, 240 * f), (0.15, 110)]), t, (1, 0.5)) * hit(t, 0.08)
    wet = moving(rng.standard_normal(len(t)), sweep(t, [(0, 420 * f), (0.07, 900 * f), (0.3, 240)]), 3.0) * hit(t, 0.13, 0.006)
    return lay(0.34, (0.0, bubble, 0.25), (0.0, even(wet), 0.9), (0.045, puff, 0.45), (0.02, thump, 1.0))


def mob_crumble(rng, k):
    """Gone, for those made of stone and ice."""
    out = [(0.0, hit_hard(rng, k), 0.9)]
    for i in range(9):
        s = span(0.06)
        f = rng.uniform(500, 1700)
        bit = modes(rng, s, [(f, 1), (f * 2.3, 0.5)], 0.03) + band(
            rng.standard_normal(len(s)), 600, 3500) * hit(s, 0.02)
        out.append((0.03 + 0.28 * (i / 9) ** 1.4 + rng.uniform(0, 0.02), bit, 0.7 * 0.83 ** i))
    return lay(0.46, *out)


def boss_roar(rng, k):
    t = span(1.15)
    low = [74, 60][k]
    wander = band(rng.standard_normal(len(t)), 0, 30, 1.0)
    hz = sweep(t, [(0, low * 0.8), (0.18, low * 1.5), (0.6, low * 1.25), (1.15, low * 0.6)]) * (
        1 + 0.03 * even(wander))
    growl = 0.62 + 0.38 * np.sin(phase(27 + 5 * k, t) + 1.5 * np.sin(TAU * 3 * t))
    throat = even(voice(buzz(hz, t, 0.7), [(430, 160, 1.0), (850, 260, 0.9), (1700, 420, 0.4)]))
    second = even(voice(buzz(hz * 1.503, t, 0.9), [(600, 200, 1.0), (1250, 320, 0.5)]))
    breath = band(rng.standard_normal(len(t)), 300, 2200) * 0.18
    x = drive((throat + 0.5 * second + breath) * growl, 2.2)
    return room(x * swell(t, 0.10, 0.45, 0.60), 0.8, 0.28, rng, 2200)


def boss_thud(rng, k):
    """Its foot, or its whole weight."""
    t = span(0.75)
    f = [1.0, 0.88][k]
    boom = drive(tone(sweep(t, [(0, 190 * f), (0.08, 88 * f), (0.7, 48)]), t, (1, 0.8, 0.5, 0.3)) * hit(t, 0.42), 2.2)
    dirt = band(rng.standard_normal(len(t)), 180, 1500) * hit(t, 0.16, 0.002)
    return boom + dirt * 0.6


def boss_down(rng, k):
    """Beaten: it runs out of breath, and then of legs."""
    t = span(0.85)
    hz = sweep(t, [(0, 165), (0.25, 130), (0.85, 52)]) * (1 + 0.035 * np.sin(TAU * 17 * t))
    moan = drive(voice(buzz(hz, t, 0.8), [(520, 190, 1.0), (940, 260, 0.6)]), 1.8) * swell(t, 0.04, 0.3, 0.5)
    return room(lay(1.6, (0, moan, 0.8), (0.62, boss_thud(rng, 0), 1.1)), 0.6, 0.2, rng, 2000)


def boss_tick(rng, k):
    """Wood on wood. The second is the tock."""
    t = span(0.09)
    f = [1.0, 0.80][k]
    return modes(rng, t, [(1180 * f, 1.0), (1890 * f, 0.5), (3010 * f, 0.22)], 0.055) + band(
        rng.standard_normal(len(t)), 900, 3800) * hit(t, 0.008, 0.0005) * 0.5


# ------------------------------------------------------------- what they leave

def coin(rng, k):
    """One note, so that the game can play a scale with it."""
    t = span(0.34)
    f = 1318.5 * [1.0, 1.003, 0.997][k]
    ting = bell(f, t, 0.26, (1, 2.41, 3.87, 5.2), (1, 0.50, 0.28, 0.1))
    return ting + band(rng.standard_normal(len(t)), 2200, 6500) * hit(t, 0.006, 0.0005) * 0.4


def coin_drop(rng, k):
    """A handful of them on the ground, not yet his."""
    out = []
    for i in range(4):
        t = span(0.14)
        f = rng.choice([880.0, 987.8, 1174.7, 1318.5]) * rng.uniform(0.98, 1.02)
        x = bell(f, t, 0.07, (1, 2.41, 3.9), (1, 0.6, 0.3)) + band(
            rng.standard_normal(len(t)), 600, 3000) * hit(t, 0.012) * 0.5
        out.append((0.055 * i + rng.uniform(0, 0.02), x, 0.9 * 0.75 ** i))
    return lay(0.42, *out)


def gem_ping(rng, k):
    t = span(0.6)
    root = note([7, 12, 14][k], 1046.5)
    return lay(0.75, (0, bell(root, t, 0.45, (1, 2.0, 3.01, 4.2), (1, 0.3, 0.25, 0.1)), 1.0),
               (0.07, bell(root * 1.498, t, 0.40, (1, 2.0, 3.01), (1, 0.3, 0.2)), 0.6))


def chest_open(rng, k):
    """Latch, hinge, and light coming out."""
    t = span(0.30)
    stick = (np.sin(phase(sweep(t, [(0, 24), (0.3, 62)]), t)) > 0.86).astype(float)
    creak = even(voice(band(stick, 100, 5000), [(620, 140, 1.0), (1150, 200, 0.8)]) * swell(t, 0.04, 0.14, 0.12))
    out = [(0.0, hit_hard(rng, 2), 0.8), (0.05, creak, 0.45)]
    for i, s in enumerate([0, 4, 7, 12, 16]):
        b = span(0.8)
        out.append((0.26 + i * 0.055, bell(note(s, 783.99), b, 0.55, (1, 2.0, 3.0, 4.2), (1, 0.35, 0.2, 0.08)), 0.55))
    return room(lay(1.5, *out), 0.5, 0.18, rng, 5000)


def xp_blip(rng, k):
    t = span(0.12)
    f = [880, 988][k]
    return tone(sweep(t, [(0, f), (0.05, f * 1.5), (0.12, f * 1.52)]), t, (1, 0.15)) * swell(t, 0.008, 0.02, 0.085)


def stardust(rng, k):
    """Going up, out of sight."""
    out = []
    for i, s in enumerate([0, 7, 12, 16, 19, 24]):
        t = span(0.95)
        out.append((i * 0.075, bell(note(s, 587.33), t, 0.8, (1, 2.003, 3.0, 5.1), (1, 0.30, 0.2, 0.06))
                    * (1 + 0.2 * np.sin(TAU * 7 * t)), 0.8 - i * 0.05))
    return room(lay(1.5, *out), 0.9, 0.35, rng, 6000)


# ------------------------------------------------------------- what he gains

def level_up(rng, k):
    out = []
    for i, s in enumerate([0, 4, 7, 12]):
        t = span(0.9)
        out.append((i * 0.075, mallet(note(s), t, 0.6) + 0.35 * bell(note(s + 12), t, 0.5), 0.85))
    t = span(0.85)
    chord = sum(brass(note(s, 261.63), t, 0.6) for s in (0, 4, 7, 12)) * swell(t, 0.05, 0.22, 0.55)
    out.append((0.225, even(chord), 0.55))
    air = moving(rng.standard_normal(len(t)), sweep(t, [(0, 900), (0.4, 5200)]), 1.4)
    out.append((0.0, air * swell(t, 0.28, 0.02, 0.45), 0.16))
    return room(lay(1.35, *out), 0.6, 0.2, rng, 5000)


def learn(rng, k):
    """A node on the tree."""
    t = span(0.6)
    return room(lay(0.75, (0.0, mallet(note(0), t, 0.4), 0.9), (0.07, mallet(note(7), t, 0.45), 0.8),
                    (0.07, bell(note(19), t, 0.4), 0.22)), 0.35, 0.16, rng, 4500)


def learn_skill(rng, k):
    """A whole new trick."""
    out = []
    for at, s in ((0, 0), (0.10, 5), (0.20, 9), (0.34, 12), (0.46, 17)):
        t = span(1.0)
        out.append((at, mallet(note(s), t, 0.7) + 0.4 * bell(note(s + 12), t, 0.7), 0.8))
    return room(lay(1.6, *out), 0.8, 0.28, rng, 5500)


def gear_buy(rng, k):
    """On the anvil, and his."""
    t = span(0.6)
    clank = modes(rng, t, [(698, 1.0), (1108, 0.7), (1567, 0.5), (2489, 0.3), (3322, 0.12)], 0.34) + band(
        rng.standard_normal(len(t)), 700, 4500) * hit(t, 0.016, 0.0006)
    return room(lay(0.95, (0, clank, 0.9), (0.13, clank, 0.52),
                    (0.22, mallet(note(7), t, 0.4), 0.6), (0.29, mallet(note(12), t, 0.45), 0.7)), 0.4, 0.15, rng)


def gear_level(rng, k):
    """A small hammer. The game plays it higher the further the piece is."""
    t = span(0.20)
    return modes(rng, t, [(784 * [1, 1.004, 0.996][k], 1.0), (1568, 0.5), (2352, 0.22)], 0.14, 0.004) + band(
        rng.standard_normal(len(t)), 1000, 4500) * hit(t, 0.008, 0.0005) * 0.5


def gear_tenth(rng, k):
    """Every tenth level counts for more."""
    t = span(0.9)
    out = [(0, gear_buy(rng, 0), 0.6)]
    for i, s in enumerate([0, 7, 12]):
        out.append((0.10 + i * 0.07, mallet(note(s), t, 0.6) + 0.4 * bell(note(s + 12), t, 0.5), 0.8))
    return room(lay(1.2, *out), 0.5, 0.2, rng)


def nope(rng, k):
    """Not now. Said kindly."""
    t = span(0.11)
    two = [tone(hz, t, (1, 0.55, 0.3, 0.12)) * swell(t, 0.008, 0.04, 0.06) for hz in (233, 196)]
    return lay(0.27, (0, two[0], 1), (0.115, two[1], 1))


def ui_open(rng, k):
    t = span(0.16)
    return moving(rng.standard_normal(len(t)), sweep(t, [(0, 600), (0.16, 2100)]), 1.5) * np.sin(
        np.pi * t / t[-1]) ** 2 + 0.35 * tone(sweep(t, [(0, 320), (0.16, 520)]), t) * swell(t, 0.03, 0.04, 0.08)


def ui_close(rng, k):
    return ui_open(rng, k)[::-1]


def brew(rng, k):
    """Three swallows and a hiccup of stars."""
    out = []
    for i in range(3):
        t = span(0.11)
        out.append((i * 0.12, tone(sweep(t, [(0, 250 + 40 * i), (0.07, 520 + 70 * i), (0.11, 560)]), t, (1, 0.35))
                    * swell(t, 0.01, 0.03, 0.06), 0.9))
    for i, s in enumerate([12, 16, 19]):
        out.append((0.38 + i * 0.06, bell(note(s), span(0.6), 0.45), 0.45))
    return room(lay(1.1, *out), 0.4, 0.18, rng)


# ------------------------------------------------------------- the nine skills

def skill_flurry(rng, k):
    return lay(0.42, *[(i * 0.055, swish(rng, i), 0.6 + 0.1 * i) for i in range(5)])


def skill_heavy(rng, k):
    """Two fists knocked together, and heat coming off them."""
    t = span(0.75)
    thump = drive(tone(sweep(t, [(0, 230), (0.1, 110), (0.7, 70)]), t, (1, 0.8, 0.5, 0.25)) * hit(t, 0.34), 2.0)
    heat = moving(rng.standard_normal(len(t)), sweep(t, [(0, 300), (0.35, 1300), (0.75, 500)]), 1.3) * swell(
        t, 0.2, 0.12, 0.4)
    crackle = np.zeros_like(t)
    for at in rng.integers(int(0.12 * RATE), int(0.6 * RATE), 22):
        crackle[at:at + 30] += rng.uniform(-1, 1) * np.linspace(1, 0, 30)
    return lay(0.9, (0, thump, 0.8), (0.09, thump, 0.9), (0.1, heat, 0.30), (0, band(crackle, 500, 4000), 0.9))


def skill_storm(rng, k):
    """It picks up."""
    t = span(0.85)
    spin = 0.6 + 0.4 * np.sin(phase(sweep(t, [(0, 3), (0.6, 9), (0.85, 9)]), t))
    air = moving(rng.standard_normal(len(t)), sweep(t, [(0, 350), (0.5, 1900), (0.85, 1200)]) * (0.8 + 0.4 * spin), 2.0)
    steel = modes(rng, t, [(1320, 0.6), (1980, 0.5), (2790, 0.25)], 1.2) * spin
    return (air * 0.8 + steel * 0.16) * swell(t, 0.25, 0.25, 0.35)


def storm_loop(rng, k):
    """It blows. Runs round without a seam."""
    t = span(3.5)  # half a second is lost in the join
    # Every wobble goes round a whole number of times in the three that are left.
    spin = 0.5 + 0.5 * np.sin(TAU * 7 * t)
    air = moving(rng.standard_normal(len(t)), 700 + 800 * spin + 180 * np.sin(TAU * t / 3), 1.8)
    air = band(air, 0, 3500)
    steel = np.sin(TAU * 1320 * t) * 0.5 + np.sin(TAU * 1981 * t) * 0.35
    return air * (0.45 + 0.55 * spin) + steel * 0.035 * spin ** 2


def skill_titan(rng, k):
    """It gathers."""
    t = span(1.0)
    hz = sweep(t, [(0, 98), (1.0, 294)])
    shake = 0.75 + 0.25 * np.sin(phase(sweep(t, [(0, 6), (1.0, 19)]), t))
    hum = sum(buzz(hz * d, t, 1.3) for d in (1.0, 1.006, 0.5, 1.498)) * shake
    air = moving(rng.standard_normal(len(t)), sweep(t, [(0, 400), (1.0, 3400)]), 2.4)
    up = np.minimum(t / 0.85, 1) ** 1.8 * np.interp(t, [0, 0.9, 1.0], [1, 1, 0])
    return room(drive(even(hum) + air * 0.4, 1.5) * up, 0.35, 0.2, rng)


def skill_warcry(rng, k):
    """A horn, and the hills answering."""
    t = span(1.0)
    hz = sweep(t, [(0, 185), (0.06, 220), (0.42, 220), (0.46, 329.6), (1.0, 329.6)])
    blown = np.interp(t, [0, 0.05, 0.36, 0.44, 0.5, 0.75, 1.0], [0, 1, 0.85, 0.6, 1, 0.9, 0])
    x = drive((brass(hz, t, 1.3) + 0.45 * brass(hz * 1.4983, t, 0.9)) * blown, 1.5)
    drum = boss_thud(rng, 0)
    return room(lay(1.2, (0, x, 0.8), (0.0, drum, 0.5), (0.44, drum, 0.6)), 1.1, 0.4, rng, 2600)


def skill_breath(rng, k):
    """All the air there is."""
    t = span(1.0)
    air = moving(rng.standard_normal(len(t)), sweep(t, [(0, 500), (0.55, 2100), (1.0, 900)]), 1.5) * swell(
        t, 0.5, 0.05, 0.42)
    out = [(0, air, 0.8)]
    for i, s in enumerate([0, 4, 7, 11, 14]):
        b = span(0.8)
        out.append((0.30 + i * 0.06, np.sin(TAU * note(s) * b) * swell(b, 0.08, 0.1, 0.6)
                    + 0.2 * np.sin(TAU * note(s + 12) * b) * swell(b, 0.05, 0.05, 0.4), 0.26))
    return room(lay(1.5, *out), 0.6, 0.25, rng, 5000)


def skill_quickstep(rng, k):
    t = span(0.55)
    air = moving(rng.standard_normal(len(t)), sweep(t, [(0, 500), (0.22, 3200), (0.55, 1700)]), 2.0) * swell(
        t, 0.16, 0.05, 0.33)
    zip_ = tone(sweep(t, [(0, 330), (0.2, 990), (0.55, 1180)]), t, (1, 0.3, 0.12)) * swell(t, 0.06, 0.08, 0.3)
    steps = [(0.04 + i * 0.055, hit_hard(rng, i % 4), 0.28) for i in range(5)]
    return lay(0.65, (0, band(air, 0, 3800), 0.85), (0, zip_, 0.22), *steps)


def skill_fortune(rng, k):
    """It rains money."""
    out = []
    scale = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]
    for i in range(16):
        s = scale[min(int(i * 0.7), 10)] + (0 if i % 2 else -5)
        out.append((0.9 * (i / 16) ** 1.25 + rng.uniform(0, 0.012),
                    bell(note(s, 659.26), span(0.4), 0.3, (1, 2.41, 3.87), (1, 0.5, 0.25)), 0.5 + 0.02 * i))
    return room(lay(1.5, *out), 0.6, 0.22, rng, 6000)


def skill_rewind(rng, k):
    """A clock, the wrong way round, faster and faster."""
    t = span(0.75)
    chime = (mallet(note(7), t, 0.8) + 0.6 * bell(note(12), t, 0.7) + 0.5 * mallet(note(0), t, 0.8))[::-1]
    out = [(0, chime, 0.7)]
    at, step, i = 0.0, 0.15, 0
    while at < 0.72:
        out.append((at, boss_tick(rng, i % 2), 0.45))
        at += step
        step = max(step * 0.82, 0.035)
        i += 1
    air = moving(rng.standard_normal(len(t)), sweep(t, [(0, 2600), (0.75, 700)]), 2.0) * swell(t, 0.55, 0.02, 0.17)
    out += [(0, air, 0.28), (0.75, mallet(note(12), span(0.4), 0.3), 0.6)]
    return room(lay(1.1, *out), 0.4, 0.18, rng)


def skill_end(rng, k):
    t = span(0.35)
    return moving(rng.standard_normal(len(t)), sweep(t, [(0, 1500), (0.35, 350)]), 1.5) * swell(t, 0.04, 0.05, 0.26)


def skill_ready(rng, k):
    t = span(0.3)
    return lay(0.36, (0, mallet(note(7), t, 0.18), 0.8), (0.055, mallet(note(12), t, 0.22), 0.9))


# ------------------------------------------------------------- the big moments

def boss_arrives(rng, k):
    """Drums, and something low that does not mean well."""
    t = span(0.95)
    low = sum(brass(hz, t, 1.2) for hz in (98, 146.8, 155.6)) * swell(t, 0.04, 0.35, 0.55)
    return room(lay(1.35, (0.0, boss_thud(rng, 0), 0.9), (0.16, boss_thud(rng, 0), 0.7), (0.32, boss_thud(rng, 1), 1.1),
                    (0.32, drive(low, 1.7), 0.75)), 0.9, 0.3, rng, 2400)


def boss_lost(rng, k):
    """Next time. It goes down, but it ends on a kind note."""
    out = []
    for at, s in ((0, 7), (0.17, 4), (0.34, 0), (0.62, 2)):
        t = span(0.9)
        out.append((at, mallet(note(s, 392), t, 0.65) + 0.25 * np.sin(TAU * note(s, 196) * t) * swell(t, 0.05, 0.1, 0.6),
                    0.8))
    return room(lay(1.6, *out), 0.8, 0.28, rng, 3000)


def fanfare(rng, chords, long, end):
    """chords: (second, semitones, how long)."""
    out = []
    for at, notes, lasts in chords:
        t = span(lasts + 0.35)
        horns = sum(brass(note(s, 261.63), t, 0.95) for s in notes) * swell(t, 0.03, lasts, 0.32)
        out.append((at, even(horns), 0.75))
        for s in notes:
            out.append((at, mallet(note(s), span(0.8), 0.5), 0.20))
        out.append((at, boss_thud(rng, 0), 0.35))
    return room(lay(long, *out), end, 0.3, rng, 4200)


def victory(rng, k):
    return fanfare(rng, [(0, (0, 4, 7), 0.10), (0.16, (0, 4, 7), 0.08), (0.30, (5, 9, 12), 0.18),
                         (0.56, (7, 11, 14, 19), 0.62)], 1.8, 0.8)


def world_done(rng, k):
    """The long one. He has earned it."""
    x = fanfare(rng, [(0, (0, 4, 7), 0.22), (0.36, (0, 4, 7), 0.10), (0.54, (2, 7, 11), 0.10), (0.72, (4, 7, 12), 0.5),
                      (1.36, (5, 9, 12), 0.30), (1.78, (7, 11, 14), 0.30), (2.20, (9, 12, 16), 0.34),
                      (2.66, (5, 9, 14), 0.30), (3.10, (7, 12, 16, 19, 24), 1.5)], 5.4, 1.5)
    out = [(0, x, 0.85)]
    for i in range(18):
        out.append((3.15 + i * 0.07, bell(note([0, 4, 7, 12, 16, 19][i % 6] + 12), span(0.9), 0.6), 0.10))
    return lay(6.4, *out)


def new_land(rng, k):
    """Over the hill."""
    t = span(1.9)
    pad = np.zeros_like(t)
    for i, s in enumerate((0, 7, 14, 16, 21)):
        hz = note(s, 261.63)
        pad += (np.sin(TAU * hz * t) + 0.5 * np.sin(TAU * hz * 1.004 * t) + 0.25 * np.sin(TAU * 2 * hz * t)) * np.interp(
            t, [0, 0.12 * i + 0.001, 0.12 * i + 0.45, 1.9], [0, 0, 1, 0]) ** 1.4
    air = moving(rng.standard_normal(len(t)), sweep(t, [(0, 500), (0.9, 2600), (1.9, 900)]), 1.2) * swell(t, 0.8, 0.1, 1.0)
    return room(even(pad) + air * 0.16, 1.0, 0.35, rng, 4500)


def deed(rng, k):
    t = span(0.8)
    return room(lay(1.0, (0, mallet(note(4), t, 0.45) + 0.3 * bell(note(16), t, 0.4), 0.8),
                    (0.12, mallet(note(9), t, 0.6) + 0.4 * bell(note(21), t, 0.5), 0.9)), 0.5, 0.22, rng, 5000)


def stage_clear(rng, k):
    t = span(0.4)
    return lay(0.5, (0, mallet(note(0), t, 0.2), 0.8), (0.07, mallet(note(5), t, 0.28), 0.9))


def rocket_up(rng, k):
    t = span(0.62)
    return (moving(rng.standard_normal(len(t)), sweep(t, [(0, 700), (0.62, 2300)]), 3.0)
            + 0.10 * tone(sweep(t, [(0, 620), (0.62, 1250)]), t)) * swell(t, 0.1, 0.3, 0.2)


def rocket_pop(rng, k):
    t = span(0.95)
    f = [1.0, 0.82, 1.2][k]
    pop = drive(tone(sweep(t, [(0, 300 * f), (0.06, 120 * f), (0.6, 60)]), t, (1, 0.7, 0.4, 0.2)) * hit(t, 0.28), 2.0)
    bang = band(rng.standard_normal(len(t)), 250, 2600 * f) * hit(t, 0.11, 0.001)
    crackle = np.zeros_like(t)
    for at in rng.integers(int(0.16 * RATE), int(0.85 * RATE), 60):
        crackle[at:at + 60] += rng.uniform(-1, 1) * np.linspace(1, 0, 60) * np.exp(-at / RATE * 2.5)
    return room(pop + bang * 0.8 + band(crackle, 1200, 6000) * 1.1, 0.7, 0.25, rng, 3000)


def night_loop(rng, k):
    """What is out there when nobody is being hit: wind, insects, a crow, and once in
    each round something a long way off that howls."""
    t = span(24.5)
    wind = even(band(rng.standard_normal(len(t)), 180, 620)) * (0.5 + 0.5 * np.sin(TAU * t / 8.0)) * 0.30
    insects = np.sin(TAU * 3150 * t) * (np.sin(TAU * 21 * t) > 0.3) * np.clip(np.sin(TAU * t / 3.0), 0, 1) ** 2 * 0.030
    out = [(0, wind + insects, 1.0)]
    h = span(3.4)
    howl = sweep(h, [(0, 260), (0.7, 430), (2.2, 415), (3.4, 300)]) * (1 + 0.012 * np.sin(TAU * 5 * h))
    far = room(tone(howl, h, (1, 0.35, 0.12)) * swell(h, 0.6, 1.4, 1.3), 2.5, 0.9, rng, 1500)
    out += [(6.5, even(far), 0.34), (9.3, even(far), 0.16)]
    for at, loud in ((2.0, 0.5), (2.5, 0.4), (15.0, 0.45), (15.45, 0.5), (15.95, 0.32), (20.5, 0.22)):
        c = span(0.30)
        caw = buzz(sweep(c, [(0, 520), (0.08, 640), (0.3, 430)]) * (1 + 0.10 * np.sin(TAU * 88 * c)), c, 0.6)
        out.append((at, even(voice(caw, [(1250, 420, 1.0), (2300, 500, 0.5)])) * swell(c, 0.02, 0.12, 0.15), loud * 0.36))
    return lay(24.5, *out)


# ------------------------------------------------------------- the five paths

def zap(rng, seconds, low=90.0, thick=1.0):
    """Lightning on a leash: a hum that is torn to pieces."""
    t = span(seconds)
    torn = np.repeat(rng.uniform(0, 1, len(t) // 180 + 1) ** 2, 180)[:len(t)]
    hum = drive(buzz(low * (1 + 0.25 * torn), t, 0.4), 2.5)
    spit = band(rng.standard_normal(len(t)), 1200, 6000) * torn
    return (hum * 0.6 * (0.3 + torn) + spit * 0.9 * thick) * np.exp(-t / seconds * 2.4)


def ghost(rng, t, hz, wide=0.012):
    """Somebody who is no longer there, singing."""
    p = hz * (1 + wide * np.sin(TAU * 4.6 * t + rng.uniform(0, 6)))
    air = moving(rng.standard_normal(len(t)), np.broadcast_to(p * 2, t.shape), 6.0)
    return tone(p, t, (1, 0.25, 0.32, 0.06)) + 0.35 * even(air)


def snarl(rng, seconds, low, high, rough=31):
    """An animal, through its teeth."""
    t = span(seconds)
    hz = sweep(t, [(0, low), (seconds * 0.35, high), (seconds, low * 0.8)])
    shake = 0.55 + 0.45 * np.sin(phase(rough, t) + 2 * np.sin(TAU * 7 * t))
    throat = even(voice(buzz(hz, t, 0.6), [(520, 200, 1.0), (1150, 320, 0.8), (2300, 500, 0.35)]))
    return drive((throat + band(rng.standard_normal(len(t)), 500, 3000) * 0.16) * shake, 2.0) * swell(
        t, seconds * 0.12, seconds * 0.4, seconds * 0.45)


def rip(rng, seconds=0.16, f=1.0):
    """Cloth, let us say."""
    t = span(seconds)
    ticks = 0.4 + 0.6 * (np.sin(phase(sweep(t, [(0, 60 * f), (seconds, 170 * f)]), t)) > 0)
    return moving(rng.standard_normal(len(t)), sweep(t, [(0, 3000 * f), (seconds, 1100 * f)]), 1.4) * ticks * hit(t, seconds, 0.006)


def skill_slam(rng, k):
    """Both fists, and the ground under them."""
    return room(lay(1.3, (0, boss_thud(rng, 1), 1.1), (0.0, hit_hard(rng, 0), 0.8), (0.05, zap(rng, 0.55, 70), 0.5),
                    *[(0.10 + i * 0.05, hit_hard(rng, i % 4), 0.30 * 0.8 ** i) for i in range(6)]), 0.6, 0.22, rng, 2200)


def skill_bolt(rng, k):
    t = span(0.35)
    crack = band(rng.standard_normal(len(t)), 700, 7000) * hit(t, 0.05, 0.0004)
    thump = tone(sweep(t, [(0, 320), (0.35, 60)]), t, (1, 0.5)) * hit(t, 0.2)
    return room(lay(0.9, (0, crack, 1.2), (0, drive(thump, 1.8), 0.6), (0.01, zap(rng, 0.7, 110, 1.2), 0.8)), 0.6, 0.25, rng, 4000)


def skill_jolt(rng, k):
    """Stand clear."""
    t = span(0.45)
    whine = tone(sweep(t, [(0, 380), (0.45, 1500)]), t, (1, 0.3)) * swell(t, 0.38, 0.04, 0.03)
    return room(lay(1.1, (0, whine, 0.35), (0.45, zap(rng, 0.45, 130), 0.9), (0.45, boss_thud(rng, 0), 0.8)), 0.4, 0.2, rng)


def heart_beat(rng, f=1.0):
    t = span(0.30)
    x = tone(sweep(t, [(0, 150 * f), (0.06, 82 * f), (0.3, 55 * f)]), t, (1, 0.9, 0.5, 0.3)) * hit(t, 0.18, 0.008)
    return drive(x, 2.0) + band(rng.standard_normal(len(t)), 150, 700) * hit(t, 0.06, 0.006) * 0.3


def skill_heart(rng, k):
    """It starts; then there are two of them."""
    out = []
    for at, loud, f in ((0, 0.8, 1), (0.17, 0.55, 1.2), (0.62, 1.0, 1), (0.74, 0.7, 1.35), (0.80, 0.8, 1.2), (0.92, 0.6, 1.5)):
        out.append((at, heart_beat(rng, f), loud))
    return room(lay(1.35, (0, zap(rng, 0.2, 90), 0.25), *out), 0.5, 0.18, rng, 1600)


def flap(rng, f=1.0):
    t = span(0.09)
    return band(rng.standard_normal(len(t)), 250 * f, 1700 * f) * np.sin(np.pi * t / 0.09) ** 2


def skill_bats(rng, k):
    out = []
    for i in range(34):
        at = 1.0 * (i / 34) ** 0.9 + rng.uniform(0, 0.03)
        out.append((at, flap(rng, rng.uniform(0.7, 1.5)), 0.75 * np.sin(np.pi * min(at / 1.1, 1)) ** 0.7))
    for i in range(9):
        s = span(rng.uniform(0.05, 0.10))
        hz = rng.uniform(2300, 3300)
        out.append((rng.uniform(0.02, 0.9), tone(sweep(s, [(0, hz), (s[-1], hz * 0.72)]), s, (1, 0.3)) * hit(s, 0.07, 0.006), 0.22))
    return room(lay(1.2, *out), 0.5, 0.25, rng, 3500)


def skill_claws(rng, k):
    return lay(0.6, *[(0.06 * i, swish(rng, i), 0.6) for i in range(4)], *[(0.04 + 0.07 * i, rip(rng, 0.17, 1.25 - 0.1 * i), 0.7) for i in range(4)])


def skill_feast(rng, k):
    """A long drink, and a sigh."""
    out = []
    for i in range(4):
        s = span(0.12)
        hz = sweep(s, [(0, 190 + 25 * i), (0.05, 420 + 30 * i), (0.12, 230 + 20 * i)])
        out.append((0.10 + i * 0.17, tone(hz, s, (1, 0.4, 0.15)) * swell(s, 0.02, 0.03, 0.06), 0.8))
    t = span(0.9)
    choir = sum(ghost(rng, t, note(s, 261.6)) for s in (0, 3, 7)) * swell(t, 0.30, 0.15, 0.42)
    return room(lay(1.5, *out, (0.45, even(choir), 0.55)), 0.7, 0.3, rng, 2600)


def skill_mist(rng, k):
    """He was standing there a moment ago."""
    t = span(1.1)
    air = moving(rng.standard_normal(len(t)), sweep(t, [(0, 2600), (0.35, 600), (1.1, 1700)]), 1.8) * swell(t, 0.12, 0.35, 0.6)
    low = ghost(rng, t, sweep(t, [(0, 392), (0.5, 233), (1.1, 294)]), 0.02) * swell(t, 0.2, 0.25, 0.6)
    return room(lay(1.2, (0, even(air), 0.7), (0, even(low), 0.35)), 0.7, 0.3, rng, 3000)


def skill_rend(rng, k):
    return lay(0.75, (0, snarl(rng, 0.42, 95, 170), 0.6), *[(0.10 + 0.09 * i, rip(rng, 0.20, 1.0 - 0.12 * i), 1.0) for i in range(3)],
               (0.12, hit_soft(rng, 0), 0.6), (0.30, hit_soft(rng, 1), 0.7))


def skill_pounce(rng, k):
    return room(lay(1.0, (0, snarl(rng, 0.40, 110, 230, 37), 0.8), (0.14, swish_big(rng, 1), 0.7), (0.46, boss_thud(rng, 0), 1.0),
                    (0.48, rip(rng, 0.2), 0.6)), 0.4, 0.15, rng, 2500)


def a_howl(rng, seconds, low, high):
    t = span(seconds)
    hz = sweep(t, [(0, low), (seconds * 0.22, high), (seconds * 0.6, high * 0.97), (seconds, low * 0.92)]) * (
        1 + 0.010 * np.sin(TAU * 5.4 * t))
    x = voice(buzz(hz, t, 1.6), [(520, 210, 1.0), (980, 260, 0.6), (2100, 400, 0.12)])
    return even(x) * swell(t, seconds * 0.2, seconds * 0.4, seconds * 0.4)


def skill_howl(rng, k):
    """To those who will come, and those who will not sleep."""
    return room(lay(1.9, (0, a_howl(rng, 1.5, 230, 440), 1.0), (0.45, a_howl(rng, 1.3, 290, 525), 0.30)), 1.4, 0.45, rng, 2200)


def beast_on(rng, k):
    """What was inside comes out."""
    cracks = [(0.05 + 0.09 * i, hit_hard(rng, i % 4), 0.5) for i in range(5)]
    return room(lay(1.7, (0, rip(rng, 0.3, 0.8), 0.6), *cracks, (0.30, snarl(rng, 1.15, 70, 185, 27), 1.1), (0.30, boss_thud(rng, 1), 0.7)),
                0.9, 0.28, rng, 2300)


def beast_off(rng, k):
    return room(lay(0.9, (0, snarl(rng, 0.6, 120, 95, 24), 0.7), (0.15, skill_end(rng, 0), 0.5)), 0.4, 0.2, rng, 1800)


def skill_moon(rng, k):
    t = span(1.4)
    shine = sum(bell(note(s, 392), t, 1.2, (1, 2.0, 3.01), (1, 0.4, 0.15)) for s in (0, 7, 12))
    return room(lay(1.8, (0, even(shine), 0.35), (0.15, a_howl(rng, 1.4, 200, 392), 0.9)), 1.2, 0.4, rng, 2800)


def skill_raise(rng, k):
    """Earth, then bones, then something says yes."""
    out = []
    for i in range(9):
        s = span(0.12)
        out.append((0.04 + 0.055 * i, band(rng.standard_normal(len(s)), 120, 900) * hit(s, 0.09, 0.01), 0.7))
    for i in range(7):
        f = 700 + 160 * rng.uniform(-1, 2)
        s = span(0.10)
        out.append((0.30 + 0.05 * i, modes(rng, s, [(f, 1), (f * 2.7, 0.4)], 0.05), 0.45))
    t = span(0.9)
    moan = ghost(rng, t, sweep(t, [(0, 147), (0.5, 220), (0.9, 196)]), 0.02) * swell(t, 0.3, 0.2, 0.4)
    return room(lay(1.4, *out, (0.30, even(moan), 0.75)), 0.8, 0.3, rng, 2200)


def skill_spear(rng, k):
    return room(lay(0.8, (0, swish(rng, 4), 0.8), (0.10, hit_hard(rng, 3), 1.0), (0.12, bone_rattle(rng, 5), 0.6), (0.10, hit_soft(rng, 0), 0.7)),
                0.35, 0.18, rng, 3000)


def bone_rattle(rng, many):
    out = []
    for i in range(many):
        f = rng.uniform(620, 1500)
        s = span(0.11)
        out.append((0.045 * i + rng.uniform(0, 0.02), modes(rng, s, [(f, 1), (f * 2.7, 0.45), (f * 5.1, 0.15)], 0.055), 0.9 * 0.93 ** i))
    return lay(0.05 * many + 0.2, *out)


def skill_rally(rng, k):
    """A dance, of a kind, on what they have."""
    out = []
    for i, s in enumerate((0, 3, 7, 6, 3, 7, 12)):
        b = span(0.22)
        hz = note(s, 523.25)
        out.append((i * 0.11, modes(rng, b, [(hz, 1), (hz * 2.76, 0.35), (hz * 5.4, 0.1)], 0.12), 0.8))
        if i % 2 == 0:
            out.append((i * 0.11, heart_beat(rng, 1.4), 0.5))
    return room(lay(1.1, *out), 0.5, 0.25, rng, 3500)


def skill_burst(rng, k):
    """And then they are gone, all at once."""
    t = span(0.6)
    up = ghost(rng, t, sweep(t, [(0, 196), (0.6, 587)]), 0.02) * swell(t, 0.5, 0.05, 0.05)
    return room(lay(1.8, (0, even(up), 0.45), (0.50, boss_thud(rng, 1), 1.1), (0.50, bone_rattle(rng, 14), 0.6),
                    (0.52, a_howl(rng, 0.8, 330, 392), 0.25)), 1.0, 0.35, rng, 2600)


def skill_reap(rng, k):
    """One stroke, and the ring of it."""
    t = span(1.0)
    ring = modes(rng, t, [(784, 0.8), (1175, 0.6), (1864, 0.4), (2794, 0.2)], 0.8, 0.004)
    return room(lay(1.2, (0, swish_big(rng, 0), 1.0), (0.18, ring, 0.35), (0.20, hit_crit(rng, 2), 0.5)), 0.7, 0.3, rng, 3500)


def skill_souls(rng, k):
    out = []
    for i, s in enumerate((0, 3, 7, 10, 12)):
        t = span(0.9)
        out.append((i * 0.11, even(ghost(rng, t, note(s, 392), 0.016) * swell(t, 0.25, 0.1, 0.5)), 0.45))
    b = span(0.8)
    out.append((0.55, modes(rng, b, [(1568, 1), (2349, 0.5)], 0.6, 0.004), 0.25))
    return room(lay(1.6, *out), 1.0, 0.4, rng, 3800)


def skill_door(rng, k):
    """It has not been oiled."""
    t = span(0.75)
    grit = 0.5 + 0.5 * np.sign(np.sin(phase(sweep(t, [(0, 26), (0.4, 60), (0.75, 34)]), t)))
    creak = voice(buzz(sweep(t, [(0, 190), (0.4, 330), (0.75, 240)]), t, 0.5), [(900, 260, 1.0), (1900, 420, 0.7)]) * grit
    return room(lay(1.6, (0, even(creak) * swell(t, 0.08, 0.5, 0.15), 0.6), (0.72, boss_thud(rng, 1), 1.1), (0.72, hit_hard(rng, 0), 0.6)),
                1.2, 0.4, rng, 1900)


def skill_toll(rng, k):
    """For somebody. The stroke itself is heard later."""
    t = span(2.0)
    big = bell(147, t, 2.4, (0.5, 1, 1.19, 1.5, 2.0, 2.74, 4.1), (0.5, 1, 0.7, 0.5, 0.6, 0.35, 0.18))
    return room(lay(2.2, (0, drive(big, 1.4), 1.0), (0, hit_hard(rng, 1), 0.35)), 1.4, 0.35, rng, 2600)


# id: (what makes it, how many takes, how loud its loudest twentieth of a second)
SOUNDS = {
    "swish": (swish, 5, -25), "swish_big": (swish_big, 2, -19),
    "hit_soft": (hit_soft, 4, -18), "hit_hard": (hit_hard, 4, -18.5), "hit_ice": (hit_ice, 3, -19),
    "hit_crit": (hit_crit, 3, -15.5), "hit_titan": (hit_titan, 1, -11.5),
    "mob_squeak": (mob_squeak, 4, -21), "mob_grunt": (mob_grunt, 4, -19.5), "mob_chirp": (mob_chirp, 3, -22),
    "mob_pop": (mob_pop, 4, -18), "mob_crumble": (mob_crumble, 3, -18),
    "boss_roar": (boss_roar, 2, -14), "boss_thud": (boss_thud, 2, -14.5), "boss_down": (boss_down, 1, -14),
    "boss_tick": (boss_tick, 2, -20),
    "coin": (coin, 3, -21), "coin_drop": (coin_drop, 3, -23), "gem_ping": (gem_ping, 3, -20),
    "chest_open": (chest_open, 1, -17), "xp_blip": (xp_blip, 2, -25), "stardust": (stardust, 1, -18),
    "level_up": (level_up, 1, -15.5), "learn": (learn, 1, -18), "learn_skill": (learn_skill, 1, -16.5),
    "gear_buy": (gear_buy, 1, -17), "gear_level": (gear_level, 3, -20), "gear_tenth": (gear_tenth, 1, -16.5),
    "nope": (nope, 1, -20), "ui_open": (ui_open, 1, -25), "ui_close": (ui_close, 1, -26), "brew": (brew, 1, -18),
    "skill_flurry": (skill_flurry, 1, -18), "skill_heavy": (skill_heavy, 1, -15.5),
    "skill_storm": (skill_storm, 1, -17.5), "storm_loop": (storm_loop, 1, -22),
    "skill_titan": (skill_titan, 1, -16.5), "skill_warcry": (skill_warcry, 1, -14.5),
    "skill_breath": (skill_breath, 1, -18), "skill_quickstep": (skill_quickstep, 1, -17.5),
    "skill_fortune": (skill_fortune, 1, -17), "skill_rewind": (skill_rewind, 1, -17.5),
    "skill_end": (skill_end, 1, -26), "skill_ready": (skill_ready, 1, -25),
    "boss_arrives": (boss_arrives, 1, -13.5), "boss_lost": (boss_lost, 1, -17), "victory": (victory, 1, -14),
    "world_done": (world_done, 1, -13.5), "new_land": (new_land, 1, -17.5), "deed": (deed, 1, -17.5),
    "stage_clear": (stage_clear, 1, -23), "rocket_up": (rocket_up, 1, -25), "rocket_pop": (rocket_pop, 3, -17),
    "night_loop": (night_loop, 1, -22),
    "skill_slam": (skill_slam, 1, -14.5), "skill_bolt": (skill_bolt, 2, -15.5), "skill_jolt": (skill_jolt, 1, -15.5),
    "skill_heart": (skill_heart, 1, -16), "skill_bats": (skill_bats, 1, -18), "skill_claws": (skill_claws, 1, -17.5),
    "skill_feast": (skill_feast, 1, -17), "skill_mist": (skill_mist, 1, -19), "skill_rend": (skill_rend, 1, -16),
    "skill_pounce": (skill_pounce, 1, -15), "skill_howl": (skill_howl, 1, -15.5), "skill_moon": (skill_moon, 1, -16),
    "beast_on": (beast_on, 1, -14), "beast_off": (beast_off, 1, -20), "skill_raise": (skill_raise, 1, -17),
    "skill_spear": (skill_spear, 1, -16), "skill_rally": (skill_rally, 1, -17), "skill_burst": (skill_burst, 1, -14),
    "skill_reap": (skill_reap, 1, -15.5), "skill_souls": (skill_souls, 1, -18), "skill_door": (skill_door, 1, -15.5),
    "skill_toll": (skill_toll, 1, -14.5), "bones": (lambda rng, k: bone_rattle(rng, 4 + k), 3, -22),
}
LOOPS = {"storm_loop", "night_loop"}


def main():
    only = sys.argv[1:]
    for name, (how, takes, level) in SOUNDS.items():
        if only and name not in only:
            continue
        for k in range(takes):
            rng = np.random.default_rng([sum(map(ord, name)), k])
            x = finished(np.asarray(how(rng, k), dtype=float), level, name in LOOPS)
            ogg.write(os.path.join(OUT, name + ("_%d" % (k + 1) if k else "") + ".ogg"), x, RATE)
    print("made %d sounds" % (len(only) or len(SOUNDS)))


if __name__ == "__main__":
    main()
