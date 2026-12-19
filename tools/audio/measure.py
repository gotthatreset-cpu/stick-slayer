"""Nobody has listened to these, so measure them.

    "<Blender>/5.x/python/bin/python.exe" tools/audio/measure.py [folder ...]

Reads every file back as the game will and prints a table: how long, how loud
(peak, and the loudest twentieth of a second, both in dB under full), whether
the ends are silent, whether it leans to one side (DC), where its middle is in
pitch, and how much of it is shrill. Ends with whatever is wrong.
"""

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ogg  # noqa: E402

AUDIO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")
LOOPS = ("storm_loop", "wind_", "night_loop", "rain", "music_")


def db(x):
    return 20 * np.log10(max(x, 1e-6))


def main():
    wrong = []
    print("| File | Seconds | Peak dB | Loudest 50 ms dB | Ends dB | DC | Middle Hz | Over 6 kHz |")
    print("|---|---|---|---|---|---|---|---|")
    for folder in sys.argv[1:] or ["sfx"]:
        here = os.path.join(AUDIO, folder)
        for name in sorted(n for n in os.listdir(here) if n.endswith(".ogg")):
            x, rate = ogg.read(os.path.join(here, name))
            n = min(int(0.05 * rate), len(x))
            sums = np.cumsum(np.concatenate([[0.0], x.astype(float) ** 2]))
            loud = np.sqrt(max(((sums[n:] - sums[:-n]) / n).max(), 0))
            power = np.abs(np.fft.rfft(x)) ** 2
            hz = np.fft.rfftfreq(len(x), 1 / rate)
            middle = (power * hz).sum() / max(power.sum(), 1e-12)
            shrill = power[hz > 6000].sum() / max(power.sum(), 1e-12)
            ends = max(np.abs(x[:16]).max(), np.abs(x[-16:]).max())
            loops = name.startswith(LOOPS)
            print("| `%s` | %.2f | %.1f | %.1f | %s | %.4f | %d | %.1f%% |" % (
                name[:-4], len(x) / rate, db(np.abs(x).max()), db(loud),
                "loop, %.1f" % db(abs(x[0] - x[-1])) if loops else "%.0f" % db(ends), x.mean(), middle, shrill * 100))
            for bad, why in ((np.abs(x).max() > 0.98, "clips"), (loud < 0.02, "too quiet"),
                             (abs(x.mean()) > 0.004, "DC"), (not loops and ends > 0.05, "clicks"),
                             (loops and abs(x[0] - x[-1]) > 0.05, "seam"), (shrill > 0.12, "shrill")):
                if bad:
                    wrong.append("%s: %s" % (name, why))
    print("\nWrong: " + ("; ".join(wrong) or "nothing"))


if __name__ == "__main__":
    main()
