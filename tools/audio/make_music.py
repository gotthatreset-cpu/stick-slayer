"""Make the game's music, from nothing but arithmetic: eight loops, one to a land.

    "<Blender>/5.x/python/bin/python.exe" tools/audio/make_music.py [mood ...]

Writes assets/audio/music/music_<mood>.ogg. No recording and no library goes into
them. All of it is slow, low and in a minor key: a drone, a choir that is not
quite there, a bell or an old piano that has forgotten most of its tune, drums far
off. The same seed gives the same file.

A LOOP HAS NO SEAM because nothing in it knows where the end is: every note that
runs over the end goes on at the beginning, every steady tone fits a whole number
of times, and the echo is a circular one.
"""

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ogg  # noqa: E402

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "music")
TAU = 2 * np.pi
MINOR, HARMONIC, PHRYGIAN = (0, 2, 3, 5, 7, 8, 10), (0, 2, 3, 5, 7, 8, 11), (0, 1, 3, 5, 7, 8, 10)


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12.0)


class Loop:
    def __init__(self, seconds, seed):
        self.n = int(seconds * RATE)
        self.long = self.n / RATE
        self.t = np.arange(self.n) / RATE
        self.dry = np.zeros((self.n, 2))
        self.wet = np.zeros((self.n, 2))
        self.rng = np.random.default_rng(seed)

    def add(self, at, x, loud=1.0, pan=0.0, wet=0.5):
        """Mono `x` at second `at`; what runs over the end begins again."""
        index = (int(at * RATE) + np.arange(len(x))) % self.n
        for side, gain in ((0, np.cos((pan + 1) * np.pi / 4)), (1, np.sin((pan + 1) * np.pi / 4))):
            np.add.at(self.dry[:, side], index, x * loud * gain * (1 - wet))
            np.add.at(self.wet[:, side], index, x * loud * gain * wet)

    def fits(self, f):
        return round(f * self.long) / self.long

    def noise(self, low, high, steep=2.0):
        """Wind: noise that meets its own beginning."""
        f = np.fft.rfftfreq(self.n, 1 / RATE)
        keep = 1 / np.sqrt(1 + (low / np.maximum(f, 1e-3)) ** (2 * steep)) / np.sqrt(1 + (f / high) ** (2 * steep))
        x = np.fft.irfft(np.fft.rfft(self.rng.standard_normal(self.n)) * keep, self.n)
        return x / np.abs(x).max()

    def slow(self, times, low=0.0, high=1.0, turn=0.0):
        return low + (high - low) * (0.5 + 0.5 * np.sin(TAU * round(times) * self.t / self.long + turn))

    def drone(self, midi, loud, parts=9, dull=1.5, beat=0.35):
        for side, off in ((0, -1), (1, 1)):
            x = np.zeros(self.n)
            for k in range(1, parts + 1):
                for d in (-beat, beat * 0.7 * off):
                    f = self.fits(hz(midi) * k + d * k * 0.5)
                    x += np.sin(TAU * f * self.t + k * 1.7 + off) / k ** dull * self.slow(1 + k % 4, 0.35, 1.0, k * 2.1)
            self.dry[:, side] += x * loud * 0.5
            self.wet[:, side] += x * loud * 0.25

    def finish(self, level, hall=3.2, dull=2600):
        tail = np.arange(int(min(hall * 1.6, self.long * 0.8) * RATE)) / RATE
        out = self.dry.copy()
        f = np.fft.rfftfreq(self.n, 1 / RATE)
        for side in (0, 1):
            h = np.zeros(self.n)
            h[:len(tail)] = self.rng.standard_normal(len(tail)) * np.exp(-tail / hall * 4.2) * np.minimum(tail / 0.03, 1)
            h = np.fft.rfft(h) / np.sqrt(1 + (f / dull) ** 3) / np.sqrt(1 + (140 / np.maximum(f, 1e-3)) ** 4)
            h /= np.sqrt(np.mean(np.abs(h) ** 2))
            out[:, side] += np.fft.irfft(np.fft.rfft(self.wet[:, side]) * h, self.n) * 1.1
        spectrum = np.fft.rfft(out, axis=0) / np.sqrt(1 + (38 / np.maximum(f, 1e-3)) ** 6)[:, None]
        out = np.fft.irfft(spectrum, self.n, axis=0)
        out *= 10 ** ((level - 1.0) / 20) / np.sqrt(np.mean(out ** 2))
        # The file begins a moment before the first beat, where nothing is struck.
        return np.roll(np.tanh(out / 0.82) * 0.82, int(0.08 * RATE), axis=0)


# -------------------------------------------------------------- the instruments

def ends(t, up, down):
    long = t[-1]
    return np.clip(t / up, 0, 1) ** 1.3 * np.clip((long - t) / down, 0, 1) ** 1.3


def choir(midi, seconds, rng, dark=1.0):
    """Four throats, an "ooh" that opens to an "aah" and shuts again."""
    t = np.arange(int(seconds * RATE)) / RATE
    out = np.zeros_like(t)
    open_ = np.sin(np.pi * np.clip(t / seconds, 0, 1)) ** 2
    for _ in range(4):
        wander = 1 + 0.0045 * np.sin(TAU * rng.uniform(4.2, 5.6) * t + rng.uniform(0, 6)) + rng.uniform(-0.004, 0.004)
        p = TAU * np.cumsum(hz(midi) * wander) / RATE
        for k in range(1, 13):
            f = hz(midi) * k
            if f > 4200:
                break
            ooh = np.exp(-((f - 380) / 210) ** 2) + 0.30 * np.exp(-((f - 820) / 240) ** 2)
            aah = np.exp(-((f - 680) / 260) ** 2) + 0.55 * np.exp(-((f - 1120) / 300) ** 2) + 0.10 * np.exp(-((f - 2500) / 400) ** 2)
            out += np.sin(p * k + rng.uniform(0, 6)) * (0.05 / k + ooh * (1 - open_) + aah * open_ * dark) / k ** 0.35
    return out * ends(t, seconds * 0.30, seconds * 0.38) * 0.10


def strings(midi, seconds, rng, bite=0.0):
    t = np.arange(int(seconds * RATE)) / RATE
    out = np.zeros_like(t)
    for _ in range(3):
        p = TAU * np.cumsum(hz(midi) * (1 + 0.003 * np.sin(TAU * rng.uniform(4.5, 6) * t + rng.uniform(0, 6)) + rng.uniform(-0.004, 0.004))) / RATE
        for k in range(1, 15):
            if hz(midi) * k > 5000:
                break
            out += np.sin(p * k + k) / k ** (1.35 - bite)
    up = 0.02 if bite else seconds * 0.35
    return out * ends(t, up, min(seconds * 0.5, 2.0)) * 0.16


def bell(midi, seconds=6.0, rough=0.0):
    """Cast badly, and a long way off."""
    t = np.arange(int(seconds * RATE)) / RATE
    f = hz(midi)
    out = np.zeros_like(t)
    for ratio, loud, fall in ((0.5, 0.5, 1.0), (1, 1, 0.8), (1.19, 0.55, 0.6), (1.5, 0.35, 0.45), (2.0, 0.6, 0.4), (2.74, 0.25, 0.25),
                              (3.76, 0.14, 0.16), (5.1, 0.08, 0.10)):
        out += loud * np.sin(TAU * f * ratio * (1 + rough * 0.003 * ratio) * t) * np.exp(-t / (seconds * fall) * 4)
    return out * np.minimum(t / 0.003, 1) * 0.4


def piano(midi, seconds=3.5, rng=None):
    """Out of tune, and nobody is sitting at it."""
    t = np.arange(int(seconds * RATE)) / RATE
    out = np.zeros_like(t)
    for off in (-0.9, 1.1):
        for k in range(1, 9):
            f = hz(midi) * k * np.sqrt(1 + 0.0006 * k * k) + off
            if f < 6000:
                out += np.sin(TAU * f * t) / k ** 1.5 * np.exp(-t * (0.9 + 0.55 * k) * (1 + (midi - 50) / 60))
    return out * np.minimum(t / 0.004, 1) * np.clip((seconds - t) / 0.3, 0, 1) * 0.35


def drum(low, seconds, rng, skin=0.35):
    t = np.arange(int(seconds * RATE)) / RATE
    p = TAU * np.cumsum(low * (1 + 1.3 * np.exp(-t * 26))) / RATE
    thud = np.tanh(2.0 * np.sin(p) * np.exp(-t / seconds * 5)) + 0.35 * np.sin(p * 2.3) * np.exp(-t * 14)
    hiss = np.convolve(rng.standard_normal(len(t)), np.ones(24) / 24, "same") * np.exp(-t * 34)
    return (thud + hiss * skin * 4) * np.clip((seconds - t) / 0.05, 0, 1) * 0.7


def horn(midi, seconds, rng):
    t = np.arange(int(seconds * RATE)) / RATE
    swell = ends(t, seconds * 0.3, seconds * 0.4)
    p = TAU * np.cumsum(hz(midi) * (1 + 0.003 * np.sin(TAU * 4.6 * t))) / RATE
    return sum(np.sin(p * k) * np.exp(-(k - 1) / (0.5 + 2.8 * swell)) for k in range(1, 12)) * swell * 0.45


# ------------------------------------------------------------------- the pieces

def step(root, scale, degree):
    return root + 12 * (degree // len(scale)) + scale[degree % len(scale)]


def lament(loop, root, scale, beat, chords, play, loud, leave=0.42, wide=0.5, wet=0.6):
    """A tune that keeps stopping: each bar picks from its chord, mostly downwards."""
    rng, at = loop.rng, 0.0
    bars = int(round(loop.long / (beat * 4)))
    figure = [rng.integers(0, 3, 8) for _ in range(2)]
    for bar in range(bars):
        chord = chords[bar % len(chords)]
        tones = [chord, chord + 2, chord + 4, chord + 7]
        line = figure[bar % 4 // 2]
        for k in range(8):
            if rng.random() < leave + (0.25 if k % 2 else 0.0) + (0.4 if bar % 4 == 3 and k > 2 else 0):
                continue
            degree = tones[(3 - k // 2 + line[k]) % 4] + (1 if k == 5 and rng.random() < 0.4 else 0)
            loop.add(at + (k * 0.5 + rng.uniform(0, 0.03)) * beat, play(step(root, scale, degree)), loud * rng.uniform(0.6, 1.0),
                     rng.uniform(-wide, wide), wet)
        at += beat * 4


def pads(loop, root, scale, beat, chords, play, loud, voices=(0, 2, 4), bars=2, wet=0.7, over=1.5):
    count = int(round(loop.long / (beat * 4 * bars)))
    for k in range(count):
        chord = chords[(k * bars) % len(chords)]
        for v, degree in enumerate(voices):
            loop.add(k * beat * 4 * bars, play(step(root, scale, chord + degree), beat * 4 * bars * over), loud,
                     (v / max(len(voices) - 1, 1) - 0.5) * 1.1, wet)


def calm():
    """Blighted Fields, and the title: the piano in the burnt-down chapel."""
    beat = 60 / 54
    loop = Loop(beat * 4 * 16, 11)
    r, chords = loop.rng, (0, 0, 5, 5, 3, 3, 4, 4)
    loop.drone(26, 0.20)
    pads(loop, 50, HARMONIC, beat, chords, lambda m, s: choir(m, s, r), 0.85)
    lament(loop, 62, HARMONIC, beat, chords, lambda m: piano(m, 4.0), 0.95, 0.40)
    for bar in range(0, 16, 4):
        loop.add(bar * beat * 4, bell(50, 9.0, 1), 0.55, -0.3, 0.8)
    wind = loop.noise(250, 900) * loop.slow(3, 0.1, 1.0)
    loop.dry += (wind * 0.06)[:, None]
    return loop.finish(-21.5)


def hushed():
    """Witherwood: a music box, going round by itself."""
    beat = 60 / 50
    loop = Loop(beat * 4 * 14, 23)
    r, chords = loop.rng, (0, 1, 0, 6, 0, 1, 4)
    loop.drone(28, 0.24, 7, 1.7)
    pads(loop, 52, PHRYGIAN, beat, chords, lambda m, s: strings(m, s, r), 0.42, (0, 4), 2)
    lament(loop, 76, PHRYGIAN, beat, chords, lambda m: bell(m, 3.2, 2), 0.42, 0.45, 0.8, 0.7)
    for k in range(7):
        loop.add(r.uniform(0, loop.long), choir(64 + int(r.integers(0, 2)), 5.0, r, 0.6), 0.45, r.uniform(-0.9, 0.9), 0.9)
    loop.dry += (loop.noise(500, 1600) * loop.slow(4, 0.0, 1.0) * 0.05)[:, None]
    return loop.finish(-22)


def exposed():
    """Bone Wastes: drums over the next hill, and they are not getting further."""
    beat = 60 / 66
    loop = Loop(beat * 4 * 18, 37)
    r, chords = loop.rng, (0, 0, 1, 0, 0, 0, 6, 1, 0)
    loop.drone(26, 0.26, 10, 1.3)
    for bar in range(18):
        for at, low, loud in ((0, 52, 1.0), (1.5, 62, 0.45), (2, 52, 0.7), (3.25, 70, 0.35), (3.5, 62, 0.5)):
            if bar % 6 != 5 or at == 0:
                loop.add((bar * 4 + at) * beat, drum(low, 0.9, r), loud * 0.85, 0.2 if low > 60 else -0.1, 0.45)
    pads(loop, 50, PHRYGIAN, beat, chords, lambda m, s: choir(m, s, r, 1.2), 0.75, (0, 4), 3)
    lament(loop, 62, PHRYGIAN, beat, chords, lambda m: horn(m, 2.2, r), 0.34, 0.66, 0.4, 0.75)
    return loop.finish(-20.5)


def thin():
    """Frozen Graves: too high up, too cold, too few of them left."""
    beat = 60 / 48
    loop = Loop(beat * 4 * 13, 41)
    r, chords = loop.rng, (0, 5, 2, 4, 0, 3, 5, 4, 0, 5, 3, 4, 4)
    loop.drone(33, 0.14, 6, 1.6)
    pads(loop, 69, MINOR, beat, chords, lambda m, s: strings(m, s, r), 0.30, (0, 2), 1, 0.8, 1.8)
    pads(loop, 57, MINOR, beat, chords, lambda m, s: choir(m, s, r, 0.7), 0.55, (0, 4), 1, 0.8, 1.6)
    lament(loop, 69, MINOR, beat, chords, lambda m: piano(m, 4.5), 0.75, 0.55, 0.6, 0.75)
    for bar in (0, 6):
        loop.add(bar * beat * 4, bell(45, 10.0, 1), 0.5, 0.4, 0.85)
    loop.dry += (loop.noise(700, 2600) * loop.slow(5, 0.0, 1.0) ** 2 * 0.07)[:, None]
    return loop.finish(-22)


def vast():
    """Black Ice: something under it is singing back."""
    beat = 60 / 44
    loop = Loop(beat * 4 * 12, 53)
    r, chords = loop.rng, (0, 0, 5, 5, 1, 1, 0, 0, 3, 3, 1, 1)
    loop.drone(24, 0.30, 8, 1.5, 0.5)
    pads(loop, 48, PHRYGIAN, beat, chords, lambda m, s: choir(m, s, r, 1.1), 1.0, (0, 2, 4, 7), 2)
    for k in range(9):
        f = int(r.choice([72, 75, 79, 84, 73]))
        loop.add(r.uniform(0, loop.long), bell(f, 5.0, 3), 0.26, r.uniform(-1, 1), 0.9)
    for bar in range(0, 12, 2):
        loop.add(bar * beat * 4, drum(41, 2.2, r, 0.1), 0.75, 0, 0.6)
    return loop.finish(-21.5)


def violent():
    """Storm Spires, and every boss there is."""
    beat = 60 / 138
    loop = Loop(beat * 4 * 32, 67)
    r, chords = loop.rng, (0, 0, 0, 0, 5, 5, 1, 1, 0, 0, 0, 0, 3, 3, 6, 4)
    loop.drone(26, 0.20, 10, 1.2)
    for bar in range(32):
        root = step(38, HARMONIC, chords[bar % 16])
        for k in range(8):      # the low strings never let go
            note = root + (12 if k in (3, 6) else 0) + (1 if k == 7 and bar % 2 else 0)
            loop.add((bar * 4 + k * 0.5) * beat, strings(note, beat * 0.62, r, 0.35), 0.62 * (1.25 if k % 4 == 0 else 0.85), -0.35 + 0.1 * (k % 3), 0.25)
        for at, low, loud in ((0, 50, 1.1), (1, 64, 0.45), (1.5, 50, 0.7), (2.5, 50, 0.8), (3, 74, 0.6), (3.5, 64, 0.45)):
            loop.add((bar * 4 + at) * beat, drum(low, 0.55, r), loud, 0.25 if low > 60 else 0, 0.28)
        if bar % 8 == 7:
            for k in range(8):
                loop.add((bar * 4 + k * 0.5) * beat, drum(70 + k * 3, 0.35, r), 0.35 + 0.07 * k, 0.5 - k * 0.12, 0.3)
    pads(loop, 50, HARMONIC, beat, chords, lambda m, s: choir(m, s, r, 1.4), 0.95, (0, 2, 4, 7), 2, 0.6, 1.2)
    pads(loop, 38, HARMONIC, beat, chords, lambda m, s: horn(m, s, r), 0.50, (0, 4), 4, 0.5, 0.9)
    return loop.finish(-20.5, 1.8, 3400)


def serene():
    """Fallen Heaven: the organ still plays. There is nobody in the loft."""
    beat = 60 / 52
    loop = Loop(beat * 4 * 14, 79)
    r, chords = loop.rng, (0, 4, 5, 3, 0, 1, 4, 0, 4, 5, 3, 1, 4, 4)

    def organ(midi, seconds):
        t = np.arange(int(seconds * RATE)) / RATE
        return sum(np.sin(TAU * hz(midi) * k * t * (1 + 0.0006 * k)) * a for k, a in ((0.5, 0.6), (1, 1), (2, 0.5), (3, 0.28), (4, 0.2), (6, 0.1))) \
            * ends(t, 0.25, 0.9) * 0.22
    loop.drone(29, 0.16, 6, 1.6)
    pads(loop, 53, HARMONIC, beat, chords, organ, 0.62, (0, 2, 4), 1, 0.65, 1.12)
    pads(loop, 65, HARMONIC, beat, chords, lambda m, s: choir(m, s, r, 1.0), 0.55, (0, 4), 2)
    for bar in (0, 4, 9):
        loop.add(bar * beat * 4, bell(41, 10.0, 2), 0.7, 0, 0.8)
    return loop.finish(-21.5, 4.0)


def weightless():
    """The Abyss: no tune at all, and a heart that may not be yours."""
    beat = 60 / 46
    loop = Loop(beat * 4 * 12, 97)
    r = loop.rng
    loop.drone(25, 0.34, 9, 1.35, 0.6)
    loop.drone(31, 0.12, 5, 1.6, 0.8)
    for k in range(14):
        loop.add(r.uniform(0, loop.long), choir(int(r.choice([49, 50, 55, 56, 61, 62])), r.uniform(5, 9), r, 0.8), 0.7, r.uniform(-1, 1), 0.9)
    for bar in range(12):
        for at, loud in ((0, 0.8), (0.42, 0.55)):
            loop.add((bar * 4 + at) * beat, drum(46, 0.7, r, 0.05), loud, 0, 0.35)
            loop.add((bar * 4 + 2 + at) * beat, drum(46, 0.7, r, 0.05), loud * 0.8, 0, 0.35)
    whisper = loop.noise(900, 2800) * loop.slow(7, 0, 1) * loop.slow(round(loop.long * 2.2), 0.2, 1)
    loop.dry[:, 0] += whisper * 0.05
    loop.dry[:, 1] += np.roll(whisper, RATE // 3) * 0.05
    for k in range(5):
        loop.add(r.uniform(0, loop.long), bell(int(r.choice([61, 67, 73])), 6.0, 4), 0.25, r.uniform(-1, 1), 0.95)
    return loop.finish(-21.5, 4.0)


PIECES = {f.__name__: f for f in (calm, hushed, exposed, thin, vast, violent, serene, weightless)}

if __name__ == "__main__":
    for mood in sys.argv[1:] or PIECES:
        music = PIECES[mood]()
        ogg.write(os.path.join(OUT, "music_%s.ogg" % mood), music, RATE, 0.35)
        print("music_%s %.1f s" % (mood, len(music) / RATE), flush=True)
